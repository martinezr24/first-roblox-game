-- The world and collision are server-created; puzzle state is managed separately.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Lighting = game:GetService("Lighting")
local puzzle = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Puzzles"):WaitForChild("Axolotl16"))
local TILE_SIZE, TOP = 4, 5
local width = puzzle.size * TILE_SIZE
local world = Instance.new("Model")
world.Name = "DuoMosaicWorld"
world.Parent = workspace

local function part(name, size, position, color, parent)
	local object = Instance.new("Part")
	object.Name = name
	object.Size = size
	object.Position = position
	object.Color = color
	object.Anchored = true
	object.Material = Enum.Material.SmoothPlastic
	object.TopSurface = Enum.SurfaceType.Smooth
	object.BottomSurface = Enum.SurfaceType.Smooth
	object.Parent = parent or world
	return object
end

-- A raised garden keeps the canvas above the default Baseplate.
part("Garden", Vector3.new(120, 4, 120), Vector3.new(0, TOP - 2, 0), Color3.fromRGB(198, 220, 195))
part("CanvasFrame", Vector3.new(width + 3, 0.5, width + 3), Vector3.new(0, TOP + 0.25, 0), Color3.fromRGB(192, 169, 149))
local tiles = Instance.new("Folder")
tiles.Name = "Tiles"
tiles.Parent = world
for row = 1, puzzle.size do
	for column = 1, puzzle.size do
		local key = string.sub(puzzle.rows[row], column, column)
		local x = (column - (puzzle.size + 1) / 2) * TILE_SIZE
		local z = (row - (puzzle.size + 1) / 2) * TILE_SIZE
		local tile = part(string.format("Tile_%02d_%02d", row, column), Vector3.new(TILE_SIZE - 0.06, 0.4, TILE_SIZE - 0.06), Vector3.new(x, TOP + 0.7, z), if key == "." then puzzle.background else Color3.fromRGB(250, 247, 243), tiles)
		tile:SetAttribute("Row", row)
		tile:SetAttribute("Column", column)
		if key ~= "." then
			local surface = Instance.new("SurfaceGui")
			surface.Name = "Number"
			surface.Face = Enum.NormalId.Top
			surface.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
			surface.PixelsPerStud = 24
			surface.LightInfluence = 0
			surface.Parent = tile
			local label = Instance.new("TextLabel")
			label.BackgroundTransparency = 1
			label.Size = UDim2.fromScale(1, 1)
			label.Text = key
			label.TextColor3 = Color3.fromRGB(110, 103, 110)
			label.Font = Enum.Font.GothamBold
			label.TextScaled = true
			label.Parent = surface
			local constraint = Instance.new("UITextSizeConstraint")
			constraint.MaxTextSize = 52
			constraint.Parent = label
		end
	end
end

-- Low-poly garden accents are well clear of the walking area.
for _, x in ipairs({-49, 49}) do
	for _, z in ipairs({-47, 0, 47}) do
		part("TreeTrunk", Vector3.new(2, 6, 2), Vector3.new(x, TOP + 3, z), Color3.fromRGB(177, 143, 122))
		local crown = part("TreeCrown", Vector3.new(8, 8, 8), Vector3.new(x, TOP + 9, z), Color3.fromRGB(173, 207, 178))
		crown.Shape = Enum.PartType.Ball
		crown.CanCollide = false
	end
end
local spawn = Instance.new("SpawnLocation")
spawn.Name = "MosaicSpawn"
spawn.Size = Vector3.new(8, 0.4, 8)
spawn.Position = Vector3.new(0, TOP + 0.2, 43)
spawn.Color = Color3.fromRGB(238, 218, 211)
spawn.Material = Enum.Material.SmoothPlastic
spawn.Anchored = true
spawn.Neutral = true
spawn.Parent = world
Lighting.ClockTime = 14
Lighting.Ambient = Color3.fromRGB(165, 158, 164)
Lighting.OutdoorAmbient = Color3.fromRGB(175, 183, 172)

-- Override any other spawn locations in an existing place.
local function onCharacter(character)
	local root = character:WaitForChild("HumanoidRootPart", 10)
	if root then
		character:PivotTo(CFrame.lookAt(Vector3.new(0, TOP + 4, 43), Vector3.new(0, TOP + 4, 0)))
	end
end
local function onPlayer(player)
	player.CharacterAdded:Connect(onCharacter)
	if player.Character then task.spawn(onCharacter, player.Character) end
end
Players.PlayerAdded:Connect(onPlayer)
for _, player in ipairs(Players:GetPlayers()) do onPlayer(player) end
local ready = Instance.new("BoolValue")
ready.Name = "Ready"
ready.Value = true
ready.Parent = world
