-- Only add reviewed, playable Creator Store or owned audio IDs to these lists.
-- The shipped playlists are empty until the experience's asset permissions
-- have been verified. See docs/AUDIO.md for the configuration procedure.
return table.freeze({
	DefaultMusicVolume = 0.25,
	DefaultEffectsVolume = 1,
	VolumeSteps = table.freeze({ 0, 0.25, 0.5, 0.75, 1 }),
	MusicTrackGain = 0.3,
	FadeSeconds = 1.2,
	LoadTimeout = 12,
	RetrySeconds = 90,
	Playlists = table.freeze({
		Lobby = table.freeze({}),
		ClassicDuo = table.freeze({}),
		Solo = table.freeze({}), -- Solo Studio
		MosaicBattle = table.freeze({}),
		Museum = table.freeze({}),
	}),
})
