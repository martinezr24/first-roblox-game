local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local HttpService = game:GetService("HttpService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Catalog = require(Shared.PuzzleCatalog)
local Modes = require(Shared.ModeConfig)
local server = script.Parent.Parent
local MatchConfig = require(server.Gameplay.MatchConfig)
local LocalLauncher = require(server.Gameplay.LocalLauncher)
local BattleSession = require(server.Gameplay.BattleSession)
local random = Random.new()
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

local stage = Instance.new("SpawnLocation")
stage.Name = "ArenaArrival"
stage.Size = Vector3.new(22, 1, 13)
stage.Position = Vector3.new(0, 4.55, 43)
stage.Color = Color3.fromRGB(207, 226, 204)
stage.Anchored, stage.Neutral, stage.Parent = true, true, workspace

local remotes = Instance.new("Folder")
remotes.Name = "MosaicRemotes"
local event = Instance.new("RemoteEvent")
event.Name, event.Parent = "Session", remotes
PlayerData.start(event)
local host = LocalLauncher.new(event, settings.InitialPuzzleId, 1, function() return Vector3.zero end)
local config, active
local booting, starting, closed = true, false, false
local notices, admitted = {}, {}

local function sendStatus(player, message, buttonText)
	local status = { phase = "arenaWait", seat = 0, sessionId = 0, roundId = 0, puzzleId = "",
		mode = if config then config.mode elseif preview then previewMode else nil,
		message = message, arenaButton = buttonText }
	notices[player] = status
	event:FireClient(player, "state", status)
end

local function returnGroup(members, message)
	if #members == 0 then return end
	for _, player in ipairs(members) do
		LocalLauncher.move(player, Vector3.new(0, 9, 43))
		sendStatus(player, message, if preview then "Start another preview" else nil)
	end
	if preview then return end
	-- Give a just-finished round time to reach the store before the lobby reads it.
	local deadline = os.clock() + 6
	for _, player in ipairs(members) do
		while PlayerData.pending(player) and os.clock() < deadline do task.wait(0.1) end
	end
	for index = #members, 1, -1 do
		if members[index].Parent ~= Players then table.remove(members, index) end
	end
	if #members == 0 then return end
	local function failed(player, reason)
		warn("Arena return failed", player.UserId, reason)
		sendStatus(player, "The lobby could not open. Try returning again.", "Return to plaza")
	end
	local partyReturn
	if #members == 2 and config and config.mode == "ClassicDuo" and config.paired then
		local key = "party-" .. HttpService:GenerateGUID(false)
		local ok = pcall(Handoff.write, {
			matchId = key, userIds = config.userIds, expiresAt = os.time() + 90,
		})
		if ok then partyReturn = key end
	end
	if not Transfer.send(settings.LobbyPlaceId, members, nil, failed, partyReturn) then
		for _, player in ipairs(members) do failed(player, "Return unavailable") end
	end
end

local function finish(leaving, message)
	if closed then return end
	closed = true
	if active then
		host:close(active)
		active = nil
	end
	local members = {}
	for _, player in ipairs(Players:GetPlayers()) do
		if player ~= leaving and admitted[player] then table.insert(members, player) end
	end
	returnGroup(members, message)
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
		config = MatchConfig.fromPlayers(HttpService:GenerateGUID(false), previewMode, if previewMode == "MosaicBattle" then BattleSession.pickPuzzle(nil, random) else settings.InitialPuzzleId, members)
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
	player.RespawnLocation = stage
	player.CharacterAdded:Connect(function(character)
		if character:WaitForChild("HumanoidRootPart", 10) and player.Character == character then
			local session = host:get(player)
			if session and session.spawnPlayer then
				session:spawnPlayer(player)
			else
				LocalLauncher.move(player, if session then session.world.spawnPosition else Vector3.new(0, 9, 43))
			end
		end
	end)
	if not closed then
		local mode = if preview then previewMode else config.mode
		sendStatus(player, if mode == "Solo" then "Opening your studio…" else "Waiting for players to arrive.")
	end
	tryStart()
end

Players.PlayerAdded:Connect(function(player)
	if not booting then admit(player) end
end)
local function leaveBattle(player, voluntary)
	if not host:departBattle(player) then return false end
	local remaining = false
	for _, member in ipairs(active.players) do
		if host:get(member) == active then remaining = true break end
	end
	if not remaining then
		active, closed = nil, true
		if preview then
			for member in pairs(admitted) do
				sendStatus(member, "Battle preview ended.", "Start another preview")
			end
		end
	end
	if voluntary then
		if preview then
			LocalLauncher.move(player, Vector3.new(0, 9, 43))
			sendStatus(player, if remaining then "Waiting for the other players to leave the preview." else "Battle preview ended.",
				if remaining then nil else "Start another preview")
		else
			admitted[player] = nil
			returnGroup({player}, "Returning to Mosaic Island…")
		end
	end
	return true
end
Players.PlayerRemoving:Connect(function(player)
	requests:remove(player)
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
				sendStatus(member, if previewMode == "Solo" then "Opening your studio…" else "Waiting for your partner to arrive.")
			end
			tryStart()
		elseif not preview then
			returnGroup({player}, "Returning to Mosaic Island…")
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
	if ok and MatchConfig.validate(record) and not record.canceled and record.matchId == game.PrivateServerId
		and record.lobbyPlaceId == settings.LobbyPlaceId and record.arenaPlaceId == game.PlaceId
		and type(record.expiresAt) == "number" and record.expiresAt > os.time()
		and (not record.jobId or record.jobId == game.JobId) then config = record end
end
booting = false
for _, player in ipairs(Players:GetPlayers()) do admit(player) end
if not preview then
	task.delay(45, function()
		if not active then finish(nil, "The full group did not arrive. Returning to Mosaic Island.") end
	end)
end
