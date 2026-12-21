local Theme = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("DesignTokens"))
-- A local, read-only view of server-validated catalog metadata and definitions.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Catalog = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("PuzzleCatalog"))
local Gallery = {}
local MYSTERY = "__DUO_MYSTERY__"
local INK = Theme.ink
local MUTED = Theme.muted
local PAPER = Theme.cream
local SAGE = Color3.fromRGB(61, 122, 87)
local TAB_COLORS = { Theme.mintLight, Theme.blush, Theme.goldLight, Theme.lavender }
local PARTNER = Color3.fromRGB(162, 111, 156)
local Art = require(script.Parent:WaitForChild("ArtworkUI"))
local make, corner, text, button = Art.make, Art.corner, Art.text, Art.button

function Gallery.mount(parent, catalog, onAction)
	local root = make("Frame", { Name = "PuzzleGallery", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.95, 0.96), BackgroundColor3 = PAPER, BorderSizePixel = 0, ClipsDescendants = true }, parent)
	make("UISizeConstraint", { MaxSize = Vector2.new(760, 820) }, root)
	corner(root, 16)
	local groups = Catalog.collections(catalog)
	local mysteryPage = #groups + 1
	local page = 0
	local heading = text(root, "Puzzle Collections", 32, Theme.title)
	heading.TextScaled = true
	make("UITextSizeConstraint", { MaxTextSize = 32 }, heading)
	local subtitle = text(root, "", 15)
	subtitle.TextColor3 = MUTED
	subtitle.TextScaled = true
	make("UITextSizeConstraint", { MaxTextSize = 15 }, subtitle)
	local back = button(root, "‹")
	back.Name, back.TextSize = "BackToCollections", 26
	local leave = button(root, "×")
	leave.Name, leave.TextSize = "BackToIsland", 26
	local function screen(name)
		return make("Frame", { Name = name, Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, root)
	end
	local collectionsScreen = screen("CollectionSelection")
	local puzzlesScreen = screen("PuzzleSelection")
	-- Headers and navigation sit above both screens.
	for _, control in ipairs({ heading, subtitle, back, leave }) do control.ZIndex = 2 end
	local function scrollingGrid(parent, name)
		local list = make("ScrollingFrame", {
			Name = name, BackgroundTransparency = 1, BorderSizePixel = 0,
			ScrollBarThickness = 4, ScrollBarImageColor3 = SAGE,
			CanvasSize = UDim2.new(), ScrollingDirection = Enum.ScrollingDirection.Y,
		}, parent)
		make("UIPadding", { PaddingTop = UDim.new(0, 4), PaddingLeft = UDim.new(0, 4) }, list)
		local layout = make("UIGridLayout", { CellPadding = UDim2.fromOffset(8, 8), SortOrder = Enum.SortOrder.LayoutOrder, CellSize = UDim2.fromOffset(150, 220) }, list)
		return list, layout
	end
	local collections, collectionLayout = scrollingGrid(collectionsScreen, "Collections")
	local collectionCards = {}
	local collectionScroll = Vector2.zero
	local progress = { status = "loading", loaded = false, completed = {} }
	local function collectionCard(index, name, puzzle)
		local card = button(collections, "")
		card.Name = if index ~= mysteryPage then "Collection_" .. groups[index].collection.id else "MysteryCollection"
		card.LayoutOrder = index
		card.BackgroundColor3 = TAB_COLORS[(index - 1) % #TAB_COLORS + 1]
		local outline=make("UIStroke", { ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Color = Theme.line, Thickness = 1 }, card)
		local preview = make("Frame", { Name = "CollectionPreview", BackgroundColor3 = PAPER, BorderSizePixel = 0, ClipsDescendants = true }, card)
		corner(preview, 8)
		if puzzle then
			Art.thumbnail(preview, puzzle)
		else
			local mark = text(preview, "?", 44, Enum.Font.GothamBold)
			mark.Size, mark.TextXAlignment, mark.TextColor3 = UDim2.fromScale(1, 1), Enum.TextXAlignment.Center, Color3.fromRGB(164, 134, 176)
		end
		local title = text(card, name, 18, Theme.title)
		local detail = text(card, "", 14)
		detail.TextColor3 = MUTED
		for _, label in ipairs({ title, detail }) do
			label.TextXAlignment, label.TextScaled = Enum.TextXAlignment.Center, true
			make("UITextSizeConstraint", { MaxTextSize = label.TextSize }, label)
		end
		local track = make("Frame", { BackgroundColor3 = PAPER, BorderSizePixel = 0 }, card)
		corner(track, 3)
		local fill = make("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = SAGE, BorderSizePixel = 0 }, track)
		corner(fill, 3)
		track.Visible = index ~= mysteryPage
		local marker=text(card,"Friend's pick",11,Theme.bold)
		marker.Name="FriendCollectionMarker"
		marker.Position,marker.Size=UDim2.new(1,-88,0,5),UDim2.fromOffset(83,21)
		marker.BackgroundColor3,marker.BackgroundTransparency=Theme.blush,0
		marker.TextXAlignment,marker.TextScaled=Enum.TextXAlignment.Center,true
		make("UITextSizeConstraint",{MaxTextSize=11},marker)
		corner(marker,7)
		marker.Visible=false
		collectionCards[index] = { button = card, preview = preview, title = title, detail = detail, track = track, fill = fill, outline=outline,marker=marker }
	end
	for index, group in ipairs(groups) do
		collectionCard(index, group.collection.name, Catalog.get(group.puzzles[1].id))
	end
	collectionCard(mysteryPage, "Mystery puzzle", nil)
	collectionCards[mysteryPage].detail.Text = "A surprise from all puzzles"
	collectionCards[mysteryPage].button.Visible = false

	local filters = make("Frame", { BackgroundTransparency = 1 }, puzzlesScreen)
	make("UIGridLayout", { CellSize = UDim2.new(0.25, -4, 1, 0), CellPadding = UDim2.fromOffset(4, 0), SortOrder = Enum.SortOrder.LayoutOrder }, filters)
	local list, layout = scrollingGrid(puzzlesScreen, "Cards")
	local empty = text(puzzlesScreen, "No puzzles at this difficulty. Try All.", 13)
	empty.TextXAlignment, empty.TextWrapped = Enum.TextXAlignment.Center, true
	local status = text(puzzlesScreen, "", 14, Enum.Font.GothamMedium)
	status.TextWrapped, status.TextXAlignment, status.TextScaled = true, Enum.TextXAlignment.Center, true
	make("UITextSizeConstraint", { MaxTextSize = 14 }, status)
	local ready = button(puzzlesScreen, "Ready")
	ready.TextSize, ready.TextWrapped = 18, true
	local cards, names, filterButtons = {}, { [MYSTERY] = "Mystery puzzle" }, {}
	local pageById = { [MYSTERY] = mysteryPage }
	for index, group in ipairs(groups) do
		for _, entry in ipairs(group.puzzles) do
			names[entry.id] = entry.name
			pageById[entry.id] = index
		end
	end
	local current, activeFilter = nil, "All"
	local soloChoice, render
	local soloRequest, soloRequestError
	-- The two picks remain visible across collections and difficulty filters.
	-- Their thumbnails and actions use the same server-authoritative votes.
	local duoStrip=make("Frame",{Name="DuoPicks",BackgroundTransparency=1,Visible=false,ZIndex=2},root)
	local function pickCard(name,tint)
		local control=button(duoStrip,"")
		control.Name,control.BackgroundColor3=name,tint
		local thumb=make("Frame",{BackgroundColor3=Theme.paper,BorderSizePixel=0,ClipsDescendants=true},control)
		corner(thumb,7)
		local artwork=make("Frame",{Size=UDim2.fromScale(1,1),BackgroundColor3=Theme.paper,BorderSizePixel=0},thumb)
		local who=text(control,"",12,Theme.bold)
		local choice=text(control,"",16,Theme.title)
		local hint=text(control,"",12,Theme.bold)
		for _,label in ipairs({who,choice,hint}) do
			label.TextScaled=true
			make("UITextSizeConstraint",{MaxTextSize=label.TextSize},label)
		end
		hint.TextColor3=Theme.purple
		return {button=control,thumb=thumb,artwork=artwork,who=who,choice=choice,hint=hint}
	end
	local yourPick=pickCard("YourPuzzlePick",Theme.lavender)
	local friendPick=pickCard("FriendPuzzlePick",Theme.blush)
	local function duoActive()
		return current and current.mode=="ClassicDuo" and current.active
	end
	local function accessible(id)
		local definition=Catalog.get(id)
		local owned=progress.economy and progress.economy.owned
		return id==MYSTERY or (definition and (not definition.unlockItem
			or (current.accessible and current.accessible[id]) or (owned and owned[definition.unlockItem])))
	end
	local function updatePick(card,id,who,ready,hint)
		card.who.Text=if ready then "✓ "..who else who
		card.choice.Text=names[id] or "Choose a picture"
		card.hint.Text=hint
		if card.id==id then return end
		card.id=id
		card.artwork:ClearAllChildren()
		local puzzle=Catalog.get(id)
		if puzzle then
			Art.thumbnail(card.artwork,puzzle)
		else
			card.artwork.BackgroundColor3=Theme.paper
			local mark=text(card.artwork,"?",22,Theme.title)
			mark.Size,mark.TextXAlignment=UDim2.fromScale(1,1),Enum.TextXAlignment.Center
		end
	end
	local puzzleColumns, puzzleCardHeight = 1, 200
	local visiblePuzzles = 0
	local function updateCanvas()
		list.CanvasSize = UDim2.fromOffset(0, math.ceil(visiblePuzzles / puzzleColumns) * (puzzleCardHeight + 8) + 4)
	end
	local function adjustLayout()
		local width, height = root.AbsoluteSize.X, root.AbsoluteSize.Y
		if width <= 0 or height <= 0 then return end
		local compact = height < 420
		local landscape = compact and width >= 480
		local shortLandscape = landscape and height < 265
		local pad = if compact or width < 500 then 10 else 18
		local content = width - 2 * pad
		local overview = page == 0
		local headerHeight = if compact then 50 else (if overview and not subtitle.Visible then 62 else 72)
		local headerY = if compact then 4 else 8
		local backWidth = if width >= 650 then 106 else 44
		back.Text, back.TextSize = if backWidth > 44 then "‹ Collections" else "‹", if backWidth > 44 then 14 else 26
		back.Position, back.Size = UDim2.fromOffset(pad, headerY), UDim2.fromOffset(backWidth, 44)
		leave.Position, leave.Size = UDim2.new(1, -pad - 44, 0, headerY), UDim2.fromOffset(44, 44)
		local titleInset = if overview then 0 else backWidth + 8
		heading.Position = UDim2.fromOffset(pad + titleInset, headerY)
		heading.Size = UDim2.fromOffset(content - titleInset - 52, if overview and not subtitle.Visible then 44 elseif compact then 26 else 34)
		subtitle.Position = UDim2.fromOffset(pad + titleInset, if compact then 30 else 42)
		subtitle.Size = UDim2.fromOffset(content - titleInset - 52, if compact then 20 else 24)
		local duo=duoActive()
		local docked=duo and landscape and not overview
		local actionHeight=if compact then 44 else 52
		local actionWidth=math.min(220,math.floor(content*(if duo then .34 else .42)))
		local pickHeight=if docked then actionHeight elseif compact then 48 else 64
		local pickWidth=if docked then content-actionWidth-10 else content
		duoStrip.Visible=duo==true
		if duo then
			duoStrip.Position=if docked then UDim2.new(0,pad,1,-actionHeight-pad) else UDim2.fromOffset(pad,headerHeight)
			duoStrip.Size=UDim2.fromOffset(pickWidth,pickHeight)
			local thumbSize=math.min(pickHeight-8,if pickWidth<325 then 38 else 48)
			for index,pick in ipairs({yourPick,friendPick}) do
				pick.button.Position=UDim2.new((index-1)/2,if index==1 then 0 else 3,0,0)
				pick.button.Size=UDim2.new(.5,-3,1,0)
				pick.thumb.Position,pick.thumb.Size=UDim2.new(0,5,.5,-thumbSize/2),UDim2.fromOffset(thumbSize,thumbSize)
				local inset=thumbSize+10
				pick.who.Position,pick.who.Size=UDim2.fromOffset(inset,2),UDim2.new(1,-inset-4,0,if compact then 12 else 17)
				pick.choice.Position,pick.choice.Size=UDim2.fromOffset(inset,if compact then 14 else 19),UDim2.new(1,-inset-4,0,if compact then 16 else 23)
				pick.hint.Position,pick.hint.Size=UDim2.new(0,inset,1,if compact then -15 else -20),UDim2.new(1,-inset-4,0,if compact then 14 else 18)
			end
			if not docked then headerHeight+=pickHeight+5 end
		end
		collections.Position, collections.Size = UDim2.fromOffset(pad, headerHeight), UDim2.new(1, -2 * pad, 1, -headerHeight - pad)
		local collectionColumns = if content >= 700 then 4 elseif content >= 510 then 3 elseif content >= 280 then 2 else 1
		local collectionWidth = math.floor((content - 12 - (collectionColumns - 1) * 8) / collectionColumns)
		local collectionPreview = math.min(collectionWidth - 20, if landscape then 80 else 136)
		local collectionHeight = collectionPreview + 76
		collectionLayout.FillDirectionMaxCells = collectionColumns
		collectionLayout.CellSize = UDim2.fromOffset(collectionWidth, collectionHeight)
		local count = #groups + (if current and current.mode ~= "Solo" then 1 else 0)
		collections.CanvasSize = UDim2.fromOffset(0, math.ceil(count / collectionColumns) * (collectionHeight + 8) + 4)
		for _, card in ipairs(collectionCards) do
			card.preview.Position, card.preview.Size = UDim2.fromOffset(math.floor((collectionWidth - collectionPreview) / 2), 8), UDim2.fromOffset(collectionPreview, collectionPreview)
			card.title.Position, card.title.Size = UDim2.fromOffset(8, collectionPreview + 11), UDim2.new(1, -16, 0, 24)
			card.detail.Position, card.detail.Size = UDim2.fromOffset(8, collectionPreview + 37), UDim2.new(1, -16, 0, 20)
			card.track.Position, card.track.Size = UDim2.fromOffset(10, collectionPreview + 62), UDim2.new(1, -20, 0, 6)
		end
		if overview then return end

		local filterHeight = if compact then 36 else 42
		filters.Position, filters.Size = UDim2.fromOffset(pad, headerHeight), UDim2.fromOffset(content, filterHeight)
		local listTop = headerHeight + (if page == mysteryPage then 0 else filterHeight + 6)
		local statusHeight = if current and (current.mode == "Solo" or duo) then 28 else 42
		local footer = actionHeight + pad + (if landscape then 0 else statusHeight + 4)
		list.Position, list.Size = UDim2.fromOffset(pad, listTop), UDim2.new(1, -2 * pad, 1, -listTop - footer - 4)
		empty.Position, empty.Size = list.Position, list.Size
		status.Position, status.Size = UDim2.new(0, pad, 1, -footer), UDim2.fromOffset(content, statusHeight)
		status.Visible=not docked
		ready.Position, ready.Size = UDim2.new(0, pad, 1, -actionHeight - pad), UDim2.fromOffset(content, actionHeight)
		ready.TextSize = if compact or width < 500 then 15 else 18
		if landscape then
			status.Size = UDim2.fromOffset(content - actionWidth - 10, actionHeight)
			ready.Position, ready.Size = UDim2.new(1, -pad - actionWidth, 1, -actionHeight - pad), UDim2.fromOffset(actionWidth, actionHeight)
		end
		puzzleColumns = if landscape then (if content >= 690 then 3 else 2) elseif content >= 486 then 3 elseif content >= 240 then 2 else 1
		local cardWidth = math.floor((content - 12 - (puzzleColumns - 1) * 8) / puzzleColumns)
		local previewSize = if landscape then math.min(if shortLandscape then 64 else 78, math.floor(cardWidth * 0.34)) else math.min(cardWidth - 20, 180)
		puzzleCardHeight = if shortLandscape then 78 elseif landscape then 98 else previewSize + 128
		layout.FillDirectionMaxCells = puzzleColumns
		layout.CellSize = UDim2.fromOffset(cardWidth, puzzleCardHeight)
		for _, card in pairs(cards) do
			card.preview.Size = UDim2.fromOffset(previewSize, previewSize)
			local x = if landscape then previewSize + 12 else 10
			card.preview.Position = if landscape then UDim2.fromOffset(6, math.floor((puzzleCardHeight - previewSize) / 2)) else UDim2.fromOffset(math.floor((cardWidth - previewSize) / 2), 10)
			local nameY = if landscape then 4 else previewSize + 16
			local offsets = if shortLandscape then {0, 15, 29, 43, 57} elseif landscape then {0, 20, 37, 54, 71} else {0, 24, 45, 65, 86}
			local sizes = if shortLandscape then {15, 14, 14, 14, 14} elseif landscape then {18, 16, 16, 16, 16} else {22, 20, 20, 20, 20}
			for index, label in ipairs({ card.name, card.meta, card.collected, card.best, card.badge }) do
				label.Position = UDim2.fromOffset(x, nameY + offsets[index])
				label.Size = UDim2.fromOffset(cardWidth - x - 8, sizes[index])
				label.TextSize = if index == 1 then (if shortLandscape then 13 elseif landscape or cardWidth < 180 then 14 else 18) else (if landscape or cardWidth < 180 then 11 else 14)
			end
		end
		updateCanvas()
	end
	root:GetPropertyChangedSignal("AbsoluteSize"):Connect(adjustLayout)
	local function setFilter(filter)
		activeFilter = filter
		visiblePuzzles = 0
		for _, card in pairs(cards) do
			card.button.Visible = filter == "All" or card.difficulty == filter
			if card.button.Visible then visiblePuzzles += 1 end
		end
		empty.Visible = visiblePuzzles == 0
		for key, filterButton in pairs(filterButtons) do
			filterButton.BackgroundColor3 = if key == filter then Theme.purple else Theme.lavender
			filterButton.TextColor3 = if key == filter then Theme.paper else Theme.ink
		end
		list.CanvasPosition = Vector2.zero
		updateCanvas()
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
		local name = text(cardButton, entry.name, 14, Theme.title)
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
			if not current or current.seat == 0 or current.busy or soloRequest then return end
			if current.mode == "Solo" then
				if puzzle then
					soloChoice, soloRequestError = entry.id, nil
					render()
				end
			else
				onAction("vote", entry.id)
			end
		end)
	end
	local function clearCards()
		for _, card in pairs(cards) do card.button:Destroy() end
		table.clear(cards)
	end
	local function progressCaption(group)
		if not progress.loaded then
			return if progress.status == "retrying" then "Progress unavailable · Retrying…" else "Loading progress…", 0
		end
		local completed, percent = Art.totals(group.puzzles, progress.completed)
		local caption = string.format("%d/%d collected · %d%%", completed, #group.puzzles, percent)
		if progress.status == "saving" then caption ..= " · Saving…" end
		if progress.status == "retrying" then caption ..= " · Retrying…" end
		return caption, completed / #group.puzzles
	end
	local function updateHeader()
		local overview = page == 0
		collectionsScreen.Visible, puzzlesScreen.Visible = overview, not overview
		back.Visible, subtitle.Visible = not overview, not overview
		filters.Visible = page ~= mysteryPage
		if overview then
			heading.Text = "Puzzle Collections"
			if duoActive() then
				subtitle.Text = "Tap a collection or your friend's picture."
			elseif progress.showTutorial then
				subtitle.Text = "Try Cozy Cat for your first mosaic."
			else
				subtitle.Text = ""
			end
			subtitle.Visible = subtitle.Text ~= ""
		elseif page == mysteryPage then
			heading.Text, subtitle.Text = "Mystery puzzle", "A surprise from all puzzles"
		else
			local group = groups[page]
			heading.Text = group.collection.name
			subtitle.Text = progressCaption(group)
		end
	end
	local function showCollections(resetScroll)
		clearCards()
		soloRequestError = nil
		page = 0
		if resetScroll then collectionScroll = Vector2.zero end
		updateHeader()
		adjustLayout()
		collections.CanvasPosition = collectionScroll
	end
	local function showPage(index)
		collectionScroll = collections.CanvasPosition
		clearCards()
		page = index
		if index == mysteryPage then
			addCard({ id = MYSTERY, name = names[MYSTERY], difficulty = "Mystery" }, 1, nil)
		else
			for order, entry in ipairs(groups[index].puzzles) do
				addCard(entry, order, Catalog.get(entry.id))
			end
		end
		updateHeader()
		adjustLayout()
		setFilter("All")
		render()
	end
	local function openPick(id,match)
		if not current or not duoActive() or current.seat==0 or current.busy then return end
		local index=pageById[id]
		if not index then return end
		if page~=index then showPage(index) else setFilter("All") end
		local card=cards[id]
		if card then
			local sessionId=current.sessionId
			task.defer(function()
				if not current or current.sessionId~=sessionId or page~=index or cards[id]~=card then return end
				local row=math.floor((card.button.LayoutOrder-1)/puzzleColumns)
				local maximum=math.max(0,list.CanvasSize.Y.Offset-list.AbsoluteSize.Y)
				list.CanvasPosition=Vector2.new(0,math.min(maximum,row*(puzzleCardHeight+8)))
			end)
		end
		-- Navigation has no effect on readiness. Matching casts the same
		-- validated vote as tapping that puzzle, then both players confirm.
		if match and id~=current.yourVote and accessible(id) then onAction("vote",id) end
	end
	yourPick.button.Activated:Connect(function()
		if current then openPick(current.yourVote,false) end
	end)
	friendPick.button.Activated:Connect(function()
		if current then openPick(current.partnerVote,true) end
	end)
	for index, card in ipairs(collectionCards) do
		card.button.Activated:Connect(function()
			if not current or current.busy or soloRequest or page ~= 0 then return end
			if index == mysteryPage and current.mode == "Solo" then return end
			showPage(index)
			if index == mysteryPage and current.seat ~= 0 then onAction("vote", MYSTERY) end
		end)
	end
	back.Activated:Connect(function()
		if current and not current.busy and not soloRequest then showCollections(false) end
	end)

	local api = { root = root }
	function api:setProgress(data)
		progress = data
		for index, group in ipairs(groups) do
			local caption, fraction = progressCaption(group)
			local card = collectionCards[index]
			card.detail.Text = caption
			card.fill.Size = UDim2.fromScale(fraction, 1)
			card.fill.BackgroundColor3=if fraction==1 then Theme.gold else Theme.mint
		end
		updateHeader()
		if page == 0 then adjustLayout() end
		if current then render() end
	end

	function api:update(data)
		local opening = not current or current.mode ~= data.mode or current.sessionId ~= data.sessionId
			or current.phase ~= data.phase
		local wasDuo=duoActive()==true
		if opening or data.busy or data.message then soloRequest, soloRequestError = nil, nil end
		if data.mode == "Solo" and (opening or data.message) then soloChoice = data.yourVote end
		current = data
		collectionCards[mysteryPage].button.Visible = data.mode ~= "Solo"
		if opening then showCollections(true) elseif page == 0 then
			local wasVisible = subtitle.Visible
			updateHeader()
			if subtitle.Visible ~= wasVisible then adjustLayout() end
		end
		if wasDuo~=(duoActive()==true) then adjustLayout() end
		render()
	end
	function api:hide()
		current = nil
		soloRequest, soloRequestError = nil, nil
	end
	render = function()
		local data = current
		if not data then return end
		local duo=duoActive()
		local partnerName=if data.partnerName and data.partnerName~="" then data.partnerName else "Your friend"
		if duo then
			updatePick(yourPick,data.yourVote,"You",data.yourReady,if data.yourReady then "Ready ✓" else "View pick →")
			local different=data.partnerVote~=data.yourVote
			updatePick(friendPick,data.partnerVote,partnerName,data.partnerReady,
				if different and accessible(data.partnerVote) then "Match pick →" elseif data.partnerReady then "Ready ✓"
				elseif data.yourReady then "Not ready yet" else "View pick →")
			yourPick.button.BackgroundColor3=if data.yourReady then Theme.mintLight else Theme.lavender
			friendPick.button.BackgroundColor3=if data.partnerReady then Theme.mintLight else Theme.blush
		end
		for index,card in ipairs(collectionCards) do
			local picked=duo and pageById[data.partnerVote]==index
			card.marker.Visible=picked==true
			card.outline.Color=if picked then PARTNER else Theme.line
			card.outline.Thickness=if picked then 3 else 1
		end
		if page == 0 then return end
		local solo = data.mode == "Solo"
		local openingStudio = solo and (data.busy or soloRequest ~= nil)
		local choice = if solo then soloChoice else data.yourVote
		local function selectionName(id)
			local index = pageById[id]
			if index and index ~= page and index ~= mysteryPage then
				return names[id] .. " (" .. groups[index].collection.name .. ")"
			end
			return names[id] or "—"
		end
		local you = selectionName(choice)
		local selectedHere = pageById[choice] == page
		local locked = Catalog.get(choice)~=nil and not accessible(choice)
		local matched = data.active and data.yourVote ~= "" and data.yourVote == data.partnerVote
		if solo then
			status.Text = if openingStudio then "Opening your studio…" else soloRequestError or data.message or (if selectedHere then "Selected: " .. you else "Choose a puzzle in this collection")
		elseif data.seat == 0 then
			status.Text = "Watching: two players choose the next mosaic."
		elseif matched then
			status.Text = if locked then "This picture needs unlocking." elseif data.yourReady then "Waiting for "..partnerName.." to get ready." else "Same picture! Tap Ready when you want to paint."
		else
			status.Text = if data.active then "Choose the same picture together." else "Waiting for a friend…"
		end
		status.TextColor3 = if matched then SAGE else INK
		ready.Text = if solo then (if locked then "Unlock at Artist’s Pavilion" elseif openingStudio then "Opening studio…" else "Start painting")
			elseif data.seat == 0 then "Watching" elseif data.yourReady then "Cancel ready" elseif not data.active then "Waiting for a friend"
			elseif not matched then (if accessible(data.partnerVote) then "Match their pick" else "See their pick")
			elseif locked then "Unlock at Artist’s Pavilion" else "I'm ready!"
		ready.TextTransparency = if data.seat == 0 or openingStudio or (solo and not selectedHere) then 0.5 else 0
		local primary=if solo then selectedHere and not locked else data.active and data.seat~=0 and (not matched or not locked or data.yourReady)
		ready.BackgroundColor3 = if primary then Theme.purple else Theme.lavender
		ready.TextColor3 = if primary then Theme.paper else Theme.ink
		for id, card in pairs(cards) do
			if id ~= MYSTERY then
				local record = progress.completed[id]
				local lockedCard = not accessible(id)
				card.collected.Text = if record then "✓ Collected" elseif lockedCard then "Unlock in shop" elseif progress.status == "ready" then "Not collected" else ""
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
			card.outline.Color = if mine and theirs then SAGE elseif mine then Theme.purple elseif theirs then PARTNER else Theme.line
			card.button.BackgroundColor3=if mine and theirs then Theme.mintLight elseif mine then Theme.lavender elseif theirs then Theme.blush else Theme.paper
			card.outline.Thickness = if mine or theirs then 3 else 1
			card.badge.Text = if mine and theirs then "✓ Both selected" elseif mine then "● Your pick" elseif theirs then "● Friend's pick" else ""
			if progress.showTutorial and id == "CozyCat" and not theirs then
				card.badge.Text = if mine then "✓ Starter pick" else "Try this first"
			end
			card.badge.TextColor3 = if theirs and not mine then PARTNER else SAGE
		end
	end
	ready.Activated:Connect(function()
		if not current or current.seat == 0 or current.busy or page == 0 then return end
		if current.mode == "Solo" then
			if not soloChoice or soloRequest or pageById[soloChoice] ~= page then return end
			local item = Catalog.get(soloChoice).unlockItem
			if item and not (progress.economy and progress.economy.owned[item]) then return end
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
			if not current.yourReady and not accessible(current.yourVote) then return end
			onAction("ready", not current.yourReady)
		elseif current.active then
			openPick(current.partnerVote,true)
		end
	end)
	leave.Activated:Connect(function()
		if current and not current.busy then onAction("leave") end
	end)
	api:setProgress(progress)
	return api
end
return Gallery
