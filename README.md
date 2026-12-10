# Duo Mosaic

A cooperative 3D paint-by-number game. Players meet on Mosaic Island, join the Classic Duo queue, and choose a puzzle in a private pair arena. Matchmaking and painting run in the same Roblox server.

## Test in Roblox Studio

1. Run `rojo serve` in this folder and connect Studio's Rojo plugin. Stop the old playtest. Select **Server & Clients** with **2 clients** and press **Play**.
2. In both clients follow the mint path past the fountain to the Classic Duo paintbrush arch. Use **Open matchmaking**. In client A, select **Find a Partner**, hide the menu, and walk around. The queue chip should remain visible and the timer should advance. Reopen it and cancel. Join from B alone and verify A stays in the plaza.
3. Join from A again. Both clients should see **Partner found** and open the puzzle gallery for the same arena. Choose a puzzle, ready up, paint, then return to the plaza from either client. Both players should return and the arena should be removed.
4. With both players in the lobby, open **Play with a Friend** in A and invite B by their Studio username. Try declining, then invite again and accept in B. A pair should form only on acceptance. This feature invites available players in the same lobby, including simulated players.
5. Restart with **4 clients**. Queue A and B for Find a Partner, then queue C and D. Choose different puzzles and verify that votes, paint, effects, progress, and returning to the plaza stay within each pair. Try arranging one pair through an invitation while the other uses Find a Partner.
6. In a separate run, queue one client and close it. Join with another client and verify it waits for a live partner. Repeat with an outstanding invitation and then with an active pair. A pending invitation should end when either party leaves, and an active pair's remaining member should return to the plaza. Inspect Workspace for abandoned arena models and check server and client Output.

The local arena host has four slots. A compatible group waits in the queue if all slots are occupied.

## Path to global matchmaking

- `ModeConfig` defines the required player count. `LocalQueue` holds timed tickets and proposes groups. `LobbyParties` owns consent, expiration, and cancellation for invitations. `Matchmaking` validates membership and routes eligible groups to a session host. The local host in `CoopSession.server.luau` assigns arenas and handles return and cleanup. `PaintingSession` runs the existing painting rules and gallery.
- For multiple public lobby servers, replace server-local Player references at the queue boundary with user IDs, origin server IDs, party IDs, and ticket IDs. Add a MemoryStore adapter with ticket expiry, cancellation records, and claim/acknowledge operations. Queue reads temporarily lease tickets, so use an idempotent match ID to handle retries and avoid duplicate assignments. See [Roblox Memory Store queues](https://create.roblox.com/docs/cloud-services/memory-stores/queue).
- Replace the local host with a coordinator that reserves a gameplay server and gives each origin lobby server the same destination. Track in-flight matches and recover from failed transfers before removing tickets. Validate arriving players against a server-side match record. The gameplay place can reuse the puzzle catalog, state modules, and `PaintingSession`. See [Roblox teleporting between places](https://create.roblox.com/docs/projects/teleport).

Color assignments are calculated from the number of tiles per color. A color belongs exclusively to one player, so exact equality is not always possible; the original axolotl's dominant color produces a 49/25 split.

## Add a puzzle

Each `ModuleScript` under `src/shared/Puzzles` is discovered automatically when a new server starts. Create a uniquely named `.luau` file returning a table, for example:

```luau
return {
    name = "My Mosaic",
    difficulty = "Easy", -- Easy, Medium, or Hard
    width = 4,
    height = 4,
    background = Color3.fromRGB(225, 241, 232),
    colors = {
        { key = "1", name = "Pink", color = Color3.fromRGB(255, 186, 199) },
        { key = "2", name = "Rose", color = Color3.fromRGB(232, 116, 145) },
    },
    rows = {
        ".11.",
        "1221",
        "1221",
        ".11.",
    },
}
```

A `.` is prefilled background; every other character maps to a palette key and must be painted. Width and height may independently range from 4 to 32. Provide exactly `height` rows of exactly `width` single-byte characters; use 2–8 distinct uppercase letters or digits as palette keys, and use each color at least once. Provide a `Color3` for the background and every named color. The current collection uses 12×12 for Easy, 20×20 for Medium, and 32×32 for Hard; custom dimensions are supported within the bounds. Keep large puzzles and color counts modest for mobile play. Restart the Studio play session after adding a module so both server and clients load the same catalog.

The catalog validates each module before adding it, reports invalid definitions in Studio Output, and excludes them from selection. The original axolotl keeps its existing `size = 12` field as a shorthand for equal width and height.

## Customize Mosaic Island

In a Studio playtest, expand `Workspace > MosaicIsland` to inspect the generated groups. `Shoreline` contains the ocean, beaches and hills. `FountainPlaza` sits at the center. The two-brush Classic Duo arch is just north of the fountain, with Solo Studio and Time Attack to the west, Mosaic Battle to the east, and Mosaic Museum and Leaderboards to the south.
Use Studio's Move tool and Properties panel during Play to preview changes. To keep a change after stopping, copy the position, size, or color into the Rojo source and play again.

- Edit `MosaicIsland.luau` to move destinations in `RESERVES`, change the `duoLandmark` layout, alter the shoreline, or adjust daylight.
- Edit the palette in `IslandGeometry.luau` for shared colors. Path colors are supplied at each path call. `IslandDecor.luau` contains the reusable props, including framed pixel art that reads puzzle definitions directly.
- The generator supplies sea air when there is no Atmosphere in Lighting. To art-direct the haze or use a custom sky, add an Atmosphere or Sky to Lighting in the Studio place and save the place.

## Project structure and assets

- `src/shared/Puzzles/`: the ten separate puzzle definitions.
- `src/shared/PuzzleCatalog.luau`: automatic discovery and validation.
- `src/shared/ColorBalance.luau` and `PuzzleState.luau`: exclusive color balancing and puzzle state independent of UI.
- `src/server/Modules/MosaicIsland.luau`: the island layout, lighting, plaza, Classic Duo landmark, and future destinations.
- `src/server/Modules/IslandGeometry.luau` and `IslandDecor.luau`: geometry, paths, signs, palette, and art props.
- `src/server/CoopSession.server.luau`: matchmaking setup, local arena host, session routing, and cleanup.
- `src/server/Modules/PaintingSession.luau`: one pair’s server-authoritative choices, readiness, progress and painting.
- `src/server/Modules/MosaicWorld.luau`: a separate arena and variable-size board for each pair; one surface GUI renders its numbers.
- `src/client/`: responsive `PuzzleGallery.luau`, camera, local presentation and settings. Gallery cards are a view of catalog entries and definitions; their thumbnails merge adjacent same-color pixels into rectangles to limit UI objects.

The paint sound uses Roblox's bundled `rbxasset://sounds/volume_slider.ogg`; sparkles use `rbxasset://textures/particles/sparkles_main.dds`. No third-party asset upload is required. If a target client does not provide a built-in resource, replace its path in `MosaicEffects.luau` with an asset you have permission to use and which the experience can access. Settings are local and reset when the client closes. Effects never decide whether a tile is painted.
