-- Puzzle modules are discovered automatically. Invalid modules are skipped.
local registry = require(script.Parent:WaitForChild("CollectionRegistry"))
local Catalog = {}
local entries, byId = {}, {}
local BLANK_COLOR = Color3.fromRGB(250, 247, 243)
local MIN_BACKGROUND_DISTANCE = 0.22

local function distinctBackground(background, other)
	local r, g, b = background.R - other.R, background.G - other.G, background.B - other.B
	return r * r + g * g + b * b >= MIN_BACKGROUND_DISTANCE * MIN_BACKGROUND_DISTANCE
end

local function validate(puzzle, id)
	assert(type(puzzle) == "table", "definition must return a table")
	assert(id ~= "" and id ~= "__DUO_MYSTERY__", "invalid or reserved puzzle ID")
	assert(not byId[id], "duplicate puzzle ID " .. id)
	assert(registry[puzzle.collectionId], "unknown collectionId " .. tostring(puzzle.collectionId))
	assert(puzzle.competitiveEligible == nil or type(puzzle.competitiveEligible) == "boolean", "competitiveEligible must be boolean")
	assert(type(puzzle.name) == "string" and #puzzle.name > 0 and #puzzle.name <= 60, "name must be 1–60 characters")
	assert(puzzle.difficulty == "Easy" or puzzle.difficulty == "Medium" or puzzle.difficulty == "Hard", "invalid difficulty")
	local width, height = puzzle.width or puzzle.size, puzzle.height or puzzle.size
	assert(type(width) == "number" and width % 1 == 0 and width >= 4 and width <= 40, "width must be an integer from 4 to 40")
	assert(type(height) == "number" and height % 1 == 0 and height >= 4 and height <= 40, "height must be an integer from 4 to 40")
	assert(typeof(puzzle.background) == "Color3", "background must be a Color3")
	assert(distinctBackground(puzzle.background, BLANK_COLOR), "background blends with the unpainted tile color")
	assert(type(puzzle.colors) == "table" and #puzzle.colors >= 2 and #puzzle.colors <= 8, "use 2–8 colors")
	local keys, counts = {}, {}
	for _, color in ipairs(puzzle.colors) do
		assert(type(color) == "table" and type(color.key) == "string" and #color.key == 1 and string.match(color.key, "^[A-Z0-9]$"), "color keys must be one uppercase letter or digit")
		assert(not keys[color.key], "duplicate color key " .. color.key)
		assert(type(color.name) == "string" and #color.name > 0 and typeof(color.color) == "Color3", "each color needs a name and Color3")
		assert(distinctBackground(puzzle.background, color.color), "background blends with paint color " .. color.name)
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
	puzzle.id = id -- The case-sensitive ModuleScript name is the permanent puzzle ID.
	puzzle.width, puzzle.height = width, height
	puzzle.blankColor = BLANK_COLOR
	return puzzle
end

local ranks = { Easy = 1, Medium = 2, Hard = 3 }
local seen = {}
function Catalog.refresh()
	for _, module in ipairs(script.Parent:WaitForChild("Puzzles"):GetChildren()) do
		if module:IsA("ModuleScript") and not seen[module] then
			seen[module] = true
			local ok, result = pcall(function() return validate(require(module), module.Name) end)
			if not ok then
				warn("Skipping invalid puzzle " .. module.Name .. ": " .. tostring(result))
			elseif registry[result.collectionId].access == "Free" or (registry[result.collectionId].access == "Earnable" and registry[result.collectionId].unlockItem) then
				result.unlockItem = registry[result.collectionId].unlockItem
				byId[result.id] = result
				table.insert(entries, {
					id = result.id, collectionId = result.collectionId, name = result.name,
					difficulty = result.difficulty, width = result.width, height = result.height,
					competitiveEligible = result.competitiveEligible, unlockItem = result.unlockItem,
				})
			end
		end
	end
	table.sort(entries, function(a, b)
		if a.difficulty ~= b.difficulty then return ranks[a.difficulty] < ranks[b.difficulty] end
		if a.name ~= b.name then return a.name < b.name end
		return a.id < b.id
	end)
end
-- Group the supplied server list so unavailable and empty packs have no gallery page.
function Catalog.collections(available)
	local groups, byCollection = {}, {}
	for _, entry in ipairs(available or entries) do
		local id = entry.collectionId
		local group = byCollection[id]
		if not group then
			group = { collection = registry[id], puzzles = {} }
			byCollection[id] = group
			table.insert(groups, group)
		end
		table.insert(group.puzzles, entry)
	end
	table.sort(groups, function(a, b)
		local left, right = a.collection, b.collection
		if left.order == right.order then return left.id < right.id end
		return left.order < right.order
	end)
	return groups
end

Catalog.refresh()
function Catalog.list() return entries end
function Catalog.get(id) return byId[id] end
function Catalog.battleEligible(id)
	local puzzle = byId[id]
	return puzzle ~= nil and not puzzle.unlockItem and puzzle.competitiveEligible ~= false
		and math.max(puzzle.width, puzzle.height) <= 32
		and (puzzle.difficulty == "Easy" or puzzle.difficulty == "Medium")
end
return Catalog
