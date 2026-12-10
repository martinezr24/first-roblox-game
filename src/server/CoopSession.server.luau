-- Lobby composition and session routing. Membership is assigned by the server.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Catalog = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("PuzzleCatalog"))
local Island = require(script.Parent:WaitForChild("Modules"):WaitForChild("MosaicIsland")).create()
local modules = script.Parent:WaitForChild("Modules")
local PaintingSession = require(modules.PaintingSession)
local LocalQueue = require(modules.LocalQueue)
local Matchmaking = require(modules.Matchmaking)
local catalog = Catalog.list()
local remotes = Instance.new("Folder")
remotes.Name = "MosaicRemotes"
local event = Instance.new("RemoteEvent")
event.Name, event.Parent = "Session", remotes
local byPlayer, sessions, occupiedSlots = {}, {}, {}
local nextSessionId, elapsed = 0, 0
local MAX_SESSIONS = 4
local function freeSlot()
	for i = 1, MAX_SESSIONS do if not occupiedSlots[i] then return i end end
	return nil
end
local function plazaPosition(player)
	local number = math.abs(player.UserId)
	return Island.spawn + Vector3.new(((number % 3) - 1) * 5, 0, (math.floor(number / 3) % 2) * 5)
end
local function placePlayer(player, position)
	local character = player and player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if root then
		character:PivotTo(CFrame.lookAt(position, position + Vector3.new(0, 0, -1)))
		root.AssemblyLinearVelocity = Vector3.zero
		root.AssemblyAngularVelocity = Vector3.zero
	end
end
local function placeCharacter(player, character)
	if not character:WaitForChild("HumanoidRootPart", 10) or player.Character ~= character then return end
	local session = byPlayer[player]
	placePlayer(player, if session then session.world.spawnPosition else plazaPosition(player))
end
local function onPlayer(player)
	player.CharacterAdded:Connect(function(character) placeCharacter(player, character) end)
	if player.Character then task.spawn(placeCharacter, player, player.Character) end
end
local function lobbyState(message)
	return { phase = "lobby", sessionId = 0, seat = 0, roundId = 0, puzzleId = "", message = message or "Follow the mosaic paths to Classic Duo." }
end
local function closeSession(session, leaving, message)
	if not sessions[session.id] then return end
	sessions[session.id] = nil
	occupiedSlots[session.slot] = nil
	for _, member in ipairs(session.players) do
		if byPlayer[member] == session then byPlayer[member] = nil end
	end
	-- Clear membership first so respawns and later inputs cannot reach this session.
	for _, member in ipairs(session.players) do
		if member ~= leaving and member.Parent == Players then
			placePlayer(member, plazaPosition(member))
			event:FireClient(member, "state", lobbyState(message))
		end
	end
	session:destroy()
end
-- Session-host interface. A future reserved-server host can replace this adapter.
local host = {}
function host:get(player)
	return byPlayer[player]
end
function host:start(mode, members)
	-- PaintingSession currently supports Classic Duo only.
	if mode ~= "ClassicDuo" or #members ~= 2 then return false end
	local first, second = members[1], members[2]
	if first == second or byPlayer[first] or byPlayer[second] or first.Parent ~= Players or second.Parent ~= Players then return false end
	local slot = freeSlot()
	if not slot then return false end
	nextSessionId += 1
	local session = PaintingSession.new(nextSessionId, Vector3.new(500 + (slot - 1) * 240, 0, 0), first, second, event)
	session.slot = slot
	occupiedSlots[slot], sessions[session.id] = true, session
	byPlayer[first], byPlayer[second] = session, session
	placePlayer(first, session.world.spawnPosition + Vector3.new(-4, 0, 0))
	placePlayer(second, session.world.spawnPosition + Vector3.new(4, 0, 0))
	session:broadcast()
	return true
end

local matchmaking = Matchmaking.new(LocalQueue.new(), host, function(player, kind, data)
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
	local session = byPlayer[player]
	if session then closeSession(session, player, "Your partner left. Find a new partner at Classic Duo.") end
	task.defer(matchmaking.refresh, matchmaking)
end)
for _, player in ipairs(Players:GetPlayers()) do onPlayer(player) end

event.OnServerEvent:Connect(function(player, action, value, clientSessionId)
	local session = byPlayer[player]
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
	for _, session in pairs(sessions) do session:step(dt) end
	elapsed += dt
	if elapsed >= 0.25 then
		elapsed = 0
		matchmaking:step()
	end
end)
