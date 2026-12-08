# Findings · Phase 7 (G7.4 zone scores)

Four surfaces, each a whole zone by day and by night: Downtown, Boardwalk Beach, Harbor Docks, Westside. Minimum 7, 5 rounds before a surface is carried (`13-QUALITY-BAR.md` section 12). Captures: round 1 in `kit/captures/tmp/g7/golden`, `eye` and the night files beside them; round 2 in `kit/captures/tmp/g7/r2/<zone>/`. Critics are fresh Opus agents that read only the files, the checklist of section 4, the scale and the zone's mood line.

## Round 1

All four zones: critic 6. Fixes made for round 2 (commits from "G7.4 round 2" on): road frontage kept clear of lamps and bins (`KeepClear`), shop side glass (`SideGlass`, `Storefront` panes), lawn beds, the City Hall clock, Main Street side dressing; tide pools (rock skirt, grey rock shelf, sandy terraces, boulder ring); harbor yard dressing, container edge frames, the berthed box ship between the cranes; beach umbrellas in tiers, pier benches facing the sea, bins, bunting between the pier lamps (`Props.pennants`); market stall lamps and pennants, board caps; marina furnishing and lanterns off the sidewalk.

## Round 2 (captures staged in Play, character hidden, eye level at 6 to 7 studs)

| Zone | Mine | Critic | Final |
|---|---|---|---|
| Downtown | 7 | 6 (day 6, night 7) | 6 |
| Boardwalk | 7 | 6 | 6 |
| Harbor | 6.5 | 6 | 6 |
| Westside | 7 | 6 | 6 |

Critic findings, condensed:

- Downtown: the dealership shows no cars on its podium and four turntables; the two City Hall boards are blank navy and black at night; the plaza's eye level foreground is bare paving; the brick block and a brown tower are off the mood line; the skyline from the park is thin; the rooftop hexagon beds are bare sand. Three changes: stock the dealership; awnings, street trees and planters on the streets and in the plaza; whiter towers with distinct crowns on the skyline.
- Boardwalk: the tide pools read as a machined disc with flat pools and slab rocks clipping the shelf; umbrellas read as stacked plates; the beach foreground is bare sand; a blank second Scoops board; grey globe lamp posts; the sand reads grey at night. Three changes: a natural rock shelf with round boulders and color; real canopies grouped with towels, coolers and chairs; more kiosks along the promenade.
- Harbor: Dock 9 reads as an ordinary container lot (no gate, no sign, no ground of its own, one lamp at night); empty asphalt foregrounds (lighthouse park, Dock 9 approach, the quay apron); no light on cranes or ship at night; the ship hull a flat grey slab. Three changes: make Dock 9 a place; forklifts, bollards and gulls; fill the lighthouse side.
- Westside: no landmark from the entry (the market sits low); bare paving in front of the stalls; every stall the same box; the low buildings all flat boxes; the pitch not in any capture. Three changes: a tall market gateway and a filled plaza; four stall types; vary the roofs, and show the pitch.

Fixes made for round 3 (commits 7362a6f, 157f822): umbrellas as striped cones of gores (`Props.umbrella`); rounded boulders on the tide shelf, darker and denser, no pale stone; anemones in the pools; the trading plaza fountain rings, lawn beds and picnic tables with umbrellas; Dock 9 ground in dark metal, dashed alley lines, a gate of container stacks with a lit sign; the Lighthouse Green park; the market gateway, carts, barrel clusters and tent stalls; a fuller beach (70 spots).

## Round 3 (captures in `kit/captures/tmp/g7/r3/<zone>/`, golden and night)

| Zone | Mine | Critic | Final |
|---|---|---|---|
| Downtown | 7 | 6 (day 6, night 6) | 6 |
| Boardwalk | 7 | 6 (day 7, night 6) | 6 |
| Harbor | 6.5 | 6 (day 6, night 6) | 6 |
| Westside | 6.5 | 5 (day 6, night 5) | 5 |

Critic findings, condensed (items owned by later phases in brackets: cars on the turntables, Phase 9; Leaderboard boards; gulls and pedestrians, Life; the Neon and Cloud proxies):

- Downtown: dark navy slabs read unfinished (the Trading Plaza stage back wall, the City Hall boards [later phase]); the plaza floor is bare; only one awning in the zone; the brick block and a crownless dark glass box break "glass and white"; storefront glass is uniform white at night and signs barely glow. Three changes: content on the dark panels, awnings and signs on every storefront plus banding and planters in the plaza, re-skin the brick block and crown the glass box.
- Boardwalk: one kiosk on a long empty deck; the tide shelf still reads procedural (circles on a disc, crates [the nests, Phase 8]); a puff cloud floats in the palms by Scoops; a blank second Scoops board; grey lamp posts and blown out whites. Three changes: a row of kiosks, an uneven rock outcrop, a cleanup pass.
- Harbor: Dock 9's gate cannot be read from the yard shot (seen edge on), no fence round the oval, no floodlights at night; empty asphalt foregrounds; containers without door ends; the ship's cargo pastel. Three changes: gate, fence and floodlights; dressing on the apron; container doors and strong cargo colors.
- Westside: the market gateway is cut off at the edge of the entry shot and its sign cannot be read; the market plaza paving is plain; the buildings behind the market are flat boxes of one height; the school interior is grey blocks; the night market is flat, with no warm light under the canopies; the marina cliff is bare [the hills, a later phase]. Three changes: a landmark that reads from the entry, fill and pattern the ground, warm night light in the market.

W33 (top down, morning) showed a coral line along the far west sea: a gap between the lowered sea backdrop and the outer tiles. Fixed with `SeaPlane.UnderlapStuds`.

Fixes made for round 4 (commit 6a1b219): plaza paving joints with a coral accent every third line (`PavingGrid`), the stage back wall in white with two coral bands; three white towers in place of the brown block on apartments_c1; sign text on both faces of every stall and Scoops board; five kiosks along the promenade; a yellow fence ring round Dock 9 with a gate gap, and four flood masts with downward spot lights; market paving joints with a coral accent, warm lamps under every stall canopy (tagged Lamp, so they light at night); new shots that face each gate head on (`hb4_gate`, `ws4_gate`). Two critic reads were checked and set aside: the "cloud in the palms" is the Cloud Garden proxy on the horizon, by design; Westside's "no landmark" came from a camera that stood on the gate line.

## Round 4 (captures in `kit/captures/tmp/g7/r4/<zone>/`, golden and night)

| Zone | Mine | Critic | Final |
|---|---|---|---|
| Downtown | 7 | 6 (day 7, night 6) | 6 |
| Boardwalk | 7 | 6 (day 7, night 6) | 6 |
| Harbor | 7 | 6 (day 6, night 6) | 6 |
| Westside | 7 | 6 (day 7, night 6) | 6 |

Critic findings, condensed (later phases in brackets: cars on the turntables, Phase 9; the City Hall boards; gulls, trucks moving and pedestrians, Life):

- Downtown: the three towers behind the plaza are clones in dark glass (the OfficeSquare_01 texture is dark, so the round 4 "white towers" were not white); storefront glass is plain and glows paper white at night with no colored signs; the skyline from the park is thin. Three changes: varied white and glass towers with coral or teal crowns; signs, awnings and clutter on the street fronts; coral and teal neon at night.
- Boardwalk: the kiosks are blank white boxes (the roof color fix of d18dca4 was not yet in the place); the promenade is dim at night with one pool and no string lights; the tide pools are unlit at night; near white railings glare. Three changes: kiosks with stripes, goods and a lit sign; string lights over the promenade, lanterns at the pools; warm cream rails.
- Harbor: containers and the ship's cargo wash out to pastel under golden light; empty aprons and roadsides; cranes and ship dark at night; the alley ends on a blank container with no door detail. Three changes: trucks, bollards and pallets on the aprons; deeper container colors with darker door ends; lights on the cranes and the ship.
- Westside: the coral paving lines read as debug guides; the night market has no warm pools on the paving; the gateway pillars are plain and unlit; the middle aisle is empty; the soccer pitch is in no capture. Three changes: warm light in the market and on the gateway, a center piece in the aisle, the pitch in a shot.
- Three critics named the stepped rings of the lamp pools at night.

Fixes made for round 5 (commit 96f9f58): `towerDress` on apartments_c1 and skyline_a (white corner fins, floor bands, an accent band and a coral or teal crown per tower, a mast on one); promenade kiosks with a roof in the kiosk color, white stripes, goods on the counter and a warm lamp; festoon bulbs between consecutive promenade lanterns (tagged `NeonSign`); cream promenade rails; six lanterns round the tide pools; containers deepened (saturation x1.25, value x0.88) with a door leaf, a seam and four bars; boom lights under both crane booms; five trailers on the quay; market paving accent to `PathEdge`; stall lamps Range 20; two uplights at each gateway tower; a planter with flowers in the market aisle; lamp pools of nine even rings at 0.974 in place of six stepped ones; a new pitch shot.

## Round 5 (captures in `kit/captures/tmp/g7/r5/<zone>/`, golden and night): the last round for G7.4

| Zone | Mine | Critic | Final |
|---|---|---|---|
| Downtown | 7 | 6 (day 7, night 6) | 6, carried |
| Boardwalk | 7 | 7 (day 7, night 7) | 7, passes |
| Harbor | 7 | 6 (day 7, night 6) | 6, carried |
| Westside | 7 | 6 (day 6, night 6) | 6, carried |

My own read: the crowned white towers, the lit festoons and kiosk lamps, the glowing tide pools and the crane boom lights all show; the pitch floodlights are dark at night (they carry no `Lamp`), and the gateway uplights light only the foot of the towers.

Critic findings, condensed (later phases in brackets as before):

- Downtown: flat street fronts (long glass or blank walls, few awnings, no interiors); at night the shop glass and tower windows blow out to near white and nothing reads as neon; the three plaza towers share one silhouette; avenues hold only a bench, a bin and a planter now and then; the dealership front is a long box. Three changes: dress every storefront (awning, sign board, recessed door, an interior card behind the glass); a warmer, varied night window glow with lit signs and colored crown strips; vary two plaza towers in shape and line the avenues with street trees, banners, shelters and signals.
- Boardwalk (passes): the promenade deck is a wide empty field of planks; the kiosks still read as plain boxes from a distance; the pier is sparse past its entrance; the beach props are thin; the tide pool ground is a flat lilac grey by day. Three changes: zone the promenade with planters, benches and inlays; give each kiosk a canopy, a sign and a menu board; booths, life rings and seaside lamps on the pier, beach clutter, less sun bloom.
- Harbor: the brown hill dominates the skyline in one flat color [the hills, a later phase, but noted]; the Dock 9 gate is a plain grey panel with no booth or barrier, its text unlit at night; the ship reads as a slab; ground level is bare (lane, apron); almost nothing glows at night. Three changes: a real port gate (colored panel with lit text, a gatehouse with a lit window, a barrier arm, bollards, hazard paint); restyle the hill and give the ship a hull, a bow and lit bridge windows; a clutter pass of bollards, pallets, tire stacks and warm floodlit yards.
- Westside: thin city fabric, the zone reads as parkland; the pitch is unlit at night and its floodlight pole cuts the Kickoff Park sign; the grey cliff is one flat plane [the hills, a later phase, but noted]; the market grid repeats on a bare plaza; one sphere tree everywhere, flat sails. Three changes: two or three low rise mixed use blocks framing the market and the school and pitch streets; light Kickoff Park and clear its sign; tier the cliff and vary the stalls and paving.
