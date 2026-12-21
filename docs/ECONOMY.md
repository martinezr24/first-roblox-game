# Paint Drops, cosmetics and records

The first economy uses one earnable currency and permanent unlocks. Existing artwork and all original free collections are preserved. Garden Minis contains two new unlockable puzzles. One Duo partner can host them; a partner's museum credit does not grant ownership. Battle rotation remains free-only.

## Initial balance and prices

New and existing profiles start with zero Paint Drops when no economy extension exists. Prices live in `src/shared/ShopCatalog.luau`. These values are alpha balancing assumptions.

- Puzzle completion: difficulty base (12 Easy, 20 Medium, 30 Hard) plus floor(grid area / 24).
- First artwork: 10 additional Drops. Every fifth unique artwork: 25 additional Drops. Completing a collection: 40 additional Drops.
- A cooperative player needs at least two tiles or 5% of the board, whichever is greater, and a round lasting at least eight seconds to earn currency. Both players still receive existing legitimate museum credit.
- Battle participation earns half of the puzzle base award, rounded down. A win earns the full base. The player needs at least three tiles or 8% of the board, whichever is greater, and at least ten seconds of play. Only normal completed or timed-out matches qualify. Forfeits and incomplete arrivals earn no currency or competitive victories.
- There is a shared 600-Drop daily cap using UTC days. Artwork completion and competitive records continue after the cap. There is no AFK income.

The existing v1 profile adds an optional economy section containing balance, inventory, equipment, equipment timestamps, daily earnings, Battle victories, Battle completed boards, and best Battle times. Round receipts apply awards atomically with legitimate completion records. Shop costs always come from the server catalog; purchases check the latest balance and ownership inside UpdateAsync. A successful cosmetic purchase charges, grants and equips in the same transaction, replacing the previous item in that category. Timestamp comparisons preserve a newer equipment choice across delayed transactions. Puzzle packs grant access. Studio uses the existing isolated mock profile when configured.

## Pavilion and cosmetics

Use the pavilion's proximity prompt or Shop shortcut. Browse item categories, select Preview, then Unlock & equip for a cosmetic or Unlock for a puzzle collection. Previously owned cosmetics can be equipped or unequipped at any time in the shop. Item cards show a visual sample and the current ownership/equipment status. The initial assortment includes painting effects, trails, brush skins, a paint sprite, frames, studio colors, a victory effect and Garden Minis. All are deterministic permanent grants. Robux catalog entries can eventually specify a separate currency and an approved product or pass reference; the current server purchase handler accepts Paint Drops only.

Trails, brush ornaments and companions are rendered locally for each viewer from replicated server-owned player attributes. Tile effects use the painter's server-selected cosmetic. Frames and studio colors appear on the cooperative host's arena, and competitive team colors are preserved. Reduced effects hides cosmetic trails, ornaments and particles. Decorative objects have no collision or paint interaction.

## Records

Mosaic Records opens from the lobby shortcut or the physical display near Battle. It has three tabs.

- **Global Rankings** shows the ten leading players for total completed rounds (including repeats and completed Battle boards), distinct museum artwork, and lifetime Battle victories. The dedicated current-player row shows an exact rank within the first 100 entries. Published scores beyond that window show `100+`. An unpublished or unavailable score has a separate status. This bounds reads to one sorted page per global metric, with an optional score lookup for the requesting player.
- **Puzzle Records** browses collections, then individual puzzle boards for Solo, Classic Duo or Battle. Thumbnails use the existing artwork renderer. Competitive filters exclude puzzles outside the free rotation. The client requests only the selected leaderboard, caches recent results and coalesces rapid changes. Time values are displayed in minutes, seconds and hundredths of a second. The existing individual ranking keys and best-time millisecond data are preserved. Teammate names are included when the saved best-time record identifies the partner. Legacy first-partner data is used only when a single completion proves that pairing; otherwise the time remains visible without guessing a teammate. Cooperative rows are still individual leaderboard entries.
- **My Stats** reads the player's already-saved profile, including lifetime totals, distinct museum artwork, collection progress, victories, recorded Battle win rate and personal best times grouped by collection. No leaderboard requests are needed. Win rate starts with qualifying Battle matches saved after this feature was introduced, because earlier profiles recorded victories and completed boards without a reliable played-match denominator.

The existing ordered stores use monotonic min/max updates, with the new `Unique` ranking derived from the saved artwork IDs. Existing profiles populate it on subsequent profile loads or completion saves. Best-time partner fields and Battle match counters are optional, backwards-compatible profile extensions. The server matches a teammate to the published milliseconds and only returns the partner ID; it reuses loaded profiles and a bounded, budget-aware cache for offline profile reads. Rankings may lag behind a completion when Roblox throttles requests. Profiles remain authoritative if a ranking submission fails. Studio rankings are process-local.

### Records testing checklist

- Open Records on a phone, tablet in both orientations and desktop. Check tabs, scroll, 44-pixel navigation targets, medal colors, avatar thumbnails, usernames and the global rank row.
- Finish and replay a puzzle. Total completions should increase twice, unique museum artwork once. Rejoin an older profile and check prior records and unlocks remain present.
- Browse several collections and switch Solo, Classic Duo and Battle. No leaderboard read should occur until an individual puzzle is opened. Switch quickly between ranked boards and tabs; late results must stay with their original board. Check empty boards and temporary failures with Try again.
- With two clients, complete a Duo puzzle with one partner, improve the best with a different partner, then finish a slower replay. The leaderboard should retain the faster time and its matching teammate. Older records without a provable partner should still show the saved time.
- With four clients, complete a qualifying Battle round and a loss. Verify lifetime victories, the tracked win-rate denominator, and Battle best times only for completed boards. Replays must not duplicate outcome counters.
- Test with more than 100 puzzles and more than 100 ranking entries. Collection browsing should remain bounded to the open collection. The top ten list and exact current-player rank within 100 should remain accurate; players beyond the rank window show `100+` once their score is published.


## Testing checklist

1. In a one-client Studio session, finish a starter puzzle with normal movement. Check the reward toast, museum progress and balance at the Pavilion. Replay and check that repeat completions earn the base amount.
2. Open the shop on phone and tablet emulators. Check card previews, insufficient funds and scrolling to every category. Buy a cosmetic and verify it appears as equipped after the save succeeds. Buy a second item in that category, unequip it, equip a previously owned cosmetic, and check that a puzzle pack simply unlocks its artwork.
3. Earn enough Drops to unlock Garden Minis. Check that an unowned player cannot start its puzzles alone. Confirm that an owner can select them and a Duo partner can share them. Complete both to receive the collection reward.
4. With two clients, equip a trail, painting effect, frame, environment, brush, sprite and celebration. Confirm shared visuals, unobstructed painting and reduced-effects behavior. Leave, respawn and rematch.
5. With four clients, finish Battle and check the normal participation versus win award, team-colored arena, and Victory records. Disconnect or forfeit and verify the currency is not awarded. Check no advantage is gained from cosmetics.
6. In the private published experience, test rejoin and lobby/arena transitions, ensuring balances, collection unlocks and equipment survive. Open the global records display after the cache refresh; verify separate time rankings and that slower replays cannot replace faster records.
7. Check failures with DataStore access disabled in a test environment, then retry. Profile progress and purchases must wait for confirmed saves without replacing prior data. Studio's default mock store resets when the session stops.
8. Verify no real purchase prompt appears and no product IDs are configured.

Roblox API reference: https://create.roblox.com/docs/reference/engine/classes/OrderedDataStore
