local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local player = Players.LocalPlayer
local shared = ReplicatedStorage:WaitForChild("Shared")
local puzzle = require(shared:WaitForChild("Puzzles"):WaitForChild("Axolotl16"))
local MosaicHUD = require(script.Parent:WaitForChild("Modules"):WaitForChild("MosaicHUD"))
local MosaicEffects = require(script.Parent:WaitForChild("Modules"):WaitForChild("MosaicEffects"))
local world = workspace:WaitForChild("DuoMosaicWorld")
world:WaitForChild("Ready")
local tiles = world:WaitForChild("Tiles")
local event = ReplicatedStorage:WaitForChild("MosaicRemotes"):WaitForChild("Session")
local effects = MosaicEffects.new(tiles, puzzle)
local currentState
local cameraTween
local admiring = false
local lastFinished = false
local seat = 0

local function restoreCamera()
	if cameraTween then
		cameraTween:Cancel()
		cameraTween = nil
	end
	if admiring then
		admiring = false
		local camera = workspace.CurrentCamera
		camera.CameraType = Enum.CameraType.Custom
		local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if humanoid then camera.CameraSubject = humanoid end
	end
end
local function admireCanvas()
	if admiring then return end
	local camera = workspace.CurrentCamera
	local aspect = math.max(camera.ViewportSize.X / math.max(camera.ViewportSize.Y, 1), 0.2)
	local distance = (puzzle.size * 4 / 2 + 6) / (math.tan(math.rad(camera.FieldOfView / 2)) * math.min(aspect, 1))
	local center = Vector3.new(0, 5.9, 0)
	admiring = true
	camera.CameraType = Enum.CameraType.Scriptable
	cameraTween = TweenService:Create(camera, TweenInfo.new(if effects.reduced then 0.5 else 2.2, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), {
		CFrame = CFrame.lookAt(center + Vector3.new(0, distance, 0), center, Vector3.new(0, 0, -1)),
	})
	cameraTween:Play()
end
local hud = MosaicHUD.mount(player:WaitForChild("PlayerGui"), puzzle, function(key)
	event:FireServer("select", key)
end, function()
	event:FireServer("restart")
end, function(soundEnabled, reduced)
	effects.soundEnabled = soundEnabled
	effects.reduced = reduced
	if currentState then effects:refreshHints(currentState, true) end
end)
player.CharacterAdded:Connect(function()
	restoreCamera()
	-- On respawn, keep the completion view if the session is still complete.
	if lastFinished and seat ~= 0 then task.defer(admireCanvas) end
end)
event.OnClientEvent:Connect(function(kind, data, column)
	if kind == "state" then
		currentState = data
		local previousSeat = seat
		seat = data.seat
		hud:update(data)
		effects:refreshHints(data)
		if data.finished and seat ~= 0 and (not lastFinished or previousSeat == 0) then
			admireCanvas()
		elseif not data.finished or seat == 0 then
			restoreCamera()
		end
		lastFinished = data.finished
	elseif kind == "paint" and type(data) == "number" and type(column) == "number" then
		effects:paint(data, column)
	end
end)
event:FireServer("ready")
