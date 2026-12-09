# MyFirstGame

A starter Roblox development environment using Rokit, Rojo, VS Code, and Roblox Studio. No game mechanics are included.

## Layout

- `src/client`: client scripts, synchronized to `StarterPlayer > StarterPlayerScripts > Client`. Name scripts `*.client.luau`.
- `src/server`: server scripts, synchronized to `ServerScriptService > Server`. Name scripts `*.server.luau`.
- `src/shared`: shared modules, synchronized to `ReplicatedStorage > Shared`. Name modules `*.luau`.
- `default.project.json`: maps these folders into the Roblox DataModel.
- `rokit.toml`: pins the project's Rojo version.

## Start developing

1. Open this folder in VS Code. Install the recommended Luau Language Server extension if prompted. Its Rojo sourcemap is generated automatically; make sure `rojo` is on the PATH seen by VS Code. If necessary, launch VS Code from a terminal with that PATH or restart VS Code after fixing it.
2. In a terminal, run `cd ~/Desktop/Roblox/MyFirstGame` and `rokit install` to install the pinned tools.
3. Run `rojo serve` in the project directory and leave it running. The default address is `localhost:34872`.
4. Open Roblox Studio, create a new Baseplate, and open the Rojo plugin from the Plugins tab. Connect to `localhost:34872` and confirm the sync preview. If the plugin is missing, run `rojo plugin install` and restart Studio.
5. Open **View > Explorer** and **View > Output** in Studio. Confirm `ServerScriptService > Server > SyncTest` exists, then press Play. Output should show `Rojo sync test: server script is running!` Stop the test, edit and save the message in VS Code, and play again to verify the change synchronized.

Edit scripts in VS Code while Rojo is connected. Save Studio's place separately if you add objects there; Rojo only manages the mapped source folders, and local place files are ignored by Git. Stop the server with Control-C. You can remove the test script after verifying the setup.

## Git

Run `git status` to review changes, then `git add .` and `git commit -m "Describe changes"` when ready. Generated sourcemaps, local Roblox place files, and macOS metadata are excluded from Git.
