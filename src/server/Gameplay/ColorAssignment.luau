local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local ColorBalance = require(Shared.ColorBalance)
local ColorAssignment = {}

function ColorAssignment.forSeats(rule, puzzle, seatCount)
	if rule == "Assigned" then
		assert(seatCount == 2, "Assigned palettes require two seats")
		local palettes = ColorBalance.partition(puzzle)
		return palettes
	end
	assert(rule == "Shared", "Unknown palette rule: " .. tostring(rule))
	local keys = {}
	for _, color in ipairs(puzzle.colors) do table.insert(keys, color.key) end
	return table.create(seatCount, table.freeze(keys))
end

return ColorAssignment
