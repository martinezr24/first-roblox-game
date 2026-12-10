local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local shared = ReplicatedStorage:WaitForChild("Shared")
local puzzle = require(shared:WaitForChild("Puzzles"):WaitForChild("Axolotl16"))
local PuzzleState = require(shared:WaitForChild("PuzzleState"))
local MosaicHUD = require(script.Parent:WaitForChild("Modules"):WaitForChild("MosaicHUD"))
local state = PuzzleState.new(puzzle)
local tiles = workspace:WaitForChild("DuoMosaicWorld"):WaitForChild("Tiles")
local colors = {}
for _, color in ipairs(puzzle.colors) do colors[color.key] = color.color end

local cameraTween
local admiring = false
local tileTweens = {}
local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Include
params.FilterDescendantsInstances = { tiles }
local restartTile
local function restoreCamera()
	if cameraTween then cameraTween:Cancel() cameraTween = nil end
	if admiring then
		admiring = false
		local camera = workspace.CurrentCamera
		camera.CameraType = Enum.CameraType.Custom
		local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if humanoid then camera.CameraSubject = humanoid end
	end
end
local function admireCanvas()
	local camera = workspace.CurrentCamera
	local aspect = math.max(camera.ViewportSize.X / math.max(camera.ViewportSize.Y, 1), 0.2)
	local halfField = math.rad(camera.FieldOfView / 2)
	local distance = (puzzle.size * 4 / 2 + 6) / (math.tan(halfField) * math.min(aspect, 1))
	local center = Vector3.new(0, 5.9, 0)
	admiring = true
	camera.CameraType = Enum.CameraType.Scriptable
	cameraTween = TweenService:Create(camera, TweenInfo.new(2.2, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), {
		CFrame = CFrame.lookAt(center + Vector3.new(0, distance, 0), center, Vector3.new(0, 0, -1)),
	})
	cameraTween:Play()
end
local function resetTile(tile)
	if tileTweens[tile] then tileTweens[tile]:Cancel() tileTweens[tile] = nil end
	local row, column = tile:GetAttribute("Row"), tile:GetAttribute("Column")
	if not row or not column then return end
	local key = string.sub(puzzle.rows[row], column, column)
	tile.Color = if key == "." then puzzle.background else Color3.fromRGB(250, 247, 243)
	local number = tile:FindFirstChild("Number")
	if number then number.Enabled = true end
end
local hud
local function restart()
	restoreCamera()
	state:restart()
	for _, tile in ipairs(tiles:GetChildren()) do resetTile(tile) end
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	local hit = root and workspace:Raycast(root.Position, Vector3.new(0, -8, 0), params)
	restartTile = hit and hit.Instance or nil
	hud:update()
end
hud = MosaicHUD.mount(player:WaitForChild("PlayerGui"), puzzle, state, restart)
player.CharacterAdded:Connect(restoreCamera)

-- Check only the tile under the character, ten times per second. This handles
-- keyboard and touch movement without hundreds of Touched connections.
local elapsed = 0
RunService.Heartbeat:Connect(function(dt)
	elapsed += dt
	if elapsed < 0.1 or admiring then return end
	elapsed = 0
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not root or not humanoid or humanoid.Health <= 0 or humanoid.FloorMaterial == Enum.Material.Air then return end
	local hit = workspace:Raycast(root.Position, Vector3.new(0, -8, 0), params)
	if not hit then restartTile = nil return end
	local tile = hit.Instance
	if tile == restartTile then return end
	restartTile = nil
	local row, column = tile:GetAttribute("Row"), tile:GetAttribute("Column")
	if not row or not column then return end
	if state:paint(row, column) ~= "painted" then return end
	local key = string.sub(puzzle.rows[row], column, column)
	local number = tile:FindFirstChild("Number")
	if number then number.Enabled = false end
	-- A brief color bloom gives feedback without particles or extra parts.
	tile.Color = colors[key]:Lerp(Color3.new(1, 1, 1), 0.5)
	local tween = TweenService:Create(tile, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Color = colors[key] })
	tileTweens[tile] = tween
	tween:Play()
	hud:update()
	if state:isComplete() then admireCanvas() end
end)
