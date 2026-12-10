local PuzzleUI = {}
local INK = Color3.fromRGB(70, 68, 78)
local MUTED = Color3.fromRGB(120, 119, 124)
local PAPER = Color3.fromRGB(255, 252, 247)
local EMPTY = Color3.fromRGB(250, 247, 243)

local function make(className, properties, parent)
	local object = Instance.new(className)
	for key, value in pairs(properties) do
		object[key] = value
	end
	object.Parent = parent
	return object
end

local function corner(parent, radius)
	make("UICorner", { CornerRadius = UDim.new(0, radius) }, parent)
end

local function label(parent, text, height, size, color, order)
	return make("TextLabel", {
		BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, height),
		Text = text, Font = Enum.Font.Gotham, TextSize = size,
		TextColor3 = color, TextWrapped = true, LayoutOrder = order,
	}, parent)
end

function PuzzleUI.mount(playerGui, puzzle, state)
	local gui = make("ScreenGui", {
		Name = "DuoMosaic", ResetOnSpawn = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	}, playerGui)
	local backdrop = make("Frame", {
		Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(237, 242, 231), BorderSizePixel = 0,
	}, gui)
	local scroll = make("ScrollingFrame", {
		Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0,
		ScrollBarThickness = 4, ScrollBarImageColor3 = Color3.fromRGB(183, 197, 183),
		AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(),
	}, backdrop)
	local content = make("Frame", {
		Size = UDim2.new(1, -28, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
		Position = UDim2.new(0.5, 0, 0, 0), AnchorPoint = Vector2.new(0.5, 0), BackgroundTransparency = 1,
	}, scroll)
	make("UISizeConstraint", { MaxSize = Vector2.new(480, 100000) }, content)
	make("UIPadding", { PaddingTop = UDim.new(0, 18), PaddingBottom = UDim.new(0, 24) }, content)
	make("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 10), HorizontalAlignment = Enum.HorizontalAlignment.Center }, content)

	local title = label(content, "DUO MOSAIC", 28, 22, INK, 1)
	title.Font = Enum.Font.GothamBold
	label(content, puzzle.name .. "  •  a little moment of color", 20, 13, MUTED, 2)

	local card = make("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = PAPER, BorderSizePixel = 0, LayoutOrder = 3 }, content)
	corner(card, 18)
	make("UIPadding", { PaddingTop = UDim.new(0, 14), PaddingBottom = UDim.new(0, 14), PaddingLeft = UDim.new(0, 14), PaddingRight = UDim.new(0, 14) }, card)
	make("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 10) }, card)
	local progress = label(card, "", 20, 14, INK, 1)
	progress.Font = Enum.Font.GothamBold
	progress.TextXAlignment = Enum.TextXAlignment.Left

	local board = make("Frame", { Size = UDim2.new(1, 0, 0, 0), BackgroundColor3 = Color3.fromRGB(216, 226, 217), BorderSizePixel = 0, LayoutOrder = 2, ClipsDescendants = true }, card)
	corner(board, 8)
	-- UIListLayout reserves space using Size, so an aspect constraint on a
	-- zero-height child can leave the board collapsed. Set its height explicitly.
	local function resizeBoard()
		local width = math.max(0, card.AbsoluteSize.X - 28) -- card's horizontal padding
		board.Size = UDim2.new(1, 0, 0, width)
	end
	card:GetPropertyChangedSignal("AbsoluteSize"):Connect(resizeBoard)
	resizeBoard()
	make("UIGridLayout", { CellSize = UDim2.fromScale(1 / puzzle.size, 1 / puzzle.size), CellPadding = UDim2.fromOffset(0, 0), SortOrder = Enum.SortOrder.LayoutOrder }, board)

	local status = label(card, "", 34, 13, MUTED, 3)
	local palette = make("Frame", { Size = UDim2.new(1, 0, 0, 55), BackgroundTransparency = 1, LayoutOrder = 4 }, card)
	make("UIGridLayout", { CellSize = UDim2.new(1 / #puzzle.colors, -5, 1, 0), CellPadding = UDim2.fromOffset(5, 0), SortOrder = Enum.SortOrder.LayoutOrder }, palette)
	local restart = make("TextButton", { Size = UDim2.new(1, 0, 0, 42), BackgroundColor3 = Color3.fromRGB(230, 237, 226), BorderSizePixel = 0, Text = "Start over", Font = Enum.Font.GothamBold, TextSize = 14, TextColor3 = INK, LayoutOrder = 5, AutoButtonColor = true }, card)
	corner(restart, 10)
	label(content, "Pick a color, then tap its matching numbers.", 24, 12, MUTED, 4)

	local colors = {}
	local tiles = {}
	local buttons = {}
	local flashVersions = {}
	for _, entry in ipairs(puzzle.colors) do
		colors[entry.key] = entry
	end

	local function refreshPalette()
		for key, button in pairs(buttons) do
			button.stroke.Color = if key == state.selected then INK else PAPER
			button.stroke.Thickness = if key == state.selected then 3 else 1
		end
	end
	local function refreshProgress()
		progress.Text = string.format("YOUR MOSAIC    %d / %d", state.completed, state.total)
		if state:isComplete() then
			status.Text = "Beautiful work! Your axolotl is complete."
			status.TextColor3 = Color3.fromRGB(91, 132, 100)
		else
			status.Text = "Choose a color and fill the matching numbers."
			status.TextColor3 = MUTED
		end
	end
	local function refreshTile(index)
		local tile = tiles[index]
		flashVersions[index] = (flashVersions[index] or 0) + 1
		local filled = tile.key == "." or state.painted[index]
		tile.button.BackgroundColor3 = if tile.key == "." then puzzle.background elseif filled then colors[tile.key].color else EMPTY
		tile.button.Text = if filled then "" else tile.key
	end

	for row = 1, puzzle.size do
		for column = 1, puzzle.size do
			local index = (row - 1) * puzzle.size + column
			local key = string.sub(puzzle.rows[row], column, column)
			local tile = make("TextButton", {
				Name = string.format("Tile_%02d_%02d", row, column), LayoutOrder = index,
				BorderSizePixel = 1, BorderColor3 = Color3.fromRGB(228, 231, 223),
				Font = Enum.Font.GothamBold, TextScaled = true, TextColor3 = Color3.fromRGB(126, 119, 123),
				AutoButtonColor = false, Text = "",
			}, board)
			make("UITextSizeConstraint", { MaxTextSize = 16 }, tile)
			tiles[index] = { button = tile, key = key }
			refreshTile(index)
			tile.Activated:Connect(function()
				local result = state:paint(row, column)
				if result == "painted" then
					refreshTile(index)
					refreshProgress()
				elseif result == "incorrect" then
					flashVersions[index] += 1
					local version = flashVersions[index]
					tile.BackgroundColor3 = Color3.fromRGB(250, 212, 211)
					task.delay(0.2, function()
						if flashVersions[index] == version then
							tile.BackgroundColor3 = EMPTY
						end
					end)
				end
			end)
		end
	end
	for order, entry in ipairs(puzzle.colors) do
		local button = make("TextButton", { Name = "Color_" .. entry.key, LayoutOrder = order, BackgroundColor3 = entry.color, BorderSizePixel = 0, Text = entry.key .. "\n" .. entry.name, TextColor3 = if entry.key == "3" then Color3.new(1, 1, 1) else INK, Font = Enum.Font.GothamBold, TextScaled = true, AutoButtonColor = false }, palette)
		make("UITextSizeConstraint", { MaxTextSize = 13 }, button)
		corner(button, 10)
		local stroke = make("UIStroke", { ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Color = PAPER, Thickness = 1 }, button)
		buttons[entry.key] = { button = button, stroke = stroke }
		button.Activated:Connect(function()
			state:selectColor(entry.key)
			refreshPalette()
		end)
	end
	restart.Activated:Connect(function()
		state:restart()
		for index in ipairs(tiles) do
			refreshTile(index)
		end
		refreshProgress()
		refreshPalette()
	end)
	refreshProgress()
	refreshPalette()
	return gui
end

return PuzzleUI
