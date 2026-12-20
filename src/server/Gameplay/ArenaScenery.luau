-- Shared original low-part-count garden architecture. All decoration is
-- outside the mosaic and noncolliding, so it cannot affect a race or painting.
local Environments = require(game:GetService("ReplicatedStorage").Shared.PaintingEnvironments)
local Scenery = {}
local wood = Color3.fromRGB(168,123,104)
local gold = Color3.fromRGB(250,213,140)
function Scenery.build(world, origin, top, battleTeam)
	local group = Instance.new("Model")
	group.Name, group.Parent = "ArenaScenery", world
	local _, theme = Environments.resolve(nil, battleTeam ~= nil)
	local function piece(name, size, offset, role, fixed, shape)
		local p = Instance.new("Part")
		p.Name, p.Size, p.Anchored = name,size,true
		p.CFrame = CFrame.new(origin + Vector3.new(0,top,0)) * offset
		p.Color = role and theme[role] or fixed
		p.Shape = shape or Enum.PartType.Block
		p.Material = Enum.Material.SmoothPlastic
		p.CanCollide,p.CanQuery,p.CanTouch,p.CastShadow = false,false,false,false
		if role then p:SetAttribute("GardenColor",role) end
		p.Parent = group
		return p
	end
	local function block(name,size,x,y,z,role,fixed)
		return piece(name,size,CFrame.new(x,y,z),role,fixed)
	end
	local width, depth = if battleTeam then 80 else 120, if battleTeam then 106 else 120
	block("IslandFoundation",Vector3.new(width,1.1,depth),0,-3.7,0,"edge")
	block("GardenFoundation",Vector3.new(width-1.8,.6,depth-1.8),0,-4.35,0,"stone")
	local sideX = if battleTeam then 36 else 47
	-- The court stays below the tiles. All four walks are cosmetic surfaces.
	local material = Enum.Material.SmoothPlastic
	for _,side in ipairs({-1,1}) do
		local walk=block("GardenWalk",Vector3.new(if battleTeam then 6 else 12,.05,76),side*sideX,.025,0,"stone")
		walk.Material=material
		local endWalk=block("GardenWalk",Vector3.new(if battleTeam then 73 else 91,.05,10),0,.025,side*42,"stone")
		endWalk.Material=material
		for _,offset in ipairs({-1,1}) do
			block("WalkwayEdge",Vector3.new(.22,.055,76),side*sideX+offset*(if battleTeam then 2.9 else 5.8),.065,0,"edge")
			block("CourtEdge",Vector3.new(if battleTeam then 73 else 91,.055,.22),0,.065,side*42+offset*4.9,"edge")
		end
		for i=-3,3 do
			block("MosaicInlay",Vector3.new(2.1,.055,2.1),i*9,.06,side*42,if i%2==0 then "accent" else "bloom")
		end
	end
	if battleTeam then
		-- Identical quiet perimeter details on both teams, with fixed team colors
		-- on the board frame and existing banners.
		return group
	end
	for _,side in ipairs({-1,1}) do
		-- Decorative rails mark the boundary; the existing invisible wall
		-- remains the only collision boundary.
		for _,y in ipairs({1.1,2.3}) do block("GardenRail",Vector3.new(.35,.32,108),side*58,y,0,"stone") end
		for z=-54,54,18 do
			block("RailPost",Vector3.new(.5,2.9,.5),side*58,1.45,z,"stone")
			piece("RailFinial",Vector3.new(.7,.6,.7),CFrame.new(side*58,3,z),"accent",nil,Enum.PartType.Ball)
		end
		for _,z in ipairs({-46,-16,16,46}) do
			local x=side*53
			local bed=block("Planter",Vector3.new(8,1.2,8),x,.6,z,"edge")
			bed.Material=Enum.Material.SmoothPlastic
			block("PlanterRim",Vector3.new(8.4,.4,8.4),x,1.2,z,"stone")
			block("PlantingSoil",Vector3.new(7.7,.12,7.7),x,1.46,z,"leaf")
			block("BlossomTrunk",Vector3.new(1.25,5,1.25),x,3.8,z,nil,wood).CastShadow=true
			for i=1,3 do
				local angle=i*math.pi*2/3
				local branch=piece("BlossomBranch",Vector3.new(.65,3,.65),CFrame.new(x+math.cos(angle)*.8,6,z+math.sin(angle)*.8)*CFrame.Angles(math.sin(angle)*.35,0,-math.cos(angle)*.35),nil,wood)
				branch.CastShadow=true
				local crown=piece("BlossomCrown",Vector3.new(5.5,4,5.5),CFrame.new(x+math.cos(angle)*2,7.6+(i%2)*.65,z+math.sin(angle)*2),"foliage",nil,Enum.PartType.Ball)
				if i==1 then crown:SetAttribute("GardenMotion","breeze") end
				piece("BlossomHighlight",Vector3.new(2.8,2.2,2.6),CFrame.new(x+math.cos(angle)*2.4,8.8+(i%2)*.6,z+math.sin(angle)*2.3),"bloom",nil,Enum.PartType.Ball)
			end
			for i=1,3 do
				local px=x+side*(i-2)*1.9
				if i==2 and math.abs(z)==46 then
					piece("FlowerLeaf",Vector3.new(1.5,.35,.85),CFrame.new(px,1.56,z-2.6),"leaf",nil,Enum.PartType.Ball)
					for petal=0,3 do
						local a=petal*math.pi/2
						piece("GardenPetal",Vector3.new(.57,.24,.47),CFrame.new(px+math.cos(a)*.29,1.81,z-2.6+math.sin(a)*.29),"bloom",nil,Enum.PartType.Ball)
					end
					piece("GardenFlowerCenter",Vector3.new(.36,.20,.36),CFrame.new(px,1.96,z-2.6),nil,gold,Enum.PartType.Ball)
				else
					piece("GardenFlowers",Vector3.new(1.1,.65,1.1),CFrame.new(px,1.78,z-2.6),"bloom",nil,Enum.PartType.Ball)
				end
			end
			if z == -46 or z == 46 then
				local petal=piece("FallingPetal",Vector3.new(.38,.10,.55),CFrame.new(x-side*2,5.4,z+1),"bloom",nil,Enum.PartType.Ball)
				petal:SetAttribute("GardenMotion","petal")
			end
		end
		-- Lanterns and benches stay outside the central canvas and spawn path.
		for _,z in ipairs({-31,31}) do
			local x=side*44
			block("LanternPlinth",Vector3.new(1.8,.4,1.8),x,.2,z,"stone")
			block("LanternPost",Vector3.new(.4,4.5,.4),x,2.4,z,nil,wood)
			local lamp=block("LanternGlass",Vector3.new(.95,1.15,.95),x,5,z,nil,gold)
			lamp.Material=Enum.Material.SmoothPlastic
			local light=Instance.new("PointLight")
			light.Color,light.Brightness,light.Range,light.Shadows=gold,.24,6,false
			light.Parent=lamp
			block("LanternCap",Vector3.new(1.35,.3,1.35),x,5.65,z,"accent")
		end
		local x=side*15
		block("GardenSeat",Vector3.new(9,.45,2.6),x,1.45,-52,"accent")
		block("GardenSeatBack",Vector3.new(9,1.5,.4),x,2.35,-53.1,"bloom")
		for _,dx in ipairs({-3,3}) do block("SeatFoot",Vector3.new(.5,1.3,2.2),x+dx,.65,-52,nil,wood) end
		-- Flower borders run along the far walk, outside even the largest
		-- canvas. Low mounds leave the overhead view and movement clear.
		for i=0,1 do
			local px=side*(29+i*10)
			piece("BorderFoliage",Vector3.new(5.4,1.45,2.9),CFrame.new(px,.68,-56),"leaf",nil,Enum.PartType.Ball)
			piece("BorderBloom",Vector3.new(2.1,.85,1.8),CFrame.new(px,1.5,-56),"bloom",nil,Enum.PartType.Ball)
		end
	end
	-- Far-side arbor frames the island when viewed from the spawn; no objects
	-- cross the canvas or stand between the player and their painting.
	for _,x in ipairs({-6,6}) do
		block("ArborFoot",Vector3.new(2,.6,2),x,.3,-53,"stone")
		block("ArborColumn",Vector3.new(.8,7,.8),x,3.8,-53,nil,wood)
	end
	for i=0,7 do
		local a,b=i*math.pi/8,(i+1)*math.pi/8
		local from=Vector3.new(math.cos(a)*6.2,7.2+math.sin(a)*3,-53)
		local to=Vector3.new(math.cos(b)*6.2,7.2+math.sin(b)*3,-53)
		piece("ArborRib",Vector3.new(.7,.7,(to-from).Magnitude+.2),CFrame.lookAt((from+to)/2,to),nil,wood)
	end
	for i=0,8 do
		local angle=i*math.pi/8
		local x,z=math.cos(angle)*6.2,-53
		local y=7.2+math.sin(angle)*3.0
		piece("ArborBloom",Vector3.new(2.2,1.8,1.5),CFrame.new(x,y,z),"foliage",nil,Enum.PartType.Ball)
		piece("ArborFlower",Vector3.new(1.0,.95,.9),CFrame.new(x,y+.2,z+.65),"bloom",nil,Enum.PartType.Ball)
	end
	-- Distant soft silhouettes add depth to the garden horizon. They are
	-- static and entirely outside the invisible arena boundary.
	for i,offset in ipairs({Vector3.new(-88,-8,-79),Vector3.new(92,-11,-88),Vector3.new(4,-14,-115)}) do
		piece("GardenIslet",Vector3.new(34,15,25),CFrame.new(offset),"edge",nil,Enum.PartType.Ball)
		piece("IsletMeadow",Vector3.new(29,7,21),CFrame.new(offset+Vector3.new(0,5,0)),"foliage",nil,Enum.PartType.Ball)
		for j=-1,1 do
			piece("HorizonCloud",Vector3.new(15,5.5+(1-math.abs(j))*2,9),CFrame.new(offset.X+j*7,24+i*3,offset.Z-18),"stone",nil,Enum.PartType.Ball)
		end
	end
	return group
end
function Scenery.apply(group, theme)
	for _, object in ipairs(group:GetDescendants()) do
		local role = object:GetAttribute("GardenColor")
		if role and theme[role] then object.Color = theme[role] end
	end
end
return Scenery
