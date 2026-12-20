-- Shared Duo Mosaic visual identity. Gameplay palette colors are authored separately.
local Theme = {
	ink = Color3.fromRGB(61,52,84),
	muted = Color3.fromRGB(105,94,120),
	cream = Color3.fromRGB(255,248,236),
	paper = Color3.fromRGB(255,253,249),
	purple = Color3.fromRGB(112,77,182),
	lavender = Color3.fromRGB(231,220,249),
	mint = Color3.fromRGB(81,199,179),
	mintLight = Color3.fromRGB(213,244,235),
	blush = Color3.fromRGB(253,226,236),
	goldLight = Color3.fromRGB(255,239,198),
	teal = Color3.fromRGB(19,109,103),
	pink = Color3.fromRGB(242,164,206),
	gold = Color3.fromRGB(255,217,120),
	line = Color3.fromRGB(227,216,234),
	shadow = Color3.fromRGB(75,51,107),
	title = Enum.Font.FredokaOne,
	body = Enum.Font.Gotham,
	bold = Enum.Font.GothamBold,
	radius = { panel = 18, card = 14, button = 12 },
	space = { small = 6, medium = 12, large = 20, touch = 44 },
	motion = { press = .12, panel = .18, reward = .65 },
}
local reduced = false
local lastClick = -math.huge
local clickSound
function Theme.setReduced(value) reduced = value end
function Theme.enter(panel)
	if reduced then return end
	local position=panel.Position
	panel.Position=UDim2.new(position.X.Scale,position.X.Offset,position.Y.Scale,position.Y.Offset+8)
	game:GetService("TweenService"):Create(panel,TweenInfo.new(Theme.motion.panel,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),{Position=position}):Play()
end

-- Original compact navigation illustrations, drawn with a bounded number of
-- GUI shapes so the same symbols work at every DPI without uploaded assets.
function Theme.icon(parent, name, position, size, color)
	local root=Instance.new("Frame")
	root.Name,root.Position,root.Size="Icon_"..name,position,size
	root.BackgroundTransparency,root.BorderSizePixel=1,0
	root.Parent=parent
	local function shape(x,y,w,h,r,rotation,tint)
		local part=Instance.new("Frame")
		part.Position,part.Size=UDim2.fromScale(x,y),UDim2.fromScale(w,h)
		part.BackgroundColor3,part.BorderSizePixel,part.Rotation=tint or color,0,rotation or 0
		part.Parent=root
		local corner=Instance.new("UICorner")
		corner.CornerRadius,corner.Parent=UDim.new(r or .2,0),part
		return part
	end
	if name=="Shop" then
		shape(.31,.08,.38,.43,.5)
		shape(.39,.16,.22,.29,.5,0,Theme.lavender)
		shape(.16,.33,.68,.59,.19)
		shape(.26,.43,.48,.39,.13,0,Theme.lavender)
	elseif name=="Collection" then
		shape(.25,.10,.61,.68,.18,12)
		shape(.12,.23,.66,.67,.18)
		shape(.20,.31,.50,.49,.13,0,Theme.paper)
		shape(.26,.38,.14,.14,.5,0,Theme.gold)
		shape(.27,.58,.23,.16,.2,-30,Theme.mint)
		shape(.47,.54,.17,.21,.2,30,Theme.mint)
	elseif name=="Friends" then
		shape(.13,.12,.32,.32,.5)
		shape(.55,.19,.29,.29,.5,0,Theme.teal)
		shape(.06,.51,.47,.36,.5)
		shape(.56,.56,.38,.29,.5,0,Theme.teal)
	elseif name=="Records" then
		shape(.09,.17,.28,.38,.5)
		shape(.63,.17,.28,.38,.5)
		shape(.19,.10,.62,.53,.34,0,Theme.gold)
		shape(.43,.56,.14,.22,.15)
		shape(.25,.77,.50,.13,.4)
	elseif name=="Play" then
		shape(.08,.08,.84,.84,.5,0,Theme.paper)
		-- A diamond and a matching cover form a simple right-facing play mark.
		shape(.30,.31,.36,.36,.09,45,Theme.purple)
		shape(.18,.18,.24,.64,0,0,Theme.paper)
	elseif name=="Settings" then
		for i=0,5 do
			local a=i*math.pi/3
			shape(.42+math.cos(a)*.30,.42+math.sin(a)*.30,.16,.16,.2,math.deg(a))
		end
		shape(.19,.19,.62,.62,.5)
		shape(.36,.36,.28,.28,.5,0,Theme.lavender)
	end
	return root
end
function Theme.feedback(button)
	button.Activated:Connect(function()
		if not reduced and not button:FindFirstChild("PressScale") then
			local scale = Instance.new("UIScale")
			scale.Name,scale.Scale,scale.Parent = "PressScale",.96,button
			local tween=game:GetService("TweenService"):Create(scale,TweenInfo.new(Theme.motion.press,Enum.EasingStyle.Back),{Scale=1})
			tween.Completed:Once(function() scale:Destroy() end)
			tween:Play()
		end
		local now=os.clock()
		if now-lastClick<.1 then return end
		lastClick=now
		local soundService=game:GetService("SoundService")
		if not clickSound then
			local group=soundService:FindFirstChild("MosaicSoundEffects")
			if not group then return end
			clickSound=Instance.new("Sound")
			clickSound.SoundId,clickSound.Volume,clickSound.PlaybackSpeed="rbxasset://sounds/volume_slider.ogg",.035,1.3
			clickSound.SoundGroup,clickSound.Parent=group,soundService
		end
		clickSound.TimePosition=0
		clickSound:Play()
	end)
end
return table.freeze(Theme)
