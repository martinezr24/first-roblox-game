local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local HUD = {}
local INK, PAPER = Color3.fromRGB(70, 68, 78), Color3.fromRGB(255, 252, 247)
local function make(class, properties, parent)
	local object = Instance.new(class)
	for key, value in pairs(properties) do object[key] = value end
	object.Parent = parent
	return object
end
local function round(parent, radius) make("UICorner", { CornerRadius = UDim.new(0, radius) }, parent) end
local function button(parent, text, pos, size)
	local obj = make("TextButton", { Position = pos, Size = size, BackgroundColor3 = Color3.fromRGB(227, 236, 226), BorderSizePixel = 0, Text = text, TextColor3 = INK, Font = Enum.Font.GothamBold, TextSize = 13, AutoButtonColor = true }, parent)
	round(obj, 8)
	return obj
end
local function label(parent, pos, size, text, font, textSize)
	return make("TextLabel", { Position = pos, Size = size, BackgroundTransparency = 1, Text = text, TextColor3 = INK, Font = font or Enum.Font.Gotham, TextSize = textSize or 13, TextWrapped = true }, parent)
end
function HUD.mount(playerGui, catalog, onAction, onSettings)
	local gui = make("ScreenGui", { Name = "DuoMosaicHUD", ResetOnSpawn = false }, playerGui)
	local panel = make("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 8), Size = UDim2.new(0.9, 0, 0, 144), BackgroundColor3 = PAPER, BackgroundTransparency = 0.06, BorderSizePixel = 0 }, gui)
	make("UISizeConstraint", { MaxSize = Vector2.new(400, 144) }, panel) round(panel, 14)
	local function panelText(y, h, font, size) local v = label(panel, UDim2.fromOffset(14, y), UDim2.new(1, -28, 0, h), "", font, size) v.TextXAlignment = Enum.TextXAlignment.Left v.TextTruncate = Enum.TextTruncate.AtEnd v.TextWrapped = false return v end
	local title = panelText(6, 20, Enum.Font.GothamBold, 15) title.Text = "DUO MOSAIC"
	local message, progress, individual = panelText(28, 18, Enum.Font.Gotham, 12), panelText(47, 18, Enum.Font.GothamBold, 12), panelText(66, 18, Enum.Font.Gotham, 12)
	local track = make("Frame", { Position = UDim2.new(0, 14, 0, 92), Size = UDim2.new(1, -28, 0, 9), BackgroundColor3 = Color3.fromRGB(226, 233, 224), BorderSizePixel = 0 }, panel) round(track, 5)
	local fill = make("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = Color3.fromRGB(126, 179, 149), BorderSizePixel = 0 }, track) round(fill, 5)
	local soundButton = button(panel, "Sound: on", UDim2.new(0, 14, 0, 108), UDim2.new(0.5, -18, 0, 27)) soundButton.TextSize = 11
	local effectsButton = button(panel, "Effects: full", UDim2.new(0.5, 4, 0, 108), UDim2.new(0.5, -18, 0, 27)) effectsButton.TextSize = 11
	local confetti = make("Frame", { Name = "LocalConfetti", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0, ClipsDescendants = true, Active = false }, gui)
	local soundEnabled, reduced = true, false
	local function settingsChanged()
		soundButton.Text = if soundEnabled then "Sound: on" else "Sound: off"
		effectsButton.Text = if reduced then "Effects: reduced" else "Effects: full"
		if reduced then confetti:ClearAllChildren() end
		onSettings(soundEnabled, reduced)
	end
	soundButton.Activated:Connect(function() soundEnabled = not soundEnabled settingsChanged() end)
	effectsButton.Activated:Connect(function() reduced = not reduced settingsChanged() end)
	local bottom = make("Frame", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -12), Size = UDim2.new(0.82, 0, 0, 104), BackgroundColor3 = PAPER, BackgroundTransparency = 0.06, BorderSizePixel = 0 }, gui)
	make("UISizeConstraint", { MaxSize = Vector2.new(400, 104) }, bottom) round(bottom, 14)
	local palette = make("Frame", { Position = UDim2.fromOffset(8, 8), Size = UDim2.new(1, -16, 0, 50), BackgroundTransparency = 1 }, bottom)
	local paletteLayout = make("UIGridLayout", { CellSize = UDim2.new(0.2, -4, 1, 0), CellPadding = UDim2.fromOffset(4, 0), SortOrder = Enum.SortOrder.LayoutOrder }, palette)
	local change = button(bottom, "Choose another puzzle", UDim2.new(0, 8, 0, 65), UDim2.new(1, -16, 0, 30))
	local chooser = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.9, 0.88), BackgroundColor3 = PAPER, BorderSizePixel = 0 }, gui)
	make("UISizeConstraint", { MaxSize = Vector2.new(430, 500) }, chooser) round(chooser, 16)
	label(chooser, UDim2.fromOffset(12, 8), UDim2.new(1, -24, 0, 25), "Choose your mosaic", Enum.Font.GothamBold, 17)
	local chooseStatus = label(chooser, UDim2.fromOffset(12, 36), UDim2.new(1, -24, 0, 38), "", Enum.Font.Gotham, 12)
	local list = make("ScrollingFrame", { Position = UDim2.fromOffset(12, 78), Size = UDim2.new(1, -24, 1, -133), BackgroundTransparency = 1, BorderSizePixel = 0, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 4 }, chooser)
	make("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 5) }, list)
	local ready = button(chooser, "Ready", UDim2.new(0, 12, 1, -46), UDim2.new(1, -24, 0, 34))
	local options, names = {}, {}
	for index, entry in ipairs(catalog) do
		names[entry.id] = entry.name
		local option = button(list, entry.name .. "  •  " .. entry.difficulty .. "  " .. entry.width .. "×" .. entry.height, UDim2.new(), UDim2.new(1, -6, 0, 34))
		option.LayoutOrder = index
		options[entry.id] = option
		option.Activated:Connect(function() onAction("vote", entry.id) end)
	end
	local results = make("Frame", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -12), Size = UDim2.new(0.84, 0, 0, 230), BackgroundColor3 = PAPER, BorderSizePixel = 0 }, gui)
	make("UISizeConstraint", { MaxSize = Vector2.new(380, 230) }, results) round(results, 14)
	label(results, UDim2.fromOffset(12, 8), UDim2.new(1, -24, 0, 24), "Mosaic complete!", Enum.Font.GothamBold, 16)
	local summary = label(results, UDim2.fromOffset(12, 32), UDim2.new(1, -24, 0, 36), "", Enum.Font.Gotham, 13)
	local scores = make("ScrollingFrame", { Position = UDim2.fromOffset(14, 71), Size = UDim2.new(1, -28, 0, 66), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 3, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y }, results)
	make("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder }, scores)
	local replay = button(results, "Replay this puzzle", UDim2.new(0, 10, 1, -82), UDim2.new(1, -20, 0, 32))
	local choose = button(results, "Choose another puzzle", UDim2.new(0, 10, 1, -43), UDim2.new(1, -20, 0, 32))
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
	local current, currentPuzzle, paletteId, displayedRound = nil, nil, nil, nil
	local buttons = {}
	local reveal = false
	local api = {}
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
			colorButton.Activated:Connect(function() if current and (current.remaining[entry.key] or 0) > 0 then onAction("select", entry.key) end end)
		end
		paletteId = id
	end
	function api:setReveal(value)
		reveal = value
		if current then self:update(current, currentPuzzle) end
	end
	function api:update(data, puzzle)
		current, currentPuzzle = data, puzzle
		local selecting = data.phase == "choose"
		chooser.Visible = selecting and not reveal
		panel.Visible = not selecting and not reveal
		bottom.Visible = data.phase == "playing" and not reveal
		results.Visible = data.phase == "complete" and data.seat ~= 0 and not reveal
		if selecting then
			local yourName, partnerName = names[data.yourVote] or "—", names[data.partnerVote] or "—"
			if data.seat == 0 then chooseStatus.Text = "Watching: two players are choosing."
			elseif not data.active then chooseStatus.Text = "Waiting for a second player. Choose a puzzle while you wait."
			else chooseStatus.Text = "You: " .. yourName .. (if data.yourReady then " ✓" else "") .. "\nPartner: " .. partnerName .. (if data.partnerReady then " ✓" else "") end
			for id, option in pairs(options) do option.BackgroundColor3 = if id == data.yourVote then Color3.fromRGB(192, 220, 198) else Color3.fromRGB(238, 241, 232) end
			ready.Text = if data.yourReady then "Not ready" else "Ready when we match"
			ready.TextTransparency = if data.seat == 0 then 0.5 else 0
			confetti:ClearAllChildren()
			return
		end
		if puzzle and paletteId ~= data.roundId then makePalette(puzzle, data.roundId) end
		if data.seat == 0 then message.Text = "Watching: two players are painting."
		elseif data.finished then message.Text = "Complete! Enjoy your mosaic together."
		elseif not data.active then message.Text = "Paused: waiting for a second player."
		else message.Text = "Walk over tiles matching your selected color." end
		progress.Text = string.format("Together: %d / %d   •   Your colors: %d / %d", data.completed, data.total, data.setDone, data.setTotal)
		individual.Text = string.format("You painted: %d   •   Partner painted: %d", data.individual, data.partnerIndividual)
		fill.Size = UDim2.fromScale(if data.total == 0 then 0 else data.completed / data.total, 1)
		local assigned = {} for _, key in ipairs(data.assigned) do assigned[key] = true end
		for key, item in pairs(buttons) do
			local enabled = assigned[key] == true and (data.remaining[key] or 0) > 0
			item.button.BackgroundTransparency = if enabled then 0 else 0.72
			item.button.TextTransparency = if enabled then 0 else 0.65
			item.stroke.Color = if key == data.selected and enabled then INK else PAPER
			item.stroke.Thickness = if key == data.selected and enabled then 3 else 1
		end
		if results.Visible then
			local seconds = math.floor(data.completionTime + 0.5)
			summary.Text = string.format("%s  •  %d:%02d playing together", puzzle and puzzle.name or "Mosaic", math.floor(seconds / 60), seconds % 60)
			for _, child in ipairs(scores:GetChildren()) do if child:IsA("TextLabel") then child:Destroy() end end
			for index, score in ipairs(data.scores) do
				local line = label(scores, UDim2.new(), UDim2.new(1, -4, 0, 22), string.format("%s: %d tiles", score.name, score.count), Enum.Font.Gotham, 12)
				line.LayoutOrder, line.TextTruncate, line.TextWrapped = index, Enum.TextTruncate.AtEnd, false
			end
			replay.Text = if data.active then "Replay this puzzle" else "Waiting for another player"
			if displayedRound ~= data.roundId then displayedRound = data.roundId celebrate() end
		elseif data.phase ~= "complete" then confetti:ClearAllChildren() end
	end
	ready.Activated:Connect(function() if current and current.seat ~= 0 then onAction("ready", not current.yourReady) end end)
	change.Activated:Connect(function() if current and current.seat ~= 0 then onAction("choose") end end)
	replay.Activated:Connect(function() if current and current.seat ~= 0 and current.active then onAction("replay") end end)
	choose.Activated:Connect(function() if current and current.seat ~= 0 then onAction("choose") end end)
	settingsChanged()
	return api
end
return HUD
