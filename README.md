# Duo Mosaic

Walk across a giant mosaic and paint it with a friend. From Mosaic Island, tap **Play** or visit a physical destination. Your completed artwork appears in the Mosaic Museum.

## Run the two Rojo projects

```sh
rokit install
rojo serve lobby.project.json --port 34872
rojo serve arena.project.json --port 34873
```

Run the two serve commands in separate terminals if you want both projects running at once. Open a separate Studio place for each and connect the Rojo plugin to its matching port. Alternatively, build standalone place files and open them in Studio:

```sh
rojo build lobby.project.json -o Lobby.rbxl
rojo build arena.project.json -o Arena.rbxl
```

The default Rojo project is an alias for the lobby, so `rojo serve` still works. Use fresh test place files for the first sync. Existing saved places from before the split can contain a legacy `ServerScriptService.Server` folder. Check that only the new entry point runs before testing or publishing.

## Play with a friend

Open **Play** anywhere in the lobby. **Play with a Friend** lists available people in this server by display name and username. Tap a name to send a 30-second invitation. Acceptance queues the two players as one complete Classic Duo. They never need a third player to make a match. A full local host keeps the pair together until a slot opens. **Find a Partner** uses the same lobby's public queue. **Paint Solo** opens the existing Solo Studio gallery. A player waiting alone can choose **Leave queue and paint solo**.

Solo and Classic Duo launch directly from the lobby with the usual loading feedback. Each player has a fixed seat position at the canvas entrance. Every new board and replay returns them to that position, locks character movement, and starts a single three-second get-ready countdown once all characters are present. Players may select colors while locked. At Paint! the server restores movement and starts the elapsed clock. The countdown restarts if a character respawns before painting. Sound settings control the countdown tones. Studio uses the same board countdown.

After the reveal, open **View results** to see the finished artwork, shared tile count, completion time and your collection progress. Each partner can choose **Play again** or **Replay puzzle** when ready, or cancel their choice. When both opt in, the same arena opens puzzle selection. If both request replay, the completed puzzle is preselected. Agree on a picture and ready up as before. **Return to lobby** returns the pair. Invited partners can browse the museum independently and use **Play with [name] → Paint together** when both are ready. Use **Leave party** to play independently. A random match ends at the plaza.

### Local social and onboarding tests

Use the lobby project with Studio's default mock storage. Test in portrait and landscape, including a short phone screen.

1. **New player.** Open Play from spawn. Check the friend action is first, then choose Paint Solo. Start the recommended Easy puzzle, Cozy Cat. Move, pick a palette color, then walk over its matching tile. The hints should advance with your actions and disappear after painting. Check the actual paint controls and tile feedback throughout.
2. **Skip and return.** Start a fresh mock server, tap **Skip tips** while painting and leave the board unfinished. Reopen Solo or join a Duo. The tips stay dismissed and the unfinished picture earns no credit. With the [isolated persistent test store](#test-progression-across-sessions), repeat after restarting Play with the same user ID. Anyone with previous artwork also bypasses onboarding.
3. **Invite lifecycle.** Start three clients. A invites B. Try a conflicting invitation from C, decline on B, cancel from A, and let a fresh invitation expire. Check both sides after each action. Have C wait in Find a Partner while B accepts A. A and B should share one gallery and C should still be waiting. Try switching C directly to Solo.
4. **Continue together.** Complete a new picture. Check the museum announcement, collection count and percentage on both clients. Choose another together, replay, then return to the plaza. Have A request another session and cancel readiness. Have both confirm, then return again. Leave the party and confirm Solo, invitations and public matchmaking are available again.
5. **Interruption.** Disconnect during a pending invitation, during painting and after returning in a party. Check the remaining player can start another activity. Test the arch and Solo easel as alternate entry points. Use two independent pairs to check that voting, tips, and progress stay private to each session.

### Published-experience checks

- **Native invitations.** Use two eligible Roblox accounts in the Roblox app with access to the same published test experience. Choose **Play with a Friend → Invite Roblox friends**. Test closing the native prompt and sending an invitation. The client checks SocialService availability and handles failures. The recipient's launch data only suggests the inviter in the local roster. Tap that row and accept the in-game invitation to confirm the party. If Roblox sends the recipient to a different server, join the same lobby first. Studio can test the local roster and fallback. Native delivery and launch data require a real client test. [Roblox invitation prompts](https://create.roblox.com/docs/production/promotion/invite-prompts)
- **Reserved return.** With both places configured for reserved launch, have an invited pair return together. The arena writes a short-lived server roster and sends its lookup key with the group. The lobby checks the source experience, place, roster membership, expiration and availability of both players. A party is restored only if both arrive in the same lobby within the return window. A split transfer, service outage or late arrival may require a new invitation. Check a failed transfer and verify both players can recover. Studio previews stay local. [Roblox teleport testing](https://create.roblox.com/docs/projects/teleport)

## Test Solo Studio in Roblox Studio

1. Open the lobby project and press **Play**. Follow the blue path west to the framed easel and use **Browse puzzles**. Use the difficulty filters to try **Cozy Cat** (Easy), **Bumble Bee** (Medium), and **Koi Pond** (Hard). Choose **Start painting** and confirm the arena opens without waiting for a partner.
2. Walk across tiles using different colors. Confirm all puzzle colors are assigned to you, only matching tiles clear, and the percentage and elapsed timer update. Finish an Easy puzzle and check the overhead reveal and solo results. Replay it and verify the board and timer reset. Try **Paint another mosaic**, then **Return to plaza**.
3. Run **Server & Clients** with three clients. Start Solo on one client and form a Classic Duo on the other two. Check that paint, progress, and completion stay in their own arenas. Return the solo player to the island while the duo keeps playing, then repeat with the duo returning first. While queued or responding to an invitation, the Solo Studio prompt should direct the player to clear that activity before opening the solo gallery.
4. Use Studio's device emulator in portrait and landscape. Tap the Solo Studio prompt, scroll the gallery, change difficulty, start a round, and use the movement control and palette. Check that the percentage, clock, and completion actions stay readable on a small viewport.
5. To test the standalone arena with one client, set `StudioArenaMode = "Solo"` in `PlaceConfig.luau` and open the arena project. The preview starts the configured `InitialPuzzleId` immediately. Restore `"ClassicDuo"` to preview the two-player flow.

## Test Mosaic Battle with four Studio clients

1. Sync the lobby project and start **Server & Clients** with four clients. Go east from the plaza to the crossed paintbrushes and open **Mosaic Battle**. Queue two clients as single players. On a third client, choose **Queue with a Friend**, invite the fourth, and accept on that client. Confirm the party shares a team. Repeat with four singles and, separately, with two parties.
2. Check that Coral and Sky face identical Easy or Medium boards from equally distant starting positions. Move during the countdown and confirm nobody can paint until it ends. Select any color, paint matching tiles, and confirm both teams see the same clock and percentages. Try crossing the clear divider or painting the other team's board.
3. Finish a board to check **Victory** and **Defeat** with all four contributions. To test the timeout quickly, set `BattleRoundSeconds = 15` in `src/server/Infrastructure/PlaceConfig.luau` and restart the playtest. Let time expire once with one team ahead and once with equal counts. A lead wins and equal counts draw. If both teams finish on the same server update, the round also draws.
4. Vote for a **Rematch** from each client. The next round starts after all four vote and keeps the same teammates. Disconnect or return to the plaza from one client during a round and check that the other team wins by forfeit. The remaining players can read the result and return individually. Test that a Battle and a separate Solo or Duo can progress without affecting each other when enough clients are available.
5. Check the results, team bars, palette, and countdown in the device emulator. For a standalone arena preview, set `StudioArenaMode = "MosaicBattle"` and start the arena project with four clients. Restore the timer and preview settings after testing.

The default time limit is 180 seconds. Battle uses the same server-side board and walk-to-paint logic as Solo and Duo. The queue fills contiguous team slots so a two-person ticket stays together. Both launchers carry the same server-selected puzzle and ordered roster into the session. Battle runs separate boards and raycast filters for each team, with a shared server clock. Each board uses a single number surface and the existing lightweight painting effects.

## Test Classic Duo in Roblox Studio

1. **Lobby with two clients.** Choose **Server & Clients**, set **2 clients**, and press **Play**. From the arch, test a public queue match and a friend invitation. Cancel while the other player waits, try declining an invitation, then form a pair. Pick a puzzle, ready up, paint, and return both players to the plaza.
2. **Lobby with four clients.** Form two pairs and choose different puzzles. Check that votes, paint, effects, and progress stay within each pair. Disconnect a queued player and confirm that they are removed. Disconnect a player in an arena and confirm that only its partner returns to the plaza.
3. **Arena with two clients.** Open the separate arena place and start **Server & Clients** with **2 clients**. The first player waits and the server creates a preview match when both arrive. Verify the initial puzzle selected in both galleries, vote changes, readiness, painting, completion, and replay. **Return to plaza** ends the preview. **Start another preview** creates a new match within the Studio arena place.
4. **Reserved-server integration after publishing is authorized.** Use two accounts with access to the same test experience in the Roblox app. Pair from the lobby, confirm both arrive in one reserved arena, and return together. Test a direct arena join, a member leaving during arrival, and a failed return. The source lobby releases a failed launch after the old handoff is invalidated or expires, and a failed return offers a retry. Studio always uses local launch or arena preview. [Roblox teleport testing](https://create.roblox.com/docs/projects/teleport)

### Compare Shared and Assigned palettes

1. Set `StudioClassicDuoPalette = "Shared"` in `src/server/Infrastructure/PlaceConfig.luau` and start a fresh two-client Studio playtest. Pair up and both choose **Little Axolotl**. Select the same color, paint different matching tiles, then step onto the same unfinished matching tile from different sides. The team total and one player's contribution should increase once for that tile. Walk onto a tile with the wrong selected color and confirm it stays unpainted.
2. Move both players to different tiles with the same selected color. Finish the last tile of that color and verify both palettes dim it and advance anyone who had it selected. Check that the two individual tile counts add up to the team total.
3. Stop the playtest, set `StudioClassicDuoPalette = "Assigned"`, and start a new two-client session with the same puzzle. Each player should have a different usable set of colors. Try selecting and painting with a color assigned to the other player. The HUD still counts each player's actual contribution. Compare how often each player waits, changes colors, or helps the other finish.

The setting applies to Classic Duo in both Studio projects. Live servers use the Shared default from `ModeConfig`. Assigned uses the original two-player color split based on tile counts.

## Set up the Roblox places later

1. Use Mosaic Island as the start place of one Roblox experience. In Studio, open the arena build and choose **File → Publish As**, select the same experience, and choose **Add as a new place**. Keep the experience private while you test. [Roblox place setup](https://create.roblox.com/docs/production/publishing/publish-games-and-places)
2. In the Creator Dashboard, open the experience's **Places** page and copy each numeric **place ID**. Supply `LobbyPlaceId` and `ArenaPlaceId` in `src/server/Infrastructure/PlaceConfig.luau`. `InitialPuzzleId` is the case-sensitive puzzle module ID selected by default in the gallery and used by a Studio Solo arena preview. It must exist in both builds.
3. Keep `Launcher = "Local"` for local development. When ready to test reserved servers, set `Launcher = "Reserved"`, rebuild both from the same revision, and publish each build to its designated place. Keep the start place set to the lobby. In the experience's place access settings, use **Secure within universe only** when available to require server-initiated teleportation to the arena. [Roblox place access and teleport settings](https://create.roblox.com/docs/projects/teleport)

## Match launch and admission

The lobby owns invitations and the in-memory queue. Both launchers implement `get(player)` and `start(mode, members, puzzleId?)`. A successful start claims each player before asynchronous work. The local launcher starts a painting session immediately. The reserved launcher also accepts an optional fourth argument identifying an invited Duo. It writes an ephemeral admission record and uses that record's server-generated match ID as the reserved server ID. Synchronous and asynchronous teleport failures are handled, and locks guard against duplicate launch attempts. Queue tickets stay local. [Roblox reserved server routing](https://create.roblox.com/docs/projects/teleport-private-servers)

The arena looks up the record by its server's private server ID. The record contains a version, match ID, mode, initial puzzle, ordered user IDs, source and destination place IDs, and admission deadline. The arena checks Roblox's server-reported origin and verifies all participants before it atomically claims the record for its own job. The session never reads match configuration from client data or teleport payloads. The server sends a correlation nonce solely to identify outbound teleport failure callbacks. The admission record expires after two minutes and unfinished boards stay in the session. Completed artwork uses the separate player store. [Roblox MemoryStore hash maps](https://create.roblox.com/docs/cloud-services/memory-stores/hash-map)

The shared mode registry derives player count from team count and team size. Solo and Classic Duo use the full Shared palette by default. `ColorAssignment` grants the full palette to every seat under Shared. Assigned keeps the existing two-player partition, which balances work by tile counts where the puzzle permits. Both modes use the same arena lifecycle and walk-to-paint logic. The server records when each board becomes playable and freezes the elapsed duration when the last tile is painted. Solo and Classic Duo send each finished round to the progression service.

## Visit the Mosaic Museum

From the plaza, follow the gold path south to the framed axolotl beneath the mint roof. Tap **View my art** or use the proximity prompt. Use the arrows when multiple collections contain artwork. Select a card for its details and tap the collection name to go back. The × closes the museum. A party invitation takes priority and closes the view.

The green tile counts unique pictures and the pink tile counts finished rounds. Each themed collection has its own progress bar. Uncollected pieces show a placeholder. A collected card opens a larger preview, first completion date in UTC, total finishes, and separate Solo and Classic Duo best times. A dash indicates a mode with no recorded finish. Empty collections stay hidden.

### Test the museum in Studio

| Scenario | Expected result |
| --- | --- |
| Fresh mock profile | Start lobby Play with the default settings and open the museum. Check the invitation to paint, 0/10 collected, zero rounds, 0% Starter progress, and an uncollected card. |
| First picture | Finish Cozy Cat in Solo. After the reveal and successful save, verify **Added to your museum!** and 1/10 collected. Return to the plaza, open the museum, and inspect the picture, date, one round, and Solo best. |
| Replay | Replay Cozy Cat. Expect **Mosaic complete!**, two rounds, one unique picture, the original date, and the faster Solo time. Complete another picture and verify 2/10 and 20%. Leaving an unfinished board earns nothing. |
| Two partners | Start a fresh two-client server. Have A complete Cozy Cat solo. Pair A and B and finish Cozy Cat together. Only B receives the first-time announcement. A has two rounds and both times. B has one round and a Duo time. Both have one collected picture. Finish a new picture together and check both receive the announcement. |
| Reload and refresh | Use the [persistent Studio test store](#test-progression-across-sessions). Rejoin with the same account and compare dates, counts, and times. In an authorized reserved-server test, finish in the arena and return immediately. An open museum should refresh after a delayed write. |
| Mobile and navigation | Rotate between portrait and landscape, scroll to the last card, open it, return to the scrolled grid and close. Check the prompt, invitation handling, Solo selection, Duo voting and replay. |

`MosaicMuseum.luau` builds only the current collection or selected picture while open. `ArtworkUI.luau` shares thumbnail rendering and progress calculations with the gallery and results panel. The museum reads the existing profile snapshot. It writes no separate collection inventory. The server checks proximity and lobby availability before opening the view.

## Persistent artwork and records

Both places run `src/server/Infrastructure/PlayerData.luau`. A profile belongs to one user under the key `user_<UserId>`. Servers in the same experience use the same store. The in-memory Studio mock is the default. [Roblox data stores](https://create.roblox.com/docs/cloud-services/data-stores)

| Environment | Storage | Lifetime |
| --- | --- | --- |
| Studio with `StudioUseTestDataStore = false` | Isolated table inside that server | Survives another round, a return to the plaza, or a rejoin to the same running server. Stopping the server resets it. |
| Studio with `StudioUseTestDataStore = true` | `DuoMosaic_StudioTest` | Persists across Studio sessions with API access, the same experience and the same user ID. |
| Roblox servers | `DuoMosaic_Progress` | Persists across joins and places in the experience. The Studio setting has no effect here. |

### Profile version 1

Illustrative data for a player who first finished Cozy Cat with a partner, then finished it solo

```luau
{
    version = 1,
    puzzles = {
        CozyCat = {
            firstCompletedAt = 1797500000,
            firstPartnerUserId = 12345,
            count = 2,
            bestSeconds = { Solo = 103.2, ClassicDuo = 79.6 },
        },
    },
    receipts = { ["matchA:1"] = 1797500000, ["matchB:1"] = 1797500200 },
}
```

The optional profile flag `tutorialDismissed` is saved through the same retry worker when a player skips or finishes the tips. Only a seated player on an active Solo or Duo board can request dismissal. The preference never adds a puzzle record, receipt or best time.

New records also store a server-only optional `discoveryToken` identifying the first accepted round. A retry after an ambiguous save preserves this token. Existing version 1 records without a token already count as collected. The first timestamp uses Unix seconds. A Solo first finish omits the partner ID. Each puzzle's count covers both modes. Sum the counts for lifetime finishes. A collection's percentage uses distinct completed puzzle IDs divided by its playable catalog size. Replays improve times and increment counts without advancing that percentage. The gallery displays the current mode's best when available and labels the other mode's time when it is the only one recorded. Filters affect the cards and leave the collection total intact.

The server checks the last painted tile in `PaintingSession`, freezes elapsed seconds, and queues one result per active participant. Both Duo partners qualify regardless of contribution split. Only completed Solo and Classic Duo boards enter this path. The client receives its own completed IDs, first completion timestamps, counts, best times, save status, and the last confirmed round outcome. Client actions cannot submit a result, time, or purchase. Completion has no effect on the catalog's Free access policy. Future permanent grants and temporary host access belong to separate authorization checks.

### Saving and recovery

- Each user has one background worker. A successful uncached read of a missing key creates an empty in-memory profile. A failed read, unsupported schema, or invalid record keeps the player in retry status. The server queues finishes while the player continues painting and waits for a valid load before writing.
- `ProgressProfile.merge` applies queued results to the latest value inside `UpdateAsync`. It preserves other fields, the earliest timestamp and partner, and each mode's minimum duration. A match ID plus round number identifies a finish. Receipts expire after 24 hours, and older queued results are rejected to prevent double counting. Each partner saves independently. [Roblox UpdateAsync](https://create.roblox.com/docs/reference/engine/classes/GlobalDataStore#UpdateAsync)
- Retry delays grow from one to 30 seconds during play. The results panel and gallery show pending saves. A reserved arena waits up to six seconds for outstanding saves before returning players. In Classic Duo, if artwork remains unacknowledged, the pair receives a **Retry return to lobby** button and the existing worker continues saving. Retrying returns the remaining group after artwork is acknowledged. This protects against ordinary save delays while the arena remains alive. For arrivals from the reserved arena, the lobby checks again after 8 and 32 seconds. Opening the museum in a reserved-launch lobby also requests a refresh, limited to one per five seconds. A stale read cannot replace a newer local save.
- Departing players get up to 25 seconds of background retries. Shutdown waits up to 25 seconds for outstanding work across users. Output reports failed and unconfirmed writes. A server crash or a prolonged outage can lose queued results. Confirmed records are never replaced by a cached profile on exit.

### Test progression across sessions

1. **Local mock.** Leave `StudioUseTestDataStore` false in `src/server/Infrastructure/PlaceConfig.luau`. Open lobby Play. Finish Cozy Cat in Solo. Reopen the gallery and check the collected badge, Solo best, and Starter at 1/10 (10%). Filter by Hard and back. Replay slower and then faster. The count of distinct pictures stays at one and the best only improves.
2. **Two clients.** Start Server & Clients. Finish a Solo picture on one client, return to the island, then complete that picture together in Classic Duo. Both clients see the Duo best. The first player retains their Solo best. Choose another puzzle before finishing and verify no credit. Reopen the gallery after returning to the lobby. Stop and restart the mock server to verify isolation.
3. **Persistent test.** Use an existing private test experience with Studio API access enabled. Set `StudioUseTestDataStore` true in the local test configuration, restart Studio Play, and finish a puzzle. Wait for the collected badge, stop Play, and start again with the same user ID. Verify the record loads. Repeat in the arena preview and lobby belonging to that same experience. Studio multiplayer test IDs can differ from solo Play IDs. Restore the default false setting afterward. [Studio API access](https://create.roblox.com/docs/cloud-services/data-stores#enable-studio-access)
4. **Inspect the test profile.** In Studio's server Command Bar during a persistent test, use the read-only snippet below. Compare `count`, `firstCompletedAt`, and `bestSeconds` before and after a replay. A repeated result screen should never increment the count. Allow a few seconds for read caching.
5. **Failure recovery.** With the test store selected and API access disabled in the private test experience, confirm the retry indicator and that painting still works. Restore access and restart. Previously saved records should still be present. A pending result needs a successful save before shutdown to survive.

```luau
local store = game:GetService("DataStoreService"):GetDataStore("DuoMosaic_StudioTest")
for _, player in ipairs(game:GetService("Players"):GetPlayers()) do
    print(player.UserId, store:GetAsync("user_" .. player.UserId))
end
```

## Browse and test collections in Studio

Both places share `src/shared/CollectionRegistry.luau`, `PuzzleCatalog.luau`, and the puzzle modules. The server sends playable entries to the same gallery in Solo and Classic Duo. The gallery groups that list by collection and creates cards only for the open group. The Puzzle Collections header shows a pastel tab for each playable collection with its access, collected count, and percentage. Swipe the tab row to see additional collections. Browsing changes only the local view. The selected picture stays in the footer until you pick another.

1. **Solo Studio.** Start lobby Play and open **Browse puzzles**. Expect Starter Collection with 10 puzzles and one Free tab. All, Easy, Medium, and Hard should show 10, 3, 4, and 3 pictures respectively. Select Cozy Cat, start painting, finish, replay, and choose another picture. Check portrait and landscape scrolling, thumbnails, and footer controls in the device emulator.
2. **Classic Duo.** Run two lobby clients, invite and accept, then repeat via public queue. Select different pictures and check that both players see the two votes. Agree on one, ready one player, and change a filter. Readiness should persist. Change a vote and confirm readiness clears for both. Agree again and ready both to start the same board. Try replay and Mystery. Mystery is available under All in Duo and draws from the full playable list. It never counts toward collection totals.
3. **Second collection.** In a disposable local test copy, duplicate CozyCat as TestKitten, set its display name to Test Kitten and its collectionId to `cute_animals`. Restart Play. Use the collection tabs to switch between Starter and Cute Animals. Check that Hard shows an empty result in Cute Animals and All restores its one card. In Duo, have one player browse away while the other votes. Confirm the page stays put and the footer identifies the off-page selection. Match on Test Kitten and start. Repeat in the standalone two-client arena preview. Discard the test copy afterward.

## Add a collection

Add a row to the definitions in `src/shared/CollectionRegistry.luau`. For example, a future free group could use

```luau
{
    id = "ocean_friends", name = "Ocean Friends", order = 50, access = "Free",
    description = "Paint a reef full of colorful sea life.",
},
```

Use a unique lowercase ID starting with a letter. Digits and underscores are allowed after the first letter. Lower order values appear first, with ID breaking ties. Change the display name freely and keep the ID stable. Membership comes from each puzzle's `collectionId`. Empty groups stay hidden. Cute Animals, Sweet Treats, and Dreamy Landscapes already have placeholder definitions with Free access. Review that classification before adding content.

The accepted classifications are `Free`, `Premium`, and `Earnable`. Only Free entries currently enter the playable catalog. Both `Catalog.get(id)` and `Catalog.list()` use this restriction, including direct selection, replay, and Mystery. `Catalog.collections()` returns ordered groups with a collection definition and its puzzles. Pass a server list to group just those entries. Keep `InitialPuzzleId` in a free collection. See the [roadmap](docs/ROADMAP.md) for future ownership and hosted access.

## Add a puzzle

Each `ModuleScript` under `src/shared/Puzzles` is discovered automatically when a new server starts. Create a uniquely named `.luau` file returning a table, for example:

```luau
return {
    collectionId = "starter",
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

The case-sensitive file stem becomes the permanent puzzle ID. Keep it stable, even if you change the display name. The ID `__DUO_MYSTERY__` is reserved. Optional `competitiveEligible` accepts a boolean for future rotation rules. Existing Battle selection still uses difficulty.

The catalog validates each module before adding it, reports invalid definitions in Studio Output, and excludes them from selection. The original axolotl keeps its existing `size = 12` field as a shorthand for equal width and height.

## Customize Mosaic Island

In a Studio playtest, expand `Workspace > MosaicIsland` to inspect the generated groups. `Shoreline` contains the ocean, beaches and hills. `FountainPlaza` sits at the center. The pink path leads straight north from spawn to Classic Duo. Solo Studio sits west, Mosaic Battle east, and the Mosaic Museum entrance south. The fountain sits in the southwest garden.
Use Studio's Move tool and Properties panel during Play to preview changes. To keep a change after stopping, copy the position, size, or color into the Rojo source and play again.

- Edit `MosaicIsland.luau` to move destinations in `DESTINATIONS`, change the `duoLandmark` layout, alter the shoreline, or adjust daylight.
- Edit the palette in `IslandGeometry.luau` for shared colors. Path colors are supplied at each path call. `IslandDecor.luau` contains the reusable props, including framed pixel art that reads puzzle definitions directly.
- The generator supplies sea air when there is no Atmosphere in Lighting. To art-direct the haze or use a custom sky, add an Atmosphere or Sky to Lighting in the Studio place and save the place.

## Project structure and assets

- `src/shared/Puzzles/`: the ten separate puzzle definitions.
- `src/shared/CollectionRegistry.luau` holds collection definitions.
- `src/shared/PuzzleCatalog.luau` discovers, validates, and groups playable puzzles.
- `src/shared/ColorBalance.luau` and `PuzzleState.luau`: exclusive color balancing and puzzle state independent of UI.
- `src/server/Lobby/MosaicIsland.luau`: the island layout, lighting, plaza, Classic Duo landmark, and future destinations.
- `src/server/Lobby/IslandGeometry.luau` and `IslandDecor.luau`: geometry, paths, signs, palette, and art props.
- `src/server/Lobby/Lobby.server.luau`: the lobby entry point and launcher selection.
- `src/server/Gameplay/PaintingSession.luau`: server-authoritative choices, readiness, timing, progress, and painting for Solo and Classic Duo.
- `src/server/Gameplay/MosaicWorld.luau`: a separate arena and variable-size board for each session; one surface GUI renders its numbers.
- `src/server/Arena/Arena.server.luau`: server admission, Studio preview, and return routing.
- `src/server/Infrastructure/`: deployment settings, ephemeral handoff records, and teleport tracking.
- `src/client/`: responsive `PuzzleGallery.luau`, camera, local presentation and settings. Gallery cards are a view of catalog entries and definitions; their thumbnails merge adjacent same-color pixels into rectangles to limit UI objects.

The paint sound uses Roblox's bundled `rbxasset://sounds/volume_slider.ogg`; sparkles use `rbxasset://textures/particles/sparkles_main.dds`. No third-party asset upload is required. If a target client does not provide a built-in resource, replace its path in `MosaicEffects.luau` with an asset you have permission to use and which the experience can access. Settings are local and reset when the client closes. Effects never decide whether a tile is painted.


## Publish the closed alpha from Terminal

Use the same existing universe and place IDs through Roblox Open Cloud. Create an API key in Creator Dashboard restricted to the Duo Mosaic experience with `universe-places:write` (the place publishing Write operation). Keep the key out of Git and chat. [API key management](https://create.roblox.com/docs/cloud/auth/api-keys) · [Place publishing API scope](https://create.roblox.com/docs/cloud/reference/scopes)

From the repository root:

```sh
python3 scripts/publish_alpha.py
python3 scripts/publish_alpha.py --publish
```

The first command only builds. The second rebuilds both places, publishes the arena first, then the lobby, and prints both new version numbers. It uses the existing place IDs and leaves audience settings unchanged. On macOS, copy the key using Roblox’s Copy Key To Clipboard button and run `python3 scripts/publish_alpha.py --save-key`. The script verifies the full clipboard value with Roblox, stores it in Keychain as `DuoMosaicAlphaPublish`, and checks that the saved value matches. Avoid the native `security -w` password prompt because it can truncate long keys. Future publishes read from Keychain automatically; the optional `ROBLOX_PUBLISH_API_KEY` environment variable takes precedence. Save any unsaved Studio edits and close active editing sessions for both places before publishing. Roblox can reject Open Cloud publishing while an editing session is active. If authentication fails, run `python3 scripts/publish_alpha.py --check-key` to verify the saved credential and its publishing scope with Roblox without uploading anything. A specific server-busy rejection gets one retry after two minutes. Other failed or unverified uploads stop the sequence. Verify both published versions before repeating a failed run. Restart outdated servers in Creator Dashboard if needed.

Puzzle backgrounds are validated against the blank tile color and every palette entry. The Starter backgrounds have been adjusted to separate prefilled tiles from unpainted and finished art. Gallery and museum thumbnails use the same definitions.
