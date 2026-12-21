# Duo Mosaic content pipeline

## First review batch

[Open the pixel-art review sheet](../content/puzzles/review.png). These nine new original PNGs and the 18 existing puzzles make 27 playable puzzles. The nine new entries are free and span every requested theme. The Starter, Dreamy Landscapes and Garden Minis collections retain their existing IDs, membership and access rules so players keep their artwork and paid-for grants.

| Collection | Puzzle | Grid | Difficulty | Paint tiles |
|---|---|---|---|---:|
| Cute Animals | Snowdrop Penguin | 12×12 | Easy | 74 |
| Sweet Treats | Lemon Tart | 20×20 | Medium | 210 |
| Cozy Nature | Wildflower Can | 20×20 | Medium | 222 |
| Under the Sea | Coral Seahorse | 28×28 | Hard | 299 |
| Space & Stars | Moon Mail | 20×20 | Medium | 153 |
| Fantasy | Mushroom Post | 28×28 | Hard | 388 |
| Cozy Living | Rainy Day Tea | 20×20 | Medium | 231 |
| Seasonal | Autumn Lantern | 28×28 | Hard | 426 |
| Advanced Art | Sunlit Atelier | 40×40 | Hard | 1041 |

The 40×40 example is designed for Solo and Classic Duo. Its single numbered surface is capped at 1000×1000 pixels, within the previous 1024×1024 texture budget. It still creates 1,600 physical tiles and 1,041 number labels. Live mobile testing is required before releasing many boards this size. Existing previews merge same-color runs, and the gallery and museum render puzzles one collection at a time.

The existing economy formula gives base rewards of 18, 36, 62 and 96 Drops respectively for Easy 12×12, Medium 20×20, Hard 28×28 and Hard 40×40, before first-completion, collection and milestone bonuses. Existing contribution checks, receipt deduplication and the daily cap still apply. The review batch contains seven single-puzzle new collections, so their initial completions can earn a collection bonus under the existing economy. The full catalog should fill these collections out into meaningful multi-puzzle sets.

Two future premium collection definitions, Storybook Atelier and Starlight Atelier, are registered as Premium. They are empty and hidden until artwork and an approved permanent-grant system are ready. Competitive matches continue drawing from the common free Easy/Medium pool. The new importer allows eligible grids up to 28×28, and the runtime retains existing eligible artwork up to 32×32.

## Import new artwork

The shared puzzle catalog already discovers ModuleScripts and supplies them to Solo, Duo, Battle, the gallery, Museum, profile completion and rewards. Importing a PNG generates the same definition format. No gameplay integration or uploaded Roblox image ID is needed.

1. Install the tooling dependencies in a local Python environment.

   ```sh
   python3 -m venv .content-venv
   source .content-venv/bin/activate
   python -m pip install -r scripts/requirements-content.txt
   ```

2. Create an original PNG in `content/puzzles/source/`. Design at exactly 12, 20, 28 or 40 pixels square. Integer-upscaled images are also supported if every tile is a perfectly uniform square. Export with nearest-neighbor scaling, no anti-aliasing, at most eight paint colors, and a contrasting background. RGB, RGBA and indexed PNGs are accepted. Fully transparent pixels become background. Partial transparency, gradients with excess colors and malformed images fail validation.
3. Register a collection if necessary in `src/shared/CollectionRegistry.luau`, with a unique stable ID and Free, Earnable or Premium access. Empty collections are hidden. Earnable packs need a corresponding existing shop unlock item. Keep all existing collection IDs and membership when preserving group-level progress.
4. Add a manifest entry in `content/puzzles/manifest.json`. The filename may differ from the permanent puzzle ID. `size` is optional for a one-pixel-per-tile image. Difficulty defaults to Easy for 12, Medium for 20, and Hard for 28/40. The background defaults to the dominant border RGB color on opaque images, or a contrasting built-in background for transparent art. Specify `background` as an RGB hex value if you want a particular color. Colors receive stable numeric keys ordered by frequency, with RGB as the tiebreak. `colorNames` optionally names exact colors. `competitiveEligible` defaults to eligible Free Easy/Medium puzzles, and can explicitly exclude a puzzle.

   ```json
   {
     "id": "MyNewMosaic",
     "name": "My New Mosaic",
     "collectionId": "cozy_nature",
     "source": "source/MyNewMosaic.png",
     "size": 20,
     "difficulty": "Medium",
     "background": "#A2A0CE",
     "colorNames": {"#386F68": "Pine"},
     "competitiveEligible": true
   }
   ```

5. Generate and validate the whole batch.

   ```sh
   python scripts/puzzle_import.py
   python scripts/puzzle_import.py --check
   python -m unittest discover -s scripts -p 'test_puzzle_import.py'
   ```

   Generated modules live in `src/shared/Puzzles/`. Exact nearest-neighbor preview PNGs and a labeled review sheet are generated alongside the source manifest. The tool rejects duplicate IDs (case-insensitive), collisions with legacy modules, unknown collections, unsupported grids, color counts outside 2–8, nonuniform pixels, invalid palette names, low-contrast backgrounds and invalid competitive eligibility. It validates the entire manifest before writing anything. Editing a generated puzzle requires explicit `--replace`. Once artwork is released, prefer a new ID for changed tile layouts so old completion records and leaderboards retain their meaning. Keep generated modules and the source manifest in version control. The in-game runtime separately validates legacy and generated row counts, tile keys and palette references.

6. Rebuild both places with `python3 scripts/publish_alpha.py`. The command creates local place files; publishing is a separate operation.

## Cosmetic mini-release

Six additional Paint Drops items use the existing authoritative transaction, grant, inventory and automatic-equipment system.

| Item | Category | Price | Visual |
|---|---|---:|---|
| Pearl bubbles | Painting effects | 110 | Color-matched paint sparkle plus translucent floating spheres |
| Aurora ribbons | Trails | 150 | Two tapered mint/lavender ribbons |
| Blossomwood frame | Frames | 130 | Rosewood border with four cream flower medallions |
| Comet brush | Brushes | 140 | Violet handle and crossed golden comet tip |
| Cloud bunny | Companions | 230 | Cream cloud body, long ears, pink cheeks and golden charm |
| Lantern festival | Victory effects | 175 | Warm upward-floating lanterns at the edges of the reveal |

`ShopCatalog.luau` holds stable IDs, prices, colors and shared brush/companion model descriptors; the gameplay avatar and live shop preview use the same geometry. Each item has a dedicated illustrated product card. The existing reduced-effects setting suppresses moving cosmetics, painting effects and celebrations and keeps static shop samples available. Arena frame ornaments are noncolliding and nonqueryable, and Battle retains its team canvas frames. All cosmetics are decorative. No external asset or product IDs are necessary.

## Review and testing checklist

- Review all nine artworks, palettes, names and difficulty using the review sheet before authoring the remaining 73 puzzles.
- Run the importer checks and unit tests. Try an invalid ID, duplicate ID, partially transparent PNG, wrong grid size, and nine distinct paint colors. Confirm no modules are written when validation fails.
- Lobby place: open Solo browsing, scroll all 12 collection cards, check the new preview artwork and filters, then open the Museum. Verify legacy artwork progress and Garden Minis ownership persist.
- Arena place: select and complete examples of each size. Check readable tile numbers, paint counts, automatic color advancement, replay and the overhead reveal. Test Sunlit Atelier in Solo and Duo on a low-end phone/tablet and measure rendering and server performance with Studio MicroProfiler.
- Classic Duo: verify both players can select a new puzzle, agree, ready up and see the same artwork; check completion rewards and tile contributions.
- Four-client Battle: verify shared free rotation, countdown, identical boards, color palettes, completion and time. Confirm the 40×40 and earnable/premium packs are excluded.
- Shop: preview and purchase each of the six new cosmetics, verify immediate equip, reload/rejoin and check the saved balance. Verify other players see the avatar and painting cosmetics. Try insufficient funds, repeat purchases and reduced-effects mode.
- Rebuild both places. Verify real cross-place teleports, persistence, graphics performance and touch controls in Studio and on devices before release.

## Expansion target after artwork approval

A possible 100-puzzle distribution retains 14 legacy puzzles in Starter, Dreamy Landscapes and Garden Minis, with 86 across the nine named themes (12 Cute Animals, 10 each Sweet Treats, Cozy Nature and Under the Sea, 9 each Space & Stars, Fantasy, Cozy Living and Seasonal, and 8 Advanced Art). The sample batch establishes the art direction; additional puzzles should expand subject matter, silhouette, composition and palette, and avoid simple recolors. Keep most puzzles at 12×12 or 20×20 and use larger sizes for genuinely more detailed work. Allocate future premium content only after confirming the free rotation and collection balance.

### Review-batch verification

- Six importer unit tests and generated-file checks passed. All 81 Luau source files compiled in the scripted regression harness.
- Scripted checks built and completed all 27 puzzle grids, verified their number labels, replay and cosmetic frame geometry, and exercised the new purchase/equip transactions, existing Battle rotation and viewport/shop flows.
- Both Rojo places built successfully. The local lobby ran in Roblox Studio's iPad 9th Generation emulator and the Museum showed 0/27 artwork on a fresh Studio profile. Studio automation timed out when opening the rebuilt arena. Arena rendering and real low-end device profiling remain pending.
