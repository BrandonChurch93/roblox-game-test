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
