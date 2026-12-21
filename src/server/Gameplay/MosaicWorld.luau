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
	garden:SetAttribute("MosaicEnvironment","blossom")
	local _, theme = Environments.resolve(nil, false)
	local cream, wood = Color3.fromRGB(255,242,215), Color3.fromRGB(156,108,87)
	local sand, gold = Color3.fromRGB(240,211,161), Color3.fromRGB(247,194,108)
	local blue, pink = Color3.fromRGB(117,185,226), Color3.fromRGB(238,149,172)
	local mint = Color3.fromRGB(111,203,172)
	local function decor(name, size, offset, color, solid, shape)
		local piece=part(name,size,center+offset,color,garden)
		piece.Shape=shape or Enum.PartType.Block
		piece.CanCollide,piece.CanQuery,piece.CanTouch=solid==true,solid==true,false
		piece.CastShadow=false
		return piece
	end
	local function disc(name, width, depth, height, offset, color, solid)
		local piece=decor(name,Vector3.new(height,width,depth),offset,color,solid,Enum.PartType.Cylinder)
		piece.CFrame*=CFrame.Angles(0,0,math.pi/2)
		return piece
	end
	local function ball(name,size,offset,color)
		return decor(name,size,offset,color,false,Enum.PartType.Ball)
	end

	-- A miniature harbor garden. The oval island extends beyond the safe
	-- rectangular walking area, so the invisible border never leaves corners
	-- hanging over the water. The original spawn stays centered.
	disc("Sea",260,152,.2,Vector3.new(0,.02,9),Color3.fromRGB(133,203,225))
	disc("Shallows",94,70,.12,Vector3.new(0,.18,0),Color3.fromRGB(176,227,228))
	disc("IslandFoundation",84,62,2.1,Vector3.new(0,1.15,0),theme.edge)
	disc("SandShelf",82,60,1.4,Vector3.new(0,2.45,0),sand)
	disc("Garden",80,58,2,Vector3.new(0,TOP-1,0),theme.ground,true)
	disc("Plaza",37,27,.2,Vector3.new(0,TOP+.1,0),cream,true)
	disc("PlazaMedallion",13,13,.045,Vector3.new(0,TOP+.23,0),theme.accent)
	disc("PaletteInlay",11.6,11.6,.045,Vector3.new(0,TOP+.27,0),cream)
	for index,tint in ipairs({pink,gold,mint,blue,theme.accent,pink}) do
		local angle=(index-1)*math.pi/3
		disc("PaintSwatch",1.9,1.9,.04,Vector3.new(math.cos(angle)*3.9,TOP+.31,math.sin(angle)*3.9),tint)
	end
	for index=0,3 do
		for _,side in ipairs({-1,1}) do
			decor("MosaicPath",Vector3.new(2.6,.05,2.1),Vector3.new(side*1.45,TOP+.23,-6-index*2.15),if (index+side)%2==0 then theme.accent else pink)
		end
	end

	-- The departure arch echoes the village's paint-themed landmarks.
	for _,side in ipairs({-1,1}) do
		disc("GateFoot",2.5,2.5,.45,Vector3.new(side*6.4,TOP+.225,-14),cream)
		decor("GateColumn",Vector3.new(.85,6.8,.85),Vector3.new(side*6.4,TOP+3.8,-14),wood)
		decor("GateCapital",Vector3.new(1.45,.5,1.45),Vector3.new(side*6.4,TOP+7.25,-14),gold)
		local roof=decor("GateRoof",Vector3.new(7.5,.55,3.1),Vector3.new(side*3.2,TOP+8.4,-14),theme.accent)
		roof.CFrame*=CFrame.Angles(0,0,-side*.35)
		decor("LanternPost",Vector3.new(.48,3.9,.48),Vector3.new(side*10,TOP+1.95,-11.5),wood)
		decor("LanternFoot",Vector3.new(1.4,.28,1.4),Vector3.new(side*10,TOP+.14,-11.5),cream)
		decor("LanternGlass",Vector3.new(1.05,1.05,1.05),Vector3.new(side*10,TOP+4.3,-11.5),gold:Lerp(cream,.6))
		decor("LanternCap",Vector3.new(1.45,.3,1.45),Vector3.new(side*10,TOP+4.95,-11.5),theme.accent)
	end
	decor("GateRidge",Vector3.new(1.6,.55,3.25),Vector3.new(0,TOP+9.65,-14),wood)
	local sign=decor("DepartureSign",Vector3.new(10,2,.4),Vector3.new(0,TOP+6.7,-13.8),theme.accent)
	sign.CFrame=CFrame.lookAt(sign.Position,sign.Position+Vector3.new(0,0,1))
	local surface=Instance.new("SurfaceGui")
	surface.Face,surface.SizingMode,surface.PixelsPerStud=Enum.NormalId.Front,Enum.SurfaceGuiSizingMode.PixelsPerStud,40
	surface.Parent=sign
	local signText=Instance.new("TextLabel")
	signText.Size,signText.BackgroundTransparency=UDim2.fromScale(1,1),1
	signText.Font,signText.TextColor3,signText.TextScaled=Enum.Font.FredokaOne,cream,true
	signText.Text="Mosaic Island"
	signText.Parent=surface

	-- Layered blossoms, flower boxes, and seats use the same gentle
	-- pastel garden palette. All props are decorative, with clear walkways.
	for _,side in ipairs({-1,1}) do
		for _,z in ipairs({-12,12}) do
			local x=side*23
			disc("TreePlanter",7,6,.4,Vector3.new(x,TOP+.2,z),cream)
			disc("PlanterSoil",6.5,5.5,.12,Vector3.new(x,TOP+.45,z),theme.leaf)
			decor("Trunk",Vector3.new(1.1,4.7,1.1),Vector3.new(x,TOP+2.8,z),wood)
			local branch=decor("BlossomBranch",Vector3.new(.6,2.4,.6),Vector3.new(x+side*.7,TOP+4.4,z),wood)
			branch.CFrame*=CFrame.Angles(0,0,-side*.45)
			ball("Crown",Vector3.new(5.9,4.8,5.8),Vector3.new(x,TOP+5.8,z),theme.foliage)
			ball("CrownCluster",Vector3.new(4.1,3.65,4.1),Vector3.new(x+side*1.6,TOP+7.1,z),theme.bloom)
			ball("CrownCluster",Vector3.new(3.7,3.6,4),Vector3.new(x-side*1.7,TOP+5.8,z+.5),theme.foliage:Lerp(cream,.28))
			for i=-1,1 do
				local px=x+i*1.45
				ball("PlanterLeaf",Vector3.new(1.4,.65,1.2),Vector3.new(px,TOP+.8,z-1.8),theme.leaf)
				ball("Blossom",Vector3.new(.82,.5,.82),Vector3.new(px,TOP+1.2,z-1.8),if i==0 then gold else pink)
			end
		end
		local x=side*16
		local bench=CFrame.lookAt(center+Vector3.new(x,TOP,4),center+Vector3.new(0,TOP,4))
		local function benchPart(name,size,offset,color)
			local p=decor(name,size,Vector3.zero,color)
			p.CFrame=bench*CFrame.new(offset)
		end
		benchPart("BenchSeat",Vector3.new(6.6,.42,2.15),Vector3.new(0,1.44,0),theme.accent)
		benchPart("BenchBack",Vector3.new(6.6,1.42,.33),Vector3.new(0,2.31,1),pink)
		benchPart("BenchTrim",Vector3.new(6.8,.24,.43),Vector3.new(0,3.1,1),cream)
		for _,leg in ipairs({-2.3,2.3}) do
			benchPart("BenchLeg",Vector3.new(.45,1.22,1.58),Vector3.new(leg,.62,0),wood)
			benchPart("BenchArm",Vector3.new(.35,.25,2.2),Vector3.new(leg*1.22,2.1,0),cream)
		end
		disc("FlowerBed",6.2,4,.4,Vector3.new(side*15,TOP+.2,-8.3),cream)
		for i=-1,1 do
			ball("BedLeaf",Vector3.new(1.85,1.2,1.6),Vector3.new(side*15+i*1.6,TOP+.9,-8.3),theme.leaf)
			ball("BedBloom",Vector3.new(.9,.7,.9),Vector3.new(side*15+i*1.6,TOP+1.63,-8.3),if i==0 then gold else theme.bloom)
		end
	end

	-- Nearby shoals and distant clouds give the harbor a horizon. They are
	-- noncolliding and stay outside both the waiting garden and active arenas.
	for index,offset in ipairs({Vector3.new(-93,-2,-39),Vector3.new(93,-3,-42),Vector3.new(58,-3,64),Vector3.new(-63,-4,57)}) do
		ball("DistantIsland",Vector3.new(37,15,27),offset,theme.edge)
		ball("DistantMeadow",Vector3.new(32,7,23),offset+Vector3.new(0,5,0),theme.ground)
		ball("DistantHill",Vector3.new(15,10,13),offset+Vector3.new(index%2*6-3,9,1),theme.leaf)
		for i=-1,1 do
			ball("HarborCloud",Vector3.new(15,5.5+(1-math.abs(i))*2,9),Vector3.new(offset.X+i*7,29+index*3,offset.Z-9),cream)
		end
	end

	enclose(garden, center, 56, 38)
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
	local frameItem
	function self:setEnvironment(id, frameTint, equippedFrame)
		local key, theme = Environments.resolve(id, battleTeam ~= nil)
		world:SetAttribute("MosaicEnvironment", key)
		garden.Color = theme.ground
		if not battleTeam then canvasFrame.Color = frameTint or theme.frame end
		frameItem = if battleTeam then nil else equippedFrame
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
		if frameItem and frameItem.visual == "blossomFrame" then
			for _, sideX in ipairs({-1, 1}) do
				for _, sideZ in ipairs({-1, 1}) do
					local center = Vector3.new(sideX * (boardWidth / 2 + .75), TOP + .54, sideZ * (boardHeight / 2 + .75))
					for index = 0, 4 do
						local angle = index * math.pi / 2
						local offset = if index == 4 then Vector3.zero else Vector3.new(math.cos(angle)*.26,0,math.sin(angle)*.26)
						local tint = if index == 4 then Color3.fromRGB(246,200,99) else frameItem.accent
						local flower = part("FrameBlossom",Vector3.new(.42,.09,.42),center+offset,tint,board)
						flower.Shape,flower.CanCollide,flower.CanTouch,flower.CanQuery,flower.CastShadow=Enum.PartType.Ball,false,false,false,false
					end
				end
			end
		end
		-- Top-face SurfaceGuis map their horizontal axis along local -Z. Rotate
		-- and swap the plane dimensions so columns run +X and rows run +Z.
		local labelsPart = part("NumberLayer", Vector3.new(boardHeight, 0.05, boardWidth), Vector3.new(0, TOP + 0.92, 0), Color3.new(1, 1, 1), board)
		labelsPart.CFrame = labelsPart.CFrame * CFrame.Angles(0, -math.pi / 2, 0)
		labelsPart.Transparency, labelsPart.CanCollide, labelsPart.CanQuery, labelsPart.CanTouch = 1, false, false, false
		local surface = Instance.new("SurfaceGui")
		surface.Name, surface.Face = "Numbers", Enum.NormalId.Top
		surface.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
		-- Keep large artwork within the existing 1024px number-layer budget.
		local pixelsPerTile = math.min(32, math.floor(1024 / math.max(puzzle.width, puzzle.height)))
		surface.CanvasSize = Vector2.new(puzzle.width * pixelsPerTile, puzzle.height * pixelsPerTile)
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
