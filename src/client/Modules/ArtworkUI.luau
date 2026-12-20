local Theme = require(game:GetService("ReplicatedStorage").Shared.DesignTokens)
local INK = Theme.ink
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
	return make("TextLabel", { Text = textValue, Font = font or Theme.body, TextSize = size, TextColor3 = INK, BackgroundTransparency = 1, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd }, parent)
end
local function button(parent, textValue, primary)
	local result = make("TextButton", { Text = textValue, Font = Theme.bold, TextSize = 13, TextColor3 = INK, BackgroundColor3 = Theme.lavender, BorderSizePixel = 0, AutoButtonColor = true }, parent)
	corner(result, Theme.radius.button)
	if primary then result.BackgroundColor3, result.TextColor3 = Theme.purple, Theme.paper end
	Theme.feedback(result)
	return result
end

-- Draw same-color horizontal runs, merging identical runs vertically. This
-- avoids allocating one UI instance per source pixel on large puzzles.
local function thumbnail(parent, puzzle)
	-- Gallery, results and museum all supply square preview slots. Fit the
	-- original grid inside that slot so rectangular artwork retains square pixels.
	parent.BackgroundColor3 = puzzle.background
	if puzzle.width ~= puzzle.height then
		parent.BackgroundColor3 = Color3.fromRGB(236, 237, 229)
		local longest = math.max(puzzle.width, puzzle.height)
		parent = make("Frame", {
			Name = "FittedArtwork", AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(puzzle.width / longest, puzzle.height / longest),
			BackgroundColor3 = puzzle.background, BorderSizePixel = 0,
		}, parent)
	end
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

local function totals(entries, completed)
	local unique, rounds = 0, 0
	for _, entry in ipairs(entries) do
		local record = completed[entry.id]
		if record then
			unique += 1
			rounds += record.count
		end
	end
	local percent = if #entries == 0 then 0 else math.floor(unique * 100 / #entries)
	return unique, percent, rounds
end

return {
	make = make, corner = corner, text = text, button = button, theme = Theme,
	thumbnail = thumbnail, totals = totals,
}
