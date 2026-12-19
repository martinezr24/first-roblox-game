-- These tracks are from Roblox's public APM Music catalog, licensed for
-- background use in Roblox experiences. See docs/AUDIO.md for source links.
return table.freeze({
	DefaultMusicVolume = 0.25,
	DefaultEffectsVolume = 1,
	VolumeSteps = table.freeze({ 0, 0.25, 0.5, 0.75, 1 }),
	MusicTrackGain = 0.3,
	FadeSeconds = 1.2,
	LoadTimeout = 12,
	RetrySeconds = 90,
	Playlists = table.freeze({
		Lobby = table.freeze({
			"rbxassetid://9044702906", -- Time To Relax
			"rbxassetid://1848354536", -- Relaxed Scene
		}),
		ClassicDuo = table.freeze({
			"rbxassetid://9043887091", -- Lo-fi Chill A
			"rbxassetid://9046864900", -- From LA With Love
		}),
		Solo = table.freeze({ -- Solo Studio
			"rbxassetid://1839614942", -- Calm
			"rbxassetid://9043887091", -- Lo-fi Chill A
		}),
		MosaicBattle = table.freeze({
			"rbxassetid://9044508438", -- All Good - Instrumental
			"rbxassetid://9042113917", -- Fast Fun (f)
		}),
		Museum = table.freeze({
			"rbxassetid://9042150095", -- Peaceful Grace (a)
			"rbxassetid://1842186410", -- Tranquil Ambience
		}),
	}),
})
