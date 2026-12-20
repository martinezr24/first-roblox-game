-- Original vector-like icon built from Roblox GUI shapes, requiring no uploaded asset.
local Theme = require(game:GetService("ReplicatedStorage").Shared.DesignTokens)
local Drop = {}
local function frame(parent, position, size, color, radius, rotation, layer)
	local part = Instance.new("Frame")
	part.Position, part.Size, part.BackgroundColor3 = position,size,color
	part.BorderSizePixel,part.Rotation = 0,rotation or 0
	part.ZIndex = layer or 1
	part.Parent = parent
	local corner = Instance.new("UICorner")
	corner.CornerRadius,corner.Parent = UDim.new(radius,0),part
	return part
end
function Drop.icon(parent, position, size, layer)
	local root = frame(parent,position,size,Theme.mint,0,0,layer)
	root.Name,root.BackgroundTransparency = "PaintDropIcon",1
	local outline=Color3.fromRGB(38,105,151)
	frame(root,UDim2.fromScale(.28,.095),UDim2.fromScale(.44,.49),outline,.17,45,layer)
	frame(root,UDim2.fromScale(.075,.26),UDim2.fromScale(.85,.69),outline,.5,0,layer)
	local tip = frame(root,UDim2.fromScale(.30,.11),UDim2.fromScale(.39,.45),Theme.paper,.18,45,layer)
	local body = frame(root,UDim2.fromScale(.13,.25),UDim2.fromScale(.74,.62),Theme.paper,.5,0,layer)
	for _, shape in ipairs({tip,body}) do
		local gradient = Instance.new("UIGradient")
		gradient.Color = ColorSequence.new(Color3.fromRGB(150,245,231),Color3.fromRGB(104,98,201))
		gradient.Rotation,gradient.Parent = 110,shape
	end
	frame(root,UDim2.fromScale(.25,.34),UDim2.fromScale(.14,.25),Theme.paper,.5,24,layer)
	frame(root,UDim2.fromScale(.41,.23),UDim2.fromScale(.075,.09),Theme.paper,.5,20,layer)
	return root
end
function Drop.balance(parent, position, size, layer)
	local root = frame(parent,position,size,Theme.mintLight,.32,0,layer)
	Drop.icon(root,UDim2.new(0,5,.5,-11),UDim2.fromOffset(22,22),layer)
	local text=Instance.new("TextLabel")
	text.Name,text.Position,text.Size="Amount",UDim2.fromOffset(28,0),UDim2.new(1,-32,1,0)
	text.BackgroundTransparency,text.TextColor3,text.Font,text.TextSize=1,Theme.teal,Theme.title,19
	text.Text,text.TextScaled="—",true
	text.ZIndex=layer or 1
	local limit=Instance.new("UITextSizeConstraint")
	limit.MaxTextSize,limit.Parent=19,text
	text.Parent=root
	return root,text
end
return Drop
