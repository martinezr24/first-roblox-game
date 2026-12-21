local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local HttpService = game:GetService("HttpService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Catalog = require(Shared.PuzzleCatalog)
local Modes = require(Shared.ModeConfig)
local server = script.Parent.Parent
local MatchConfig = require(server.Gameplay.MatchConfig)
local LocalLauncher = require(server.Gameplay.LocalLauncher)
local Character = require(server.Gameplay.ArenaCharacter)
local BattleSession = require(server.Gameplay.BattleSession)
local settings = require(server.Infrastructure.PlaceConfig)
local PlayerData = require(server.Infrastructure.PlayerData)
local requests = require(server.Infrastructure.SessionRequests).new()
local preview = RunService:IsStudio()
local previewMode = settings.StudioArenaMode
local legalDestination = settings.Launcher == "Reserved" and settings.UniverseId == game.GameId
	and settings.ArenaPlaceId == game.PlaceId and settings.LobbyPlaceId > 0
	and settings.LobbyPlaceId ~= game.PlaceId and game.PrivateServerId ~= "" and game.PrivateServerOwnerId == 0
local Handoff, Transfer
if not preview and legalDestination then
	Handoff = require(server.Infrastructure.MatchHandoff)
	Transfer = require(server.Infrastructure.TeleportTransfer)
end

local MosaicWorld = require(server.Gameplay.MosaicWorld)
-- Build the actual painting island's geometry before waiting for the roster.
-- The session will replace this shell at the same coordinates when it starts.
local arrivalWorld = MosaicWorld.create(Vector3.zero, "Arrival")
local arrivalPosition = arrivalWorld.spawnPosition
local arenaSpawn = Instance.new("SpawnLocation")
arenaSpawn.Name, arenaSpawn.Size = "PaintingIslandSpawn", Vector3.new(12, 0.2, 8)
arenaSpawn.Position = arrivalPosition - Vector3.new(0, 3.8, 0)
arenaSpawn.Anchored, arenaSpawn.Neutral, arenaSpawn.Duration = true, true, 0
arenaSpawn.Transparency, arenaSpawn.CanCollide, arenaSpawn.CanTouch, arenaSpawn.CanQuery = 1, false, false, false
arenaSpawn.Parent = workspace
local stage, landingPosition

local function openReturnGarden()
	if not stage then stage, landingPosition = MosaicWorld.createLanding() end
end

local function removeArrivalWorld()
	if arrivalWorld then
		arrivalWorld:destroy()
		arrivalWorld = nil
	end
end

local remotes = Instance.new("Folder")
remotes.Name = "MosaicRemotes"
local event = Instance.new("RemoteEvent")
event.Name, event.Parent = "Session", remotes
PlayerData.start(event)
local host = LocalLauncher.new(event, settings.InitialPuzzleId, 1, function() return Vector3.zero end)
local config, active
local booting, starting, closed = true, false, false
local notices, admitted, saveRetryGroup, returnAttempts = {}, {}, {}, {}

local function sendStatus(player, message, buttonText)
	local status = { phase = "arenaWait", seat = 0, sessionId = 0, roundId = 0, puzzleId = "",
		mode = if config then config.mode elseif preview then previewMode else nil,
		message = message, arenaButton = buttonText,
		returnGarden = stage ~= nil and player.RespawnLocation == stage }
	notices[player] = status
	event:FireClient(player, "state", status)
end

local function returnGroup(members, message, context)
	for index = #members, 1, -1 do
		if members[index].Parent ~= Players then table.remove(members, index) end
	end
	if #members == 0 then return end
	openReturnGarden()
	if not active then arenaSpawn.Enabled = false end
	for index, player in ipairs(members) do
		saveRetryGroup[player], returnAttempts[player] = nil, nil
		player.RespawnLocation = stage
		local position = Character.seatPosition(landingPosition, index, #members)
		LocalLauncher.move(player, position)
		sendStatus(player, message, if preview then "Start another preview" else nil)
		event:FireClient(player, "cameraReset", position)
	end
	if preview then return end
	-- Give a just-finished round time to reach the store before the lobby reads it.
	local deadline = os.clock() + 6
	for _, player in ipairs(members) do
		while (PlayerData.pending(player) or PlayerData.pendingAudio(player)) and os.clock() < deadline do task.wait(0.1) end
	end
	for index = #members, 1, -1 do
		if members[index].Parent ~= Players then table.remove(members, index) end
	end
	if #members == 0 then return end
	-- Keep a completed Duo's pending writes in the arena during a temporary
	-- outage. Returning while writes are unacknowledged risks stale progress.
	if config and config.mode == "ClassicDuo" then
		for _, player in ipairs(members) do
			if PlayerData.pendingCompletion(player) then
				for _, member in ipairs(members) do
					saveRetryGroup[member] = members
					sendStatus(member, "Artwork is still saving. Try returning again in a moment.", "Retry return to lobby")
				end
				return
			end
		end
	end
	context = context or { failed = {} }
	for _, player in ipairs(members) do context.failed[player] = nil end
	local pair = config and MatchConfig.partyFor(config, members[1].UserId)
	if not context.key and #members == 2 and pair and table.find(pair, members[2].UserId) then
		context.key = "party-" .. HttpService:GenerateGUID(false)
		context.pair = pair
	end
	local attemptedTarget = context.targetServerId
	local function failed(player, reason, options)
		warn("Arena return failed", player.UserId, reason)
		if player.Parent ~= Players then return end
		-- Roblox supplies the actual destination instance for failed group
		-- teleports. Retry into that lobby using the same trusted return key.
		if attemptedTarget then
			context.targetServerId = nil
		elseif options and type(options.ServerInstanceId) == "string" and options.ServerInstanceId ~= "" then
			context.targetServerId = options.ServerInstanceId
		end
		context.failed[player] = true
		returnAttempts[player] = context
		sendStatus(player, "The lobby could not open. Try returning again.", "Retry return to lobby")
	end
	if context.key then
		local ok = pcall(Handoff.write, {
			matchId = context.key, userIds = context.pair, expiresAt = os.time() + 90,
		})
		if ok then
			context.recordWritten = true
		elseif not context.recordWritten then
			-- A temporary store failure should not prevent players from leaving.
			-- The group still travels together and can re-form in the lobby.
			warn("Party return record unavailable; returning the group together")
			context.key, context.pair = nil, nil
		end
	end
	if not Transfer.send(settings.LobbyPlaceId, members, nil, failed, context.key, attemptedTarget) then
		for _, player in ipairs(members) do failed(player, "Return unavailable") end
	end
end

local function returnRoster(members, message)
	if not config or config.mode ~= "MosaicBattle" then returnGroup(members, message) return end
	local remaining = table.clone(members)
	while #remaining > 0 do
		local player = table.remove(remaining, 1)
		local group = {player}
		local pair = config and MatchConfig.partyFor(config, player.UserId)
		if pair then
			for index, other in ipairs(remaining) do
				if table.find(pair, other.UserId) then
					table.insert(group, table.remove(remaining, index))
					break
				end
			end
		end
		-- Each party has its own return key and group teleport.
		task.spawn(returnGroup, group, message)
	end
end

local function finish(leaving, message)
	if closed then return end
	closed = true
	removeArrivalWorld()
	if active then
		host:close(active)
		active = nil
	end
	local members = {}
	for _, player in ipairs(Players:GetPlayers()) do
		if player ~= leaving and admitted[player] then table.insert(members, player) end
	end
	returnRoster(members, message)
end

local function tryStart()
	if booting or starting or closed or active then return end
	local members = {}
	if preview then
		local count = Modes.enabled[previewMode].requiredPlayers
		for _, player in ipairs(Players:GetPlayers()) do
			if player.Parent == Players and admitted[player] then table.insert(members, player) end
			if #members == count then break end
		end
		if #members ~= count then return end
		config = MatchConfig.fromPlayers(HttpService:GenerateGUID(false), previewMode, if previewMode == "MosaicBattle" then BattleSession.pickPuzzle(nil) else settings.InitialPuzzleId, members)
	else
		if not config then return end
		for _, id in ipairs(config.userIds) do
			local player = Players:GetPlayerByUserId(id)
			if not player or not admitted[player] then return end
			table.insert(members, player)
		end
	end
	starting = true
	if not preview then
		local ok, record = pcall(Handoff.claim, config.matchId, game.JobId)
		if not ok or not MatchConfig.validate(record) or record.jobId ~= game.JobId
			or record.matchId ~= config.matchId or record.arenaPlaceId ~= game.PlaceId
			or record.lobbyPlaceId ~= settings.LobbyPlaceId or closed then
			finish(nil, "The match could not be verified. Returning to Mosaic Island.")
			return
		end
		config = record
	end
	if not host:startConfigured(config, members) then
		finish(nil, "The match could not start.")
		return
	end
	active = host:get(members[1])
	removeArrivalWorld()
	arenaSpawn.Enabled = true
	for _, member in ipairs(members) do member.RespawnLocation = arenaSpawn end
	if stage then
		stage.Parent:Destroy()
		stage, landingPosition = nil, nil
	end
	starting = false
end

local function admit(player)
	if admitted[player] or player.Parent ~= Players then return end
	if not preview then
		local origin = player:GetJoinData()
		if not config or not MatchConfig.contains(config, player.UserId)
			or origin.SourcePlaceId ~= settings.LobbyPlaceId or origin.SourceGameId ~= game.GameId then
			player:Kick("Open a studio from Mosaic Island to enter an arena.")
			return
		end
		if closed or active then
			returnGroup({player}, "This match has ended. Returning to Mosaic Island.")
			return
		end
	elseif active then
		sendStatus(player, "This preview is already active.")
		return
	end
	admitted[player] = true
	if not preview then
		task.delay(8, PlayerData.refresh, player)
		task.delay(32, PlayerData.refresh, player)
	end
	player.RespawnLocation = arenaSpawn
	local function positionArrival(character)
		if character:WaitForChild("HumanoidRootPart", 10) and player.Character == character and admitted[player] then
			local session = host:get(player)
			if session and session.spawnPlayer then
				session:spawnPlayer(player)
			else
				local returning = stage ~= nil and player.RespawnLocation == stage
				local position = if session then session.world.spawnPosition elseif returning then landingPosition else arrivalPosition
				-- The reserved roster already defines seats before both players arrive.
				if not session and not preview and config and config.mode ~= "MosaicBattle" then
					local index = table.find(config.userIds, player.UserId)
					if index then position = Character.seatPosition(position, index, #config.userIds) end
				end
				LocalLauncher.move(player, position)
				event:FireClient(player, "cameraReset", position)
			end
		end
	end
	player.CharacterAdded:Connect(positionArrival)
	local mode = if preview then previewMode else config.mode
	if player.Character and mode ~= "MosaicBattle" then task.spawn(positionArrival, player.Character) end
	if not closed then
		sendStatus(player, if mode == "Solo" then "Opening your studio…" elseif mode == "MosaicBattle" then "Waiting for all four Battle players…" else "Waiting for players to arrive.")
	end
	tryStart()
end

Players.PlayerAdded:Connect(function(player)
	if not booting then admit(player) end
end)
local function leaveBattle(player, voluntary)
	local session = host:get(player)
	if not session or session.mode ~= "MosaicBattle" then return false end
	local group = if voluntary then host:partyGroup(player) else {player}
	for _, member in ipairs(group) do host:departBattle(member) end
	local remaining = false
	for _, member in ipairs(session.players) do
		if host:get(member) == session then remaining = true break end
	end
	if not remaining then
		active, closed = nil, true
		arenaSpawn.Enabled = false
		if preview then
			for member in pairs(admitted) do sendStatus(member, "Battle preview ended.", "Start another preview") end
		end
	end
	if voluntary then
		if preview then
			openReturnGarden()
			for index, member in ipairs(group) do
				member.RespawnLocation = stage
				local position = Character.seatPosition(landingPosition, index, #group)
				LocalLauncher.move(member, position)
				sendStatus(member, if remaining then "Waiting for the other players to leave the preview." else "Battle preview ended.", if remaining then nil else "Start another preview")
				event:FireClient(member, "cameraReset", position)
			end
		else
			for _, member in ipairs(group) do admitted[member] = nil end
			returnGroup(group, "Returning to Mosaic Island…")
		end
	end
	return true
end
Players.PlayerRemoving:Connect(function(player)
	requests:remove(player)
	local attempt = returnAttempts[player]
	if attempt then attempt.failed[player] = nil end
	saveRetryGroup[player], returnAttempts[player] = nil, nil
	local wasAdmitted = admitted[player]
	admitted[player], notices[player] = nil, nil
	if leaveBattle(player, false) then return end
	if wasAdmitted and (host:get(player) or (not preview and not active)) then
		finish(player, "A player left. Returning to Mosaic Island.")
	elseif preview and wasAdmitted then
		task.defer(tryStart)
	end
end)
event.OnServerEvent:Connect(function(player, action, value, sessionId)
	if player.Parent ~= Players or not requests:allow(player, action, value, sessionId) then return end
	if action == "audioPreference" then
		PlayerData.setAudio(player, value)
		return
	end
	local session = host:get(player)
	if action == "sync" then
		PlayerData.sync(player)
		event:FireClient(player, "catalog", Catalog.list())
		event:FireClient(player, "state", if session then session:snapshot(player) else notices[player] or {
			phase = "arenaWait", seat = 0, sessionId = 0, roundId = 0, puzzleId = "", message = "Opening the arena…",
		})
	elseif action == "arenaReturn" and not session and notices[player] and notices[player].arenaButton then
		if preview and admitted[player] and not active then
			closed, starting = false, false
			for member in pairs(admitted) do
				sendStatus(member, if previewMode == "Solo" then "Opening your studio…" elseif previewMode == "MosaicBattle" then "Waiting for all four Battle players…" else "Waiting for your partner to arrive.")
			end
			tryStart()
		elseif not preview then
			local context = returnAttempts[player]
			if context then
				local group = {}
				for member in pairs(context.failed) do
					if member.Parent == Players and returnAttempts[member] == context then table.insert(group, member) end
				end
				returnGroup(group, "Returning to Mosaic Island…", context)
			else
				local group = saveRetryGroup[player]
				returnGroup(if group then table.clone(group) else {player}, "Returning to Mosaic Island…")
			end
		end
	elseif session and sessionId == session.id then
		if action == "leave" then
			if leaveBattle(player, true) then return end
			finish(nil, if preview then "Arena preview ended." else "Returning to Mosaic Island…")
		else
			session:action(player, action, value)
		end
	end
end)
remotes.Parent = Shared.Parent
RunService.Heartbeat:Connect(function(dt) host:step(dt) end)

if preview then
	assert(Catalog.get(settings.InitialPuzzleId), "Invalid initial puzzle")
	assert(Modes.enabled[previewMode] ~= nil, "Invalid Studio arena preview mode")
elseif Handoff then
	local ok, record
	for attempt = 1, 3 do
		ok, record = pcall(Handoff.read, game.PrivateServerId)
		if ok then break end
		if attempt < 3 then task.wait(attempt) end
	end
	if ok and MatchConfig.validate(record) and (not record.canceled or record.mode == "MosaicBattle") and record.matchId == game.PrivateServerId
		and record.lobbyPlaceId == settings.LobbyPlaceId and record.arenaPlaceId == game.PlaceId
		and type(record.expiresAt) == "number" and record.expiresAt > os.time()
		and (not record.jobId or record.jobId == game.JobId) then
		config = record
		if record.canceled then
			-- A roster member arriving after a partial Battle teleport can safely
			-- return to the lobby. The canceled ticket can never start a session.
			closed = true
			removeArrivalWorld()
		end
	end
end
booting = false
for _, player in ipairs(Players:GetPlayers()) do admit(player) end
if not preview then
	task.delay(45, function()
		if not active then finish(nil, "The full group did not arrive. Returning to Mosaic Island.") end
	end)
end
