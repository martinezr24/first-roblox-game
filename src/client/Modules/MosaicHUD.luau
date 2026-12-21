local Theme = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("DesignTokens"))
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local PuzzleGallery = require(script.Parent:WaitForChild("PuzzleGallery"))
local Art = require(script.Parent:WaitForChild("ArtworkUI"))
local shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local LobbyLayout = require(shared:WaitForChild("ResponsiveLobby"))
local Catalog = require(shared:WaitForChild("PuzzleCatalog"))
local AudioConfig = require(shared:WaitForChild("AudioConfig"))
local HUD = {}
local Drop = require(script.Parent.PaintDrop)
local Shop = require(shared.ShopCatalog)
local CORAL, SKY = Color3.fromRGB(199, 101, 123), Color3.fromRGB(74, 141, 184)
local INK, PAPER = Theme.ink, Theme.cream
local function make(class, properties, parent)
	local object = Instance.new(class)
	for key, value in pairs(properties) do object[key] = value end
	object.Parent = parent
	return object
end
local function round(parent, radius) make("UICorner", { CornerRadius = UDim.new(0, radius) }, parent) end
local function button(parent, text, pos, size)
	local obj = make("TextButton", { Position = pos, Size = size, BackgroundColor3 = Theme.lavender, BorderSizePixel = 0, Text = text, TextColor3 = INK, Font = Enum.Font.GothamBold, TextSize = 13, AutoButtonColor = true }, parent)
	round(obj, Theme.radius.button)
	Theme.feedback(obj)
	return obj
end
local function label(parent, pos, size, text, font, textSize)
	return make("TextLabel", { Position = pos, Size = size, BackgroundTransparency = 1, Text = text, TextColor3 = INK, Font = font or Enum.Font.Gotham, TextSize = textSize or 13, TextWrapped = true }, parent)
end
function HUD.mount(playerGui, catalog, onAction, onSettings, onCountdownTick, onAchievement)
	local gui = make("ScreenGui", { Name = "DuoMosaicHUD", ResetOnSpawn = false, ZIndexBehavior=Enum.ZIndexBehavior.Sibling, ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets, ClipToDeviceSafeArea = true }, playerGui)
	local panel = make("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 8), Size = UDim2.new(0.9, 0, 0, 144), BackgroundColor3 = PAPER, BackgroundTransparency = 0.06, BorderSizePixel = 0 }, gui)
	make("UISizeConstraint", { MaxSize = Vector2.new(480, 144) }, panel) round(panel, 14)
	panel.Name = "StatusPanel"
	local function panelText(y, h, font, size) local v = label(panel, UDim2.fromOffset(14, y), UDim2.new(1, -28, 0, h), "", font, size) v.TextXAlignment = Enum.TextXAlignment.Left v.TextTruncate = Enum.TextTruncate.AtEnd v.TextWrapped = false return v end
	local title = panelText(6, 20, Enum.Font.GothamBold, 15) title.Text = "DUO MOSAIC" title.Font = Theme.title
	local message, progress, individual = panelText(28, 18, Enum.Font.Gotham, 12), panelText(47, 18, Enum.Font.GothamBold, 12), panelText(66, 18, Enum.Font.Gotham, 12)
	local track = make("Frame", { Position = UDim2.new(0, 14, 0, 92), Size = UDim2.new(1, -28, 0, 9), BackgroundColor3 = Color3.fromRGB(226, 233, 224), BorderSizePixel = 0 }, panel) round(track, 5)
	local fill = make("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = Theme.mint, BorderSizePixel = 0 }, track) round(fill, 5)
	local battleTracks = {}
	for index, tint in ipairs({ CORAL, SKY }) do
		local base = make("Frame", {
			Position = UDim2.new((index - 1) / 2, if index == 1 then 14 else 4, 0, 92),
			Size = UDim2.new(0.5, -18, 0, 9), BorderSizePixel = 0,
			BackgroundColor3 = Color3.fromRGB(236, 229, 228), Visible = false,
		}, panel)
		round(base, 5)
		local bar = make("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = tint, BorderSizePixel = 0 }, base)
		round(bar, 5)
		local caption = label(panel, UDim2.new(), UDim2.new(), "", Enum.Font.GothamBold, 12)
		caption.Name = if index == 1 then "CoralProgress" else "SkyProgress"
		caption.TextColor3, caption.Visible = tint, false
		battleTracks[index] = { base = base, bar = bar, caption = caption }
	end
	local countdown = label(gui, UDim2.fromScale(0.5, 0.47), UDim2.fromOffset(148, 76), "", Theme.title, 26)
	countdown.AnchorPoint = Vector2.new(0.5, 0.5)
	countdown.BackgroundColor3, countdown.BackgroundTransparency = PAPER, 0.05
	countdown.Visible = false
	countdown.Name = "GetReadyCountdown"
	round(countdown, 18)
	local countdownScale = make("UIScale",{Scale=1},countdown)
	local countdownTween
	local musicButton = button(panel, "Music: 25%", UDim2.new(), UDim2.new()) musicButton.Name, musicButton.TextSize = "MusicVolume", 11
	local soundButton = button(panel, "SFX: 100%", UDim2.new(0, 14, 1, -36), UDim2.new(0.5, -18, 0, 27)) soundButton.Name, soundButton.TextSize = "EffectsVolume", 11
	local effectsButton = button(panel, "Effects: full", UDim2.new(0.5, 4, 1, -36), UDim2.new(0.5, -18, 0, 27)) effectsButton.TextSize = 11
	local arenaReturn = button(gui, "Return to plaza", UDim2.new(0.5, 0, 0, 162), UDim2.fromOffset(230, 44))
	arenaReturn.AnchorPoint = Vector2.new(0.5, 0)
	arenaReturn.Visible = false
	arenaReturn.Activated:Connect(function() onAction("arenaReturn") end)
	local confetti = make("Frame", { Name = "LocalConfetti", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0, ClipsDescendants = true, Active = false }, gui)
	local musicVolume, effectsVolume, reduced = AudioConfig.DefaultMusicVolume, AudioConfig.DefaultEffectsVolume, false
	local barTweens, barTargets = {}, {}
	local rewardVisuals
	local function setBar(bar, fraction, animate)
		fraction = math.clamp(fraction,0,1)
		if barTargets[bar] == fraction and animate and not reduced then return end
		if barTweens[bar] then barTweens[bar]:Cancel() barTweens[bar] = nil end
		barTargets[bar] = fraction
		local size = UDim2.fromScale(fraction,1)
		if reduced or not animate then bar.Size = size return end
		local tween=TweenService:Create(bar,TweenInfo.new(.22,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),{Size=size})
		barTweens[bar]=tween
		tween:Play()
	end
	local function settingsChanged(channel)
		musicButton.Text = string.format("Music: %d%%", math.floor(musicVolume * 100 + 0.5))
		soundButton.Text = string.format("SFX: %d%%", math.floor(effectsVolume * 100 + 0.5))
		effectsButton.Text = if reduced then "Effects: reduced" else "Effects: full"
		Theme.setReduced(reduced)
		if reduced then
			confetti:ClearAllChildren()
			if rewardVisuals then rewardVisuals:ClearAllChildren() end
			for bar, fraction in pairs(barTargets) do setBar(bar,fraction,false) end
		end
		onSettings(musicVolume, effectsVolume, reduced, channel)
	end
	local function nextVolume(value)
		for _, level in ipairs(AudioConfig.VolumeSteps) do if level > value then return level end end
		return AudioConfig.VolumeSteps[1]
	end
	musicButton.Activated:Connect(function() musicVolume = nextVolume(musicVolume) settingsChanged("music") end)
	soundButton.Activated:Connect(function() effectsVolume = nextVolume(effectsVolume) settingsChanged("effects") end)
	effectsButton.Activated:Connect(function() reduced = not reduced settingsChanged() end)
	local function layoutAudio(parent, yScale, yOffset, height)
		for index, control in ipairs({ musicButton, soundButton, effectsButton }) do
			control.Parent = parent
			control.Position = UDim2.new((index - 1) / 3, if index == 1 then 6 else 2, yScale, yOffset)
			control.Size = UDim2.new(1 / 3, -8, 0, height)
		end
	end
	local bottom = make("Frame", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -12), Size = UDim2.new(0.82, 0, 0, 104), BackgroundColor3 = PAPER, BackgroundTransparency = 0.06, BorderSizePixel = 0 }, gui)
	make("UISizeConstraint", { MaxSize = Vector2.new(530, 150) }, bottom) round(bottom, 14)
	local palette = make("Frame", { Position = UDim2.fromOffset(8, 8), Size = UDim2.new(1, -16, 0, 50), BackgroundTransparency = 1 }, bottom)
	local paletteLayout = make("UIGridLayout", { CellSize = UDim2.new(0.2, -4, 1, 0), CellPadding = UDim2.fromOffset(4, 0), SortOrder = Enum.SortOrder.LayoutOrder }, palette)
	local change = button(bottom, "Choose puzzle", UDim2.new(0, 8, 0, 65), UDim2.new(0.5, -12, 0, 30))
	local leaveGame = button(bottom, "Return to plaza", UDim2.new(0.5, 4, 0, 65), UDim2.new(0.5, -12, 0, 30))
	bottom.Name = "PaintPalette"
	local options = button(panel, "Options", UDim2.new(1, -78, 0, 3), UDim2.fromOffset(74, 40))
	options.Visible = false
	local drawer = make("Frame", { Name = "PaintingOptions", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 60), Size = UDim2.fromOffset(240, 102), BackgroundColor3 = PAPER, BorderSizePixel = 0, Visible = false, Active = true }, gui)
	round(drawer, 12)
	local gallery = PuzzleGallery.mount(gui, catalog, onAction)
	local results = make("Frame", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -12), Size = UDim2.new(0.84, 0, 0, 266), BackgroundColor3 = PAPER, BorderSizePixel = 0 }, gui)
	local resultsConstraint = make("UISizeConstraint", { MaxSize = Vector2.new(380, 266) }, results)
	round(results, 14)
	results.Name = "CompletionResults"
	results.Visible = false
	local viewResults = button(gui, "Continue", UDim2.new(0.5, 0, 1, -10), UDim2.fromOffset(132, 44))
	viewResults.Name = "ViewResults"
	viewResults.BackgroundColor3,viewResults.TextColor3,viewResults.Font,viewResults.TextSize=Theme.purple,Theme.paper,Theme.title,18
	viewResults.AnchorPoint = Vector2.new(0.5, 1)
	viewResults.Visible = false
	local closeResults = button(results, "×", UDim2.new(1, -43, 0, 4), UDim2.fromOffset(39, 38))
	closeResults.Name = "ViewArtwork"
	closeResults.TextSize = 22
	closeResults.Visible = true
	local resultScale = make("UIScale", { Scale = 1 }, results)
	local resultDesignWidth, resultDesignHeight
	local function fitResults()
		local width, height = gui.AbsoluteSize.X, gui.AbsoluteSize.Y
		if resultDesignWidth and width > 0 and height > 0 then
			resultScale.Scale = math.clamp(math.min((width - 20) / resultDesignWidth, (height - 52) / resultDesignHeight), 0.2, 1)
		else
			resultScale.Scale = if height > 0 then math.clamp((height - 24) / 266, 0.2, 1) else 1
		end
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fitResults)
	fitResults()
	local resultTitle = label(results, UDim2.fromOffset(8, 8), UDim2.new(1, -56, 0, 24), "Mosaic complete!", Theme.title, 16)
	round(resultTitle, 9)
	local summary = label(results, UDim2.fromOffset(12, 32), UDim2.new(1, -24, 0, 36), "", Enum.Font.Gotham, 13)
	local battleResults = {}
	for index, tint in ipairs({ Color3.fromRGB(246, 226, 232), Color3.fromRGB(226, 239, 247) }) do
		local card = label(results, UDim2.new(), UDim2.new(), "", Enum.Font.GothamMedium, 14)
		card.Name = if index == 1 then "CoralResult" else "SkyResult"
		card.BackgroundColor3, card.BackgroundTransparency, card.TextScaled = tint, 0, true
		card.Visible = false
		round(card, 10)
		make("UITextSizeConstraint", { MaxTextSize = 14 }, card)
		battleResults[index] = card
	end
	local replay = button(results, "Replay this puzzle", UDim2.new(0, 10, 1, -80), UDim2.new(1, -20, 0, 32))
	local choose = button(results, "Choose another puzzle", UDim2.new(0, 10, 1, -122), UDim2.new(1, -20, 0, 38))
	choose.BackgroundColor3, choose.TextColor3 = Theme.purple, Theme.paper
	choose.TextSize = 15
	local leaveResults = button(results, "Return to plaza", UDim2.new(0, 10, 1, -43), UDim2.new(1, -20, 0, 32))
	local duoArtwork = make("Frame", { Name = "CompletedArtwork", BackgroundColor3 = PAPER, BorderSizePixel = 0, ClipsDescendants = true, Visible = false }, results)
	round(duoArtwork, 12)
	local duoTiles = label(results, UDim2.new(), UDim2.new(), "", Enum.Font.GothamBold, 14)
	duoTiles.Name, duoTiles.Visible = "TogetherStats", false
	local contributions = label(results, UDim2.new(), UDim2.new(), "", Enum.Font.Gotham, 13)
	contributions.Name, contributions.Visible, contributions.TextScaled = "PlayerContributions", false, true
	make("UITextSizeConstraint", { MaxTextSize = 13 }, contributions)
	local nextStatus = label(results, UDim2.new(), UDim2.new(), "", Enum.Font.Gotham, 12)
	nextStatus.Name, nextStatus.Visible = "NextStatus", false
	local timeStat = label(results,UDim2.new(),UDim2.new(),"",Theme.title,15)
	timeStat.Name,timeStat.BackgroundColor3,timeStat.BackgroundTransparency="TimeStat",Theme.lavender,0
	round(timeStat,12)
	duoTiles.BackgroundColor3,duoTiles.BackgroundTransparency,duoTiles.Font=Theme.mintLight,0,Theme.title
	round(duoTiles,12)
	local rewardStat=label(results,UDim2.new(),UDim2.new(),"—",Theme.title,15)
	rewardStat.Name,rewardStat.BackgroundColor3,rewardStat.BackgroundTransparency,rewardStat.TextColor3="RewardStat",Theme.mintLight,0,Theme.teal
	round(rewardStat,12)
	Drop.icon(rewardStat,UDim2.fromOffset(5,8),UDim2.fromOffset(19,21))
	rewardStat.TextXAlignment=Enum.TextXAlignment.Right
	rewardStat.TextSize=14
	timeStat.Visible,rewardStat.Visible=false,false
	local rewardGoal=label(results,UDim2.new(),UDim2.new(),"",Theme.bold,12)
	rewardGoal.Name,rewardGoal.TextColor3,rewardGoal.TextScaled="RewardGoal",Theme.teal,true
	rewardGoal.Visible=false
	make("UITextSizeConstraint",{MaxTextSize=12},rewardGoal)
	local artworkId
	local portraits={}
	for index=1,2 do
		local avatar=make("ImageLabel",{Size=UDim2.fromOffset(34,34),BackgroundColor3=Theme.lavender,BorderSizePixel=0,Image="",Visible=false},results)
		round(avatar,17)
		make("UIStroke",{Color=Theme.paper,Thickness=2},avatar)
		local initial=label(avatar,UDim2.new(),UDim2.fromScale(1,1),"",Theme.title,16)
		avatar:GetPropertyChangedSignal("IsLoaded"):Connect(function() initial.Visible=not avatar.IsLoaded end)
		portraits[index]={avatar=avatar,initial=initial}
	end
	local function showPortraits(data,landscape,width,artSize)
		for index,entry in ipairs(portraits) do
			local score=data.mode=="ClassicDuo" and data.scores and data.scores[index]
			entry.avatar.Visible=score~=nil and score~=false
			if score then
				local userId=score.userId
				local uri=if type(userId)=="number" and userId>0 then "rbxthumb://type=AvatarHeadShot&id="..userId.."&w=100&h=100" else ""
				if entry.avatar.Image~=uri then entry.avatar.Image=uri end
				entry.initial.Text=string.sub(score.name or "?",1,1)
				entry.initial.Visible=not entry.avatar.IsLoaded
				entry.avatar.Position=if landscape then UDim2.fromOffset(72+(index-1)*40,239) else UDim2.fromOffset((width-artSize)/2+(if index==1 then -42 else artSize+8),98)
			end
		end
	end
	local function showArtwork(puzzle,position,size)
		duoArtwork.Position,duoArtwork.Size,duoArtwork.Visible=position,size,puzzle~=nil
		if puzzle and artworkId~=puzzle.id then
			duoArtwork:ClearAllChildren()
			round(duoArtwork,12)
			Art.thumbnail(duoArtwork,puzzle)
			artworkId=puzzle.id
		end
	end
	local random = Random.new()
	local function celebrate(winningTeam, puzzle)
		if reduced then return end
		local colors = {}
		local victory = Shop.get(game:GetService("Players").LocalPlayer:GetAttribute("MosaicVictoryeffects"))
		if winningTeam then
			colors = { if winningTeam == 1 then CORAL else SKY, PAPER, Color3.fromRGB(255, 214, 152) }
		else
			for _, entry in ipairs(puzzle.colors) do table.insert(colors, entry.color) end
		end
		if victory then table.insert(colors, victory.tint) end
		if winningTeam then
			local trophy=make("Frame",{AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.12,.32),Size=UDim2.fromOffset(48,48),BackgroundColor3=Theme.lavender,BorderSizePixel=0},confetti)
			round(trophy,14)
			local cup=make("Frame",{Position=UDim2.fromOffset(12,7),Size=UDim2.fromOffset(24,20),BackgroundColor3=Theme.gold,BorderSizePixel=0},trophy)
			round(cup,7)
			for _,side in ipairs({-1,1}) do
				local handle=make("Frame",{Position=UDim2.fromOffset(if side==-1 then 6 else 30,9),Size=UDim2.fromOffset(12,12),BackgroundColor3=Theme.gold,BorderSizePixel=0},trophy)
				round(handle,5)
			end
			make("Frame",{Position=UDim2.fromOffset(21,24),Size=UDim2.fromOffset(6,9),BackgroundColor3=Theme.gold,BorderSizePixel=0},trophy)
			local foot=make("Frame",{Position=UDim2.fromOffset(14,32),Size=UDim2.fromOffset(20,6),BackgroundColor3=Theme.gold,BorderSizePixel=0},trophy)
			round(foot,3)
			local scale=make("UIScale",{Scale=.5},trophy)
			TweenService:Create(scale,TweenInfo.new(.3,Enum.EasingStyle.Back),{Scale=1}):Play()
			Debris:AddItem(trophy,1.6)
		end
		-- Two waves of paper tiles frame the reveal; the middle stays clear.
		for i = 1, if winningTeam then 14 else 10 do
			local side = if i % 2 == 0 then 1 else -1
			local x = 0.5 + side * random:NextNumber(0.34, 0.48)
			local piece = make("Frame", {
				AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(x, -0.06),
				Size = UDim2.fromOffset(6, if winningTeam then 12 else 6), Rotation = 45,
				BackgroundColor3 = colors[(i - 1) % #colors + 1], BorderSizePixel = 0, ZIndex = 4,
			}, confetti)
			local lantern= victory and victory.visual=="lanterns"
			if lantern then
				piece.Position=UDim2.fromScale(x,.90)
				piece.Size=UDim2.fromOffset(13,17)
				piece.Rotation=0
				piece.BackgroundColor3=if i%2==0 then victory.tint else victory.accent
				round(piece,6)
				make("UIGradient",{Color=ColorSequence.new(Theme.goldLight,piece.BackgroundColor3),Rotation=90},piece)
			end
			local duration = if winningTeam then 1.25 else 1.85
			local delayTime = (i - 1) * 0.065
			TweenService:Create(piece, TweenInfo.new(duration, Enum.EasingStyle.Sine, Enum.EasingDirection.Out, 0, false, delayTime), {
				Position = UDim2.fromScale(x - side * 0.04, if lantern then .10 else .88), Rotation = if lantern then side*12 else side * 165, BackgroundTransparency = 1,
			}):Play()
			Debris:AddItem(piece, duration + delayTime + 0.1)
		end
	end
	local current, currentPuzzle, paletteId, displayedRound, admiredRound = nil, nil, nil, nil, nil
	local buttons = {}
	local reveal = false
	local goUntil, tickKey, tickSecond
	local function playTick(key, second)
		if tickKey == key and tickSecond == second then return end
		tickKey, tickSecond = key, second
		if countdownTween then countdownTween:Cancel() end
		countdownScale.Scale=1
		if not reduced then
			countdownScale.Scale=.95
			countdownTween=TweenService:Create(countdownScale,TweenInfo.new(.24,Enum.EasingStyle.Sine,Enum.EasingDirection.Out),{Scale=1})
			countdownTween:Play()
		end
		if onCountdownTick then onCountdownTick(second) end
	end
	local resultsOpen, optionsOpen, overlayOpen, museumAudioOpen = false, false, false, false
	local api = {}
	local wallet, walletAmount = Drop.balance(gui, UDim2.new(1,-150,0,5), UDim2.fromOffset(100,35),5)
	wallet.Name, wallet.Visible = "PaintDropBalance", false
	local walletGlow=make("UIStroke",{Color=Theme.gold,Transparency=1,Thickness=2},wallet)
	local walletScale=make("UIScale",{Scale=1},wallet)
	local settings = button(gui,"",UDim2.new(1,-49,0,3),UDim2.fromOffset(44,44))
	settings.Name="Settings"
	Theme.icon(settings,"Settings",UDim2.fromOffset(11,11),UDim2.fromOffset(22,22),Theme.purple)
	settings.Visible = false
	local shortcuts = make("Frame",{Name="LobbyShortcuts",AnchorPoint=Vector2.new(.5,1),Position=UDim2.new(.5,0,1,-78),Size=UDim2.fromOffset(340,58),BackgroundTransparency=1,Visible=false},gui)
	local shortcutItems={}
	for index, entry in ipairs({{"Shop","openShop"},{"Collection","openMuseum"},{"Friends","quickFriends"},{"Records","openRanks"}}) do
		local control=button(shortcuts,entry[1],UDim2.new((index-1)/4,3,0,0),UDim2.new(.25,-6,1,0))
		control.BackgroundColor3,control.TextSize,control.TextYAlignment=Theme.cream,12,Enum.TextYAlignment.Bottom
		control.TextScaled=true
		local padding=make("UIPadding",{PaddingBottom=UDim.new(0,6)},control)
		local limit=make("UITextSizeConstraint",{MinTextSize=9,MaxTextSize=12},control)
		local icon=Theme.icon(control,entry[1],UDim2.new(.5,-12,0,6),UDim2.fromOffset(24,24),Theme.purple)
		table.insert(shortcutItems,{control=control,padding=padding,limit=limit,icon=icon})
		control.Activated:Connect(function() onAction(entry[2]) end)
	end
	local actualBalance, animating, pendingReward = nil, false, nil
	local rewardToast = label(gui, UDim2.new(.5,0,.18,0), UDim2.fromOffset(210,35), "", Enum.Font.GothamBold,16)
	rewardToast.AnchorPoint = Vector2.new(.5,.5)
	rewardToast.BackgroundColor3 = Color3.fromRGB(220,239,224)
	rewardToast.BackgroundTransparency = .08
	rewardToast.Name,rewardToast.Visible,rewardToast.ZIndex = "PaintDropReward",false,6
	round(rewardToast,12)
	Drop.icon(rewardToast,UDim2.fromOffset(8,4),UDim2.fromOffset(25,25),6)
	rewardVisuals=make("Frame",{Name="PaintDropFlight",Size=UDim2.fromScale(1,1),BackgroundTransparency=1,Active=false,ZIndex=7},gui)
	local rewardVersion = 0
	local function canShowWallet()
		if reveal or overlayOpen or not current then return false end
		local phase=current.phase
		return phase=="lobby" or phase=="playing" or phase=="preparing" or phase=="countdown" or phase=="waiting" or (phase=="complete" and resultsOpen)
	end
	local function startReward(reward)
		rewardVersion += 1
		local version = rewardVersion
		local amount,balance = reward.amount,reward.balance
		rewardVisuals:ClearAllChildren()
		animating = true
		wallet.Visible = true
		walletAmount.Text = tostring(balance-amount)
		rewardToast.Text = "+" .. tostring(amount)
		local fromResults=results.Visible and rewardStat.Visible
		rewardToast.Visible = not fromResults
		rewardToast.Position = UDim2.new(.5,0,.18,0)
		local origin=UDim2.new(.5,-12,.18,16)
		if fromResults and rewardStat.AbsolutePosition and rewardVisuals.AbsolutePosition then
			local pos, size = rewardStat.AbsolutePosition, rewardStat.AbsoluteSize
			local root = rewardVisuals.AbsolutePosition
			origin=UDim2.fromOffset(pos.X-root.X+size.X/2-12,pos.Y-root.Y+size.Y/2-12)
		end
		if not reduced then
			local target=UDim2.new(wallet.Position.X.Scale,wallet.Position.X.Offset+10,wallet.Position.Y.Scale,wallet.Position.Y.Offset+7)
			for index=1,5 do
				local icon=Drop.icon(rewardVisuals, UDim2.new(origin.X.Scale,origin.X.Offset,origin.Y.Scale,origin.Y.Offset+index*5), UDim2.fromOffset(25,25),7)
				TweenService:Create(icon,TweenInfo.new(Theme.motion.reward,Enum.EasingStyle.Quad,Enum.EasingDirection.In,0,false,index*.06),{Position=target,Size=UDim2.fromOffset(16,16)}):Play()
				Debris:AddItem(icon,1.05)
			end
			for index=1,6 do
				task.delay(.55+index*.08,function()
					if rewardVersion==version then
						walletAmount.Text=tostring(if reduced then actualBalance or balance else math.floor(balance-amount+amount*index/6))
						if index==6 and not reduced and wallet.Visible then
							walletGlow.Transparency=.15
							walletScale.Scale=.96
							TweenService:Create(walletGlow,TweenInfo.new(.45),{Transparency=1}):Play()
							TweenService:Create(walletScale,TweenInfo.new(.26,Enum.EasingStyle.Sine,Enum.EasingDirection.Out),{Scale=1}):Play()
						end
					end
				end)
			end
		else walletAmount.Text=tostring(balance) end
		task.delay(1.8,function()
			if rewardVersion==version then
				rewardToast.Visible,animating=false,false
				walletAmount.Text=tostring(actualBalance or balance)
				wallet.Visible=canShowWallet()
			end
		end)
	end
	local function tryReward()
		if not pendingReward or not canShowWallet() then return end
		local roundKey=tostring(current.sessionId)..":"..tostring(current.roundId)
		-- A save can arrive before the corresponding completion snapshot.
		-- Hold that round's visual award until its camera reveal has finished.
		if pendingReward.token==roundKey and current.phase~="complete" and current.phase~="lobby" then return end
		local reward=pendingReward
		pendingReward=nil
		startReward(reward)
	end
	function api:reward(amount,balance,token)
		actualBalance=balance
		if pendingReward and pendingReward.token==token then return end
		if pendingReward and pendingReward.balance==balance-amount then amount+=pendingReward.amount end
		pendingReward={amount=amount,balance=balance,token=token}
		if not animating then walletAmount.Text=tostring(balance-amount) end
		tryReward()
	end
	-- Pulse only the existing control surface so layout and touch targets stay fixed.
	local function glint(control,tint,duration)
		if reduced or not control or control:FindFirstChild("InkGlint") then return end
		local light = make("Frame", {
			Name = "InkGlint", Size = UDim2.fromScale(1, 1), BackgroundColor3 = tint or PAPER,
			BackgroundTransparency = 0.7, BorderSizePixel = 0, Active = false, ZIndex = control.ZIndex + 1,
		}, control)
		round(light, 7)
		TweenService:Create(light, TweenInfo.new(duration or .28), { BackgroundTransparency = 1 }):Play()
		Debris:AddItem(light, (duration or .28)+.05)
	end
	function api:milestone(major, keys, team)
		if major then glint(if team and battleTracks[team] then battleTracks[team].bar else fill) end
		for _, key in ipairs(keys) do
			local swatch=buttons[key]
			if swatch and not reduced then
				glint(swatch.button,Theme.goldLight,.48)
				swatch.scale.Scale=1.08
				TweenService:Create(swatch.scale,TweenInfo.new(.35,Enum.EasingStyle.Back,Enum.EasingDirection.Out),{Scale=1}):Play()
			end
		end
	end
	for _, control in ipairs({options, viewResults, replay, choose, leaveResults}) do
		control.InputBegan:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
				glint(control)
			end
		end)
	end
	for _, sheet in ipairs({drawer, results, gallery.root}) do
		local resting = sheet.BackgroundTransparency
		sheet:GetPropertyChangedSignal("Visible"):Connect(function()
			if sheet.Visible and not reduced then
				sheet.BackgroundTransparency = math.min(1, resting + 0.22)
				TweenService:Create(sheet, TweenInfo.new(0.14), { BackgroundTransparency = resting }):Play()
			end
		end)
	end
	local saveStatus = label(results, UDim2.fromOffset(12, 119), UDim2.new(1, -24, 0, 21), "", Enum.Font.Gotham, 12)
	local savedProgress
	local player = game:GetService("Players").LocalPlayer
	local skip = button(panel, "Skip tips", UDim2.new(1, -96, 0, 0), UDim2.fromOffset(90, 40))
	skip.Visible = false
	local function layoutHud()
		if not current then return end
		local battle = current.mode == "MosaicBattle" and current.teams ~= nil
		local playing = current.phase == "playing" or current.phase == "preparing" or current.phase == "countdown" or (battle and current.phase == "waiting")
		local lobby = current.phase == "lobby"
		local width = math.min(480,math.max(210,gui.AbsoluteSize.X-20))
		-- On narrow displays the wallet shares the header row, so it cannot
		-- overlap the progress panel or its Options control.
		local inlineWallet=playing and gui.AbsoluteSize.X<710
		wallet.Position=if lobby then UDim2.new(1,-155,0,5) elseif inlineWallet then UDim2.new(.5,width/2-92,0,7) else UDim2.new(1,-104,0,5)
		wallet.Size=if inlineWallet then UDim2.fromOffset(84,30) else UDim2.fromOffset(100,35)
		wallet.Visible=canShowWallet()
		rewardVisuals.Visible=wallet.Visible
		if not wallet.Visible then rewardToast.Visible=false end
		tryReward()
		settings.Visible, shortcuts.Visible = lobby and not overlayOpen, lobby and not overlayOpen
		if lobby then
			local w,h=gui.AbsoluteSize.X,gui.AbsoluteSize.Y
			local profile=LobbyLayout.profile(w,h,UserInputService.TouchEnabled)
			local controls=if profile=="desktop" then nil else LobbyLayout.touchBounds(playerGui,w,h,false)
			local dock=LobbyLayout.navigation(w,h,profile,controls)
			shortcuts.Size=UDim2.fromOffset(dock.navWidth,dock.navHeight)
			shortcuts.Position=UDim2.new(.5,0,1,-dock.navBottom)
			for _,item in ipairs(shortcutItems) do
				item.limit.MaxTextSize=dock.textSize
				item.control.TextSize=dock.textSize
				item.padding.PaddingBottom=UDim.new(0,dock.paddingBottom)
				item.icon.Position=UDim2.new(.5,-dock.iconSize/2,0,dock.iconTop)
				item.icon.Size=UDim2.fromOffset(dock.iconSize,dock.iconSize)
			end
			musicButton.Visible,soundButton.Visible,effectsButton.Visible=true,true,true
			panel.Visible = false
			drawer.Visible = museumAudioOpen or (optionsOpen and not overlayOpen)
			drawer.Position, drawer.Size = UDim2.new(.5,0,0,92), UDim2.fromOffset(math.min(340, math.max(200, gui.AbsoluteSize.X-20)),50)
			layoutAudio(drawer,0,5,40)
			change.Visible,leaveGame.Visible=false,false
			return
		end
		local teaching = skip.Visible and playing
		local waiting = current.phase == "arenaWait"
		options.Visible = playing
		drawer.Visible = playing and optionsOpen and panel.Visible and not overlayOpen
		options.Text = if optionsOpen then "Close" else "Options"
		musicButton.Visible, soundButton.Visible, effectsButton.Visible = not waiting, not waiting, not waiting
		if waiting then
			drawer.Visible = false
			panel.Size = UDim2.new(0.9, 0, 0, 70)
			panel.Position = UDim2.new(0.5, 0, 0, 4)
			title.Position, title.Size, title.TextSize = UDim2.fromOffset(14, 5), UDim2.new(1, -28, 0, 19), 14
			message.Position, message.Size, message.TextSize = UDim2.fromOffset(14, 25), UDim2.new(1, -28, 0, 39), 12
			message.Visible, message.TextScaled, message.TextWrapped = true, false, true
			progress.Visible, individual.Visible, track.Visible = false, false, false
			arenaReturn.Position = UDim2.new(0.5, 0, 0, 80)
			return
		end
		local info = teaching or (not battle and (current.phase ~= "playing" or not current.active or current.seat==0))
		local height = if battle then 79 elseif teaching then 110 elseif info then 101 else 75
		panel.Size, panel.Position = UDim2.fromOffset(width,height), UDim2.new(.5,0,0,4)
		panel.BackgroundTransparency = .08
		title.Position,title.Size,title.TextSize = UDim2.fromOffset(12,3),UDim2.new(1,if inlineWallet then -174 else -90,0,25),15
		options.Position,options.Size=UDim2.new(1,if inlineWallet then -160 else -72,0,3),UDim2.fromOffset(if inlineWallet then 62 else 67,if teaching then 30 else 34)
		options.TextSize = 12
		message.Visible = info
		message.Position,message.Size,message.TextSize = UDim2.fromOffset(12,29),UDim2.new(1,if teaching then -94 else -83,0,22),12
		message.TextWrapped,message.TextScaled = info,info
		skip.Position,skip.Size = UDim2.new(1,-78,0,36),UDim2.fromOffset(73,24)
		local y = if teaching then 62 elseif info then 58 else 30
		progress.Position,progress.Size,progress.TextSize = UDim2.fromOffset(12,y),UDim2.new(.57,-12,0,24),20
		progress.TextColor3,progress.Font = Theme.teal,Theme.title
		individual.Position,individual.Size,individual.TextSize=UDim2.new(.57,0,0,y),UDim2.new(.43,-12,0,24),12
		individual.TextXAlignment = Enum.TextXAlignment.Right
		progress.Visible,individual.Visible,track.Visible=not battle,true,not battle
		track.Position,track.Size = UDim2.new(0,12,1,-16),UDim2.new(1,-24,0,10)
		if battle then
			individual.Position,individual.Size,individual.TextSize=UDim2.fromOffset(12,27),UDim2.new(1,-24,0,15),11
			individual.TextXAlignment=Enum.TextXAlignment.Left
			for index,item in ipairs(battleTracks) do
				item.caption.Position,item.caption.Size=UDim2.new((index-1)/2,if index==1 then 12 else 4,0,43),UDim2.new(.5,-16,0,18)
				item.caption.TextSize=14
				item.base.Position,item.base.Size=UDim2.new((index-1)/2,if index==1 then 12 else 4,1,-15),UDim2.new(.5,-16,0,9)
			end
		end
		drawer.Position,drawer.Size=UDim2.new(.5,0,0,height+8),UDim2.fromOffset(math.min(355,width),96)
		layoutAudio(drawer,0,5,40)
		change.Parent,leaveGame.Parent=drawer,drawer
		change.Position,change.Size=UDim2.fromOffset(6,50),UDim2.new(.5,-9,0,40)
		leaveGame.Position,leaveGame.Size=if battle then UDim2.fromOffset(6,50) else UDim2.new(.5,3,0,50),if battle then UDim2.new(1,-12,0,40) else UDim2.new(.5,-9,0,40)
		change.Visible,leaveGame.Visible=playing and not battle,playing
		leaveGame.Text=if battle then "Return to lobby" else "Return to plaza"
		local touch=UserInputService.TouchEnabled
		local portrait=touch and gui.AbsoluteSize.X<480
		local available=math.min(530,math.max(212,gui.AbsoluteSize.X-(if touch and not portrait then 190 else 20)))
		local count=if currentPuzzle then #currentPuzzle.colors else 4
		local maxColumns=math.min(count,math.max(2,math.floor((available-12)/54)))
		local rows=math.ceil(count/maxColumns)
		local columns=math.ceil(count/rows)
		local cellHeight=if gui.AbsoluteSize.Y<400 and rows>1 then 52 else 65
		local paletteWidth=math.min(available,columns*69+12)
		local paletteHeight=rows*cellHeight+(rows-1)*4+12
		bottom.Size=UDim2.fromOffset(paletteWidth,paletteHeight)
		bottom.Position=UDim2.new(.5,0,1,if portrait then -94 else -8)
		palette.Position,palette.Size=UDim2.fromOffset(6,6),UDim2.new(1,-12,1,-12)
		paletteLayout.CellPadding=UDim2.fromOffset(4,4)
		paletteLayout.CellSize=UDim2.new(1/columns,-4,0,cellHeight)
		paletteLayout.FillDirectionMaxCells=columns
		paletteLayout.HorizontalAlignment=Enum.HorizontalAlignment.Center
		bottom.Visible=not reveal and playing and not optionsOpen
	end
	local moved, dismissed = false, false
	local paintedAtPick
	local function dismissTips(reason)
		if not skip.Visible then return end
		dismissed = true
		skip.Visible = false
		message.Size, message.TextScaled = UDim2.new(1, -28, 0, 18), false
		title.Text = if current.mode == "Solo" then "SOLO STUDIO" else "DUO MOSAIC"
		message.Text = "Walk over tiles matching your selected color."
		onAction("dismissTutorial", reason)
		layoutHud()
	end
	skip.Activated:Connect(function() dismissTips("skipped") end)
	local function updateTips()
		local active = current and current.phase == "playing" and current.seat ~= 0
			and (current.mode == "Solo" or current.mode == "ClassicDuo")
			and savedProgress and savedProgress.showTutorial and not dismissed
		skip.Visible = active == true
		message.Size = UDim2.new(1, if active then -116 else -28, 0, 18)
		message.TextScaled = active == true
		if not active then
			if current and current.phase=="playing" and current.mode~="MosaicBattle" and currentPuzzle then title.Text=currentPuzzle.name .. (if current.mode=="Solo" then " · Solo" else " · Duo") end
			return
		end
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local painted = current.individual or 0
		if painted > 0 or (humanoid and humanoid.MoveDirection.Magnitude > 0) then moved = true end
		if not moved then
			title.Text = "1 / 3   MOVE"
			message.Text = if UserInputService.TouchEnabled then "Drag on the left to walk."
				elseif UserInputService.GamepadEnabled then "Move with the left stick."
				else "Walk with WASD or arrows."
		elseif not paintedAtPick then
			title.Text = "2 / 3   PICK A COLOR"
			message.Text = "Pick a color below."
		elseif painted > paintedAtPick then
			dismissTips("completed")
		else
			title.Text = "3 / 3   PAINT"
			message.Text = "Walk on " .. current.selected .. " tiles to paint."
		end
	end
	local function updateNext()
		if not current or current.mode ~= "ClassicDuo" or current.phase ~= "complete" then return end
		local mine = current.yourNext and current.yourNext ~= ""
		local theirs = current.partnerNext and current.partnerNext ~= ""
		choose.Text = if mine then "Cancel play again" else "Play again"
		replay.Text = if current.yourNext == "replay" then "Replay selected" else "Replay puzzle"
		nextStatus.Text = if mine then "Waiting for your partner to finish viewing."
			elseif theirs then "Your partner is ready to paint again."
			else "Continue whenever you are both ready."
	end
	local celebratedCollection,celebratedReward
	local function updateResult()
		if not current or not currentPuzzle or current.phase~="complete" then return end
		local saved=savedProgress and savedProgress.lastSave
		local confirmed=saved and saved.sessionId==current.sessionId and saved.roundId==current.roundId
		local battle=current.mode=="MosaicBattle"
		rewardStat.Text=if confirmed then "+"..tostring(saved.reward or 0).."\nEarned" elseif battle and not current.rewardEligible then "+0\nEarned" else "—\nSaving"
		local economy=savedProgress and savedProgress.loaded and savedProgress.economy
		local goal
		if confirmed and economy and (saved.reward or 0)>0 then
			for _,item in ipairs(Shop.list) do
				if item.currency=="PaintDrops" and not item.collectionId and not (economy.owned and economy.owned[item.id])
					and (not goal or item.cost<goal.cost) then goal=item end
			end
		end
		rewardGoal.Visible=goal~=nil
		if goal then
			local missing=math.max(0,goal.cost-economy.balance)
			rewardGoal.Text=if missing==0 then goal.name.." is ready to unlock!" else tostring(missing).." more Drops for "..goal.name
		end
		local key=tostring(current.sessionId)..":"..tostring(current.roundId)
		if confirmed and not reveal and resultsOpen and celebratedReward~=key then
			celebratedReward=key
			if (saved.reward or 0)>0 then glint(rewardStat) end
			if onAchievement and not saved.collectionComplete then
				if saved.personalBest then onAchievement("best")
				elseif (saved.reward or 0)>0 then onAchievement("reward") end
			end
		end
		if battle then return end
		if not confirmed then
			resultTitle.Text="Mosaic complete!"
			resultTitle.TextColor3=Theme.ink
			saveStatus.BackgroundTransparency=1
			saveStatus.TextColor3=Theme.muted
			saveStatus.Text=if savedProgress and savedProgress.status=="retrying" then "Save pending · Retrying…" else "Saving artwork…"
			updateNext()
			return
		end
		resultTitle.Text=if saved.collectionComplete then "★ Collection complete!" elseif saved.personalBest then "★ New personal best!" elseif saved.added then "Added to your museum!" else "Mosaic complete!"
		resultTitle.TextColor3=if saved.collectionComplete or saved.personalBest then Color3.fromRGB(139,94,27) else Theme.purple
		saveStatus.BackgroundTransparency=if saved.collectionComplete then 0 else 1
		saveStatus.BackgroundColor3=Theme.gold
		saveStatus.TextColor3=if saved.collectionComplete then Color3.fromRGB(108,72,20) else Theme.muted
		for _, group in ipairs(Catalog.collections(catalog)) do
			if group.collection.id==currentPuzzle.collectionId then
				local count, percent=Art.totals(group.puzzles,savedProgress.completed)
				saveStatus.Text=string.format("%s  ·  %d/%d collected  ·  %d%%",group.collection.name,count,#group.puzzles,percent)
				break
			end
		end
		if saved.collectionComplete and not reveal and resultsOpen and celebratedCollection~=key then
			celebratedCollection=key
			if onAchievement then onAchievement("collection") end
			if not reduced then
				for index=1,12 do
					local side=if index%2==0 then 1 else -1
					local x=.5+side*(.35+(index%3)*.045)
					local star=label(confetti,UDim2.fromScale(x,.05),UDim2.fromOffset(19,19),"★",Theme.title,18)
					star.TextColor3,star.Rotation=Theme.gold,index*27
					TweenService:Create(star,TweenInfo.new(1.4,Enum.EasingStyle.Sine,Enum.EasingDirection.Out,0,false,index*.055),{Position=UDim2.fromScale(x,.85),Rotation=side*140,TextTransparency=1}):Play()
					Debris:AddItem(star,2.2)
				end
			end
		end
		updateNext()
	end
	round(saveStatus,10)
	saveStatus.TextScaled = true
	make("UITextSizeConstraint", { MaxTextSize = 13 }, saveStatus)
	function api:setAudioPreferences(preferences)
		musicVolume, effectsVolume = preferences.music, preferences.effects
		settingsChanged()
	end
	function api:setMuseumAudioOpen(value)
		museumAudioOpen = value
		gui.DisplayOrder = if value then 9 else 0
		layoutHud()
	end
	function api:setProgress(data)
		savedProgress = data
		actualBalance = data.loaded and data.economy and data.economy.balance
		if not animating and not pendingReward then walletAmount.Text = if actualBalance then tostring(actualBalance) else "—" end
		gallery:setProgress(data)
		updateTips()
		if current and current.phase == "complete" then updateResult() end
		layoutHud()
	end
	local function formatTime(duration)
		local seconds = math.max(0, math.floor(duration))
		return string.format("%d:%02d", math.floor(seconds / 60), seconds % 60)
	end
	local function layoutCozyResults(data,puzzle)
		local duo=data.mode=="ClassicDuo"
		local landscape=gui.AbsoluteSize.X>=gui.AbsoluteSize.Y
		local width,height=if landscape then 520 else 340,if landscape then 303 else 464
		if not duo then height-=44 end
		resultDesignWidth,resultDesignHeight=width,height
		resultsConstraint.MaxSize=Vector2.new(width,height)
		results.AnchorPoint,results.Position=Vector2.new(.5,.5),UDim2.new(.5,0,.5,18)
		results.Size=UDim2.fromOffset(width,height)
		fitResults()
		local artSize=if landscape then 194 else 150
		showArtwork(puzzle,UDim2.fromOffset(if landscape then 12 else (width-artSize)/2,40),UDim2.fromOffset(artSize,artSize))
		showPortraits(data,landscape,width,artSize)
		resultTitle.Position,resultTitle.Size,resultTitle.TextSize=UDim2.fromOffset(10,5),UDim2.new(1,-56,0,30),22
		resultTitle.TextScaled=true
		local x=if landscape then 218 else 12
		local columnWidth=width-x-12
		local y=if landscape then 40 else 194
		local function place(control,offset,h)
			control.Position,control.Size=UDim2.fromOffset(x,y+offset),UDim2.fromOffset(columnWidth,h)
		end
		place(summary,0,24)
		summary.Text=puzzle and puzzle.name or "Mosaic"
		summary.Font,summary.TextSize=Theme.title,16
		local statsWidth=math.floor((columnWidth-10)/3)
		for index,control in ipairs({timeStat,duoTiles,rewardStat}) do
			control.Position,control.Size=UDim2.fromOffset(x+(index-1)*(statsWidth+5),y+27),UDim2.fromOffset(statsWidth,49)
			control.Visible=true
		end
		rewardStat.TextXAlignment=Enum.TextXAlignment.Right
		timeStat.Text=formatTime(data.completionTime).."\nTime"
		duoTiles.Text=if duo then string.format("%d\nTogether",data.completed) else string.format("%d\nTiles",data.completed)
		local offset=80
		place(rewardGoal,offset,20)
		offset+=22
		contributions.Visible,nextStatus.Visible=duo,duo
		if duo then
			place(contributions,offset,22)
			local partner=if data.partnerName and data.partnerName~="" then data.partnerName else "Partner"
			contributions.Text=string.format("You: %d tiles  ·  %s: %d tiles",data.individual or 0,partner,data.partnerIndividual or 0)
			offset+=24
		end
		place(saveStatus,offset,25)
		offset+=27
		if duo then place(nextStatus,offset,18) offset+=20 end
		place(choose,offset,40)
		local half=math.floor((columnWidth-6)/2)
		replay.Position,replay.Size=UDim2.fromOffset(x,y+offset+44),UDim2.fromOffset(half,40)
		leaveResults.Position,leaveResults.Size=UDim2.fromOffset(x+half+6,y+offset+44),UDim2.fromOffset(columnWidth-half-6,40)
		leaveResults.Text=if duo then "Return to lobby" else "Return to plaza"
		for _,card in ipairs(battleResults) do card.Visible=false end
	end
	local function battleOutcome(data)
		if data.battleReason == "unready" then return "Match canceled" end
		if data.winner == 0 then return "Draw" end
		return data.teams[data.winner].name .. " wins!"
	end
	local function layoutBattleResults(data,puzzle)
		local landscape=gui.AbsoluteSize.X>=gui.AbsoluteSize.Y
		local width,height=if landscape then 550 else 340,if landscape then 296 else 380
		resultDesignWidth,resultDesignHeight=width,height
		resultsConstraint.MaxSize=Vector2.new(width,height)
		results.AnchorPoint,results.Position=Vector2.new(.5,.5),UDim2.new(.5,0,.5,18)
		results.Size=UDim2.fromOffset(width,height)
		fitResults()
		showPortraits(data,landscape,width,0)
		duoTiles.Visible,contributions.Visible,nextStatus.Visible=false,false,false
		saveStatus.Visible,choose.Visible,timeStat.Visible=false,false,false
		rewardStat.Visible=true
		local artSize=if landscape then 170 else 88
		showArtwork(puzzle,UDim2.fromOffset(if landscape then 12 else (width-artSize)/2,37),UDim2.fromOffset(artSize,artSize))
		local x=if landscape then 194 else 10
		local y=if landscape then 38 else 129
		local columnWidth=width-x-10
		resultTitle.Position,resultTitle.Size,resultTitle.TextSize=UDim2.fromOffset(8,5),UDim2.new(1,-56,0,30),20
		resultTitle.Text=battleOutcome(data)
		resultTitle.BackgroundTransparency=1
		resultTitle.TextColor3=if data.winner==data.team then Color3.fromRGB(139,94,27) elseif data.winner==1 then CORAL elseif data.winner==2 then SKY else INK
		local reason=if data.battleReason=="forfeit" then "Player left" elseif data.battleReason=="time" then "Time limit reached" elseif data.battleReason=="unready" then "A full team did not arrive" else "Race completed"
		summary.Position,summary.Size=UDim2.fromOffset(x,y),UDim2.fromOffset(columnWidth,34)
		summary.Text=(if data.completed==data.total then "" else "Target · ")..(puzzle and puzzle.name or "Mosaic").."\n"..reason.." · "..formatTime(data.completionTime)
		summary.Font,summary.TextSize=Theme.body,12
		local half=math.floor((columnWidth-8)/2)
		for index,card in ipairs(battleResults) do
			local team=data.teams[index]
			local percentage=if team.total==0 then 0 else math.floor(team.completed*100/team.total)
			local time=if team.completionTime~=nil then "Finished in "..formatTime(team.completionTime) else "Incomplete"
			local lines={string.format("%s · %d%%",team.name,percentage),string.format("%d/%d tiles · %s",team.completed,team.total,time)}
			for _,score in ipairs(data.scores) do
				if score.team==index then table.insert(lines,string.format("%s: %d",score.name,score.count)) end
			end
			card.Text,card.Visible=table.concat(lines,"\n"),true
			card.Position,card.Size=UDim2.fromOffset(x+(index-1)*(half+8),y+37),UDim2.fromOffset(half,94)
		end
		rewardStat.Position,rewardStat.Size=UDim2.fromOffset(x,y+136),UDim2.fromOffset(columnWidth,36)
		rewardStat.TextXAlignment=Enum.TextXAlignment.Center
		rewardGoal.Position,rewardGoal.Size=UDim2.fromOffset(x,y+174),UDim2.fromOffset(columnWidth,20)
		replay.Position,replay.Size=UDim2.fromOffset(x,height-45),UDim2.fromOffset(half,40)
		leaveResults.Position,leaveResults.Size=UDim2.fromOffset(x+half+8,height-45),UDim2.fromOffset(half,40)
		leaveResults.Text="Return to lobby"
	end
	local function updateClock()
		local now = workspace:GetServerTimeNow()
		if not current then return end
		if current.phase == "preparing" or current.phase == "waiting" then
			countdown.Size = UDim2.fromOffset(200, 72)
			countdown.Text = "Getting ready…"
			return
		end
		if goUntil and now >= goUntil then
			goUntil = nil
			countdown.Visible = false
		end
		if not current.roundStartedAt then return end
		local elapsed = now - current.roundStartedAt
		if current.phase == "countdown" then
			local second = math.max(0, math.ceil(-elapsed))
			countdown.Size = UDim2.fromOffset(148, 76)
			countdown.Text = if second > 0 then "Get ready\n" .. second else "Get ready…"
			if second > 0 then
				playTick(tostring(current.sessionId) .. ":" .. current.roundId .. ":" .. current.roundStartedAt, second)
			end
		elseif current.phase == "playing" and current.mode == "MosaicBattle" then
			individual.Text = "Elapsed " .. formatTime(math.min(elapsed, current.roundLimit))
				.. "   •   Limit " .. formatTime(current.roundLimit)
		end
	end
	local function fraction(team)
		return if team.total == 0 then 0 else team.completed / team.total
	end
	local function updateArea()
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local nearest, distance = nil, 22
		if root then
			for _, area in ipairs(current.areas or {}) do
				local offset = area.position - root.Position
				local horizontal = Vector2.new(offset.X, offset.Z).Magnitude
				if horizontal < distance then
					nearest, distance = area, horizontal
				end
			end
		end
		panel.Size = UDim2.new(0.9, 0, 0, if nearest then 90 else 128)
		if nearest then
			title.Text = string.upper(nearest.name)
			message.Text = nearest.detail
			progress.Text, individual.Text = "", ""
		else
			title.Text = "MOSAIC ISLAND"
			message.Text = current.message or "Follow the pink path to Classic Duo."
			progress.Text = "North · Classic Duo     South · Mosaic Museum"
			individual.Text = "West · Solo Studio     East · Mosaic Battle"
		end
	end
	local timerBudget = 0
	RunService.Heartbeat:Connect(function(dt)
		timerBudget += dt
		if timerBudget >= 0.25 then
			timerBudget = 0
			if current and current.phase == "lobby" then
				updateArea()
				layoutHud()
			else
				updateClock()
				if skip.Visible then updateTips() layoutHud() end
			end
		end
	end)
	local function makePalette(puzzle, id)
		for _, item in pairs(buttons) do item.cell:Destroy() end
		buttons = {}
		for order, entry in ipairs(puzzle.colors) do
			local cell=make("Frame",{Name="Swatch_"..entry.key,LayoutOrder=order,BackgroundColor3=PAPER,BorderSizePixel=0},palette)
			round(cell,12)
			local colorButton=button(cell,entry.key,UDim2.fromOffset(3,3),UDim2.new(1,-6,1,-22))
			colorButton.Name,colorButton.BackgroundColor3="Color_"..entry.key,entry.color
			local function linear(c) return if c<=.04045 then c/12.92 else ((c+.055)/1.055)^2.4 end
			local luma=linear(entry.color.R)*.2126+linear(entry.color.G)*.7152+linear(entry.color.B)*.0722
			colorButton.TextColor3=if luma<.21 then Color3.new(1,1,1) else Color3.fromRGB(38,31,46)
			colorButton.Font,colorButton.TextSize=Theme.title,24
			local stroke=make("UIStroke",{ApplyStrokeMode=Enum.ApplyStrokeMode.Border},colorButton)
			local count=label(cell,UDim2.new(0,0,1,-18),UDim2.new(1,0,0,17),"",Theme.bold,11)
			count.Name="Remaining_"..entry.key
			count.TextScaled=true
			make("UITextSizeConstraint",{MaxTextSize=12},count)
			local finishScale=make("UIScale",{Scale=1},colorButton)
			buttons[entry.key]={cell=cell,button=colorButton,stroke=stroke,count=count,scale=finishScale}
			colorButton.Activated:Connect(function()
				if current and (current.phase=="playing" or current.phase=="countdown" or current.phase=="preparing") and table.find(current.allowedColors,entry.key) and (current.remaining[entry.key] or 0)>0 then
					if skip.Visible then paintedAtPick=current.individual or 0 end
					onAction("select",entry.key)
				end
			end)
		end
		paletteId=id
	end
	function api:setReveal(value)
		if reveal == value then return end
		reveal = value
		rewardVisuals.Visible=not value
		if value then
			rewardToast.Visible,wallet.Visible=false,false
			confetti:ClearAllChildren()
		end
		if current then self:update(current, currentPuzzle) end
	end
	function api:finishReveal()
		if not reveal or not current or current.phase~="complete" then return end
		resultsOpen=false
		self:setReveal(false)
	end
	function api:update(data, puzzle)
		local sameRound = current and current.sessionId == data.sessionId and current.roundId == data.roundId
		if sameRound and current.phase == "countdown" and data.phase == "playing" then
			goUntil = workspace:GetServerTimeNow() + 0.7
			countdown.Text = "Paint!"
			playTick(tostring(data.sessionId) .. ":" .. data.roundId .. ":" .. data.roundStartedAt, 0)
		elseif not sameRound or data.phase ~= "playing" then
			goUntil = nil
		end
		if not current or current.phase ~= data.phase or current.sessionId ~= data.sessionId or current.roundId ~= data.roundId then
			optionsOpen, resultsOpen = false, false
		end
		if not current or current.roundId ~= data.roundId or current.sessionId ~= data.sessionId then
			moved, paintedAtPick = false, nil
		end
		current, currentPuzzle = data, puzzle
		skip.Visible = false
		message.Size, message.TextScaled = UDim2.new(1, -28, 0, 18), false
		local solo, battle = data.mode == "Solo", data.mode == "MosaicBattle"
		local battleRound = battle and data.teams ~= nil
		local selecting = data.phase == "choose" or data.phase == "soloMenu"
		gallery.root.Visible = selecting and not reveal
		panel.Visible = not selecting and not reveal and data.phase ~= "complete" and not overlayOpen
		bottom.Visible = not reveal and (data.phase == "playing" or data.phase == "preparing" or data.phase == "countdown" or (battleRound and not data.finished))
		local bottomOffset = if battleRound and UserInputService.TouchEnabled and gui.AbsoluteSize.Y >= 400 then -66 else -12
		bottom.Position = UDim2.new(0.5, 0, 1, bottomOffset)
		countdown.Visible = not reveal and (data.phase == "preparing" or data.phase == "waiting" or data.phase == "countdown" or goUntil ~= nil)
		if data.phase == "preparing" or data.phase == "waiting" or data.phase == "countdown" then updateClock() end
		if data.phase ~= "lobby" then panel.Size = UDim2.new(0.9, 0, 0, 144) end
		track.Visible = not battleRound
		for index, item in ipairs(battleTracks) do
			item.base.Visible, item.caption.Visible = battleRound, battleRound
			if battleRound then
				local team = data.teams[index]
				setBar(item.bar, fraction(team), sameRound == true)
				item.caption.Text = string.format("%s %d%%", team.name, math.floor(fraction(team) * 100))
			end
		end
		change.Visible = not battleRound
		leaveGame.Position = if battleRound then UDim2.fromOffset(8, 60) else UDim2.new(0.5, 4, 0, 65)
		leaveGame.Size = if battleRound then UDim2.new(1, -16, 0, 40) else UDim2.new(0.5, -12, 0, 30)
		local completed = data.phase == "complete" and data.seat ~= 0
		results.Visible = completed and not reveal and resultsOpen
		viewResults.Visible = completed and not reveal and not resultsOpen
		arenaReturn.Visible = data.phase == "arenaWait" and data.arenaButton ~= nil
		arenaReturn.Text = data.arenaButton or "Return to plaza"
		if data.phase == "arenaWait" then
			gallery:hide()
			title.Text = if solo then "SOLO STUDIO" else "MOSAIC ARENA"
			message.Text = data.message or ""
			progress.Text, individual.Text = "", ""
			setBar(fill,0,false)
			layoutHud()
			confetti:ClearAllChildren()
			return
		end
		if data.phase == "lobby" then
			gallery:hide()
			track.Visible = false
			updateArea()
			layoutHud()
			confetti:ClearAllChildren()
			return
		end
		title.Text = if battleRound then "Mosaic Battle · " .. data.teams[data.team].name elseif puzzle then puzzle.name .. (if solo then " · Solo" else " · Duo") else (if solo then "Solo Studio" else "Classic Duo")
		if selecting then
			gallery:update(data)
			layoutHud()
			confetti:ClearAllChildren()
			return
		end
		gallery:hide()
		local roundKey = tostring(data.sessionId) .. ":" .. tostring(data.roundId)
		if puzzle and paletteId ~= roundKey then makePalette(puzzle, roundKey) end
		if battleRound then
			message.Text = if data.phase == "waiting" then "Waiting for all players to spawn…" elseif data.phase == "countdown" then "Get ready to paint" else "You painted " .. data.individual .. " tiles"
		elseif data.phase == "preparing" or data.phase == "countdown" then message.Text = "Choose a color while you wait."
		elseif data.seat == 0 then message.Text = "Watching: two players are painting."
		elseif data.finished then message.Text = if solo then "Your mosaic is complete!" else "Complete! Enjoy your mosaic together."
		elseif not data.active then message.Text = "Paused: waiting for a second player."
		elseif solo then message.Text = "Walk over tiles matching your selected color."
		else message.Text = data.colorRule .. " palette · Walk over matching tiles." end
		if not battle and (data.phase == "countdown" or data.phase == "preparing") then title.Text = "GET READY" end
		updateTips()
		local fraction = if data.total == 0 then 0 else data.completed / data.total
		if battleRound then
			progress.Text = ""
			individual.Text = if data.phase == "waiting" then "Waiting for all four players…" elseif data.phase == "countdown" then "Get ready to paint" else "Elapsed " .. formatTime(data.completionTime)
			updateClock()
		else
			progress.Text=string.format("%d%% complete",math.floor(fraction*100))
			individual.Text=string.format("%d / %d tiles",data.completed,data.total)
		end
		setBar(fill,fraction,sameRound==true)
		for key,item in pairs(buttons) do
			local allowed=table.find(data.allowedColors,key)~=nil
			local remaining=data.remaining[key] or 0
			local selected=key==data.selected and allowed and remaining>0
			item.cell.BackgroundColor3=if selected then Theme.lavender elseif remaining==0 then Theme.mintLight else PAPER
			item.button.BackgroundTransparency=if remaining==0 then .13 elseif not allowed then .65 else 0
			item.button.TextTransparency=if not allowed then .5 else 0
			item.button.AutoButtonColor=allowed and remaining>0
			item.stroke.Color=if selected then Theme.purple elseif remaining==0 then Theme.teal else PAPER
			item.stroke.Thickness=if selected then 3 elseif remaining==0 then 2 else 1
			item.count.Text=if remaining==0 then "✓ Done" elseif not allowed then tostring(remaining).." · partner" else tostring(remaining).." left"
			item.count.TextColor3=if remaining==0 or selected then Theme.teal else Theme.muted
		end
		if completed then
			saveStatus.Visible = not battleRound
			local won = battleRound and data.winner == data.team
			resultTitle.BackgroundTransparency=1
			choose.Visible=not battleRound
			choose.Text=if solo then "Paint another mosaic" else "Paint another together"
			replay.Text = if battleRound then (if not data.canRematch then "Rematch unavailable" elseif data.votedRematch then string.format("Cancel rematch  %d / 4", data.rematches) else string.format("Rematch  %d / 4", data.rematches))
				elseif data.active then "Replay this puzzle" else "Waiting for another player"
			replay.AutoButtonColor = not battleRound or data.canRematch
			replay.TextTransparency = if battleRound and not data.canRematch then 0.42 else 0
			if battleRound then layoutBattleResults(data,puzzle) else layoutCozyResults(data,puzzle) end
			updateResult()
			if not reveal and not resultsOpen and admiredRound~=roundKey then
				admiredRound=roundKey
				-- The camera reserves this bottom strip outside the mosaic.
				-- A few small sparks drift near its corners, leaving the art clear.
				if not reduced and (not battleRound or won) then
					for index=1,6 do
						local side=if index%2==0 then 1 else -1
						local x=.5+side*(.3+(index%3)*.06)
						local spark=label(confetti,UDim2.new(x,0,1,-24),UDim2.fromOffset(12,12),"✦",Theme.title,12)
						spark.AnchorPoint=Vector2.new(.5,.5)
						spark.TextColor3=if index%2==0 then Theme.gold else Theme.pink
						TweenService:Create(spark,TweenInfo.new(.9,Enum.EasingStyle.Sine,Enum.EasingDirection.Out,0,false,index*.06),{
							Position=UDim2.new(x+side*.025,0,1,-51),TextTransparency=1,
						}):Play()
						Debris:AddItem(spark,1.4)
					end
				end
			end
			if not reveal and resultsOpen and displayedRound ~= roundKey then
				displayedRound = roundKey
				if puzzle and (not battleRound or won) then celebrate(if battleRound then data.team else nil, puzzle) end
			end
		elseif data.phase ~= "complete" then confetti:ClearAllChildren() end
		layoutHud()
	end
	function api:setOverlayOpen(value)
		overlayOpen = value
		if value then optionsOpen = false end
		if current then self:update(current, currentPuzzle) end
	end
	settings.Activated:Connect(function() optionsOpen = not optionsOpen layoutHud() end)
	options.Activated:Connect(function()
		optionsOpen = not optionsOpen
		layoutHud()
	end)
	viewResults.Activated:Connect(function()
		if not current or current.phase~="complete" or current.seat==0 or reveal or resultsOpen then return end
		confetti:ClearAllChildren()
		resultsOpen = true
		api:update(current,currentPuzzle)
	end)
	closeResults.Activated:Connect(function()
		if not current or current.phase~="complete" then return end
		resultsOpen=false
		confetti:ClearAllChildren()
		rewardVisuals:ClearAllChildren()
		api:update(current,currentPuzzle)
	end)
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		if current then api:update(current, currentPuzzle) end
	end)
	change.Activated:Connect(function() if current and current.seat ~= 0 then onAction("choose") end end)
	leaveGame.Activated:Connect(function() if current and current.seat ~= 0 then onAction("leave") end end)
	leaveResults.Activated:Connect(function() if current and current.seat ~= 0 then onAction("leave") end end)
	replay.Activated:Connect(function()
		if current and current.seat ~= 0 and current.active and (current.mode ~= "MosaicBattle" or current.canRematch) then
			onAction("replay")
		end
	end)
	choose.Activated:Connect(function()
		if current and current.seat ~= 0 and current.phase == "complete" then
			onAction(if current.mode == "ClassicDuo" and current.yourNext and current.yourNext ~= "" then "cancelNext" else "choose")
		end
	end)
	settingsChanged()
	return api
end
return HUD
