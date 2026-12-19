# Duo Mosaic closed alpha release checklist

**Status — both destination places exist and the configured builds are ready to republish to the private experience.** Hold invitations to the alpha cohort until the live checks below pass. The audited code and generated local builds do not set Creator Dashboard values or publish Roblox places.

## Audit findings

Critical means unintended access or widespread loss of player data. High means a core loop, release configuration, or important security check can fail. Medium means limited impact or a recovery path exists. Low means documented operational follow-up.

| Priority | Status | Area and finding |
| --- | --- | --- |
| Critical | Release gate | Verify access with an invited account and a separate account with no role. The latter must be unable to enter the start place or the arena. Dashboard audience settings are outside the repository. |
| High | Release gate | Both artifacts use the configured alpha universe and Place IDs with reserved launch. The lobby validates its destination configuration and the production arena requires the reserved launcher, a server-issued admission record, the ordered roster, matching source IDs and a job claim. |
| High | Fixed, live check pending | The initial sync, Solo entry and several exit routes bypassed existing per-action limits. Both places now validate request values and apply one per-player budget before dispatch, with a separate sync cooldown. The budget allows a burst of 12, refills at 10 per second and limits sync to once every two seconds. Session membership, phase, catalog and puzzle checks still apply afterwards. |
| High | Mitigated, live check pending | Tile, color and completion rules were checked on the server, but character physics were client-owned. The board now rejects non-finite positions and suppresses painting after abrupt or sustained excessive horizontal movement. Roblox character ownership still makes this a heuristic. Test ordinary walking, jumping, respawn and network jitter on touch devices. |
| High | Release gate | Both places must load and save the same live profile. The worker merges with UpdateAsync, keeps old data through failed reads, deduplicates completion receipts and gives pending writes a bounded shutdown window. Validate with real DataStore calls and both players returning from a reserved arena. Abrupt termination before acknowledgement can still lose the current uncommitted round. |
| Medium | Fixed, live check pending | Disconnected party-return waiters could consume a valid arrival. The lobby validates roster shape, drops waiters on disconnect and clears only the matching timed entry. A returning pair must still arrive in the same lobby to restore its party. |
| Medium | Fixed | A disconnect caused failed saves to retry every second despite configured backoff. The worker now respects the retry delay until the deadline. Expired funnel writes release their in-memory checkpoint. |
| Medium | Fixed, device check pending | Short landscape viewports could clip the completion panel. It now scales to available height. The client also guards against duplicate HUD mounts and stale asynchronous board bindings. |
| Medium | Release gate | Large boards create up to 1,024 anchored parts with a single number surface containing up to 1,024 labels. Tile touch events are now disabled since painting uses raycasts. Board construction and replication, color-hint iteration, gallery thumbnails and reveal effects need profiling on a low-end client. |
| Medium | Live check pending | Analytics uses Studio Output in development and native server APIs in live servers. Check live delivery for one known run across both places. QueueMatched records accepted launches, and a failed teleport may have no subsequent PuzzleStarted event. |
| Low | Reviewed | Arena models are destroyed when a session closes, old boards are destroyed on replacement, and client label listeners are disconnected on board changes. HUD and lobby menu subscriptions live for the client session. Party and teleport timers have bounded lifetimes. Confirm instance and memory counts level off after repeated rounds. Lobby roster updates rebuild a sorted list per player, so measure join and queue traffic before increasing the lobby cap. |
| Low | Reviewed | Standalone arena preview, assigned palette comparison, mock data and analytics debug output are gated by IsStudio. The old sync test script is outside all three Rojo projects. The release uses fresh built place files to avoid legacy scripts left by live sync. |

## 1. Local review and builds

- [ ] Review [Product Vision](PRODUCT_VISION.md), [Roadmap](ROADMAP.md), [Analytics](ANALYTICS.md), and the [Playtest Plan](PLAYTEST_PLAN.md).
- [ ] Use Rojo 7.7.1 as pinned in rokit.toml. From the repository root, build the two distinct place files. The default project maps the lobby and is only a convenience alias.
- [ ] In Studio, use **File → Open from File** to open the builds. Test the lobby with a local server and two clients. Use the arena separately for Studio preview. For live sync during local development, serve the lobby on port 34872 and arena on 34873 with the respective project files and point the Rojo Studio plugin at the matching port. Use fresh artifacts for release. [Rojo builds and live sync](https://rojo.space/docs/v7/getting-started/new-game/)

```sh
rojo --version
rojo build lobby.project.json -o MosaicIsland.rbxl
rojo build arena.project.json -o MosaicArena.rbxl
```

Local evidence from this audit includes successful lobby, arena and default builds. Luau simulations exercised all ten puzzle definitions including the 32×32 puzzles, tile deduplication, movement limits, request limits, Solo and Duo progression, datastore retries, matchmaking, reserved handoff claims and failure recovery, onboarding, analytics and the museum. Interface logic was exercised at five simulated viewport sizes, including the compact completion panel. Studio play, actual touch rendering and live Roblox services are separate checks.

## 2. Confirm the existing experience and places

Both places already exist. In Creator Dashboard open **Configurations → Places** and verify these IDs before choosing what to overwrite.

| Roblox destination | ID |
| --- | --- |
| Private experience (universe) | `10789368410` |
| Mosaic Island (start place) | `131678120846277` |
| Duo Mosaic Arena (subplace) | `89464596905849` |

Both places share the experience's DataStore, MemoryStore, and analytics. Use a separate experience for development with cloud API access. [Roblox publishing and versions](https://create.roblox.com/docs/production/publishing/publish-games-and-places)

## 3. Configure access and services

| Setting | Closed-alpha value and location |
| --- | --- |
| Audience | Creator Dashboard **Publish settings → Manage Audience → Manage access → Playtest**. Use early testers or grant Playtest access to the selected accounts and enable Playtesters. Keep public access off. Give testers play permissions only. |
| Non-start place access | In the Dashboard use **Audience → Access Settings → Access Control for Places → Secure within universe only**. Check the arena under **Places → Arena → Access → Direct Access Control** for overrides. Use the same secure policy for the arena. [Roblox teleport access](https://create.roblox.com/docs/projects/teleport) |
| Place capacity | Under each place's **Access** tab, set **Maximum Visitor Count**. The arena needs at least two for Duo. Use at least four to preserve the existing Battle route. Pick a modest lobby capacity, such as 16 for the first cohort, and start the paired rehearsal in the same lobby. [Roblox place capacity controls](https://create.roblox.com/docs/chat/voice-chat#set-maximum-players) |
| Third-party teleports | Leave disabled in **Studio → File → Experience Settings → Security**. Lobby and arena are in the same experience. [Roblox teleport settings](https://create.roblox.com/docs/projects/teleport) |
| Studio API access | Leave **Enable Studio Access to API Services** off in the alpha experience. Published servers can use DataStore and MemoryStore without this setting. Use Studio mock storage by default, or enable API access in a separate development experience for persistence tests with DuoMosaic_StudioTest. [Roblox DataStore setup](https://create.roblox.com/docs/cloud-services/data-stores#enable-studio-access) |
| Analytics | In Creator Dashboard open **Analytics** for the alpha experience. The owner can complete account verification and activate Analytics if prompted. No analytics key is needed. Check **View Events** in the Custom or Funnel section as events arrive. Charts can take 24 hours and full KPIs have activity requirements. [Roblox event validation](https://create.roblox.com/docs/production/analytics/event-types#validate-your-event-tracking) · [Dashboard setup and eligibility](https://create.roblox.com/docs/production/analytics/analytics-dashboard) |
| Content and test-account access | Complete any audience or content-maturity prompts shown for the selected playtest audience. Verify tester eligibility with actual holder accounts. Leave the general Public audience disabled. [Roblox audience and release requirements](https://create.roblox.com/docs/production/publishing/publish-games-and-places#release-requirements) |

## 4. Build and publish the configured artifacts

1. Verify `src/server/Infrastructure/PlaceConfig.luau` lists `Launcher = "Reserved"`, `UniverseId = 10789368410`, `LobbyPlaceId = 131678120846277`, and `ArenaPlaceId = 89464596905849`. Use the same source and configuration for both builds. Studio still uses local launch and preview, with mock progression by default. Published servers verify their universe and place.
2. Run the two Rojo build commands again after setting the IDs. Open each rebuilt file in Studio. Verify the entry scripts under ServerScriptService. Lobby contains Lobby/Lobby. Arena contains Arena/Arena. Both contain Gameplay and Infrastructure. Check PlaceConfig in each and verify there is no legacy Server folder or SyncTest script.
3. Open the candidate arena file first. Choose **File → Publish to Roblox As…**, select the alpha experience and its existing **Duo Mosaic Arena** place, and overwrite it. Repeat with the candidate lobby file and the existing **Mosaic Island** start place. Publishing the arena before the lobby keeps the new start place from routing to an old candidate. Compare the published place IDs and version history against the release notes. [Roblox place publishing and versions](https://create.roblox.com/docs/production/publishing/publish-games-and-places)
4. Save the build revision and both published version numbers together. For later updates, use the same two-place sequence. If rollback is needed, pause playtest access, restore and publish the matched versions, then restart old servers before reopening. Leave saved profiles in place. [Roblox place version history](https://create.roblox.com/docs/projects/version-history)

## 5. Run the production acceptance checks

Use the Roblox app and owner-controlled or invited tester accounts in the restricted experience. Mark each row pass, fail or untested with the two place versions, device and observed outcome.

If two approved testers land in separate Mosaic Island servers, have one stay in the plaza. The other should use **Join** on that player's Roblox profile, or form a Roblox Party before joining together. Both accounts need play access and Roblox must allow the join. Once both avatars are visible in the same plaza, cancel any existing matchmaking or pending invitations. One player opens **Play → Play with a Friend** and sends the other a Duo invitation. The pair enters the Duo queue on acceptance. [Joining another player](https://en.help.roblox.com/hc/en-us/articles/203314220-How-to-follow-or-join-another-player-in-experiences) · [Joining with a Roblox Party](https://en.help.roblox.com/hc/en-us/articles/32461054421012-Party-FAQ)

| Check | Procedure and pass condition |
| --- | --- |
| Access and environment | Outside account cannot join either place. Invited account enters Mosaic Island, but direct arena entry is denied. No preview button, assigned palette or test store appears in a normal production join. Verify separate development and alpha universe IDs. |
| Solo and save | From Play, start Cozy Cat. Check direct arena travel, the assigned starting spot, and the single board countdown. Attempt to walk and jump during preparation. Confirm movement is locked, selecting colors works, and movement, completion time and tile counts begin at Paint! Replay from a different tile and confirm the same starting spot. Complete it, see the reveal and collected message, then return immediately. Check the museum, collection percentage, count, first date and Solo best time. Rejoin in a fresh server and verify unchanged records. Replay once and see one additional completion without another discovery. |
| Classic Duo and return | Invite and accept in the same lobby. Verify direct arena travel, fixed distinct seat positions, matching votes, both ready buttons, default and Mystery launch, the synchronized board countdown, shared palette and contributions. Confirm both players are locked throughout the countdown and move again at Paint!. Disconnect or respawn during preparation and verify no player is left locked after the session closes. Finish once, see credit for both. Open results independently and have only one partner choose Play again. The other should remain at the finished artwork. Cancel and try again. After both opt in, agree on the next picture and start in the same arena. Test replay by having both choose Replay puzzle. Return as a pair and ready up again. Confirm saved Duo times and progress on both accounts. |
| Onboarding and invites | Use a fresh profile for movement, palette and walk-to-paint hints. Use a second fresh account to skip tips, then rejoin. For Roblox-native invites, test dispatch, arrival, roster suggestion and manual pairing. A friend opening the experience in a different lobby must rejoin the same server before pairing. |
| Recovery | Cancel queue and local invite, switch from queue to Solo, and disconnect a partner during arrival and during painting. Verify remaining players return or receive a usable retry. Abandoned boards receive no credit. Simulate a delayed progression write before a Duo return and verify the retry state preserves the group until outstanding artwork is acknowledged. Close the app after a saved completion and confirm the save survives. |
| Touch and network | Test portrait and landscape on a phone and a tablet. Confirm gallery, vote, palette, tutorials, completion actions and museum detail controls are visible and usable. Repeat on mobile networking. Normal play and respawn should paint reliably with the movement check enabled. Check the compact Options drawer, the collection overview scroll, back navigation, and vertically scrollable puzzle screen, and the finished artwork with the results panel closed. Test opening and closing results, replaying, and returning from both Solo and Duo. |
| Arena safety and return | Walk and jump against the curved shoreline boundary in the lobby and all four island edges in Solo and Classic Duo. Verify initial arrival and the entire countdown happen on the main painting island, including when a Duo partner arrives late. Verify invisible barriers, uninterrupted painting and normal camera tracking. Reset the character mid-round and verify it returns to its assigned seat with its existing progress and a normal third-person view. On return, check that the small return garden and compact travel message appear while the lobby loads. In Studio arena preview, use the retry/start-preview button and verify the countdown and seats work again. |
| Performance | Play a full 32×32 board on the lowest-end available phone and change puzzles repeatedly. Compare build, reveal and gallery times with an Easy board. Check that the background is visibly distinct from blank and painted tiles, especially on Bumble Bee, Cupcake and Little Fox. Record frame stalls, input delay and memory trend. Repeat at least five starts and returns. Inspect server arena/board counts and confirm old models clear. Check both effects settings. |
| Live analytics | Complete one strict funnel run and one immediate replay. Look for correct mode and puzzle dimensions, one participant completion per player, distinct discovery and replay events and the expected funnel checkpoints. Compare Creator Dashboard View Events with the [event definitions](ANALYTICS.md). |

## Known limitations and remaining release blockers

- Solo shows **Opening studio…** immediately. If the reserved launch fails, the lobby starts the same puzzle locally once the old reservation can no longer admit the player. A successful local fallback keeps Solo playable and uses the same progression store. It does not verify the reserved route. For a failed reserved attempt, check the lobby server log for **Arena launch failed** and the Roblox error beside it.
- **Critical gate.** Verify the restricted audience and direct arena denial. The source alone cannot confirm Creator Dashboard settings.
- **High gates.** After republishing the configured builds, verify reserved Solo and Duo admission and return. Confirm persistence after rejoin and across lobby and arena, including disconnect recovery. Studio cannot exercise live teleport routing. [Roblox teleport testing](https://create.roblox.com/docs/projects/teleport)
- **Medium gates.** Finish the touch/performance check and reconcile one live analytics run. Studio GUI testing was unavailable during this audit because Computer Use lacked app permissions. Dashboard eligibility may limit reporting for a small cohort. Record any missing visibility alongside direct playtest observations.
- **Known limits.** The queue and in-game invitations are local to one lobby. Native invite routing and return-party restoration are best-effort across split servers or outages. In-flight progress cannot be guaranteed during an abrupt process termination. Movement checks constrain abnormal travel while preserving client-owned movement, and analytics undercounts some failed deliveries and out-of-order journeys. No leaderboard integrity guarantee is assumed for this alpha.
