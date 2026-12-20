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
	local tip = frame(root,UDim2.fromScale(.28,.09),UDim2.fromScale(.44,.47),Theme.mint,.18,45,layer)
	local body = frame(root,UDim2.fromScale(.09,.25),UDim2.fromScale(.82,.68),Theme.mint,.5,0,layer)
	for _, shape in ipairs({tip,body}) do
		local gradient = Instance.new("UIGradient")
		gradient.Color = ColorSequence.new(Theme.mint,Color3.fromRGB(125,101,212))
		gradient.Rotation,gradient.Parent = 110,shape
	end
	frame(root,UDim2.fromScale(.27,.37),UDim2.fromScale(.15,.24),Theme.paper,.5,24,layer)
	return root
end
function Drop.balance(parent, position, size, layer)
	local root = frame(parent,position,size,Theme.mintLight,.32,0,layer)
	Drop.icon(root,UDim2.fromOffset(5,3),UDim2.fromOffset(22,22),layer)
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
