# Phase 9 findings (G9.1)

Critics on Opus, given only the captures, the vehicle checklist and the scale.

## Car contact sheet, round 1 (captures `r1..r8` three-quarter and side, all 49 cars in 8 rows)

Mine 7, critic 6. Final 6.

Failures:
1. The hypers and supers read as empty tubs: flat glass level with the arch humps, no canopy.
2. Paint washed to pastel under the bright sky; accents too weak to read.
3. The Fire Engine reads salmon pink, not red.
4. Look-alike groups from the side: boardwalker, ridgeback and switchback_xr; sandpiper and harbor_hauler; mailbox and zipdrop_van; rescue_rover and boardwalker; wahoo and gull_gt; coastline, keymaster and glowline; starfall, supernova, prism and vortex; apex_one, halcyon, skybreaker and nightjar; zenith and glider; patrol_cruiser and baycab.

Six changes: (1) own proportions for each SUV; (2) split the humped tub cars with roof, wing and fin choices; (3) raised canopies on supers and hypers; (4) a true red Fire Engine; (5) separate the vans and the pickups with their own parts; (6) saturation and bold accents.

## Car contact sheet, round 2 (captures `r2_r1a` to `r2_r8b`, `r2_r7c`, `r2_s1a` to `r2_s8b`)

Fixes: gloss Reflectance 0.38 to 0.2; super, track and hyper bodies a stud taller; ridgeback a boxy SUV with rails and a tail spare; switchback_xr short with big wheels and fenders; boardwalker a surfboard on its rack; harbor_hauler a bed rack; mailbox and zipdrop_van their own sizes and panels; gull_gt a fastback; baycab a short taxi; halo_gt long nose with skirts; nightjar a small wing, splitter and scoop; vortex a roof scoop; apex_one no wing; zenith a racing stripe; supernova long with a fin; bay_legend fin, big wing and splitter; prism twin fins; umbra a tall wing and fin; keymaster two tone, no wing; accent hubs on vortex, apex_one, umbra, keymaster.

Mine 7, critic 6. Final 6.

Failures:
1. The sport, super and hyper half is two or three templates recolored: apex_one, starfall, zenith and bay_legend share a low dome, matching humps and one black intake; halo_gt, vortex and prism a short boxy cabin between humps; skybreaker and halcyon a dome, tall wing and splitter; riptide and goldline a notchback with a splitter.
2. Mid-tier clones: cutter, thunderclap, umbra, glowline and undertow a notchback over fender pods with a wing; mailbox, zipdrop_van and cargo_king one box van; patrol_cruiser, baycab and keymaster one upright sedan; skiff and festival_cruiser one open roadster.
3. Class reads: keymaster a taxi, switchback_xr a beetle on big wheels, thunderclap a tuner, cutter muscle, halo_gt and vortex small coupes, biscuit a sedan, skiff a chassis, fire_engine an ambulance.
4. Defects: splitters stand ahead of the nose with a gap above (an open jaw); undertow's hood and fenders read as slabs over a lime strip.
5. Every car shares one wheel and ride height; no paint on the sheet reads as Chrome or Pearl (the sheet shows default gloss only; finishes have their own sheet).

## Car contact sheet, round 3 (captures `r3_r1a` to `r3_r8b`, `r3_r7c`, `r3_s1a` to `r3_s8b`; row 2 from round 2, unchanged)

Fixes: the splitter leads the nose by `SplitterLeadStuds` and sits under it; `Fin = "spine"` (a ridge from the roof line to the tail); fins 2.4 tall (the rear humps hid them at 1.4); per car outlines: apex_one cab forward with a roof scoop, starfall long with twin fins, zenith canopy forward over a long flat deck, skybreaker short with a tall wing, supernova coral, bay_legend a spine and big wing, intakes off on half the supers and hypers; halo_gt a long hood, vortex tall with a big wing, prism a wedge fastback with twin fins, halcyon long without a wing; keymaster a long hood fastback with a racing stripe; goldline gold with a fin; cutter a long low four door coupe with skirts; thunderclap without a wing; switchback_xr a boxy off roader with a hood above the wheels; biscuit short; skiff teal with a cream stripe; zipdrop_van a tall flat nosed step van; cargo_king long with a nose; baycab a wagon taxi; festival_cruiser long with tail fins; fire_engine 30 long. Wheels by class wait for the Tune Shop's rims (step 4).

Mine 7, critic 6. Final 6.

Failures:
1. Side pairs still alike: skybreaker and bay_legend (slab, dome, humps, post wing); zenith, halcyon and apex_one (one formula, the scoop the only mark); coastline and cutter (three box over bubble fenders, both slate blue); mailbox and zipdrop_van (rounded box, one small window); halo_gt and prism (pale slab, humps, small cabin); longboard and baycab (wagons with a stripe); wahoo and glider (weaker).
2. Class reads: fire_engine a bus (white panels read as windows, cab and body one box); halo_gt a bare chassis; vortex a rally hatch; undertow's dark hood between pods reads as missing.
3. Defects: riptide's nose forks into two lips with a gap; the splitter on glider and apex_one reads as a loose plate; tyres sit flat on the body side with no arch; the fire engine's lime hubs and flat reel; rose gold, gold and ice read salmon brown, olive and grey; little highlight on gloss.
4. Credited: the style is one family; bean's smile, the surfboard, the paw sign, the blower and flag, the roof lights; rows 1 to 4 and 7 read well.

## Car contact sheet, round 4 (captures `r4_r3a` to `r4_r8b`, `r4_r7c`, `r4_s3a` to `r4_s8b`; rows 1 and 2 from earlier rounds, unchanged)

Fixes, the two weakest: (1) the alike pairs, each given one shape no other car has: zenith rear wheel spats (new `Spats`); bay_legend loses its wing so the spine reads; halcyon short with a center fin; apex_one a big wing and no roof scoop; halo_gt a high belt wedge supercar with a dome canopy (the teardrop is now `Common.Teardrop`, so a super can use it), a small wing and skirts; cutter a silver roof (two tone), longer wheelbase and an upright rear window; zipdrop_van a taller step van with a short hood; baycab back to the plain sedan with the taxi sign; glider long and low; vortex lower. (2) Class reads: the fire engine's box stands `Box.RiseStuds` above a lower crew cab, doors in body color (pale doors read as bus windows), a taller, longer ladder, silver reel hubs and no lime hubs; undertow in Forest with a cream stripe (the dark hood read as missing). Tried and dropped for halo_gt: a flat high belt with no wedge (a brick with a dome). Not changed: paint colors (they are the kit's `PaintColors`) and gloss; arch liners already exist.

Mine 7, critic 6. Final 6. The round 3 pairs are gone; this critic found others.

Failures:
1. Strong side pairs: thunderclap and undertow (one muscle body); apex_one and skybreaker (dome and a wing on struts); riptide, nightjar and goldline (splitter, notchback, stubby tail); mailbox and zipdrop_van (one box van). Medium: prism and starfall; bay_legend and halcyon; glowline and vortex; coastline and cutter; longboard and rescue_rover. Weak: scoot and skiff.
2. Class reads: rescue_rover's paw sign reads as a taxi light; rampart rides low like a wagon; scoot reads as a roadster; cargo_king as a camper; vortex as a tuner; coastline as a coupe.
3. Defects: zenith's spats read as the wheel clipping the body; white paints wash to paper and dark blues go muddy in shade; cutter's pale roof reads as primer; mailbox's pale rear bumper; splitters read as slabs; festival_cruiser's seats poke over the doors; one wheel on nearly every car; few mirrors on the fast cars.
4. Credited: the fire engine's ladder, the light bar, the paw sign, the surfboard, the hot rod.

## Car contact sheet, round 5, the last round section 12 allows (captures `r5_r1a` to `r5_r6b`, `r5_s1a` to `r5_s6b`; rows 2, 7 and 8 and row 3 side a from round 4, unchanged)

Fixes for the round 4 strong pairs: undertow a Forest fastback with a small wing (apart from thunderclap); apex_one long and cab forward with a roof scoop and skirts, no wing (apart from skybreaker); riptide a shooting brake roof, nightjar a small wing and scoop with no splitter (apart from goldline); mailbox a short micro van and zipdrop_van a tall step van; rampart lifted; zenith's spats removed (read as the wheel clipping the body); cutter in Cocoa, no pale roof.

Mine 7, critic 6. Final 6. Under 7 after round 5: carried to the Phase 17 quality loop (PROGRESS, quality carry list), not dropped.

Failures:
1. Strong side pairs: baycab and patrol_cruiser (one sedan, roof item and paint apart); vortex and glowline (short, bulbous fenders, boxy cabin, wing); halcyon and bay_legend (long low dome with fins). Medium: gull_gt and undertow; gull_gt, thunderclap and nightjar; halo_gt, supernova and apex_one (one square side intake); skybreaker and nightjar; glider and zenith; boardwalker and rescue_rover; mailbox and zipdrop_van. Weak: ridgeback, switchback_xr and rampart; riptide and longboard; skiff and scoot; breaker and thunderclap.
2. Class reads: riptide a wagon; nightjar a GT; vortex a tuner; undertow a sports coupe; coastline a toy coupe; cutter and thunderclap dragsters.
3. Defects: cutter and thunderclap's long dark hood between fender humps reads as a missing panel; ridgeback's two tone reads as two cars; wahoo's front wheel ahead of the nose; splitters read as scrapers (glider, zenith, bay_legend, goldline, umbra); mirrors missing on most fast cars, fire_engine, cargo_king, mailbox; gold, prism and rose gold read mustard, beige, rose brown; no finish reads metallic; one hub on nearly every car; seat blocks show through glass.
4. Credited: wheels in arches and ride heights; glass and lights everywhere; the low tiers; the special row; saturated color with no pure black or white; the hyper row's drama.

Carry list for the quality loop, in order: (1) give baycab and halcyon their own bodies; re-cut vortex, nightjar and riptide to their classes; (2) the hood shading on cutter and thunderclap (the hood is darker than the fender tops); (3) mirrors on every car (budget check against `Budgets.CarPartsMax`); (4) splitter depth; (5) rims per class once the Tune Shop lands; (6) finishes judged on the finishes sheet, not here.

## Dealership screen, G9.6 round 1 (captures phone C tab, tablet A tab short of cash, desktop C tab, desktop D tab owned)

Mine 7, critic 6. Final 6.

Failures:
1. Comparison: a green up arrow on a shorter acceleration time read as slower; the best car mark sat on the left outline of the Nitro bar when the best car has no nitro.
2. Green meant both "selected" and "buy": the selected row and chip were the Buy button's green.
3. The stage was a flat box with a small car; a dead band under the stats on desktop and tablet.
4. "Need 199M more" for a 199.95M shortfall understated the gap.
5. The footer line explained marks that are not drawn on the best car itself.
6. List rows showed no price or affordability.
7. Shared components: three treatments of the coin glyph (header, Buy, short note); the disabled Buy reads faint; Buy (button) and Owned (chip) differ in height and border in one slot; delta arrows thin on phone.
8. Phone: bare letter tabs and the close and Buy buttons under 44 pt by the critic's estimate; chips drop the MPH line; no legend for the marks.
9. Credited: left and right edges line up across header, tabs, list and stage; numbers bold and right aligned; copy clean; no pure black or white.

Round 2 fixes: the arrow follows the number and the color follows the car; no mark when the best car's share is zero; selection is a Mist fill with a heavy outline and a Teal accent bar, green only on Buy and Owned; stage 236 tall with a Paper wall over a Sand floor and the car at fill 0.8, panel 800 tall so nothing scrolls; each unowned row shows its price, muted when short, following cash; `Format.numberUp` for every "Need ... more" (PriceTag), with tests; the footer names the best car as the yardstick when it is the one selected.

## Dealership screen, G9.6 round 2 (captures desktop A tab short of cash, desktop D tab owned, tablet C tab, phone A tab)

Mine 7, critic 7. Final 7: the gate minimum holds.

Fixed after the critic, same round (no rescore needed, both only remove defects it named): the list column was centered against the taller detail column and sat lower than the stage, now top aligned; every row keeps the selection bar's inset, so a name no longer moves when picked.

Open, carried to the Phase 17 quality loop:
1. Shared components: one shape for Buy, disabled Buy and the Owned pill (outline, height); the disabled pill's contrast on Paper; the thin check in list rows against the thick one in chips; delta arrows thin at phone size.
2. Phone: tab and chip targets (shared Tabs and the picker height against `Layers` scale), price and MPH on chips, a legend for the best car mark.
3. The stats move down a line when a car has an "Opens" note; a dead band under the stats on desktop and tablet.
4. The owned state has no action: a Drive or Spawn button once the Garage screen exists (step 3).
5. Class chip and row captions sit at the Caption token, the smallest size the kit allows; the critic asks for larger.
6. The headlights in the viewport read near white (world material, judged by eye).

## Garage screen, G9.6 round 1 (captures desktop Longboard selected with a toast, desktop Wahoo active with Valet, tablet, phone top, phone scrolled)

Mine 7, critic 7. Final 7: the gate minimum holds. Fixed before the critic: toasts landed on the panel footer (tablet), now at the base offset while a screen is open; an empty band above the footer on desktop, the panel trimmed to 720.

Failures:
1. No focal point: the way to the next Speed Gate, the reason to buy a car, was the smallest text.
2. The selection accent bar sits inside the border with a gap and reads as a stray line.
3. The cool Mist selection fill against the warm palette.
4. A long name with both chips (Longboard, Class C, Active) runs past the stat column.
5. Phone: chip text about 8 pt and stat labels about 10 pt at device scale.
6. Phone: Customize, Valet and the close button under 44 pt.
7. Phone: one card row shows; the scroll arrow is small and off center.
8. Seconds mix "4 s" and "3.2 s"; handling has no scale.
9. Phone: the gloss strip on the primary button reads as a separate bar.
10. Credited: tokens and glyphs consistent, alignment exact (footer text and buttons on the card edges, values on the bar ends), previews share one camera, sort order stable, Active distinct from the class chip, copy clean.

Round 2 fixes: the Active chip rides on the stage corner (`CarStage` props `ChipFill`, `ChipInset`, `ChipName`), so the title row holds the name and class only; Best is Title size and a `GarageGateBarWidth` (160) bar shows best speed over the gate's need beside the gate line. Not changed: 8 is the kit's number rule (`08` section 2, no trailing zeros); 2, 3, 5, 6, 9 are the shared selection, type scale and button items already carried from the Dealership; 7 the panel on a phone is capped by the screen height.

## Garage screen, G9.6 round 2 (captures desktop Longboard active and selected, phone same state, desktop Set active with a toast)

Mine 7.5, critic 7. Final 7: the gate minimum holds. The critic credits the Active chip on the stage and the clean title row.

Open, carried to the Phase 17 quality loop:
1. Previews: the car fills about 45 percent of the stage, framing differs by car (Bean low and large, Scoot from above), no ground shadow. A shared `Viewport3D` fit by bounding box with one pitch and a soft ground ellipse would serve the Dealership, Garage and Tune.
2. Every card has a heavy outline, so the selected one stands out by fill and bar only: lighter unselected outlines, a wider bar (shared with the Dealership selection item).
3. Chip text and the key glyph small on the phone (shared type scale item).
4. Stat block tight: label to bar, Nitro bar to the counts row, right padding smaller than left.
5. The gate bar is short and nearly full at 86 of 90: a full width bar or a "to go" line from data.
6. Phone: the scroll arrow sits on a card's border and the fade halves a stat line.
7. Phone touch targets under 44 pt (shared button item).
8. A selected car that is not active could show its gap to the active car.

## Tune screen, G9.6 round 1 (captures phone Paint, phone Rims with a preview, desktop and tablet Rims and Horn)

Mine 7.5, critic 6. Final 6.

Failures:
1. Clips: swatch names ran together at 11 columns on the phone, the first column's name was cut at the list edge, a scroll bar showed on a body that should not scroll.
2. No focal point: every row carried its own action (Use, Buy, Play) and every short row a red "Need" line, so nothing led the eye.
3. Dead space under the stage on every tab.
4. The gem balance showed on some tabs only; one hint served all tabs, and the Horn tab did not say a press plays the horn.
5. Rows and swatches under the touch minimum.
6. Play buttons out of line across rows.
7. Uneven tab gaps, one glyph for every rim and every horn, no footer on the phone.

Round 2 fixes: a detail block under the stage holds the shown item's name and its one action (Play for horns, In use, Use, or the gem Buy with the short line under it); rows are quiet (well, name, In use chip, Free, Owned or a plain price); rows 72 tall and swatch press areas at `TouchTargetMin`; the panel 880 so eight rows fit; a hint per tab (`TuneScreen.Hints`); the wallet on every tab; the body never scrolls and a tab change scrolls the list to the top; the paint gap sized from the widest color name; on the phone the detail leaves out "Tuning the {car}". Not changed: 7, the tab gaps come from the shared Tabs component, and every screen drops its footer on the phone.

## Tune screen, G9.6 round 2 (captures desktop Rims short, Horn, Paint; tablet Underglow; phone Paint, Rims short, Horn)

Mine 8, critic 6. Final 6.

Failures:
1. Alignment: the short line indented from the column edge; Play (button height with its shadow) beside a shorter, flat In use chip; the paint grid's right edge inside the list edge.
2. Hierarchy: the shown item's name (Title) lighter than the bold row prices, so the list outweighs the selection.
3. Glyphs: one gear for every rim, one speaker for every horn, a bolt for "None" underglow that reads as nitro.
4. A footer band that holds only the hint, and empty space under short lists on desktop.
5. The cut row at the list's bottom edge shows a sliver of border.
6. States not shown: an affordable Buy, owned but not in use.
7. Phone: tabs and the close button look under 44 pt; the swatches look small.
8. The disabled price button has no verb; casing differs between tab names and item names.
9. The phone capture of Paint still showed "Tuning the Bean" (taken before that change).

Round 3 fixes: `PriceTag` drops its left padding when it shows a bare note, so the short line starts on the column edge; Chip size `Action` takes `ButtonHeight.Medium`, so In use stands as tall as Play, Use and Buy; the shown item's name is Headline; rows show one look each (rims drawn small from `RimStyles`, finishes tint the car's paint from `TuneFinishWell`, underglow and trails show their colors, one glyph per horn from `TuneItemGlyphs`, a close mark for None); the footer is gone and the hint stands at the foot of the car's column, level with the list's end; the panel 800, so eight rows fill the body exactly; the list fades at both edges. The round 3 captures show an affordable Buy (Matte) and an owned item not in use (Teal). Not changed: 7, the swatch press area already reaches `TouchTargetMin` across the gap, and the close button and tabs are shared components carried with the other screens; 8, every shop's buy button is the currency glyph and price (Dealership, Upgrades), and item names are proper names from Config.

## Tune screen, G9.6 round 3 (captures desktop Rims short, Underglow owned, Finish affordable, Horn, Nitro trail; tablet Rims; phone Rims short, Paint, Horn)

Mine 8, critic 7. Final 7: the gate minimum holds. The critic credits one consistent style, nothing clipped at any size, the owned and disabled states, plain shortfall copy.

Open, carried to the Phase 17 quality loop:
1. Phone preview small (about 185 by 93 pt): rims and underglow hard to see. A wider left column, and a camera framed on the part being tuned (wheels on Rims, low on Underglow).
2. Underglow reads weakly on the bright stage: a dusk stage while Underglow is open; show the trail behind the preview car on Nitro trail; the no nitro note as a banner.
3. The primary action is smaller than the list's prices: Buy and Use across the column, or list prices at Body.
4. Rim drawings: Stock and Deep Dish alike, spoked styles hard to tell apart at 24 px (concentric rings, curved blades, a grid). A duck and a train glyph for those horns.
5. Finish wells: five of six read as similar blue squares; flake, reflection and glow would tell them apart.
6. Touch sizes on the phone (close button, detail buttons, tab hit areas): the shared button and tab item already carried from the Dealership and Garage.
7. The list's right edge short of the tab rule; preview top 5 px above the list top; dead space under short lists on desktop.
8. Owned as a pill with a stronger pair on the pressed fill.

## Cars in motion, G9.6 round 1 (Play, Ocean Drive, real keys; chase camera frames)

Captures: D Bean cruising 44 MPH and handbrake turn (smoke, skid marks, body roll); C Wahoo nitro 107 MPH; B Gull GT hard turn 92 MPH; A Glider nitro 172 MPH with confetti; S Arrowhead nitro 210 MPH; X Bay Legend nitro 300 MPH; Role Circuit Racer handbrake turn 75 MPH; Premium Halcyon nitro 219 MPH, and with bubbles.

Fixed before scoring:
1. The stock nitro flame (5 studs per exhaust) hid a low car's whole rear from the chase camera: the Glider read as a blue roof on a fireball. `FlameSizeStuds` 2.8 to 0.5, `FlameCoreSizeStuds` 1.4 to 0.2: two clean flames, rear and taillights visible.
2. Cosmetic trails (stars, bubbles, sparks, petals, confetti) were loose bits left in the world. The car is moved by CFrame, so they carried no speed and passed under the camera at once: a 250 gem trail read as two glints. Now every trail is locked to the car with bit speeds of 20 or more (stars `{1.6, 0.6}`, 26 to 34, life 0.45 to 0.6, rate 70; bubbles, petals, confetti retuned the same way); stars and confetti now read as a spray of their shapes behind the car.

Mine 8 per class except B 7.5 and X 7.5 (the chase camera trails far behind at 300 MPH, the car small). Weakest: the quest card and gauge cover the road right behind the car, where skids and trails show; bubbles read as a soft mist more than bubbles.

Critic 5 (D 7, C 5, B 5, A 5, S 6, X 6, Role 6, Premium 5). Final 5. Failures: classes share one wide low finned rear from behind (C, A, S, X, Premium), X and Premium alike; no tires visible from behind; B's roll and a dark block on its rear deck read as a detached part; flames billow wider than the body and read as the car on fire, S's flame merges with its yellow paint; a trail replaced the flame; skid marks hard edged, Role drift smoke flat blobs; the objective card and gauge cover the car's lower third and every effect; the nitro FOV kick stretches the frame edges; "Class Role" and "Class Premium" read badly, the Premium pill wider than the dial; the sun blown out ahead. Critic's three changes: clear the space under the car (camera framing, the card, less FOV widening); a distinct rear view per class (tires visible, own tail shapes, Premium its own body, fix Role's rear arch and B's block); motion effects that read (tight cones with a bright core, flame kept with a trail, saturated lit trails, softer smaller drift smoke, tapered skids, fewer speed lines).

Round 2 fixes (the two weakest: framing and the nitro effect): `FrameMarginShare` 0.08 to 0.16, so the camera tilt keeps a band of road between the car's rear and the bottom HUD for the effects; `FovNitroKick` 16 to 10; the flame a tight cone (`FlameSizeStuds` 1.8 to 0.3, life 0.2 to 0.3 s, spread 5, core 1 to 0.15); the stock flame and its core now fire under every trail and a bits trail adds a third emitter (`CarFx.flames`, `Flames.Bits`, `BitRate`); confetti 1.4 studs, emission 0.1, transparency 0 to 0.2, rate 80, and stars transparency 0 to 0.3, so they read as color, not haze; `NearFadeStuds` 7 to 10 (a median palm about 8 studs from the lens filled a drift frame). Shots now drive west, with the morning sun behind the camera. Tried and dropped: a round glow texture for bubbles (`forcefield_glow_main` drew nothing).

## Cars in motion, G9.6 round 2 (same nine shots, driving west)

Mine 7: the flames are two clean cones and the rear stays visible, every effect now shows in the road band above the HUD, the S and X frames read well; the bubbles still read as mist and the confetti spreads wide.

Critic 6 (D cruise 6, D drift 7, C 5, B 5, A 6, S 7, X 7, Role 6, Premium 5). Final 6. Failures: from the chase view no tires show on C, A, S, X or Premium, B's tires read as slabs under the bumper and a dark block pokes out of its left side at window height; C and A are plain boxes from behind with no bumper, plate or exhaust; Premium reuses the X body and is the second pink car; Role reads as a repainted S; confetti spreads to the lens and under the HUD with dark teal bursts, bubbles read as grey dust, the yellow speed streaks cross the sky and read as confetti; skid marks thick dark bands; a palm trunk fills a corner of the S frame. Critic's three changes: make each car read from the chase view (tires visible, rear bumper, tail lights and exhaust per class, fix B's block, Premium its own body, a role cue on Role, C a new color); rework the trails (a narrow ribbon that fades before the lens, no dark bursts, round pale bubbles, pale thin speed streaks at the edges); clean up camera and ground (fade near occluders, thinner softer fading skids, softer palm shadows, the objective card off the center line while driving).

Round 3 fixes (the two weakest: the trails and streaks, then the drift marks and the lens occluder). Bubbles use a new `Ring` texture (`explosion01_shockwave_main`), lit, blue to violet, 1.2 to 1.8 studs: round rings, not dust. Confetti is a narrow ribbon (spread 40 to 14, life 0.35 to 0.5 s, emission 0.6 so no bit turns dark in shadow). Speed streaks stay Paper in nitro (the Sun fill went), 5 wide, opacity 0.55, from 0.9 of the half screen outward. Skids are 0.8 wide, `#56505A` at 0.35, gone in 3 s. `NearFadeStuds` is 13. Tried and dropped: a lower chase camera (`UpStuds` 9 to 7) for tires under the bumper: the rear bumper still hid them at that pitch, so tires from behind need a body change on every car (carried with G9.1). Class B's "dark block" is its C pillar, the coupe's sloped sail panel, in shade under body roll: real geometry, left as is.

## Cars in motion, G9.6 round 3 (captures r3_*: D cruise, D drift, C, B, A confetti, S, X, Role drift, Premium bubbles)

Mine 7: the bubbles are rings, the confetti a tight lit ribbon, the streaks faint at the edges, the skids thin. The S frame has no trunk in its corner, but the A and D frames still pass a median palm at the frame edge.

Critic 6 (D cruise 6, D drift 7, C 6, B 5, A 6, S 7, X 6, Role 7, Premium 6). Final 6. Failures: no wheels from behind in 1, 3 to 7 and 9; C and A both plain boxes; X and Premium near the same shape; B's roll reads as a tip of about 10 degrees; a magenta smear on the road under the drifting cars; the Role car's tail lights read white; tail lights tiny on C, A and X; palm trunks in the near frame in 1, 5 and 6; trails still reach the objective card in 5 and 9; speed reads weakly at 210 to 300 MPH; the car small in frame. Critic's three changes: a rear three quarter that reads per class (wheels in arches, one rear feature per class, X and Premium apart in shape, a Premium finish, larger red tail lights); a soft roll under about 5 degrees and no smear under the car; sell speed and framing (a closer, lower camera, stronger speed cues, fade near occluders, trails above the card).

Round 4 fixes (the two weakest that this surface owns: the roll and the brake light). `RollDegPerG` 4 to 3 and `RollMaxDeg` 6 to 4: the roll spring overshoots its target, so the 6 cap showed as nearly 10. `BrakeColor` `#FF8A95` to `#FF4D5E`, the same red as the glow: the pale pink read white on neon lamps. `BrakeLightBrightness` 2 to 1 and `BrakeLightRangeStuds` 5 to 2.5: the wide glow at axle height lit the road as a magenta smear.

## Cars in motion, G9.6 round 4 (new: D drift `r4_d_drift`, B turn `r4_b_turn_b`, Role drift `r4_role_drift`; the other six from round 3)

Mine 7: no smear under the drifting cars, the Role lamps read red, B leans less. Critic 6 (D cruise 7, D drift 7, C 6, B 5, A 6, S 7, X 6, Role 6, Premium 6). Final 6. Failures: X and Premium share a body, S and Role are both a winged striped sports car with no role marks, C reads as a van; no wheels or arches from behind; B's glass the same tone as its paint so the shell reads see-through, B's lean still heavy, its C pillar reads as a detached black block; the Role drift smoke big opaque puffs over the lane; the objective card covers the trails in A and Premium; strong edge stretch at 173 to 300 MPH. Critic's three changes: a silhouette per car from behind (Premium its own body and finish, role markings, a stepped rear on C, flame size by class); rear detail and materials (darker glass on B, tires in arches, mirrors on every body, light bar tail lights, a softer roll); reframe (move the objective card while driving, cap FOV widening, pull in at speed, lighter smaller drift smoke).

Round 5 fixes (the two weakest this surface owns: drift smoke over the lane and the edge stretch at speed). Smoke `{1.2, 3.4}` studs at 0.4 transparency, rate 45 (was `{1.6, 4.6}`, 0.2, 60). `FovMax` 84 to 78 and `FovNitroKick` 10 to 6: the car holds a larger share of the frame at 173 to 300 MPH and palms stretch less at the edges. New captures: `r5_role_drift`, `r5_x_nitro`, `r5_a_confetti`, `r5_premium_bubbles`. Tests 668 passed, 0 failed.

## Cars in motion, G9.6 round 5 (the last)

Mine 7: lighter smoke keeps the lane, the X car holds its size at 300 MPH. Critic 6 (D cruise 6, D drift 7, C 6, B 5, A 6, S 7, X 6, Role 6, Premium 6). Final 6, carried (PROGRESS, "Carried to the quality loop"). Failures: A, X and Premium share a body, C a box; wheels hidden on most cars and the Role car's wheels outboard of its body; mirrors only on D; B's paint, glass and road blend; tail lights dots; the objective card covers the trails and smoke; the FOV change between 38 and 300 MPH too small to see. Critic's three changes: a body per class from behind; rear detail (light bars, exhaust tips, diffuser, mirrors, B contrast, A's white to Paper); reframe (shrink or move the objective card while driving, a visible widening with speed).
