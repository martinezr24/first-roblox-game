-- Local scenery motion. One bounded update loop, disabled by reduced effects.
local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")
local Motion = {}
function Motion.new()
	local objects = {}
	local enabled, elapsed = false, 0
	local function track(object, style)
		local base = object:GetPivot()
		local wings = {}
		if style == "butterfly" then
			for _, part in ipairs(object:GetChildren()) do
				if part.Name == "Wing" then wings[part] = base:ToObjectSpace(part.CFrame) end
			end
		end
		objects[object] = { base = base, style = style, wings = wings }
	end
	for tag, style in pairs({ MosaicBreeze = "breeze", MosaicButterfly = "butterfly", MosaicCloud = "cloud" }) do
		for _, object in ipairs(CollectionService:GetTagged(tag)) do track(object, style) end
		CollectionService:GetInstanceAddedSignal(tag):Connect(function(object) track(object, style) end)
		CollectionService:GetInstanceRemovedSignal(tag):Connect(function(object) objects[object] = nil end)
	end
	RunService.Heartbeat:Connect(function(dt)
		if not enabled then return end
		elapsed += dt
		if elapsed < 1 / 15 then return end
		elapsed = 0
		local t = os.clock()
		local camera=workspace.CurrentCamera
		for object, entry in pairs(objects) do
			if entry.style~="cloud" and camera and (entry.base.Position-camera.CFrame.Position).Magnitude>80 then continue end
			local phase = t + entry.base.Position.X * 0.13
			if entry.style == "cloud" then
				object:PivotTo(entry.base + Vector3.new(math.sin(phase * 0.045) * 10, 0, 0))
			elseif entry.style == "butterfly" then
				local target = entry.base + Vector3.new(math.sin(phase) * 2, math.sin(phase * 2) * 0.45, math.cos(phase) * 1.5)
				object:PivotTo(target)
				for wing, offset in pairs(entry.wings) do
					if wing.Parent == object then
						wing.CFrame = target * offset * CFrame.Angles(0, 0, math.sign(offset.X) * math.sin(phase * 10) * 0.55)
					end
				end
			else
				object:PivotTo(entry.base * CFrame.Angles(0, 0, math.sin(phase * 0.8) * 0.035))
			end
		end
	end)
	return function(active)
		if active == enabled then return end
		enabled = active
		if not active then
			for object, entry in pairs(objects) do
				object:PivotTo(entry.base)
				for wing, offset in pairs(entry.wings) do
					if wing.Parent == object then wing.CFrame = entry.base * offset end
				end
			end
		end
	end
end
return Motion
