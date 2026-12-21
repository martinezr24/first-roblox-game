# Painting experience refinement

## HUD and interaction

The painting HUD uses the established cream/mint/lavender design system. A compact title and large animated progress track show the shared completion percentage and exact tile count. Battle retains both team bars and the elapsed/time-limit information. The existing Options control opens the audio/effects controls and the relevant replay/return navigation. Onboarding instructions remain contextual.

The numbered color swatches reflow into balanced rows for palettes of two to eight colors. Each displays remaining tiles, completed colors show a checkmark, and the selected color has a purple outline. Assigned palettes still distinguish a partner's colors. Both Solo and multiplayer use the same server-side board logic. Finishing a color advances any player who had selected it to the next unfinished permitted color, wrapping around the palette. Manual selection remains available for unfinished permitted colors. The server still validates movement and all tile outcomes.

## Blossom Garden

The default painting environment is an original blossom garden with layered island foundations, paving and mosaic inlays, planter beds, blossom trees, an arbor, lanterns, decorative seating and perimeter rails. Its decoration is noncolliding and nonqueryable, and the actual board dimensions, floor height, spawn positions and invisible boundary remain the same. Battle has matching shallow paths and team-specific banners without the larger garden ornamentation.

- `src/shared/PaintingEnvironments.luau` contains palette and lighting definitions.
- `src/server/Gameplay/ArenaScenery.luau` builds the garden and applies visual color roles.
- `src/server/Gameplay/MosaicWorld.luau` chooses the environment and preserves the existing artwork-frame override.
- `src/client/Modules/ArenaAtmosphere.luau` applies local lighting and haze, animates a small number of petals and tree crowns, and restores the previous lighting when leaving an arena.

The existing Sea Glass and Lavender Studio unlocks recolor the shared garden architecture. Future environments can add a definition and an authorized shop item that resolves to it. Battle always uses the neutral Battle Court definition and retains fixed team colors. No environment changes painting capability, award amounts or competitive movement.

## Feedback and completion

Painting keeps the localized bounce, color-matched particles and pitched sound. Brief ribbons emphasize adjacent consecutive tiles. Petal Shimmer and Sea Glass have different particle behavior and original shaped flecks. Milestone pulses occur at 25%, 50% and 75% and finished colors shimmer once. Visual effects are capped, short-lived, and suppressed by reduced effects; audio respects the existing separate SFX preference.

The full reveal plays a six-band translucent wave, hides the gameplay HUD, and moves overhead. After around three seconds of overhead viewing, a small Continue button appears in the reserved bottom safe area. Players may admire the mosaic indefinitely. Reduced effects snaps the camera into place and suppresses decorative particles. Continue opens the existing results panel; View Artwork dismisses it and restores the same overhead view. Each player controls their own results panel. Completion and rewards are saved by the server immediately, with the cosmetic reward transfer held until the player opens results. Results show the original art, time, tiles, confirmed reward and collection progress, with individual contributions and avatar portraits for Duo. In Battle, the preview is labeled as the target if the player's board is incomplete, alongside both teams' results. Collection completion earns a gold highlight and distinct visual and sound celebration; a personal best has its own cue.

Each saved round's exact awarded Drops are recorded with its existing deduplication receipt, pruned using the existing 24-hour retention window. The result screen waits for a matching server acknowledgment and displays pending saves without estimating rewards. A Battle result that was ineligible for rewards displays zero. Currency balances and collection rules remain in the existing profile transaction. Portraits use Roblox's documented avatar-thumbnail URI, populated with actual member user IDs; Studio-only users display initials.

## Playtest checklist

1. Start an Easy Solo puzzle on phone portrait and landscape, tablet and desktop. Check the progress bar, selected swatch, counts, readability and spacing around native movement and jump controls.
2. Finish a color and confirm the checkmark and automatic next-color selection. Select another unfinished color manually. Check two-player shared selection and the Studio assigned palette. Attempt selection of a finished color and check that it cannot change the server selection.
3. Open Options during painting and verify music, SFX, reduced effects, choose puzzle and return. Close it and ensure the palette returns. Verify onboarding and the synchronized countdown. Join from the lobby on a slower client and confirm the full board, avatar and camera settle before the three-second countdown starts. In Duo and Battle, stagger client arrivals, reset an avatar during preparation or countdown, and confirm the server waits for the current roster's readiness before unlocking movement together.
4. Walk the complete Blossom Garden perimeter and around the board. Jump against the boundary and inspect the spawn position, unobstructed walks, frame and art. Equip each existing garden environment, and test that Battle retains the same court for both teams.
5. Paint several adjacent tiles with defaults, Petal Shimmer and Sea Glass. Verify distinctive feedback, restrained particles, pulse thresholds and reduced-effects cleanup. Check a larger puzzle on a lower-end device.
6. Finish Solo and Duo. Confirm the camera reveals the entire artwork without gameplay UI, Continue appears after the viewing interval, and the results remain closed until pressed. Wait and verify the art remains visible indefinitely. Check thumbnail, time, reward, collection statistics, portraits, tile contributions, artwork-only view and replay or continuation. In Duo, open and close the results on one client while the other keeps admiring, then request Play Again and confirm the other client remains in the artwork view until it also opts in. Verify saved progress arrives even before Continue, and the confirmed reward flies to the balance when results open.
7. Complete a collection and retry a puzzle for a faster personal time. Verify that each eligible achievement is acknowledged once, even if the save finishes late, and that reward amounts match the persistent balance.
8. Test four-player Battle with full completion, time limit, and forfeit. Verify both team bars, winning/losing results, contribution counts, awarded Drops and rematch. Confirm no cosmetic changes painting speed, access or scoring.
9. Return to the lobby and rejoin. The temporary harbor garden has a departure arch, palette medallion, flower planters, seating, water, distant islands and clouds. Verify that the same spawn position, invisible boundaries, return retry and preview restart still work. Check that local garden lighting is restored on leaving, audio preferences persist, and artwork, records and currency survive the transition. Check that the Paint Drop icon and amount are visible in both places, and preview each shop category on a phone and desktop, including Back, Unlock & equip, Equip and Unequip.

Roblox avatar thumbnail reference: https://create.roblox.com/docs/projects/assets
