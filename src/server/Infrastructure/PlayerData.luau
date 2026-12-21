local Analytics = require(script.Parent.Analytics)
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local settings = require(script.Parent.PlaceConfig)
local Profile = require(script.Parent.ProgressProfile)
local shared = game:GetService("ReplicatedStorage").Shared
local Catalog = require(shared.PuzzleCatalog)
local AudioConfig = require(shared.AudioConfig)
local Shop = require(shared.ShopCatalog)
local Boards = require(script.Parent.Leaderboards)
local PlayerData = {}

local studio = RunService:IsStudio()
local mock = studio and not settings.StudioUseTestDataStore
local memory = {}
local store
local states = {}
local remote
local closing = false

local function dataStore()
	if not store then
		local name = if studio then "DuoMosaic_StudioTest" else "DuoMosaic_Progress"
		store = game:GetService("DataStoreService"):GetDataStore(name)
	end
	return store
end

local function load(key)
	if mock then return Profile.read(memory[key]) end
	local options = Instance.new("DataStoreGetOptions")
	options.UseCache = false
	local profile = Profile.read(dataStore():GetAsync(key, options))
	Profile.economy(profile)
	return profile
end

local function save(key, batch)
	if mock then
		memory[key] = Profile.merge(memory[key], batch, os.time())
		return memory[key]
	end
	local updated = dataStore():UpdateAsync(key, function(latest)
		return Profile.merge(latest, batch, os.time())
	end)
	assert(updated, "Progress update canceled")
	return updated
end

function PlayerData.rankScore(player, key)
	local state = states[player.UserId]
	return Profile.rankScore(state and state.profile, key)
end

-- Read teammate details only for the ten entries in an opened cooperative
-- board. Reuse loaded profiles and a bounded short-lived offline cache.
local rankProfiles, rankProfileCount = {}, 0
local function rankProfile(userId)
	local state = states[userId]
	if state and state.profile then return state.profile end
	local cached = rankProfiles[userId]
	if cached and os.clock() - cached.at < 120 then return cached.profile end
	if not mock and game:GetService("DataStoreService"):GetRequestBudgetForRequestType(Enum.DataStoreRequestType.StandardRead) <= 10 then return nil end
	local ok, profile = pcall(function()
		local key = "user_" .. userId
		return Profile.read(if mock then memory[key] else dataStore():GetAsync(key))
	end)
	if not ok then return nil end
	if rankProfileCount >= 128 then table.clear(rankProfiles) rankProfileCount = 0 end
	if not rankProfiles[userId] then rankProfileCount += 1 end
	rankProfiles[userId] = { at = os.clock(), profile = profile }
	return profile
end

function PlayerData.rankPartners(rows, mode, puzzleId)
	local partners = {}
	for _, row in ipairs(rows) do
		local userId = tonumber(row.key)
		local profile = userId and rankProfile(userId)
		if profile then
			local partner = Profile.recordPartner(profile, mode, puzzleId, row.value)
			if partner and partner ~= userId then partners[tostring(row.key)] = { userId = partner, value = row.value } end
		end
	end
	return partners
end

function PlayerData.pending(player)
	local state = states[player.UserId]
	if state then
		for _, item in ipairs(state.pending) do
			if not item.funnelStep and not item.audioPreference then return true end
		end
	end
	return false
end

function PlayerData.pendingCompletion(player)
	local state = states[player.UserId]
	if state then
		for _, item in ipairs(state.pending) do
			if item.token then return true end
		end
	end
	return false
end

local function audioLevel(state, channel)
	local level, changedAt = Profile.audioPreference(state.profile, channel)
	for _, item in ipairs(state.pending) do
		if item.audioPreference == channel and item.changedAt > changedAt then
			level, changedAt = item.level, item.changedAt
		end
	end
	return level or (if channel == "music" then AudioConfig.DefaultMusicVolume else AudioConfig.DefaultEffectsVolume), changedAt
end

function PlayerData.pendingAudio(player)
	local state = states[player.UserId]
	if state then
		for _, item in ipairs(state.pending) do if item.audioPreference then return true end end
	end
	return false
end

local function publish(state)
	local player = state.player
	if not player or player.Parent ~= Players then return end
	local progressionPending = PlayerData.pending(player)
	local status = if state.failed and (not state.profile or progressionPending) then "retrying" elseif not state.profile then "loading"
		elseif progressionPending then "saving" else "ready"
	local completed = {}
	if state.profile then
		for id, record in pairs(state.profile.puzzles) do
			completed[id] = {
				bestSeconds = record.bestSeconds,
				firstCompletedAt = record.firstCompletedAt,
				count = record.count,
				bestPartners = record.bestPartners,
			}
		end
	end
	local economy = Profile.economy(state.profile)
	for _, category in ipairs({"Painting effects", "Player trails", "Artwork frames", "Environments", "Brush skins", "Companions", "Victory effects"}) do
		player:SetAttribute("Mosaic" .. category:gsub(" ", ""), economy.equipped[category] or "")
	end
	remote:FireClient(player, "progress", {
		showTutorial = state.profile ~= nil and not state.profile.tutorialDismissed
			and not state.dismissRequested and next(state.profile.puzzles) == nil,
		status = status, loaded = state.profile ~= nil, completed = completed, lastSave = state.lastSave,
		audioPreferences = { music = audioLevel(state, "music"), effects = audioLevel(state, "effects") },
		audioAck = state.audioAck, economy = Profile.economy(state.profile),
	})
end

-- One worker per user. Snapshot pending results before yielding and acknowledge
-- only that prefix, since another round can finish during a datastore request.
local function run(state)
	local delay = 1
	while not state.profile or #state.pending > 0 do
		if not state.player and #state.pending == 0 then break end
		if state.deadline and os.clock() >= state.deadline then break end
		while state.pending[1] and state.pending[1].timestamp < os.time() - Profile.receiptLifetime do
			local expired = table.remove(state.pending, 1)
			if expired.funnelStep then
				state.queuedSteps[expired.funnelStep] = nil
			else
				warn("Expired pending progression", state.key, expired.token)
			end
		end
		if state.profile and #state.pending == 0 then break end
		local batch = if state.profile then table.clone(state.pending) else {}
		local ok, result
		if state.profile then
			ok, result = pcall(save, state.key, batch)
		else
			ok, result = pcall(load, state.key)
		end
		state.failed = not ok
		if ok then
			for _, saved in ipairs(batch) do
				if saved.funnelStep then
					state.queuedSteps[saved.funnelStep] = nil
					if result.alphaReceipts and result.alphaReceipts[tostring(saved.funnelStep)] == saved.receipt then
						Analytics.funnel(state.player, saved.funnelStep)
					end
					continue
				end
				if saved.dismissTutorial or saved.audioPreference or saved.shop then continue end
				if saved.battle then
					state.lastSave = {sessionId = saved.sessionId, roundId = saved.roundId, battle = true,
						reward = result.receiptRewards[saved.token] or 0}
					continue
				end
				local first = result.puzzles[saved.puzzleId].discoveryToken == saved.token
				Analytics.event(state.player, if first then "ArtworkAdded" else "ArtworkRepeated", saved.mode, 1, saved.puzzleId)
				if result.puzzles[saved.puzzleId].collectionFinishToken == saved.token then
					Analytics.event(state.player, "CollectionCompleted", saved.mode, 1, saved.puzzleId)
				end
				state.lastSave = {
					sessionId = saved.sessionId, roundId = saved.roundId, reward = result.receiptRewards[saved.token] or 0,
					added = result.puzzles[saved.puzzleId].discoveryToken == saved.token,
					collectionComplete = result.puzzles[saved.puzzleId].collectionFinishToken == saved.token,
					personalBest = result.puzzles[saved.puzzleId].bestTokens ~= nil and result.puzzles[saved.puzzleId].bestTokens[saved.mode] == saved.token,
				}
			end
			local wasLoaded = state.profile ~= nil
			state.profile = result
			if not wasLoaded then
				local snapshot = table.clone(result)
				snapshot.economy = Profile.economy(result)
				pcall(Boards.submit, state.userId, snapshot, {})
			end
			for _, item in ipairs(batch) do
				if item.token then pcall(Boards.submit, state.userId, result, batch) break end
			end
			for _ = 1, #batch do table.remove(state.pending, 1) end
			delay = 1
			publish(state)
		else
			warn("Progress request failed", state.key, result)
			publish(state)
			local retryAt = os.clock() + delay
			repeat
				task.wait(1)
			until os.clock() >= retryAt or (state.deadline and os.clock() >= state.deadline)
			delay = math.min(delay * 2, 30)
		end
	end
	state.running = false
	if not state.player then
		if #state.pending > 0 then warn("Unsaved puzzle completions", state.key, #state.pending) end
		states[state.userId] = nil
	end
end

local function schedule(state)
	if state.running then return end
	state.running = true
	task.defer(run, state)
end

local function join(player)
	local userId = player.UserId
	local state = states[userId]
	if not state then
		state = { queuedSteps = {}, userId = userId, key = "user_" .. userId, pending = {} }
		states[userId] = state
	end
	state.player = player
	state.audioAck = {}
	state.deadline = nil
	schedule(state)
end

function PlayerData.start(event)
	remote = event
	Analytics.bind(function(player, step)
		local state = states[player.UserId]
		if not state or state.player ~= player or state.queuedSteps[step] then return end
		local profile = state.profile
		if profile then
			if not profile.alphaStep and next(profile.puzzles) then return end
			local expected = (profile.alphaStep or 0) + 1
			while state.queuedSteps[expected] do expected += 1 end
			if step ~= expected then return end
		end
		state.queuedSteps[step] = true
		table.insert(state.pending, {funnelStep = step, receipt = game:GetService("HttpService"):GenerateGUID(false), timestamp = os.time()})
		schedule(state)
	end)
	Players.PlayerAdded:Connect(join)
	Players.PlayerRemoving:Connect(function(player)
		local state = states[player.UserId]
		if not state or state.player ~= player then return end
		state.player = nil
		state.deadline = os.clock() + 25
		if not state.running then states[player.UserId] = nil end
	end)
	for _, player in ipairs(Players:GetPlayers()) do join(player) end
	game:BindToClose(function()
		closing = true
		local deadline = os.clock() + 25
		for _, state in pairs(states) do state.deadline = deadline end
		while os.clock() < deadline do
			local pending = false
			for _, state in pairs(states) do
				if #state.pending > 0 then pending = true break end
			end
			if not pending then return end
			task.wait(0.1)
		end
		for _, state in pairs(states) do
			if #state.pending > 0 then warn("Shutdown with pending progress", state.key, #state.pending) end
		end
	end)
end

-- A reserved arena can still be flushing a save when the lobby loads. Discard
-- a late read if a local update or a new connection has superseded it.
function PlayerData.refresh(player)
	local state = states[player.UserId]
	if mock or not state or state.player ~= player or state.running or not state.profile then return end
	if state.refreshing or os.clock() < (state.nextRefresh or 0) then return end
	state.nextRefresh = os.clock() + 5
	state.refreshing = true
	local before = state.profile
	task.spawn(function()
		local ok, latest = pcall(load, state.key)
		state.refreshing = false
		if not ok then
			warn("Museum refresh failed", state.key, latest)
			return
		end
		if state.player == player and state.profile == before and not state.running then
			state.profile = latest
			publish(state)
		end
	end)
end

function PlayerData.sync(player)
	local state = states[player.UserId]
	if state and state.player == player then publish(state) end
end

-- Only the owning player can request a bounded volume preference. The server
-- supplies the timestamp, and UpdateAsync merges independent channels.
function PlayerData.setAudio(player, value)
	local state = states[player.UserId]
	if closing or not state or state.player ~= player then return end
	local channel, level, requestId = value.channel, value.level, value.requestId
	if channel ~= "music" and channel ~= "effects" then return end
	if type(level) ~= "number" or not (level >= 0 and level <= 1) then return end
	if type(requestId) ~= "number" or requestId % 1 ~= 0 or requestId < 1 or requestId > 2^31 - 1 or requestId < (state.audioAck[channel] or 0) then return end
	if requestId == state.audioAck[channel] then publish(state) return end
	state.audioAck[channel] = requestId
	local currentLevel, changedAt = audioLevel(state, channel)
	if not state.profile or currentLevel ~= level then
		table.insert(state.pending, {
			audioPreference = channel, level = level, timestamp = os.time(),
			changedAt = math.max(workspace:GetServerTimeNow(), changedAt + 0.000001),
		})
		schedule(state)
	end
	publish(state)
end

-- This one-way preference shares the retry worker and cannot grant artwork.
function PlayerData.dismissTutorial(player)
	local state = states[player.UserId]
	if closing or not state or state.player ~= player or state.dismissRequested then return end
	if not state.profile or state.profile.tutorialDismissed or next(state.profile.puzzles) then return end
	state.dismissRequested = true
	table.insert(state.pending, { dismissTutorial = true, timestamp = os.time() })
	schedule(state)
	publish(state)
	return true
end

function PlayerData.shop(player, id, equip, unequip)
	local state = states[player.UserId]
	local item = Shop.get(id)
	if closing or not state or state.player ~= player or not state.profile or not item or item.currency ~= "PaintDrops" or (equip and item.collectionId) then return end
	if state.shopAt and os.clock() - state.shopAt < 0.5 then return end
	state.shopAt = os.clock()
	table.insert(state.pending, {shop = item, equip = equip, unequip = unequip, timestamp = os.time(), changedAt = workspace:GetServerTimeNow()})
	schedule(state)
	publish(state)
end

function PlayerData.canPlay(player, puzzleId)
	local puzzle = Catalog.get(puzzleId)
	if not puzzle then return false end
	local state = states[player.UserId]
	if not puzzle.unlockItem then return true end
	return state and state.profile and Profile.economy(state.profile).owned[puzzle.unlockItem] == true
end

local function reward(puzzleId)
	local puzzle = Catalog.get(puzzleId)
	return math.floor(puzzle.width * puzzle.height / 24) + ({Easy = 12, Medium = 20, Hard = 30})[puzzle.difficulty]
end

function PlayerData.battle(session, player, puzzleId, seconds, won, finished, tiles, total, partnerId)
	local state = states[player.UserId]
	if closing or not state or state.player ~= player or tiles < math.max(3, math.ceil(total * 0.08)) or seconds < 10 then return end
	local token = session.id .. ":" .. session.roundId
	table.insert(state.pending, {battle = true, sessionId = session.id, roundId = session.roundId, token = token, timestamp = os.time(), puzzleId = puzzleId, seconds = seconds,
		won = won, finished = finished, partnerId = partnerId, reward = math.floor(reward(puzzleId) * (if won then 1 else 0.5))})
	schedule(state)
	publish(state)
	return true
end

function PlayerData.complete(session, puzzleId, seconds, contributions, total)
	if closing or session.phase ~= "complete" then return end
	if session.mode ~= "Solo" and session.mode ~= "ClassicDuo" then return end
	local timestamp = os.time()
	local token = session.id .. ":" .. session.roundId
	local collection = {}
	for _, entry in ipairs(Catalog.list()) do
		if entry.collectionId == Catalog.get(puzzleId).collectionId then table.insert(collection, entry.id) end
	end
	for index, player in ipairs(session.players) do
		local state = states[player.UserId]
		if not state or state.player ~= player or player.Parent ~= Players then continue end
		if state.profile and state.profile.receipts[token] then continue end
		local queued = false
		for _, pending in ipairs(state.pending) do
			if pending.token == token then queued = true break end
		end
		if queued then continue end
		local partner = session.players[3 - index]
		table.insert(state.pending, {
			sessionId = session.id, roundId = session.roundId,
			token = token, timestamp = timestamp, puzzleId = puzzleId, mode = session.mode,
			collection = collection, seconds = seconds, partnerId = partner and partner.UserId,
			reward = if contributions and seconds >= 8 and (contributions[player.UserId] or 0) >= math.max(2, math.ceil((total or 1) * 0.05)) then reward(puzzleId) else 0,
		})
		schedule(state)
		publish(state)
	end
end

return PlayerData
