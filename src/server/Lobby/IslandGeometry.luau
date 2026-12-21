local Geometry = {}
Geometry.colors = {
	grass = Color3.fromRGB(150, 202, 147),
	sand = Color3.fromRGB(240, 211, 161),
	cream = Color3.fromRGB(255, 242, 215),
	ink = Color3.fromRGB(63, 58, 80),
	wood = Color3.fromRGB(156, 108, 87),
	mint = Color3.fromRGB(111, 203, 172),
	rose = Color3.fromRGB(238, 149, 172),
	lilac = Color3.fromRGB(177, 151, 224),
	gold = Color3.fromRGB(247, 194, 108),
	blue = Color3.fromRGB(117, 185, 226),
}

function Geometry.group(parent, name)
	local model = Instance.new("Model")
	model.Name = name
	model.Parent = parent
	return model
end

function Geometry.part(parent, name, size, transform, color, solid, shape)
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.CFrame = if typeof(transform) == "Vector3" then CFrame.new(transform) else transform
	part.Color = color
	part.Shape = shape or Enum.PartType.Block
	part.Anchored = true
	part.CanCollide = solid == true
	part.CanQuery = solid == true
	part.CanTouch = false
	part.CastShadow = false
	part.Material = Enum.Material.SmoothPlastic
	part.Parent = parent
	return part
end

function Geometry.disc(parent, name, center, width, depth, height, color, solid, yaw)
	local transform = CFrame.new(center) * CFrame.Angles(0, yaw or 0, 0) * CFrame.Angles(0, 0, math.pi / 2)
	return Geometry.part(parent, name, Vector3.new(height, width, depth), transform, color, solid, Enum.PartType.Cylinder)
end

function Geometry.sign(parent, name, position, title, detail, accent, distance)
	local anchor = Geometry.part(parent, name, Vector3.one, position, accent)
	anchor.Transparency = 1
	local gui = Instance.new("BillboardGui")
	gui.Name = "MosaicWorldLabel"
	gui.Size = UDim2.fromOffset(182, 55)
	gui.MaxDistance = distance or 42
	gui:SetAttribute("MosaicLabelDistance",gui.MaxDistance)
	gui.AlwaysOnTop = true
	gui.Parent = anchor
	local card = Instance.new("Frame")
	card.Size = UDim2.fromScale(1, 1)
	card.BackgroundColor3 = accent
	card.Parent = gui
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(12/55, 0)
	corner.Parent = card
	local function line(value, y, height, size, font)
		local label = Instance.new("TextLabel")
		-- Relative layout keeps both lines inside the smaller client-sized
		-- mobile billboard while retaining the desktop proportions.
		label.Position = UDim2.fromScale(5/182, y/55)
		label.Size = UDim2.fromScale(172/182, height/55)
		label.BackgroundTransparency = 1
		label.TextColor3 = Geometry.colors.ink
		label.Font = font
		label.TextScaled = true
		label.Text = value
		label.Parent = card
		local limit = Instance.new("UITextSizeConstraint")
		limit.MaxTextSize = size
		limit.Parent = label
		return label
	end
	line(title, 3, 23, 15, Enum.Font.GothamBold)
	local detailLabel=line(detail, 26, 24, 13, Enum.Font.GothamMedium)
	gui:AddTag("MosaicWorldLabel")
	return detailLabel
end

function Geometry.path(parent, start, finish, width, colors)
	local flat = finish - start
	local length = flat.Magnitude
	local direction = flat.Unit
	local tiles = math.ceil(length / 5)
	local step = length / tiles
	local center = (start + finish) / 2
	Geometry.part(parent, "PathBed", Vector3.new(width, 0.16, length), CFrame.lookAt(center, center + direction), Geometry.colors.cream, true)
	local pathFrame=CFrame.lookAt(center,center+direction)
	for _,side in ipairs({-1,1}) do
		Geometry.part(parent,"PathTrim",Vector3.new(.18,.035,length),pathFrame*CFrame.new(side*(width/2-.1),.095,0),Geometry.colors.gold:Lerp(Geometry.colors.cream,.5))
	end
	for i = 1, tiles do
		local point = start + direction * ((i - 0.5) * step) + Vector3.new(0, 0.095, 0)
		local frame = CFrame.lookAt(point, point + direction)
		for column = 1, 2 do
			local color = colors[(i + column - 2) % #colors + 1]
			Geometry.part(parent, "MosaicPaver", Vector3.new(width / 2 - 0.25, 0.04, step - 0.24), frame * CFrame.new((column - 1.5) * width / 2, 0, 0), color)
		end
	end
end

return Geometry
