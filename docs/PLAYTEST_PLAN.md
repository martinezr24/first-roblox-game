# Closed alpha playtest

Can two new players find each other, finish a shared picture, find it in their museums and decide to paint again without coaching? Recruit existing friend pairs and players meeting for the first time, including Spanish-speaking players in Mexico and people new to Roblox. Include an entry-level phone and a tablet. Record device class, language, entry path, outcome and where help was requested. Use anonymous pair labels.

## Restricted rehearsal

After review and authorization, create a separate test experience. Publish Mosaic Island as the start place and add the arena as a second place in that same experience. Set LobbyPlaceId and ArenaPlaceId in PlaceConfig for both builds and use Reserved for this rehearsal. Separate experiences isolate progression. In Creator Dashboard open **Publish settings → Manage Audience → Manage access → Playtest**. Invite early testers or enable Playtesters and grant Playtest access to the selected accounts. Check access using one invited account and one outside account before distributing the link. Use the Roblox app for native invitation delivery, teleports and dashboard ingestion. [Roblox publishing and audience settings](https://create.roblox.com/docs/production/publishing/publish-games-and-places) · [Teleport testing](https://create.roblox.com/docs/projects/teleport)

## Sessions

| Scenario | Observe and verify |
| --- | --- |
| First minute | Ask a pair to make a picture together. Time spawn to first shared board and first individual tile. Note which Play option or island prompt they discover. |
| Same-server friends | Decline, cancel, expire and accept invitations. Add a third queued player, form a party and have the leader start Classic Duo directly. Confirm the third player stays queued. Test native invitation arrival, including a different lobby, on two eligible live accounts. |
| Random partner | Queue, cancel, switch to Solo, then queue again. Disconnect while waiting and during painting. Check the survivor can play again, sessions stay separate, and abandoned work earns no artwork. |
| First puzzle | Observe manual color choice and walking. Test Skip on a fresh profile. Have both players paint. Try default and Mystery votes, conflicting selections, readiness and replay. |
| Collection loop | Finish separately in Solo and Duo. Check both museums, reveal text, first dates and per-mode records. Replay before visiting the museum, then visit and start again. Rejoin another server and verify saved records. |
| Touch | Run phone portrait, phone landscape and tablet. Check safe areas, scrolling, palette reach, invitation buttons, museum details and control overlap. Record FPS and visible stalls while walking and during reveal on the lowest-end device. |
| Live boundaries | Verify reserved roster admission, partial arrival, failed transfer recovery, party return, saved museum updates and restricted access. Attempt opening the arena directly. Verify Studio preview controls are inaccessible. |

Two interactions deserve observation. A native invite can land a friend in a different lobby and the in-game roster requires both players in the same server. After a Duo returns to the plaza, each partner must confirm before the next shared session. Record whether players can discover both steps independently.

## Measures and feedback

Use the [analytics definitions](ANALYTICS.md) for funnel conversion, invite acceptance, queue time, abandonment, completion, museum reach and rematch rate. Report Solo and Duo separately, with sample sizes. Pair these with observed time to first paint, requests for help and whether each partner contributed.

Ask each player individually after the session:

- How did you expect to join your friend?
- How did you figure out which tile you could paint?
- Where did you expect your finished picture to go?
- What made you want to start another picture or stop?
- Which words or controls were difficult on your device?

## Review gate

Record pass, fail or untested for each scenario with build revision, device class and observed result. Release the restricted build to the wider alpha group after an invited pair and a Solo player complete the full loop, both collections survive rejoin, cancellation and disconnect recovery work, and the phone and tablet controls are reachable. Require a successful restricted-network rehearsal and reconcile a known run against the analytics definitions. Hold expansion for lost artwork, stuck players, unintended access or broken pairing. Review unassisted playtest results before deciding on additional modes or purchases.
