-- Server-only deployment settings. Studio always uses the local launcher.
return table.freeze({
	Launcher = "Local", -- Set to "Reserved" after publishing both places.
	LobbyPlaceId = 0,
	ArenaPlaceId = 0,
	InitialPuzzleId = "CozyCat",
})
