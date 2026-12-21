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
	{ id = "bubble_effect", description = "Pearlescent bubbles float up from your freshly painted tiles.", category = "Painting effects", name = "Pearl bubbles", cost = 110, tint = Color3.fromRGB(137, 207, 221), accent = Color3.fromRGB(255, 236, 219), visual = "bubbles" },
	{ id = "aurora_trail", description = "Twin tapered ribbons of sea mint and lilac dance behind you.", category = "Player trails", name = "Aurora ribbons", cost = 150, tint = Color3.fromRGB(112, 205, 183), accent = Color3.fromRGB(183, 149, 224), visual = "twinRibbon" },
	{ id = "blossom_frame", description = "A rosewood artwork frame with little cream flower medallions.", category = "Artwork frames", name = "Blossomwood frame", cost = 130, tint = Color3.fromRGB(166, 103, 112), accent = Color3.fromRGB(255, 222, 184), visual = "blossomFrame" },
	{ id = "comet_brush", description = "A violet brush with a golden ferrule and a twinkling comet-shaped tip.", category = "Brush skins", name = "Comet brush", cost = 140, tint = Color3.fromRGB(125, 101, 198), accent = Color3.fromRGB(248, 207, 111), visual = "cometBrush", model = {
		{ size={.16,1.15,.16}, offset={0,0,0}, color="tint" },
		{ size={.30,.26,.30}, offset={0,.61,0}, color="accent", shape="Ball" },
		{ size={.27,.49,.20}, offset={0,.92,0}, color="accent", angle=math.pi/4 },
		{ size={.27,.49,.20}, offset={0,.92,0}, color="accent", angle=-math.pi/4 },
		{ size={.20,.20,.23}, offset={0,.92,0}, color="tint", shape="Ball" },
	} },
	{ id = "cloud_bunny", description = "A fluffy cloud bunny with tall ears, rosy cheeks and a tiny golden star.", category = "Companions", name = "Cloud bunny", cost = 230, tint = Color3.fromRGB(250, 242, 224), accent = Color3.fromRGB(230, 154, 187), visual = "cloudBunny", model = {
		{ size={.92,.69,.72}, offset={0,0,0}, color="tint", shape="Ball" },
		{ size={.69,.62,.62}, offset={0,.35,-.04}, color="tint", shape="Ball" },
		{ size={.22,.55,.23}, offset={-.20,.78,0}, color="tint", shape="Ball", angle=.17 },
		{ size={.22,.55,.23}, offset={.20,.78,0}, color="tint", shape="Ball", angle=-.17 },
		{ size={.10,.31,.09}, offset={-.20,.79,-.10}, color="accent", shape="Ball", angle=.17 },
		{ size={.10,.31,.09}, offset={.20,.79,-.10}, color="accent", shape="Ball", angle=-.17 },
		{ size={.085,.12,.06}, offset={-.14,.37,-.33}, color=Color3.fromRGB(67,55,78), shape="Ball" },
		{ size={.085,.12,.06}, offset={.14,.37,-.33}, color=Color3.fromRGB(67,55,78), shape="Ball" },
		{ size={.12,.07,.06}, offset={0,.26,-.34}, color="accent", shape="Ball" },
		{ size={.25,.25,.25}, offset={0,-.05,.38}, color="tint", shape="Ball" },
		{ size={.22,.22,.10}, offset={0,-.07,-.35}, color=Color3.fromRGB(246,200,99), angle=math.pi/4 },
	} },
	{ id = "lantern_victory", description = "Tiny glowing paper lanterns float up beside your completed mosaic.", category = "Victory effects", name = "Lantern festival", cost = 175, tint = Color3.fromRGB(249, 187, 113), accent = Color3.fromRGB(217, 126, 153), visual = "lanterns" },
	-- Future premium items can use currency = "Robux" with an approved product reference.
}
local byId = {}
for _, item in ipairs(entries) do
	item.currency = item.currency or "PaintDrops"
	byId[item.id] = table.freeze(item)
end
return { list = table.freeze(entries), get = function(id) return byId[id] end }
