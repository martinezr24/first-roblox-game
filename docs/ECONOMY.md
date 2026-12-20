# Paint Drops, cosmetics and records

The first economy uses one earnable currency and permanent unlocks. Existing artwork and all original free collections are preserved. Garden Minis contains two new unlockable puzzles. One Duo partner can host them; a partner's museum credit does not grant ownership. Battle rotation remains free-only.

## Initial balance and prices

New and existing profiles start with zero Paint Drops when no economy extension exists. Prices live in `src/shared/ShopCatalog.luau`. These values are alpha balancing assumptions.

- Puzzle completion: difficulty base (12 Easy, 20 Medium, 30 Hard) plus floor(grid area / 24).
- First artwork: 10 additional Drops. Every fifth unique artwork: 25 additional Drops. Completing a collection: 40 additional Drops.
- A cooperative player needs at least two tiles or 5% of the board, whichever is greater, and a round lasting at least eight seconds to earn currency. Both players still receive existing legitimate museum credit.
- Battle participation earns half of the puzzle base award, rounded down. A win earns the full base. The player needs at least three tiles or 8% of the board, whichever is greater, and at least ten seconds of play. Only normal completed or timed-out matches qualify. Forfeits and incomplete arrivals earn no currency or competitive victories.
- There is a shared 600-Drop daily cap using UTC days. Artwork completion and competitive records continue after the cap. There is no AFK income.

The existing v1 profile adds an optional economy section containing balance, inventory, equipment, equipment timestamps, daily earnings, Battle victories, Battle completed boards, and best Battle times. Round receipts apply awards atomically with legitimate completion records. Shop costs always come from the server catalog; purchases check the latest balance and ownership inside UpdateAsync. Equipment changes require ownership and use timestamp comparisons. Studio uses the existing isolated mock profile when configured.

## Pavilion and cosmetics

Use the pavilion's proximity prompt. Browse item categories, select Preview, then Unlock or Equip. Select Unequip to restore the default. Item cards show a visual sample and the current ownership/equipment status. The initial assortment includes painting effects, trails, brush skins, a paint sprite, frames, studio colors, a victory effect and Garden Minis. All are deterministic permanent grants. Robux catalog entries can eventually specify a separate currency and an approved product or pass reference; the current server purchase handler accepts Paint Drops only.

Trails, brush ornaments and companions are rendered locally for each viewer from replicated server-owned player attributes. Tile effects use the painter's server-selected cosmetic. Frames and studio colors appear on the cooperative host's arena, and competitive team colors are preserved. Reduced effects hides cosmetic trails, ornaments and particles. Decorative objects have no collision or paint interaction.

## Records

The Mosaic Records display near Battle shows leading puzzle completion and victory totals, with a prompt for top-ten individual puzzle times by Solo, Classic Duo and Battle. Battle times count completed boards only. Global rankings use integer milliseconds for best times and monotonic min/max updates to Roblox OrderedDataStores. They are derived from successful profile writes, and existing records are submitted when profiles load. Requests are paced and cached; records may lag behind a completion, especially when joining with many historical records or when Roblox throttles requests. Profiles remain authoritative if a ranking submission fails; joining later attempts to repopulate the derived ranking. Studio rankings are process-local.

## Testing checklist

1. In a one-client Studio session, finish a starter puzzle with normal movement. Check the reward toast, museum progress and balance at the Pavilion. Replay and check that repeat completions earn the base amount.
2. Open the shop on phone and tablet emulators. Check card previews, insufficient funds, unlock, equip, unequip, and scrolling to every category.
3. Earn enough Drops to unlock Garden Minis. Check that an unowned player cannot start its puzzles alone. Confirm that an owner can select them and a Duo partner can share them. Complete both to receive the collection reward.
4. With two clients, equip a trail, painting effect, frame, environment, brush, sprite and celebration. Confirm shared visuals, unobstructed painting and reduced-effects behavior. Leave, respawn and rematch.
5. With four clients, finish Battle and check the normal participation versus win award, team-colored arena, and Victory records. Disconnect or forfeit and verify the currency is not awarded. Check no advantage is gained from cosmetics.
6. In the private published experience, test rejoin and lobby/arena transitions, ensuring balances, collection unlocks and equipment survive. Open the global records display after the cache refresh; verify separate time rankings and that slower replays cannot replace faster records.
7. Check failures with DataStore access disabled in a test environment, then retry. Profile progress and purchases must wait for confirmed saves without replacing prior data. Studio's default mock store resets when the session stops.
8. Verify no real purchase prompt appears and no product IDs are configured.

Roblox API reference: https://create.roblox.com/docs/reference/engine/classes/OrderedDataStore
