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
function MosaicHUD.mount(playerGui, puzzle, onSelect, onRestart)
	local gui = make("ScreenGui", { Name = "DuoMosaicHUD", ResetOnSpawn = false }, playerGui)
	local panel = make("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 8), Size = UDim2.new(0.9, 0, 0, 112), BackgroundColor3 = PAPER, BackgroundTransparency = 0.06, BorderSizePixel = 0 }, gui)
	make("UISizeConstraint", { MaxSize = Vector2.new(400, 112) }, panel)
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
	local bottom = make("Frame", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -12), Size = UDim2.new(0.72, 0, 0, 104), BackgroundColor3 = PAPER, BackgroundTransparency = 0.06, BorderSizePixel = 0 }, gui)
	make("UISizeConstraint", { MaxSize = Vector2.new(360, 104) }, bottom)
	round(bottom, 14)
	local palette = make("Frame", { Position = UDim2.fromOffset(8, 8), Size = UDim2.new(1, -16, 0, 50), BackgroundTransparency = 1 }, bottom)
	make("UIGridLayout", { CellSize = UDim2.new(1 / #puzzle.colors, -4, 1, 0), CellPadding = UDim2.fromOffset(4, 0), SortOrder = Enum.SortOrder.LayoutOrder }, palette)
	local restart = make("TextButton", { Position = UDim2.new(0, 8, 0, 65), Size = UDim2.new(1, -16, 0, 30), BackgroundColor3 = Color3.fromRGB(227, 236, 226), BorderSizePixel = 0, Text = "Start over together", TextColor3 = INK, Font = Enum.Font.GothamBold, TextSize = 13 }, bottom)
	round(restart, 8)
	local buttons = {}
	local current = nil
	local api = {}
	function api:update(data)
		current = data
		if data.seat == 0 then
			message.Text = "Watching: two players are already painting."
		elseif data.finished then
			message.Text = "Complete! Enjoy your mosaic together."
		elseif not data.active then
			message.Text = "Paused: waiting for a second player."
		else
			message.Text = "Walk over tiles matching your selected color."
		end
		progress.Text = string.format("Together: %d / %d   •   Your colors: %d / %d", data.completed, data.total, data.setDone, data.setTotal)
		individual.Text = string.format("You painted: %d   •   Partner painted: %d", data.individual, data.partnerIndividual)
		fill.Size = UDim2.fromScale(if data.total == 0 then 1 else data.completed / data.total, 1)
		local assigned = {}
		for _, key in ipairs(data.assigned) do assigned[key] = true end
		for key, item in pairs(buttons) do
			local enabled = assigned[key] == true
			item.button.BackgroundTransparency = if enabled then 0 else 0.72
			item.button.TextTransparency = if enabled then 0 else 0.65
			item.button.AutoButtonColor = enabled
			item.stroke.Color = if key == data.selected and enabled then INK else PAPER
			item.stroke.Thickness = if key == data.selected and enabled then 3 else 1
		end
		restart.TextTransparency = if data.active and data.seat ~= 0 then 0 else 0.5
	end
	for order, entry in ipairs(puzzle.colors) do
		local button = make("TextButton", { Name = "Color_" .. entry.key, LayoutOrder = order, BackgroundColor3 = entry.color, BorderSizePixel = 0, Text = entry.key, TextColor3 = if entry.key == "3" then Color3.new(1, 1, 1) else INK, Font = Enum.Font.GothamBold, TextSize = 20 }, palette)
		round(button, 9)
		local stroke = make("UIStroke", { ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, button)
		buttons[entry.key] = { button = button, stroke = stroke }
		button.Activated:Connect(function()
			if not current then return end
			for _, key in ipairs(current.assigned) do
				if key == entry.key then
					onSelect(key)
					return
				end
			end
		end)
	end
	restart.Activated:Connect(function() if current and current.seat ~= 0 and current.active then onRestart() end end)
	message.Text = "Connecting to the mosaic..."
	return api
end
return MosaicHUD
