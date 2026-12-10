-- Preserve the original art and palette, adding a two-tile background border.
local original = require(script.Parent.Axolotl)
local rows = { string.rep(".", 16), string.rep(".", 16) }
for _, row in ipairs(original.rows) do
	table.insert(rows, ".." .. row .. "..")
end
table.insert(rows, string.rep(".", 16))
table.insert(rows, string.rep(".", 16))
return { name = original.name, size = 16, background = original.background, colors = original.colors, rows = rows }
