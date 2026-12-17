# Duo Mosaic roadmap

## Implementation audit

Baseline is the local Rojo working tree, including in-progress changes. “Implemented” describes reachable source paths. Studio, device, and live-server results still need verification. Paths below are relative to the repository root.

| Area | Status and evidence | Decision |
| --- | --- | --- |
| Classic Duo and Solo | Implemented. Lobby prompts and launchers lead into Gameplay/PaintingSession. Duo supports matching votes, ready-up, mystery selection, and replay. Solo starts directly from the gallery. Both use a server elapsed clock. | Preserve both entry paths and the Shared palette. Keep the Assigned variant a Studio comparison only. |
| Pair formation | Implemented within a server. Lobby/Matchmaking, LobbyParties, and LocalQueue handle available-player invitations, expiry, cancellation, random partners, and party tickets. The “friend” roster comes from players in the current server. | Use this flow for alpha. Inviting someone outside the lobby and matching across servers remain gaps. |
| Canvas and reveal | Implemented. Gameplay/PaintBoard, MosaicWorld, and shared/PuzzleState handle physical tiles, per-seat color selection and single-count paint. Main.client, MosaicEffects, and MosaicHUD handle the overhead reveal, sound, tile feedback, and results. | Keep one engine across modes. The server already knows the last tile, participants, and elapsed time. |
| Artwork discovery | Partial. PuzzleCatalog validates ten auto-discovered modules. PuzzleGallery draws thumbnails from their rows and supports difficulty filtering. Entries form one flat list. | Add stable collection membership once and reuse it for browsing and museum totals. Preserve module IDs, artwork, sort order within groups, and the Axolotl square-size shorthand. |
| Completion and museum | Missing durable progression. PaintingSession holds contributions and completion time in memory. MosaicIsland builds a museum landmark with no museum prompt or collection view. | Connect the server finish to persistent records and expose those records at the existing landmark. |
| Lobby | Partial. Classic Duo already has a north arch, mint path, and welcome sign. Time Attack and Leaderboards occupy signed destinations. Only Duo, Solo, and Battle have gameplay prompts. | Check spawn visibility first. Repurpose decorative reservations and signage in a scoped lobby pass. No standalone timer queue needs migration. |
| Battle | Implemented local 2v2, same puzzle on adjacent team boards, shared palettes, opponent progress, countdown, timeout, forfeits, and rematch in Gameplay/BattleSession. MatchConfig and BattleSession use Easy/Medium eligibility. | Maintain current play. Random selection per match falls short of a shared public rotation. Schedule eligibility and rotation work in P1. |
| Infrastructure | Partial. The two project files share gameplay and puzzle modules. LocalLauncher isolates sessions. ReservedLauncher, MatchHandoff, and Arena.server implement ephemeral roster admission. PlaceConfig defaults to Local and zero place IDs. | Preserve local preview and reserved routing. A handoff admits known players. A global queue and durable player profiles are separate work. |
| Touch and alpha readiness | Partial. The gallery scrolls, the HUD handles touch layouts, and thumbnails merge same-color runs. README contains Studio multiplayer and emulator scenarios. | Low-end performance, ease of pairing, and replay appeal need real-device and player evidence. No gameplay analytics or closed-alpha findings were found in the repo. |
| Access and language | Missing. Catalog membership currently suffices to select a puzzle. There is no entitlement store, purchase flow, or Spanish string catalog in source. | Keep existing art free. Introduce entitlement checks before adding restricted packs. Plan localization and avoid coupling stable IDs to translated names. |

## Prioritized milestones

| Priority and order | Deliverable | Review gate |
| --- | --- | --- |
| P0.1 | Free Starter Collection in the existing Solo and Duo galleries. | Pass the focused plan below with all ten existing puzzles. |
| P0.2 | Save completed Solo and Duo artwork per participant. Add a read-only museum at the existing landmark with pictures grouped by collection, dates, partners, and collection progress. | Both friends see the finished art after rejoining. A replay, interrupted round, or retried save preserves the correct record. |
| P0.3 | Simplify island wayfinding around the four destinations. Polish invitations, empty-queue access to Solo, and touch controls. Expand Starter toward 12–15 after checking puzzle length with players. | New players can identify Duo from spawn, form a pair, paint, find their art, and choose another picture without coaching. |
| P0.4 | Instrument pairing, selection, round start, first paint, completion, museum visit, and another round. Run a closed alpha with friends and first-time partners on entry-level phones and tablets, including the initial Mexican audience. | Compare queue-to-start, completion, and repeat-round rates with observations of where pairs wait, get lost, or ask for help. Review findings before expanding scope. |
| P1 | Add permanent packs and owner-hosted sharing after validating the free loop. Add optional per-puzzle personal records, a shared public Battle rotation, global matchmaking, and Spanish localization with English support. | Verify guest museum credit and independent ownership, equal Battle access, translated touch layouts, and reserved-server admission. Preserve the existing 2v2 implementation throughout P0. |
| P2 | Daily featured puzzles, collection rewards, optional cosmetics, global and weekly boards, more themed art, and museum customization. | Choose additions using alpha and subsequent player evidence. |

Deferred scope and monetization boundaries are in the [product vision](PRODUCT_VISION.md).

## Proposed data and authority boundaries

| Record | Identity and fields | Authority and use |
| --- | --- | --- |
| Collection definition | Stable collection ID, display name, description, free/earnable/premium classification, optional completion reward and future product/pass reference. | Shared catalog metadata. Derive associated puzzles from their collection IDs so adding a collection and its art only changes data. Leave commerce references unset for Starter. |
| Puzzle definition | Stable puzzle ID (retain current module name), collection ID, display name, description, dimensions, difficulty, background, palette, rows, optional access requirement and competitive eligibility. | Use the existing catalog validator and thumbnail renderer. Inherit collection access by default. Validate unique IDs and collection references. Published IDs survive display-name changes. |
| Permanent access | User ID plus collection ID, with an earned grant or a server-verified purchase entitlement. Free access follows catalog policy. | A server-side access check answers whether this player may independently select a puzzle. Neither museum credit nor a client purchase notification is proof of ownership. |
| Round access | Match and round ID, mode, validated roster, selected puzzle, and access basis (free, personal grant, owning participant, or public rotation). | Server-only, bounded to participating players and the current round. Resolve again on replay, puzzle change, or new roster. Discard on teardown. |
| Artwork completion | User ID and puzzle ID, first completion timestamp and companion user IDs, optional favorite flag, and best server-measured elapsed time per eligible mode. | Versioned durable player data. The museum joins records to current catalog metadata. Count distinct completed IDs in each collection divided by its puzzle count, including legitimately hosted completions. |

**Selection.** Solo checks the selecting player's access. In Duo either participant can sponsor an owned pack after both agree on a picture. The server supplies available choices and rechecks the final puzzle at round start, including direct Solo start, Mystery resolution, and replay. Public Battle selects from the same server-defined rotation across lobbies regardless of ownership. A future private Battle would check the host. Apply the same policy in local and reserved launches. The receiving arena validates the handoff and resolves access from trusted server data before starting play.

**Completion.** Emit a server result once when a board reaches its full tile count, before the session can reset. Capture match ID, round ID, mode, puzzle ID, finish timestamp, elapsed time, and eligible member IDs. Credit both Duo members, including a hosted guest. An abandoned board, timeout, or forfeit alone earns no artwork. For future Battle credit, use the participants on a legitimately finished board. Review Battle eligibility before enabling awards.

**Durability.** Use a server-owned, versioned profile per user in persistent storage shared by lobby and arena. Merge updates atomically by puzzle, preserving the earliest completion and its partners and the fastest eligible time per mode. Identify retries by match and round. Save each member independently, retry transient failures, and surface pending saves accurately. An unavailable profile must never be overwritten with an empty one. Test concurrent sessions and partial pair saves before alpha. MemoryStore admission records can expire without affecting ownership or museum history.

## Next implementation for review — show the Starter Collection

Give a pair choosing its first mosaic a collection name and a recognizable group of pictures. This is the smallest player-visible P0 change that also establishes the IDs needed by the museum. Proposed assignment is all ten current puzzles to one free collection, ID `starter`. New art, lobby changes, profile writes, and purchase flows belong to later milestones.

**Acceptance criteria**

1. Both Solo and Classic Duo display “Starter Collection” with the ten existing mosaics, their original names, thumbnails, difficulty, and dimensions. Each appears once. Difficulty filtering still works and Mystery remains a Duo choice outside the artwork count.
2. Existing puzzle IDs resolve in both places, including the initial `CozyCat`. Catalog queries can list collections and their members. An invalid collection reference produces an actionable diagnostic and leaves valid entries usable.
3. A second free collection can be added through definitions alone and appears as a separate group in both galleries. Collection membership has one source of truth. Grouping uses the existing gallery and thumbnail renderer.
4. Solo start and replay, Duo vote/ready/replay, and public Battle selection still work with the existing IDs. The same group and choices are usable on a narrow touch screen.

**Testing plan for the implementation**

| Check | Procedure and expected result |
| --- | --- |
| Catalog and compatibility | Build the lobby and arena projects. Inspect catalog output in each Studio place and compare the ten IDs, dimensions, and palettes to baseline. Temporarily add a second free collection and a test puzzle, then try an invalid reference. Verify grouping and diagnostics and remove the fixtures. |
| Solo and touch | In lobby Play, open Solo, scroll Starter in portrait and landscape, filter each difficulty, and start Cozy Cat. Finish, replay, then choose another picture. Verify accessible tap targets, original art, elapsed time, and reveal. Repeat on an entry-level phone before accepting mobile usability. |
| Classic Duo and isolation | Start three local clients. Pair two via invitation and run Solo on the third. Confirm both partners see the same group. Finish and replay one agreed puzzle, then choose Mystery. Verify the solo gallery and board stay independent. Repeat pairing through the public queue. |
| Other entry points | Open the standalone arena in two-client Studio preview. Verify the default selection and ready-up. Use four clients in the lobby for a Battle smoke test and check both teams receive identical eligible art. No reserved teleport or live purchase is needed for this milestone. |

Review this catalog and gallery milestone before implementation. The first durable museum entry is the next product gate.
