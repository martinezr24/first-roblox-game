# Art direction and mobile UX refinement

## Audit and implementation stages

| Area | Previous experience | Updated direction |
| --- | --- | --- |
| Storefront | Narrow rows, small icons and hidden actions | Responsive grid, scrollable categories, illustrated products, separate full-size preview with purchase/equipment state |
| Currency | Repeated Paint Drops text | Original turquoise and lavender UI droplet with a high-contrast number and earned-currency animation |
| Lobby | Persistent status and audio panel | Compact wallet, settings drawer, prominent purple Play action, Shop, Collection and Friends shortcuts |
| Gallery, museum and results | Similar visual weight for most controls | Shared cream, ink and lavender palette; rounded headings; purple primary actions; collection and best-time highlights |
| World | Basic roof, portal and plaza decor | Tiled pavilion roof, flower beds, lanterns, gallery gable and crest, Battle banners and sunburst paving |

The shared tokens live in `src/shared/DesignTokens.luau`. The droplet is built from GUI shapes in `PaintDrop.luau`, and original shop illustrations and 3D samples are constructed in Luau. No uploaded assets or invented asset IDs are required. The existing sound group controls the bundled click and reward cues. The browser [layout preview](UI_PREVIEW.html) illustrates the card arrangement and colors with a sample balance. It is a static preview; actual gameplay renders in Roblox.

Product previews render only the selected sample. The camera and paint sample animations are canceled when the preview closes. Preview avatars are neutral sample figures. Reduced effects suppresses the sample motion, button motion and flying reward droplets. Ordinary gameplay actions and server confirmation remain independent from animation. Shop and museum shortcuts use the same server validation as physical destinations; the server permits purchases only while the player is eligible to visit the lobby shop, and the existing profile transaction validates prices, grants and equipment.

## Testing checklist

- On phones in portrait and landscape, tablets and desktop, confirm the wallet and settings leave Roblox's native controls clear. Verify shortcuts and Play are within safe areas and do not block jump/movement controls.
- Open and close Settings, cycle music and SFX levels, toggle reduced effects and verify the existing saved audio preferences.
- Open the Pavilion from both its prompt and the shortcut. Scroll categories and cards. Confirm 1/2/3-column layout as the usable width changes, readable labels, clear pricing and no horizontal clipping in the card grid.
- Inspect effects, trails, frames, brush, companion, environment, celebration and puzzle-pack previews. Open, close and reopen repeatedly. Check that preview animations stop on exit and that reduced effects uses static previews.
- Try an item with insufficient balance, unlock an affordable item, equip and unequip it. Confirm server-saved inventory and wallet update only after the request succeeds. Leave, respawn, rejoin and verify data.
- Complete Solo, Duo and Battle puzzles. Watch the reveal, reward flight, balance count, personal-best and collection-completion messages. Check reduced-effects behavior and audio mute.
- Join and invite a partner using Friends and the physical Duo destination. Open shop and museum from the lobby and verify they are unavailable while playing or actively queued.
- Walk around the plaza, pavilion, museum and Battle arch. Inspect the new architecture, collision, prompts, camera visibility, and performance on a lower-end phone.
- Publish both places to the restricted experience for actual cross-place persistence, audio and device verification. No Robux purchase actions are enabled.

The browser mockup and scripted viewport checks cannot validate real Roblox rendering, safe-area behavior or device frame rate; those require a Studio device-emulator or live playtest.
