# 13 · Quality bar

Brandon builds premium work. The bar is: **aim for 9, never call anything finished below 7**, on a scale where 10 is the best you have seen on Roblox. This file defines the scale, the things that get scored, the shots to capture, the checklists, and the quality loop.

## 1. The scale

| Score | Means |
|---|---|
| 3 | Placeholder. Gray boxes, default look, broken or missing parts |
| 5 | Works and is tidy, but reads as generic. A player would not screenshot it |
| 6 | Decent. One or two things clearly below the rest of the game |
| 7 | Good. Consistent style, nothing ugly, nothing confusing. Shippable floor |
| 8 | Strong. Has a clear idea, good color and composition, feels made by hand |
| 9 | Top tier for the platform. A player stops to look. Details reward a closer view |
| 10 | Sets a new bar |

Score honestly. A generous score only hides work. When unsure between two scores, give the lower one.

## 2. What gets scored

Every row below gets a score and a written verdict in PROGRESS under "Quality scores". The verdict lists what was checked and what is still weak.

| Group | Surfaces |
|---|---|
| World | Each of the 11 zones, by day and by night; the skyline and proxies; roads and street dressing |
| Homes | Each of the 10 tiers outside; the interior; showcase yard; incubators; Gate Lock |
| Pets | Each district's contact sheet (9); the specials sheet; finishes and sizes sheet; follower motion |
| Guardians | Each of the 9: look and motion |
| Eggs and reveal | Egg kinds; the hatch reveal at Common, Epic, Legendary and Secret |
| Vehicles | The contact sheet; each class in motion; customizing; traffic |
| HUD | On foot, carrying, driving, job, race, event, on plot; at phone, tablet, desktop |
| Screens | Every screen and overlay in `08-UI-UX.md` section 6; the glyph sheet |
| Feel | Driving; grab and getaway; snatch, carry and bonk; the first five minutes |
| Effects | The effects library in `05-ART-DIRECTION.md` section 12 |
| Sound | Music by mood; the interaction set; mix |
| Life | Traffic, pedestrians, residents, ambient motion |
| Events | Each weather; each city event |
| Performance | The budgets in `11-ARCHITECTURE.md` section 12 |

## 3. World shot list

Capture in Edit mode with `screen_capture` from the camera position toward the target (positions are x, y, z in studs). "Golden" is ClockTime 17, "night" is ClockTime 0, "morning" is 8. If the geometry you built moved a landmark from its Config position, fix the geometry, not the shot.

| Shot | Camera | Target | When |
|---|---|---|---|
| W01 loop_overview | 0, 260, 430 | 0, 0, 0 | morning, golden, night |
| W02 loop_street | 182, 9, 0 | 130, 14, -180 | golden, night |
| W03 plot_front | 40, 14, -150 | 102, 14, -283 | golden, night |
| W04 lily_pond | 60, 22, 90 | 0, 4, 0 | golden |
| W05 main_street | 0, 10, -470 | 0, 60, -900 | golden, night |
| W06 dealership | 120, 16, -470 | 120, 12, -590 | golden, night |
| W07 trading_plaza | -40, 30, -700 | -120, 6, -810 | golden |
| W08 skyline_garden | -300, 120, -760 | -360, 100, -810 | golden |
| W09 city_hall | 0, 20, -930 | 0, 40, -1040 | golden |
| W10 pier | -80, 26, 560 | 0, 60, 1000 | golden, night |
| W11 tide_pools | -540, 18, 640 | -620, 2, 720 | golden |
| W12 promenade | -320, 14, 556 | 200, 8, 556 | golden |
| W13 dock_9 | 840, 40, 60 | 940, 8, 180 | golden, night |
| W14 quay_cranes | 1000, 30, -40 | 1160, 50, 0 | golden |
| W15 lighthouse | 1040, 30, -520 | 1190, 50, -670 | night |
| W16 westside_market | -520, 22, -130 | -640, 8, -250 | golden |
| W17 marina | -1130, 24, 200 | -1190, 6, 60 | golden |
| W18 hills_gate | -800, 12, -530 | -800, 14, -600 | golden |
| W19 lookout_view | -1415, 150, -750 | 0, 20, -300 | golden, night |
| W20 redwood_grove | -1560, 160, -1220 | -1620, 146, -1300 | golden |
| W21 neon_approach | -1200, 30, 760 | -1500, 80, 1170 | golden, night |
| W22 glow_alley | -1530, 14, 1250 | -1585, 8, 1300 | night |
| W23 pixel_plaza | -1500, 18, 980 | -1500, 6, 1060 | night |
| W24 skyport_bridge | 620, 30, -1100 | 1400, 20, -1140 | golden |
| W25 hangar_nest | 1785, 20, -1125 | 1785, 14, -1030 | golden |
| W26 sky_launch | 1500, 16, -1320 | 2030, 160, -1320 | golden |
| W27 ember_approach | 1180, 30, 600 | 1700, 200, 1150 | golden, night |
| W28 caldera | 1790, 178, 1250 | 1700, 132, 1150 | night |
| W29 cloud_arrival | 2200, 690, -1260 | 2400, 660, -1320 | golden |
| W30 star_nursery | 2450, 668, -1260 | 2400, 654, -1320 | night |
| W31 skyline_from_park | 0, 9, 150 | 0, 120, -900 | golden, night |
| W32 far_views | 0, 60, 0 | toward each far district in turn | golden |
| W33 top_down | 0, 3000, 0 | 0, 0, 0 | morning |
| W34 hill_climb | -700, 60, -560 | -1080, 70, -900 | golden |
| W35 plateau_village | -1380, 160, -800 | -1565, 150, -850 | golden, night |

W33 is compared with `reference/world-map.jpg`: every road, plot, landmark and habitat must be where the map shows it. Shot positions are written for the layout in `Config/World`; if you find a camera inside a building or under the ground, move the camera, never the building.

Add shots when a checklist item cannot be judged from these. Player eye level views matter most: for each zone also take three captures in a playtest while standing and while driving.

## 4. Checklist: world and zones

- [ ] One clear landmark is visible and recognizable from the zone's entry.
- [ ] The palette is the district's. No stray colors. No default gray. No pure black or white.
- [ ] No empty stretch: any street view has at least 12 props within 100 studs.
- [ ] No floating, sunk, overlapping or z fighting parts. No gaps in ground or roads. No visible seams on bridges.
- [ ] Buildings vary in height, roof and color within a block. No two neighbors identical.
- [ ] Edges of the land look finished: shores slope, no cliff into water, nothing ends in a void.
- [ ] Lighting: warm sun, readable shade, soft shadows. At night: bright blue ambience, lit windows, glowing signs, lamps on. Nothing is too dark to drive.
- [ ] Depth: a foreground, a middle and a far silhouette in hero shots. Far districts are visible from the Loop.
- [ ] The habitat reads as a special place at a glance, and its edge is clear.
- [ ] Signs are spelled right, use the game font and follow the copy rules.
- [ ] The zone matches its mood line in `04-WORLD.md`.
- [ ] It would pass as a screenshot on the game's page.

## 5. Checklist: pets, guardians, eggs

- [ ] Each pet is recognizable from its name at phone size. A stranger could name the animal.
- [ ] All pets share the Toybox proportions and the same eyes. None looks like it came from another game.
- [ ] Colors match Config. Belly and accent are used. Extras listed in Config are all present and readable.
- [ ] Rarity is obvious without text: commons are plain, Legendary and above have effects, Secret is unmistakable.
- [ ] Gold, Diamond and Rainbow finishes look rich, not flat recolors.
- [ ] Nothing clips. Feet touch the ground. Hover rigs float at a steady height.
- [ ] Idle motion is alive: bob, blink, small turns. Followers trail smoothly and never jitter or teleport.
- [ ] Guardians are large, funny and clearly dangerous to your eggs. Each has its signature motion. The lunge is readable before it happens.
- [ ] Eggs of each kind are told apart at a glance. A Golden egg is visible from far away.
- [ ] The hatch reveal builds, pays off and gets out of the way. Higher rarity feels bigger.

## 6. Checklist: homes and vehicles

- [ ] Each home tier is clearly richer than the last from the street, by day and by night.
- [ ] All tiers share one design language. Windows glow at night. Interiors are bright and roomy.
- [ ] Stands, incubators, gate, mailbox and sign are where `World.PlotLayout` puts them, and are easy to spot.
- [ ] Showcased pets are well lit and visible from the ring road.
- [ ] Every car has a distinct silhouette and reads as its class. Wheels sit in arches. Glass, lights, mirrors and bumpers are present.
- [ ] Paint and finishes look good in every color of the paint list. Chrome and Pearl look special.
- [ ] In motion: no wobble at rest, no clipping wheels, body roll and squash feel soft, nitro and drift effects fire.
- [ ] The driving camera is steady, shows the road ahead, and widens with speed without making anyone dizzy.

## 7. Checklist: UI

- [ ] Every element uses tokens. No stray color, size, radius or font.
- [ ] Alignment is exact: shared edges line up, spacing follows the scale, nothing touches a screen edge or a safe area.
- [ ] Hierarchy: one thing is clearly most important on each screen. Numbers are easy to read.
- [ ] Text never clips, overlaps or wraps badly at any of the three sizes. No text smaller than Caption.
- [ ] Touch targets meet the minimum. The HUD stays clear of the thumbstick and jump button.
- [ ] States exist and look right: hover, pressed, disabled, busy, empty, locked, error, owned.
- [ ] Copy follows the rules: no em dash, no exclamation point, present tense, fixed vocabulary, numbers from data.
- [ ] Motion is smooth and short. Nothing blocks input. Reduce Motion works.
- [ ] Glyphs are consistent in weight and style and readable at 24 pixels.
- [ ] The HUD is calm. During normal play fewer than a third of screen pixels are UI.
- [ ] The Shop is clear and never pushy. Paid eggs show Details. No fake timers anywhere.
- [ ] It looks like the reference boards in `reference/ui/`, or better.

## 8. Checklist: feel, effects, sound

- [ ] Driving: responsive within a tenth of a second, stable at speed, fun to drift, safe to jump. Passes the telemetry tests.
- [ ] Grab and getaway: the prompt appears where expected, the grab is instant after the hold, the guardian reacts at once, escaping is tense and fair.
- [ ] Bonk: clear swing, clear hit, a flop that is funny not harsh, instant result.
- [ ] Every action has feedback within 100 ms: a sound, a motion, or both.
- [ ] Effects are readable and never hide gameplay. No effect drops the frame rate.
- [ ] Sound: nothing harsh, nothing missing, loops are seamless, music sits under effects, volumes are even between zones.
- [ ] The first five minutes play through without a moment of "what now".

## 9. Taste rules

- Fewer, better. Remove anything that does not earn its place.
- Composition over count. Group props in threes. Leave open space for the eye and for cars.
- Warm light, cool shadow. Saturated accents on calm bases.
- Big shapes carry style. Small details reward attention.
- Symmetry is boring on a street and right on a civic building.
- If a capture looks flat: add depth (something near, something far), add light contrast, add one accent color.
- If a screen looks busy: cut a third of it, enlarge what is left.
- Motion should feel soft and springy, never linear, never long.

## 10. How to judge

1. Take the captures for the surface.
2. Look at each. Write what you see first, then go down the checklist marking pass or fail with a reason.
3. Give the score. List the two weakest things.
4. Fix the weakest things. Capture again. Repeat until the score holds at the gate's minimum or better, or until the rounds that section 12 allows at a gate are used.
5. **Critics.** For every gate that names a quality minimum, and throughout the quality loop, start a fresh subagent on Opus with only: the capture, the matching checklist from this file, and the scale. No intent, no history. Ask for a score, the failures, and the three changes that would raise the score most. Use the lower of your score and the critic's.
6. How a critic sees the capture. Probe P7 says which case you are in.
   - **The capture tool gives you a file.** Save it under `kit/captures/` and give the critic the path. It reads the file and touches nothing else.
   - **The capture tool only returns the image to the caller.** You stage everything, the critic only looks. Before you start the critic: put Studio in the state to be judged (the screen open, the device size set, the time of day set, the player or camera in place, in Edit or in Play as the shot needs). Then give the critic the `studio_id` and tell it to call `screen_capture` and nothing else from the Studio tools: with the shot's camera position and target for a world shot in Edit, with no arguments for anything you staged. It never sends input, never runs code, never changes the device size. Wait for its answer before you touch Studio again.
   - **Neither works** (the critic's tool list has no Studio tools, or its capture fails twice, or starting a critic is refused even once): the critic is replaced by a second look of your own for the rest of the session. Do not try to start another critic in that session: a refused start counts toward the limit that stops an unattended run (`CLAUDE.md`, Shell and permissions). Take a fresh capture after at least one other task, open only the checklist and the scale, and score it again from nothing. Use the lower of your two scores and write "no critic" beside it.
7. A critic that reads saved files can work while you build the next thing. A critic that captures needs Studio to itself. Keep findings in `kit/quality/findings-<n>.md` and clear them at the end of each phase.
8. Calibrate against `kit/reference/calibration/` when it exists.

## 11. The quality loop (Phase 17)

After every feature is built and working, quality gets its own time.

- **Time limit: 36 hours of active work**, plus any hours Brandon adds after a hold. Log the limit and the start in PROGRESS under "Quality loop limit".
- **Keeping time.** A session can end without warning, so never rely on logging its end. Write a time stamp (run `date`; with no Bash tool, make a commit first and take that commit's time from `git log -1`) in the Quality loop log when a session of the loop starts, after every change you make, and at the end of every pass. The time a session used is its last stamp minus its first. The time used is the sum over sessions.
- Each pass:
  1. Recapture every surface in section 2 and rescore, with critics.
  2. Sort surfaces by score, lowest first. Surfaces listed under "Carried to the quality loop" in PROGRESS (section 12) go to the front of the first pass.
  3. Work the lowest surface until it gains at least one point or three honest attempts fail. Log what changed.
  4. After each change, rerun the tests, and run the gauntlet items that cover what changed (`15-QA-GAUNTLET.md`), recording each with its id.
- **Stop when** every surface is at 9 or better, or the time limit is used.
- At the limit:
  - If every surface is at 7 or better: write the final scores and continue to the gauntlet.
  - If any surface is below 7: do not call the build finished. Set the `STATUS:` line of PROGRESS to `QUALITY HOLD`, and under "Stop notes" write the score table, what was tried, and what you would do next. Commit, push, and end your turn with exactly this message:

```
QUALITY HOLD

The quality loop used its time limit and these surfaces are still under 7:
<surface, score, what is wrong, one line each>

Paste one of these:
BUILD MODE. Quality hold: keep going for 12 more hours.
BUILD MODE. Quality hold: accept the scores and finish.
```

- **Resuming from a QUALITY HOLD.** Read the message that resumed you:
  - "keep going for N more hours" (any number): add N to the limit, write the new limit beside "Quality loop limit" in PROGRESS, set the `STATUS:` line back to `BUILDING Phase 17`, and go back into the loop. Work only the surfaces under 7 first.
  - "accept the scores and finish": in the score table mark every surface under 7 as `Accepted by Brandon` with the date. Set the `STATUS:` line back to `BUILDING Phase 17`. Then close Phase 17 the way every phase closes: record the evidence for G17.1 to G17.3, `save_place`, commit, `git push`, set the phase to done. Only then go to Phase 18. An accepted surface counts as passing wherever a gate or the gauntlet asks for 7 or more.
  - Anything else, including a plain "Continue from kit/PROGRESS.md": treat it as "keep going for 12 more hours".
  - The hold may happen again at the new limit. It never loops without Brandon: each hold ends your turn.
- This is the only stop besides the Studio Setup Stop, a true blocker and BUILD COMPLETE.
- Never loop without logging. Never raise a score without a new capture.

## 12. Quality minimums at gates

`14-BUILD-ORDER.md` names these at its gates.

| Gate | Minimum | Rounds before a surface is carried |
|---|---|---|
| The golden slice (Phase 6) and the design system (Phase 2) | 8 on every surface they contain | 8 |
| Each later content phase | 7 on every new surface before moving on | 5 |
| End of the quality loop | 9 target, 7 floor, as above | The loop's own time limit |
| A listing shot (Phase 18, after the loop has ended) | 8 target | 5, then its score stands in `marketing/SHOTS.md` and the shot is named in `kit/FOR-BRANDON.md` section 7 |

**Rounds, and carrying a surface.** A gate must never loop without end on one stubborn surface, and a surface must never be waved through either.

- One round is: fix the two weakest things, capture again, score again with a critic. Log every round in PROGRESS with what changed and both scores.
- A surface that reaches its minimum passes. A surface still under its minimum after the rounds in the table is **carried**: write it under "Carried to the quality loop" in PROGRESS with its score, what each round tried, and the critic's three changes. The score part of the gate line then counts as passed, with the words "carried: <surface>" in its evidence. Carrying covers the score only: every other thing the same line asks for (a count, a match with the map, a layout that works) still needs its own evidence.
- Carrying is not finishing. The quality loop works carried surfaces first, and a surface still under 7 when the loop's time is used stops the build with a QUALITY HOLD (section 11).
- A surface is carried only for its score. A gate line about something measured (a test, a count, a budget, a behavior) is never carried: it is fixed.
