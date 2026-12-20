-- Shared walk-to-paint rules and board updates for co-op and Battle.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local PuzzleState = require(Shared.PuzzleState)
local ColorAssignment = require(script.Parent.ColorAssignment)
local Board = {}
local MOVEMENT_BURST = 10

local function finitePosition(position)
	return math.abs(position.X) < math.huge and math.abs(position.Y) < math.huge and math.abs(position.Z) < math.huge
end

-- Allow short replication bursts. Sustained movement above the server's expected
-- walk speed must earn back its budget before that player can paint again.
local function canPaintAt(samples, player, root, humanoid, now)
	local position = root.Position
	if not finitePosition(position) then return false end
	local sample = samples[player]
	if not sample or sample.root ~= root then
		samples[player] = { root = root, position = position, time = now, budget = MOVEMENT_BURST }
		return true
	end
	local delta = position - sample.position
	local distance = Vector2.new(delta.X, delta.Z).Magnitude
	local budget = math.min(MOVEMENT_BURST, sample.budget + (now - sample.time) * (humanoid.WalkSpeed + 4))
	sample.position, sample.time = position, now
	sample.budget = math.max(-MOVEMENT_BURST, budget - distance)
	return sample.budget >= 0
end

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
	local motion = {}
	local self = { state = state, palettes = palettes, remaining = remaining }

	function self:nextColor(slot, afterKey)
		local keys = palettes[slot]
		local start = (afterKey and table.find(keys, afterKey)) or 0
		for offset = 1, #keys do
			local key = keys[(start + offset - 1) % #keys + 1]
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
		if not root or not humanoid or humanoid.Health <= 0 then return nil end
		if not canPaintAt(motion, player, root, humanoid, workspace:GetServerTimeNow())
			or humanoid.FloorMaterial == Enum.Material.Air then return nil end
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
