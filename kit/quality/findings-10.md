# Phase 10 findings · G10.9

Captures in `kit/captures/tmp/g10/` (git ignored). Each critic is a fresh Opus subagent given only the capture, the checklist lines that match it, and the scale. Final is the lower of my score and the critic's. Each surface may take 5 rounds (13-QUALITY-BAR section 12), then it is carried.

## Round 1 · 2026-12-08, commit cbee471

Staging: my plot raised to tier 7 (`setHome`) with six pets placed, the clock set through `advanceTime` (rate 0.0125 hours a second), a simulated player "Rival" snatching the Lotus Drake from slot 2, the Gate Lock started from inside the yard, residents' gates held open by `residentGate`.

| Surface | Shots | Mine | Critic | Final |
|---|---|---|---|---|
| Showcase yard, day and night | `yard_day`, `yard_night` | 7 | 6 | 6 |
| Alarm | `alarm_night` | 7 | 5 | 5 |
| Gate Lock on | `gatelock_on` | 6 | 6 | 6 |
| Resident homes, three tiers | `resident_t2`, `resident_t5`, `resident_t9` | 7 | 6 | 6 |
| Snatch alert | `snatch_alert` | 6 | 5 | 5 |
| Carrier | `carrier` | 7 | 5 | 5 |

Bonus frame, not scored: `caught_bonus` (Sol's catch, the flop with stars).

Critics' three changes, in short:

- Yard: labels about 40 percent smaller and kept near their own pets (the Penguin label floated a storey up); a light on each stand so a Gold pet does not go olive at night; a yard edge with more than one flat hedge box, the mailbox and sign clear of the pillar.
- Alarm: one owner message only (the feed line "Rival is snatching..." and the banner "Someone is snatching..." compete); an alarm in the world on the stand (the highlight was in its off half of the flash at capture time); point at the thief, and dim the quest tracker while it runs.
- Gate Lock: it reads as neon trim, not a lock (bloom washes the bars to white); a lock glyph or plate across the gate; a pillar lamp covers a label.
- Residents: the tier 9 stands look empty (districts 5 to 9 have no pet models yet, so `Preview.pet` gives nothing); labels hidden by a gate post or cut by the minimap; stands low behind the hedge by day; the yellow tutorial dots read as discs on the road.
- Snatch alert: a thin toast, no heavier than the world labels; the picture pokes out of the pill; no direction to the carrier (the simulated player has no body to point at); the "+$" stand ticks of neighbours collide; the tracker still says "Grab an egg".
- Carrier: the glow is a faint outline; the pet floats with the arms down; the tracker contradicts the notice "Take it to your gate"; a strong marker or beam so others see a carrier from far away.

Fixed before round 1 scoring: back row labels rise per frame to clear the row in front from the camera (945f1db); residents climb only a step and their spots probe from under the canopies (27783c8, 4ad301f); the carried pet rests on its visible bottom 0.5 studs over the head (cbee471).
