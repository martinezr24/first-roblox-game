-- A local, read-only view of server-validated catalog metadata and definitions.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Catalog = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("PuzzleCatalog"))
local Gallery = {}
local MYSTERY = "__DUO_MYSTERY__"
local INK = Color3.fromRGB(70, 68, 78)
local MUTED = Color3.fromRGB(116, 116, 119)
local PAPER = Color3.fromRGB(255, 252, 247)
local SAGE = Color3.fromRGB(92, 146, 115)
local PARTNER = Color3.fromRGB(162, 111, 156)
local function make(class, props, parent)
	local item = Instance.new(class)
	for key, value in pairs(props) do item[key] = value end
	item.Parent = parent
	return item
end
local function corner(parent, radius)
	make("UICorner", { CornerRadius = UDim.new(0, radius) }, parent)
end
local function text(parent, textValue, size, font)
	return make("TextLabel", { Text = textValue, Font = font or Enum.Font.Gotham, TextSize = size, TextColor3 = INK, BackgroundTransparency = 1, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd }, parent)
end
local function button(parent, textValue)
	local result = make("TextButton", { Text = textValue, Font = Enum.Font.GothamBold, TextSize = 13, TextColor3 = INK, BackgroundColor3 = Color3.fromRGB(235, 241, 231), BorderSizePixel = 0, AutoButtonColor = true }, parent)
	corner(result, 9)
	return result
end

-- Draw same-color horizontal runs, merging identical runs vertically. This
-- avoids allocating one UI instance per source pixel on large puzzles.
local function thumbnail(parent, puzzle)
	parent.BackgroundColor3 = puzzle.background
	local palette = {}
	for _, color in ipairs(puzzle.colors) do palette[color.key] = color.color end
	local active, rectangles = {}, {}
	for row = 1, puzzle.height do
		local line, current = puzzle.rows[row], {}
		local col = 1
		while col <= puzzle.width do
			local key = string.sub(line, col, col)
			local first = col
			repeat col += 1 until col > puzzle.width or string.sub(line, col, col) ~= key
			if key ~= "." then
				local runId = key .. ":" .. first .. ":" .. (col - 1)
				local block = active[runId]
				if block then
					block.bottom = row
				else
					block = { key = key, left = first, right = col - 1, top = row, bottom = row }
					table.insert(rectangles, block)
				end
				current[runId] = block
			end
		end
		active = current
	end
	for _, block in ipairs(rectangles) do
		make("Frame", {
			Position = UDim2.fromScale((block.left - 1) / puzzle.width, (block.top - 1) / puzzle.height),
			Size = UDim2.fromScale((block.right - block.left + 1) / puzzle.width, (block.bottom - block.top + 1) / puzzle.height),
			BackgroundColor3 = palette[block.key], BorderSizePixel = 0,
		}, parent)
	end
end

function Gallery.mount(parent, catalog, onAction)
	local root = make("Frame", { Name = "PuzzleGallery", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.95, 0.96), BackgroundColor3 = PAPER, BorderSizePixel = 0 }, parent)
	make("UISizeConstraint", { MaxSize = Vector2.new(850, 720) }, root)
	corner(root, 16)
	local heading = text(root, "Choose your mosaic", 20, Enum.Font.GothamBold)
	heading.Position, heading.Size, heading.TextXAlignment = UDim2.fromOffset(16, 8), UDim2.new(1, -32, 0, 25), Enum.TextXAlignment.Center
	local subtitle = text(root, "What will you create together?", 12)
	subtitle.Position, subtitle.Size, subtitle.TextXAlignment, subtitle.TextColor3 = UDim2.fromOffset(16, 34), UDim2.new(1, -32, 0, 20), Enum.TextXAlignment.Center, MUTED
	local filters = make("Frame", { Position = UDim2.fromOffset(12, 59), Size = UDim2.new(1, -24, 0, 38), BackgroundTransparency = 1 }, root)
	make("UIGridLayout", { CellSize = UDim2.new(0.25, -4, 1, 0), CellPadding = UDim2.fromOffset(4, 0), SortOrder = Enum.SortOrder.LayoutOrder }, filters)
	local list = make("ScrollingFrame", { Name = "Cards", Position = UDim2.fromOffset(12, 104), Size = UDim2.new(1, -24, 1, -222), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 4, CanvasSize = UDim2.new(), ScrollingDirection = Enum.ScrollingDirection.Y }, root)
	local layout = make("UIGridLayout", { CellPadding = UDim2.fromOffset(8, 8), SortOrder = Enum.SortOrder.LayoutOrder, CellSize = UDim2.fromOffset(150, 220) }, list)
	local status = text(root, "Waiting for players...", 12)
	status.Position, status.Size, status.TextWrapped = UDim2.new(0, 16, 1, -111), UDim2.new(1, -32, 0, 46), true
	local ready = button(root, "Ready")
	ready.Position, ready.Size = UDim2.new(0, 12, 1, -56), UDim2.new(0.68, -16, 0, 44)
	local leave = button(root, "Return to plaza")
	leave.Position, leave.Size = UDim2.new(0.68, 0, 1, -56), UDim2.new(0.32, -12, 0, 44)
	leave.TextSize, leave.TextWrapped = 11, true

	local cards, names, filterButtons = {}, { [MYSTERY] = "Mystery puzzle" }, {}
	local current, activeFilter = nil, "All"
	local soloChoice, render
	local function adjustLayout()
		local width = list.AbsoluteSize.X
		if width <= 0 then return end
		local columns = if width >= 620 then 3 elseif width >= 235 then 2 else 1
		local cardWidth = math.floor((width - 6 - (columns - 1) * 8) / columns)
		cardWidth = math.max(cardWidth, 1)
		local previewHeight = math.max(cardWidth - 16, 1)
		layout.CellSize = UDim2.fromOffset(cardWidth, previewHeight + 86)
		for _, card in pairs(cards) do
			card.preview.Size = UDim2.new(1, -16, 0, previewHeight)
			card.name.Position = UDim2.fromOffset(8, previewHeight + 12)
			card.meta.Position = UDim2.fromOffset(8, previewHeight + 32)
			card.badge.Position = UDim2.fromOffset(8, previewHeight + 51)
		end
	end
	local function updateCanvas()
		list.CanvasSize = UDim2.fromOffset(0, layout.AbsoluteContentSize.Y + 8)
	end
	list:GetPropertyChangedSignal("AbsoluteSize"):Connect(adjustLayout)
	layout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(updateCanvas)
	local function applyVisibility()
		for id, card in pairs(cards) do
			local available = id ~= MYSTERY or not current or current.mode ~= "Solo"
			card.button.Visible = available and (activeFilter == "All" or card.difficulty == activeFilter)
		end
	end
	local function setFilter(filter)
		activeFilter = filter
		applyVisibility()
		for key, filterButton in pairs(filterButtons) do filterButton.BackgroundColor3 = if key == filter then Color3.fromRGB(190, 219, 195) else Color3.fromRGB(235, 241, 231) end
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
		cardButton.Name, cardButton.LayoutOrder, cardButton.BackgroundColor3 = "Puzzle_" .. entry.id, order, Color3.fromRGB(248, 249, 244)
		local outline = make("UIStroke", { ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Color = Color3.fromRGB(225, 232, 223), Thickness = 1 }, cardButton)
		local preview = make("Frame", { Name = "Preview", Position = UDim2.fromOffset(8, 8), Size = UDim2.new(1, -16, 0, 100), BackgroundColor3 = Color3.fromRGB(230, 232, 238), BorderSizePixel = 0, ClipsDescendants = true }, cardButton)
		corner(preview, 8)
		if puzzle then
			thumbnail(preview, puzzle)
		else
			local mark = text(preview, "?", 56, Enum.Font.GothamBold)
			mark.Size, mark.TextXAlignment, mark.TextColor3 = UDim2.fromScale(1, 1), Enum.TextXAlignment.Center, Color3.fromRGB(164, 134, 176)
		end
		local name = text(cardButton, entry.name, 14, Enum.Font.GothamBold)
		name.Size = UDim2.new(1, -16, 0, 20)
		local meta = text(cardButton, if puzzle then string.format("%s  •  %d × %d", entry.difficulty, entry.width, entry.height) else "A surprise from all puzzles", 11)
		meta.Size, meta.TextColor3 = UDim2.new(1, -16, 0, 18), MUTED
		local badge = text(cardButton, "", 11, Enum.Font.GothamBold)
		badge.Size = UDim2.new(1, -16, 0, 20)
		cards[entry.id] = { button = cardButton, outline = outline, preview = preview, name = name, meta = meta, badge = badge, difficulty = entry.difficulty }
		names[entry.id] = entry.name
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
	for index, entry in ipairs(catalog) do
		local puzzle = Catalog.get(entry.id)
		if puzzle then addCard(entry, index, puzzle) end
	end
	addCard({ id = MYSTERY, name = "Mystery puzzle", difficulty = "Mystery" }, #catalog + 1, nil)
	local api = { root = root }
	function api:update(data)
		if data.mode == "Solo" and (not current or current.mode ~= "Solo" or current.sessionId ~= data.sessionId
			or current.phase ~= data.phase or data.message) then
			soloChoice = data.yourVote
		end
		current = data
		applyVisibility()
		render()
	end
	function api:hide()
		current = nil
	end
	render = function()
		local data = current
		local solo = data.mode == "Solo"
		heading.Text = if solo then "Solo Studio" else "Choose your mosaic"
		subtitle.Text = if solo then "Pick a puzzle and paint at your own pace." else "What will you create together?"
		leave.Text = if data.phase == "soloMenu" then "Back to island" else "Return to plaza"
		local choice = if solo then soloChoice else data.yourVote
		local you = names[choice] or "—"
		local partner = if data.active then names[data.partnerVote] or "—" else "Waiting for player"
		local matched = data.active and data.yourVote ~= "" and data.yourVote == data.partnerVote
		if solo then
			status.Text = data.message or ("Selected: " .. you)
		elseif data.seat == 0 then
			status.Text = "Watching: two players choose the next mosaic."
		elseif matched then
			status.Text = string.format("MATCHED!  %s\nYou: %s    •    Partner: %s", you, if data.yourReady then "Ready ✓" else "Not ready", if data.partnerReady then "Ready ✓" else "Not ready")
		else
			status.Text = string.format("You: %s  ·  %s\nPartner: %s  ·  %s", you, if data.yourReady then "Ready" else "Not ready", partner, if data.partnerReady then "Ready" else "Not ready")
		end
		status.TextColor3 = if matched then SAGE else INK
		ready.Text = if solo then (if data.busy then "Opening studio…" else "Start painting") elseif data.seat == 0 then "Watching" elseif data.yourReady then "Cancel readiness" elseif not data.active then "Waiting for a partner" elseif not matched then "Choose the same puzzle to play" else "Ready to paint together"
		ready.TextTransparency = if data.seat == 0 or data.busy then 0.5 else 0
		ready.BackgroundColor3 = if matched or solo then Color3.fromRGB(190, 219, 195) else Color3.fromRGB(227, 236, 226)
		for id, card in pairs(cards) do
			local mine, theirs = data.seat ~= 0 and id == choice, not solo and data.seat ~= 0 and data.active and id == data.partnerVote
			card.outline.Color = if mine and theirs then SAGE elseif mine then Color3.fromRGB(105, 156, 123) elseif theirs then PARTNER else Color3.fromRGB(225, 232, 223)
			card.outline.Thickness = if mine or theirs then 3 else 1
			card.badge.Text = if mine and theirs then "✓ Both selected" elseif mine then "● Your pick" elseif theirs then "● Partner's pick" else ""
			card.badge.TextColor3 = if theirs and not mine then PARTNER else SAGE
		end
	end
	ready.Activated:Connect(function()
		if not current or current.seat == 0 or current.busy then return end
		if current.mode == "Solo" then
			if soloChoice then onAction("soloStart", soloChoice) end
		elseif current.yourReady or (current.active and current.yourVote == current.partnerVote) then
			onAction("ready", not current.yourReady)
		end
	end)
	leave.Activated:Connect(function()
		if current and not current.busy then onAction("leave") end
	end)
	adjustLayout()
	setFilter(activeFilter)
	return api
end
return Gallery
