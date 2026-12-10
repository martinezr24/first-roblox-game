-- Lobby composition and session routing. Membership is assigned by the server.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Catalog = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("PuzzleCatalog"))
local server = script.Parent.Parent
local Island = require(script.Parent.MosaicIsland).create()
local LocalLauncher = require(server.Gameplay.LocalLauncher)
local LocalQueue = require(script.Parent.LocalQueue)
local Matchmaking = require(script.Parent.Matchmaking)
local settings = require(server.Infrastructure.PlaceConfig)
assert(Catalog.get(settings.InitialPuzzleId), "Invalid initial puzzle")
local reserved = not RunService:IsStudio() and settings.Launcher == "Reserved"
if reserved then
	assert(settings.LobbyPlaceId == game.PlaceId and settings.ArenaPlaceId > 0
		and settings.ArenaPlaceId ~= game.PlaceId, "Set the lobby and arena Place IDs")
end
local catalog = Catalog.list()
local remotes = Instance.new("Folder")
remotes.Name = "MosaicRemotes"
local event = Instance.new("RemoteEvent")
event.Name, event.Parent = "Session", remotes
local elapsed = 0
local localHost = LocalLauncher.new(event, settings.InitialPuzzleId, 4, function(slot)
	return Vector3.new(500 + (slot - 1) * 240, 0, 0)
end)
local matchmaking
local function plazaPosition(player)
	local number = math.abs(player.UserId)
	return Island.spawn + Vector3.new(((number % 3) - 1) * 5, 0, (math.floor(number / 3) % 2) * 5)
end
local function placeCharacter(player, character)
	if not character:WaitForChild("HumanoidRootPart", 10) or player.Character ~= character then return end
	local session = localHost:get(player)
	LocalLauncher.move(player, if session then session.world.spawnPosition else plazaPosition(player))
end
local function onPlayer(player)
	player.CharacterAdded:Connect(function(character) placeCharacter(player, character) end)
	if player.Character then task.spawn(placeCharacter, player, player.Character) end
end
local function lobbyState(message)
	return { phase = "lobby", sessionId = 0, seat = 0, roundId = 0, puzzleId = "", message = message or "Follow the mosaic paths to Classic Duo." }
end
local function closeSession(session, leaving, message)
	localHost:close(session)
	for _, member in ipairs(session.players) do
		if member ~= leaving and member.Parent == Players then
			LocalLauncher.move(member, plazaPosition(member))
			event:FireClient(member, "state", lobbyState(message))
		end
	end
end
local launcher = localHost
if reserved then
	launcher = require(script.Parent.ReservedLauncher).new(settings, function(player)
		matchmaking:open(player, "ClassicDuo", "The arena could not open. Join the queue to try again.")
		matchmaking:refresh()
	end)
end
matchmaking = Matchmaking.new(LocalQueue.new(), launcher, function(player, kind, data)
	event:FireClient(player, kind, data)
end)
Island.prompt.Triggered:Connect(function(player)
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if player.Parent == Players and root and humanoid and humanoid.Health > 0
		and (root.Position - Island.prompt.Parent.Position).Magnitude <= Island.prompt.MaxActivationDistance + 2 then
		matchmaking:open(player, "ClassicDuo")
	end
end)

Players.PlayerAdded:Connect(function(player)
	onPlayer(player)
	matchmaking:refresh()
end)
Players.PlayerRemoving:Connect(function(player)
	matchmaking:remove(player)
	if reserved then launcher:remove(player) end
	local session = localHost:get(player)
	if session then closeSession(session, player, "Your partner left. Find a new partner at Classic Duo.") end
	task.defer(matchmaking.refresh, matchmaking)
end)
for _, player in ipairs(Players:GetPlayers()) do onPlayer(player) end

event.OnServerEvent:Connect(function(player, action, value, clientSessionId)
	local session = localHost:get(player)
	if action == "sync" then
		event:FireClient(player, "catalog", catalog)
		event:FireClient(player, "state", if session then session:snapshot(player) else lobbyState())
		if not session then event:FireClient(player, "queue", matchmaking:snapshot(player)) end
		return
	end
	if action == "queueJoin" or action == "queueCancel" or action == "partyInvite"
		or action == "partyAccept" or action == "partyDecline" then
		matchmaking:action(player, action, value)
		return
	end
	if not session or clientSessionId ~= session.id then return end
	if action == "leave" then
		closeSession(session, nil, "Your pair returned to Mosaic Island.")
		matchmaking:refresh()
		matchmaking:step()
	else
		session:action(player, action, value)
	end
end)
remotes.Parent = ReplicatedStorage

RunService.Heartbeat:Connect(function(dt)
	localHost:step(dt)
	elapsed += dt
	if elapsed >= 0.25 then
		elapsed = 0
		matchmaking:step()
	end
end)
