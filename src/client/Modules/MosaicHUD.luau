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

function MosaicHUD.mount(playerGui, puzzle, state, onRestart)
	local gui = make("ScreenGui", { Name = "DuoMosaicHUD", ResetOnSpawn = false }, playerGui)
	local panel = make("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 8), Size = UDim2.new(0.9, 0, 0, 82), BackgroundColor3 = PAPER, BackgroundTransparency = 0.06, BorderSizePixel = 0 }, gui)
	make("UISizeConstraint", { MaxSize = Vector2.new(380, 82) }, panel)
	round(panel, 14)
	local title = make("TextLabel", { BackgroundTransparency = 1, Position = UDim2.fromOffset(14, 7), Size = UDim2.new(1, -28, 0, 22), Font = Enum.Font.GothamBold, TextSize = 15, TextColor3 = INK, TextXAlignment = Enum.TextXAlignment.Left, Text = "DUO MOSAIC" }, panel)
	local progress = make("TextLabel", { BackgroundTransparency = 1, Position = UDim2.fromOffset(14, 29), Size = UDim2.new(1, -28, 0, 18), Font = Enum.Font.Gotham, TextSize = 12, TextColor3 = INK, TextXAlignment = Enum.TextXAlignment.Left, Text = "" }, panel)
	local track = make("Frame", { Position = UDim2.new(0, 14, 0, 57), Size = UDim2.new(1, -28, 0, 10), BackgroundColor3 = Color3.fromRGB(226, 233, 224), BorderSizePixel = 0 }, panel)
	round(track, 5)
	local fill = make("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = Color3.fromRGB(126, 179, 149), BorderSizePixel = 0 }, track)
	round(fill, 5)
	local bottom = make("Frame", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -12), Size = UDim2.new(0.72, 0, 0, 104), BackgroundColor3 = PAPER, BackgroundTransparency = 0.06, BorderSizePixel = 0 }, gui)
	make("UISizeConstraint", { MaxSize = Vector2.new(360, 104) }, bottom)
	round(bottom, 14)
	local palette = make("Frame", { Position = UDim2.fromOffset(8, 8), Size = UDim2.new(1, -16, 0, 50), BackgroundTransparency = 1 }, bottom)
	make("UIGridLayout", { CellSize = UDim2.new(1 / #puzzle.colors, -4, 1, 0), CellPadding = UDim2.fromOffset(4, 0), SortOrder = Enum.SortOrder.LayoutOrder }, palette)
	local buttons = {}
	local restart = make("TextButton", { Position = UDim2.new(0, 8, 0, 65), Size = UDim2.new(1, -16, 0, 30), BackgroundColor3 = Color3.fromRGB(227, 236, 226), BorderSizePixel = 0, Text = "Start over", TextColor3 = INK, Font = Enum.Font.GothamBold, TextSize = 13 }, bottom)
	round(restart, 8)
	local api = {}
	function api:update()
		progress.Text = if state:isComplete() then "Complete! Enjoy your mosaic." else string.format("%d / %d tiles  •  Walk over matching numbers", state.completed, state.total)
		fill.Size = UDim2.fromScale(if state.total == 0 then 1 else state.completed / state.total, 1)
		for key, stroke in pairs(buttons) do
			stroke.Color = if key == state.selected then INK else PAPER
			stroke.Thickness = if key == state.selected then 3 else 1
		end
	end
	for order, entry in ipairs(puzzle.colors) do
		local button = make("TextButton", { Name = "Color_" .. entry.key, LayoutOrder = order, BackgroundColor3 = entry.color, BorderSizePixel = 0, Text = entry.key, TextColor3 = if entry.key == "3" then Color3.new(1, 1, 1) else INK, Font = Enum.Font.GothamBold, TextSize = 20 }, palette)
		round(button, 9)
		buttons[entry.key] = make("UIStroke", { ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, button)
		button.Activated:Connect(function() state:selectColor(entry.key) api:update() end)
	end
	restart.Activated:Connect(onRestart)
	api:update()
	return api
end
return MosaicHUD
