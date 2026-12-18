-- Server-only deployment settings. Studio always uses the local launcher.
return table.freeze({
	Launcher = "Reserved",
	UniverseId = 10789368410,
	LobbyPlaceId = 131678120846277,
	ArenaPlaceId = 89464596905849,
	InitialPuzzleId = "CozyCat",
	StudioUseTestDataStore = false, -- Studio only. True uses a separate persistent test store.
	StudioArenaMode = "ClassicDuo", -- Solo, ClassicDuo, or MosaicBattle.
	BattleRoundSeconds = 180,
	StudioClassicDuoPalette = "Shared", -- Use "Assigned" to try the original color split in Studio.
})
