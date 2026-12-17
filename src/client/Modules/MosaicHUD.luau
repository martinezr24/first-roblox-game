local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local PuzzleGallery = require(script.Parent:WaitForChild("PuzzleGallery"))
local Art = require(script.Parent:WaitForChild("ArtworkUI"))
local Catalog = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("PuzzleCatalog"))
local HUD = {}
local CORAL, SKY = Color3.fromRGB(199, 101, 123), Color3.fromRGB(74, 141, 184)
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
		battleTracks[index] = { base = base, bar = bar }
	end
	local countdown = label(gui, UDim2.fromScale(0.5, 0.47), UDim2.fromOffset(148, 76), "", Enum.Font.GothamBold, 26)
	countdown.AnchorPoint = Vector2.new(0.5, 0.5)
	countdown.BackgroundColor3, countdown.BackgroundTransparency = PAPER, 0.05
	countdown.Visible = false
	round(countdown, 18)
	local soundButton = button(panel, "Sound: on", UDim2.new(0, 14, 1, -36), UDim2.new(0.5, -18, 0, 27)) soundButton.TextSize = 11
	local effectsButton = button(panel, "Effects: full", UDim2.new(0.5, 4, 1, -36), UDim2.new(0.5, -18, 0, 27)) effectsButton.TextSize = 11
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
	round(resultTitle, 9)
	local summary = label(results, UDim2.fromOffset(12, 32), UDim2.new(1, -24, 0, 36), "", Enum.Font.Gotham, 13)
	local scores = make("ScrollingFrame", { Position = UDim2.fromOffset(14, 71), Size = UDim2.new(1, -28, 0, 66), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 3, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y }, results)
	make("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder }, scores)
	local replay = button(results, "Replay this puzzle", UDim2.new(0, 10, 1, -80), UDim2.new(1, -20, 0, 32))
	local choose = button(results, "Choose another puzzle", UDim2.new(0, 10, 1, -122), UDim2.new(1, -20, 0, 38))
	choose.BackgroundColor3 = Color3.fromRGB(179, 221, 195)
	choose.TextSize = 15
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
	local saveStatus = label(results, UDim2.fromOffset(12, 119), UDim2.new(1, -24, 0, 21), "", Enum.Font.Gotham, 12)
	local savedProgress
	local player = game:GetService("Players").LocalPlayer
	local skip = button(panel, "Skip tips", UDim2.new(1, -96, 0, 0), UDim2.fromOffset(90, 40))
	skip.Visible = false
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
	local function updateResult()
		if not current or current.phase ~= "complete" or current.mode == "MosaicBattle" then return end
		local saved = savedProgress and savedProgress.lastSave
		if not saved or saved.sessionId ~= current.sessionId or saved.roundId ~= current.roundId then
			saveStatus.Text = if savedProgress and savedProgress.status == "retrying" then "Save pending · Retrying…" else "Saving artwork…"
			return
		end
		resultTitle.Text = if saved.added then "Added to your museum!" else "Mosaic complete!"
		for _, group in ipairs(Catalog.collections(catalog)) do
			if group.collection.id == currentPuzzle.collectionId then
				local count, percent = Art.totals(group.puzzles, savedProgress.completed)
				saveStatus.Text = string.format("%s  ·  %d/%d collected  ·  %d%%", group.collection.name, count, #group.puzzles, percent)
				break
			end
		end
	end
	saveStatus.TextScaled = true
	make("UITextSizeConstraint", { MaxTextSize = 13 }, saveStatus)
	function api:setProgress(data)
		savedProgress = data
		gallery:setProgress(data)
		updateTips()
		if results.Visible then updateResult() end
	end
	local function formatTime(duration)
		local seconds = math.max(0, math.floor(duration))
		return string.format("%d:%02d", math.floor(seconds / 60), seconds % 60)
	end
	local function updateClock()
		if not current or not current.roundStartedAt then return end
		local elapsed = workspace:GetServerTimeNow() - current.roundStartedAt
		if current.phase == "countdown" then
			countdown.Text = if elapsed < 0 then tostring(math.ceil(-elapsed)) else "Paint!"
		elseif current.phase == "playing" and current.mode == "Solo" then
			individual.Text = "Elapsed  " .. formatTime(elapsed)
		elseif current.phase == "playing" and current.mode == "MosaicBattle" then
			individual.Text = "Elapsed " .. formatTime(math.min(elapsed, current.roundLimit))
				.. "   •   Limit " .. formatTime(current.roundLimit)
		end
	end
	local function fraction(team)
		return if team.total == 0 then 0 else team.completed / team.total
	end
	local function teamProgress(data)
		local coral = tostring(math.floor(fraction(data.teams[1]) * 100)) .. "%"
		local sky = tostring(math.floor(fraction(data.teams[2]) * 100)) .. "%"
		return "Coral " .. coral .. "    •    Sky " .. sky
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
			else
				updateClock()
				if skip.Visible then updateTips() end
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
				if current and (current.phase == "playing" or current.phase == "countdown") and table.find(current.allowedColors, entry.key) then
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
		reveal = value
		if current then self:update(current, currentPuzzle) end
	end
	function api:update(data, puzzle)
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
		panel.Visible = not selecting and not reveal and not (battleRound and data.finished)
		bottom.Visible = not reveal and (data.phase == "playing" or (battleRound and not data.finished))
		local bottomOffset = if battleRound and UserInputService.TouchEnabled and gui.AbsoluteSize.Y >= 400 then -66 else -12
		bottom.Position = UDim2.new(0.5, 0, 1, bottomOffset)
		countdown.Visible = not reveal and battleRound and data.phase == "countdown"
		if data.phase ~= "lobby" then panel.Size = UDim2.new(0.9, 0, 0, 144) end
		track.Visible = not battleRound
		for index, item in ipairs(battleTracks) do
			item.base.Visible = battleRound
			if battleRound then item.bar.Size = UDim2.fromScale(fraction(data.teams[index]), 1) end
		end
		change.Visible = not battleRound
		leaveGame.Position = if battleRound then UDim2.fromOffset(8, 60) else UDim2.new(0.5, 4, 0, 65)
		leaveGame.Size = if battleRound then UDim2.new(1, -16, 0, 40) else UDim2.new(0.5, -12, 0, 30)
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
			track.Visible = false
			updateArea()
			confetti:ClearAllChildren()
			return
		end
		title.Text = if solo then "SOLO STUDIO" elseif battleRound then "MOSAIC BATTLE  •  " .. data.teams[data.team].name else "DUO MOSAIC"
		if selecting then
			gallery:update(data)
			confetti:ClearAllChildren()
			return
		end
		gallery:hide()
		local roundKey = tostring(data.sessionId) .. ":" .. tostring(data.roundId)
		if puzzle and paletteId ~= roundKey then makePalette(puzzle, roundKey) end
		if battleRound then
			message.Text = if data.phase == "waiting" then "Waiting for all players to spawn…" elseif data.phase == "countdown" then "Get ready to paint" else "You painted " .. data.individual .. " tiles"
		elseif data.seat == 0 then message.Text = "Watching: two players are painting."
		elseif data.finished then message.Text = if solo then "Your mosaic is complete!" else "Complete! Enjoy your mosaic together."
		elseif not data.active then message.Text = "Paused: waiting for a second player."
		elseif solo then message.Text = "Walk over tiles matching your selected color."
		else message.Text = data.colorRule .. " palette · Walk over matching tiles." end
		updateTips()
		local fraction = if data.total == 0 then 0 else data.completed / data.total
		if battleRound then
			progress.Text = teamProgress(data)
			individual.Text = ""
			updateClock()
		elseif solo then
			progress.Text = string.format("%d%% complete  •  %d / %d tiles", math.floor(fraction * 100), data.completed, data.total)
			individual.Text = "Elapsed  " .. formatTime(data.completionTime)
			updateClock()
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
			saveStatus.Visible = not battleRound
			local won = battleRound and data.winner == data.team
			local resultHeight = if battleRound then math.clamp(gui.AbsoluteSize.Y - 18, 196, 266) else 266
			results.Size = UDim2.new(0.84, 0, 0, resultHeight)
			resultTitle.Text = if battleRound then (if won then "Victory" elseif data.winner == 0 then "Draw" else "Defeat")
				elseif solo then "Solo mosaic complete!" else "Mosaic complete!"
			updateResult()
			resultTitle.BackgroundTransparency = if battleRound then 0 else 1
			resultTitle.BackgroundColor3 = if won then Color3.fromRGB(205, 235, 210) elseif battleRound and data.winner == 0 then Color3.fromRGB(224, 218, 243) else Color3.fromRGB(248, 218, 226)
			choose.Visible = not battleRound
			choose.Text = if solo then "Paint another mosaic" else "Paint another together"
			replay.Position = UDim2.new(0, 10, 1, if battleRound then -94 else -80)
			replay.Size = UDim2.new(1, -20, 0, if battleRound then 42 else 32)
			leaveResults.Position = UDim2.new(0, 10, 1, if battleRound then -47 else -43)
			leaveResults.Size = UDim2.new(1, -20, 0, if battleRound then 40 else 32)
			scores.Size = UDim2.new(1, -28, 0, if battleRound then math.min(89, resultHeight - 169) else 46)
			summary.Text = (puzzle and puzzle.name or "Mosaic") .. "  •  " .. (
				if solo then "Time  " .. formatTime(data.completionTime) else formatTime(data.completionTime) .. " playing together"
			)
			if battleRound then
				local reason = if data.battleReason == "forfeit" then "Player left" elseif data.battleReason == "time" then "Time limit"
					elseif data.battleReason == "unready" then "Players did not spawn" else "Round complete"
				summary.Text = teamProgress(data) .. "  •  " .. formatTime(data.completionTime) .. "\n" .. reason
			end
			scores.Visible, soloResult.Visible = not solo, solo
			soloResult.Text = string.format("100%% complete  •  %d tiles painted", data.completed)
			for _, child in ipairs(scores:GetChildren()) do if child:IsA("TextLabel") then child:Destroy() end end
			for index, score in ipairs(if solo then {} else data.scores) do
				local name = if battleRound then data.teams[score.team].name .. " · " .. score.name else score.name
				local line = label(scores, UDim2.new(), UDim2.new(1, -4, 0, 22), string.format("%s: %d tiles", name, score.count), Enum.Font.Gotham, 12)
				if battleRound then line.TextColor3 = if score.team == 1 then CORAL else SKY end
				line.LayoutOrder, line.TextTruncate, line.TextWrapped = index, Enum.TextTruncate.AtEnd, false
			end
			replay.Text = if battleRound then (if not data.canRematch then "Rematch unavailable" elseif data.votedRematch then string.format("Ready for rematch  %d / 4", data.rematches) else string.format("Rematch  %d / 4", data.rematches))
				elseif data.active then "Replay this puzzle" else "Waiting for another player"
			replay.AutoButtonColor = not battleRound or (data.canRematch and not data.votedRematch)
			replay.TextTransparency = if battleRound and not data.canRematch then 0.42 else 0
			if displayedRound ~= roundKey then
				displayedRound = roundKey
				if not battleRound or won then celebrate() end
			end
		elseif data.phase ~= "complete" then confetti:ClearAllChildren() end
	end
	change.Activated:Connect(function() if current and current.seat ~= 0 then onAction("choose") end end)
	leaveGame.Activated:Connect(function() if current and current.seat ~= 0 then onAction("leave") end end)
	leaveResults.Activated:Connect(function() if current and current.seat ~= 0 then onAction("leave") end end)
	replay.Activated:Connect(function()
		if current and current.seat ~= 0 and current.active and (current.mode ~= "MosaicBattle" or (current.canRematch and not current.votedRematch)) then
			onAction("replay")
		end
	end)
	choose.Activated:Connect(function() if current and current.seat ~= 0 then onAction("choose") end end)
	settingsChanged()
	return api
end
return HUD
