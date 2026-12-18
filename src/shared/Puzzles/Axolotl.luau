-- Each character is a palette key. Dots are already-filled background tiles.
return {
	collectionId = "starter",
	name = "Little Axolotl",
	difficulty = "Easy",
	size = 12,
	background = Color3.fromRGB(147, 204, 182),
	colors = {
		{ key = "1", name = "Blush", color = Color3.fromRGB(255, 186, 199) },
		{ key = "2", name = "Coral", color = Color3.fromRGB(232, 116, 145) },
		{ key = "3", name = "Cocoa", color = Color3.fromRGB(83, 65, 79) },
		{ key = "4", name = "Rose", color = Color3.fromRGB(188, 87, 119) },
		{ key = "5", name = "Lilac", color = Color3.fromRGB(184, 157, 202) },
	},
	rows = {
		"............",
		"..2.1111.2..",
		".2221111222.",
		".2221111222.",
		"..11111111..",
		"..11311311..",
		"..11141111..",
		"...111111...",
		"....1111....",
		"...511115...",
		"..55.11.55..",
		".....55.....",
	},
}
