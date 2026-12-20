-- Visual-only arena themes. Layout, movement, board dimensions and rules are shared.
local rgb = Color3.fromRGB
local themes = {
	blossom = {
		name = "Blossom Garden", ground = rgb(171,205,166), stone = rgb(247,232,215),
		edge = rgb(156,177,150), frame = rgb(196,167,145), foliage = rgb(240,162,190),
		bloom = rgb(255,215,224), leaf = rgb(121,179,145), accent = rgb(187,160,220),
		ambient = rgb(174,163,179), outdoor = rgb(193,188,192), clock = 15.1,
	},
	sea_environment = {
		name = "Sea Glass Garden", ground = rgb(145,208,204), stone = rgb(235,242,228),
		edge = rgb(127,174,178), frame = rgb(155,174,168), foliage = rgb(141,204,195),
		bloom = rgb(204,244,226), leaf = rgb(104,169,156), accent = rgb(150,189,231),
		ambient = rgb(163,179,182), outdoor = rgb(191,205,208), clock = 14.5,
	},
	dusk_environment = {
		name = "Lavender Garden", ground = rgb(191,176,224), stone = rgb(246,229,236),
		edge = rgb(161,151,192), frame = rgb(188,166,202), foliage = rgb(181,155,223),
		bloom = rgb(233,202,245), leaf = rgb(132,167,153), accent = rgb(237,156,191),
		ambient = rgb(177,164,190), outdoor = rgb(190,182,203), clock = 16,
	},
	battle = {
		name = "Battle Court", ground = rgb(198,220,195), stone = rgb(238,237,225),
		edge = rgb(157,185,165), frame = rgb(192,169,149), foliage = rgb(173,207,178),
		bloom = rgb(217,234,207), leaf = rgb(127,181,147), accent = rgb(187,160,220),
		ambient = rgb(170,174,183), outdoor = rgb(196,201,205), clock = 14.5,
	},
}
local Environments = {}
function Environments.resolve(id, battle)
	local key = if battle then "battle" elseif id ~= "battle" and themes[id] then id else "blossom"
	return key, themes[key]
end
return Environments
