# Duo Mosaic

A single-player coloring prototype for a cooperative paint-by-number game. Multiplayer and persistent progress are not implemented yet.

## Layout

- `src/client`: client scripts, synchronized to `StarterPlayer > StarterPlayerScripts > Client`. Name scripts `*.client.luau`.
- `src/server`: server scripts, synchronized to `ServerScriptService > Server`. Name scripts `*.server.luau`.
- `src/shared`: shared modules, synchronized to `ReplicatedStorage > Shared`. Name modules `*.luau`.
- `default.project.json`: maps these folders into the Roblox DataModel.
- `rokit.toml`: pins the project's Rojo version.
- `src/shared/Puzzles/Axolotl.luau`: the 12×12 puzzle and palette. Dots are prefilled background; other characters refer to palette keys.
- `src/shared/PuzzleState.luau`: local selection, validation, progress, and restart logic, independent of the interface.
- `src/client/Modules/PuzzleUI.luau`: programmatically creates and updates the interface. `Main.client.luau` connects the pieces.

## Start developing

1. Open this folder in VS Code. Install the recommended Luau Language Server extension if prompted. Its Rojo sourcemap is generated automatically; make sure `rojo` is on the PATH seen by VS Code. If necessary, launch VS Code from a terminal with that PATH or restart VS Code after fixing it.
2. In a terminal, run `cd ~/Desktop/Roblox/MyFirstGame` and `rokit install` to install the pinned tools.
3. Run `rojo serve` in the project directory and leave it running. The default address is `localhost:34872`.
4. Open Roblox Studio, create a new Baseplate, and open the Rojo plugin from the Plugins tab. Connect to `localhost:34872` and confirm the sync preview. If the plugin is missing, run `rojo plugin install` and restart Studio.
5. Press **Play** to run the LocalScript and show the interface. The UI does not appear in edit mode. Open **View > Output** to check for errors.

## Test the prototype

- Select a numbered color and tap or click a matching numbered square. It should fill and the counter should increase once. Background squares start filled and don't count toward progress.
- Try a different color on a square: it should briefly flash, remain unpainted, and leave the counter unchanged. Tapping a filled square should do nothing.
- Fill all numbered squares to see the completed picture and completion message. **Start over** resets the board, counter, and selected color; progress also resets when the session ends.
- In Studio's **Test** tab, use the device emulator to try a narrow phone, a tablet, and landscape orientation. The page scrolls on shorter screens. Test both mouse clicks and, on a touch device, taps.
- If you change a script while playing, stop and start Play again to test the updated code. Leave Rojo connected so edits sync into Studio.

Edit scripts in VS Code while Rojo is connected. Save Studio's place separately if you add objects there; Rojo only manages the mapped source folders, and local place files are ignored by Git. Stop the server with Control-C.

## Git

Run `git status` to review changes, then `git add .` and `git commit -m "Describe changes"` when ready. Generated sourcemaps, local Roblox place files, and macOS metadata are excluded from Git.
