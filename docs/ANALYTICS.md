# Duo Mosaic alpha analytics

Use the built-in onboarding funnel for first-time discovery and custom events for all attempts. The lobby, arena and local launcher use the same server module, Infrastructure/Analytics. Studio writes to server Output. Published servers defer calls to LogOnboardingFunnelStepEvent and LogCustomEvent and catch delivery errors. Roblox aggregates custom events daily. Allow up to 24 hours for charts. [Funnel API](https://create.roblox.com/docs/production/analytics/funnel-events) · [Custom events and aggregations](https://create.roblox.com/docs/production/analytics/custom-events)

## First-time funnel

Keep these step numbers and names stable across places. The profile worker merges the next observed step into the latest profile via UpdateAsync, then emits it after acknowledgement. A bounded set of nine internal receipts identifies the winning writes across retries. Existing profiles with prior artwork and no checkpoint are excluded. A returning account without artwork or an existing checkpoint can enter the cohort.

| Step | Name | Observation |
| --- | --- | --- |
| 1 | Joined | Arrival at the island |
| 2 | OpenedPlay | Server opens the Play or destination menu, including an incoming invitation |
| 3 | SelectedMode | Player opens the Duo friend roster, receives a queue ticket, or enters Solo selection |
| 4 | EnteredMode | Ticket accepted or Solo gallery opened |
| 5 | SelectedPuzzle | Valid Solo start request, Duo vote, or committed board choice including default and Mystery |
| 6 | PaintedTile | This player's first successful server paint after selection |
| 7 | CompletedPuzzle | A participating player's board finishes after their first paint |
| 8 | VisitedMuseum | Server accepts the museum interaction after completion |
| 9 | StartedAnotherPuzzle | A new board starts after the museum visit |

Only the next step advances. Earlier museum visits and immediate replays still appear in custom events. Someone taking the physical Solo shortcut can progress in gameplay while bypassing the menu funnel. A Duo partner who paints zero tiles earns artwork and appears in completion metrics, but needs a personal paint to advance past step 5. Interpret this as a specific journey through the experience.

## Custom events

Unit of observation is a participant unless stated otherwise. Field 1 holds mode where applicable. For puzzle events field 2 holds the stable collection ID and puzzle ID joined by a slash, and field 3 holds catalog difficulty. Value defaults to 1. Roblox receives its required Player argument. Custom properties contain no account IDs, names, partners, messages, invitation payloads or session identifiers.

| Event | Trigger and value |
| --- | --- |
| ModeSelected | Accepted entry into a mode, including each participant on a newly created queue ticket |
| FriendRosterOpened | Available Classic Duo player chooses the friend roster |
| QueueEntered | Ticket creation, once per member |
| QueueMatched / QueueCanceled | Accepted host launch or ticket removal, respectively. Value is server wait in seconds. Cancellation includes a disconnect, affected partner, and switching from queue to Solo. |
| InvitationSent / InvitationAccepted | Successful local invitation creation or acceptance into a two-player party. Both count on the sender. Native prompt delivery and friendship are outside this measure. |
| PuzzleStarted | Preparation countdown has finished and painting begins |
| RematchStarted | Board starts after a completed board in the same painting session. Includes replay and choosing another mosaic. |
| PuzzleCompleted / PuzzleAbandoned | Final valid paint, or leaving an active board through selection or session teardown. Value is elapsed server seconds. Each Duo contributes two participant observations. |
| ArtworkAdded / ArtworkRepeated | Profile acknowledges the completion. Discovery receipt identifies the first award for that puzzle. |
| CollectionCompleted | New discovery fills the last missing playable puzzle in the collection in the committed profile |
| MuseumOpened | Server grants a museum interaction |
| TutorialCompleted / TutorialSkipped | First accepted dismissal on an eligible profile. Completion requires the HUD's final tutorial interaction and a server-observed contribution. Skip records an explicit dismissal. |

## Reading results

Use the same time window and mode for numerator and denominator. Report raw counts beside rates for small cohorts.

- Step conversion = distinct players at step N divided by distinct players at step N−1. Overall conversion uses step 1 as denominator.
- Queue wait = average value of QueueMatched. Compare against average wait among QueueCanceled and cancellation share, QueueCanceled count divided by QueueEntered count.
- Completion and abandonment = each outcome count divided by PuzzleStarted count. Use average PuzzleCompleted value for duration and compare like puzzles and modes.
- Invitation acceptance = InvitationAccepted count divided by InvitationSent count. Immediate continuation = RematchStarted count divided by PuzzleCompleted count.
- Museum reach = funnel step 8 divided by step 7. Artwork discovery share = ArtworkAdded divided by ArtworkAdded plus ArtworkRepeated. Read CollectionCompleted as a count. Tutorial skip share = skips divided by completed plus skipped dismissals.

Open attempts spanning reporting windows affect ratios. QueueMatched measures queue launch acceptance. Leader-started Classic Duo parties launch directly and do not enter the random queue metrics. Check downstream PuzzleStarted counts for arrival failures. Server termination, disconnect before acknowledgement, stale profile reads during rapid transfers and Roblox delivery failures can lose observations. Analytics has no delivery retry after acknowledgement. Use progression and museum records for player support.

## Studio verification

1. Serve lobby.project.json, start a Studio server with two clients and open **Output → Server**. Filter for **[MosaicAnalytics]**. Each line shows the Studio player ID, event or step name, numeric value and dimensions. Use default mock storage for a fresh cohort.
2. From Play start Solo, choose Cozy Cat, pick a color, paint and finish. Visit the museum and start again. Follow steps 1–9 by player ID. Repeat earlier actions and confirm their funnel numbers occur once. A replay before visiting the museum must leave step 9 pending.
3. Invite and accept with two clients. Compare each player's board start, duration, first paint and save. Leave mid-round, cancel a queue, disconnect while waiting and try a different puzzle. Expect one terminal outcome per started board per participant. Test Skip with a fresh profile.
4. Complete all Starter art on the same profile, replay the last picture and verify one CollectionCompleted. Use the README persistent test-store procedure for a restart. Check progress survives and step 1 stays deduplicated.
5. After restricted publication, compare a scripted run to Creator Dashboard Analytics, including the funnel and custom-event field breakdowns. Confirm both places use the same experience. Record delivery gaps separately from gameplay failures.
