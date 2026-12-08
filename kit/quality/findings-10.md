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

## Round 2 · 2026-12-08, commits 0c5ade8 to 2a29ffb

Fixes from round 1:

- Yard: labels at 80 percent, each over its own pet, rising only to clear a label in a nearer row that overlaps it side to side (8dcaeda); a downward light under each label at night; "+$" ticks staggered 0.35 s and pulled 4 studs toward the camera so they draw in front of the labels (5b1e7e2).
- Alarm: the snatch feed line goes to everyone but the owner (only the banner speaks to the owner); a coral beam over the stand, the highlight pulses between 0.7 and 0.25 fill so it is never fully off; the guide tracker is held while an alert or a carry runs.
- Gate Lock: a coral lock plate across the gate, its face drawn unlit so it stays coral at night (2a29ffb).
- Snatch alert and carrier: simulated players can have a body (`simulatePlayer{Body=true}`, theme colored, feet on the ground) so the alert, glow, arms and marker can be seen; the carrier's arms go up through `Transform` each frame (b9907fb); a paw marker over the carried pet.
- Toasts wrap to a second line instead of cutting the end off (the lost pet line dropped its minutes with a long name) (2a29ffb).

Engine facts found this round:

- Current R15 rigs from `CreateHumanoidModelFromDescription` use `AnimationConstraint` shoulders, not `Motor6D`, and their `C0` is read only on server and client. A pose has to be written to `Transform` after the Animator each frame (`PreSimulation`).
- A `BillboardGui` with `AlwaysOnTop = true` does not show in `screen_capture`, wherever it is parented. Effects that must be judged from captures stay off `AlwaysOnTop`.

Shots: `r2_yard_day`, `r2_yard_night`, `r2_alarm`, `r2_gatelock`, `r2_resident_t2`, `r2_resident_t4`, `r2_resident_t5`, `r2_snatch_alert`, `r2_carrier`. Tier 4 is now Dev (plot 6) and tier 9 is dropped for this phase: districts 5 to 9 have no pet models until their phases.

| Surface | Shots | Mine | Critic | Final |
|---|---|---|---|---|
| Showcase yard, day and night | `r2_yard_day`, `r2_yard_night` | 7 | 6 | 6 |
| Alarm | `r2_alarm` | 7 | 6 | 6 |
| Gate Lock on | `r2_gatelock` | 7 | 6 | 6 |
| Resident homes, three tiers | `r2_resident_t2`, `t4`, `t5` | 7 | 6 | 6 |
| Snatch alert | `r2_snatch_alert` | 7 | 6 | 6 |
| Carrier | `r2_carrier` | 7 | 6 | 6 |

Critics' changes, in short:

- Every critic: the flat yellow discs on the road read as stray parts. They are the tutorial path dots (the staged player never finished the tutorial, which a tier 7 owner would have).
- Yard: "+$" ticks cover the label text (name, rarity, rate); the Gold drake goes olive at night; the hedge is one flat box; the owner sign does not glow.
- Alarm: the stand's beam and ring are weaker than the Mythic's everyday glow; no sense of time left; the banner carries both the pet picture and a paw glyph.
- Gate Lock: bars pale and see-through, the plate washed out; red post strips poke from the pillars; framing left the mailbox out.
- Residents: the driveway bars read as laser streaks along the front and spill orange light; stands sit behind the hedge; tier sign text touches the plank ends; labels cut by gate posts.
- Snatch alert: the carrier's outline barely shows on a coral tinted body; the yellow goal pin competes with the chase.
- Carrier: the pet floats above the hands; the fill flattens the avatar into one pink mass; the marker is small.

## Round 3 · 2026-12-08, commit 14b4977

Fixes from round 2: stand ticks start at the pedestal and rise in front of the label (Vfx StandTick LiftStuds 0.6, RiseStuds 1.8, toward the camera 4 studs); per plot stand floors so a back row label clears only a front label it overlaps; carried pet on the hands (arms up by Transform), its marker riding the pet's top; lock plate disc drawn unlit with a Full corner, no posts at the gate span, fence bars SmoothPlastic; sim bodies in theme colors standing on the ground; the owner banner without the paw glyph; toasts wrap; owner sign text at 80 percent of the plank (home library rebuilt, tiers 1 to 10 inside their part limits).

Staging this round: the tutorial set done (tutorial Step 1 Done true; Skip only skips one step), so no path dots and no tracker; givePet takes Id; the clock is stepped in small advanceTime amounts read back through the clock command (day and night run at different rates, so one big step overshoots); the camera follows an invisible anchor 6 studs in front of the camera on the view line, which keeps the popper camera from pulling in on gate plates; zoom limits are set Min low, then Max, then Min.

Shots: r3_yard_day, r3_yard_night, r3_alarm, r3_gatelock, r3_resident_t2, r3_resident_t4, r3_resident_t5, r3_snatch_alert, r3_carrier.

My notes: yard 7 (clean of tutorial clutter, labels over their pets, night lit; weak: the Koi hovers 3 studs over its stand by design, PetBuild Motion HoverLiftStuds, and several ticks fire at once); alarm 7 (beam, coral stand, banner with the pet's picture and an arrow; weak: the staged rival stands inside the pedestal, no time left cue); Gate Lock 7 (coral bars and lock disc, HUD countdown; weak: a tick cut by a post); residents 7 (Pilar on the porch, Dev in his chair, Sol; weak: a gate ball clips a label at tier 4, three Pigeons at tier 5); snatch alert 7 (copy says who, what and what to do, arrow and picture; weak: the beam stays on after the channel); carrier 7 (arms up, pet overhead, paw marker; weak: the pet faces away from a chaser behind).

| Surface | Shots | Mine | Critic | Final |
|---|---|---|---|---|
| Showcase yard, day and night | r3_yard_day, r3_yard_night | 7 | 7 | 7 (passes) |
| Alarm | r3_alarm | 7 | 6 | 6 |
| Gate Lock on | r3_gatelock | 7 | 6 | 6 |
| Resident homes, three tiers | r3_resident_t2, t4, t5 | 7 | 6 | 6 |
| Snatch alert | r3_snatch_alert | 7 | 6 | 6 |
| Carrier | r3_carrier | 7 | 6 | 6 |

Critics' changes, in short:

- Yard (7): labels larger than the pets in frame; Gold goes olive at night; the Mythic ring is a flat neon hoop; the hedge is one slab; the HUD covers sign and gate at this framing.
- Alarm: the idle Mythic ring is louder than the alarm; banner coral, beam salmon and ring red are three reds; no time left; the staged thief stands inside the pedestal.
- Gate Lock: the disc is the only cue and does not glow; the timer reads 227 with no unit; the bars look easy to step over; no mailbox in frame.
- Residents: the resident plate overlaps a pet label (t2); Dev and Sol have no plate in view and are small; a gate finial cuts a label (t4); the Sardine hovers beside its stand; flat hedges, bare lawns.
- Snatch alert: the goal card stays lit during the alert; no bonk cue on the thief or the button; the banner picture is small.
- Carrier: the carried pet faces away and nothing names it; the outline is thin from far away; the paw marker sits on a yard label.

## Round 4 · 2026-12-08, commits 8e248c8 and 07363d8

Fixes from round 3:

- Alarm: the beam is CoralDeep (Neon under bloom lands it on the banner's coral, one alarm red) and shrinks from 18 studs to 2 as the alarm runs out, so it shows time left; the banner's arrow hides while its target is on screen.
- Snatch alert: the goal card steps aside with the guide while an alert or a carry runs (HudController.holdGuide); the Bonk button breathes a coral halo while your pet is carried (QuickButtons.setAlert, Theme Hud.AlertHalo, Reduce Motion gives a still halo).
- Gate Lock: four bars and the sheet up to 6 studs fill the opening; the plate carries a coral PointLight and sits higher; quick button countdowns read m:ss from a minute up (3:51, not 227).
- Carrier: the carrier's marker names the pet in an Ink pill over the paw disc.
- Residents: name plates show to 130 studs (they were gone past 70, so Dev and Sol had none from the street) and ride 3 studs over the head, above the stand labels' band.

Staging: the simulated rival stands beside and behind the stand, not between the camera and it; the carrier walks the street against a calm background.

Shots: r4_alarm, r4_gatelock, r4_resident_t2, r4_resident_t4, r4_resident_t5, r4_snatch_alert, r4_carrier. The yard passed in round 3 and is not retaken.

My notes: alarm 7 (one red, beam and stand tint and banner agree, thief beside the stand; weak: the idle Mythic ring is still loud); Gate Lock 7 (opening filled, big lock disc, coral pool on the path, 3:51; weak: the mailbox stays out of frame); residents 7 (every plate readable, Otis seen next door, varied pets at tier 5; weak: at tier 4 a label clips Dev's plate's lower line); snatch alert 7 (named pet, halo on Bonk, no competing card); carrier 7 (profile pet, name, halo; weak: the avatar is plain).

| Surface | Shots | Mine | Critic | Final |
|---|---|---|---|---|
| Alarm | r4_alarm | 7 | 6 | 6 |
| Gate Lock on | r4_gatelock | 7 | 6 | 6 |
| Resident homes, three tiers | r4_resident_t2, t4, t5 | 7 | 6 | 6 |
| Snatch alert | r4_snatch_alert | 7 | 6 | 6 |
| Carrier | r4_carrier | 7 | 6 | 6 |

Critics' changes, in short:

- Alarm and snatch alert: the idle Mythic ring under the Gold drake is still the loudest thing in the yard (dim the other stands while an alarm runs); a thicker mark on the thief; the banner's picture is small; the marker should say Your Corgi to the owner.
- Gate Lock: the slats read as dull red-brown wood at night with a decal; make the barrier glow; a popup behind the name board is cut; no mailbox in frame.
- Residents: plates still meet labels (Dev, Sol); signs cut by posts and hedge; bare lawns; residents small in the doorway.
- Carrier: the pet sits low against the head; scale it up and outline it; nothing reads from far away.

## Round 5 · 2026-12-08, commit 12fcca5 (the last round)

Fixes from round 4:

- Alarm and snatch alert: while your own stand is alarmed or your pet is carried, the idle rings of your other stands fade (`Alarm.RingHush` 0.8); the carrier's marker reads "Your {pet}" to the owner (`Text.Showcase.CarriedYours`); the Bonk halo as before.
- Gate Lock: the bars and sheet are `CoralDeep` Neon (they read coral under bloom) with a Coral curtain, posts and heights from `Showcase.Fence`; the lock disc carries a Paper ring (inset, so the stroke is not clipped) and a PointLight.
- Carrier: the carried pet at `Carry.Scale` 1.25 with an outline (`Highlight` CarriedOutline) and `OnHandsStuds` 0.6.
- Residents: plates ride at `LiftStuds` 4.5.

Staging: as round 4; residents walk, so their shots bind a follow camera on the figure's facing (`BindToRenderStep`, Scriptable camera).

Shots: r5_gatelock, r5_alarm, r5_snatch_alert, r5_carrier, r5_resident_t2, r5_resident_t4, r5_resident_t5.

My notes: alarm 7 (one red, rings hushed, thief beside the stand; weak: a "+$30" tick lands on the Corgi, the drake's ring still reads); Gate Lock 7 (glowing coral bars, ringed disc, 3:57; weak: the goal card covers "Glass" on the sign, a tag behind the gate plate); residents 6 (Sol clean; Dev's plate cut by his porch roof at the new lift, Pilar's plate reads beside her head from a three quarter view); snatch alert 7 (named pet, halo, outline); carrier 7 (Your Corgi pill, outline, halo; weak: plain avatar, dark legs on the road).

| Surface | Shots | Mine | Critic | Final |
|---|---|---|---|---|
| Alarm | r5_alarm | 7 | 6 | 6 |
| Gate Lock on | r5_gatelock | 7 | 6 | 6 |
| Resident homes, three tiers | r5_resident_t2, t4, t5 | 6 | 6 | 6 |
| Snatch alert | r5_snatch_alert | 7 | 6 | 6 |
| Carrier | r5_carrier | 7 | 6 | 6 |

Critics' changes, in short:

- Alarm: hide income ticks on an alarmed stand and light the pet at risk from the front; show the channel's progress and mark the thief (outline, tether); fade the other stands' accents further and keep yard labels from overlapping (Lotus Drake over Penguin).
- Gate Lock: keep the goal card off the house sign and hide tags whose pet is behind the gate plate; tie the lock into the world (lamps tinted, the time left on the gate from data); a night grade pass (cooler grass and path, amber lamp pools, fewer competing accents).
- Residents: plates anchored over the head and never under an eave (lower under a roof); each resident a clear spot with a home specific action and a visible prop; more identity (hair or hat, two color clothes) and cooler shade on porches.
- Snatch alert: make the thief the hero (thicker pulsing outline, mark the empty stand, dim other labels and sparkles); fix label collisions (Glow Jelly's body over its rate line); a Bonk range state and a corgi that reads as a corgi.
- Carrier: the corgi's colors and silhouette, carried across the arms; the carrier lit and outlined against the road with a ground ring; warm lamp pools on the asphalt and calmer accents nearby.

All five surfaces end at 6 after 5 rounds and are carried to the quality loop (PROGRESS "Carried to the quality loop"). The yard passed at 7 in round 3.
