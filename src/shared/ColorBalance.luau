-- Find the most even partition by tile count. Each color belongs to one set.
local ColorBalance = {}

function ColorBalance.partition(puzzle)
	local counts = {}
	for _, color in ipairs(puzzle.colors) do counts[color.key] = 0 end
	for _, row in ipairs(puzzle.rows) do
		for column = 1, #row do
			local key = string.sub(row, column, column)
			if counts[key] then counts[key] += 1 end
		end
	end
	local n = #puzzle.colors
	assert(n >= 2 and n <= 16, "Color balancing requires 2 to 16 colors")
	local total = 0
	for _, color in ipairs(puzzle.colors) do total += counts[color.key] end
	local bestMask, bestDifference = 1, math.huge
	-- The first color is always in set one, avoiding mirrored partitions.
	for mask = 1, 2 ^ n - 2, 2 do
		local subtotal = 0
		for index, color in ipairs(puzzle.colors) do
			if math.floor(mask / 2 ^ (index - 1)) % 2 == 1 then subtotal += counts[color.key] end
		end
		local difference = math.abs(total - 2 * subtotal)
		if difference < bestDifference then bestMask, bestDifference = mask, difference end
	end
	local sets, totals = { {}, {} }, { 0, 0 }
	for index, color in ipairs(puzzle.colors) do
		local set = if math.floor(bestMask / 2 ^ (index - 1)) % 2 == 1 then 1 else 2
		table.insert(sets[set], color.key)
		totals[set] += counts[color.key]
	end
	return sets, totals
end

return ColorBalance
