# Duo Mosaic

A cooperative 3D paint-by-number prototype for one pair per server. Players choose a shared puzzle, both ready up, then walk over their assigned colors. The server owns the round and tile state. Extra players watch until a seat opens; there is no public matchmaking, monetization, or persistent progression.

## Test with two players

1. Run `rokit install` if needed, then `rojo serve` in this folder. Connect Studio's Rojo plugin to `localhost:34872` and accept the changes. Stop any existing play test.
2. In Studio's testing mode dropdown select **Server & Clients**, set **2 clients**, and press **Play** (F7). One server and two client windows open.
3. Use the gallery's **All**, **Easy**, **Medium**, and **Hard** filters, then scroll the cards. Each preview is generated from the actual puzzle definition. Select different cards in the two clients: your pick and your partner's pick should have different outlines and labels. Select the same card to see **Both selected** and the matched status. Press **Ready to paint together** in each client. The round starts only when both players have made the same choice and are ready. Changing a choice clears both ready states; either player can cancel their readiness.
4. Try **Little Axolotl** or **Cozy Cat** (Easy, 12×12), **Berry Cupcake** or **Mountain Morning** (Medium, 20×20), and **Little Fox**, **Koi Pond**, or **Sunset Lake** (Hard, 32×32). Choose colors and walk across matching numbered tiles. Each client's palette contains its assigned colors; both see the same tile and progress changes. Attempt the other player's colors and revisit completed tiles to verify the server rejects invalid or duplicate painting.
5. Complete a puzzle. The HUD should disappear briefly during the overhead camera reveal, then show the name, active time, contributions, confetti, **Replay this puzzle**, and **Choose another puzzle**. Either option returns both players to selection; both must ready again. Play at least two rounds of different sizes in the same session and confirm there is only one `Board_*` model under `Workspace > DuoMosaicWorld` while playing.
6. Toggle **Sound** and **Effects** independently on both clients. Reduced effects disable tile hints, blooms, particles, and confetti and shorten the camera transition. Test phone and tablet device profiles and actual devices where possible, especially the 32×32 board.
7. In the **All** filter, have both players choose **Mystery puzzle** and ready up. The server randomly selects a valid puzzle from the full catalog only after both are ready. Mystery mixed with a specific puzzle does not match. Repeat using phone and tablet screen sizes, including landscape; the gallery should resize and scroll while the readiness controls remain accessible.
8. Disconnect a player mid-round: painting and the active-time clock should pause. A replacement inherits that seat's color set and existing progress. During puzzle selection, disconnecting clears ready states. Inspect **View > Output** in server and clients for errors. End the test from Studio and stop Rojo with Control-C.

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

## Project structure and assets

- `src/shared/Puzzles/`: the ten separate puzzle definitions.
- `src/shared/PuzzleCatalog.luau`: automatic discovery and validation.
- `src/shared/ColorBalance.luau` and `PuzzleState.luau`: exclusive color balancing and puzzle state independent of UI.
- `src/server/Modules/MosaicWorld.luau`: garden and variable-size physical board; one shared surface GUI renders all numbers.
- `src/server/CoopSession.server.luau`: shared selection, readiness, round lifecycle, validated painting, and synchronization.
- `src/client/`: responsive `PuzzleGallery.luau`, camera, local presentation and settings. Gallery cards are a view of catalog entries and definitions; their thumbnails merge adjacent same-color pixels into rectangles to limit UI objects.

The paint sound uses Roblox's bundled `rbxasset://sounds/volume_slider.ogg`; sparkles use `rbxasset://textures/particles/sparkles_main.dds`. No third-party asset upload is required. If a target client does not provide a built-in resource, replace its path in `MosaicEffects.luau` with an asset you have permission to use and which the experience can access. Settings are local and reset when the client closes. Effects never decide whether a tile is painted.
