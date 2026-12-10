-- Puzzle state has no UI or networking dependencies and can live on the server.
local PuzzleState = {}
PuzzleState.__index = PuzzleState

function PuzzleState.new(puzzle)
	local self = setmetatable({}, PuzzleState)
	self.puzzle = puzzle
	self.allowedColors = {}
	for _, color in ipairs(puzzle.colors) do
		assert(not self.allowedColors[color.key], "Duplicate palette key: " .. color.key)
		self.allowedColors[color.key] = true
	end
	assert(#puzzle.rows == puzzle.height, "Puzzle must have one row per grid row")
	self.total = 0
	for _, row in ipairs(puzzle.rows) do
		assert(#row == puzzle.width, "Puzzle rows must match the grid width")
		for column = 1, puzzle.width do
			local key = string.sub(row, column, column)
			assert(key == "." or self.allowedColors[key], "Unknown puzzle color: " .. key)
			if key ~= "." then
				self.total += 1
			end
		end
	end
	self:restart()
	return self
end

function PuzzleState:restart()
	self.painted = {}
	self.completed = 0
	self.selected = self.puzzle.colors[1].key
end

function PuzzleState:selectColor(key)
	if self.allowedColors[key] then
		self.selected = key
		return true
	end
	return false
end

function PuzzleState:paintFor(row, column, selectedColor)
	local puzzleRow = self.puzzle.rows[row]
	if not puzzleRow or column < 1 or column > self.puzzle.width then
		return "invalid"
	end
	local key = string.sub(puzzleRow, column, column)
	local index = (row - 1) * self.puzzle.width + column
	if key == "." or self.painted[index] then
		return "already-painted"
	end
	if key ~= selectedColor then
		return "incorrect"
	end
	self.painted[index] = true
	self.completed += 1
	return "painted"
end

function PuzzleState:paint(row, column)
	return self:paintFor(row, column, self.selected)
end

function PuzzleState:isComplete()
	return self.completed == self.total
end

return PuzzleState
