local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local player = Players.LocalPlayer
local shared = ReplicatedStorage:WaitForChild("Shared")
local puzzle = require(shared:WaitForChild("Puzzles"):WaitForChild("Axolotl16"))
local MosaicHUD = require(script.Parent:WaitForChild("Modules"):WaitForChild("MosaicHUD"))
local tiles = workspace:WaitForChild("DuoMosaicWorld"):WaitForChild("Tiles")
local event = ReplicatedStorage:WaitForChild("MosaicRemotes"):WaitForChild("Session")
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
	cameraTween = TweenService:Create(camera, TweenInfo.new(2.2, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), {
		CFrame = CFrame.lookAt(center + Vector3.new(0, distance, 0), center, Vector3.new(0, 0, -1)),
	})
	cameraTween:Play()
end
local hud = MosaicHUD.mount(player:WaitForChild("PlayerGui"), puzzle, function(key)
	event:FireServer("select", key)
end, function()
	event:FireServer("restart")
end)
player.CharacterAdded:Connect(function()
	restoreCamera()
	-- On respawn, keep the completion view if the session is still complete.
	if lastFinished and seat ~= 0 then task.defer(admireCanvas) end
end)
event.OnClientEvent:Connect(function(kind, data, column)
	if kind == "state" then
		local previousSeat = seat
		seat = data.seat
		hud:update(data)
		if data.finished and seat ~= 0 and (not lastFinished or previousSeat == 0) then
			admireCanvas()
		elseif not data.finished or seat == 0 then
			restoreCamera()
		end
		lastFinished = data.finished
	elseif kind == "paint" and type(data) == "number" and type(column) == "number" then
		local tile = tiles:FindFirstChild(string.format("Tile_%02d_%02d", data, column))
		if tile then
			-- Local visual effect only; the server owns the actual tile color.
			local glow = Instance.new("Highlight")
			glow.Adornee = tile
			glow.FillColor = Color3.new(1, 1, 1)
			glow.FillTransparency = 0.45
			glow.OutlineTransparency = 1
			glow.DepthMode = Enum.HighlightDepthMode.Occluded
			glow.Parent = tile
			TweenService:Create(glow, TweenInfo.new(0.35), { FillTransparency = 1 }):Play()
			Debris:AddItem(glow, 0.4)
		end
	end
end)
event:FireServer("ready")
