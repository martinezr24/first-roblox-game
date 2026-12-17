-- Shared walk-to-paint rules and board updates for co-op and Battle.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local PuzzleState = require(Shared.PuzzleState)
local ColorAssignment = require(script.Parent.ColorAssignment)
local Board = {}

function Board.new(world, puzzle, roundId, rule, seatCount)
	local state = PuzzleState.new(puzzle)
	local palettes = ColorAssignment.forSeats(rule, puzzle, seatCount)
	local remaining, colors, allowed = {}, {}, {}
	for _, color in ipairs(puzzle.colors) do remaining[color.key], colors[color.key] = 0, color.color end
	for _, row in ipairs(puzzle.rows) do
		for column = 1, puzzle.width do
			local key = row:sub(column, column)
			if remaining[key] then remaining[key] += 1 end
		end
	end
	for slot, keys in ipairs(palettes) do
		allowed[slot] = {}
		for _, key in ipairs(keys) do allowed[slot][key] = true end
	end
	world:build(puzzle, roundId)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { world.tiles }
	local self = { state = state, palettes = palettes, remaining = remaining }

	function self:nextColor(slot)
		for _, key in ipairs(palettes[slot]) do
			if remaining[key] > 0 then return key end
		end
		return ""
	end

	function self:allows(slot, key)
		return type(key) == "string" and allowed[slot][key] == true
	end

	function self:tileUnder(player)
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if not root or not humanoid or humanoid.Health <= 0 or humanoid.FloorMaterial == Enum.Material.Air then return nil end
		local hit = workspace:Raycast(root.Position, Vector3.new(0, -8, 0), params)
		return hit and hit.Instance
	end

	function self:paint(tile, slot, selected)
		if not tile or tile.Parent ~= world.tiles or not self:allows(slot, selected) then return nil end
		local row, column = tile:GetAttribute("Row"), tile:GetAttribute("Column")
		if not row or not column or state:paintFor(row, column, selected) ~= "painted" then return nil end
		remaining[selected] -= 1
		tile.Color = colors[selected]
		local label = world.labelMap[(row - 1) * puzzle.width + column]
		if label then label.Visible = false end
		return row, column, remaining[selected] == 0
	end
	return self
end

return Board
