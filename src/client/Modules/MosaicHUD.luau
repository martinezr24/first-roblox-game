local Theme = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("DesignTokens"))
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local PuzzleGallery = require(script.Parent:WaitForChild("PuzzleGallery"))
local Art = require(script.Parent:WaitForChild("ArtworkUI"))
local shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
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
function HUD.mount(playerGui, catalog, onAction, onSettings, onCountdownTick)
	local gui = make("ScreenGui", { Name = "DuoMosaicHUD", ResetOnSpawn = false }, playerGui)
	local panel = make("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 8), Size = UDim2.new(0.9, 0, 0, 144), BackgroundColor3 = PAPER, BackgroundTransparency = 0.06, BorderSizePixel = 0 }, gui)
	make("UISizeConstraint", { MaxSize = Vector2.new(400, 144) }, panel) round(panel, 14)
	panel.Name = "StatusPanel"
	local function panelText(y, h, font, size) local v = label(panel, UDim2.fromOffset(14, y), UDim2.new(1, -28, 0, h), "", font, size) v.TextXAlignment = Enum.TextXAlignment.Left v.TextTruncate = Enum.TextTruncate.AtEnd v.TextWrapped = false return v end
	local title = panelText(6, 20, Enum.Font.GothamBold, 15) title.Text = "DUO MOSAIC" title.Font = Theme.title
	local message, progress, individual = panelText(28, 18, Enum.Font.Gotham, 12), panelText(47, 18, Enum.Font.GothamBold, 12), panelText(66, 18, Enum.Font.Gotham, 12)
	local track = make("Frame", { Position = UDim2.new(0, 14, 0, 92), Size = UDim2.new(1, -28, 0, 9), BackgroundColor3 = Color3.fromRGB(226, 233, 224), BorderSizePixel = 0 }, panel) round(track, 5)
	local fill = make("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = Color3.fromRGB(126, 179, 149), BorderSizePixel = 0 }, track) round(fill, 5)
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
	local countdown = label(gui, UDim2.fromScale(0.5, 0.47), UDim2.fromOffset(148, 76), "", Enum.Font.GothamBold, 26)
	countdown.AnchorPoint = Vector2.new(0.5, 0.5)
	countdown.BackgroundColor3, countdown.BackgroundTransparency = PAPER, 0.05
	countdown.Visible = false
	countdown.Name = "GetReadyCountdown"
	round(countdown, 18)
	local musicButton = button(panel, "Music: 25%", UDim2.new(), UDim2.new()) musicButton.Name, musicButton.TextSize = "MusicVolume", 11
	local soundButton = button(panel, "SFX: 100%", UDim2.new(0, 14, 1, -36), UDim2.new(0.5, -18, 0, 27)) soundButton.Name, soundButton.TextSize = "EffectsVolume", 11
	local effectsButton = button(panel, "Effects: full", UDim2.new(0.5, 4, 1, -36), UDim2.new(0.5, -18, 0, 27)) effectsButton.TextSize = 11
	local arenaReturn = button(gui, "Return to plaza", UDim2.new(0.5, 0, 0, 162), UDim2.fromOffset(230, 44))
	arenaReturn.AnchorPoint = Vector2.new(0.5, 0)
	arenaReturn.Visible = false
	arenaReturn.Activated:Connect(function() onAction("arenaReturn") end)
	local confetti = make("Frame", { Name = "LocalConfetti", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0, ClipsDescendants = true, Active = false }, gui)
	local musicVolume, effectsVolume, reduced = AudioConfig.DefaultMusicVolume, AudioConfig.DefaultEffectsVolume, false
	local function settingsChanged(channel)
		musicButton.Text = string.format("Music: %d%%", math.floor(musicVolume * 100 + 0.5))
		soundButton.Text = string.format("SFX: %d%%", math.floor(effectsVolume * 100 + 0.5))
		effectsButton.Text = if reduced then "Effects: reduced" else "Effects: full"
		Theme.setReduced(reduced)
		if reduced then confetti:ClearAllChildren() end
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
	make("UISizeConstraint", { MaxSize = Vector2.new(400, 104) }, bottom) round(bottom, 14)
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
	local viewResults = button(gui, "View results", UDim2.new(0.5, 0, 1, -10), UDim2.fromOffset(154, 42))
	viewResults.Name = "ViewResults"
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
			resultScale.Scale = math.clamp(math.min((width - 20) / resultDesignWidth, (height - 16) / resultDesignHeight), 0.2, 1)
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
	local artworkId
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
			local duration = if winningTeam then 1.25 else 1.85
			local delayTime = (i - 1) * 0.065
			TweenService:Create(piece, TweenInfo.new(duration, Enum.EasingStyle.Sine, Enum.EasingDirection.Out, 0, false, delayTime), {
				Position = UDim2.fromScale(x - side * 0.04, 0.88), Rotation = side * 165, BackgroundTransparency = 1,
			}):Play()
			Debris:AddItem(piece, duration + delayTime + 0.1)
		end
	end
	local current, currentPuzzle, paletteId, displayedRound = nil, nil, nil, nil
	local buttons = {}
	local reveal = false
	local goUntil, tickKey, tickSecond
	local function playTick(key, second)
		if tickKey == key and tickSecond == second then return end
		tickKey, tickSecond = key, second
		if onCountdownTick then onCountdownTick(second) end
	end
	local resultsOpen, optionsOpen, overlayOpen, museumAudioOpen = false, false, false, false
	local soloResult = label(results, UDim2.fromOffset(14, 74), UDim2.new(1, -28, 0, 46), "", Enum.Font.GothamBold, 15)
	local api = {}
	local wallet, walletAmount = Drop.balance(gui, UDim2.new(1,-150,0,5), UDim2.fromOffset(100,35))
	wallet.Visible = false
	local settings = button(gui,"⚙",UDim2.new(1,-49,0,3),UDim2.fromOffset(44,40))
	settings.Visible = false
	local shortcuts = make("Frame",{AnchorPoint=Vector2.new(.5,1),Position=UDim2.new(.5,0,1,-67),Size=UDim2.fromOffset(246,42),BackgroundTransparency=1,Visible=false},gui)
	for index, entry in ipairs({{"Shop","openShop"},{"Collection","openMuseum"},{"Friends","quickFriends"}}) do
		local control=button(shortcuts,entry[1],UDim2.fromOffset((index-1)*83,0),UDim2.fromOffset(80,42))
		control.Activated:Connect(function() onAction(entry[2]) end)
	end
	local actualBalance, animating = nil, false
	local rewardToast = label(gui, UDim2.new(.5,0,.18,0), UDim2.fromOffset(210,35), "", Enum.Font.GothamBold,16)
	rewardToast.AnchorPoint = Vector2.new(.5,.5)
	rewardToast.BackgroundColor3 = Color3.fromRGB(220,239,224)
	rewardToast.BackgroundTransparency = .08
	rewardToast.Visible = false
	round(rewardToast,12)
	Drop.icon(rewardToast,UDim2.fromOffset(8,4),UDim2.fromOffset(25,25))
	local rewardVersion = 0
	function api:reward(amount, balance)
		rewardVersion += 1
		local version = rewardVersion
		actualBalance = balance
		animating = true
		wallet.Visible = true
		walletAmount.Text = tostring(balance-amount)
		rewardToast.Text = "+" .. tostring(amount)
		rewardToast.Visible = true
		rewardToast.Position = UDim2.new(.5,0,.18,0)
		if not reduced then
			for index=1,5 do
				local icon=Drop.icon(gui, UDim2.new(.5,-12,.27,index*9), UDim2.fromOffset(25,25))
				TweenService:Create(icon,TweenInfo.new(Theme.motion.reward,Enum.EasingStyle.Quad,Enum.EasingDirection.In,0,false,index*.06),{Position=UDim2.new(1,-147,0,9),Size=UDim2.fromOffset(16,16)}):Play()
				Debris:AddItem(icon,1.05)
			end
			for index=1,6 do
				task.delay(.16+index*.1,function()
					if rewardVersion==version then walletAmount.Text=tostring(math.floor(balance-amount+amount*index/6)) end
				end)
			end
		else walletAmount.Text=tostring(balance) end
		task.delay(2.5,function()
			if rewardVersion == version then
				rewardToast.Visible,animating=false,false
				walletAmount.Text=tostring(actualBalance or balance)
				wallet.Visible=current~=nil and current.phase=="lobby" and not overlayOpen
			end
		end)
	end
	-- Pulse only the existing control surface so layout and touch targets stay fixed.
	local function glint(control)
		if reduced or not control or control:FindFirstChild("InkGlint") then return end
		local light = make("Frame", {
			Name = "InkGlint", Size = UDim2.fromScale(1, 1), BackgroundColor3 = PAPER,
			BackgroundTransparency = 0.7, BorderSizePixel = 0, Active = false, ZIndex = control.ZIndex + 1,
		}, control)
		round(light, 7)
		TweenService:Create(light, TweenInfo.new(0.28), { BackgroundTransparency = 1 }):Play()
		Debris:AddItem(light, 0.31)
	end
	function api:milestone(halfway, key, team)
		if halfway then glint(if team and battleTracks[team] then battleTracks[team].bar else fill) end
		if key and buttons[key] then glint(buttons[key].button) end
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
	local function compact()
		return gui.AbsoluteSize.Y > 0 and (gui.AbsoluteSize.Y < 500 or gui.AbsoluteSize.X < 500)
	end
	local function layoutHud()
		if not current then return end
		local small = compact()
		local battle = current.mode == "MosaicBattle" and current.teams ~= nil
		local playing = current.phase == "playing" or current.phase == "preparing" or current.phase == "countdown" or (battle and current.phase == "waiting")
		local lobby = current.phase == "lobby"
		wallet.Position = UDim2.new(1,-155,0,5)
		wallet.Visible = (lobby and not overlayOpen) or animating
		settings.Visible, shortcuts.Visible = lobby and not overlayOpen, lobby and not overlayOpen
		shortcuts.Position = UDim2.new(.5,0,1,if UserInputService.TouchEnabled and gui.AbsoluteSize.X<480 then -149 else -67)
		if lobby then
			musicButton.Visible,soundButton.Visible,effectsButton.Visible=true,true,true
			panel.Visible = false
			drawer.Visible = museumAudioOpen or (optionsOpen and not overlayOpen)
			drawer.Position, drawer.Size = UDim2.new(.5,0,0,92), UDim2.fromOffset(math.min(340, math.max(200, gui.AbsoluteSize.X-20)),50)
			layoutAudio(drawer,0,5,40)
			change.Visible,leaveGame.Visible=false,false
			return
		end
		local teaching = skip.Visible and playing
		options.Visible = (small or battle) and (playing or lobby) and not teaching
		drawer.Visible = (museumAudioOpen and lobby) or (options.Visible and optionsOpen and panel.Visible and not overlayOpen)
		options.Text = if optionsOpen then "Close" else "Options"
		local waiting = current.phase == "arenaWait"
		musicButton.Visible, soundButton.Visible, effectsButton.Visible = not waiting, not waiting, not waiting
		message.TextWrapped = waiting
		message.TextTruncate = if waiting then Enum.TextTruncate.None else Enum.TextTruncate.AtEnd
		if museumAudioOpen and lobby then
			drawer.Position, drawer.Size = UDim2.new(0.5, 0, 0, 64), UDim2.fromOffset(math.min(340, math.max(200, gui.AbsoluteSize.X - 20)), 50)
			layoutAudio(drawer, 0, 5, 40)
			change.Visible, leaveGame.Visible = false, false
			return
		end
		if waiting then
			panel.Size = UDim2.new(0.9, 0, 0, 70)
			panel.Position = UDim2.new(0.5, 0, 0, 4)
			title.Position, title.Size, title.TextSize = UDim2.fromOffset(14, 5), UDim2.new(1, -28, 0, 19), 14
			message.Position, message.Size, message.TextSize = UDim2.fromOffset(14, 25), UDim2.new(1, -28, 0, 39), 12
			message.Visible, message.TextScaled = true, false
			progress.Visible, individual.Visible, track.Visible = false, false, false
			arenaReturn.Position = UDim2.new(0.5, 0, 0, 80)
			return
		end
		if battle then
			local width = math.min(360, math.max(200, gui.AbsoluteSize.X - 20))
			panel.Size, panel.Position = UDim2.fromOffset(width, 72), UDim2.new(0.5, 0, 0, 4)
			panel.BackgroundTransparency = 0.12
			title.Position, title.Size, title.TextSize = UDim2.fromOffset(8, 3), UDim2.new(1, -90, 0, 19), 13
			individual.Position, individual.Size, individual.TextSize = UDim2.fromOffset(8, 23), UDim2.new(1, -90, 0, 18), 12
			individual.TextXAlignment, individual.Visible = Enum.TextXAlignment.Left, true
			message.Visible, progress.Visible, track.Visible = false, false, false
			for index, item in ipairs(battleTracks) do
				local x = if index == 1 then UDim2.fromOffset(8, 43) else UDim2.new(0.5, 4, 0, 43)
				item.caption.Position, item.caption.Size = x, UDim2.new(0.5, -12, 0, 17)
				item.base.Position, item.base.Size = UDim2.new((index - 1) / 2, if index == 1 then 8 else 4, 0, 62), UDim2.new(0.5, -12, 0, 5)
			end
			drawer.Position, drawer.Size = UDim2.new(0.5, 0, 0, 80), UDim2.fromOffset(width, 90)
			layoutAudio(drawer, 0, 5, 38)
			change.Parent, leaveGame.Parent = drawer, drawer
			change.Visible = false
			leaveGame.Position, leaveGame.Size, leaveGame.Visible = UDim2.fromOffset(6, 47), UDim2.new(1, -12, 0, 38), playing
			leaveGame.Text = "Return to lobby"
			bottom.Size = UDim2.new(0, math.min(330, math.max(180, gui.AbsoluteSize.X - (if gui.AbsoluteSize.X >= 480 then 200 else 24))), 0, 48)
			bottom.Position = UDim2.new(0.5, 0, 1, if gui.AbsoluteSize.X < 480 and UserInputService.TouchEnabled then -92 else -8)
			palette.Position, palette.Size = UDim2.fromOffset(4, 4), UDim2.new(1, -8, 0, 40)
			return
		end
		leaveGame.Text = "Return to plaza"
		if small then
			local height = if teaching then 77 else 49
			panel.Size = UDim2.new(0, math.min(300, math.max(200, gui.AbsoluteSize.X - 20)), 0, height)
			panel.Position = UDim2.new(0.5, 0, 0, 4)
			panel.BackgroundTransparency = 0.12
			title.Position, title.Size = UDim2.fromOffset(8, 3), UDim2.new(1, -90, 0, 18)
			title.TextSize = 13
			message.Position = UDim2.fromOffset(8, 23)
			message.Size = UDim2.new(1, if teaching then -94 else -90, 0, 19)
			message.Visible = lobby or teaching or not playing
			message.TextSize = 11
			message.TextScaled = teaching
			skip.Position, skip.Size = UDim2.new(1, -82, 0, 22), UDim2.fromOffset(74, 29)
			progress.Position, progress.Size = UDim2.fromOffset(8, if teaching then 52 else 23), UDim2.new(1, -176, 0, 18)
			progress.Visible = playing and not lobby
			progress.TextSize = 11
			individual.Position, individual.Size = UDim2.new(1, if teaching then -108 else -168, 0, if teaching then 52 else 23), UDim2.fromOffset(if teaching then 100 else 88, 18)
			individual.TextXAlignment, individual.Visible = Enum.TextXAlignment.Right, playing and not lobby
			individual.TextSize = 11
			track.Position, track.Size = UDim2.new(0, 8, 1, -5), UDim2.new(1, -16, 0, 3)
			track.Visible = playing
			drawer.Position = UDim2.new(0.5, 0, 0, height + 8)
			drawer.Size = UDim2.fromOffset(math.min(300, math.max(200, gui.AbsoluteSize.X - 20)), if playing then 90 else 48)
			layoutAudio(drawer, 0, 5, 38)
			change.Parent, leaveGame.Parent = drawer, drawer
			change.Position, leaveGame.Position = UDim2.fromOffset(6, 47), UDim2.new(0.5, 3, 0, 47)
			change.Size, leaveGame.Size = UDim2.new(0.5, -9, 0, 38), UDim2.new(0.5, -9, 0, 38)
			change.Visible, leaveGame.Visible = playing, playing
			bottom.Size = UDim2.new(0, math.min(330, math.max(180, gui.AbsoluteSize.X - (if gui.AbsoluteSize.X >= 480 then 200 else 24))), 0, 48)
			bottom.Position = UDim2.new(0.5, 0, 1, if gui.AbsoluteSize.X < 480 and UserInputService.TouchEnabled then -92 else -8)
			palette.Position, palette.Size = UDim2.fromOffset(4, 4), UDim2.new(1, -8, 0, 40)
		else
			panel.Position = UDim2.new(0.5, 0, 0, 8)
			panel.BackgroundTransparency = 0.06
			title.Position, title.Size, title.TextSize = UDim2.fromOffset(14, 6), UDim2.new(1, -28, 0, 20), 15
			message.Position, message.TextSize, message.Visible = UDim2.fromOffset(14, 28), 12, true
			message.Size = UDim2.new(1, if teaching then -116 else -28, 0, 18)
			skip.Position, skip.Size = UDim2.new(1, -96, 0, 0), UDim2.fromOffset(90, 40)
			progress.Position, progress.Size, progress.Visible, progress.TextSize = UDim2.fromOffset(14, 47), UDim2.new(1, -28, 0, 18), true, 12
			individual.Position, individual.Size, individual.Visible, individual.TextSize = UDim2.fromOffset(14, 66), UDim2.new(1, -28, 0, 18), true, 12
			individual.TextXAlignment = Enum.TextXAlignment.Left
			track.Position, track.Size = UDim2.fromOffset(14, 92), UDim2.new(1, -28, 0, 9)
			layoutAudio(panel, 1, -36, 27)
			change.Parent, leaveGame.Parent = bottom, bottom
			change.Position, change.Size = UDim2.fromOffset(8, 65), UDim2.new(0.5, -12, 0, 30)
			bottom.Size = UDim2.new(0.82, 0, 0, 104)
			palette.Position, palette.Size = UDim2.fromOffset(8, 8), UDim2.new(1, -16, 0, 50)
			change.Visible, leaveGame.Visible = current.mode ~= "MosaicBattle", true
		end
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
		if not active then return end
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
		if theirs and not mine then
			viewResults.Text = "Partner ready · View results"
			viewResults.Size = UDim2.fromOffset(218, 42)
		end
	end
	local function updateResult()
		if not current or not currentPuzzle or current.phase ~= "complete" or current.mode == "MosaicBattle" then return end
		local saved = savedProgress and savedProgress.lastSave
		if not saved or saved.sessionId ~= current.sessionId or saved.roundId ~= current.roundId then
			viewResults.Text = "View results"
			resultTitle.Text = "Mosaic complete!"
			resultTitle.TextColor3 = Theme.ink
			saveStatus.Text = if savedProgress and savedProgress.status == "retrying" then "Save pending · Retrying…" else "Saving artwork…"
			updateNext()
			return
		end
		resultTitle.Text = if saved.collectionComplete then "★ Collection complete!" elseif saved.personalBest then "★ New personal best!" elseif saved.added then "Added to your museum!" else "Mosaic complete!"
		resultTitle.TextColor3 = if saved.collectionComplete or saved.personalBest then Color3.fromRGB(139,94,27) else Theme.ink
		viewResults.Text = if saved.added then "Collected! · View results" else "View results"
		viewResults.Size = UDim2.fromOffset(if saved.added then 210 else 154, 42)
		for _, group in ipairs(Catalog.collections(catalog)) do
			if group.collection.id == currentPuzzle.collectionId then
				local count, percent = Art.totals(group.puzzles, savedProgress.completed)
				saveStatus.Text = string.format("%s  ·  %d/%d collected  ·  %d%%", group.collection.name, count, #group.puzzles, percent)
				break
			end
		end
		updateNext()
	end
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
		if not animating then walletAmount.Text = if actualBalance then tostring(actualBalance) else "—" end
		gallery:setProgress(data)
		updateTips()
		if current and current.phase == "complete" then updateResult() end
		layoutHud()
	end
	local function formatTime(duration)
		local seconds = math.max(0, math.floor(duration))
		return string.format("%d:%02d", math.floor(seconds / 60), seconds % 60)
	end
	local function layoutDuoResults(data, puzzle)
		local landscape = gui.AbsoluteSize.X >= gui.AbsoluteSize.Y
		local width, height = if landscape then 480 else 340, if landscape then 250 else 434
		resultDesignWidth, resultDesignHeight = width, height
		resultsConstraint.MaxSize = Vector2.new(width, height)
		results.AnchorPoint, results.Position = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5)
		results.Size = UDim2.fromOffset(width, height)
		fitResults()
		local artSize = if landscape then 192 else 156
		duoArtwork.Position = UDim2.fromOffset(if landscape then 12 else (width - artSize) / 2, 40)
		duoArtwork.Size = UDim2.fromOffset(artSize, artSize)
		duoArtwork.Visible = puzzle ~= nil
		if puzzle and artworkId ~= puzzle.id then
			duoArtwork:ClearAllChildren()
			round(duoArtwork, 12)
			Art.thumbnail(duoArtwork, puzzle)
			artworkId = puzzle.id
		end
		local x = if landscape then 216 else 12
		local columnWidth = width - x - 12
		local y = if landscape then 40 else 200
		local function place(control, offset, h)
			control.Position, control.Size = UDim2.fromOffset(x, y + offset), UDim2.fromOffset(columnWidth, h)
		end
		place(summary, 0, 24)
		summary.Text = (puzzle and puzzle.name or "Mosaic") .. " · " .. formatTime(data.completionTime)
		place(duoTiles, 24, 18)
		duoTiles.Text = string.format("Together · %d tiles painted", data.completed)
		place(contributions, 42, 26)
		local partner = if data.partnerName and data.partnerName ~= "" then data.partnerName else "Partner"
		contributions.Text = string.format("You: %d tiles  ·  %s: %d tiles", data.individual or 0, partner, data.partnerIndividual or 0)
		place(saveStatus, 68, 20)
		place(nextStatus, 88, 24)
		place(choose, 114, 42)
		local half = math.floor((columnWidth - 6) / 2)
		replay.Position, replay.Size = UDim2.fromOffset(x, y + 160), UDim2.fromOffset(half, 42)
		leaveResults.Position, leaveResults.Size = UDim2.fromOffset(x + half + 6, y + 160), UDim2.fromOffset(columnWidth - half - 6, 42)
		leaveResults.Text = "Return to lobby"
		soloResult.Visible = false
		for _, card in ipairs(battleResults) do card.Visible = false end
		nextStatus.Visible, duoTiles.Visible, contributions.Visible = true, true, true
		updateNext()
	end
	local function resetResultsLayout()
		resultDesignWidth, resultDesignHeight = nil, nil
		resultsConstraint.MaxSize = Vector2.new(380, 266)
		results.AnchorPoint, results.Position = Vector2.new(0.5, 1), UDim2.new(0.5, 0, 1, -12)
		summary.Position, summary.Size = UDim2.fromOffset(12, 32), UDim2.new(1, -24, 0, 36)
		saveStatus.Position, saveStatus.Size = UDim2.fromOffset(12, 119), UDim2.new(1, -24, 0, 21)
		choose.Position, choose.Size = UDim2.new(0, 10, 1, -122), UDim2.new(1, -20, 0, 38)
		duoArtwork.Visible, duoTiles.Visible, nextStatus.Visible, contributions.Visible = false, false, false, false
		for _, card in ipairs(battleResults) do card.Visible = false end
		leaveResults.Text = "Return to plaza"
		fitResults()
	end
	local function battleOutcome(data)
		if data.battleReason == "unready" then return "Match canceled" end
		if data.winner == 0 then return "Draw" end
		return data.teams[data.winner].name .. " wins!"
	end
	local function layoutBattleResults(data)
		local landscape = gui.AbsoluteSize.X >= gui.AbsoluteSize.Y
		local width, height = if landscape then 460 else 340, if landscape then 222 else 248
		resultDesignWidth, resultDesignHeight = width, height
		resultsConstraint.MaxSize = Vector2.new(width, height)
		results.AnchorPoint, results.Position = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5)
		results.Size = UDim2.fromOffset(width, height)
		fitResults()
		duoArtwork.Visible, duoTiles.Visible, contributions.Visible, nextStatus.Visible = false, false, false, false
		soloResult.Visible, saveStatus.Visible, choose.Visible = false, false, false
		resultTitle.Text = battleOutcome(data)
		resultTitle.BackgroundTransparency = 1
		resultTitle.TextColor3 = if data.winner == 1 then CORAL elseif data.winner == 2 then SKY else INK
		local reason = if data.battleReason == "forfeit" then "Player left" elseif data.battleReason == "time" then "Time limit reached" elseif data.battleReason == "unready" then "A full team did not arrive" else "Race completed"
		summary.Position, summary.Size = UDim2.fromOffset(10, 32), UDim2.new(1, -20, 0, 26)
		summary.Text = reason .. " · " .. formatTime(data.completionTime)
		local half = math.floor((width - 28) / 2)
		for index, card in ipairs(battleResults) do
			local team = data.teams[index]
			local percentage = if team.total == 0 then 0 else math.floor(team.completed * 100 / team.total)
			local time = if team.completionTime ~= nil then "Finished in " .. formatTime(team.completionTime) else "Incomplete"
			local lines = { string.format("%s · %d%%", team.name, percentage), string.format("%d/%d tiles · %s", team.completed, team.total, time) }
			for _, score in ipairs(data.scores) do
				if score.team == index then table.insert(lines, string.format("%s: %d", score.name, score.count)) end
			end
			card.Text, card.Visible = table.concat(lines, "\n"), true
			card.Position, card.Size = UDim2.fromOffset(10 + (index - 1) * (half + 8), 62), UDim2.fromOffset(half, height - 122)
		end
		replay.Position, replay.Size = UDim2.fromOffset(10, height - 52), UDim2.fromOffset(half, 42)
		leaveResults.Position, leaveResults.Size = UDim2.fromOffset(18 + half, height - 52), UDim2.fromOffset(half, 42)
		leaveResults.Text = "Return to lobby"
		viewResults.Text, viewResults.Size = battleOutcome(data) .. " · View results", UDim2.fromOffset(238, 42)
	end
	local function updateClock()
		local now = workspace:GetServerTimeNow()
		if not current then return end
		if current.phase == "preparing" then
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
		elseif current.phase == "playing" and current.mode == "Solo" then
			individual.Text = (if compact() then "" else "Elapsed  ") .. formatTime(elapsed)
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
		for _, item in pairs(buttons) do item.button:Destroy() end
		buttons = {}
		paletteLayout.CellSize = UDim2.new(1 / #puzzle.colors, -4, 1, 0)
		for order, entry in ipairs(puzzle.colors) do
			local colorButton = button(palette, entry.key, UDim2.new(), UDim2.new())
			colorButton.Name, colorButton.LayoutOrder, colorButton.BackgroundColor3 = "Color_" .. entry.key, order, entry.color
			colorButton.TextColor3 = if (entry.color.R * 0.299 + entry.color.G * 0.587 + entry.color.B * 0.114) < 0.45 then Color3.new(1, 1, 1) else INK
			colorButton.TextSize = 20
			local stroke = make("UIStroke", { ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, colorButton)
			buttons[entry.key] = { button = colorButton, stroke = stroke }
			colorButton.Activated:Connect(function()
				if current and (current.phase == "playing" or current.phase == "countdown" or current.phase == "preparing") and table.find(current.allowedColors, entry.key) then
					if skip.Visible and (current.remaining[entry.key] or 0) > 0 then
						paintedAtPick = current.individual or 0
					end
					onAction("select", entry.key)
				end
			end)
		end
		paletteId = id
	end
	function api:setReveal(value)
		if reveal == value then return end
		reveal = value
		if current then self:update(current, currentPuzzle) end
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
		countdown.Visible = not reveal and (data.phase == "preparing" or data.phase == "countdown" or goUntil ~= nil)
		if data.phase == "preparing" or data.phase == "countdown" then updateClock() end
		if data.phase ~= "lobby" then panel.Size = UDim2.new(0.9, 0, 0, 144) end
		track.Visible = not battleRound
		for index, item in ipairs(battleTracks) do
			item.base.Visible, item.caption.Visible = battleRound, battleRound
			if battleRound then
				local team = data.teams[index]
				item.bar.Size = UDim2.fromScale(fraction(team), 1)
				item.caption.Text = string.format("%s %d%%", team.name, math.floor(fraction(team) * 100))
			end
		end
		change.Visible = not battleRound
		leaveGame.Position = if battleRound then UDim2.fromOffset(8, 60) else UDim2.new(0.5, 4, 0, 65)
		leaveGame.Size = if battleRound then UDim2.new(1, -16, 0, 40) else UDim2.new(0.5, -12, 0, 30)
		local completed = data.phase == "complete" and data.seat ~= 0
		if not completed or data.mode == "MosaicBattle" then
			viewResults.Text, viewResults.Size = "View results", UDim2.fromOffset(154, 42)
		end
		results.Visible = completed and not reveal and resultsOpen
		viewResults.Visible = completed and not reveal and not resultsOpen
		arenaReturn.Visible = data.phase == "arenaWait" and data.arenaButton ~= nil
		arenaReturn.Text = data.arenaButton or "Return to plaza"
		if data.phase == "arenaWait" then
			gallery:hide()
			title.Text = if solo then "SOLO STUDIO" else "MOSAIC ARENA"
			message.Text = data.message or ""
			progress.Text, individual.Text = "", ""
			fill.Size = UDim2.fromScale(0, 1)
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
		title.Text = if solo then "SOLO STUDIO" elseif battleRound then "MOSAIC BATTLE  •  " .. data.teams[data.team].name else "DUO MOSAIC"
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
		elseif solo then
			progress.Text = if compact() then string.format("%d%% · %d/%d", math.floor(fraction * 100), data.completed, data.total) else string.format("%d%% complete  •  %d / %d tiles", math.floor(fraction * 100), data.completed, data.total)
			individual.Text = (if compact() then "" else "Elapsed  ") .. formatTime(data.completionTime)
			updateClock()
		else
			progress.Text = string.format("Together  %d / %d tiles", data.completed, data.total)
			individual.Text = if compact() then string.format("You %d · %d", data.individual, data.partnerIndividual) else string.format("Tiles painted  •  You %d  /  Partner %d", data.individual, data.partnerIndividual)
		end
		fill.Size = UDim2.fromScale(fraction, 1)
		for key, item in pairs(buttons) do
			local allowed = table.find(data.allowedColors, key) ~= nil
			local hasTiles = (data.remaining[key] or 0) > 0
			local selected = key == data.selected and allowed
			item.button.BackgroundTransparency = if not allowed then 0.72 elseif hasTiles then 0 else 0.38
			item.button.TextTransparency = if not allowed then 0.65 elseif hasTiles then 0 else 0.25
			item.stroke.Color = if selected then INK else PAPER
			item.stroke.Thickness = if selected then 3 else 1
		end
		if completed then
			saveStatus.Visible = not battleRound
			local won = battleRound and data.winner == data.team
			local resultHeight = if battleRound then math.clamp(gui.AbsoluteSize.Y - 18, 196, 266) else 266
			results.Size = UDim2.new(0.84, 0, 0, resultHeight)
			resultTitle.Text = if battleRound then (if won then "★ Victory" elseif data.winner == 0 then "Draw" else "Defeat")
				elseif solo then "Solo mosaic complete!" else "Mosaic complete!"
			updateResult()
			if battleRound then resultTitle.TextColor3 = if won then Color3.fromRGB(139,94,27) else INK end
			resultTitle.BackgroundTransparency = if battleRound then 0 else 1
			resultTitle.BackgroundColor3 = if won then Color3.fromRGB(205, 235, 210) elseif battleRound and data.winner == 0 then Color3.fromRGB(224, 218, 243) else Color3.fromRGB(248, 218, 226)
			choose.Visible = not battleRound
			choose.Text = if solo then "Paint another mosaic" else "Paint another together"
			replay.Position = UDim2.new(0, 10, 1, if battleRound then -94 else -80)
			replay.Size = UDim2.new(1, -20, 0, if battleRound then 42 else 32)
			leaveResults.Position = UDim2.new(0, 10, 1, if battleRound then -47 else -43)
			leaveResults.Size = UDim2.new(1, -20, 0, if battleRound then 40 else 32)
			summary.Text = (puzzle and puzzle.name or "Mosaic") .. "  •  " .. (
				if solo then "Time  " .. formatTime(data.completionTime) else formatTime(data.completionTime) .. " playing together"
			)
			soloResult.Visible = solo
			soloResult.Text = string.format("100%% complete  •  %d tiles painted", data.completed)
			replay.Text = if battleRound then (if not data.canRematch then "Rematch unavailable" elseif data.votedRematch then string.format("Cancel rematch  %d / 4", data.rematches) else string.format("Rematch  %d / 4", data.rematches))
				elseif data.active then "Replay this puzzle" else "Waiting for another player"
			replay.AutoButtonColor = not battleRound or data.canRematch
			replay.TextTransparency = if battleRound and not data.canRematch then 0.42 else 0
			if data.mode == "ClassicDuo" then
				layoutDuoResults(data, puzzle)
			elseif battleRound then
				layoutBattleResults(data)
			else
				resetResultsLayout()
			end
			if displayedRound ~= roundKey then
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
		resultsOpen = true
		if current then api:update(current, currentPuzzle) end
	end)
	closeResults.Activated:Connect(function()
		resultsOpen = false
		if current then api:update(current, currentPuzzle) end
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
