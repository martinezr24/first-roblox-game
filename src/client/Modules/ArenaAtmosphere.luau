-- Local-only lighting and animation for the currently occupied painting arena.
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")
local Environments = require(game:GetService("ReplicatedStorage").Shared.PaintingEnvironments)
local Atmosphere = {}
function Atmosphere.new()
	local arena, original, connection, elapsed, reduced = nil, nil, nil, 0, false
	local air, originalAir, ownAir
	local objects = {}
	local correction = Instance.new("ColorCorrectionEffect")
	correction.Name, correction.Enabled = "GardenLight", false
	correction.Parent = Lighting
	local function resetMotion()
		for object, entry in pairs(objects) do
			if object.Parent then object.CFrame = entry.base end
		end
	end
	local function lighting()
		if not arena then return end
		local _, theme = Environments.resolve(arena:GetAttribute("MosaicEnvironment"), arena:GetAttribute("MosaicEnvironment") == "battle")
		Lighting.ClockTime, Lighting.Ambient, Lighting.OutdoorAmbient = theme.clock,theme.ambient,theme.outdoor
		correction.Brightness,correction.Saturation,correction.Contrast = .015,.025,.015
		correction.Enabled = not reduced
		if air then
			air.Density = if reduced then 0 else .13
			air.Haze = if reduced then 0 else .55
			air.Glare = 0
			air.Color = Color3.fromRGB(240,223,232)
			air.Decay = Color3.fromRGB(202,191,219)
		end
	end
	local function track(object)
		if not object:IsA("BasePart") then return end
		local motion=object:GetAttribute("GardenMotion")
		if motion then objects[object]={base=object.CFrame,style=motion} end
	end
	local added, sceneryAdded
	local api={}
	function api:setArena(model)
		if arena==model then return end
		resetMotion()
		table.clear(objects)
		if connection then connection:Disconnect() connection=nil end
		if added then added:Disconnect() added=nil end
		if sceneryAdded then sceneryAdded:Disconnect() sceneryAdded=nil end
		arena=model
		if not arena then
			correction.Enabled=false
			if air then
				if ownAir then air:Destroy()
				elseif originalAir and air.Parent then
					air.Density,air.Haze,air.Glare,air.Color,air.Decay=originalAir.density,originalAir.haze,originalAir.glare,originalAir.color,originalAir.decay
				end
				air,originalAir,ownAir=nil,nil,nil
			end
			if original then
				Lighting.ClockTime,Lighting.Ambient,Lighting.OutdoorAmbient=original.clock,original.ambient,original.outdoor
				original=nil
			end
			return
		end
		if not original then
			original={clock=Lighting.ClockTime,ambient=Lighting.Ambient,outdoor=Lighting.OutdoorAmbient}
			air=Lighting:FindFirstChildOfClass("Atmosphere")
			if air then
				originalAir={density=air.Density,haze=air.Haze,glare=air.Glare,color=air.Color,decay=air.Decay}
			else
				air=Instance.new("Atmosphere")
				air.Name,air.Parent="GardenAir",Lighting
				ownAir=true
			end
		end
		local function attachScenery(group)
			if added then added:Disconnect() end
			for _,object in ipairs(group:GetDescendants()) do track(object) end
			added=group.DescendantAdded:Connect(track)
		end
		local scenery=arena:FindFirstChild("ArenaScenery")
		if scenery then attachScenery(scenery) end
		sceneryAdded=arena.ChildAdded:Connect(function(child)
			if child.Name=="ArenaScenery" then attachScenery(child) end
		end)
		connection=arena:GetAttributeChangedSignal("MosaicEnvironment"):Connect(lighting)
		lighting()
	end
	function api:setReduced(value)
		reduced=value
		if reduced then resetMotion() end
		lighting()
	end
	RunService.Heartbeat:Connect(function(dt)
		if not arena or reduced then return end
		elapsed += dt
		if elapsed < 1/15 then return end
		elapsed=0
		local now=os.clock()
		for object, entry in pairs(objects) do
			if not object.Parent then objects[object]=nil continue end
			local phase=now+entry.base.X*.17
			if entry.style=="petal" then
				object.CFrame=(entry.base+Vector3.new(math.sin(phase*.8)*1.1,math.sin(phase*.45)*2,math.cos(phase*.7)*1.2))*CFrame.Angles(phase*.7,phase*.8,0)
			else
				object.CFrame=entry.base*CFrame.Angles(0,0,math.sin(phase*.7)*.045)
			end
		end
	end)
	return api
end
return Atmosphere
