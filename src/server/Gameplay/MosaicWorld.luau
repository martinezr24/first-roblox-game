local MosaicWorld = {}
local Environments = require(game:GetService("ReplicatedStorage").Shared.PaintingEnvironments)
local Scenery = require(script.Parent.ArenaScenery)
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
-- Keep the island traversable while stopping normal jumps at its edge.
local function enclose(parent, center, width, depth)
	local function wall(size, offset)
		local barrier = part("InvisibleBorder", size, center + offset, Color3.new(), parent)
		barrier.Transparency, barrier.CastShadow, barrier.CanTouch = 1, false, false
	end
	for _, side in ipairs({-1, 1}) do
		wall(Vector3.new(1, 30, depth + 2), Vector3.new(side * width / 2, TOP + 14, 0))
		wall(Vector3.new(width + 2, 30, 1), Vector3.new(0, TOP + 14, side * depth / 2))
	end
end

function MosaicWorld.createLanding()
	local center = Vector3.new(0, 0, 105)
	local garden = Instance.new("Model")
	garden.Name, garden.Parent = "ArrivalGarden", workspace
	local function decor(name, size, offset, color)
		return part(name, size, center + offset, Color3.fromRGB(table.unpack(color)), garden)
	end
	decor("Garden", Vector3.new(44, 4, 30), Vector3.new(0, TOP - 2, 0), {198, 220, 195})
	decor("Plaza", Vector3.new(27, 0.2, 22), Vector3.new(0, TOP + 0.1, 0), {249, 239, 221})
	for _, x in ipairs({-16, 16}) do
		for _, z in ipairs({-10, 10}) do
			decor("TreeTrunk", Vector3.new(1.5, 5, 1.5), Vector3.new(x, TOP + 2.5, z), {177, 143, 122})
			local crown = decor("TreeCrown", Vector3.new(7, 7, 7), Vector3.new(x, TOP + 7, z), {173, 207, 178})
			crown.Shape, crown.CanCollide = Enum.PartType.Ball, false
		end
		decor("BenchSeat", Vector3.new(7, 0.7, 2.5), Vector3.new(x, TOP + 1.7, 0), {221, 183, 211})
		for _, z in ipairs({-1, 1}) do
			decor("BenchLeg", Vector3.new(5, 1.4, 0.5), Vector3.new(x, TOP + 0.7, z), {177, 143, 122})
		end
	end
	for index, color in ipairs({{181, 211, 203}, {245, 190, 207}, {204, 190, 230}, {247, 220, 154}}) do
		decor("MosaicAccent", Vector3.new(2.5, 0.06, 2.5), Vector3.new((index - 2.5) * 3.1, TOP + 0.23, -8), color)
	end
	enclose(garden, center, 44, 30)
	local spawn = Instance.new("SpawnLocation")
	spawn.Name, spawn.Size, spawn.Position = "ArenaArrival", Vector3.new(12, 0.2, 8), center + Vector3.new(0, TOP + 0.3, 0)
	spawn.Anchored, spawn.Neutral, spawn.Duration = true, true, 0
	spawn.Transparency, spawn.CanCollide, spawn.CanTouch, spawn.CanQuery = 1, false, false, false
	spawn.Parent = garden
	return spawn, center + Vector3.new(0, TOP + 4, 0)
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
	local garden = part("Garden", if battleTeam then Vector3.new(80, 4, 106) else Vector3.new(120, 4, 120), Vector3.new(0, TOP - 2, 0), Color3.fromRGB(198, 220, 195), world)
	-- A stylized, matte surface keeps tiny texture noise away from the
	-- numbered artwork, especially at lower mobile graphics levels.
	garden.Material = Enum.Material.SmoothPlastic
	local canvasFrame = part("CanvasFrame", Vector3.new(CANVAS + 3, 0.5, CANVAS + 3), Vector3.new(0, TOP + 0.25, 0), if battleTeam == 1 then Color3.fromRGB(224, 153, 159) elseif battleTeam == 2 then Color3.fromRGB(137, 187, 219) else Color3.fromRGB(192, 169, 149), world)
	for _, x in ipairs(if battleTeam then { if battleTeam == 1 then -37 else 37 } else {}) do
		for _, z in ipairs({-47, 0, 47}) do
			part("TreeTrunk", Vector3.new(2, 6, 2), Vector3.new(x, TOP + 3, z), Color3.fromRGB(177, 143, 122), world)
			local crown = part("TreeCrown", Vector3.new(8, 8, 8), Vector3.new(x, TOP + 9, z), Color3.fromRGB(173, 207, 178), world)
			crown.Shape, crown.CanCollide = Enum.PartType.Ball, false
		end
	end
	if battleTeam then
		local tint = if battleTeam == 1 then Color3.fromRGB(224,153,159) else Color3.fromRGB(137,187,219)
		for _, z in ipairs({-46,46}) do
			local x=if battleTeam==1 then -35 else 35
			local pillar=part("TeamBannerPillar",Vector3.new(.65,6,.65),Vector3.new(x,TOP+3,z),Color3.fromRGB(112,91,151),world)
			pillar.CanCollide,pillar.CanQuery=false,false
			local banner=part("TeamBanner",Vector3.new(3,2.5,.2),Vector3.new(x,TOP+4.6,z),tint,world)
			banner.CanCollide,banner.CanQuery=false,false
			local cap=part("BannerFinial",Vector3.new(.9,.9,.9),Vector3.new(x,TOP+6.3,z),Color3.fromRGB(255,217,120),world)
			cap.Shape,cap.CanCollide,cap.CanQuery=Enum.PartType.Ball,false,false
		end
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
	else
		enclose(world, origin, 120, 120)
	end
	local scenery = Scenery.build(world, origin, TOP, battleTeam)
	function self:setEnvironment(id, frameTint)
		local key, theme = Environments.resolve(id, battleTeam ~= nil)
		world:SetAttribute("MosaicEnvironment", key)
		garden.Color = theme.ground
		if not battleTeam then canvasFrame.Color = frameTint or theme.frame end
		Scenery.apply(scenery, theme)
	end
	self:setEnvironment(nil)
	self.spawnPosition = origin + Vector3.new(0, TOP + 4, 43)

	function self:isOutside(position)
		local offset = position - origin
		return offset.Y < 0 or math.abs(offset.X) > 62 or math.abs(offset.Z) > 62
	end

	function self:build(puzzle, roundId)
		if self.board then self.board:Destroy() end
		local board = Instance.new("Model")
		board.Name = "Board_" .. roundId
		local tiles = Instance.new("Folder")
		tiles.Name, tiles.Parent = "Tiles", board
		local step = CANVAS / math.max(puzzle.width, puzzle.height)
		local boardWidth, boardHeight = step * puzzle.width, step * puzzle.height
		canvasFrame.Size = Vector3.new(boardWidth + 3, 0.5, boardHeight + 3)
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
				local tile = part(string.format("Tile_%02d_%02d", row, column), Vector3.new(step - 0.04, 0.4, step - 0.04), Vector3.new(x, TOP + 0.7, z), if key == "." then puzzle.background else puzzle.blankColor, tiles)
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
