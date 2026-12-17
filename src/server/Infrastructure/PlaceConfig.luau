-- Server-only deployment settings. Studio always uses the local launcher.
return table.freeze({
	Launcher = "Local", -- Set to "Reserved" after publishing both places.
	LobbyPlaceId = 0,
	ArenaPlaceId = 0,
	InitialPuzzleId = "CozyCat",
	StudioUseTestDataStore = false, -- Studio only. True uses a separate persistent test store.
	StudioArenaMode = "ClassicDuo", -- Solo, ClassicDuo, or MosaicBattle.
	BattleRoundSeconds = 180,
	StudioClassicDuoPalette = "Shared", -- Use "Assigned" to try the original color split in Studio.
})
