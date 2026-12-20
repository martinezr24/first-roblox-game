-- Permanent grants, with pricing supplied exclusively by the server.
local entries = {
	{ id = "petal_effect", description = "Soft blossom petals scatter as you paint.", category = "Painting effects", name = "Petal shimmer", cost = 80, tint = Color3.fromRGB(244, 153, 190) },
	{ id = "mint_effect", description = "Mint-colored glass flecks sparkle over each tile.", category = "Painting effects", name = "Sea glass", cost = 100, tint = Color3.fromRGB(128, 211, 190) },
	{ id = "peach_trail", description = "A warm peach ribbon follows your steps.", category = "Player trails", name = "Peach ribbon", cost = 100, tint = Color3.fromRGB(249, 181, 148) },
	{ id = "lilac_trail", description = "A soft lavender ribbon follows your steps.", category = "Player trails", name = "Lavender ribbon", cost = 120, tint = Color3.fromRGB(185, 161, 224) },
	{ id = "gold_frame", description = "Frame your mosaic in warm honey gold.", category = "Artwork frames", name = "Honey frame", cost = 100, tint = Color3.fromRGB(230, 183, 106) },
	{ id = "rose_frame", description = "Give your completed artwork a rosy border.", category = "Artwork frames", name = "Rose frame", cost = 100, tint = Color3.fromRGB(219, 133, 158) },
	{ id = "sea_environment", description = "Paint in a garden of cool mint and sea-glass tones.", category = "Environments", name = "Sea glass studio", cost = 160, tint = Color3.fromRGB(145, 208, 204) },
	{ id = "dusk_environment", description = "Relax in a lilac-tinted garden studio.", category = "Environments", name = "Lavender studio", cost = 160, tint = Color3.fromRGB(191, 176, 224) },
	{ id = "garden_pack", description = "Unlock the Garden Minis collection of original mosaics.", category = "Puzzle collections", name = "Garden Minis", cost = 120, collectionId = "garden_minis", tint = Color3.fromRGB(161, 200, 150) },
	{ id = "berry_brush", description = "Carry a berry-pink artist's brush.", category = "Brush skins", name = "Berry brush", cost = 90, tint = Color3.fromRGB(228, 124, 162) },
	{ id = "mint_companion", description = "A little mint-colored paint sprite floats beside you.", category = "Companions", name = "Mint paint sprite", cost = 180, tint = Color3.fromRGB(139, 213, 180) },
	{ id = "star_victory", description = "Add golden sparkles to your completion celebration.", category = "Victory effects", name = "Golden celebration", cost = 140, tint = Color3.fromRGB(247, 197, 102) },
	-- Future premium items can use currency = "Robux" with an approved product reference.
}
local byId = {}
for _, item in ipairs(entries) do
	item.currency = item.currency or "PaintDrops"
	byId[item.id] = table.freeze(item)
end
return { list = table.freeze(entries), get = function(id) return byId[id] end }
