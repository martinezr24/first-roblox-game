local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local G = require(script.Parent.IslandGeometry)
local Decor = require(script.Parent.IslandDecor)
local C = G.colors
local Island = {}

local DESTINATIONS = {
	{ -42, 0, "Solo Studio", C.blue, "easel" },
	{ 42, 0, "Mosaic Battle (2v2)", C.lilac, "battle" },
	{ 0, 38, "Mosaic Museum", C.gold, "museum" },
}

local function applyLighting()
	Lighting.ClockTime = 15.8
	Lighting.ColorShift_Top = Color3.fromRGB(18, 10, 3)
	Lighting.Brightness = 1.75
	Lighting.Ambient = Color3.fromRGB(138, 131, 151)
	Lighting.OutdoorAmbient = Color3.fromRGB(167, 181, 192)
	Lighting.EnvironmentDiffuseScale = 0.35
	Lighting.EnvironmentSpecularScale = 0.08
	if not Lighting:FindFirstChildOfClass("Atmosphere") then
		local air = Instance.new("Atmosphere")
		air.Name = "IslandSeaAir"
		air.Density = 0.25
		air.Offset = 0.15
		air.Haze = 0.8
		air.Glare = 0
		air.Color = Color3.fromRGB(203, 229, 245)
		air.Decay = Color3.fromRGB(150, 183, 220)
		air.Parent = Lighting
	end
end

local function shoreline(parent)
	-- Runtime only. Keep a stock Studio Baseplate from showing through the sea.
	local baseplate = workspace:FindFirstChild("Baseplate")
	if baseplate and baseplate:IsA("Part") and baseplate.Anchored
		and baseplate.Size.X >= 200 and baseplate.Size.Z >= 200
		and baseplate.Position.Y + baseplate.Size.Y / 2 < 3 then
		baseplate.Transparency = 1
		baseplate.CanCollide = false
		baseplate.CanQuery = false
		local texture = baseplate:FindFirstChildOfClass("Texture")
		while texture do
			texture:Destroy()
			texture = baseplate:FindFirstChildOfClass("Texture")
		end
	end
	local sea = Color3.fromRGB(104, 182, 216)
	G.part(parent, "Ocean", Vector3.new(2000, 0.4, 1900), Vector3.new(180, 0, 0), sea)
	-- Layer distant headlands behind the walkable shore.
	for i, center in ipairs({Vector3.new(-125, -5, -112), Vector3.new(32, -7, -158), Vector3.new(136, -4, 82)}) do
		local stone = Color3.fromRGB(148, 163, 182)
		G.part(parent, "SeaBluff", Vector3.new(60, 28, 38), center, stone, false, Enum.PartType.Ball)
		G.part(parent, "BluffMeadow", Vector3.new(51, 12, 32), center + Vector3.new(0, 9, 0), C.mint:Lerp(stone, 0.55), false, Enum.PartType.Ball)
		G.part(parent, "BluffOutcrop", Vector3.new(22, 15, 20), center + Vector3.new(28, 2, i * 2), stone, false, Enum.PartType.Ball)
	end
	local shallowCenter = Vector3.new(-1, 0.25, 1)
	local shallowWidth, shallowDepth = 212, 190
	G.disc(parent, "ShallowWater", shallowCenter, shallowWidth, shallowDepth, 0.12, Color3.fromRGB(145, 214, 220))
	-- Follow the curved shallows so the beaches and sandbars remain accessible.
	local border = G.group(parent, "InvisibleBoundary")
	local segments = 32
	local function boundaryPoint(index)
		local angle = index * 2 * math.pi / segments
		return shallowCenter + Vector3.new(math.cos(angle) * (shallowWidth / 2 - 2), 14, math.sin(angle) * (shallowDepth / 2 - 2))
	end
	for index = 0, segments - 1 do
		local start, finish = boundaryPoint(index), boundaryPoint(index + 1)
		local center = (start + finish) / 2
		local wall = G.part(border, "InvisibleWall", Vector3.new(1, 30, (finish - start).Magnitude + 1), CFrame.lookAt(center, finish), C.sand, true)
		wall.Transparency = 1
	end
	G.disc(parent, "FoamEdge", Vector3.new(-2, 0.42, 0), 192, 171, 0.16, Color3.fromRGB(219, 239, 224))
	G.disc(parent, "MainBeach", Vector3.new(-2, 1.5, 0), 188, 165, 3, C.sand, true)
	G.disc(parent, "EastSandbar", Vector3.new(69, 1.15, 21), 60, 41, 2.3, C.sand, true, 0.32)
	G.disc(parent, "NorthWestCove", Vector3.new(-60, 1.25, -40), 63, 50, 2.5, C.sand, true, -0.4)
	G.disc(parent, "GrassShelf", Vector3.new(0, 3.2, 0), 166, 148, 2.4, Color3.fromRGB(125, 176, 132), true)
	G.disc(parent, "Meadow", Vector3.new(0, 4.55, 0), 158, 141, 0.9, C.grass, true)
	for _, point in ipairs({ Vector3.new(-63, 4.8, -28), Vector3.new(63, 4.9, -24), Vector3.new(-59, 4.8, 33), Vector3.new(57, 5, 36) }) do
		G.part(parent, "GrassyRise", Vector3.new(24, 5, 20), point, C.grass:Lerp(C.mint, 0.22), true, Enum.PartType.Ball)
	end
	for _, point in ipairs({Vector3.new(-67, 3.15, -44), Vector3.new(70, 2.55, 33), Vector3.new(-43, 3.15, 60), Vector3.new(29, 3.15, -68)}) do
		G.part(parent, "ShoreRock", Vector3.new(5, 2.5, 3), CFrame.new(point) * CFrame.Angles(0.15, point.X, 0.2), Color3.fromRGB(170, 166, 179), false, Enum.PartType.Ball)
	end
	-- Walkable, shallow ramps from the grass shelf to the beach.
	for _, direction in ipairs({-1, 1}) do
		local inner = Vector3.new(65 * direction, 4.85, 0)
		local outer = Vector3.new(87 * direction, 3.05, 0)
		local ramp = CFrame.lookAt((inner + outer) / 2, outer)
		G.part(parent, "BeachWalk", Vector3.new(6, 0.32, (outer - inner).Magnitude), ramp, C.cream, true)
	end
end

local function plaza(parent)
	G.disc(parent, "PlazaPaving", Vector3.new(0, 5.09, 1), 49, 46, 0.28, C.cream, true)
	G.disc(parent,"PlazaMedallion",Vector3.new(0,5.29,0),15.2,15.2,.075,C.lilac:Lerp(C.cream,.46))
	G.disc(parent,"CeramicPalette",Vector3.new(0,5.34,0),12.5,11.5,.05,C.cream)
	for i=0,5 do
		local angle=i*math.pi/3
		local tint=({C.rose,C.gold,C.mint,C.blue,C.lilac,C.rose})[i+1]
		G.disc(parent,"PaletteInlay",Vector3.new(math.cos(angle)*4.1,5.39,math.sin(angle)*3.8),2.25,2.25,.04,tint)
	end
	G.disc(parent,"PaletteCenter",Vector3.new(0,5.39,0),2.1,2.1,.045,C.gold)
	for i=0,11 do
		local angle=i*math.pi/6
		G.part(parent,"SunburstPaver",Vector3.new(2.2,.06,4),CFrame.new(math.cos(angle)*17,5.29,math.sin(angle)*17)*CFrame.Angles(0,-angle,0),if i%2==0 then C.gold else C.rose:Lerp(C.cream,.55))
	end
	local fountain = G.group(parent, "GardenFountain")
	G.disc(fountain, "FountainPedestal", Vector3.new(0, 5.53, 0), 17.5, 17.5, 0.58, C.lilac, true)
	G.disc(fountain, "PorcelainBasin", Vector3.new(0, 6.08, 0), 15.5, 15.5, 0.6, C.cream, true)
	G.disc(fountain, "TurquoisePool", Vector3.new(0, 6.42, 0), 13.7, 13.7, 0.13, C.blue)
	G.disc(fountain, "PoolHighlight", Vector3.new(0, 6.50, 0), 11.9, 11.9, 0.04, Color3.fromRGB(159, 224, 224))
	G.disc(fountain, "FountainStem", Vector3.new(0, 7.45, 0), 2.2, 2.2, 2.4, C.cream)
	G.disc(fountain, "UpperBasin", Vector3.new(0, 8.75, 0), 6.5, 6.5, 0.55, C.rose)
	local pool = G.disc(fountain, "UpperPool", Vector3.new(0, 9.06, 0), 5.7, 5.7, 0.08, C.blue)
	local nozzle = Instance.new("Attachment")
	nozzle.Parent = pool
	nozzle.WorldCFrame = CFrame.new(pool.Position + Vector3.new(0, 0.25, 0))
	local spray = Instance.new("ParticleEmitter")
	spray.Name, spray.Enabled = "PorcelainSpray", false
	spray.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	spray.Color = ColorSequence.new(C.blue, C.cream)
	spray.Size = NumberSequence.new(0.22, 0.06)
	spray.Rate, spray.Lifetime = 7, NumberRange.new(0.8, 1.1)
	spray.Speed, spray.Acceleration = NumberRange.new(6, 8), Vector3.new(0, -14, 0)
	spray.SpreadAngle = Vector2.new(22, 22)
	spray.Parent = nozzle
	spray:AddTag("MosaicLobbySpray")
	for i = 0, 7 do
		local angle = i * math.pi / 4
		local x, z = math.cos(angle), math.sin(angle)
		G.part(fountain, "FountainRibbon", Vector3.new(0.24, 2.8, 0.24), CFrame.new(x * 3.12, 7.74, z * 3.12) * CFrame.Angles(0, -angle, 0.19), Color3.fromRGB(171, 223, 230))
	end
	Decor.brush(fountain, CFrame.new(-0.7, 9.12, 0) * CFrame.Angles(0, 0.2, 0.32), 0.67, C.rose)
	Decor.brush(fountain, CFrame.new(0.6, 9.1, 0) * CFrame.Angles(0, -0.2, -0.35), 0.54, C.mint)
	fountain:PivotTo(fountain:GetPivot() + Vector3.new(-41, 0, 24))
	for i = 0, 15 do
		local angle = i * math.pi / 8
		local tint = ({C.mint, C.rose, C.blue, C.gold})[i % 4 + 1]
		G.part(parent, "PlazaInlay", Vector3.new(1.9, 0.08, 2.6), CFrame.new(math.cos(angle) * 10.6, 5.32, math.sin(angle) * 10.6) * CFrame.Angles(0, -angle, 0), tint)
	end
end

local function duoLandmark(parent, paths)
	G.disc(parent, "StudioCourt", Vector3.new(0, 5.12, -31), 39, 26, 0.25, C.rose:Lerp(C.cream, 0.5), true)
	G.path(paths, Vector3.new(0, 5.22, -5), Vector3.new(0, 5.22, -27), 8, {C.cream, C.rose, C.rose})
	for _, x in ipairs({-8, 8}) do
		G.disc(parent, "BrushPlinth", Vector3.new(x, 5.65, -32), 5, 5, 0.8, C.cream, true)
		Decor.brush(parent, CFrame.new(x, 6.05, -32) * CFrame.Angles(0, 0, x * 0.029), 1.25, if x < 0 then C.rose else C.mint)
	end
	G.part(parent, "StudioMarquee", Vector3.new(14, 4.4, 0.7), Vector3.new(0, 12.4, -32), C.rose)
	for i, tint in ipairs({C.rose, C.lilac, C.gold, C.blue, C.mint}) do
		G.part(parent, "MarqueeMosaic", Vector3.new(0.9, 0.9, 0.2), Vector3.new((i - 3) * 1.18, 10.95, -31.54), tint)
	end
	G.sign(parent, "DuoEntrance", Vector3.new(0, 13.1, -31.5), "CLASSIC DUO", "Play with a friend", C.rose:Lerp(C.cream, 0.55), 78)
	local pedestal = G.disc(parent, "MatchmakingPedestal", Vector3.new(0, 6.22, -28), 3.15, 3.15, 2.1, C.lilac, true)
	G.disc(parent, "PedestalTop", Vector3.new(0, 7.34, -28), 3.45, 3.45, 0.25, C.cream)
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "ClassicDuoPrompt"
	prompt.ActionText = "Open matchmaking"
	prompt.ObjectText = "Classic Duo"
	prompt.MaxActivationDistance = 12
	prompt.RequiresLineOfSight = false
	prompt.Parent = pedestal
	return prompt
end

local function secondaryDestinations(parent, paths, artwork)
	local soloPrompt, battlePrompt, museumPrompt
	local areas = {}
	for _, config in ipairs(DESTINATIONS) do
		local x, z, name, accent, style = table.unpack(config)
		local site = G.group(parent, name)
		local position = Vector3.new(x, 5.29, z)
		local direction = Vector3.new(x, 0, z).Unit
		local pathCenter = Vector3.new(0, 5.22, 0)
		G.path(paths, pathCenter + direction * 5, pathCenter + direction * (Vector3.new(x, 0, z).Magnitude - 6), 5.5, {C.cream, accent, C.cream})
		G.disc(site, "GardenTerrace", Vector3.new(x, 5.14, z), 23, 18, 0.3, accent:Lerp(C.cream, 0.48), true)
		local frame = CFrame.lookAt(position, Vector3.new(0, position.Y, 0))
		Decor.destination(site, frame, style, accent, if style == "museum" then artwork[1] else artwork[2])
		local isSolo, isBattle = style == "easel", style == "battle"
		local detail = if isSolo then "Choose a puzzle and paint" elseif isBattle then "Race to paint as a team" else "Your art & collections"
		G.sign(site, "AreaSign", position + Vector3.new(0, 8.5, 0), name, detail, accent:Lerp(C.cream, 0.48), 40)
		table.insert(areas, { name = name, position = position, detail = detail })
		if isSolo then
			local marker = G.disc(site, "SoloStudioMarker", (frame * CFrame.new(0, 0.58, -4)).Position, 3.2, 3.2, 1.1, C.lilac, true)
			soloPrompt = Instance.new("ProximityPrompt")
			soloPrompt.Name = "SoloStudioPrompt"
			soloPrompt.ObjectText, soloPrompt.ActionText = "Solo Studio", "Browse puzzles"
			soloPrompt.MaxActivationDistance = 11
			soloPrompt.RequiresLineOfSight = false
			soloPrompt.Parent = marker
		elseif isBattle then
			local marker = G.disc(site, "BattleMarker", (frame * CFrame.new(0, 0.58, -4)).Position, 3.2, 3.2, 1.1, C.rose, true)
			battlePrompt = Instance.new("ProximityPrompt")
			battlePrompt.Name = "MosaicBattlePrompt"
			battlePrompt.ObjectText, battlePrompt.ActionText = "Mosaic Battle", "Open matchmaking"
			battlePrompt.MaxActivationDistance, battlePrompt.RequiresLineOfSight = 11, false
			battlePrompt.Parent = marker
		elseif style == "museum" then
			local marker = G.part(site, "GalleryEntrance", Vector3.one, frame * CFrame.new(0, 3, -3), C.gold)
			marker.Transparency = 1
			museumPrompt = Instance.new("ProximityPrompt")
			museumPrompt.Name = "MuseumPrompt"
			museumPrompt.ObjectText, museumPrompt.ActionText = name, "View my art"
			museumPrompt.MaxActivationDistance = 11
			museumPrompt.RequiresLineOfSight = false
			museumPrompt.Parent = marker
		end
		Decor.plant(site, Vector3.new(x + 7.8, 5.1, z + 2), accent)
	end
	return soloPrompt, battlePrompt, museumPrompt, areas
end

local function decorate(parent, artwork)
	local flowers = { C.rose, C.lilac, C.gold }
	for index, point in ipairs({{-60,-33}, {-58,-48}, {-35,-54}, {-19,-62}, {17,-59}, {42,-48}, {57,-36}, {64,0}, {56,35}, {39,55}, {-42,54}, {-62,24}, {-67,-10}, {-27,9}, {27,8}}) do
		Decor.tree(parent, Vector3.new(point[1], 5, point[2]), ({C.mint, C.rose, Color3.fromRGB(123, 181, 135)})[index % 3 + 1], 0.85 + index % 3 * 0.15)
	end
	for index, point in ipairs({{-19,-17}, {19,-17}, {-18,19}, {18,19}, {-35,-26}, {35,-26}, {-29,32}, {29,32}}) do
		local p = Vector3.new(point[1], 5.25, point[2])
		Decor.lamp(parent, p)
		Decor.plant(parent, p + Vector3.new(math.sign(p.X) * 2, 0, 1.3), flowers[index % #flowers + 1])
	end
	for _, x in ipairs({-18, 18}) do
		for _, z in ipairs({-12, 13}) do
			local p = Vector3.new(x, 5.24, z)
			Decor.bench(parent, CFrame.lookAt(p, Vector3.new(0, p.Y, 0)), if z < 0 then C.lilac else C.rose)
		end
	end
	-- Layer wide, low plantings off the paths. The shaded perimeter gives
	-- each destination a deliberate garden edge without changing traversal.
	for index,p in ipairs({Vector3.new(-34,5,-18),Vector3.new(-32,5,15),Vector3.new(34,5,-17),Vector3.new(30,5,18),Vector3.new(-11,5,32),Vector3.new(12,5,32)}) do
		G.disc(parent,"FlowerBedCurb",p+Vector3.new(0,.16,0),9,5,.32,C.cream)
		G.disc(parent,"FlowerBedSoil",p+Vector3.new(0,.36,0),8.4,4.5,.12,C.grass:Lerp(C.wood,.15))
		for i=-1,1 do
			G.part(parent,"Hedge",Vector3.new(2.8,1.7,2.2),p+Vector3.new(i*2.4,.95,.6),C.grass:Lerp(C.mint,.28),false,Enum.PartType.Ball)
		end
		Decor.plant(parent,p+Vector3.new(0,.16,-.9),flowers[index%#flowers+1])
	end
	-- Small place to sit with a friend beside the existing fountain court.
	local cafe=Vector3.new(-39,5.25,41)
	G.disc(parent,"StudioCafeTerrace",cafe,13,12,.24,C.sand:Lerp(C.cream,.48),true)
	G.disc(parent,"CafeTableFoot",cafe+Vector3.new(0,.4,0),2,2,.35,C.wood)
	G.disc(parent,"CafeTableStem",cafe+Vector3.new(0,1.1,0),.7,.7,1.5,C.wood)
	G.disc(parent,"CafeTable",cafe+Vector3.new(0,2,0),4.5,4.5,.28,C.cream)
	for _,side in ipairs({-1,1}) do
		local pos=cafe+Vector3.new(side*4.2,.16,0)
		Decor.bench(parent,CFrame.lookAt(pos,cafe),if side==1 then C.rose else C.mint)
	end
	Decor.bucket(parent,cafe+Vector3.new(-.7,2.14,.15),.30,C.rose)
	Decor.brush(parent,CFrame.new(cafe+Vector3.new(.45,2.1,.4))*CFrame.Angles(0,0,-.45),.25,C.lilac)
	local art = G.group(parent, "PlazaArt")
	for index, x in ipairs({-24, 24}) do
		local p = Vector3.new(x, 5, 24)
		local base = CFrame.lookAt(p, Vector3.new(0, p.Y, 11))
		local side = math.sign(x)
		Decor.easel(art, base, artwork[index + 2], 1.6)
		Decor.brush(art, base * CFrame.new(side * 3.8, 0, 0) * CFrame.Angles(0, 0, -side * 0.32), 0.72, flowers[index])
		Decor.bucket(art, (base * CFrame.new(-side * 4.8, 0, 0)).Position, 1.05, flowers[index])
	end
end

local function gardenWalk(parent, artwork)
	-- A small courtyard on the north-west meadow, with the main paths kept open.
	local center = Vector3.new(-34, 5.18, -44)
	G.disc(parent, "GalleryCourt", center, 29, 19, 0.3, C.cream, true)
	G.path(parent, Vector3.new(-12, 5.22, -30), Vector3.new(-28, 5.22, -40), 4.5, {C.cream, C.gold})
	for index, x in ipairs({-43, -34, -25}) do
		local pos = Vector3.new(x, 5.34, -49)
		Decor.easel(parent, CFrame.lookAt(pos, pos + Vector3.new(0, 0, 1)), artwork[index], 1.5)
	end
	for _,x in ipairs({-47,-21}) do
		G.part(parent,"GalleryPergolaColumn",Vector3.new(.8,7,.8),Vector3.new(x,8.65,-53),C.wood)
		G.part(parent,"GalleryPergolaCap",Vector3.new(1.5,.4,1.5),Vector3.new(x,12.3,-53),C.gold)
	end
	G.part(parent,"GalleryPergolaBeam",Vector3.new(28,.72,1.25),Vector3.new(-34,12.6,-53),C.wood)
	for i=0,8 do
		local x=-46+i*3
		G.part(parent,"PergolaRafter",Vector3.new(.55,.32,3.7),Vector3.new(x,13,-52.2),C.cream)
		G.part(parent,"PergolaLeaf",Vector3.new(3,1.05,1.55),Vector3.new(x,12.85,-53.4),C.grass,false,Enum.PartType.Ball)
		G.part(parent,"PergolaBlossom",Vector3.new(.95,.75,.95),Vector3.new(x,13.35,-52.8),if i%2==0 then C.rose else C.lilac,false,Enum.PartType.Ball)
	end
	Decor.bench(parent, CFrame.lookAt(center + Vector3.new(0, 0.15, 6), center), C.mint)
	G.sign(parent, "GalleryGardenSign", center + Vector3.new(0, 8, -5), "Garden Gallery", "Art from Mosaic Island", C.cream, 30)
	for index, pos in ipairs({Vector3.new(-48, 5, -40), Vector3.new(-22, 5, -43), Vector3.new(25, 5, -42), Vector3.new(31, 5, 25)}) do
		Decor.plant(parent, pos, ({C.rose,C.gold,C.lilac,C.rose})[index])
		local butterfly = G.group(parent, "GardenButterfly")
		local middle = pos + Vector3.new(0, 3, 0)
		G.part(butterfly, "Body", Vector3.new(0.15, 0.14, 0.7), middle, C.ink)
		for _, side in ipairs({-1, 1}) do
			G.part(butterfly, "Wing", Vector3.new(0.54, 0.13, 0.7), CFrame.new(middle + Vector3.new(side * 0.31, 0, 0)) * CFrame.Angles(0, 0, side * 0.4), if index % 2 == 0 then C.gold else C.rose, false, Enum.PartType.Ball)
		end
		butterfly:AddTag("MosaicButterfly")
	end
	for index, pos in ipairs({Vector3.new(-72, 45, -80), Vector3.new(50, 54, -96), Vector3.new(91, 47, 42)}) do
		local cloud = G.group(parent, "Cloud")
		for j = -1, 1 do
			G.part(cloud, "CloudPuff", Vector3.new(19, 6 + (1 - math.abs(j)) * 4, 10), pos + Vector3.new(j * 9, 0, 0), Color3.fromRGB(252, 245, 239), false, Enum.PartType.Ball)
		end
		cloud:AddTag("MosaicCloud")
	end
end

local function supplyPavilion(parent)
	local center = Vector3.new(34, 5.26, -38)
	local frame = CFrame.lookAt(center, Vector3.new(20, center.Y, -15))
	G.disc(parent, "PavilionTerrace", center, 24, 18, 0.23, C.cream, true)
	G.part(parent,"PavilionFoundation",Vector3.new(12.8,.38,6.4),frame*CFrame.new(0,.36,.3),C.wood,true)
	for _, x in ipairs({-5.5, 5.5}) do
		G.part(parent,"PavilionPost",Vector3.new(.68,6.8,.68),frame*CFrame.new(x,3.4,-1.8),C.wood)
		G.part(parent,"PavilionPostBase",Vector3.new(1.05,.65,1.05),frame*CFrame.new(x,.55,-1.8),C.cream)
		G.part(parent,"PavilionPostCap",Vector3.new(1.1,.55,1.1),frame*CFrame.new(x,6.6,-1.8),C.gold)
	end
	-- Blossom-roofed atelier with a tiled pitched roof and open display window.
	for _, side in ipairs({-1,1}) do
		G.part(parent,"PavilionSide",Vector3.new(.5,6,4.8),frame*CFrame.new(side*5.8,3,0.5),C.cream)
		local roofFrame=frame*CFrame.new(0,8.0,side*1.9)*CFrame.Angles(side*.46,0,0)
		G.part(parent,"RoofPanel",Vector3.new(13.6,.38,4.5),roofFrame,C.lilac)
		for i=-4,4 do
			for row=0,1 do
				local tile=G.part(parent,"RoofTile",Vector3.new(1.36,.18,2.14),roofFrame*CFrame.new(i*1.43,.25,(row-.5)*2.12),
					C.lilac:Lerp(C.rose,if (i+row)%2==0 then .30 else .12))
				tile.CastShadow=false
			end
		end
		local lantern=G.part(parent,"PavilionLantern",Vector3.new(.9,1.35,.9),frame*CFrame.new(side*5.3,4.8,-3),C.gold)
		G.part(parent,"PavilionLanternCap",Vector3.new(1.1,.24,1.1),lantern.CFrame*CFrame.new(0,.77,0),C.wood)
		G.part(parent,"PavilionLanternBase",Vector3.new(1.1,.23,1.1),lantern.CFrame*CFrame.new(0,-.75,0),C.wood)
		Decor.plant(parent,(frame*CFrame.new(side*7,0,-3)).Position, C.rose)
	end
	G.part(parent,"RoofRidge",Vector3.new(13.4,.48,.7),frame*CFrame.new(0,9.0,0),C.wood)
	G.part(parent, "PavilionBack", Vector3.new(12, 6, 0.45), frame * CFrame.new(0, 3, 2.5), C.cream)
	for _,x in ipairs({-3.5,3.5}) do
		G.part(parent,"DisplayWindowFrame",Vector3.new(2.2,2.6,.2),frame*CFrame.new(x,3.7,2.23),C.wood)
		G.part(parent,"DisplayWindow",Vector3.new(1.82,2.22,.12),frame*CFrame.new(x,3.7,2.08),C.blue:Lerp(C.cream,.5))
		G.part(parent,"DisplayMullion",Vector3.new(.14,2.22,.14),frame*CFrame.new(x,3.7,1.99),C.cream)
	end
	for i = -3, 3 do
		G.part(parent, "StripedAwning", Vector3.new(1.85, 0.28, 6.5), frame * CFrame.new(i * 1.85, 6.8, 0) * CFrame.Angles(-0.13, 0, 0), if i % 2 == 0 then C.rose else C.cream)
		G.part(parent,"AwningValance",Vector3.new(1.84,.5,.23),frame*CFrame.new(i*1.85,6.15,-3.25),if i%2==0 then C.rose else C.cream)
	end
	local counter = G.part(parent, "DisplayCounter", Vector3.new(10, 2.2, 2.8), frame * CFrame.new(0, 1.18, -0.5), C.wood, true)
	for i, tint in ipairs({C.rose, C.mint, C.lilac}) do
		Decor.bucket(parent, (frame * CFrame.new((i - 2) * 3, 2.35, -0.5)).Position, 0.53, tint)
	end
	G.part(parent,"CounterLip",Vector3.new(10.35,.25,3.1),frame*CFrame.new(0,2.39,-.5),C.cream)
	for i=-2,2 do
		G.part(parent,"CounterTrim",Vector3.new(1.65,1.4,.12),frame*CFrame.new(i*1.86,1.16,-1.95),C.wood:Lerp(C.cream,.25))
	end
	for _,side in ipairs({-1,1}) do
		local pot=(frame*CFrame.new(side*6.9,0,1.3)).Position
		G.disc(parent,"FlowerPot",pot+Vector3.new(0,.48,0),2.15,2.15,.95,C.rose:Lerp(C.wood,.30))
		Decor.plant(parent,pot+Vector3.new(0,.72,0),if side<0 then C.gold else C.lilac)
	end
	local crest=G.part(parent,"PavilionCrest",Vector3.new(3.1,2.42,.25),frame*CFrame.new(0,7.85,-3.42),C.gold,false)
	G.part(parent,"PavilionCrestInset",Vector3.new(2.75,2.08,.12),crest.CFrame*CFrame.new(0,0,-.20),C.rose)
	for i=0,4 do
		local a=i*math.pi*2/5
		G.part(parent,"CrestPaint",Vector3.new(.37,.37,.13),crest.CFrame*CFrame.new(math.cos(a)*.72,math.sin(a)*.65,-.30),({C.mint,C.lilac,C.blue,C.gold,C.cream})[i+1],false,Enum.PartType.Ball)
	end
	G.sign(parent, "SuppliesSign", center + Vector3.new(0, 8.2, 0), "Artist's Pavilion", "Paint & brushes", C.rose:Lerp(C.cream, 0.5), 30)
	G.path(parent, Vector3.new(15, 5.22, -24), Vector3.new(29, 5.22, -33), 4.5, {C.cream, C.rose})
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText, prompt.ObjectText = "Browse shop", "Artist's Pavilion"
	prompt.RequiresLineOfSight, prompt.MaxActivationDistance = false, 12
	prompt.Parent = counter
	return prompt
end

function Island.create()
	local model = G.group(workspace, "MosaicIsland")
	local paths = G.group(model, "MosaicPaths")
	shoreline(G.group(model, "Shoreline"))
	plaza(G.group(model, "FountainPlaza"))
	local prompt = duoLandmark(G.group(model, "ClassicDuo"), paths)
	local puzzles = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Puzzles")
	local artwork = { require(puzzles:WaitForChild("Axolotl")), require(puzzles:WaitForChild("SweetBerry")),
		require(puzzles:WaitForChild("PocketBunny")), require(puzzles:WaitForChild("BerryDonut")) }
	local soloPrompt, battlePrompt, museumPrompt, areas = secondaryDestinations(G.group(model, "Destinations"), paths, artwork)
	decorate(G.group(model, "GardenDecor"), artwork)
	gardenWalk(G.group(model, "GalleryGarden"), artwork)
	local shopPrompt = supplyPavilion(G.group(model, "ArtistPavilion"))
	local scores = G.group(model, "LeaderboardCourt")
	local scorePosition = Vector3.new(53, 5.25, 14)
	G.disc(scores, "ScoreTerrace", scorePosition, 15, 12, 0.22, C.cream, true)
	local scoreFrame = CFrame.lookAt(scorePosition, Vector3.new(0,5.25,0))
	local scoreboard = G.part(scores, "Scoreboard", Vector3.new(9,6,.6), scoreFrame * CFrame.new(0,4,0), C.lilac)
	for _, side in ipairs({-1,1}) do
		G.part(scores,"ScoreColumn",Vector3.new(.8,7,1),scoreFrame*CFrame.new(side*4.8,3.7,0),C.wood)
		G.part(scores,"ScoreCap",Vector3.new(1.2,.5,1.2),scoreFrame*CFrame.new(side*4.8,7.35,0),C.gold)
	end
	G.part(scores,"ScoreCornice",Vector3.new(10.5,.7,1.3),scoreFrame*CFrame.new(0,7.25,0),C.lilac)
	G.part(scores,"ScoreSill",Vector3.new(10.5,.55,1.1),scoreFrame*CFrame.new(0,.8,0),C.gold)
	G.sign(scores, "ScoresSign", scorePosition + Vector3.new(0,8,0), "Mosaic Records", "Puzzle times & Battle victories", C.cream, 35)
	local rankPrompt = Instance.new("ProximityPrompt")
	rankPrompt.ObjectText, rankPrompt.ActionText = "Mosaic Records", "View leaderboards"
	rankPrompt.RequiresLineOfSight, rankPrompt.MaxActivationDistance = false, 12
	rankPrompt.Parent = scoreboard
	local boardGui = Instance.new("SurfaceGui")
	boardGui.Face, boardGui.SizingMode, boardGui.PixelsPerStud = Enum.NormalId.Front, Enum.SurfaceGuiSizingMode.PixelsPerStud, 42
	boardGui.Parent = scoreboard
	local boardText = Instance.new("TextLabel")
	boardText.Size = UDim2.fromScale(1,1)
	boardText.BackgroundColor3 = C.cream
	boardText.Font, boardText.TextColor3, boardText.TextScaled = Enum.Font.GothamBold, C.ink, true
	boardText.Text = "Mosaic Records"
	boardText.Parent = boardGui
	applyLighting()

	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "PlazaSpawn"
	spawn.Size = Vector3.new(11, 0.25, 5)
	spawn.Position = Vector3.new(0, 5.25, 0)
	spawn.Anchored, spawn.Neutral, spawn.Transparency = true, true, 1
	spawn.CanCollide, spawn.CanTouch, spawn.CanQuery = false, false, false
	spawn.Parent = model
	table.insert(areas, { name = "Classic Duo", position = prompt.Parent.Position, detail = "Invite a friend or find a partner" })
	return { model = model, shopPrompt = shopPrompt, rankPrompt = rankPrompt, boardText = boardText, areas = areas, prompt = prompt, soloPrompt = soloPrompt, battlePrompt = battlePrompt, museumPrompt = museumPrompt, spawn = spawn.Position + Vector3.new(0, 3.75, 0) }
end

return Island
