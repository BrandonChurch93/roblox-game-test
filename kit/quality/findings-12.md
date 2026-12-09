# Phase 12 findings · G12.4

Captures in `kit/captures/tmp/g12/` (git ignored), one folder per round and district. Each critic is a fresh Opus subagent given only the captures, the section 4 checklist, the zone's mood line and the scale. Final is the lower of my score and the critic's. Each surface may take 5 rounds (13-QUALITY-BAR section 12), then it is carried.

Surfaces: each of the five new districts by day and by night (10), and W33 against the map.

## Round 1 · 2026-12-09, commit e5ec35c

Staging: Play, every district unlocked through the bus, the clock stepped to 16.9 (golden) or 0 (night) right before each shot, the camera held by RenderStepped with the character hidden and anchored at the camera, the HUD hidden. Eye level shots are 6 studs over the ground found by a raycast after streaming the spot in. W33 is taken in Edit (no streaming) at clock 8 with the Atmosphere zeroed for the shot and restored after, the camera north up at (250, 3000, 0).

Shots per surface:

- Hills day: W18, W19_lookout_golden, W20, W34, W35_plateau_golden, W32_far_hills_golden, eye1_hill_road_day, eye2_villas_day, eye3_redwood_day
- Hills night: W19_lookout_night, W35_plateau_night, eye1_hill_road_night, eye2_villas_night, eye3_redwood_night
- Neon day: W21_neon_approach_golden, W32_far_neon_golden, eye1_ring_entry_day, eye2_glow_alley_side_day, eye3_cinema_day
- Neon night: W21_neon_approach_night, W22_glow_alley_night, W23_pixel_plaza_night, eye1_ring_entry_night, eye2_glow_alley_side_night, eye3_cinema_night
- Skyport day: W24, W25, W26, W32_far_skyport_golden, eye1_terminal_day, eye2_hangars_day, eye3_runway_day
- Skyport night: eye1_terminal_night, eye2_hangars_night, eye3_runway_night
- Ember day: W27_ember_approach_golden, W32_far_ember_golden, eye1_village_day, eye2_obsidian_arch_day, eye3_caldera_day
- Ember night: W27_ember_approach_night, W28_caldera_night, eye1_village_night, eye2_obsidian_arch_night, eye3_caldera_night
- Cloud day: W29_cloud_arrival_golden, W32_far_cloud_golden, eye1_arrival_day, eye2_nursery_day, eye3_outer_ring_day
- Cloud night: W30_star_nursery_night, eye1_arrival_night, eye2_nursery_night, eye3_outer_ring_night
- Map: W33_top_down_morning

Camera notes: the first eye level try at Ember faced the slope, the first at Cloud landed on the sea (the island had not streamed when the ground was probed), two tries had a lamp post or a trunk across the frame. Those were moved, never the world. W33's blocky water tints are terrain LOD tiles from 3000 studs (raycasts there hit open water at Y -5), not the world.

W33 against `reference/world-map.jpg`: every district, road, landmark and habitat is where the map shows it (hills knoll, villas, vineyard and the zigzag to the gate; downtown grid; the Green and its plots; harbor, lighthouse, beach, pier and Bay Eye; tide pools; Neon ring with plaza, tower, market, Claw Palace, cinema; Ember village, notch road and crater; Skyport runway, terminal, hangars; the rail to Cloud Garden and its islets).

My notes:

- Hills day 6.5: long views and redwoods are good (W20, W32, eye3); weak: the plateau villas are one cream box with a red roof repeated in a row (W35, eye2), the lookout paving and plateau meadow are bare (W19, eye2).
- Hills night 6.5: lit windows and lamps on the road; weak: the Redwood Grove habitat has no light of its own and goes dim, villas still identical.
- Neon day 5.5: the tower, the Night Market gate and the cinema read; weak: huge empty herringbone paving between the ring road and the buildings (eye2, eye3), the outer blocks are plain boxes with one neon strip.
- Neon night 6: Glow Alley and Pixel Plaza are strong (W22, W23); weak: same empty paving, outer blocks have no trim along their edges.
- Skyport day 6.5: W25 and W26 are strong, white and orange holds; weak: bare apron paving and road fill most eye level frames, hangars plain.
- Skyport night 6.5: lit terminal and runway edge lights; weak: dark aprons, the cloud island overhead has no light.
- Ember day 5.5: the caldera floor is the best Ember view (eye3, 8); weak: from outside the volcano is one brown mound with no glow, plume or color change (W27, W32), the shelf wall beside Caldera Road is one flat dark slab.
- Ember night 4.5: the caldera glows inside; weak: from the bridge the volcano is a black silhouette with no light at all (W27 night), the arch's glow is small.
- Cloud day 5.5: lamp trees, arches, the whale and the temple read; weak: the lower half of most frames is flat bare cloud ground, the outer ring past the gold rail is empty domes (eye3).
- Cloud night 5: lamp trees glow; weak: the outer ring is a dark featureless field (eye3 night), flat ground.
- Map 7.5: matches the reference.

Critics' changes, in short:

- Neon (day 5, night 6): the district is not darker than the city by day (brown and maroon facades, pale beige paving); plazas mostly empty herringbone (eye2, eye3), fewer than 12 props; every block the same flat box with one window grid; the island ends in a vertical wall and rail into the sea; Glow Alley's entrance does not read from the plaza; the vending machine reads near white.
- Skyport (day 6, night 5): runway and apron are bare fields; Hangar 3 and 4 identical twins, the terminal one flat box; the island is a slab with a hard rim in the water; sign plaques tiny and unlit; the yellow taxi discs read as loose coins (they are the tutorial path dots: the staged player had not finished the tutorial, a staging fault); at night the canopy and glazing blow out near white, the cloud island overhead is unlit, the runway is a dark empty field.
- Ember (day 5, night 5): from outside the volcano is a brown mesa, no rim, glow or plume (W27, W32), a black silhouette at night; the rock is brown, not black; Caldera Road bare, the shelf wall one flat slab with a seam; the six huts near copies, the village sign small and half hidden; a gray concrete ramp in the caldera reads default gray; no steam vents anywhere. The caldera floor is the best shot (eye3 day, W28).
- Hills (day 6, night 5): the five villas identical (W35, eye2); bare lawns and a bare hill road (eye1, eye2, eye3); orange seam lines across the hill road deck (eye1), the road slab's side face on the plateau (W35), joints in the grove stream (W20); the hill reads as a mesa with straight sides from the city (W32, W34); the grove sign tiny; the observatory hidden from the gate by the gate sign (W18); at night the grove is a dark silhouette with no lights, villa grounds unlit, signs unlit, lamp pools small on the hill road.
- Cloud (day 6, night 5): the outer ring and the arrival foreground are bare (eye3, W29, eye1); the dome rim is a fence of identical bumps; the temple is small and off axis, no silhouette from the city; the island ends in a flat line at the horizon; the arches read as striped tubes, not crystal; the flat rainbow ribbon in W29's foreground reads loose; at night everything is one blue lavender, the gold vanishes, the outer ring is unlit.
- Map (6): layout, roads, landmarks and habitats pass; finished edges fail: Uptown's south and west sides are sheer gray walls into water with a square southwest corner where the map rounds it, Ember Isle meets the water with no shore and reads as a near black hole; a tan sliver on a dark square north of Foothill Woods (about -1000..-750, -1510), a blue gray strip across the beach (x 40..500, z about 750); Downtown row 3 and the east column read as blank beige slabs from above; Cloud Garden reads as a lumpy cluster; Bay Marina only posts.

Round 1 finals (lower of mine and the critic's): hills 6/5, neon 5/6, skyport 6/5, ember 5/4.5, cloud 5.5/5, map 6. Every surface under 7: fix rounds.

## Round 2 · 2026-12-09, commits bdb9e12 and 64e6966

Fixes: `BuildDress` (pockets filler) on every far zone; Ember lava seams, rim band, plume, cut wall cracks and vents; Neon cobblestone ground, courts, nooks and block variety; Skyport apron stands, carts and masts; Cloud groves, lanterns and glowing gold; Hills villa variants with porch lamps, grove lanterns and gardens; the alley vending, the notch stair color, the plume height. Staging as round 1, plus the tutorial finished (no path dots). Shots in `kit/captures/tmp/g12/r2/<district>/`, same list as round 1; W18 not retaken (W34 and W35 cover the gate and climb); golden shots of Skyport, Ember, Neon and the far views taken again after the plume and vending fixes; Ember's eye3 day landed at early dusk as the clock drifted (kept as `eye3_dusk`).

My notes:

- Hills day 7: villas now vary (three floors, a flat terrace with umbrella, a wide single floor), gardens on the plateau, W34 reads as a green climb to the villas and dome; weak: the hill road at eye level is still bare, the road slab's side face shows on the plateau.
- Hills night 7: porch lamps, grove lanterns, lit windows; weak: the hill road between lamps is dim.
- Neon day 6.5: cobblestone ground reads dark, the courts and lit poles read (eye3), tower and gate strong (eye1, W21); weak: the plaza in front of the tower is still an empty cobblestone field (eye2).
- Neon night 7.5: alley, plaza and courts glow, vending now dark with cyan trim (W22).
- Skyport day 7: the apron has stands, planes, carts and cones (W26, eye3), hangars differ in size (eye2), W25 strong; weak: the terminal curb is bare.
- Skyport night 6.5: lit terminal and runway; weak: the terminal glazing blows out cream.
- Ember day 7: lava seams and plume make the volcano a landmark from the city (W32) and the bridge (W27); the caldera is the best shot; weak: Caldera Road's cut wall is one dark slab at eye level (eye2), the plume floats a little over the rim.
- Ember night 7: seams and plume glow on the approach, the caldera is clean; weak: the arch road is dark and plain.
- Cloud day 6.5: groves and lanterns fill the arrival; weak: the outer ring is still sparse, the island is small from the city (W32).
- Cloud night 7: gold trim and lanterns glow, the ring now has light points.
- Map 7: matches the reference; weak: Uptown's west and south shores still sheer, Ember's shore dark, Downtown row 3 roofs blank from above.

Critics' changes, in short:

- Hills (day 6.5, night 6): every villa the same cream wall and red roof, only heights differ (eye2, W35); bare lawn in eye2's foreground; the hill road has only trees, lamps and rail; vineyards only from afar; mixed round and cone trees by the grove; gate and grove signs unreadable; shoulder seams (eye1). Night: the villa lane paving glares near white (eye4), lamps on one side of the hill road only, the grove inside dim. W19 and the dome landmark work.
- Neon (day 5.5, night 6.5): not darker than the city by day; eye2 and eye3 mostly bare cobblestone; blocks all flat roofed boxes with the same window grid; the court kiosk reads as an unlit dark cube (eye3, W21). Night: bottom third of eye2 and eye3 dark empty ground; ground floors of W22 dark slabs; the Arcade Tower sign small. W23 an 8.
- Skyport (day 7, night 6.5): the runway painted like a road (no threshold keys, numbers); one wind sock in view; terminal and hangar signs small and slanted; every car blue; a dark blotch on the water in W24. Night: signs unlit dark panels; the runway a dark field with only edge lights; some hangar windows unlit. W25 an 8.
- Ember (day 6, night 6): the six huts one shape and a pale gray lavender wall; the village shelf drops straight into the water; eye2 a long blank wall, the arch's leg in the wall face; no steam seen; the moon disc cut at eye3's top. Night: arch road and arch near black, the rock merges into sea and sky; creatures navy on dark ground; few lamps on the spiral. W28 a 7.5.
- Cloud (day 6, night 6): the outer ring nearly empty (eye3); the ground one flat tone; the rim domes one hemisphere stamped over and over; arches read as striped pipes; the eye1 bench fills a third of the frame; W32 only a lone cloud. Night: the ring a flat periwinkle field; arch segment seams (W30).
- Map (6): layout passes (hangars sit east of the map's spot, plots faint); Uptown's west, south and northeast faces are rock walls into water; downtown row 3 and the Paws block blank slabs; Skyport a slab on the water; sand slivers along the downtown notch and west coast; a thin light line across the beach; a dark band on the frame's left edge.

Round 2 finals (lower of mine and the critic's): hills 6.5/6, neon 5.5/6.5, skyport 7/6.5, ember 6/6, cloud 6/6, map 6. Skyport day passes; every other surface goes to round 3.

## Round 3 · 2026-12-09, commits 8fc4565, b62beaa, a82e440, 6d171ac, d51cd9a

Fixes:

- Hills: four villa wall tones and four roof tones, alternating eaves, stone lanes.
- Ember: huts in four heights and four wall tones with a glowing band; cracks on the cut and shelf walls; the obsidian arch's cracks are lamps at night.
- Skyport: runway aiming point, touchdown bars and center line lights.
- Cloud:
  - Lobed rim puffs and mounds in three tones.
  - Mounds stand 7 studs proud.
  - A crystal pocket kind: pointed glass prisms around a star core that lights at night.
- Neon:
  - Court kiosks get a neon band and a lit window.
  - Vending machines stand back to back in pairs.
  - Pockets spread at random over each zone rather than filling from its north edge; caps raised.
- Signs glow brighter at night (`SignNightBrightness`).
- Hedges vary in size.

Shots are in `kit/captures/tmp/g12/r3/<district>/`. A district's shots were taken again wherever a fix shows; round 2 shots that no fix touches were copied across so each critic sees a full set. Cloud eye3 moved to a clear spot on the east side (2530,-1420 looking at 2420,-1300).

My notes:

- Hills day 7.5:
  - Works: villa walls and roofs now differ house to house (W35, eye2); W19 and W20 strong.
  - Weak: the hill road at eye level is still trees, lamps and rail only (eye1); slab seams on the shoulder.
- Hills night 7.5: W35 lit and varied; the lane in eye4 has lamps both sides.
- Neon day 7:
  - Works: courts, banded kiosks and poles read from the bridge (W21); tower, gate and market strong (eye1).
  - Weak: not darker than the city by day; eye3's foreground is still a wide cobblestone field.
- Neon night 8:
  - Works: W21, W22, W23, eye1 and eye2 glow from front to back.
  - Weak: eye3's foreground is dark.
- Skyport day 7.5: W26 now shows threshold, touchdown bars, aiming marks and center lights under the cloud stair.
- Skyport night 7:
  - Works: the terminal glows warm.
  - Weak: the runway's center lights are small at distance (eye3); the terminal's name board stays an unlit dark panel; one hangar window unlit (eye2).
- Ember day 7: huts differ in height and color, with bands (eye1, W27); W27 a strong landmark shot.
- Ember night 7:
  - Works: hut bands glow (eye1); the arch's cracks light the arch road (eye2).
  - Weak: the cut wall is still mostly plain.
- Cloud day 7.5: crystals, lobed rims and star trees fill the arrival (W29, eye1, eye2); eye3 backlit with a plain foreground.
- Cloud night 7.5: W30 strong; the crystal core lights its cluster (eye2_crystal_night).

Critics' changes, in short:

- Hills (day 7, night 6):
  - Works: villas now vary; W19 store-page quality; W20's habitat reads special.
  - Day: no vineyards at eye level; the hill road (eye1) and the eye2 lawn are bare; shoulder seams (eye1); the west flank a sheer face (W32), a steep bare slope (W34).
  - Night: redwood crowns a flat dark mass with no glow of their own (eye3); the right side of the hill road unlit; the grove sign dark; gate sub-lines too small.
- Neon (day 6, night 7):
  - Works: tower landmark; night ambience; the dance floor.
  - Empty ground in eye2 and eye3.
  - No covered alleys (W22 open sky).
  - Blocks one flat box type with the same billboard; day windows near white.
  - The habitat has no gate or ring.
  - Small signs; a vertical seawall.
- Skyport (day 6, night 6, round 2 day was 7 from another critic):
  - Works: W25 the best frame.
  - Bare asphalt in eye3's foreground; no yellow taxi lines or hold bars.
  - Dash marks on the bridge's side face (W24); the island a vertical wall.
  - Lit canopy columns blow out near white.
  - Small hangar plates; the gate sign illegible; the terminal sign unlit at night.
  - Every car blue.
  - The cloud a flat blob at night.
- Ember (day 6, night 7):
  - Works: night carries the mood; W28 near store-page quality.
  - Rock reads brown by day.
  - No steam seen; the plume a stack of hard spheres with a near white top.
  - Arch road bare; the arch's foot in the wall top.
  - Gray pillars at the caldera rim; the shelf a low lip.
  - "Floating crescent" over the caldera: the sky's moon, not a part (round 2 note).
- Cloud (day 6, night 6):
  - The temple small, gray and unlit at night; the island one puff from the city (W32); a flat horizon band.
  - Bare ground in the lower frame (eye2, eye3, W29).
  - Puff crease lines; the arch's patchy stripes.
  - Crystals see-through with two white discs at the base.
  - Brown nest bases, an orange slide.
  - Trees read as dotted bulbs, not stars.

Round 3 finals (lower of mine and the critic's): hills 7/6, neon 6/7, skyport 6/6, ember 6/7, cloud 6/6. Hills day, Neon night and Ember night pass; the rest go to round 4.

## Round 4 · 2026-12-09, commits 0d8336f, 80b8de3, 59afff9

Fixes:

- Cloud:
  - The temple: cream stone with a sand shade.
  - Taller columns with gold capitals.
  - A five-tier dome, alternating stone and gold.
  - A taller finial with a six-spike crown star that lights at night.
  - The trim and capitals glow at night.
  - The cloud_main proxy now draws the temple, not three boxes.
- Cloud ground:
  - Crystals are opaque, with faceted corner tips; the core light sits higher.
  - A drift pocket kind (loose puffs) fills bare ground.
  - The pocket gap and minimum radius are smaller; the cap is 90. 77 pockets now, up from 34.
- Skyport: a hold-short marking (two solid and two dashed yellow rows) where the taxiway meets the runway.
- Hills:
  - Hill road lamps on both sides (37 lamps).
  - Each redwood gets a warm uplight at its flare that lights the crown from below at night.
- Ember:
  - Caldera vents give off steam.
  - Columns are obsidian with an obsidian-light cap, not gray.
  - The plume is softer and less opaque.
- Neon: upper windows are smoked blue glass by day, not near white. The pocket cap is 100 (95 placed).

Shots are in `kit/captures/tmp/g12/r4/<district>/`. New shots wherever a fix shows; round 3 shots that no fix touches were copied across. Cloud eye3 day was taken at dusk (eye3_dusk). New: Skyport taxiway_hold_golden and Cloud crystal_night.

Not fixable here: every parked and driving car body reads blue. The Synty car meshes take color from one shared texture atlas (TextureID 6404145093) and ignore the part color, so only the taxi, police and ambulance models differ. Recoloring would need new texture uploads, which kit/12 does not allow.

My notes:

- Hills night 7.5:
  - Works: the hill road has a lamp pool on each side (eye1_night); warm undersides on the redwood crowns (eye3_redwood_night); W35 and eye4 are lit and varied.
  - Weak: the grove sign is still small.
- Neon day 7:
  - Works: smoked windows let the neon trim lead (eye1_day, W21 golden); eye2's vending pairs fill the left.
  - Weak: eye3's foreground is still a wide cobble field; no covered alley.
- Skyport day 7.5: the hold bars read clearly (taxiway_hold_golden); W26 and eye3 are strong under the cloud stair.
- Skyport night 7:
  - Works: edge and threshold lights read along the runway (eye3_night).
  - Weak: every car is blue (eye2_night).
- Ember day 7: steam rises from the vents (eye3_caldera_day); the columns are dark rock.
- Cloud day 7.5: the temple reads cream and gold with its crown (W29, eye1); drifts break up the ground (eye2).
- Cloud night 7.5:
  - Works: the temple trim glows and the crown star shines from across the island (W30, eye1, eye2); the crystals read solid with a lit core (crystal_night).
  - Weak: eye3's foreground is still bare.

Critics' changes, in short:

- Hills (day 7, night 6): no vineyard shown; bare hill road and lawns; shoulder seams; the grove sign unreadable; redwood crowns dark at night; hedges read as boxes.
- Neon (day 6, night 7): not darker than the city at noon; no covered alleys; empty plazas (eye2, eye3, W23); box buildings; a vertical seawall.
- Skyport (day 6, night 6): a bare runway foreground; the cloud island unlit at night; signs read as dark panels; some hangar windows unlit; every car blue; streaks on the bridge side (W24); an empty terminal hall.
- Ember (day 6, night 6): huts share one silhouette; the cliff road bare (eye2); seams on the cliff slabs; too dark at night; the moon read as an artifact; no vents seen at night; the plume a stack of spheres.
- Cloud (day 6, night 6): an empty lower frame; a lamp pole through a mound; shadow patches; a flat horizon; the temple gray at night; crystals with no glow; tube arches; trees read as lollipops; small signs.

Round 4 finals (lower of mine and the critic's): hills 7/6, neon 6/7, skyport 7/6, ember 7/6, cloud 6/6. Hills day, Neon night, Skyport day and Ember day pass; the rest go to round 5, the last round G12.4 allows.

## Round 5 · 2026-12-09, commits 9b41409 and 1c0c575

Fixes:

- Neon:
  - A zone grade can carry a Day table that applies only from 07:00 to 19:30, faded in and out over 1.5 hours (`Lighting.ZoneDayWindow`).
  - Neon's Day table: Brightness -1.4, a lavender tint, violet air (AtmosphereColor, AtmosphereDecay, Density +0.08, Haze +0.6) and a deeper outdoor ambient.
  - At noon Lighting.Brightness reads 1.86 in Neon. Night is untouched.
  - Glow Alley has a translucent canopy over the lane (tagged CameraBlocker). It runs from 12 to 60 studs along the lane.
  - A "post" pocket kind fills ground no other kind fits: a neon pole, a planter and a bin.
  - The pocket gap is 5 and the minimum radius is 4. The cap is 150, all 150 placed.
- Ember:
  - Each caldera vent has a lamp: a glowing ball at its mouth with a 20 stud light, on at night.
  - Village huts take one of three roofs in turn: the stepped cap, a four-tier spire, or a low cap with an obsidian dome.
  - The plume's glow balls give off soft orange haze.
- Cloud:
  - Crystal tips are neon and cast no shadow.
  - Puffs keep 0.8 studs clear of a lamp's foot.
  - The temple star has a 52 stud light.
- Skyport: runway edge lights every 24 studs and larger; centerline lights; bigger lights on the launch rail.
- Hills:
  - The redwood uplights reach 60 studs at brightness 4.
  - The grove sign board is 28 by 4.8.
  - The fill keep-off circle is 116 studs, so pockets come closer to the plaza.

Shots are in `kit/captures/tmp/g12/r5/<district>/`. New shots wherever a fix shows; round 4 shots that no fix touches were copied across. New: Hills vineyard golden and night; Ember eye3_caldera_night_vents; Neon W22 by day.

Not fixable here, carried in writing to the quality loop:

- The car colors (see round 4).
- The hill road's bank seams.
- The share of lit hangar windows: 0.75 to 0.9 by design (`Lighting.LitWindowShare`).
- The sign backing panels.
- The island underside at night.
- Neon's box buildings and seawall.
- Ember's cliff road.

My notes:

- Hills day 7, night 7:
  - Works: W35 at night is varied and warm.
  - Weak: the vineyard terrace reads as a pale slab; the hill road is bare; the grove sign is still hard to read.
- Neon day 7, night 7.5:
  - Works: noon reads violet and dimmer; the neon trim leads. eye2 and eye3 are full of vending and posts, and W22 reads as a covered lane.
  - Weak: eye1 is half bare road; the buildings are boxes.
- Skyport day 7, night 6.5:
  - Works: the runway edge lights read (eye3_runway_night).
  - Weak: every car is blue (eye2_hangars_night); the runway foreground is bare.
- Ember day 6.5, night 7.5:
  - Works: W28 and eye3 at night: lit vents, glowing creatures, rim glow.
  - Weak: the plume still reads as balls by day; huts share one wall.
- Cloud day 6.5, night 7:
  - Works: crystal tips glow (crystal_night); the temple star reads (W30).
  - Weak: the tube arch; uniform domes; bare lower frames.

Critics' changes, in short:

- Hills (day 6, night 6):
  - Works: W19 and W20 are about 8.
  - The vineyard is a flat slab with hard cut edges, pale gray at night and unlit.
  - The hill road and the villa lanes are bare; shoulder seams.
  - The grove sign is unreadable; a ball tree with a peach trunk by the redwoods; a blown lamp globe.
- Skyport (day 6, night 6):
  - Works: W25 is about 8; the mood is right; the night ambience is good.
  - Bare foregrounds (eye3, W26, taxiway).
  - The hangar sign text turned on its plate (W25); small gate text; the terminal fascia is thin and edge-on.
  - The island edge is a vertical rim; streaks on the bridge side.
  - The cloud reads as a ring of spheres from afar and flat at night; the habitat is unlit at night.
- Ember (day 6, night 7):
  - Works: the volcano landmark; W27 and W28 at night are near 8.
  - The cliff road is bare; the shore is a vertical lip; the huts share one wall.
  - Pedestals are pale and off palette; a gray box wall in the caldera; lavender guardrails.
  - The village sign is small; the plume is solid spheres.
  - A bright orange blob in the night sky (W28): the plume's glow ball seen from above.
- Cloud (day 6, night 6):
  - Works: the style holds; the night is bright and walkable.
  - Bare lower frames; the lamp before a wall of identical domes.
  - The island is one puff from the city; a flat haze band at the edge.
  - Temple stone is gray-brown; pedestal bases are wood; the bus stop is teal.
  - Patchy arches; box crystals; trees with no star shape; one dome repeated.
- Neon (day 6, night 7):
  - Works: reads darker than the city at noon, as the mood line asks; Pixel Plaza and the approach are the best frames.
  - Between the landmarks, an open cobble lot of near-identical kiosks: no tall facades or covered streets.
  - The same navy body, neon outline and three-stripe billboard on most buildings; peach day windows in the alley.
  - The alley awning hangs with no supports and cuts a facade; the guardians are not seen at night; no entry arch or name.
  - A vertical seawall; the tower is small in W32.

Round 5 finals (lower of mine and the critic's): hills 6/6, neon 6/7, skyport 6/6, ember 6/7, cloud 6/6. Neon night and Ember night pass. Round 5 was the last round G12.4 allows. The other eight surfaces and the map (6 from round 2) are carried to the quality loop with the critics' three changes ("Carried to the quality loop" in PROGRESS).

# Phase 12 findings · G12.5

Surfaces: the pet contact sheets of Hills, Neon, Skyport, Ember and Cloud (each two sheets of seven, sorted by rarity then name), and the guardians Old Grizzly, Lucky Cat Mech, Storm Eagle, Magma Rex, Sky Whale and its calf. Captures in `kit/captures/tmp/g12/g125/` (round 0) and `g125/r<N>/`.

Staging (Edit): `shared.PetSheet(district, half)` clones the built pets from `ReplicatedStorage.Assets.Pets` onto a stage (floor `#E9E4DA` 140 by 70 at (0, 1500, 3015), wall `#CFE0E8`), seven abreast, each spaced by its own width (largest of X and Z times 0.86 plus a pad), turned to face the camera and then 30 degrees more (55 for swimmers), camera distance from the row's span (at least 12, span times 0.44). Skyport row 1 used a pad of 1.8 (the swift's tail lobe lined up with the hare's face at 1.0).

## Round 0 · 2026-12-09 (before any G12.5 change)

Critic: many pets were one bear, duck or bunny template recolored; rarity marks faint and the Secret not unmistakable; the vapor shark broke the style; the neon jelly's tentacles lay flat. Guardians: Magma Rex 5 (a hippo and croc head, flat lava ovals, lost at night), Storm Eagle 6 (a turkey: small head, blue tail, no storm cue), Sky Whale 6 and the calf 6 (not threatening, the body crease shows, the calf hangs low), Old Grizzly (the hat crown reads as a bun).

## Round 1 · 2026-12-09, commits 2dae7c1, 51061e3, a566c25, 563cc01, e086554, b9235e3, dd383e0, 5e2dd15, 0502f2b

Fixes: body kits in `PetBuild.Kits` (canine, feline, deer, lizard, raptor, moth, whale, jelly, membrane_wings) merged by `BuildPetLibrary` under each pet's own override; per pet rebuilds across the five districts (see the commit list); Pillar transparency 0.35 and Secret ring bar 3; the lucky kitten recolored from yellow with red ear tips (it read as a famous electric mouse) to a cream calico beckoning cat; the swift's wings straight out in a V; the thunderbird given the raptor beak and a glowing crest; the koi cream with coral blotches, barbels, a forked tail and a lengthwise rainbow; the lamb's sideways ears and wool topknot; the finch's small dark beak; the rexling's belly amber.

My notes: Hills 6.5, Neon 6, Skyport 6.5, Ember 7, Cloud 6.5. Weak: lynx, barn owl, vapor shark, cyber dragon (dark), kite hawk, comet whale.

Critics:

- Hills 6: chipmunk reads as a squirrel (back stripes hidden from the front, tail huge); badger as a skunk with a white crescent sticking out; barn owl a solid yellow chick with no face disc; honey bear and grizzly cub the same bear.
- Neon 5: cyber dragon a black pony or bat (no horns, snout, tail); vapor shark a caterpillar; holo tiger an orange cat (stripes only on the head); synth cat's ears hidden by the headphones; peacock a blue duck; pixel pup's ears tiny; Neon pets read as pastel Hills pets.
- Skyport 6: mach cheetah a yellow hamster (few small spots); jet falcon and albatross round chicks; flying squirrel shows no membrane; kite hawk a robin.
- Ember 7: the rexling close to a famous red starter monster; volcano drake a bat; newt and salamander king's eyes off style; crab legs splay like matchsticks.
- Cloud 6: whalelet (Secret) and comet whale share one silhouette; celestial dragon a cream quadruped; six near-white pets blur together; pegasus and unicorn too small to read.

Round 1 finals (lower of mine and the critic's): Hills 6, Neon 5, Skyport 6, Ember 7 (passes), Cloud 6.

## Round 2 · 2026-12-09, commits 6646045, b4fc93c

Fixes: chipmunk long tail, two flank stripes and an eye stripe; badger slate with a dark head and feet, the blaze lower; barn owl face disc; vapor shark a round body, taper and face, a swept dorsal and side fins; cyber dragon violet with no ears and two neon tail spines; rexling obsidian with neon plates, tail tip and flank cracks (spikes and bandana removed); new albatross (hovering, long thin wings, hooked pale beak, brows) and mach cheetah (feline, long body, spots, tear marks); whalelet round with a three ball cloud bed; pegasus and unicorn tinted and at scale 1.2.

My notes: Hills 7, Neon 6, Skyport 6.5, Ember 6.5, Cloud 6.

Critics:

- Hills 7.
- Neon 6: laser llama a cat in a pool float (short neck, the scarf ring); pixel pup ears too small; synth cat ears hidden by the headphones.
- Skyport 6: flying squirrel needs a bushy curled tail and a visible membrane; jet falcon needs a darker back and swept wings; kite hawk's feet apart from the body; the albatross ring huge.
- Ember 6: rexling a dull brown dinosaur standing on its ring's edge; volcano drake a bat; inferno bat shows one wing.
- Cloud 5: too many near-white pets; pegasus and unicorn have dog heads; celestial dragon needs a serpent body.
- All: pillar bases read as yellow boxes; the Mythic and Secret pillars are the same pink.

Round 2 finals: Hills 7 (passes), Neon 6, Skyport 6, Ember 6 (passed in round 1), Cloud 5.

## Round 3 · 2026-12-09, commits 4903acd, c8b69d8, 29920be, e150fa1

Fixes: pillar transparency now fades in over the bottom fifth (`Pillar.BaseFadeShare`) and Mythic and Secret pillars split into rainbow segments (`Pillar.RainbowSegments`); the ring's reach leaves out wings, tails, spades, spines, tufts and comets (`Ring.ReachSkips`), so a glider or a long tail no longer draws an oversized ring; a `horse` kit (a long downward face and a mane behind the head) for pegasus and unicorn; laser llama on the deer kit with a tall neck, long face, tall ears and a neon blanket and collar (scarf and stripes removed); flying squirrel bushy tail and a wider two layer membrane; jet falcon slate with swept wings; volcano drake rust red with horns and no ears; rexling blue charcoal with neon head cracks; halo kitten cream, moon rabbit lilac; synth cat ears 1.4, pixel pup ears 1.5.

Critics: every district 6. Neon's ring complaint came from my prompt (it listed the wrong rarities); later prompts give the true layout.

Round 3 finals: Hills 6, Neon 6, Skyport 6, Ember 6, Cloud 6.

## Round 4 · 2026-12-09, commits a0cbd03, a13fd48, 46f59a1

Fixes: the soot sprite redrawn as a smooth charcoal spirit (it came close to a famous film's soot creatures); honey bear amber with honey dripping from its head and a pale muzzle; lynx ear tufts; holo tiger flank, head and back stripes; peacock's smaller beak; jet falcon wings spread and swept, a small grey chest; night griffin tawny under indigo wings; inferno bat larger wings and ears; volcano drake and cyber dragon a long snout with nostrils; comet whale and celestial dragon hover, the dragon with two coils; comet moth lavender; Mythic motes 5 of 0.38 and Legendary sparkles rate 8 size 0.45 (both did not show at phone size).

Critics: every district 6.

- Hills: hedgehog reads as an otter; deer legs stilts; grizzly cub too close to the honey bear; lynx tufts read as horns; Spirit Stag shows no Legendary effect.
- Neon: holo tiger shows no stripes from the front; cyber dragon a platypus or bat; vapor shark needs a triangular fin; laser llama has no neon.
- Skyport: jet falcon a penguin; pilot pup a bear; radar bat antennae; the Mythic cheetah's pink cheek spots on yellow lean toward a famous electric mouse.
- Ember: soot sprite a famous walking bomb; volcano drake a bill; phoenix close to a famous fire chick; solar lion pink cheeks; inferno bat's far wing a floating disc.
- Cloud: comet whale segmented, a seal; celestial dragon a cow or deer; horses on stick legs; Legendary shows no effect.

The pink cheeks were the Mythic motes orbiting at head height beside the face.

Round 4 finals: every district 6.

## Round 5 · 2026-12-09, commits 31e16f9, d4cc532, 10d48e5, 8258fe7, 0265993

Fixes: the motes orbit above and outside the head (`Motes.HeightShare` 1.1, `RadiusShare` 0.9) and Legendary gets them too; the soot sprite a coal spirit with glowing neon cracks (a teardrop with a wisp read as a gourd from the front); mach cheetah golden tan; phoenix crimson, slimmer and taller, with longer plumes; deer kit legs 0.42 wide; grizzly cub cocoa; two more hedgehog spines (31 parts went over budget: one pair and a low spine dropped, 28); pilot pup on the canine kit with ears 1.3; jet falcon red chest stripe.

Critics: every district 6.

- Hills: chipmunk a hamster (no back stripes, a stick tail); luna moth's hindwings rest on the floor; lynx a green cat or frog; grey wolf shares the fox head; the grizzly cub hugging a yellow shape leans toward a famous honey bear; motes drift across neighbours.
- Neon: holo tiger an orange cat; cyber dragon a purple duck; vapor shark's lobe fin; colors get darker with rarity; Mythic needs its own effect.
- Skyport: jet falcon still a penguin; kite hawk and thunderbird brows on round bodies lean toward a famous slingshot bird; night griffin a goat bird; radar bat a bug; albatross a seagull.
- Ember: obsidian wolf a puppy; inferno bat's paddle wings; solar lion's mane matches its face; salamander king a newt with a crown; the volcano drake's orange and pale belly close to a famous fire lizard; "Soot Sprite" is a famous film's name for its creatures; phoenix still near the fire chick.
- Cloud: comet whale a peanut or seal; celestial dragon a reindeer; halo kitten a puppy; koi lies on its side; pegasus long legs; sky bunny and moon rabbit near duplicates.

Resemblance fixes after the critics (commit 0265993), checked by my own capture `r5/ember_2_ipfix.jpg`: raptor kit brows thin and nearly level; phoenix crest long red plumes swept back; volcano drake basalt with a dark belly; grizzly cub's scarf green; the display name Soot Sprite becomes Coal Sprite (the id `ember_soot_sprite` stays).

Round 5 finals (lower of mine and the critic's): every district 6. Round 5 was the last round: the five pet districts are carried to the quality loop with the critics' changes.

# Phase 12 findings · G12.5 guardians

## Guardian round 1 · 2026-12-09, commits 4903acd, 7c1c2a6

Fixes: Old Grizzly a low hat crown with four pinch dents; Lucky Cat Mech slate collar, a neon diamond bell, calico patches, a steel chest panel with slot lamps; Magma Rex darker rock with neon plates and more teeth; Storm Eagle a bigger head with brows, a heavier hook, neon bolts on the wings and wings held out at rest; Sky Whale brows, no blush, a crease filler and a wider mouth; the calf raised (`RaiseStuds`). Captures `g125/g1/row1.jpg`, `row2.jpg`.

Critic: Old Grizzly 7 (but the campaign hat is a famous fire safety bear's signature), Lucky Cat Mech 7, Storm Eagle 6 (a turkey or vulture: fat round body, white ruff, goggles hard to see), Magma Rex 6 (snub snout and hidden tail read as a gorilla or hippo, lava cracks small), Sky Whale 6 (the red lip and the cloud puffs below read as a catfish or a blimp), the calf 6 (a half size copy, not a baby).

## Guardian round 2 · 2026-12-09, commits 7e816df, 842d6b3, c3ebc63

Fixes: Old Grizzly's campaign hat replaced by a red knit beanie with a rolled cuff and a cream pompom (the badge color removed); Storm Eagle's white ruff replaced by a smooth white neck, a slimmer body, goggles with wide rims, tinted lenses and a strap, and long low wings with short dark tips; Magma Rex a long snout with eight upper and four lower teeth, a tail sweeping out to one side, lava cracks on the chest and thighs; Sky Whale a wide dark grin turned up at the corners, throat grooves on the chin, the tail lifted with flukes past the body's sides, a spout; the calf grown at the head (`JointScales`, new in `GuardianSpecs`: a joint's pieces and its child joints grow around its pivot) with stubbier fins. The "Guardian specs" test now covers `RaiseStuds` and `JointScales`; `runTests` 798 passed, 0 failed. Captures `g125/g2/row1.jpg`, `row2.jpg`.

Critic: Old Grizzly 7, Lucky Cat Mech 6 (pale yellow reads as a yellow robot cat; the white face plate on a yellow head mildly close to a famous robot cat's sister), Storm Eagle 6 (plump body on thin legs, a turkey; bolts too small), Magma Rex 6 (even dashes; wants branching cracks and rock plates), Sky Whale 6 (the puffs under the belly read as wheels, the spout as a bone), the calf 6 (wants baby proportions and a paler coat).

My read: Grizzly 7, Mech 7, Eagle 6, Rex 7, Whale 6, calf 6. Round 2 finals: Grizzly 7 (passes), the other five 6.

## Guardian round 3 · 2026-12-09, commit 6e4b5a3

Fixes: Lucky Cat Mech a saturated gold coat, a dark visor face plate and jaw, angled gold brows; Storm Eagle bigger goggles with blue tinted lenses, a slimmer body tipped forward, a smaller chest, thicker legs and thighs; Magma Rex a longer snout with nostrils, four upper and two lower tooth pairs, branching cracks, shoulder plates; Sky Whale a spout of arcs and a bed of flat ells; `GuardianSpecs` now moves a grown joint's child pivots around its pivot. `runTests` 798 passed, 0 failed. Captures `g125/g3/row1.jpg`, `row2.jpg`.

Critic: Old Grizzly 7, Lucky Cat Mech 7, Storm Eagle 6 (wants half open wide flat wings ending in three or four stepped feather fingers), Magma Rex 6 (chocolate brown reads soft; wants charcoal and a row of chunky rock plates down the spine), Sky Whale 6 (wants a saturated sky blue and a cloud bed flatter and wider than the whale), the calf 6.

Round 3 finals: Grizzly 7 and Mech 7 (pass), the other four 6.

## Guardian round 4 · 2026-12-09, commit cd30a27

Fixes: Storm Eagle's wings spread half open, flat and swept back, ending in three stepped feather fingers with a zigzag neon bolt; Magma Rex charcoal rock with three dark plates down the spine between the glowing ones; Sky Whale a saturated sky blue, a flat bed of eight cloud ells wider than the whale, bigger stars and wider flukes; the calf's head grown to 1.45 with a paler coat. Captures `g125/g4/row1.jpg`, `row2.jpg`.

Critic: Old Grizzly 7, Lucky Cat Mech 7 (draws on the beckoning cat folk figure, no known character), Storm Eagle 6 (pear body and upright stance read as a chicken; only one wing shows, as a streak; a thin grey rod behind it), Magma Rex 6 (near black with back plates leans toward a famous film monster; the cracks are smooth loops that read as a harness), Sky Whale 6 (worried, not dangerous; the flukes hang off a thin stalk; the bed sits on the floor), the calf 6 (a scaled copy with the same thin tail).

My read: Eagle 7, Rex 7, Whale 6, calf 6. The row turned every guardian to the same yaw, so the eagle at the right end stood about 56 degrees off the camera, nearly in profile: a staging fault, not only a model fault. Round 4 finals: Grizzly 7 and Mech 7 (pass), the other four 6.

## Guardian round 5 · 2026-12-09, commits 9cecae4, 64c55e9

Staging: each guardian now turns to face the camera, then 12 degrees aside; the two whales 45 degrees aside so their length shows. Fixes: Storm Eagle's wings raised into a V, broader, longer fingers, bigger bolts, thighs narrower than the body; Magma Rex a neutral basalt grey, uneven rock lumps off the spine in place of the plate row, one jagged off center chest crack in place of the mirrored V and bar, cracks on the head sides and snout, a glowing mouth; Sky Whale heavy dark steep brows, two blunt underbite teeth, a thick tail stock tapering into the flukes, round puffs on the bed's rim, and lifted 2.5 studs so the bed floats clear of the ground (`RaiseStuds` now works on a guardian with no base; the first build copied the row's own joints back over the lifted ones, caught by a capture showing the bed still on the floor and fixed in 64c55e9); the calf's head 1.6 and tail 0.75. A test now covers a raised guardian with no base; `runTests` 799 passed, 0 failed. Captures `g125/g5/row1.jpg`, `row2.jpg`.

Critic: Old Grizzly 8, Lucky Cat Mech 7 (a gold animatronic with glowing eyes leans a little toward a famous horror game's look; the pastel legs and soft trim keep it clear for now), Storm Eagle 7 (wings thin, bolts read as glow strips), Magma Rex 7 (cracks read as scattered dashes; a faint hint of the film monster, acceptable), Sky Whale 6 (the tail reads as a thin rod ending in a ball; the teeth under a dark line read as a walrus or a catfish), the calf 6 (reads as a catfish or blobfish; no visible cloud under it).

My read: Grizzly 7, Mech 7, Eagle 7, Rex 7, Whale 7, calf 6. Round 5 finals (lower of the two): Grizzly 7, Mech 7, Eagle 7, Rex 7 (pass); Sky Whale 6 and the calf 6, carried to the quality loop with the critic's changes. Round 5 was the last round.
