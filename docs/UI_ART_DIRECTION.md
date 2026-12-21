# Art direction and mobile UX refinement

## Audit and implementation stages

| Area | Previous experience | Updated direction |
| --- | --- | --- |
| Storefront | The December 20 recordings show narrow cards, mostly empty filtered pages and sparse sample previews | Featured Petal Shimmer, six responsive category controls, compact filtered grids, original product illustrations, and an expanded product page with ownership and affordability progress |
| Currency | The balance and flight animation work, with few visible links between rewards and cosmetics | Refined glossy turquoise and lavender droplet, balance pulse, affordability bars, and a next-unlock hint in the existing results panel |
| Lobby | Tiny text-only navigation, with Play remaining visible behind the shop | Illustrated Shop, Collection, Friends and Records shortcuts, prominent Play, and safe-area spacing with actions hidden behind modal pages |
| Gallery, museum and results | Similar visual weight for most controls | Shared cream, ink and lavender palette; rounded headings; purple primary actions; collection and best-time highlights |
| World | The recordings show a sparse, bright island with a flat shop silhouette and noisy arena ground | Pitched violet pavilion roof, striped valance, decorative paint crest, layered trees and planting, gallery pergola, cafe seating, plaza medallion, restrained lighting and matte garden materials |

The shared tokens live in `src/shared/DesignTokens.luau`. The droplet is built from GUI shapes in `PaintDrop.luau`, and original shop illustrations and 3D samples are constructed in Luau. No uploaded assets or invented asset IDs are required. The existing sound group controls the bundled click and reward cues. The browser [layout preview](UI_PREVIEW.html) illustrates the card arrangement and colors with a sample balance. It is a static preview; actual gameplay renders in Roblox.

Product previews render only the selected sample, using a continuous tapered ribbon, miniature garden, or distinctive cosmetic shapes and colors. The camera and paint sample animations are canceled when the preview closes. Preview avatars are original neutral sample figures. Reduced effects suppresses the sample motion, button motion and flying reward droplets. Ordinary gameplay actions and server confirmation remain independent from animation. Shop, museum and records shortcuts use the existing server-side lobby checks, and the existing profile transaction validates prices, grants and equipment. Records retain rate-limited reads.

The four supplied recordings were inspected visually. They contain no audio track. Existing licensed/bundled sound cues are reused and pitch sequences distinguish tile, color and puzzle completion. Scenery uses anchored, low-detail parts, merged artwork color runs, and distance-limited ambient motion. The scripted geometry fixture counted 1,199 lobby parts, 170 artwork color runs and 289 cozy arena scenery objects, with all arena decorations noncolliding and nonqueryable. Device frame rates still require a real Roblox playtest.

## Testing checklist

- On phones in portrait and landscape, tablets and desktop, confirm the wallet and settings leave Roblox's native controls clear. Verify shortcuts and Play are within safe areas and do not block jump/movement controls.
- Check the compact dock at safe-area sizes of 320×568, 393×778, 568×232 and 780×344 (phone), 768×970 and 1024×670 (tablet), and 1280×720 and 1920×1080 (desktop). Touch buttons should remain at least 44 pixels tall and wide. Rotate the camera near destinations and walk toward and away from signs. Labels should shrink on touch devices, disappear beyond their visibility range, and clear the wallet, settings, native controls and other nearby labels.
- Open and close Settings, cycle music and SFX levels, toggle reduced effects and verify the existing saved audio preferences.
- Open the Pavilion from both its prompt and the shortcut. Check the featured section, all six category buttons, compact filtered results and affordability progress at 74/80 Drops. Confirm 1/2/3-column layout as usable width changes, readable labels, clear pricing and no horizontal clipping. Check that Play is hidden while shop, museum or records is open.
- Inspect effects, trails, frames, brush, companion, environment, celebration and puzzle-pack previews. Open, close and reopen repeatedly. Check that preview animations stop on exit and that reduced effects uses static previews.
- Try an item with insufficient balance, unlock an affordable item, equip and unequip it. Confirm server-saved inventory and wallet update only after the request succeeds. Leave, respawn, rejoin and verify data.
- Complete Solo, Duo and Battle puzzles. Watch the independent manual Continue reveal, reward flight, balance pulse, personal-best and collection-completion messages, and the next-unlock hint. Check reduced-effects behavior and audio mute.
- Join and invite a partner using Friends and the physical Duo destination. Open shop and museum from the lobby and verify they are unavailable while playing or actively queued.
- Walk around the plaza, pavilion, museum and Battle arch. Inspect the new architecture, collision, prompts, camera visibility, and performance on a lower-end phone.
- Publish both places to the restricted experience for actual cross-place persistence, audio and device verification. No Robux purchase actions are enabled.

The browser mockup and scripted viewport checks cannot validate real Roblox rendering, safe-area behavior or device frame rate; those require a Studio device-emulator or live playtest.
