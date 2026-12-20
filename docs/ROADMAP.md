# Duo Mosaic roadmap

## Implementation audit

Baseline is the local Rojo working tree, including in-progress changes. “Implemented” describes reachable source paths. Studio, device, and live-server results still need verification. Paths below are relative to the repository root.

| Area | Status and evidence | Decision |
| --- | --- | --- |
| Classic Duo and Solo | Implemented. Lobby prompts and launchers lead into Gameplay/PaintingSession. Duo supports matching votes, ready-up, mystery selection, and replay. Solo starts directly from the gallery. Both use a server elapsed clock. | Preserve both entry paths and the Shared palette. Keep the Assigned variant a Studio comparison only. |
| Pair formation | Play and the arch share the local roster, invitation lifecycle and queue. Native Roblox invites can suggest the inviter. Invited Duos stay paired in the plaza and can opt into another round. | Verify native invite delivery and reserved group returns in a published test experience. Global matching remains P1. |
| Canvas and reveal | Implemented. Gameplay/PaintBoard, MosaicWorld, and shared/PuzzleState handle physical tiles, per-seat color selection and single-count paint. Main.client, MosaicEffects, and MosaicHUD handle the overhead reveal, sound, tile feedback, and results. | Keep one engine across modes. The server already knows the last tile, participants, and elapsed time. |
| Artwork discovery | Implemented in source. Sixteen free puzzles span four themes. The original ten belong to Starter and six original sample puzzles fill the three additional collections. PuzzleCatalog groups playable entries, and PuzzleGallery builds one collection at a time with difficulty filters. | Verify mobile layout and confirm both places using the [Studio checks](../README.md#browse-and-test-collections-in-studio). |
| Completion and museum | Solo and Duo server results feed versioned profiles and gallery progress. The south entrance opens the personal museum using those records. | Verify saved artwork and first-time announcements across both places. |
| Lobby | Four-destination layout implemented in source. Central spawn faces the pink Duo path. Solo and Battle flank the plaza, with the museum to the south and the fountain in the southwest garden. All four destinations have proximity prompts. | Verify spawn sightlines, prompt access, and path readability in Studio and on a phone. |
| Battle | Implemented 2v2 in local and reserved arenas with shared palettes, independent grids, a synchronized start and server-authoritative results. The shared Free Easy/Medium rotation is aligned by UTC hour and excludes opted-out puzzles. | Validate four-client queues, cancellation, respawn, timeout, rematch, and published reserved-server arrival. Cross-server matchmaking remains future work. |
| Infrastructure | Partial. The two project files share gameplay and puzzle modules. LocalLauncher isolates sessions. ReservedLauncher, MatchHandoff, and Arena.server implement ephemeral roster admission. PlaceConfig defaults to Local and zero place IDs. | Preserve local preview and reserved routing. A handoff admits known players. A global queue and durable player profiles are separate work. |
| Touch and alpha readiness | Partial. The gallery scrolls, the HUD handles touch layouts, and thumbnails merge same-color runs. README contains Studio multiplayer and emulator scenarios. | Low-end performance, ease of pairing, and replay appeal need real-device and player evidence. Server analytics and the closed-alpha protocol are implemented. Device and player findings are pending. |
| Access and language | Free, Premium, and Earnable metadata exists. The playable catalog currently includes only Free definitions. Spanish localization and personal grants are pending. | Introduce server-side access checks per roster before offering restricted packs. Keep IDs independent of translated names. |

## Prioritized milestones

| Priority and order | Deliverable | Review gate |
| --- | --- | --- |
| P0.1 | Starter Collection and shared collection browsing. | Working in player testing. |
| P0.2a | Persistent artwork, first completion, counts, Solo and Duo records, and gallery progress implemented in source. | Run the [persistence checks](../README.md#test-progression-across-sessions) with both clients and both places. |
| P0.2b | Personal museum implemented in source with collection browsing, artwork details, and first-time results. | [Test the museum](../README.md#test-the-museum-in-studio) with new and returning partners. Partner display remains future work. |
| P0.3 | Quick Play, invitation states, Solo queue fallback, leader-controlled two-player parties for both modes, party return restoration, skippable first-puzzle hints and another round together implemented in source. | [Test the social loop](../README.md#local-social-and-onboarding-tests) with first-time partners on phones and tablets. Validate wayfinding and puzzle length before expanding Starter. |
| P0.4 | Instrument pairing, selection, round start, first paint, completion, museum visit, and another round. Run a closed alpha with friends and first-time partners on entry-level phones and tablets, including the initial Mexican audience. | Compare queue-to-start, completion, and repeat-round rates with observations of where pairs wait, get lost, or ask for help. Review findings before expanding scope. |
| P1 | Add permanent packs and owner-hosted sharing after validating the free loop. Consider optional personal record challenges, global matchmaking, and Spanish localization with English support. | Verify guest museum credit and independent ownership, equal Battle access, translated touch layouts, and reserved-server admission. Preserve the existing 2v2 implementation throughout P0. |
| P2 | Daily featured puzzles, collection rewards, optional cosmetics, global and weekly boards, more themed art, and museum customization. | Choose additions using alpha and subsequent player evidence. |

Deferred scope and monetization boundaries are in the [product vision](PRODUCT_VISION.md).

## Catalog and player data

| Record | Identity and fields | Authority and use |
| --- | --- | --- |
| Collection definition | Stable ID, display name, description, order, and access in CollectionRegistry. | Shared metadata. Empty groups stay hidden. Rewards and commerce identifiers are future additions. |
| Puzzle definition | Module name as stable ID, collectionId, name, dimensions, difficulty, background, palette, rows, optional competitiveEligible flag. | PuzzleCatalog validates definitions and builds the free list. PuzzleGallery groups the server list without changing votes. The optional flag excludes a puzzle from the current Free Battle rotation. |
| Permanent access | User ID plus collection ID, with an earned grant or a server-verified purchase entitlement. Free access follows catalog policy. | A server-side access check answers whether this player may independently select a puzzle. Neither museum credit nor a client purchase notification is proof of ownership. |
| Round access | Match and round ID, mode, validated roster, selected puzzle, and access basis (free, personal grant, owning participant, or public rotation). | Server-only, bounded to participating players and the current round. Resolve again on replay, puzzle change, or new roster. Discard on teardown. |
| Artwork completion | Profile v1 stores first completion time, optional first partner ID, and total count per puzzle ID. | Distinct completed artwork determines gallery percentages. Future hosted completions can use the same records. |
| Personal record | Fastest server-measured seconds per puzzle and mode. | A faster replay updates that mode’s time while preserving the first completion. |

**Future selection.** Replace the global Free check with server-side filtering over validated definitions for each roster. Solo checks the selecting player's access. In Duo either participant can sponsor an owned pack after both agree on a picture. The server supplies available choices and rechecks the final puzzle at round start, including direct Solo start, Mystery resolution, and replay. Public Battle selects from the same server-defined rotation across lobbies regardless of ownership. A future private Battle would check the host. Apply the same policy in local and reserved launches. The receiving arena validates the handoff and resolves access from trusted server data before starting play.

**Completion and durability.** PaintingSession sends each Solo or Duo finish to the server-side PlayerData service. Both participants receive independent updates. ProgressProfile merges against the latest stored value, deduplicates match and round IDs, and preserves other fields. The [profile and recovery guide](../README.md#persistent-artwork-and-records) describes the schema, test environments, and retry limits. Battle credit remains deferred.

## P0.1 acceptance — Starter Collection

All ten original puzzles use `starter`. Cute Animals, Sweet Treats, and Dreamy Landscapes now have two Free sample puzzles each. Player records do not grant access. See the [authoring guide](../README.md#add-a-collection) for adding content.

**Acceptance criteria**

1. Both Solo and Classic Duo display “Starter Collection” with the ten existing mosaics, their original names, thumbnails, difficulty, and dimensions. Each appears once. Difficulty filtering still works and Mystery remains a Duo choice outside the artwork count.
2. Existing puzzle IDs resolve in both places, including the initial `CozyCat`. Catalog queries can list collections and their members. An invalid collection reference produces an actionable diagnostic and leaves valid entries usable.
3. New free collections can be added through definitions alone and appear as separate groups in both galleries. Collection membership has one source of truth. Grouping uses the existing gallery and thumbnail renderer.
4. Solo start and replay, Duo vote/ready/replay, and public Battle selection still work with the existing IDs. The same group and choices are usable on a narrow touch screen.

**Testing plan for the implementation**

| Check | Procedure and expected result |
| --- | --- |
| Catalog and compatibility | Build the lobby and arena projects. Inspect catalog output in each Studio place and compare the ten IDs, dimensions, and palettes to baseline. Temporarily add another free collection and a test puzzle, then try an invalid reference. Verify grouping and diagnostics and remove the fixtures. |
| Solo and touch | In lobby Play, open Solo, scroll Starter in portrait and landscape, filter each difficulty, and start Cozy Cat. Finish, replay, then choose another picture. Verify accessible tap targets, original art, elapsed time, and reveal. Repeat on an entry-level phone before accepting mobile usability. |
| Classic Duo and isolation | Start three local clients. Pair two via invitation and run Solo on the third. Confirm both partners see the same group. Finish and replay one agreed puzzle, then choose Mystery. Verify the solo gallery and board stay independent. Repeat pairing through the public queue. |
| Other entry points | Open the standalone arena in two-client Studio preview. Verify the default selection and ready-up. Use four clients in the lobby for a Battle smoke test and check both teams receive identical eligible art. No reserved teleport or live purchase is needed for this milestone. |

The content expansion adds five rectangular grid sizes (14×10, 16×12, 12×18, 20×12, and 24×18), preserves the original ten IDs, and derives counts from existing profiles. The shared world fits the canvas frame to the selected dimensions and the shared thumbnail renderer retains the grid aspect ratio. See the [expanded content checks](../README.md#browse-and-test-collections-in-studio).

The next review gate is a first-time pair reaching a shared canvas, finding their finished art and painting together again without coaching.

P0.4 instrumentation and review criteria are in [Analytics](ANALYTICS.md) and the [closed alpha playtest plan](PLAYTEST_PLAN.md).

## Earnable progression and customization

The Paint Drops milestone adds the Pavilion shop, Garden Minis unlockable artwork, persistent cosmetic equipment, and Mosaic Records. Battle now records eligible victories and completed-board times separately from cooperative museum progress. See [economy balancing, persistence and playtests](ECONOMY.md). Real Robux purchase configuration remains deferred until a product decision and live commerce testing.
