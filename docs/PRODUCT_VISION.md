# Duo Mosaic — Create Together.

Give two friends a place to walk around a giant pixel canvas, paint it together, and keep the artwork they made. A successful round ends with a picture worth revisiting and an easy way to choose the next one together.

## Who we are building for

Our initial audience hypothesis is casual, creative Roblox players who enjoy cute art, collecting, and spending time with friends. Design for a first-time player on a small touch screen, including entry-level phones and tablets. Start with Mexico and Spanish-speaking communities while supporting English-speaking players. Closed alpha should test these assumptions with actual pairs, including players new to Roblox.

## The experience from spawn to the next canvas

1. Spot Classic Duo from spawn. Invite a friend or find a painting partner.
2. Browse themed collections, agree on a mosaic, and enter its physical 3D canvas.
3. Pick colors manually and walk over matching tiles. Both friends can use every color, divide up the picture, or help each other finish. Preserve tile animations, sound, and the existing painting controls.
4. Finish the picture and enjoy the cinematic reveal. Each participant earns a permanent museum entry for the completed artwork.
5. Discover the next picture in the collection or replay together. Elapsed time and optional personal records give returning players another reason to revisit favorites.

| Experience | Product commitment |
| --- | --- |
| Classic Duo | Flagship. Two players, one shared picture, a shared palette, and time to talk and paint at their own pace. Keep the pair together for the next choice. |
| Solo Studio | An immediate option when a partner is unavailable. Use the same art, engine, palette, collection credit, and optional personal records. |
| Mosaic Battle | Optional friendly 2v2. Visible opposing teams paint identical boards with equal colors and opportunities. The first team to finish wins. A shared public rotation is open to everyone. |
| Time Attack | Integrate elapsed time into Solo and Duo. Standard painting has no countdown. Later, players may opt into chasing their own best. Consider medals only if playtesting shows demand. |
| Mosaic Museum | Long-term progression. Browse finished art by collection, see completion percentage, first completion date, painting partners, and best times by mode. Favorites, showcases, and collection cosmetics can follow. |

## Mosaic Island

Use the supplied layout as a hierarchy and sightline guide. From the central spawn, face the prominent Classic Duo arch straight ahead. Keep Solo Studio to the left, Battle to the right, and the museum on the returning path behind spawn. Preserve the fountain, short paths, pastel island, and existing footprint. Repurpose the dedicated Time Attack landmark. Fold future records into the museum or Battle area and pack discovery into the gallery and museum. Verify the first view on a phone before moving geometry.

## Artwork and access

Aim for roughly 12–15 free starter puzzles and future free updates. The free experience includes the full Solo and Duo loop, public Battle, and a personal collection. Possible themes include Cute Animals, Sweet Treats, Cozy Homes, Ocean Friends, Dreamy Landscapes, and seasonal art.

The primary paid offering is permanent access to themed artwork. One owner can host a premium puzzle for a Duo partner. Both keep completion credit, and the guest's access to play that pack independently still depends on personal ownership or an earned unlock. Public Battle may feature premium artwork for anyone in the rotation. If private Battle is introduced, its host can select owned packs.

Pricing hypotheses for later validation are 99 Robux for 8–12 puzzles, 149 for a larger collection, and 249–399 for bundles. Possible later cosmetics include trails, brush or roller appearances, paint effects, celebrations, and museum decorations. Competitive advantages, loot boxes, complex currencies, and battle passes are outside the product direction.

## Development boundaries

Keep the Rojo lobby and arena projects, configurable mode rules, independent sessions, shared painting engine, and local Studio multiplayer workflow. The server decides admission, puzzle access, completion, and time. Keep artwork data-driven and keep UI and effects lightweight. Preserve the reserved-server path for future cross-server play. Evaluate new features by the step they improve in the friend-to-canvas-to-museum loop.

Ranked play, standalone Time Attack matchmaking, three- or four-player co-op, trading, pets, and large lobby expansions are deferred. Revisit these only through an explicit product decision. See the [roadmap and implementation audit](ROADMAP.md) for sequencing.

## Progression expansion

The December 2026 progression milestone adds Paint Drops through active puzzle play, collection completion and friendly Battle participation. Players may unlock additional artwork, decorative equipment and studio themes with earned Drops. Paint companions are cosmetic ornaments. The game retains its cooperative painting identity and equal competitive gameplay. See [economy design](ECONOMY.md) for alpha prices, award limits and permanent unlock behavior. Real Robux transactions require a later implementation milestone.
