# Duo Mosaic

A single-player 3D paint-by-number prototype. Walk on a giant mosaic and color a little axolotl. Multiplayer, saved progress, and matchmaking are not implemented.

## Run in Roblox Studio

1. From this folder, run `rokit install` if needed, then `rojo serve` and leave it running.
2. Open a new Baseplate in Roblox Studio. Connect the Rojo plugin to `localhost:34872` and accept the sync preview.
3. Press **Play** (not Run). The garden and 16×16 canvas are generated at runtime, and your avatar starts beside them.
4. Select a numbered color in the bottom palette. Walk onto a tile with the same number to paint it. On desktop use WASD; on mobile use the standard Roblox movement controls. Incorrect colors leave the tile unchanged.
5. Fill all 74 numbered tiles. The progress counter and bar advance, and the camera moves overhead on completion. Press **Start over** to restore the camera and reset the mosaic. Walk off the tile you are standing on before repainting it.

Try phone and tablet sizes in Studio's device emulator, and verify actual touch controls on a device when possible. In Studio, open **View > Output** if the canvas does not appear or if scripts report errors. Changes to scripts generally require stopping and starting Play again. Press Control-C in the terminal to stop Rojo.

## Project structure

- `src/shared/Puzzles/Axolotl.luau` contains the original 12×12 puzzle and palette; `Axolotl16.luau` adds a background border.
- `src/shared/PuzzleState.luau` handles color selection, validation, progress, and restart, independent of the interface.
- `src/server/MosaicWorld.server.luau` builds the physical garden, tiles, numbers, and spawn.
- `src/client/Main.client.luau` detects the tile beneath the local avatar, colors it locally, and handles the completion camera.
- `src/client/Modules/MosaicHUD.luau` builds the palette and progress display.
- `default.project.json` maps the folders into Roblox; `rokit.toml` pins Rojo.

The tile colors and progress currently exist only on the local client and reset when the session ends. Shared authoritative state and synchronization are future work. The previous 2D prototype is preserved in Git at commit `b4bb1a4` (`First playable board`).

Local place files and generated sourcemaps are ignored by Git. Save Studio's place separately if you add objects there; Rojo manages the mapped source folders.
