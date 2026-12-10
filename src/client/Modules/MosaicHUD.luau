local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local PuzzleGallery = require(script.Parent:WaitForChild("PuzzleGallery"))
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
	local arenaReturn = button(gui, "Return to plaza", UDim2.new(0.5, 0, 0, 162), UDim2.fromOffset(230, 44))
	arenaReturn.AnchorPoint = Vector2.new(0.5, 0)
	arenaReturn.Visible = false
	arenaReturn.Activated:Connect(function() onAction("arenaReturn") end)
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
	local change = button(bottom, "Choose puzzle", UDim2.new(0, 8, 0, 65), UDim2.new(0.5, -12, 0, 30))
	local leaveGame = button(bottom, "Return to plaza", UDim2.new(0.5, 4, 0, 65), UDim2.new(0.5, -12, 0, 30))
	local gallery = PuzzleGallery.mount(gui, catalog, onAction)
	local results = make("Frame", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -12), Size = UDim2.new(0.84, 0, 0, 266), BackgroundColor3 = PAPER, BorderSizePixel = 0 }, gui)
	make("UISizeConstraint", { MaxSize = Vector2.new(380, 266) }, results) round(results, 14)
	local resultTitle = label(results, UDim2.fromOffset(12, 8), UDim2.new(1, -24, 0, 24), "Mosaic complete!", Enum.Font.GothamBold, 16)
	local summary = label(results, UDim2.fromOffset(12, 32), UDim2.new(1, -24, 0, 36), "", Enum.Font.Gotham, 13)
	local scores = make("ScrollingFrame", { Position = UDim2.fromOffset(14, 71), Size = UDim2.new(1, -28, 0, 66), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 3, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y }, results)
	make("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder }, scores)
	local replay = button(results, "Replay this puzzle", UDim2.new(0, 10, 1, -120), UDim2.new(1, -20, 0, 32))
	local choose = button(results, "Choose another puzzle", UDim2.new(0, 10, 1, -82), UDim2.new(1, -20, 0, 32))
	local leaveResults = button(results, "Return to plaza", UDim2.new(0, 10, 1, -43), UDim2.new(1, -20, 0, 32))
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
	local soloResult = label(results, UDim2.fromOffset(14, 74), UDim2.new(1, -28, 0, 46), "", Enum.Font.GothamBold, 15)
	local api = {}
	local function formatTime(duration)
		local seconds = math.max(0, math.floor(duration))
		return string.format("%d:%02d", math.floor(seconds / 60), seconds % 60)
	end
	local function updateSoloClock()
		if current and current.mode == "Solo" and current.phase == "playing" and current.roundStartedAt then
			local text = "Elapsed  " .. formatTime(workspace:GetServerTimeNow() - current.roundStartedAt)
			if individual.Text ~= text then individual.Text = text end
		end
	end
	local timerBudget = 0
	RunService.Heartbeat:Connect(function(dt)
		timerBudget += dt
		if timerBudget >= 0.25 then
			timerBudget = 0
			updateSoloClock()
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
				if current and current.phase == "playing" and table.find(current.allowedColors, entry.key) then
					onAction("select", entry.key)
				end
			end)
		end
		paletteId = id
	end
	function api:setReveal(value)
		reveal = value
		if current then self:update(current, currentPuzzle) end
	end
	function api:update(data, puzzle)
		current, currentPuzzle = data, puzzle
		local solo = data.mode == "Solo"
		local selecting = data.phase == "choose" or data.phase == "soloMenu"
		gallery.root.Visible = selecting and not reveal
		panel.Visible = not selecting and not reveal
		bottom.Visible = data.phase == "playing" and not reveal
		results.Visible = data.phase == "complete" and data.seat ~= 0 and not reveal
		arenaReturn.Visible = data.phase == "arenaWait" and data.arenaButton ~= nil
		arenaReturn.Text = data.arenaButton or "Return to plaza"
		if data.phase == "arenaWait" then
			gallery:hide()
			title.Text = if solo then "SOLO STUDIO" else "MOSAIC ARENA"
			message.Text = data.message or ""
			progress.Text, individual.Text = "", ""
			fill.Size = UDim2.fromScale(0, 1)
			confetti:ClearAllChildren()
			return
		end
		if data.phase == "lobby" then
			gallery:hide()
			title.Text = "MOSAIC ISLAND"
			message.Text = data.message or "Find a partner at Classic Duo."
			progress.Text = "West garden · Solo Studio"
			individual.Text = "Paintbrush arch · Classic Duo"
			fill.Size = UDim2.fromScale(0, 1)
			confetti:ClearAllChildren()
			return
		end
		title.Text = if solo then "SOLO STUDIO" else "DUO MOSAIC"
		if selecting then
			gallery:update(data)
			confetti:ClearAllChildren()
			return
		end
		gallery:hide()
		local roundKey = tostring(data.sessionId) .. ":" .. tostring(data.roundId)
		if puzzle and paletteId ~= roundKey then makePalette(puzzle, roundKey) end
		if data.seat == 0 then message.Text = "Watching: two players are painting."
		elseif data.finished then message.Text = if solo then "Your mosaic is complete!" else "Complete! Enjoy your mosaic together."
		elseif not data.active then message.Text = "Paused: waiting for a second player."
		elseif solo then message.Text = "Walk over tiles matching your selected color."
		else message.Text = data.colorRule .. " palette · Walk over matching tiles." end
		local fraction = if data.total == 0 then 0 else data.completed / data.total
		if solo then
			progress.Text = string.format("%d%% complete  •  %d / %d tiles", math.floor(fraction * 100), data.completed, data.total)
			individual.Text = "Elapsed  " .. formatTime(data.completionTime)
			updateSoloClock()
		else
			progress.Text = string.format("Together  %d / %d tiles", data.completed, data.total)
			individual.Text = string.format("Tiles painted  •  You %d  /  Partner %d", data.individual, data.partnerIndividual)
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
		if results.Visible then
			resultTitle.Text = if solo then "Solo mosaic complete!" else "Mosaic complete!"
			summary.Text = (puzzle and puzzle.name or "Mosaic") .. "  •  " .. (
				if solo then "Time  " .. formatTime(data.completionTime) else formatTime(data.completionTime + 0.5) .. " playing together"
			)
			scores.Visible, soloResult.Visible = not solo, solo
			soloResult.Text = string.format("100%% complete  •  %d tiles painted", data.completed)
			for _, child in ipairs(scores:GetChildren()) do if child:IsA("TextLabel") then child:Destroy() end end
			for index, score in ipairs(if solo then {} else data.scores) do
				local line = label(scores, UDim2.new(), UDim2.new(1, -4, 0, 22), string.format("%s: %d tiles", score.name, score.count), Enum.Font.Gotham, 12)
				line.LayoutOrder, line.TextTruncate, line.TextWrapped = index, Enum.TextTruncate.AtEnd, false
			end
			replay.Text = if data.active then "Replay this puzzle" else "Waiting for another player"
			if displayedRound ~= roundKey then displayedRound = roundKey celebrate() end
		elseif data.phase ~= "complete" then confetti:ClearAllChildren() end
	end
	change.Activated:Connect(function() if current and current.seat ~= 0 then onAction("choose") end end)
	leaveGame.Activated:Connect(function() if current and current.seat ~= 0 then onAction("leave") end end)
	leaveResults.Activated:Connect(function() if current and current.seat ~= 0 then onAction("leave") end end)
	replay.Activated:Connect(function() if current and current.seat ~= 0 and current.active then onAction("replay") end end)
	choose.Activated:Connect(function() if current and current.seat ~= 0 then onAction("choose") end end)
	settingsChanged()
	return api
end
return HUD
