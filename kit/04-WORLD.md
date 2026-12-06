# 04 · World

The city of Hatch Bay. Every position, size and count is in `Config/World`. `reference/world-map.jpg` is drawn from that module: open it with the Read tool before you build anything and again whenever a top down capture of your world looks wrong.

## 1. Principles

1. **Compact and dense beats big and empty.** The main island crosses in about 40 seconds in the starter car. Every block has something to look at.
2. **Readable from anywhere.** Each district has one tall or bright landmark you can steer by: Bay Tower, the Bay Eye wheel, the lighthouse, the observatory, Arcade Tower, the control tower, the volcano, the cloud island.
3. **Homes at the heart.** The twelve plots ring a park. Everyone's front yard faces everyone else's. The first egg is across the street.
4. **Aspirational sightlines.** Far districts are always visible as silhouettes (skyline proxies), so a new player sees where the game goes.
5. **Roads are for flow.** Wide lanes, gentle corners, no dead ends on the main island, jumps and shortcuts for fun.
6. **Nothing that breaks the rating.** No bars, clubs, casinos, bedrooms or bathrooms anywhere.

## 2. Coordinates and scale

- X is east, Z is south, Y is up. North is negative Z. The Loop's center is the origin.
- Street level is `World.GroundY`. The sea surface is `World.WaterY`.
- A player is about 5 studs tall. A car is about 12 wide and 24 long. A lane is `World.LaneWidth`.
- One building floor is `World.FloorHeight` studs. `Landmarks[i].Floors` times that is the height to the roof line. Zero floors means open ground.
- The world bounds are `World.Bounds`. Outside them is open sea and an invisible wall.
- **Angles are bearings**: degrees clockwise from north, seen from above. Bearing 0 points north (negative Z), 90 points east (positive X), 180 south, 270 west. A point at bearing `b` and distance `r` from a center is `(center.x + r * sin(b), center.z - r * cos(b))`.
  - `FacingDeg` is the bearing something faces or is entered along (a plot faces the park; a gate is entered travelling along its `FacingDeg`).
  - `AngleDeg` of a plot is the bearing of the plot's center from the Loop center.
  - `RotationDeg` of a landmark turns its footprint clockwise seen from above. At 0 the first number of `Size` runs east to west and the second runs north to south. At rotation `r` the first number runs along bearing `90 + r`.
- `Landmarks[i].Y` is the ground height the landmark stands on. A landmark with `FollowsTerrain = true` has no single height: place each of its pieces on the ground under it.
- In `Config/World`, a `Rect` is `{ minX, minZ, maxX, maxZ }` and a `Circle` is `{ x, z, radius }`. A `Position`, a `Center` and an `At` are `{ x, z }`. A road point is `{ x, z }` or `{ x, z, y }`.

## 3. Layout at a glance

| Zone id | Name | Where | Role |
|---|---|---|---|
| `green` | The Green | The park in the middle of the Loop | District 1 habitat: Lily Pond |
| `loop` | Sunset Loop | The square around the park | The twelve home plots, the rivalry arena |
| `downtown` | Downtown | North of the Loop | Every service building, City Hall, district 4 habitat on a roof, Foothill Woods on its west edge |
| `boardwalk` | Boardwalk Beach | South shore | District 2 habitat, the pier, the Bay Eye |
| `harbor` | Harbor Docks | East side | District 3 habitat among containers, cranes, lighthouse |
| `westside` | Westside | West side | Market, school front, park, marina. No habitat |
| `hills` | Uptown Hills | A slope and a plateau, northwest | District 5, behind the first Speed Gate |
| `neon` | Neon Arcade | Island, southwest | District 6: arcades and a night market |
| `skyport` | Skyport | Island, northeast | District 7: runway, terminal, hangars, the Sky Launch |
| `ember` | Ember Isle | Volcano island, southeast | District 8 in the crater |
| `cloud` | Cloud Garden | Floating islands past the runway | District 9 |

Zones are in `World.Zones` as a rectangle or circle with a Y range. The server uses them to know where a player is (district music, access checks, quests). The table above is in reading order. The order that matters to code is the order of the `World.Zones` list.

- Test the zones in list order. The first one that holds the point wins. The list is ordered so that this is right where zones overlap: `green` sits inside `loop`, the foot of the hills overlaps `downtown`, and the east edge of Neon Isle lies inside the `boardwalk` rectangle, so `neon` comes before `boardwalk`.
- A point in no zone (the boulevards between zones, the bridges, open water) keeps the zone the player was in before. A player who has no zone yet is in `loop`.
- A Speed Gate stands on its road before the district's zone begins. The stretch between the gate and the zone edge is open to everyone.

## 4. Terrain and water

**Ground height.** `World.Land` defines the ground. The height at a point is the highest value any entry gives there. If no entry gives a value, the point is sea. Write this as one function, `Build/Ground.heightAt(world, x, z)`, where `world` is the `Config/World` table the caller passes in (`Ground` requires nothing itself, `12-STUDIO-WORKFLOW.md` section 5). It returns the height, or nil for sea. Build the terrain from it. Entries with `Floating = true` are not ground (see Cloud Garden below).

| Shape | Height it gives |
|---|---|
| `rect` | `Y` inside the rectangle, whose corners are rounded by `CornerRadius` |
| `rect` with `SlopeToY` | A straight ramp: `Y` along the side opposite `SlopeLowSide`, `SlopeToY` along `SlopeLowSide`, linear between |
| `circle` | `Y` inside the circle |
| `mound` | `TopY` inside `TopRadius`, then a straight slope down to `Y` at the circle's radius |
| `cone` | A straight flank from `Y` at the circle's radius toward `PeakY` at the center. Inside `CraterRadius` the ground is flat at `CraterY`, so the flank ends in a rim with a cliff down to the crater floor |

**Edges.** `Edge` says how an entry ends:

- `shore`: a skirt slopes from the land into the water, Sand or Rock, so no shore is a cliff. The skirt lies outside the footprint: over `World.ShoreSkirtStuds` it falls from the height at the edge to `World.ShoreSkirtDepthStuds` below `World.WaterY`, and from there the sea bed drops away under the water. Sides named in `SeaWallSides` get a straight sea wall instead.
- `seawall`: a straight wall down into the water with a rail on top.
- `bank`: outside the entry's footprint the height keeps falling, from the height at the nearest point of its edge, by `World.BankSlope` for each stud of distance. The bank ends where it meets other ground, or where it has fallen to `World.SeaFloorY`: from there on the entry gives no value. Banks are Rock with grass on top.
- `heightAt` includes banks and does not include skirts or sea walls: outside a `shore` or `seawall` footprint the entry gives no value. Where a skirt or a bank overlaps other land, the higher ground wins, as everywhere.

**Materials.** Build land with Roblox Terrain: Grass for parks, yards and the hills, Sand for the beach, Rock for the tide spit, the lighthouse rock and banks, Basalt and CrackedLava for Ember Isle, Pavement under paved districts. Roads and buildings are parts and meshes on top.

**Pads.** A building needs level ground. Under every landmark and habitat that stands on the ground, flatten the ground to its `Y` across its footprint plus `World.PadMarginStuds`, then let it meet the land around it with a bank of `World.BankSlope`. Not padded: a landmark with `FollowsTerrain` (the vineyard, the lifeguard towers and the volleyball court on the sloping sand, the Obsidian Arch on the flank); Skyline Garden, which is a roof; and what stands over water or on a deck (the marina jetties, the ferry dock, the Bay Eye on the pier head). The Raccoon Hideout is padded: a level patch of sand under the pier.

**The places that are not flat:**

- **The beach** slopes from street level at its north side down under the water at its south side.
- **The hills.** `hills_slope` is one even ramp that rises from street level along its east side to `hills_plateau.Y` along its west side, where it meets the plateau. Redwood Road zigzags up it. `observatory_knoll` is a mound on the plateau. The plateau and the slope end in banks: steep wooded bluffs on the south side above North Boulevard, cliffs into the sea on the north and west.
- **Ember Isle.** A flat shore ring of Basalt around a cone. Caldera Road winds up the flank on a shelf between basalt walls (section 5) and ends at a notch in the rim. Inside the rim the crater floor holds the habitat, reached on foot down a stair path from the notch. Lava is Neon parts with a slow scrolling glow, never a damage zone: touching lava bounces the player with a puff.
- **Cloud Garden.** Floating entries: a main island and five islets of soft white rounded parts, each with its top at its own `Y`, joined to the main island by short rainbow bridges. The Sky Launch rail arcs over the west edge of the main island and lands on it. An invisible floor net under all of it returns anyone who falls to the Temple Station.

**Water** is Terrain water filling the sea to `World.WaterY` over a sea bed at `World.SeaFloorY`. Water settings are in `05-ART-DIRECTION.md`. Swimming is allowed near shore; `World.Bounds` stops players leaving.

**Check your terrain.** `World.HeightChecks` lists named points with the ground height the rule above gives there. After `BuildTerrain`, raycast straight down onto Terrain at every point: each must be within `World.HeightCheckToleranceStuds` of its `Y`. A unit test checks `Ground.heightAt` against the same list: each within `World.HeightCheckMathToleranceStuds`.

Verify at build time that Terrain can be written from the Edit datamodel through `execute_luau` (`FillBlock`, `FillBall`, `FillWedge`, `WriteVoxels`). If it cannot, build land from large parts with the same materials and the same heights, and log it.

## 5. Roads

All roads are in `World.Roads`.

- A road's `Width` is its paved width. Points are `[x, z]` on flat ground or `[x, z, y]` where the road has a height.
- **Lots and sidewalks.** A landmark's `Size` is its lot, and lots reach to the road decks. The sidewalk belongs to the street and is always built: it runs along the street side of every lot, inside the lot, and the building stands behind it. Plazas and parks are open ground that the sidewalk simply joins.
- **Cross section of a street** (`Kind = "street"`): two lanes of `LaneWidth`, a shoulder of `ShoulderWidth` each side for parked cars, then a curb `CurbHeight` high and a sidewalk `SidewalkWidth` wide outside the road width.
- **Boulevards** (`Kind = "boulevard"`): two lanes of `LaneWidth`, a planted median `MedianWidth` wide with palms, broken at intersections, and a shoulder of `BoulevardShoulderWidth` each side. Curb and sidewalk as on a street.
- **The ring roads** (`Kind = "ring"`, Sunset Loop and Arcade Loop): a street bent into a circle. Two lanes of `LaneWidth`, a shoulder each side that takes what is left of `Width`, then curb and sidewalk on both sides as on a street. No guard rail: homes and shops open onto them. Build from short straight segments (at most `RingSegmentMaxDeg` degrees each) so cars feel a smooth curve.
- **Bridges, Redwood Road, Caldera Road and the landing link** (`Kind = "bridge"`, `"hill"`, `"spiral"`, `"link"`): two lanes of `LaneWidth` in the middle; what is left of `Width` is split into two equal verges that carry the guard rail. No sidewalk.
- **The runway and the taxiway** (`Kind = "runway"`): one flat paved strip `Width` wide with painted lines and edge lights. No curb, no sidewalk, no rail.
- **The Sky Launch rail** (`Kind = "rail"`) is not a road: it is the guided ride of section 8.
- **Bridges** (`Kind = "bridge"`): points have a Y. The deck runs straight between its points: ramps at both ends, a level span between. Guard rails, lamp posts, and round piers into the water or the sand. The deck is drivable at any speed without bumps: no seam higher than `DeckSeamMaxStuds`.
- **Redwood Road** (`Kind = "hill"`): its points lie on the ground of the hills, so it needs no bridge work. The deck follows the points, level across its width: cut the uphill side into the slope and fill the downhill side, to `RoadCutMarginStuds` beyond the deck, with banks no steeper than `BankSlope`. Round each bend with a centerline radius of at least `HillBendRadius` and bank it gently. A guard rail on the downhill side. Where it crosses the plateau it is a plain road.
- **Caldera Road** (`Kind = "spiral"`): starts at radius `StartRadius` on bearing `StartBearingDeg` from its `Center`, and winds `Turns` times toward `EndRadius`, clockwise when `Clockwise` is true. Radius and height both change evenly with the angle turned, from `StartY` to `EndY`. Its line lies on the cone's flank. Build it as a shelf: the deck level across its width, a basalt retaining wall on the uphill side as tall as the cut, and a basalt wall on the downhill side down to the flank, with a guard rail on top. No banks here: the turns of the spiral are too close together for a bank of `BankSlope` to fit between them. It ends at the notch in the rim. `ember_landing` joins it to the bridge.
- **The runway** is drivable. The Sky Launch cradle sits at its east end, behind the cloud gate. The taxiway joins the runway west of the gate, so the only way into the cradle is through the gate.
- **The pier** (`Kind = "pier"`) is drivable planks `Width` wide with railings, on piles. Its points have a Y like a bridge's: it crosses the promenade at street level, ramps up, and runs level above the sand and the water. The space under the raised deck is open and walkable from the beach; the Raccoon Hideout is there. The pier ends at the **pier head**: a square deck on piles, the size of the Bay Eye's lot and at the pier's height, with railings all round. The wheel stands on it, and cars can drive onto it and turn around.
- **Markings**: dashed center line, solid edge lines, stop bars and zebra crossings at every intersection, turn arrows on boulevards. Thin decals are not available, so markings are parts `MarkingThicknessStuds` thick laid on the road, with their top face that much above it and `CanCollide` off. Never set a marking's top face level with the road's: two faces in one plane flicker.
- **Intersections**: flat, with rounded curb corners of radius `CurbCornerRadius`.
- **Furniture**: a street lamp every `BlockLampSpacing` along both sidewalks, a tree every `TreeSpacing` on boulevards and around the Loop, benches, bins, hydrants, bike racks, bus shelters at stations.
- **Fun**: at least `FunShortcutsMin` optional jumps or shortcuts on the main island (a ramp over the harbor rail spur, a boardwalk stair ramp, a park path, a container gap, a parking deck drop, a marina jetty hop). Never on a route a job requires.
- All the keys named in this section are in `Config/World`.
- Roads never enter a habitat. Where a road passes a habitat, the habitat wall stands between.

## 6. Sunset Loop and the plots

- Twelve plots from `World.Plots`: `Center`, `FrontCenter`, `FacingDeg` (toward the park), `Width`, `Depth`. Each plot is an anchor in `Workspace.Plots` with tag `Plot` and attribute `Index`.
- Inside a plot everything is placed by `World.PlotLayout`, a local frame with its origin at `FrontCenter`:

| Key | What stands there |
|---|---|
| `Driveway`, `GarageDoor` | Driveway from the street to the garage. The active car parks here |
| `ShowcaseYard` | The stands, in rows of `ShowcaseStandsPerRow`, `ShowcaseStandSpacing` apart, nearest the street first |
| `Porch` | Incubators in a row, the front door |
| `House` | The home model's footprint for every tier. Taller tiers go up, never out |
| `Backyard` | Patio, pool or garden for higher tiers |
| `FrontGate`, `GateLockButton` | The gate arch with the owner's name and the lock button |
| `Mailbox`, `HomeSign` | Daily reward mailbox; the sign that opens the Home screen |
| `Doormat`, `SpawnPoint`, `PathFromGate` | Arrival point for snatches, player spawn, the garden path |

- A low hedge or picket fence marks each plot's sides and front, open at the gate and driveway. The Gate Lock is a laser fence along the front of the showcase yard only.
- What `BuildPlots` makes once per plot: the anchor, the lawn pad, the hedge or fence, the driveway apron, the gate arch with its posts, the garden path. What the home model carries, so it can change with tier and style: the building, garage, porch, incubators, stands, mailbox, home sign and backyard.
- The four corners of the Loop square hold a playground, the Corner Market with Loop Station, the Splash Park and the Ball Court.
- The sewer grates (`World.SewerGrates`) sit in the ring road where the four avenues meet it, and in the sidewalk at the park's edge. Raccoons use them.
- The Loop is the one place where pets can be carried on foot between plots, so its ring road has wide sidewalks, short hedges players can jump, and the park paths as shortcuts.

## 7. Zones in detail

Each zone lists its mood, what must exist, and its habitat. Sizes and positions of named places are in `World.Landmarks` and `World.Habitats`. "Filler" buildings are exterior only with one door point each.

### The Green (district 1)
- Mood: a friendly city park at the center of everything. Paths, lawn, flower beds, picnic tables, a bandstand.
- **Lily Pond**: a round pond with lily pads and reeds, stepping stones, and a small island with the nest tree. Nests sit on the island and around the shore. Mama Goose patrols the bank.
- The habitat wall is a knee high stone rim with gaps for paths.

### Sunset Loop
- Mood: a cheerful street of homes. Pastel houses, palms, hedges, mailboxes.
- Everything in section 6.

### Downtown
- Mood: bright modern city. Glass and white towers with coral and teal accents, awnings, plazas, planters.
- **Service buildings** (each has a walk in interior, a counter or station tagged `ServicePoint`, and a lit sign): Thread, Tune Shop, PowerHouse Gym, Egg Lab, Bayline Motors, Job Center, Bay Patrol HQ, Paws Shelter, City Hall. See `World.ServicePoints` for which service each gives.
  - **Bayline Motors**: a glass showroom with `World.DealershipTurntables` turntables that display real cars from the catalog. Walking up to a car opens its page.
  - **PowerHouse Gym**: `Sprint.GymBays` treadmills in a row behind the front glass so the street sees who is training.
  - **Egg Lab**: a white lab with a giant egg sign. One counter for upgrades, one hatch to sell eggs.
  - **Tune Shop**: two roll up doors. Drive in to customize.
  - **Thread**: a clothing shop front with mannequins.
  - **Job Center**: the ZipDrop loading dock, the BayCab stand, the job and role board.
  - **City Hall**: steps, columns, a clock tower. Inside: the Rank desk and the Hall of Pets (a gallery wall that shows the Index). On the lawn: the leaderboards.
- **Trading Plaza**: an open square with trade kiosks, a fountain and a small stage. Guardian Rampage happens here.
- **Bay Tower**: the tallest building. A lift at the lobby takes VIP players to the rooftop lounge.
- **Skyline Garden** (district 4): the roof of Skyline Garden Tower at the habitat's `Y`. The habitat circle sits in the middle of the roof with a walkway around it. Reach it by switchback ramps set into the tower's east face and by a lift pad at the door, both inside the tower's lot. Planter boxes, a pergola, a water tank, pigeon lofts. Big Tom the alley cat prowls. The roof has a parapet; falling off puts the player back on the street unharmed, without their eggs.
- **Foothill Woods**: oak woods on the flat ground west of West Avenue, with a picnic clearing and a footpath. Redwood Road runs along its west side to the Hills gate. Its trees hide the foot of the hills from the city.
- Filler: Harborview Apartments, Bay Museum.

### Boardwalk Beach (district 2)
- Mood: holiday. Sand, striped umbrellas, a wooden promenade with kiosks, the pier.
- **Tide Pools**: a rock shelf at the west end with shallow pools, shells, driftwood and a wrecked rowboat. Boss Crab scuttles sideways.
- **Bay Pier and the Bay Eye**: a slow ferris wheel players can ride, standing on the pier head (section 5). The pier deck is raised on piles, and the Raccoon Hideout is on the sand under it, between the piles, reached on foot from the beach: crates, a lantern, stolen trinkets, the stash cage.
- Lifeguard towers, a volleyball court, beach parking.

### Harbor Docks (district 3)
- Mood: working port. Stacks of containers in strong colors, cranes, forklifts, gulls.
- **Dock 9**: a container maze two high with open tops, pallets, nets and buoys. Captain Walrus waddles between rows.
- Gantry cranes on the quay, warehouses, the fuel depot, the diner (a diner, never a bar), the ferry terminal, the lighthouse on its rock with a turning beam at night, North Shore Park.

### Westside
- Mood: everyday city. Lower buildings, a market, a school front, a soccer pitch, the marina.
- No habitat. It gives the city weight and gives deliveries and fares somewhere to go.
- Redwood Road leaves North Boulevard at the top of Marina Road and runs north to the Hills gate.

### Uptown Hills (district 5)
- Mood: quiet and green. Redwoods, villas with terracotta roofs, vineyards, long views over the bay.
- **The climb.** Past the gate, Redwood Road turns onto the slope, climbs north west to a hairpin, then south west to the plateau rim. Every part of the slope that is not road or vineyard is wooded: oaks at the foot, redwoods higher up.
- **Terrace Vineyard**: rows of vines on low stone terraces that step up the slope between the two legs of the road. It can be seen from North Boulevard.
- **Bay Lookout**: on the rim where the road reaches the top, outside the bend. A railing, a coin telescope, a bench, the whole city below. Lookout Station is beside it.
- **Hillside Villas**: two rows of villas with terracotta roofs beside the road on the plateau.
- **Hilltop Observatory**: a white dome on the knoll. Cars stop on the road below; a stair path climbs the knoll.
- **Redwood Grove**: giant trunks, ferns, a fallen log bridge over a creek. Old Grizzly and a second bear. The road ends at its entrance.
- The rest of the plateau is redwood forest and meadow.

### Neon Arcade (district 6)
- Mood: an arcade and night market island. Always a little darker than the rest of the city so its lights read, even at noon: tall facades, covered alleys, glowing signs.
- **Glow Alley**: narrow lanes with vending machines, arcade cabinets and hanging lanterns. The Lucky Cat Mech stomps the alleys.
- Arcade Tower with a giant animated sign, Pixel Plaza with light up floor tiles, the Night Market food stalls, Claw Palace, Bay Cinema.
- Never a club, a bar or a casino. No slot machines. Arcade cabinets are props.

### Skyport (district 7)
- Mood: bright aviation field. White and orange, wind socks, painted taxi lines.
- **Hangar Nest**: two open hangars and the yard between them, a parked biplane, crates, catwalks. Storm Eagle and a second eagle swoop low.
- The terminal, the control tower, the runway and the Sky Launch. Terminal Road ends at the taxiway, which turns north to the runway.

### Ember Isle (district 8)
- Mood: dramatic but friendly. Black rock, orange glow, warm light, steam vents.
- **The Caldera**: the crater floor inside the rim cliff, with lava pools, basalt columns and ember vents. Magma Rex and two more. Players park at the notch and walk down. Caldera Road is a shelf between basalt walls (section 5).
- Ember Village on the shore ring beside the bridge landing, with Village Station. The obsidian arch spans Caldera Road on its first turn.

### Cloud Garden (district 9)
- Mood: calm and bright above the weather. White cloud ground, gold trim, star trees, crystal arches, soft chimes.
- **Star Nursery**: a cloud meadow with nests among star trees. The Sky Whale and two calves drift low over it.
- Sky Temple at the north edge, the Cloud Slide where the rail lands, Temple Station between them.
- The five islets are quiet places to stand: a crystal arch, a bench, a view. No nests.

## 8. Gates, stations, service points

- **Speed Gates** (`World.Gates`): an arch `Width` studs wide across `Road` at `Position`, entered along `FacingDeg`, with a scanner bar, a big sign showing the needed top speed and Rank, and a barrier. Each client shows the barrier down for itself only when its player has the district unlocked. The server enforces access by zone (`03-GAME-DESIGN.md` section 13). The Cloud Garden gate is the entrance to the Sky Launch cradle on the runway, not an arch over the whole runway: low fences run from its posts around the cradle, so the gate is the cradle's only opening. Its zone is in the sky, so there the server's lock is the cradle: it launches only players who have Cloud Garden unlocked and sets anyone else back in front of the gate. A launch starts only when a player comes into the cradle on the ground, through the gate. The Cloud Slide never ends in the cradle: it sets the returning player down on the runway at `World.SkyReturn`, facing its `FacingDeg`, so nobody is launched twice.
- **Stations** (`World.Stations`): one for every zone except The Green, a small canopy with a map board. A station's height is its `Y`, or street level when it has none. Fast Travel pass holders travel between unlocked stations. Everyone respawns at the last station they passed in a far district.
- **Race starts**: at the first point of each route in `Config/Races`, a start arch on the right side of the road. A route may start outside its own district: Bridge Blitz starts on Shoreline Drive and runs through the Skyport gate. No route passes the gate of a district other than its own.
- **Door points**: every landmark and filler building has at least one tagged `DoorPoint` on its street side. The city needs at least `Jobs.delivery.MinDoorPoints`.
- **Taxi stands**: `Jobs.taxi.Stands` stands, tagged `TaxiStand`, spread over the main island.
- **Stray spots**: at least `Jobs.rescue.MinStraySpots` tagged `StraySpot` with attribute `Challenge` (roof, tree, boat, fence, skittish).

## 9. Skyline proxies

`World.Proxies`: for each listed landmark or land mass, a second model with at most `MaxParts` parts, simple shapes in the landmark's main colors, placed at the same spot, with `ModelStreamingMode = Persistent` so every client always has it. Proxies have no collisions.

- **A proxy for a landmark or for Cloud Garden**, which are models: when the real model streams in, the client hides the proxy, and shows it again when the model streams out.
- **A proxy for ground built from Terrain** (`hills_plateau`, `ember_cone`): Terrain has no instance to watch, so this proxy is never hidden. Build it at least `World.ProxyInsetStuds` inside the finished ground in every direction, so the real ground always covers it once it has streamed in. Finished ground means after everything is cut into it: the shelf of Caldera Road, the notch, the stair path, the crater, the ledge of Redwood Road. So the volcano proxy is hollow like the volcano: inside `CraterRadius` its top stays at least that far below the crater floor, and it has a gap where the notch is.

## 10. Life

- **Traffic**: client side cars on fixed lane paths derived from `World.Roads` on the main island and bridges. They keep right, stop at stop bars, brake for players and other traffic, never enter the Loop ring road. Count scales with the graphics quality level.
- **Pedestrians**: client side walkers on sidewalk loops in Downtown, Westside, the Boardwalk and Neon Arcade. They wave when honked at and step aside for players.
- **Ambient**: gulls over the harbor and beach, pigeons Downtown that scatter when driven at, boats moving slowly in the bay, a blimp, the lighthouse beam, the Bay Eye turning, flags and wind socks moving with `Workspace.GlobalWind`.
- **Residents** on free plots (`03-GAME-DESIGN.md` section 12).

## 11. Workspace layout and tags

```
Workspace
  World/                         static, generated by src/server/Build, saved in the place
    <ZoneId>/Roads, Buildings, Props, Nature, Habitat, Landmarks/<landmarkId>
    Proxies/
  Plots/Plot01 .. Plot12         the anchor and the fixed plot dressing; homes are placed at runtime
  Runtime/                       created by the server each session
    Vehicles, Eggs, Guardians, Residents, Events, Homes
```

- Every landmark model is named by its `Id` and carries attribute `LandmarkId`.
- Static building and prop models set `ModelStreamingMode = Atomic`. Verify at build time whether `Model.LevelOfDetail = SLIM` works for them in this place; use it if it does, otherwise `StreamingMesh`.
- Tags (CollectionService) used by game code. Generators must add them; code finds things only by tag and attribute, never by path:

| Tag | On | Attributes |
|---|---|---|
| `Habitat` | The habitat root part | `District` |
| `Nest` | Each nest | `District`, `Index` |
| `GuardianPost` | Idle post for a guardian | `District`, `Index` |
| `VehicleBlocker` | Invisible habitat barrier | none |
| `Plot` | Plot anchor | `Index` |
| `ServicePoint` | Counter or station | `Service` |
| `Station` | Fast travel canopy | `Zone` |
| `SpeedGate` | Gate arch | `District` |
| `RaceStart`, `RaceCheckpoint` | Start arch, ring | `Route`, `Index` |
| `DoorPoint`, `TaxiStand`, `StraySpot` | Job points | `Zone`, `Challenge` for strays |
| `SewerGrate` | Grate | `Index` |
| `TreadmillBay` | Each treadmill | `Index` |
| `Lamp`, `LitWindow`, `NeonSign` | Things that switch on at night | none |
| `SkyLaunch`, `CloudSlide` | Launch cradles | none |

## 12. Generators

The world is built by ModuleScripts in `src/server/Build`, run in the Edit datamodel through the loader in `12-STUDIO-WORKFLOW.md` section 5. Each is idempotent: it clears its own folder under `Workspace.World` and rebuilds from `Config/World`. Suggested split:

- `Ground` (the height rule of section 4, shared by every generator that places things on land), `BuildTerrain`, `BuildRoads`, `BuildPlots`, `BuildHabitats`, `BuildLandmarks` (one function per landmark kind or id), `BuildFiller`, `BuildProps`, `BuildNature`, `BuildGates`, `BuildStations`, `BuildProxies`, `BuildLighting`, and `BuildAll`.
- `BuildAll` is a list, not one long call: `Build/BuildAll.luau` returns the ordered steps, each a generator and, where a generator is split, the zone or block it builds. The asset builders below come first in the list, then the world generators, so one run of `BuildAll` rebuilds the libraries and the world. To "run `BuildAll`", run every step in order, one `execute_luau` call each through the loader, and add up the counts each returns into one table by zone. Every call stays inside the limits of `12-STUDIO-WORKFLOW.md` section 5.
- Asset builders write to `ReplicatedStorage.Assets` and `ServerStorage.Assets`: `BuildPetLibrary`, `BuildVehicleLibrary`, `BuildHomeLibrary`, `BuildGuardianLibrary`, `BuildPropLibrary`.
- A generator never guesses a position. If something has no entry in `Config/World`, add one there first.

## 13. Budgets

Part, instance and frame targets for the world are in `11-ARCHITECTURE.md` section 12. A `BuildAll` run gives the counts per zone so they can be checked at every gate.
