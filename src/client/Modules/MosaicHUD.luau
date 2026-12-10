local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local MosaicHUD = {}
local INK = Color3.fromRGB(70, 68, 78)
local PAPER = Color3.fromRGB(255, 252, 247)
local function make(class, properties, parent)
	local object = Instance.new(class)
	for key, value in pairs(properties) do object[key] = value end
	object.Parent = parent
	return object
end
local function round(parent, radius)
	make("UICorner", { CornerRadius = UDim.new(0, radius) }, parent)
end
function MosaicHUD.mount(playerGui, puzzle, onSelect, onRestart, onSettings)
	local gui = make("ScreenGui", { Name = "DuoMosaicHUD", ResetOnSpawn = false }, playerGui)
	local panel = make("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 8), Size = UDim2.new(0.9, 0, 0, 144), BackgroundColor3 = PAPER, BackgroundTransparency = 0.06, BorderSizePixel = 0 }, gui)
	make("UISizeConstraint", { MaxSize = Vector2.new(400, 144) }, panel)
	round(panel, 14)
	local function text(y, height, font, size)
		return make("TextLabel", { BackgroundTransparency = 1, Position = UDim2.fromOffset(14, y), Size = UDim2.new(1, -28, 0, height), Font = font, TextSize = size, TextColor3 = INK, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, Text = "" }, panel)
	end
	local title = text(6, 20, Enum.Font.GothamBold, 15)
	title.Text = "DUO MOSAIC"
	local message = text(28, 18, Enum.Font.Gotham, 12)
	local progress = text(47, 18, Enum.Font.GothamBold, 12)
	local individual = text(66, 18, Enum.Font.Gotham, 12)
	local track = make("Frame", { Position = UDim2.new(0, 14, 0, 92), Size = UDim2.new(1, -28, 0, 9), BackgroundColor3 = Color3.fromRGB(226, 233, 224), BorderSizePixel = 0 }, panel)
	round(track, 5)
	local fill = make("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = Color3.fromRGB(126, 179, 149), BorderSizePixel = 0 }, track)
	round(fill, 5)
	local soundButton = make("TextButton", { Position = UDim2.new(0, 14, 0, 108), Size = UDim2.new(0.5, -18, 0, 27), BackgroundColor3 = Color3.fromRGB(235, 241, 231), BorderSizePixel = 0, TextColor3 = INK, Font = Enum.Font.GothamBold, TextSize = 11 }, panel)
	local effectsButton = make("TextButton", { Position = UDim2.new(0.5, 4, 0, 108), Size = UDim2.new(0.5, -18, 0, 27), BackgroundColor3 = Color3.fromRGB(235, 241, 231), BorderSizePixel = 0, TextColor3 = INK, Font = Enum.Font.GothamBold, TextSize = 11 }, panel)
	round(soundButton, 7)
	round(effectsButton, 7)
	local soundEnabled, reduced = true, false
	local confetti = make("Frame", { Name = "LocalConfetti", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0, ClipsDescendants = true, Active = false }, gui)
	local function settingsChanged()
		soundButton.Text = if soundEnabled then "Sound: on" else "Sound: off"
		effectsButton.Text = if reduced then "Effects: reduced" else "Effects: full"
		if reduced then confetti:ClearAllChildren() end
		onSettings(soundEnabled, reduced)
	end
	soundButton.Activated:Connect(function()
		soundEnabled = not soundEnabled
		settingsChanged()
	end)
	effectsButton.Activated:Connect(function()
		reduced = not reduced
		settingsChanged()
	end)
	local bottom = make("Frame", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -12), Size = UDim2.new(0.72, 0, 0, 104), BackgroundColor3 = PAPER, BackgroundTransparency = 0.06, BorderSizePixel = 0 }, gui)
	make("UISizeConstraint", { MaxSize = Vector2.new(360, 104) }, bottom)
	round(bottom, 14)
	local palette = make("Frame", { Position = UDim2.fromOffset(8, 8), Size = UDim2.new(1, -16, 0, 50), BackgroundTransparency = 1 }, bottom)
	make("UIGridLayout", { CellSize = UDim2.new(1 / #puzzle.colors, -4, 1, 0), CellPadding = UDim2.fromOffset(4, 0), SortOrder = Enum.SortOrder.LayoutOrder }, palette)
	local restart = make("TextButton", { Position = UDim2.new(0, 8, 0, 65), Size = UDim2.new(1, -16, 0, 30), BackgroundColor3 = Color3.fromRGB(227, 236, 226), BorderSizePixel = 0, Text = "Start over together", TextColor3 = INK, Font = Enum.Font.GothamBold, TextSize = 13 }, bottom)
	round(restart, 8)
	local celebration = make("Frame", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -12), Size = UDim2.new(0.84, 0, 0, 192), BackgroundColor3 = PAPER, BorderSizePixel = 0, Visible = false }, gui)
	make("UISizeConstraint", { MaxSize = Vector2.new(380, 192) }, celebration)
	round(celebration, 14)
	make("TextLabel", { Position = UDim2.fromOffset(12, 8), Size = UDim2.new(1, -24, 0, 24), BackgroundTransparency = 1, TextColor3 = INK, Font = Enum.Font.GothamBold, TextSize = 16, Text = "Mosaic complete!" }, celebration)
	local summary = make("TextLabel", { Position = UDim2.fromOffset(12, 32), Size = UDim2.new(1, -24, 0, 36), BackgroundTransparency = 1, TextColor3 = INK, Font = Enum.Font.Gotham, TextSize = 13, TextWrapped = true }, celebration)
	local scores = make("ScrollingFrame", { Position = UDim2.fromOffset(14, 71), Size = UDim2.new(1, -28, 0, 66), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 3, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y }, celebration)
	make("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder }, scores)
	local playAgain = make("TextButton", { Position = UDim2.new(0, 10, 1, -43), Size = UDim2.new(1, -20, 0, 33), BackgroundColor3 = Color3.fromRGB(210, 230, 211), BorderSizePixel = 0, TextColor3 = INK, Font = Enum.Font.GothamBold, TextSize = 13, Text = "Play again together" }, celebration)
	round(playAgain, 8)
	local random = Random.new()
	local function celebrate()
		if reduced then return end
		local colors = { Color3.fromRGB(255, 186, 199), Color3.fromRGB(184, 157, 202), Color3.fromRGB(173, 207, 178), Color3.fromRGB(255, 225, 173) }
		for i = 1, 18 do
			local piece = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(random:NextNumber(0.1, 0.9), 0, -0.04, 0), Size = UDim2.fromOffset(random:NextInteger(4, 8), random:NextInteger(7, 12)), Rotation = random:NextInteger(-45, 45), BackgroundColor3 = colors[(i - 1) % #colors + 1], BorderSizePixel = 0, ZIndex = 4 }, confetti)
			local duration = random:NextNumber(1.8, 2.8)
			TweenService:Create(piece, TweenInfo.new(duration, Enum.EasingStyle.Sine), { Position = UDim2.new(random:NextNumber(0.05, 0.95), 0, 1.05, 0), Rotation = random:NextInteger(160, 400), BackgroundTransparency = 0.2 }):Play()
			Debris:AddItem(piece, duration + 0.1)
		end
	end
	local buttons = {}
	local current = nil
	local displayedRound = nil
	local api = {}
	function api:update(data)
		current = data
		if data.seat == 0 then message.Text = "Watching: two players are already painting."
		elseif data.finished then message.Text = "Complete! Enjoy your mosaic together."
		elseif not data.active then message.Text = "Paused: waiting for a second player."
		else message.Text = "Walk over tiles matching your selected color." end
		progress.Text = string.format("Together: %d / %d   •   Your colors: %d / %d", data.completed, data.total, data.setDone, data.setTotal)
		individual.Text = string.format("You painted: %d   •   Partner painted: %d", data.individual, data.partnerIndividual)
		fill.Size = UDim2.fromScale(if data.total == 0 then 1 else data.completed / data.total, 1)
		local assigned = {}
		for _, key in ipairs(data.assigned) do assigned[key] = true end
		for key, item in pairs(buttons) do
			local enabled = assigned[key] == true and (data.remaining[key] or 0) > 0
			item.button.BackgroundTransparency = if enabled then 0 else 0.72
			item.button.TextTransparency = if enabled then 0 else 0.65
			item.button.AutoButtonColor = enabled
			item.stroke.Color = if key == data.selected and enabled then INK else PAPER
			item.stroke.Thickness = if key == data.selected and enabled then 3 else 1
		end
		restart.TextTransparency = if data.active and data.seat ~= 0 then 0 else 0.5
		local showResults = data.finished and data.seat ~= 0
		bottom.Visible = not showResults
		celebration.Visible = showResults
		if showResults then
			local seconds = math.floor(data.completionTime + 0.5)
			summary.Text = string.format("%s  •  %d:%02d playing together", puzzle.name, math.floor(seconds / 60), seconds % 60)
			for _, child in ipairs(scores:GetChildren()) do if child:IsA("TextLabel") then child:Destroy() end end
			for index, score in ipairs(data.scores) do
				make("TextLabel", { LayoutOrder = index, Size = UDim2.new(1, -4, 0, 22), BackgroundTransparency = 1, TextColor3 = INK, TextSize = 12, TextXAlignment = Enum.TextXAlignment.Center, TextTruncate = Enum.TextTruncate.AtEnd, Font = Enum.Font.Gotham, Text = string.format("%s: %d tiles", score.name, score.count) }, scores)
			end
			playAgain.Text = if data.active then "Play again together" else "Waiting for another player"
			playAgain.TextTransparency = if data.active then 0 else 0.5
			if displayedRound ~= data.roundId then
				displayedRound = data.roundId
				celebrate()
			end
		else
			confetti:ClearAllChildren()
		end
	end
	for order, entry in ipairs(puzzle.colors) do
		local button = make("TextButton", { Name = "Color_" .. entry.key, LayoutOrder = order, BackgroundColor3 = entry.color, BorderSizePixel = 0, Text = entry.key, TextColor3 = if entry.key == "3" then Color3.new(1, 1, 1) else INK, Font = Enum.Font.GothamBold, TextSize = 20 }, palette)
		round(button, 9)
		local stroke = make("UIStroke", { ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, button)
		buttons[entry.key] = { button = button, stroke = stroke }
		button.Activated:Connect(function()
			if not current or (current.remaining[entry.key] or 0) <= 0 then return end
			for _, key in ipairs(current.assigned) do
				if key == entry.key then
					onSelect(key)
					return
				end
			end
		end)
	end
	local function restartIfReady() if current and current.seat ~= 0 and current.active then onRestart() end end
	restart.Activated:Connect(restartIfReady)
	playAgain.Activated:Connect(restartIfReady)
	settingsChanged()
	message.Text = "Connecting to the mosaic..."
	return api
end
return MosaicHUD
