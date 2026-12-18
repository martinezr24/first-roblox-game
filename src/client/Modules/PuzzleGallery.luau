-- A local, read-only view of server-validated catalog metadata and definitions.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Catalog = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("PuzzleCatalog"))
local Gallery = {}
local MYSTERY = "__DUO_MYSTERY__"
local INK = Color3.fromRGB(31, 34, 36)
local MUTED = Color3.fromRGB(100, 102, 104)
local PAPER = Color3.fromRGB(251, 249, 243)
local SAGE = Color3.fromRGB(61, 122, 87)
local MINT = Color3.fromRGB(199, 224, 205)
local TAB_COLORS = { MINT, Color3.fromRGB(239, 228, 237), Color3.fromRGB(247, 232, 209) }
local PARTNER = Color3.fromRGB(162, 111, 156)
local Art = require(script.Parent:WaitForChild("ArtworkUI"))
local make, corner, text, button = Art.make, Art.corner, Art.text, Art.button

function Gallery.mount(parent, catalog, onAction)
	local root = make("Frame", { Name = "PuzzleGallery", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.95, 0.96), BackgroundColor3 = PAPER, BorderSizePixel = 0 }, parent)
	make("UISizeConstraint", { MaxSize = Vector2.new(760, 820) }, root)
	corner(root, 16)
	local groups = Catalog.collections(catalog)
	local page = 0
	local heading = text(root, "Puzzle Collections", 32, Enum.Font.GothamBold)
	heading.TextScaled = true
	make("UITextSizeConstraint", { MaxTextSize = 32 }, heading)
	local subtitle = text(root, "Find your next creation.", 16)
	subtitle.TextColor3 = MUTED
	local leave = button(root, "×")
	leave.Name, leave.TextSize = "BackToIsland", 26
	leave.Size = UDim2.fromOffset(44, 44)

	local tabs = make("ScrollingFrame", {
		Name = "Collections", BackgroundTransparency = 1, BorderSizePixel = 0,
		ScrollBarThickness = 3, ScrollingDirection = Enum.ScrollingDirection.X,
		CanvasSize = UDim2.new(),
	}, root)
	local tabButtons = {}
	local progress = { status = "loading", loaded = false, completed = {} }
	for index, group in ipairs(groups) do
		local collection = group.collection
		local tab = button(tabs, "")
		tab.Name = "Collection_" .. collection.id
		tab.BackgroundColor3 = TAB_COLORS[(index - 1) % #TAB_COLORS + 1]
		tab.AutoButtonColor = #groups > 1
		local name = text(tab, collection.name, 18, Enum.Font.GothamBold)
		local detail = text(tab, "", 15)
		detail.TextColor3 = Color3.fromRGB(79, 88, 84)
		for _, label in ipairs({ name, detail }) do
			label.TextXAlignment, label.TextScaled = Enum.TextXAlignment.Center, true
			make("UITextSizeConstraint", { MaxTextSize = label.TextSize }, label)
		end
		local outline = make("UIStroke", {
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Color = SAGE, Thickness = 2,
		}, tab)
		local track = make("Frame", {
			Position = UDim2.new(0, 10, 1, -5), Size = UDim2.new(1, -20, 0, 4),
			BackgroundColor3 = PAPER, BorderSizePixel = 0,
		}, tab)
		local fill = make("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = SAGE, BorderSizePixel = 0 }, track)
		corner(track, 2)
		corner(fill, 2)
		tabButtons[index] = { button = tab, name = name, detail = detail, outline = outline, fill = fill }
	end
	local filters = make("Frame", { BackgroundTransparency = 1 }, root)
	make("UIGridLayout", { CellSize = UDim2.new(0.25, -4, 1, 0), CellPadding = UDim2.fromOffset(4, 0), SortOrder = Enum.SortOrder.LayoutOrder }, filters)
	local filterLabel = text(root, "Difficulty", 16, Enum.Font.GothamBold)
	local list = make("ScrollingFrame", {
		Name = "Cards", BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 4,
		ScrollBarImageColor3 = SAGE, CanvasSize = UDim2.new(), ScrollingDirection = Enum.ScrollingDirection.Y,
	}, root)
	make("UIPadding", { PaddingTop = UDim.new(0, 4), PaddingLeft = UDim.new(0, 4) }, list)
	local layout = make("UIGridLayout", { CellPadding = UDim2.fromOffset(8, 8), SortOrder = Enum.SortOrder.LayoutOrder, CellSize = UDim2.fromOffset(150, 220) }, list)
	local previousCards = button(root, "‹")
	local nextCards = button(root, "›")
	previousCards.Name, nextCards.Name = "PreviousCards", "NextCards"
	previousCards.TextSize, nextCards.TextSize = 24, 24
	previousCards.Visible, nextCards.Visible = false, false
	local empty = text(root, "No puzzles at this difficulty. Try All.", 13)
	empty.TextXAlignment, empty.TextWrapped = Enum.TextXAlignment.Center, true
	local status = text(root, "", 14, Enum.Font.GothamMedium)
	status.TextWrapped, status.TextXAlignment = true, Enum.TextXAlignment.Center
	local ready = button(root, "Ready")
	ready.TextSize, ready.TextWrapped = 18, true

	local cards, names, filterButtons = {}, { [MYSTERY] = "Mystery puzzle" }, {}
	local pageById = {}
	for index, group in ipairs(groups) do
		for _, entry in ipairs(group.puzzles) do
			names[entry.id] = entry.name
			pageById[entry.id] = index
		end
	end
	local current, activeFilter = nil, "All"
	local soloChoice, render
	local soloRequest, soloRequestError
	local horizontal = false
	local updateCanvas
	local function adjustLayout()
		local width, height = root.AbsoluteSize.X, root.AbsoluteSize.Y
		if width <= 0 or height <= 0 then return end
		local compact = height < 500
		local narrow = width < 500
		local nextHorizontal = compact and width >= 480
		if horizontal ~= nextHorizontal then
			horizontal = nextHorizontal
			list.CanvasPosition = Vector2.zero
		end
		list.ScrollingDirection = if horizontal then Enum.ScrollingDirection.X else Enum.ScrollingDirection.Y
		layout.FillDirection = if horizontal then Enum.FillDirection.Vertical else Enum.FillDirection.Horizontal
		layout.FillDirectionMaxCells = if horizontal then 1 else 0
		local pad = if compact or narrow then 10 else 22
		local content = width - 2 * pad
		local top = if horizontal then 40 elseif compact then 52 else 86
		local tabHeight = if horizontal then 32 elseif compact then 44 else 68
		local inlineFilters = horizontal
		local filterWidth = if inlineFilters then math.min(280, math.floor(content * 0.48)) elseif narrow then content else 332
		local tabSpace = if inlineFilters then content - filterWidth - 8 else content
		local tabWidth = math.max(154, math.floor((tabSpace + 6) / math.min(#groups, 3)) - 10)
		heading.Position = UDim2.fromOffset(pad, if horizontal then 3 elseif compact then 8 else 14)
		heading.Size = UDim2.fromOffset(content - 50, if horizontal then 30 elseif compact then 32 else 38)
		subtitle.Visible = not compact
		subtitle.Position, subtitle.Size = UDim2.fromOffset(pad, 52), UDim2.fromOffset(content, 23)
		leave.Position = UDim2.new(1, -pad - 44, 0, if compact then 0 else 13)
		tabs.Position, tabs.Size = UDim2.fromOffset(pad, top), UDim2.fromOffset(tabSpace, tabHeight + 8)
		tabs.CanvasSize = UDim2.fromOffset(#groups * (tabWidth + 10) - 6, 0)
		if page > 0 then
			local left = (page - 1) * (tabWidth + 10)
			tabs.CanvasPosition = Vector2.new(math.clamp(tabs.CanvasPosition.X, math.max(0, left + tabWidth + 4 - tabSpace), left), 0)
		end
		for index, tab in ipairs(tabButtons) do
			tab.button.Position = UDim2.fromOffset(2 + (index - 1) * (tabWidth + 10), 2)
			tab.button.Size = UDim2.fromOffset(tabWidth, tabHeight)
			local inline = compact and tabWidth >= 255
			tab.name.Position = UDim2.fromOffset(8, if inline then 0 else 2)
			tab.name.Size = if inline then UDim2.new(0.6, -12, 1, 0) else UDim2.new(1, -16, 0.5, -2)
			tab.detail.Position = if inline then UDim2.fromScale(0.6, 0) else UDim2.new(0, 4, 0.5, 0)
			tab.detail.Size = if inline then UDim2.new(0.4, -8, 1, -4) else UDim2.new(1, -8, 0.5, -6)
		end
		local filterTop = if inlineFilters then top else top + tabHeight + (if compact then 8 else 14)
		filterLabel.Visible = not narrow and not inlineFilters
		filterLabel.Position, filterLabel.Size = UDim2.fromOffset(pad, filterTop), UDim2.fromOffset(content - filterWidth, 38)
		filters.Position = UDim2.new(1, -pad - filterWidth, 0, filterTop)
		filters.Size = UDim2.fromOffset(filterWidth, if horizontal then 32 else 38)
		local listTop = filterTop + (if inlineFilters then 40 else 50)
		local actionHeight = if compact then 44 else 54
		local statusHeight = if current and current.mode == "Solo" then 26 else 38
		local footer = if horizontal then math.max(actionHeight, statusHeight) + pad else actionHeight + statusHeight + pad
		list.Position = UDim2.fromOffset(pad - 4, listTop)
		list.Size = UDim2.new(1, -2 * pad + 12, 1, -listTop - footer)
		previousCards.Visible, nextCards.Visible = horizontal, horizontal
		if horizontal then
			list.Position = UDim2.fromOffset(pad + 34, listTop)
			list.Size = UDim2.new(1, -2 * pad - 68, 1, -listTop - footer)
			local arrowY = listTop + math.max(0, math.floor((height - listTop - footer - 42) / 2))
			previousCards.Position, previousCards.Size = UDim2.fromOffset(pad, arrowY), UDim2.fromOffset(30, 42)
			nextCards.Position, nextCards.Size = UDim2.new(1, -pad - 30, 0, arrowY), UDim2.fromOffset(30, 42)
		end
		empty.Position, empty.Size = list.Position, list.Size
		status.Position, status.Size = UDim2.new(0, pad, 1, -footer), UDim2.fromOffset(content, statusHeight)
		ready.Position, ready.Size = UDim2.new(0, pad, 1, -actionHeight - pad), UDim2.fromOffset(content, actionHeight)
		ready.TextSize = if compact or narrow then 15 else 18
		if horizontal then
			local actionWidth = math.min(220, math.floor(content * 0.44))
			status.Position = UDim2.new(0, pad, 1, -footer)
			status.Size = UDim2.fromOffset(content - actionWidth - 12, actionHeight)
			ready.Position = UDim2.new(1, -pad - actionWidth, 1, -actionHeight - pad)
			ready.Size = UDim2.fromOffset(actionWidth, actionHeight)
		end

		local columns = if content >= 486 then 3 elseif content >= 240 then 2 else 1
		local rowHeight = math.max(58, height - listTop - footer - 12)
		local cardWidth = if horizontal then math.clamp(rowHeight - 20, 104, 170) else math.floor((content - (columns - 1) * 8) / columns)
		local showBest = horizontal and rowHeight >= 132
		local previewHeight = if horizontal then math.max(26, math.min(cardWidth - 12, rowHeight - (if showBest then 73 else 58))) else math.min(cardWidth - 20, math.max(100, height - listTop - footer - 144))
		layout.CellSize = UDim2.fromOffset(cardWidth, if horizontal then rowHeight else previewHeight + 136)
		for _, card in pairs(cards) do
			card.preview.Position = UDim2.fromOffset(math.floor((cardWidth - previewHeight) / 2), 10)
			card.preview.Size = UDim2.fromOffset(previewHeight, previewHeight)
			card.name.TextSize = if cardWidth >= 180 then 18 else 14
			card.meta.TextSize = if cardWidth >= 180 then 15 else 12
			card.badge.TextSize = if cardWidth >= 180 then 14 else 12
			card.name.Position = UDim2.fromOffset(10, previewHeight + 18)
			card.meta.Position = UDim2.fromOffset(10, previewHeight + 42)
			card.collected.Position = UDim2.fromOffset(10, previewHeight + 64)
			card.best.Position = UDim2.fromOffset(10, previewHeight + 85)
			card.collected.TextSize, card.best.TextSize = card.meta.TextSize, card.meta.TextSize
			card.badge.Position = UDim2.fromOffset(10, previewHeight + 106)
			card.best.Visible = not horizontal or showBest
			card.badge.Visible = not horizontal
			if horizontal then
				card.preview.Position = UDim2.fromOffset(math.floor((cardWidth - previewHeight) / 2), 4)
				card.name.Position, card.name.TextSize = UDim2.fromOffset(5, previewHeight + 5), 13
				card.name.Size = UDim2.new(1, -10, 0, 17)
				card.meta.Position, card.meta.TextSize = UDim2.fromOffset(5, previewHeight + 22), 11
				card.meta.Size = UDim2.new(1, -10, 0, 15)
				card.collected.Position, card.collected.TextSize = UDim2.fromOffset(5, previewHeight + 37), 11
				card.collected.Size = UDim2.new(1, -10, 0, 15)
				card.best.Position, card.best.Size, card.best.TextSize = UDim2.fromOffset(5, previewHeight + 52), UDim2.new(1, -10, 0, 15), 11
			else
				card.best.Size = UDim2.new(1, -16, 0, 20)
				card.name.Size, card.meta.Size, card.collected.Size = UDim2.new(1, -16, 0, 20), UDim2.new(1, -16, 0, 18), UDim2.new(1, -16, 0, 20)
			end
		end
	end
	updateCanvas = function()
		list.CanvasSize = if horizontal then UDim2.fromOffset(layout.AbsoluteContentSize.X + 8, 0) else UDim2.fromOffset(0, layout.AbsoluteContentSize.Y + 8)
	end
	local function scrollCards(direction)
		if not horizontal then return end
		local limit = math.max(0, layout.AbsoluteContentSize.X + 8 - list.AbsoluteSize.X)
		list.CanvasPosition = Vector2.new(math.clamp(list.CanvasPosition.X + direction * math.max(104, list.AbsoluteSize.X * 0.8), 0, limit), 0)
	end
	previousCards.Activated:Connect(function() scrollCards(-1) end)
	nextCards.Activated:Connect(function() scrollCards(1) end)
	root:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		adjustLayout()
		task.defer(updateCanvas)
	end)
	layout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(updateCanvas)
	local function applyVisibility()
		local visible = 0
		for id, card in pairs(cards) do
			local available = id ~= MYSTERY or current.mode ~= "Solo"
			card.button.Visible = available and (activeFilter == "All" or card.difficulty == activeFilter)
			if card.button.Visible and id ~= MYSTERY then visible += 1 end
		end
		empty.Visible = visible == 0
		local total = #groups[page].puzzles
		local count = if activeFilter == "All" then tostring(total) else string.format("%d of %d", visible, total)
		local caption = count .. (if total == 1 then " puzzle" else " puzzles")
		filterLabel.Text = if activeFilter == "All" then "Difficulty" else caption
	end
	local function setFilter(filter)
		activeFilter = filter
		applyVisibility()
		for key, filterButton in pairs(filterButtons) do filterButton.BackgroundColor3 = if key == filter then MINT else Color3.fromRGB(235, 241, 231) end
		list.CanvasPosition = Vector2.zero
		task.defer(updateCanvas)
	end
	for order, filter in ipairs({ "All", "Easy", "Medium", "Hard" }) do
		local filterButton = button(filters, filter)
		filterButton.Name, filterButton.LayoutOrder = "Filter_" .. filter, order
		filterButtons[filter] = filterButton
		filterButton.Activated:Connect(function() setFilter(filter) end)
	end
	local function addCard(entry, order, puzzle)
		local cardButton = button(list, "")
		cardButton.Name, cardButton.LayoutOrder, cardButton.BackgroundColor3 = "Puzzle_" .. entry.id, order, PAPER
		local outline = make("UIStroke", { ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Color = Color3.fromRGB(224, 224, 216), Thickness = 1 }, cardButton)
		local preview = make("Frame", { Name = "Preview", Position = UDim2.fromOffset(8, 8), Size = UDim2.new(1, -16, 0, 100), BackgroundColor3 = Color3.fromRGB(230, 232, 238), BorderSizePixel = 0, ClipsDescendants = true }, cardButton)
		corner(preview, 8)
		if puzzle then
			Art.thumbnail(preview, puzzle)
		else
			local mark = text(preview, "?", 56, Enum.Font.GothamBold)
			mark.Size, mark.TextXAlignment, mark.TextColor3 = UDim2.fromScale(1, 1), Enum.TextXAlignment.Center, Color3.fromRGB(164, 134, 176)
		end
		local name = text(cardButton, entry.name, 14, Enum.Font.GothamBold)
		name.Size = UDim2.new(1, -16, 0, 20)
		local meta = text(cardButton, if puzzle then string.format("%s  •  %d × %d", entry.difficulty, entry.width, entry.height) else "A surprise from all puzzles", 11)
		meta.Size, meta.TextColor3 = UDim2.new(1, -16, 0, 18), MUTED
		local collected = text(cardButton, "", 13, Enum.Font.GothamMedium)
		local best = text(cardButton, "", 13)
		collected.Size, best.Size = UDim2.new(1, -16, 0, 20), UDim2.new(1, -16, 0, 20)
		best.TextColor3 = MUTED
		local badge = text(cardButton, "", 11, Enum.Font.GothamBold)
		badge.Size = UDim2.new(1, -16, 0, 20)
		cards[entry.id] = { button = cardButton, outline = outline, preview = preview, name = name, meta = meta, collected = collected, best = best, badge = badge, difficulty = entry.difficulty }
		cardButton.Activated:Connect(function()
			if not current or current.seat == 0 or current.busy then return end
			if current.mode == "Solo" then
				if puzzle then
					soloChoice = entry.id
					render()
				end
			else
				onAction("vote", entry.id)
			end
		end)
	end
	-- Only the open collection needs thumbnail instances. Voting never rebuilds the grid.
	local function showPage(index)
		local group = groups[index]
		if page ~= index then
			for _, card in pairs(cards) do card.button:Destroy() end
			table.clear(cards)
			page = index
			for i, tab in ipairs(tabButtons) do
				tab.outline.Enabled = #groups > 1 and i == page
			end
			for order, entry in ipairs(group.puzzles) do
				addCard(entry, order, Catalog.get(entry.id))
			end
			addCard({ id = MYSTERY, name = names[MYSTERY], difficulty = "Mystery" }, #group.puzzles + 1, nil)
		end
		adjustLayout()
		setFilter(activeFilter)
	end
	for index, tab in ipairs(tabButtons) do
		tab.button.Activated:Connect(function()
			if not current or current.busy or page == index then return end
			showPage(index)
			render()
		end)
	end

	local api = { root = root }
	function api:setProgress(data)
		progress = data
		for index, group in ipairs(groups) do
			local tab = tabButtons[index]
			local completed, percent = Art.totals(group.puzzles, data.completed)
			local total = #group.puzzles
			tab.fill.Size = UDim2.fromScale(completed / total, 1)
			local caption = string.format("%d/%d collected · %d%%", completed, total, percent)
			if not data.loaded then
				caption = if data.status == "retrying" then "Progress unavailable · Retrying…" else "Loading progress…"
			elseif data.status ~= "ready" then
				caption = if data.status == "retrying" then "Save pending · Retrying…" else "Saving artwork…"
			end
			tab.detail.Text = group.collection.access .. " · " .. caption
		end
		if current then render() end
	end

	function api:update(data)
		local opening = not current or current.mode ~= data.mode or current.sessionId ~= data.sessionId
			or current.phase ~= data.phase
		if opening or data.busy or data.message then soloRequest, soloRequestError = nil, nil end
		if data.mode == "Solo" and (opening or data.message) then
			soloChoice = data.yourVote
		end
		current = data
		if opening then
			activeFilter = "All"
			showPage(pageById[data.yourVote] or 1)
		end
		render()
	end
	function api:hide()
		current = nil
		soloRequest, soloRequestError = nil, nil
	end
	render = function()
		local data = current
		local solo = data.mode == "Solo"
		local openingStudio = solo and (data.busy or soloRequest ~= nil)
		subtitle.Text = if progress.showTutorial and pageById.CozyCat == page then "Try Cozy Cat for your first mosaic."
			elseif solo then "Find your next creation." else "Choose a mosaic together."
		local choice = if solo then soloChoice else data.yourVote
		local function selectionName(id)
			local index = pageById[id]
			if index and index ~= page then
				return names[id] .. " (" .. groups[index].collection.name .. ")"
			end
			return names[id] or "—"
		end
		local you = selectionName(choice)
		local partner = if data.active then selectionName(data.partnerVote) else "Waiting for player"
		local matched = data.active and data.yourVote ~= "" and data.yourVote == data.partnerVote
		if solo then
			status.Text = if openingStudio then "Opening your studio…" else soloRequestError or data.message or ("Selected: " .. you)
		elseif data.seat == 0 then
			status.Text = "Watching: two players choose the next mosaic."
		elseif matched then
			status.Text = string.format("MATCHED!  %s\nYou: %s    •    Partner: %s", you, if data.yourReady then "Ready ✓" else "Not ready", if data.partnerReady then "Ready ✓" else "Not ready")
		else
			status.Text = string.format("You: %s  ·  %s\nPartner: %s  ·  %s", you, if data.yourReady then "Ready" else "Not ready", partner, if data.partnerReady then "Ready" else "Not ready")
		end
		if horizontal and solo and not openingStudio and not soloRequestError and not data.message then
			local record = progress.completed[choice]
			local time = record and (record.bestSeconds.Solo or record.bestSeconds.ClassicDuo)
			status.Text = "Selected: " .. you .. (if time then string.format(" · Best %d:%02d", math.floor(time / 60), math.floor(time) % 60) else "") .. "\nSwipe to browse ›"
		end
		status.TextColor3 = if matched then SAGE else INK
		ready.Text = if solo then (if openingStudio then "Opening studio…" else "Start painting") elseif data.seat == 0 then "Watching" elseif data.yourReady then "Cancel readiness" elseif not data.active then "Waiting for a partner" elseif not matched then "Choose the same puzzle to play" else "Ready to paint together"
		ready.TextTransparency = if data.seat == 0 or openingStudio then 0.5 else 0
		ready.BackgroundColor3 = if matched or solo then MINT else Color3.fromRGB(227, 236, 226)
		for id, card in pairs(cards) do
			if id ~= MYSTERY then
				local record = progress.completed[id]
				card.collected.Text = if record then "✓ Collected" elseif progress.status == "ready" then "Not collected" else ""
				card.collected.TextColor3 = if record then SAGE else MUTED
				card.best.Text = ""
				if record and (record.bestSeconds.Solo or record.bestSeconds.ClassicDuo) then
					local times = record.bestSeconds
					local mode = if times[data.mode] then data.mode elseif times.Solo then "Solo" else "ClassicDuo"
					local seconds = math.floor(times[mode])
					local label = if mode == "Solo" then "Solo" else "Duo"
					card.best.Text = string.format("%s best  %d:%02d", label, math.floor(seconds / 60), seconds % 60)
				end
			end
			local mine, theirs = data.seat ~= 0 and id == choice, not solo and data.seat ~= 0 and data.active and id == data.partnerVote
			card.outline.Color = if mine and theirs then SAGE elseif mine then Color3.fromRGB(105, 156, 123) elseif theirs then PARTNER else Color3.fromRGB(224, 224, 216)
			card.outline.Thickness = if mine or theirs then 3 else 1
			card.badge.Text = if mine and theirs then "✓ Both selected" elseif mine then "● Your pick" elseif theirs then "● Partner's pick" else ""
			if progress.showTutorial and id == "CozyCat" and not theirs then
				card.badge.Text = if mine then "✓ Starter pick" else "Try this first"
			end
			card.badge.TextColor3 = if theirs and not mine then PARTNER else SAGE
		end
	end
	ready.Activated:Connect(function()
		if not current or current.seat == 0 or current.busy then return end
		if current.mode == "Solo" then
			if not soloChoice or soloRequest then return end
			local request = {}
			soloRequest, soloRequestError = request, nil
			render()
			onAction("soloStart", soloChoice)
			task.delay(5, function()
				if soloRequest ~= request then return end
				soloRequest = nil
				soloRequestError = "The server did not respond. Try Start painting again."
				render()
			end)
		elseif current.yourReady or (current.active and current.yourVote == current.partnerVote) then
			onAction("ready", not current.yourReady)
		end
	end)
	leave.Activated:Connect(function()
		if current and not current.busy then onAction("leave") end
	end)
	api:setProgress(progress)
	return api
end
return Gallery
