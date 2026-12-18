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
function MosaicWorld.create(origin, sessionId, battleTeam)
	local self = {}
	local world = Instance.new("Model")
	world.Name = "Arena_" .. sessionId
	world.Parent = workspace
	self.instance = world
	local makePart = part
	local function part(name, size, position, color, parent)
		return makePart(name, size, position + origin, color, parent)
	end
	part("Garden", if battleTeam then Vector3.new(80, 4, 106) else Vector3.new(120, 4, 120), Vector3.new(0, TOP - 2, 0), Color3.fromRGB(198, 220, 195), world)
	part("CanvasFrame", Vector3.new(CANVAS + 3, 0.5, CANVAS + 3), Vector3.new(0, TOP + 0.25, 0), if battleTeam == 1 then Color3.fromRGB(224, 153, 159) elseif battleTeam == 2 then Color3.fromRGB(137, 187, 219) else Color3.fromRGB(192, 169, 149), world)
	for _, x in ipairs(if battleTeam then { if battleTeam == 1 then -37 else 37 } else {-49, 49}) do
		for _, z in ipairs({-47, 0, 47}) do
			part("TreeTrunk", Vector3.new(2, 6, 2), Vector3.new(x, TOP + 3, z), Color3.fromRGB(177, 143, 122), world)
			local crown = part("TreeCrown", Vector3.new(8, 8, 8), Vector3.new(x, TOP + 9, z), Color3.fromRGB(173, 207, 178), world)
			crown.Shape, crown.CanCollide = Enum.PartType.Ball, false
		end
	end
	if battleTeam then
		-- Clear acrylic between teams, with invisible rails on the outside edges.
		for _, x in ipairs({-40, 40}) do
			local wall = part("SideBarrier", Vector3.new(0.6, 22, 106), Vector3.new(x, TOP + 11, 0), Color3.fromRGB(197, 231, 230), world)
			wall.Transparency = if (battleTeam == 1 and x > 0) or (battleTeam == 2 and x < 0) then 0.89 else 1
			wall.CastShadow = false
		end
		for _, z in ipairs({-53, 53}) do
			local wall = part("EndBarrier", Vector3.new(80, 22, 0.6), Vector3.new(0, TOP + 11, z), Color3.new(), world)
			wall.Transparency, wall.CastShadow = 1, false
		end
	end
	self.spawnPosition = origin + Vector3.new(0, TOP + 4, 43)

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
				tile.CanTouch = false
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
	function self:destroy()
		world:Destroy()
	end
	return self
end
return MosaicWorld
