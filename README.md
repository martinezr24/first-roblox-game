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

Open **Play** anywhere in the lobby. **Play with a Friend** lists available players by display name and username. Tap a name to send a 30-second invitation. When accepted, the inviter becomes party leader and both players see **Your Party** with their names, roles and availability. The leader can launch **Play Classic Duo** directly or **Play Mosaic Battle** to queue the pair as one team. Either member can cancel an outstanding Battle queue or leave the party. Players without parties can still use **Find a Partner**, **Paint Solo**, or queue individually for Battle.

Solo and Classic Duo launch directly from the lobby with the usual loading feedback. Each player has a fixed seat position at the canvas entrance. Every new board and replay returns them to that position, locks character movement, and starts a single three-second get-ready countdown once all characters are present. Players may select colors while locked. At Paint! the server restores movement and starts the elapsed clock. The countdown restarts if a character respawns before painting. Sound settings control the countdown tones. Studio uses the same board countdown.

After the reveal, open **View results** to see the finished artwork, shared and individual tile counts, completion time and your collection progress. Each partner can choose **Play again** or **Replay puzzle** when ready, or cancel their choice. When both opt in, the same arena opens puzzle selection. If both request replay, the completed puzzle is preselected. Agree on a picture and ready up as before. **Return to lobby** returns the pair. Party members can browse their museums independently and open **Play with [name]** whenever the leader wants to start another Duo or Battle. Use **Leave party** to play independently. A random match ends at the plaza.

### Local social and onboarding tests

Use the lobby project with Studio's default mock storage. Test in portrait and landscape, including a short phone screen.

1. **New player.** Open Play from spawn. Check the friend action is first, then choose Paint Solo. Start the recommended Easy puzzle, Cozy Cat. Move, pick a palette color, then walk over its matching tile. The hints should advance with your actions and disappear after painting. Check the actual paint controls and tile feedback throughout.
2. **Skip and return.** Start a fresh mock server, tap **Skip tips** while painting and leave the board unfinished. Reopen Solo or join a Duo. The tips stay dismissed and the unfinished picture earns no credit. With the [isolated persistent test store](#test-progression-across-sessions), repeat after restarting Play with the same user ID. Anyone with previous artwork also bypasses onboarding.
3. **Invite lifecycle.** Start three clients. A invites B. Try a conflicting invitation from C, decline on B, cancel from A, and let a fresh invitation expire. Check both sides after each action. Have C wait in Find a Partner while B accepts A. A should select Play Classic Duo as party leader. A and B should share one gallery and C should still be waiting. Try switching C directly to Solo.
4. **Continue together.** Complete a new picture. Check the museum announcement, collection count and percentage on both clients. Choose another together, replay, then return to the plaza. Confirm the inviter is still the leader. Try the launch button on the member account and check that only the leader can start another session. Leave the party and confirm Solo, invitations and public matchmaking are available again.
5. **Interruption.** Disconnect during a pending invitation, during painting and after returning in a party. Check the remaining player can start another activity. Test the arch and Solo easel as alternate entry points. Use two independent pairs to check that voting, tips, and progress stay private to each session.

### Published-experience checks

- **Native invitations.** Use two eligible Roblox accounts in the Roblox app with access to the same published test experience. Choose **Play with a Friend → Invite Roblox friends**. Test closing the native prompt and sending an invitation. The client checks SocialService availability and handles failures. The recipient's launch data only suggests the inviter in the local roster. Tap that row and accept the in-game invitation to confirm the party. If Roblox sends the recipient to a different server, join the same lobby first. Studio can test the local roster and fallback. Native delivery and launch data require a real client test. [Roblox invitation prompts](https://create.roblox.com/docs/production/promotion/invite-prompts)
- **Reserved return.** With both places configured for reserved launch, have a party return together from Duo and from Battle. The arena writes a short-lived server roster (leader first) and sends the lookup key with each pair. The lobby checks the source experience, place, roster membership, expiration and availability of both players. The original leader is restored after both arrive in the same lobby. A failed return can retry with the same roster key and, when Roblox provides it, the specific destination server. A player can stop waiting for their partner if the return fails or they arrive too late. A split initial launch, outage or lost connection may still require another invitation. If the return record cannot be saved, the game still sends the group back together. Check a failed transfer and verify both players can recover. Studio previews stay local. [Roblox teleport testing](https://create.roblox.com/docs/projects/teleport)

## Test Solo Studio in Roblox Studio

1. Open the lobby project and press **Play**. Follow the blue path west to the framed easel and use **Browse puzzles**. Use the difficulty filters to try **Cozy Cat** (Easy), **Bumble Bee** (Medium), and **Koi Pond** (Hard). Choose **Start painting** and confirm the arena opens without waiting for a partner.
2. Walk across tiles using different colors. Confirm all puzzle colors are assigned to you, only matching tiles clear, and the percentage and elapsed timer update. Finish an Easy puzzle and check the overhead reveal and solo results. Replay it and verify the board and timer reset. Try **Paint another mosaic**, then **Return to plaza**.
3. Run **Server & Clients** with three clients. Start Solo on one client and form a Classic Duo on the other two. Check that paint, progress, and completion stay in their own arenas. Return the solo player to the island while the duo keeps playing, then repeat with the duo returning first. While queued or responding to an invitation, the Solo Studio prompt should direct the player to clear that activity before opening the solo gallery.
4. Use Studio's device emulator in portrait and landscape. Tap the Solo Studio prompt, scroll the gallery, change difficulty, start a round, and use the movement control and palette. Check that the percentage, clock, and completion actions stay readable on a small viewport.
5. To test the standalone arena with one client, set `StudioArenaMode = "Solo"` in `PlaceConfig.luau` and open the arena project. The preview starts the configured `InitialPuzzleId` immediately. Restore `"ClassicDuo"` to preview the two-player flow.

## Test two-player parties

1. Start **Server & Clients** with two players. Send an invitation, decline, cancel, and let one expire. Accept a fresh invite. Verify both see the same two members, the inviter is the leader, and no match starts on acceptance.
2. Attempt Play Classic Duo as the member (it must not launch). Have the leader select Play Classic Duo. Complete a puzzle, play again, replay, and return. Confirm the leader, partner and both collections persist. Repeat in the published experience with both players returning to the same lobby.
3. Start four Studio clients. Form two parties and have both leaders select Play Mosaic Battle. Check the queue count, same-team pairing and party continuity through a rematch. Cancel a paired ticket and verify the party remains intact. Return one party to the lobby and confirm the other team can still view results. Start Classic Duo again using the same party.
4. Disconnect a party member while idle, in a queue and during a match. Check for stale queue entries, stuck launch buttons or invitations. Leave a party voluntarily and verify Solo and public matchmaking become available.
5. Test the native friend prompt on two approved accounts. Roblox controls whether invites and joins are available. Launch data is a roster suggestion only, and the recipient must consent to form the party. Test the permission-denied fallback, native invite delivery and delayed launch data. Native delivery and reserved teleports require live testing. [Roblox invite prompts](https://create.roblox.com/docs/production/promotion/invite-prompts)
6. Simulate a failed return during the closed alpha. Verify Retry return to lobby keeps the party's original roster key. Where Roblox supplies a specific destination instance, the failed member retries to that lobby. The waiting partner may choose Stop waiting. Test that unrelated accounts cannot restore a party with a forged key. [Roblox teleport options and retry behavior](https://create.roblox.com/docs/reference/engine/classes/TeleportService)

Party membership is server-owned for the play session, including place transitions. The leader-first pair IDs are included in server-validated match rosters. Battle returns move a voluntarily departing party together without removing the opposing team's results. Parties are not permanent offline relationships, and random matches do not automatically create parties. Queueing and in-game invitations remain local to a lobby server. Roblox native invites can help friends meet, subject to platform access settings.

## Test Mosaic Battle with four Studio clients

1. Open the lobby build and start **Server & Clients** with four clients. Walk east to Mosaic Battle. Queue two clients as single players. On a third client, choose **Queue with a Friend**, invite the fourth, and accept. Have the leader select **Play Mosaic Battle**. Check the 1–4 player queue count, then confirm the invited pair shares a team. Repeat with four singles and two pairs. Cancel a single ticket and a paired ticket before the match fills. Both players in a canceled pair should leave the queue.
2. Check that Coral and Sky receive identical free artwork, independent tile state and equally distant starting positions. Walk or jump during the countdown. All four must remain locked until Paint!. Reset one character during preparation and verify a fresh synchronized countdown. Both teams can select every color. Wrong colors, duplicate tiles and the other team's board must never award paint.
3. Complete a board and confirm the same winning team on all four screens. View results to check elapsed time, each team's final percentage and tile count, individual contributions and the finished team's time. The team that did not finish shows Incomplete. In a disposable Studio configuration, set `BattleRoundSeconds = 15` to test timeouts. A lead wins, equal counts draw, and simultaneous full completion in one server update draws.
4. Vote for **Rematch** on three clients. Cancel a vote, confirm the round does not start, then vote on all four. The next rotation puzzle starts with the same teams and a fresh countdown. Leave during a live round to verify an opponent forfeit win and disabled rematch. Disconnect during preparation to verify a canceled match, and test return to lobby individually. In a published test, let one invited player fail to arrive and confirm the remaining roster returns to the lobby.
5. Use the device emulator at phone, tablet and desktop sizes. Check both percentages, elapsed time, sound countdown, compact palette, Options (including Return to lobby), winner, result cards and rematch controls. Run a separate Solo or Classic Duo with enough clients to verify session isolation.
6. For direct four-player preview, change `StudioArenaMode = "MosaicBattle"` in `src/server/Infrastructure/PlaceConfig.luau`, build/open `arena.project.json`, and start **Server & Clients** with four clients. It automatically creates the Battle after the fourth joins. Restore `StudioArenaMode` and `BattleRoundSeconds` after testing. Published Battle still uses the existing reserved launcher with a validated roster.

The default time limit is 180 seconds. The server constructs a stable ID-sorted rotation of playable Free Easy/Medium puzzles, excluding definitions marked `competitiveEligible = false`. New matches in every lobby use the puzzle for the same UTC hour, and rematches advance through that ordered rotation. Both launchers send the selected puzzle and ordered roster to the arena. Battle uses the shared server-side painting engine but maintains independent boards and raycast filters for each team. Teams receive identical palettes. The server determines the winner after checking both boards in each paint sample. Matchmaking is currently within each lobby server. Battle rounds use the existing competitive results and do not add new persistent progression systems.

## Test Classic Duo in Roblox Studio

1. **Lobby with two clients.** Choose **Server & Clients**, set **2 clients**, and press **Play**. From the arch, test a public queue match and a friend invitation. Cancel while the other player waits, try declining an invitation, then form a pair and start Classic Duo as leader. Pick a puzzle, ready up, paint, and return both players to the plaza.
2. **Lobby with four clients.** Form two pairs, have both leaders launch Classic Duo, and choose different puzzles. Check that votes, paint, effects, and progress stay within each pair. Disconnect a queued player and confirm that they are removed. Disconnect a player in an arena and confirm that only its partner returns to the plaza.
3. **Arena with two clients.** Open the separate arena place and start **Server & Clients** with **2 clients**. The first player waits and the server creates a preview match when both arrive. Verify the initial puzzle selected in both galleries, vote changes, readiness, painting, completion, and replay. **Return to plaza** ends the preview. **Start another preview** creates a new match within the Studio arena place.
4. **Reserved-server integration after publishing is authorized.** Use two accounts with access to the same test experience in the Roblox app. Form a party and select Play Classic Duo, confirm both arrive in one reserved arena, and return together. Test a direct arena join, a member leaving during arrival, and a failed return. The source lobby releases a failed launch after the old handoff is invalidated or expires, and a failed return offers a retry. Studio always uses local launch or arena preview. [Roblox teleport testing](https://create.roblox.com/docs/projects/teleport)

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

The lobby owns invitations and the in-memory queue. Both launchers implement `get(player)` and `start(mode, members, puzzleId?, partyPairs?)`. A successful start claims each player before asynchronous work. The local launcher starts a painting session immediately. The fourth argument carries leader-first paired user IDs for Classic Duo or Battle. It writes an ephemeral admission record and uses that record's server-generated match ID as the reserved server ID. Synchronous and asynchronous teleport failures are handled, and locks guard against duplicate launch attempts. Queue tickets stay local. [Roblox reserved server routing](https://create.roblox.com/docs/projects/teleport-private-servers)

The arena looks up the record by its server's private server ID. The record contains a version, match ID, mode, initial puzzle, ordered user IDs, source and destination place IDs, and admission deadline. The arena checks Roblox's server-reported origin and verifies all participants before it atomically claims the record for its own job. The session never reads match configuration from client data or teleport payloads. The server sends a correlation nonce solely to identify outbound teleport failure callbacks. The admission record expires after two minutes and unfinished boards stay in the session. Completed artwork uses the separate player store. [Roblox MemoryStore hash maps](https://create.roblox.com/docs/cloud-services/memory-stores/hash-map)

The shared mode registry derives player count from team count and team size. Solo and Classic Duo use the full Shared palette by default. `ColorAssignment` grants the full palette to every seat under Shared. Assigned keeps the existing two-player partition, which balances work by tile counts where the puzzle permits. Both modes use the same arena lifecycle and walk-to-paint logic. The server records when each board becomes playable and freezes the elapsed duration when the last tile is painted. Solo and Classic Duo send each finished round to the progression service.

## Visit the Mosaic Museum

From the plaza, follow the gold path south to the framed axolotl beneath the mint roof. Tap **View my art** or use the proximity prompt. Use the arrows when multiple collections contain artwork. Select a card for its details and tap the collection name to go back. The × closes the museum. A party invitation takes priority and closes the view.

The green tile counts unique pictures and the pink tile counts finished rounds. Each themed collection has its own progress bar. Uncollected pieces show a placeholder. A collected card opens a larger preview, first completion date in UTC, total finishes, and separate Solo and Classic Duo best times. A dash indicates a mode with no recorded finish. Empty collections stay hidden.

### Test the museum in Studio

| Scenario | Expected result |
| --- | --- |
| Fresh mock profile | Start lobby Play with the default settings and open the museum. Check the invitation to paint, 0/16 overall collected, zero rounds, 0% Starter progress, and an uncollected card. |
| First picture | Finish Cozy Cat in Solo. After the reveal and successful save, verify **Added to your museum!** and 1/10 Starter collected (1/16 overall). Return to the plaza, open the museum, and inspect the picture, date, one round, and Solo best. |
| Replay | Replay Cozy Cat. Expect **Mosaic complete!**, two rounds, one unique picture, the original date, and the faster Solo time. Complete another Starter picture and verify 2/10 Starter (20%) and 2/16 overall. Leaving an unfinished board earns nothing. |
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

Both places share `src/shared/CollectionRegistry.luau`, `PuzzleCatalog.luau`, and the puzzle modules. The server sends playable entries to the same gallery in Solo and Classic Duo. The gallery first displays a vertically scrollable grid of collection cards with representative artwork, collected counts and progress bars. Open a collection to see its puzzle cards, difficulty filters and start or ready controls. The back arrow restores the overview’s scroll position. Both screens retain the existing pastel styling and shared artwork renderer. Browsing is local to each player, and Duo votes and readiness remain synchronized.

1. **Solo Studio.** Start lobby Play and open **Browse puzzles**. Expect 12 collection cards with 27 puzzles in total (including the earnable Garden Minis pack). Open Starter, which retains 10 puzzles. Within Starter, All, Easy, Medium, and Hard show 10, 3, 4, and 3 pictures respectively. Select Cozy Cat, start painting, finish, replay, and choose another picture. Check portrait and landscape scrolling, thumbnails, and footer controls in the device emulator.
2. **Classic Duo.** Run two lobby clients, invite and accept, then launch Classic Duo as party leader. Repeat via public queue. Select different pictures and check that both players see the two votes. Agree on one, ready one player, and change a filter. Readiness should persist. Change a vote and confirm readiness clears for both. Agree again and ready both to start the same board. Try replay and Mystery. Mystery is a separate choice on the collection overview in Duo and draws from the full playable list. It never counts toward collection totals.
3. **Themed collections.** Return to the collection overview with the back arrow and open Cute Animals, Sweet Treats and Dreamy Landscapes. Cute Animals and Sweet Treats now have three puzzles each; Dreamy Landscapes has two. Check that Hard shows an empty result in Cute Animals and All restores both cards. In Duo, have one player browse away while the other votes. Confirm the page stays put and the footer identifies the off-page selection. Match on Pond Frog and start. Repeat in the standalone two-client arena preview.
4. **Rectangular art.** Paint Berry Donut (14 × 10) and Berry Parfait (12 × 18). Check that tiles stay square, the canvas frame fits the grid, labels match the tiles, the artwork reveal fits on screen and thumbnails retain their original proportions. Repeat with Moonlit Garden (24 × 18) on a small phone.
5. **Collection progression.** Complete both Sweet Treats puzzles in Solo or Duo. Verify each new completion is recorded, Sweet Treats reaches 2/2 (100%), overall museum progress advances, and both partners receive credit after Duo rounds. Replay either puzzle and check that counts increase and best times only improve while unique collection progress stays the same. Return to the lobby and reopen the museum. Rejoin in a published test session to confirm saved records. Existing Starter records must still be present.
6. **Authoring validation.** Add a free collection and a uniquely named puzzle module in a disposable local copy. Confirm both appear automatically in each place. Try an incorrect row width, an unknown collection and a duplicate ID. Verify diagnostics in Studio Output and that valid puzzles remain playable. Discard the test fixtures.
7. **Two-level navigation.** On a phone in landscape and portrait, a tablet, and desktop, scroll the overview, open a collection, and use the back arrow. Confirm scroll position is preserved, only that collection’s puzzles appear, and every filter and launch control remains reachable. Have partners browse different collections and check that their two picture cards update. Tap the friend's pick from the overview or a different difficulty filter to jump to the exact puzzle and match the vote. Verify the friend’s collection is marked, and each player confirms readiness independently. In Duo, open Mystery from the overview and confirm both can agree and ready up.

### Current sample content

| Collection | Puzzle | Difficulty | Grid |
|---|---|---|---|
| Starter | Original ten mosaics | Easy–Hard | 12 × 12, 20 × 20, 32 × 32 |
| Cute Animals | Pocket Bunny | Easy | 12 × 12 |
| Cute Animals | Pond Frog | Medium | 16 × 12 |
| Sweet Treats | Berry Donut | Easy | 14 × 10 |
| Sweet Treats | Berry Parfait | Medium | 12 × 18 |
| Dreamy Landscapes | Sunset Sail | Medium | 20 × 12 |
| Dreamy Landscapes | Moonlit Garden | Hard | 24 × 18 |

The sixteen initial free puzzles and the two earnable Garden Minis puzzles retain their original IDs and collection memberships. Nine additional free puzzles are now available for content review. See the [content pipeline and review batch](docs/CONTENT_PIPELINE.md). Overall museum completion uses the entire playable catalog, so its denominator increases as new artwork is added. Per-collection completion and existing puzzle records remain intact.

## Add a collection

Add a row to the definitions in `src/shared/CollectionRegistry.luau`. For example, a future free group could use

```luau
{
    id = "ocean_friends", name = "Ocean Friends", order = 50, access = "Free",
    description = "Paint a reef full of colorful sea life.",
},
```

Use a unique lowercase ID starting with a letter. Digits and underscores are allowed after the first letter. Lower order values appear first, with ID breaking ties. Change the display name freely and keep the ID stable. Membership comes from each puzzle's `collectionId`. Empty groups stay hidden. Cute Animals, Sweet Treats, and Dreamy Landscapes each contain two Free sample puzzles. Review the access classification before adding future content.

The accepted classifications are `Free`, `Premium`, and `Earnable`. Free entries and Earnable collections with an existing unlock item enter the catalog. Access to earnable entries is validated by the server at launch. Premium collections remain unavailable until permanent grants are implemented. `Catalog.collections()` returns ordered groups with a collection definition and its puzzles. Pass a server list to group just those entries. Keep `InitialPuzzleId` in a free collection. See the [roadmap](docs/ROADMAP.md) for future ownership and hosted access.

## Add a puzzle

Each `ModuleScript` under `src/shared/Puzzles` is discovered automatically when a new server starts. Create a uniquely named `.luau` file returning a table, for example:

```luau
return {
    collectionId = "starter",
    name = "My Mosaic",
    difficulty = "Easy", -- Easy, Medium, or Hard
    width = 4,
    height = 4,
    background = Color3.fromRGB(130, 171, 181),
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

A `.` is prefilled background; every other character maps to a palette key and must be painted. Width and height may independently range from 4 to 40. For new PNG imports, use 12×12, 20×20, 28×28 or 40×40. Provide exactly `height` rows of exactly `width` single-byte characters; use 2–8 distinct uppercase letters or digits as palette keys, and use each color at least once. Provide a `Color3` for the background and every named color. The original Starter collection uses 12×12, 20×20 and 32×32. The new themes demonstrate rectangular grids, and any difficulty may use a supported width and height. The background must be distinct from each paint color and the blank tile color (catalog validation requires an RGB distance of at least 0.22 on the normalized color scale). Keep large puzzles and color counts modest for mobile play. Restart the Studio play session after adding a module so both server and clients load the same catalog.

The case-sensitive file stem becomes the permanent puzzle ID. Keep it stable, even if you change the display name. The ID `__DUO_MYSTERY__` is reserved. Optional `competitiveEligible = false` excludes an otherwise eligible puzzle from the Battle rotation. The rotation uses only playable Free Easy and Medium artwork of at most 32×32. The PNG importer uses a conservative maximum of 28×28 for new competitive artwork.

The catalog validates each module before adding it, reports invalid definitions in Studio Output, and excludes them from selection. The original axolotl keeps its existing `size = 12` field as a shorthand for equal width and height.

## Customize Mosaic Island

In a Studio playtest, expand `Workspace > MosaicIsland` to inspect the generated groups. `Shoreline` contains the ocean, beaches and hills. `FountainPlaza` sits at the center. The pink path leads straight north from spawn to Classic Duo. Solo Studio sits west, Mosaic Battle east, and the Mosaic Museum entrance south. The fountain sits in the southwest garden.
Use Studio's Move tool and Properties panel during Play to preview changes. To keep a change after stopping, copy the position, size, or color into the Rojo source and play again.

- Edit `MosaicIsland.luau` to move destinations in `DESTINATIONS`, change the `duoLandmark` layout, alter the shoreline, or adjust daylight.
- Edit the palette in `IslandGeometry.luau` for shared colors. Path colors are supplied at each path call. `IslandDecor.luau` contains the reusable props, including framed pixel art that reads puzzle definitions directly.
- The generator supplies sea air when there is no Atmosphere in Lighting. To art-direct the haze or use a custom sky, add an Atmosphere or Sky to Lighting in the Studio place and save the place.

## Project structure and assets

- `src/shared/Puzzles/`: the 27 puzzle definitions; imported artwork is generated by `scripts/puzzle_import.py`.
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

The paint sound uses Roblox's bundled `rbxasset://sounds/volume_slider.ogg`; sparkles use `rbxasset://textures/particles/sparkles_main.dds`. No third-party asset upload is required. If a target client does not provide a built-in resource, replace its path in `MosaicEffects.luau` with an asset you have permission to use and which the experience can access. Background music and SFX volume preferences save with the player profile. Visual effect reduction remains session-local. The five music playlists are configured in `src/shared/AudioConfig.luau` and use public tracks from the Roblox-licensed APM Music catalog. See [audio configuration and testing](docs/AUDIO.md). Effects never decide whether a tile is painted.


## Publish the closed alpha from Terminal

Use the same existing universe and place IDs through Roblox Open Cloud. Create an API key in Creator Dashboard restricted to the Duo Mosaic experience with `universe-places:write` (the place publishing Write operation). Keep the key out of Git and chat. [API key management](https://create.roblox.com/docs/cloud/auth/api-keys) · [Place publishing API scope](https://create.roblox.com/docs/cloud/reference/scopes)

From the repository root:

```sh
python3 scripts/publish_alpha.py
python3 scripts/publish_alpha.py --publish
```

The first command only builds. The second rebuilds both places, publishes the arena first, then the lobby, and prints both new version numbers. It uses the existing place IDs and leaves audience settings unchanged. On macOS, copy the key using Roblox’s Copy Key To Clipboard button and run `python3 scripts/publish_alpha.py --save-key`. The script verifies the full clipboard value with Roblox, stores it in Keychain as `DuoMosaicAlphaPublish`, and checks that the saved value matches. Avoid the native `security -w` password prompt because it can truncate long keys. Future publishes read from Keychain automatically; the optional `ROBLOX_PUBLISH_API_KEY` environment variable takes precedence. Save any unsaved Studio edits and close active editing sessions for both places before publishing. Roblox can reject Open Cloud publishing while an editing session is active. If authentication fails, run `python3 scripts/publish_alpha.py --check-key` to verify the saved credential and its publishing scope with Roblox without uploading anything. A specific server-busy rejection gets one retry after two minutes. Other failed or unverified uploads stop the sequence. Verify both published versions before repeating a failed run. Restart outdated servers in Creator Dashboard if needed.

Puzzle backgrounds are validated against the blank tile color and every palette entry. The Starter backgrounds have been adjusted to separate prefilled tiles from unpainted and finished art. Gallery and museum thumbnails use the same definitions.
