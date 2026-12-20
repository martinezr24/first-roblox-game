local Theme = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("DesignTokens"))
local Catalog = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("PuzzleCatalog"))
local Art = require(script.Parent:WaitForChild("ArtworkUI"))
local make, corner = Art.make, Art.corner
local Museum = {}
local PAPER = Theme.cream
local SAGE = Color3.fromRGB(62, 125, 89)
local MUTED = Theme.muted
local LINE = Color3.fromRGB(224, 226, 218)
local BOLD = Enum.Font.GothamBold

local function box(parent, x, y, width, height, color, radius)
	local frame = make("Frame", {
		Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(width, height),
		BackgroundColor3 = color, BorderSizePixel = 0,
	}, parent)
	if radius then corner(frame, radius) end
	return frame
end

local function label(parent, value, x, y, width, height, size, bold, alignment)
	local item = Art.text(parent, value, size, if bold then BOLD else Enum.Font.Gotham)
	item.Position, item.Size = UDim2.fromOffset(x, y), UDim2.fromOffset(width, height)
	item.TextXAlignment = alignment or Enum.TextXAlignment.Left
	item.TextScaled = true
	make("UITextSizeConstraint", { MaxTextSize = size }, item)
	if not bold then item.TextColor3 = MUTED end
	return item
end

local function picture(parent, id, x, y, size, collected)
	local frame = box(parent, x, y, size, size, Color3.fromRGB(236, 237, 229), 10)
	if collected then
		Art.thumbnail(frame, Catalog.get(id))
	else
		-- A small four-tile placeholder avoids generating art for missing pieces.
		local center = math.floor(size / 2)
		for i = 0, 3 do
			box(frame, center - 11 + i % 2 * 12, center - 11 + math.floor(i / 2) * 12,
				10, 10, Color3.fromRGB(184, 196, 181), 3)
		end
	end
end

local function timeText(seconds)
	if not seconds then return "—" end
	return string.format("%d:%02d", math.floor(seconds / 60), math.floor(seconds % 60))
end

function Museum.open(playerGui, entries, initial, onClose, onAudio)
	local groups = Catalog.collections(entries)
	local progress = initial or { loaded = false, completed = {}, status = "loading" }
	local page, selection, scroll = 1, nil, Vector2.zero
	local gui = make("ScreenGui", { Name = "MosaicMuseum", DisplayOrder = 8, ResetOnSpawn = false,
		ZIndexBehavior=Enum.ZIndexBehavior.Sibling,ScreenInsets=Enum.ScreenInsets.CoreUISafeInsets,ClipToDeviceSafeArea=true }, playerGui)
	local panel = make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.95, 0.96), BackgroundColor3 = PAPER, BorderSizePixel = 0, Active = true,
	}, gui)
	make("UISizeConstraint", { MaxSize = Vector2.new(760, 860) }, panel)
	corner(panel, 18)
	local title = Art.text(panel, "My Mosaic Museum", 32, Theme.title)
	title.Position, title.Size = UDim2.fromOffset(18, 8), UDim2.new(1, if onAudio then -144 else -84, 0, 44)
	title.TextScaled = true
	make("UITextSizeConstraint", { MaxTextSize = 32 }, title)
	local close = Art.button(panel, "×")
	close.Name, close.TextSize = "CloseMuseum", 26
	close.Position, close.Size = UDim2.new(1, -56, 0, 8), UDim2.fromOffset(44, 44)
	if onAudio then
		local audio = Art.button(panel, "Audio")
		audio.Name = "MuseumAudio"
		audio.Position, audio.Size = UDim2.new(1, -118, 0, 8), UDim2.fromOffset(56, 44)
		audio.Activated:Connect(onAudio)
	end
	local body = make("ScrollingFrame", {
		Name = "Exhibits", Position = UDim2.fromOffset(8, 58), Size = UDim2.new(1, -16, 1, -68),
		BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 4,
		ScrollBarImageColor3 = SAGE, CanvasSize = UDim2.new(), ScrollingDirection = Enum.ScrollingDirection.Y,
	}, panel)
	local render
	local function details(group, width)
		local record = progress.completed[selection.id]
		local back = Art.button(body, "‹  " .. group.collection.name)
		back.Name = "BackToCollection"
		back.Size, back.Position = UDim2.fromOffset(width, 44), UDim2.fromOffset(10, 0)
		back.Activated:Connect(function()
			selection = nil
			render(scroll)
		end)
		local wide = width >= 540
		local size = math.min(if wide then math.floor(width * 0.42) else width, 260)
		picture(body, selection.id, if wide then 10 else 10 + math.floor((width - size) / 2), 60, size, record)
		local x = if wide then size + 30 else 10
		local y = if wide then 60 else 76 + size
		local available = width - x + 10
		label(body, selection.name, x, y, available, 34, 26, true)
		label(body, selection.difficulty .. "  ·  " .. selection.width .. " × " .. selection.height,
			x, y + 36, available, 24, 15)
		y += 72
		if record then
			local rows = {
				{ "First completed", os.date("!%b %d, %Y", record.firstCompletedAt) },
				{ "Rounds completed", tostring(record.count) },
				{ "Solo best", timeText(record.bestSeconds.Solo) },
				{ "Classic Duo best", timeText(record.bestSeconds.ClassicDuo) },
			}
			for _, row in ipairs(rows) do
				box(body, x, y, available, 1, LINE)
				label(body, row[1], x, y, available * 0.55, 40, 15)
				label(body, row[2], x + available * 0.55, y, available * 0.45, 40, 15, true, Enum.TextXAlignment.Right)
				y += 40
			end
		else
			local hint = label(body, "Finish this mosaic in Solo Studio or Classic Duo to collect it.", x, y, available, 62, 16)
			hint.TextWrapped = true
			y += 62
		end
		return math.max(y, 60 + size) + 12
	end

	local function overview(group, width)
		local unique, percent, rounds = Art.totals(entries, progress.completed)
		local hint = "Your creativity, collected."
		if progress.status == "retrying" then
			hint = "Save pending · Retrying…"
		elseif progress.status == "saving" then
			hint = "Saving your latest artwork…"
		elseif unique == 0 then
			hint = "Your museum is empty. Finish a mosaic in Solo Studio or Classic Duo to add your first picture."
		end
		local hintHeight = if unique == 0 then 56 else 24
		label(body, hint, 10, 0, width, hintHeight, 15).TextWrapped = true
		local y = hintHeight + 10
		local half = math.floor((width - 12) / 2)
		local function stat(x, color, value, caption)
			local tile = box(body, x, y, half, 82, color, 13)
			label(tile, value, 6, 6, half - 12, 40, 31, true, Enum.TextXAlignment.Center)
			label(tile, caption, 5, 45, half - 10, 28, 15, false, Enum.TextXAlignment.Center)
		end
		stat(10, Theme.mintLight, unique .. "/" .. #entries, "Collected · " .. percent .. "%")
		stat(22 + half, Theme.blush, tostring(rounds), "Rounds completed")
		y += 94
		local inset = if #groups > 1 then 50 else 0
		if #groups > 1 then
			for _, step in ipairs({-1, 1}) do
				local arrow = Art.button(body, if step == -1 then "‹" else "›")
				arrow.TextSize = 25
				arrow.Position = UDim2.fromOffset(if step == -1 then 10 else width - 34, y)
				arrow.Size = UDim2.fromOffset(44, 44)
				arrow.Activated:Connect(function()
					page = (page - 1 + step) % #groups + 1
					render(Vector2.zero)
				end)
			end
		end
		local count, percentage = Art.totals(group.puzzles, progress.completed)
		local rowWidth = width - 2 * inset
		label(body, group.collection.name, 10 + inset, y, rowWidth * 0.65, 44, 18, true)
		label(body, count .. "/" .. #group.puzzles .. " · " .. percentage .. "%", 10 + inset + rowWidth * 0.65, y, rowWidth * 0.35,
			44, 15, false, Enum.TextXAlignment.Right)
		y += 50
		local track = box(body, 10, y, width, 8, LINE, 4)
		box(track, 0, 0, width * count / #group.puzzles, 8, if count==#group.puzzles then Theme.gold else Theme.mint, 4)
		y += 22
		local columns = if width >= 480 then 3 else 2
		local cardWidth = math.floor((width - (columns - 1) * 12) / columns)
		local cardHeight = cardWidth + 48
		for i, entry in ipairs(group.puzzles) do
			local record = progress.completed[entry.id]
			local card = Art.button(body, "")
			card.Name = "Artwork_" .. entry.id
			card.BackgroundColor3 = if record then Theme.paper else Theme.cream
			card.Position = UDim2.fromOffset(10 + (i - 1) % columns * (cardWidth + 12),
				y + math.floor((i - 1) / columns) * (cardHeight + 12))
			card.Size = UDim2.fromOffset(cardWidth, cardHeight)
			make("UIStroke", { ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Color = LINE, Thickness = 1 }, card)
			picture(card, entry.id, 10, 10, cardWidth - 20, record)
			label(card, entry.name, 10, cardWidth - 6, cardWidth - 20, 24, 17, true)
			local badge = label(card, if record then "✓ Collected" else "Not collected",
				10, cardWidth + 17, cardWidth - 20, 24, 14)
			if record then badge.TextColor3 = SAGE end
			card.Activated:Connect(function()
				scroll = body.CanvasPosition
				selection = entry
				render(Vector2.zero)
			end)
		end
		return y + math.ceil(#group.puzzles / columns) * (cardHeight + 12)
	end

	render = function(position)
		local width = math.floor(body.AbsoluteSize.X) - 20
		if width <= 0 then return end
		body:ClearAllChildren()
		local height
		if not progress.loaded then
			local message = if progress.status == "retrying" then "Your artwork is unavailable. Retrying…" else "Loading your artwork…"
			label(body, message, 10, 20, width, 60, 16)
			height = 90
		elseif selection then
			height = details(groups[page], width)
		else
			height = overview(groups[page], width)
		end
		body.CanvasSize = UDim2.fromOffset(0, height)
		body.CanvasPosition = position
	end
	body:GetPropertyChangedSignal("AbsoluteSize"):Connect(function() render(body.CanvasPosition) end)
	close.Activated:Connect(onClose)
	render(Vector2.zero)
	Theme.enter(panel)
	local api = {}
	function api:close()
		gui:Destroy()
	end
	function api:setProgress(data)
		progress = data
		render(body.CanvasPosition)
	end
	return api
end

return Museum
