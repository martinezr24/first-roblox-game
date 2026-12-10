# Duo Mosaic

A two-player cooperative 3D paint-by-number prototype. Two players walk across the same mosaic, each painting a separate set of colors. One pair can play per server; additional players watch until a place opens. There is no matchmaking, saved progress, monetization, or lobby.

## Test with Server & Clients

1. In the project folder run `rokit install` if needed, then `rojo serve`. Connect Studio's Rojo plugin to `localhost:34872` and accept the changes.
2. Stop any existing play test. In Studio's testing mode dropdown, select **Server & Clients**, set **2 clients**, then press **Play** (or F7). Studio opens one server and two client windows.
3. In each client, check the enabled color buttons. They are disjoint: one player has color 1 (49 tiles), the other has colors 2–5 (25 tiles). Select an enabled color and walk onto a matching numbered tile. The tile and shared count should update in both windows; only the painter's personal count should increase. The color-set count tracks completed tiles belonging to that set.
4. Walk onto the other player's color or a tile that doesn't match your selected color: it should remain unchanged. Walk over a completed tile again and confirm neither count increases. Try painting at roughly the same time in both windows.
5. Watch for a subtle tile bloom, small paint sparkles and soft sound on both clients when a tile is painted. Unfinished tiles matching your selected color are tinted; when you finish a color, the server selects your next unfinished color. Finished colors are dimmed. If your set has no remaining colors, no new color is selected.
6. Fill the whole mosaic. Both clients should transition to the overhead view and show confetti and a summary with the puzzle name, active play time, and each contributor's tile count. Click **Play again together** in either client and confirm both boards and counts reset and both cameras return to normal. Walk off your current tile before repainting it.
7. Use **Sound: off** and **Effects: reduced** independently in either client. Sound off silences paint sounds; reduced effects removes tile hints, blooms, particles and confetti and shortens the camera transition. These choices are local to that client and last until it closes; progress and painting are unaffected.
8. Remove or disconnect a test player during a partially completed board. The remaining player should see a waiting message, and painting and the active play timer pause. Add another client to the running session: the new player inherits the vacant color set and the existing board remains intact. Personal counts describe the current player's own contributions; the color-set and shared counts include progress made by previous occupants. The completion summary also lists contributors who left. Test an extra client to confirm it watches until a seat opens.
9. Inspect **View > Output** for server and client errors, and use device emulation or actual devices to check mobile controls and performance. End the session from Studio when finished. Stop Rojo with Control-C.

The color assignments are balanced by tile count. Since color 1 alone accounts for 49 of 74 tiles, 49/25 is the closest possible split without giving both players the same color.

## Project structure

- `src/shared/Puzzles/Axolotl.luau` contains the original 12×12 art and palette; `Axolotl16.luau` adds a background border.
- `src/shared/ColorBalance.luau` finds the closest exclusive color partition by tile count.
- `src/shared/PuzzleState.luau` validates painting and tracks completed tiles independently of networking and UI.
- `src/server/MosaicWorld.server.luau` builds the garden, tiles, numbers, and spawn.
- `src/server/CoopSession.server.luau` owns the pair, validates the color and server-observed position, colors tiles, and broadcasts progress and reset state.
- `src/client/Main.client.luau` displays replicated changes and handles the completion camera; `src/client/Modules/MosaicHUD.luau` renders the palette, settings and completion summary; `MosaicEffects.luau` handles client-only paint effects.

## Effect assets

The soft paint sound uses Roblox's bundled `rbxasset://sounds/volume_slider.ogg`, played quietly with randomized pitch. Paint sparkles use the bundled `rbxasset://textures/particles/sparkles_main.dds`. These are built-in content paths, not third-party uploaded asset IDs; no asset upload is required. If a target Roblox client does not provide a built-in resource, replace its path in `MosaicEffects.luau` with an audio or texture asset that you have permission to use and that is accessible to the experience, then test it on that client.

The elapsed time counts only while both seats are occupied and the mosaic is unfinished. Settings are per-client and reset when the client closes. Effects are decorative; the server remains authoritative over color selection, tile completion, contributions, and restart.

Progress lasts only for the lifetime of the server. If someone disconnects, the board pauses until the vacant place is filled; a replacement inherits the vacant color set. A participant may restart for both players when both are present. The earlier single-player 3D prototype is preserved at Git commit `0203240`.
