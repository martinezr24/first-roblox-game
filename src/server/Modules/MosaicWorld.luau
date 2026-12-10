local Players = game:GetService("Players")
local Lighting = game:GetService("Lighting")
local MosaicWorld = {}
local TOP, CANVAS = 5, 64
local function part(name, size, position, color, parent)
	local object = Instance.new("Part")
	object.Name, object.Size, object.Position, object.Color = name, size, position, color
	object.Anchored = true
	object.Material = Enum.Material.SmoothPlastic
	object.TopSurface, object.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	object.Parent = parent
	return object
end
function MosaicWorld.create()
	local self = {}
	local world = Instance.new("Model")
	world.Name = "DuoMosaicWorld"
	world.Parent = workspace
	self.instance = world
	part("Garden", Vector3.new(120, 4, 120), Vector3.new(0, TOP - 2, 0), Color3.fromRGB(198, 220, 195), world)
	part("CanvasFrame", Vector3.new(CANVAS + 3, 0.5, CANVAS + 3), Vector3.new(0, TOP + 0.25, 0), Color3.fromRGB(192, 169, 149), world)
	for _, x in ipairs({-49, 49}) do
		for _, z in ipairs({-47, 0, 47}) do
			part("TreeTrunk", Vector3.new(2, 6, 2), Vector3.new(x, TOP + 3, z), Color3.fromRGB(177, 143, 122), world)
			local crown = part("TreeCrown", Vector3.new(8, 8, 8), Vector3.new(x, TOP + 9, z), Color3.fromRGB(173, 207, 178), world)
			crown.Shape, crown.CanCollide = Enum.PartType.Ball, false
		end
	end
	local spawn = Instance.new("SpawnLocation")
	spawn.Name, spawn.Size, spawn.Position = "MosaicSpawn", Vector3.new(8, 0.4, 8), Vector3.new(0, TOP + 0.2, 43)
	spawn.Color, spawn.Material = Color3.fromRGB(238, 218, 211), Enum.Material.SmoothPlastic
	spawn.Anchored, spawn.Neutral, spawn.Parent = true, true, world
	Lighting.ClockTime = 14
	Lighting.Ambient, Lighting.OutdoorAmbient = Color3.fromRGB(165, 158, 164), Color3.fromRGB(175, 183, 172)
	local function characterAdded(character)
		if character:WaitForChild("HumanoidRootPart", 10) then
			character:PivotTo(CFrame.lookAt(Vector3.new(0, TOP + 4, 43), Vector3.new(0, TOP + 4, 0)))
		end
	end
	local function playerAdded(player)
		player.CharacterAdded:Connect(characterAdded)
		if player.Character then task.spawn(characterAdded, player.Character) end
	end
	Players.PlayerAdded:Connect(playerAdded)
	for _, player in ipairs(Players:GetPlayers()) do playerAdded(player) end

	function self:build(puzzle, roundId)
		if self.board then self.board:Destroy() end
		local board = Instance.new("Model")
		board.Name = "Board_" .. roundId
		local tiles = Instance.new("Folder")
		tiles.Name, tiles.Parent = "Tiles", board
		local step = CANVAS / math.max(puzzle.width, puzzle.height)
		local boardWidth, boardHeight = step * puzzle.width, step * puzzle.height
		-- Top-face SurfaceGuis map their horizontal axis along local -Z. Rotate
		-- and swap the plane dimensions so columns run +X and rows run +Z.
		local labelsPart = part("NumberLayer", Vector3.new(boardHeight, 0.05, boardWidth), Vector3.new(0, TOP + 0.92, 0), Color3.new(1, 1, 1), board)
		labelsPart.CFrame = labelsPart.CFrame * CFrame.Angles(0, -math.pi / 2, 0)
		labelsPart.Transparency, labelsPart.CanCollide, labelsPart.CanQuery, labelsPart.CanTouch = 1, false, false, false
		local surface = Instance.new("SurfaceGui")
		surface.Name, surface.Face = "Numbers", Enum.NormalId.Top
		surface.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
		-- At most 1024×1024 pixels for a 32×32 board.
		surface.CanvasSize = Vector2.new(puzzle.width * 32, puzzle.height * 32)
		surface.LightInfluence, surface.Parent = 0, labelsPart
		local tileMap, labelMap = {}, {}
		for row = 1, puzzle.height do
			for column = 1, puzzle.width do
				local index = (row - 1) * puzzle.width + column
				local key = string.sub(puzzle.rows[row], column, column)
				local x = (column - (puzzle.width + 1) / 2) * step
				local z = (row - (puzzle.height + 1) / 2) * step
				local tile = part(string.format("Tile_%02d_%02d", row, column), Vector3.new(step - 0.04, 0.4, step - 0.04), Vector3.new(x, TOP + 0.7, z), if key == "." then puzzle.background else Color3.fromRGB(250, 247, 243), tiles)
				tile:SetAttribute("Row", row)
				tile:SetAttribute("Column", column)
				tileMap[index] = tile
				if key ~= "." then
					local label = Instance.new("TextLabel")
					label.Name = "Number_" .. index
					label.Position = UDim2.fromScale((column - 1) / puzzle.width, (row - 1) / puzzle.height)
					label.Size = UDim2.fromScale(1 / puzzle.width, 1 / puzzle.height)
					label.BackgroundTransparency, label.BorderSizePixel = 1, 0
					label.Text, label.TextColor3 = key, Color3.fromRGB(110, 103, 110)
					label.Font, label.TextScaled = Enum.Font.GothamBold, true
					label.Parent = surface
					labelMap[index] = label
				end
			end
		end
		board.Parent = world
		self.board, self.tiles, self.tileMap, self.labelMap, self.step = board, tiles, tileMap, labelMap, step
		return board
	end
	return self
end
return MosaicWorld
