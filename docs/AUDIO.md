# Duo Mosaic audio

## Audio sources and configuration

All five music playlists in [AudioConfig.luau](../src/shared/AudioConfig.luau) now contain public APM Music tracks selected from the Creator Store. Roblox licenses this catalog for use within Roblox experiences, and confirms its partner audio remains publicly usable. The listings and license were checked on December 19, 2026. Actual playback in the published Duo Mosaic client still needs to be verified after deployment. Existing paint, ready and completion tones use the same Roblox bundled sound as before. [Roblox music licensing](https://en.help.roblox.com/hc/en-us/articles/360000927163-Using-Licensed-Music-on-Roblox) · [Roblox partner audio availability](https://devforum.roblox.com/t/action-needed-upcoming-changes-to-asset-privacy-for-audio/1701697/1)

| Playlist key | Playback context | Tracks (Courtesy of APM Music) |
|---|---|---|
| `Lobby` | Mosaic Island and Solo puzzle selection before travel | [Time To Relax](https://create.roblox.com/store/asset/9044702906), [Relaxed Scene](https://create.roblox.com/store/asset/1848354536) |
| `ClassicDuo` | Duo arena, selection, painting, reveal and replay | [Lo-fi Chill A](https://create.roblox.com/store/asset/9043887091), [From LA With Love](https://create.roblox.com/store/asset/9046864900) |
| `Solo` | Solo Studio painting and consecutive puzzles | [Calm](https://create.roblox.com/store/asset/1839614942), [Lo-fi Chill A](https://create.roblox.com/store/asset/9043887091) |
| `MosaicBattle` | Battle arena, countdown, race and rematch | [All Good - Instrumental](https://create.roblox.com/store/asset/9044508438), [Fast Fun (f)](https://create.roblox.com/store/asset/9042113917) |
| `Museum` | Personal museum interface | [Peaceful Grace (a)](https://create.roblox.com/store/asset/9042150095), [Tranquil Ambience](https://create.roblox.com/store/asset/1842186410) |

To add music, choose a track in the Roblox Creator Store or an original audio upload for which you have permission. Review the asset's creator, licensing and use restrictions. For a private upload, grant usage access to the Duo Mosaic experience in Creator Dashboard. Both places are in universe `10789368410`. Confirm playback using a restricted published client and a playtester account. Asset visibility in Studio alone does not prove published playback permission. [Roblox audio assets and privacy](https://create.roblox.com/docs/audio/assets)

In `AudioConfig.luau`, add the approved `rbxassetid://...` string to the corresponding playlist. Replace the placeholder comment with the real ID from Creator Dashboard, rather than using the literal text below.

```luau
Lobby = table.freeze({
    -- Approved audio asset IDs go here, one quoted URI per line.
}),
```

The controller plays the ordered list and wraps around at the end. A single approved track loops. Add two or more approved tracks to exercise automatic rotation and crossfading. Use consistent mastering levels and avoid aggressive volume differences, sudden transients, or vocals that compete with voice conversation. Rebuild both places after changing the lists.

## Playback and preferences

- One local audio manager owns the music mixer and the existing effects mixer. It preloads the next track while the current track continues playing, then fades between them over 1.2 seconds. A maximum of two music sounds coexist, and the outgoing sound is stopped and destroyed when the fade completes. Rapid context changes retain the latest requested context. A failed or timed-out asset is skipped and retried only after a cooldown. [Roblox Sound](https://create.roblox.com/docs/reference/engine/classes/Sound) · [ContentProvider preloading](https://create.roblox.com/docs/reference/engine/classes/ContentProvider)
- A context change is based on the lobby/arena mode or whether the museum is open, rather than on a puzzle or round number. Selecting another mosaic, rematching or finishing a round in the same mode therefore does not restart the track. Shared tracks in two playlists retain their current playback position. Cross-place teleports create a new client audio controller.
- Music defaults to 25% of the music mixer with a track gain of 0.3. SFX defaults to 100% of the existing sound levels. Music and SFX independently cycle through 0%, 25%, 50%, 75%, and 100% in the existing Options controls. Zero mutes that group immediately. The music timeline continues while muted. The museum has a small Audio button for the same controls. Reduced visual effects remains a session-local setting. The mixer does not adjust Roblox voice-chat or system volume. [Roblox sound groups](https://create.roblox.com/docs/sound/groups)
- Audio preferences are optional fields on the existing v1 profile. `audio.music` and `audio.effects` each store a level from 0 to 1 and a server-generated `changedAt` timestamp. Older profiles use defaults. The same UpdateAsync worker merges each channel independently with artwork records and other profile fields. Stale cross-server updates cannot overwrite a more recent value. Unacknowledged requests are applied locally and queued for saving, even during a failed initial load. The server validates the channel and bounded level, and echoes the accepted per-connection request ID. Music waits for the profile or an explicit player adjustment before becoming audible. The reserved launcher allows a brief save window, and both places refresh after travel. [Roblox DataStore UpdateAsync](https://create.roblox.com/docs/reference/engine/classes/GlobalDataStore#UpdateAsync)

## Test checklist

1. Build the lobby and arena. With the configured playlists, confirm music plays in each context and painting, countdown and completion tones remain audible. An intentionally empty playlist should still be silent without warnings.
2. Use Options (or the desktop controls) to cycle Music and SFX independently. Open the museum's Audio controls. Mute SFX and confirm the paint and countdown sounds stop without affecting music. Adjust visual effects and confirm the original behavior.
3. In Studio, exercise the local mock profile by leaving and returning to an arena. In a separate development experience with the isolated persistent test store, restart Play using the same account. In the restricted published alpha, set different levels, move between lobby and arena, open the museum, rejoin, and verify both settings and artwork progress are retained. Test an immediate teleport after changing a level.
4. With the two approved tracks in each playlist, check rotation across each track boundary and context changes between lobby, Solo, Duo, Battle and Museum. Replay several puzzles without changing mode, and verify the music continues from its current position. Open and close the museum repeatedly and check that only the intentional fade overlaps tracks.
5. Temporarily revoke permission to a test audio asset in a development-only place, or simulate a failed preload. Confirm the mixer skips it without blocking gameplay and avoids rapid retries. Restore the valid configuration before publishing.
6. In a live phone/tablet test with voice enabled, verify the default music remains quiet enough to hear a partner and paint feedback. Check equal volume options in all modes and confirm the control labels fit in landscape and portrait.
