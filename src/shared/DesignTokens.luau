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
	teal = Color3.fromRGB(19,109,103),
	pink = Color3.fromRGB(242,164,206),
	gold = Color3.fromRGB(255,217,120),
	line = Color3.fromRGB(227,216,234),
	shadow = Color3.fromRGB(75,51,107),
	title = Enum.Font.FredokaOne,
	body = Enum.Font.Gotham,
	bold = Enum.Font.GothamBold,
	radius = { panel = 18, card = 14, button = 12 },
	space = { small = 6, medium = 12, large = 20 },
	motion = { press = .12, panel = .18, reward = .65 },
}
local reduced = false
local lastClick = -math.huge
local clickSound
function Theme.setReduced(value) reduced = value end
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
