local G = require(script.Parent.IslandGeometry)
local C = G.colors
local Decor = {}

function Decor.tree(parent, p, color, scale)
	local function piece(name, size, offset, tint, shape)
		return G.part(parent, name, size * scale, p + offset * scale, tint, false, shape)
	end
	piece("Trunk", Vector3.new(1.5, 6, 1.5), Vector3.new(0, 3, 0), C.wood)
	piece("Crown", Vector3.new(8, 7, 7), Vector3.new(0, 7, 0), color, Enum.PartType.Ball).CastShadow = true
	piece("NewGrowth", Vector3.new(5, 5, 5), Vector3.new(2.4, 8, -1.3), color:Lerp(C.cream, 0.18), Enum.PartType.Ball):AddTag("MosaicBreeze")
end

function Decor.plant(parent, p, color)
	G.part(parent, "LeafMound", Vector3.new(4, 1.4, 3), p + Vector3.new(0, 0.46, 0), C.grass:Lerp(C.mint, 0.55), false, Enum.PartType.Ball)
	for i = -1, 1 do
		local flower = p + Vector3.new(i * 1.15, 1.25 + (1 - math.abs(i)) * 0.25, i * 0.4)
		local bloom = G.group(parent, "GardenBloom")
		G.part(bloom, "Flower", Vector3.new(0.88, 0.55, 0.88), flower, color, false, Enum.PartType.Ball)
		G.part(bloom, "FlowerCenter", Vector3.new(0.32, 0.16, 0.32), flower + Vector3.new(0, 0.27, 0), C.gold, false, Enum.PartType.Ball)
		if i == 0 then bloom:AddTag("MosaicBreeze") end
	end
end

function Decor.bench(parent, frame, accent)
	local function piece(name, size, x, y, z, color)
		G.part(parent, name, size, frame * CFrame.new(x, y, z), color, true)
	end
	piece("BenchSeat", Vector3.new(6.8, 0.48, 2.1), 0, 1.45, 0, accent)
	for _, x in ipairs({-1.75, 1.75}) do
		local seat = Instance.new("Seat")
		seat.Name, seat.Size = "GardenSeat", Vector3.new(2.2, 0.25, 1.8)
		seat.CFrame = frame * CFrame.new(x, 1.78, 0)
		seat.Anchored, seat.Transparency = true, 1
		seat.Parent = parent
	end
	piece("BenchBack", Vector3.new(6.8, 1.5, 0.38), 0, 2.4, 1, accent)
	for _, side in ipairs({-2.4, 2.4}) do
		piece("BenchLeg", Vector3.new(0.48, 1.4, 1.5), side, 0.7, 0, C.wood)
	end
end

function Decor.lamp(parent, p)
	G.part(parent, "LampPost", Vector3.new(0.65, 6, 0.65), p + Vector3.new(0, 3, 0), C.ink)
	G.part(parent, "LampGlass", Vector3.new(1.35, 1.35, 1.35), p + Vector3.new(0, 6, 0), C.cream)
	G.part(parent, "LampCap", Vector3.new(1.7, 0.32, 1.7), p + Vector3.new(0, 6.8, 0), C.lilac)
end

function Decor.brush(parent, frame, scale, accent)
	local function piece(name, size, y, color)
		G.part(parent, name, size * scale, frame * CFrame.new(0, y * scale, 0), color)
	end
	piece("BrushHandle", Vector3.new(0.9, 6.8, 0.8), 3.4, accent)
	piece("BrushFerrule", Vector3.new(2.1, 1.35, 0.9), 7.1, C.cream)
	piece("BrushBristles", Vector3.new(2.25, 2.15, 0.8), 8.7, C.wood)
	piece("PaintedTip", Vector3.new(2.25, 0.8, 0.82), 9.45, accent)
end

function Decor.bucket(parent, p, scale, accent)
	G.disc(parent, "PaintPail", p + Vector3.new(0, 1.35 * scale, 0), 3.3 * scale, 3.3 * scale, 2.7 * scale, C.cream, true)
	G.disc(parent, "PaintLabel", p + Vector3.new(0, 1.35 * scale, 0), 3.36 * scale, 3.36 * scale, 0.8 * scale, accent)
	G.disc(parent, "PaintSurface", p + Vector3.new(0, 2.75 * scale, 0), 3 * scale, 3 * scale, 0.15 * scale, accent)
end

local pitch = 0.39

local function art(parent, frame, definition)
	local width, height = #definition.rows[1], #definition.rows
	G.part(parent, "ArtworkFrame", Vector3.new(width * pitch + 0.65, height * pitch + 0.65, 0.44), frame, C.wood)
	G.part(parent, "ArtworkMat", Vector3.new(width * pitch + 0.3, height * pitch + 0.3, 0.1), frame * CFrame.new(0, 0, -0.25), definition.background)
	local palette = {}
	for _, entry in ipairs(definition.colors) do palette[entry.key] = entry.color end
	for y, row in ipairs(definition.rows) do
		local x = 1
		while x <= width do
			local key, first = row:sub(x, x), x
			repeat x += 1 until x > width or row:sub(x, x) ~= key
			if palette[key] then
				local offsetX = ((first + x - 1) / 2 - (width + 1) / 2) * pitch
				local offsetY = ((height + 1) / 2 - y) * pitch
				G.part(parent, "ArtworkPixels", Vector3.new((x - first) * pitch, pitch, 0.05), frame * CFrame.new(offsetX, offsetY, -0.32), palette[key])
			end
		end
	end
end

function Decor.easel(parent, base, artwork, shelfHeight)
	local width = #artwork.rows[1] * pitch + 0.65
	local height = #artwork.rows * pitch + 0.65
	for _, side in ipairs({-1, 1}) do
		local leg = base * CFrame.new(side * width * 0.32, shelfHeight / 2, 0)
		G.part(parent, "EaselLeg", Vector3.new(0.4, shelfHeight, 0.55), leg, C.wood)
	end
	local ledge = base * CFrame.new(0, shelfHeight - 0.15, 0)
	G.part(parent, "EaselShelf", Vector3.new(width + 0.5, 0.3, 1), ledge, C.wood)
	art(parent, base * CFrame.new(0, shelfHeight + height / 2, 0), artwork)
end

function Decor.destination(parent, frame, style, accent, artwork)
	local function piece(name, size, x, y, z, color, shape)
		return G.part(parent, name, size, frame * CFrame.new(x, y, z), color, false, shape)
	end
	if style == "easel" then
		Decor.easel(parent, frame, artwork, 1.9)
	elseif style == "clock" then
		piece("ClockStand", Vector3.new(1.45, 4.8, 1.3), 0, 2.4, 0, C.wood)
		local face = piece("ClockFace", Vector3.new(0.65, 5, 5), 0, 5.3, 0, accent, Enum.PartType.Cylinder)
		face.CFrame *= CFrame.Angles(0, math.pi / 2, 0)
		piece("MinuteHand", Vector3.new(0.16, 1.55, 0.1), 0, 6, -0.38, C.ink)
		piece("HourHand", Vector3.new(1.04, 0.16, 0.1), 0.47, 5.3, -0.38, C.ink)
	elseif style == "battle" then
		for _, side in ipairs({-1, 1}) do
			local tint = if side < 0 then C.rose else C.blue
			piece("PortalColumn", Vector3.new(1.8, 8, 2.1), side * 7, 4, 1, tint)
			piece("PortalFoot", Vector3.new(2.8, 0.7, 3), side * 7, 0.4, 1, C.cream)
			piece("PortalCap", Vector3.new(2.5, 0.8, 2.6), side * 7, 8.3, 1, C.gold)
		end
		piece("PortalLintel", Vector3.new(16, 1.5, 2.1), 0, 9, 1, C.lilac)
		for _,side in ipairs({-1,1}) do
			local tint=if side<0 then C.rose else C.blue
			piece("TowerCrown",Vector3.new(3,2,3),side*7,9.8,1,tint,Enum.PartType.Ball)
			piece("FlagMast",Vector3.new(.18,3,.18),side*7,11.6,1,C.wood)
			piece("TeamFlag",Vector3.new(2.1,1.15,.15),side*7+1,12.2,1,tint)
		end
		local crest=piece("BattleCrest",Vector3.new(2.3,2.3,.55),0,10.4,0,C.gold)
		crest.CFrame *= CFrame.Angles(0,0,math.pi/4)
		for i = -4, 4 do
			piece("PortalMosaic", Vector3.new(1.05, 0.8, 0.2), i * 1.5, 9, -0.15, if i < 0 then C.rose elseif i > 0 then C.blue else C.gold)
		end
		for _, side in ipairs({-1, 1}) do
			Decor.brush(parent, frame * CFrame.new(side * 2.4, 0, 0) * CFrame.Angles(0, 0, side * 0.48), 0.77, if side < 0 then accent else C.blue)
		end
	elseif style == "museum" then
		for _, side in ipairs({-1, 1}) do
			piece("GalleryWing", Vector3.new(3.6, 6, 0.6), side * 6.2, 3, 0.7, C.rose:Lerp(C.cream, 0.65))
			piece("GalleryWindow", Vector3.new(2, 3.6, 0.25), side * 6.3, 3.2, 0.26, C.blue:Lerp(C.cream, 0.65))
			piece("WindowMullion", Vector3.new(0.15, 3.6, 0.25), side * 6.3, 3.2, 0.1, C.cream)
			piece("Sconce", Vector3.new(0.7, 1.1, 0.65), side * 4.3, 4.3, -1, accent)
			piece("MuseumColumn", Vector3.new(1.4, 6, 1.7), side * 4.3, 3, 0, C.cream)
		end
		piece("GalleryRunner", Vector3.new(5.6, 0.12, 5), 0, 0.08, -3.1, C.rose:Lerp(C.cream, 0.35))
		piece("GalleryWall", Vector3.new(9, 6, 0.4), 0, 3, 0.8, C.cream)
		piece("GalleryRoof", Vector3.new(17.6, 0.45, 3.4), 0, 6.8, 0, C.mint)
		for _,side in ipairs({-1,1}) do
			local roof=piece("GalleryGable",Vector3.new(7.6,.55,3.3),side*3.2,8.0,0,C.mint)
			roof.CFrame *= CFrame.Angles(0,0,-side*.33)
			piece("ColumnCapital",Vector3.new(2,0.5,2.2),side*4.3,6.25,0,C.gold)
			piece("ColumnBase",Vector3.new(2,0.4,2.2),side*4.3,.2,0,C.gold)
			Decor.plant(parent,(frame*CFrame.new(side*9,0,-2)).Position,C.rose)
		end
		piece("GalleryCrest",Vector3.new(1.65,1.65,.35),0,8.3,-1.6,C.gold,Enum.PartType.Ball)
		piece("MuseumCornice", Vector3.new(17, 0.7, 2.5), 0, 6.2, 0, accent)
		piece("MuseumSill", Vector3.new(9, 0.5, 1.5), 0, 0.25, 0, C.cream)
		art(parent, frame * CFrame.new(0, 0.5 + (#artwork.rows * pitch + 0.65) / 2, 0), artwork)
	elseif style == "podium" then
		for index, height in ipairs({2.6, 4.6, 1.7}) do
			piece("PodiumBlock", Vector3.new(2.8, height, 2.7), (index - 2) * 2.9, height / 2, 0, if index == 2 then C.gold else accent)
		end
	end
end

return Decor
