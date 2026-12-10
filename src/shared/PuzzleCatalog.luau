-- Puzzle modules are discovered automatically. Invalid modules are skipped.
local Catalog = {}
local entries, byId = {}, {}

local function validate(puzzle)
	assert(type(puzzle) == "table", "definition must return a table")
	assert(type(puzzle.name) == "string" and #puzzle.name > 0 and #puzzle.name <= 60, "name must be 1–60 characters")
	assert(puzzle.difficulty == "Easy" or puzzle.difficulty == "Medium" or puzzle.difficulty == "Hard", "invalid difficulty")
	local width, height = puzzle.width or puzzle.size, puzzle.height or puzzle.size
	assert(type(width) == "number" and width % 1 == 0 and width >= 4 and width <= 32, "width must be an integer from 4 to 32")
	assert(type(height) == "number" and height % 1 == 0 and height >= 4 and height <= 32, "height must be an integer from 4 to 32")
	assert(typeof(puzzle.background) == "Color3", "background must be a Color3")
	assert(type(puzzle.colors) == "table" and #puzzle.colors >= 2 and #puzzle.colors <= 8, "use 2–8 colors")
	local keys, counts = {}, {}
	for _, color in ipairs(puzzle.colors) do
		assert(type(color) == "table" and type(color.key) == "string" and #color.key == 1 and string.match(color.key, "^[A-Z0-9]$"), "color keys must be one uppercase letter or digit")
		assert(not keys[color.key], "duplicate color key " .. color.key)
		assert(type(color.name) == "string" and #color.name > 0 and typeof(color.color) == "Color3", "each color needs a name and Color3")
		keys[color.key], counts[color.key] = true, 0
	end
	assert(type(puzzle.rows) == "table" and #puzzle.rows == height, "row count must match height")
	for _, row in ipairs(puzzle.rows) do
		assert(type(row) == "string" and #row == width, "row width does not match width")
		for i = 1, width do
			local key = string.sub(row, i, i)
			assert(key == "." or keys[key], "unknown tile key " .. key)
			if key ~= "." then counts[key] += 1 end
		end
	end
	for key, count in pairs(counts) do assert(count > 0, "unused color " .. key) end
	puzzle.width, puzzle.height = width, height
	return puzzle
end

local ranks = { Easy = 1, Medium = 2, Hard = 3 }
local seen = {}
function Catalog.refresh()
	for _, module in ipairs(script.Parent:WaitForChild("Puzzles"):GetChildren()) do
		if module:IsA("ModuleScript") and not seen[module] then
			seen[module] = true
			local ok, result = pcall(function() return validate(require(module)) end)
			if ok then
				byId[module.Name] = result
				table.insert(entries, { id = module.Name, name = result.name, difficulty = result.difficulty, width = result.width, height = result.height })
			else
				warn("Skipping invalid puzzle " .. module.Name .. ": " .. tostring(result))
			end
		end
	end
	table.sort(entries, function(a, b)
		if a.difficulty == b.difficulty then return a.name < b.name end
		return ranks[a.difficulty] < ranks[b.difficulty]
	end)
end
Catalog.refresh()
function Catalog.list() return entries end
function Catalog.get(id) return byId[id] end
return Catalog
