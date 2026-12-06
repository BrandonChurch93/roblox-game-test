# 05 · Art direction

## 1. The look in one line

**A golden hour toy city.** Low poly, flat color, chunky and friendly, lit warm, with clean UI on top. It should read as one hand made set, never as a baseplate with free models dropped on it.

- Style anchor: the Synty low poly look. Flat colors, simple strong shapes, no photo textures, no noisy materials.
- Light anchor: late afternoon by default. Long soft shadows, warm sun, cool shade, a bright readable night.
- Polish anchor: the best looking games on the platform right now. In Phase 0 you collect their public thumbnails as a calibration set (`12-STUDIO-WORKFLOW.md`). Your captures must hold up next to them.

## 2. Asset ladder (try in this order for every need)

1. **The official Synty packs published by the Roblox account.** Free, endorsed, script free, licensed for any Roblox game.
   - Synty City Pack `6933556508`: modular buildings, shop fronts, road pieces, a park set, prop vehicles.
   - Synty Nature Pack `6933438443`: trees, plants, bushes, flowers, logs, rocks.
   - Insert with `insert_asset` into a quarantine folder, sanitize, then sort into the asset library (`12-STUDIO-WORKFLOW.md`). Use them for filler buildings, shop fronts, nature, street dressing and all NPC traffic and parked cars.
2. **Parts built in code**, in the same flat style and palette. This is the baseline for everything the packs lack and for everything that must be recolored or resized by data: roads, terrain dressing, service buildings and signs, homes, player vehicles, pets, eggs, guardians, props, the whole UI.
3. **Generated meshes** (`generate_mesh`) only for hero pieces where a sculpted shape clearly beats parts, and only under the trial rule in section 9.
4. **Other Creator Store models**: only if the three steps above cannot do it, only endorsed assets from the Roblox account, always sanitized. Never a re-upload, never anything with "Synty" in the name from another publisher.

Never mix in the semi realistic PBR packs (City Road Pack, Modern City kit, Duvall Drive). They clash with this look.

## 3. Shape and material rules

- **Shapes**: big readable masses first, then two or three accents. Rounded where a hand would touch: use cylinders, balls and `SpecialMesh` ellipsoids, bevel big edges with wedges. No single flat gray boxes.
- **Scale**: slightly oversized props. Doors 8 high, lamp posts 22 high, benches 7 long. Things read at phone size.
- **Materials**: `SmoothPlastic` for almost everything. `Glass` for windows and car glass. `Neon` for lights and signs, used sparingly. `Wood` only for boardwalk planks and the pier. Terrain materials for ground. Nothing else without a logged reason.
- **Color**: every color comes from a palette: the district palette (`Districts[id].Palette`), the world neutrals below, the paint list for cars, or the pet's own colors. No default medium stone gray. No pure black, no pure white.

World neutrals (use for all roads and shared surfaces; create them once in a `Config/WorldPalette` module and read them from there):

| Use | Hex |
|---|---|
| Asphalt | `#3D4452` |
| Lane paint | `#F4F1E6` |
| Sidewalk | `#D9D4C7` |
| Curb | `#BEB8A9` |
| Concrete | `#C9CCD3` |
| Building white | `#F5F1E8` |
| Building shadow tone | `#8D93A3` |
| Window glass day | `#9FD8F2` |
| Window glass lit | `#FFE2A0` |
| Wood | `#B98557` |
| Metal dark | `#4A5160` |
| Foliage | `#5DBB63`, `#3F9E5A`, `#8FD46B` |
| Palm trunk | `#B08A5E` |
| Sand | `#F3E2B3` |
| Rock | `#8F97A3` |

## 4. Light, sky and water

Create `Config/Lighting` with these starting values, tune them by capture, and treat that module as the truth afterwards.

- `Lighting.LightingStyle = Realistic` and `Lighting.PrioritizeLightingQuality = true`. Brandon sets both before the build (`16-KICKOFF.md`). Probe P6 records whether a script can set them. If it can, `BuildLighting` sets them and reads them back. If it cannot, `BuildLighting` leaves them alone, and a value that reads back wrong goes to `kit/FOR-BRANDON.md` section 2.
- `GlobalShadows = true`, `ShadowSoftness = 0.3`, `EnvironmentDiffuseScale = 1`, `EnvironmentSpecularScale = 1`, `GeographicLatitude = 28`.

| Key frame | ClockTime | Brightness | OutdoorAmbient | ColorShift_Top | Atmosphere Color / Decay | Density, Haze, Glare |
|---|---|---|---|---|---|---|
| Morning | 8 | 2.4 | `#93A6C4` | `#FFF1DC` | `#CFE6FF` / `#FFE7C4` | 0.26, 1.0, 0.2 |
| Golden hour | 17 | 2.8 | `#9A9CBF` | `#FFD9A8` | `#FFD9B0` / `#FF9E6B` | 0.30, 1.6, 0.6 |
| Dusk | 18.6 | 1.9 | `#7C7FB8` | `#FF9E8A` | `#C48FB0` / `#5A3F7A` | 0.34, 1.4, 0.3 |
| Night | 0 | 1.5 | `#5E6EA8` | `#AFC4FF` | `#2B3A67` / `#10163A` | 0.36, 0.8, 0 |

- The day cycle (`10-LIVE-OPS.md`) blends between these. The game spends most of the day between ClockTime 9 and 18 looking like the first two rows.
- **Night is blue and bright, never black.** A player must be able to read the road, a guardian and a nest at night on a phone. Lit windows, lamps and signs make night the prettiest time.
- Post effects: `BloomEffect` (Intensity 0.25, Size 24, Threshold 1.6 by day; 0.45, 28, 1.1 at night), `ColorCorrectionEffect` (Contrast 0.08, Saturation 0.18, TintColor `#FFF4E8` by day; Saturation 0.1, TintColor `#DCE6FF` at night), `SunRaysEffect` (Intensity 0.06, Spread 0.6). `DepthOfFieldEffect` only in photo mode and behind the hatch reveal. No `BlurEffect` except behind full screen menus on PC.
- Sky: the default `Sky` with `SunAngularSize = 14`, `MoonAngularSize = 9`, `StarCount = 2200`. `Clouds` under Terrain: Cover 0.55, Density 0.6.
- Local lights: `Shadows = false` on all of them. Street lamps are a Neon bulb plus one `PointLight` of Range 28. Light count is budgeted (`11-ARCHITECTURE.md`). Windows are Neon or lit Glass parts, never lights.
- Water: `WaterColor #2FC4D6`, `WaterTransparency 0.55`, `WaterReflectance 0.25`, `WaterWaveSize 0.12`, `WaterWaveSpeed 8`.
- Per zone grading: Neon Arcade pushes Saturation up 0.08 and adds a violet tint while the player is inside it. Ember Isle adds a warm tint. Cloud Garden raises Brightness 0.3 and Bloom. Blend over one second on zone change, on the client.
- Weather looks are in `10-LIVE-OPS.md`.

## 5. Buildings and street dressing

- **Filler buildings** come from the Synty City Pack modules, assembled into at least 14 distinct buildings (low rise shops, mid rise apartments, offices). Vary height, roof clutter and awning color by block. Recolor only by choosing among the pack's own variants; do not tint atlas textures.
- **Service buildings and landmarks** are code built so they are unique and readable: one strong silhouette, the district's Primary and Accent colors, a big 3D sign with the name (a `SurfaceGui` with `BuilderSans` ExtraBold on a sign board, lit at night), and an icon object on the roof or facade:
  - Egg Lab: a giant speckled egg. PowerHouse Gym: a dumbbell. Bayline Motors: a car on a tilted turntable. Tune Shop: a wrench and spray can. Thread: a hanger. Job Center: a parcel and a taxi light. Bay Patrol HQ: a shield with a paw. Paws Shelter: a paw and a heart. City Hall: the clock tower. Trading Plaza: two arrows in a ring.
- **Interiors** of service buildings: one bright room, a counter, three or four props that say what it is, a floor in the district Secondary color, a ceiling with strip lights. Glass fronts so the inside reads from the street.
- **Night**: 35 to 50 percent of filler windows light up at dusk with warm glass, chosen at random per building and stable for the night. Signs glow. Lamps switch on. All of these carry the tags in `04-WORLD.md` and are switched by the client.
- **Street dressing** density target: within any 100 by 100 stud street view there are at least 12 props (lamps, trees, benches, bins, planters, signs, parked cars, awnings).

## 6. Homes

One design language across ten tiers: coastal modern. White and pastel walls, warm wood, big windows, flat or low pitched roofs, plants.

- Tier names and style notes are in `Homes.Tiers[i].Style`. The tier must be obvious from the street: each tier is taller, wider within the footprint, or richer in detail than the one before, and tiers 7 to 10 add light features (pool glow, roof lights, gold trim, a fountain).
- Every tier has the same anchors (`World.PlotLayout`): a garage door on the driveway side, the porch with incubator pads, the front door, the path, the home sign.
- **Interior**: walk in, no loading. A pet lounge with one soft pad per interior slot arranged in rows, a living room corner, the trophy wall. Ceiling at least 14 high so the camera does not clip. Decor themes swap furniture meshes and accent colors only.
- **Showcase stand**: a round plinth 5 across with a soft spotlight cone, a rarity colored ring light, and a small plate that shows income. Empty stands show a faint paw outline.
- **Incubator**: a glass dome on a white base with a warm lamp. The egg wobbles more as it nears hatching. A ring shows progress.
- **Gate Lock**: when on, four thin teal Neon beams run between posts along the yard front, with a soft hum and a shield icon. When recharging, the posts show a filling ring.
- **Exterior paint**: 12 wall colors and 6 trim colors chosen to always look good together. Define them in `Config/HomePalette`.
- Residents' homes use the same models with fixed palettes per resident.

## 7. Eggs

- Shape: a `SpecialMesh` ellipsoid, 2.2 wide and 2.9 tall, sitting in a nest of twigs (Synty or parts).
- Day egg: the district Primary color with Secondary speckles (small flattened balls on the surface).
- Night egg: the same in a deeper tone with a soft glow and slow sparkle.
- Golden egg: gold with a rotating light beam visible from 300 studs and a chime loop.
- Meteor egg: dark rock with glowing cracks in the district Accent color and a smoke trail while it falls.
- Premium eggs: Royal (purple and gold with a crown band), Festival (confetti stripes), Guardian (steel with a paw crest).
- Carried eggs stack in the arms. Trunk eggs show through a rear window or on a roof rack.

## 8. Pets: the Toybox style

All pets share one style so every one of them looks like part of one family.

- **Proportions**: head 55 to 60 percent of total height. Body a short ellipsoid. Legs are stubs. Total height 3 studs at Regular size (`Finishes.Sizes[i].Scale` for Big and Huge).
- **Face**: two large dark eyes (flattened balls, `Theme.Color.Shade`) each with one small light highlight, set wide and low on the face. A tiny nose or beak. No mouth lines except a small smile on blobs. Eyes blink every 3 to 6 seconds.
- **Color**: `Body`, `Accent`, `Belly` from `Config/Pets`. Body for the main mass, Belly for the tummy and muzzle, Accent for ears tips, tail tips, markings and extras.
- **Rigs** (`Pets.Rigs`): each rig is a builder function that returns a Model with a `Root` part and named parts:

| Rig | Build |
|---|---|
| `quad` | Four stub legs, body, head, optional ears and tail |
| `bird` | Two feet, egg shaped body, small wings at the sides, beak |
| `fish` | A floating teardrop body with fins and a tail, bobbing in the air |
| `crab` | Wide flat body, six tiny legs, two claws, eye stalks |
| `blob` | A round body with tiny feet or arms (frogs, octopi, starfish) |
| `shell` | A domed shell with head and feet poking out |
| `drake` | A quad with a longer neck and tail, wings on the back |
| `hover` | A small body that floats, with wings or tentacles (bats, moths, jellies, sprites) |

- **Features**: `Ears` and `Tail` take the values in `Pets.EarKinds` and `Pets.TailKinds`. `Extras` are small add ons from `Pets.ExtraKinds`. Every extra in that list must have a builder; an unknown extra is a build error, never ignored. Keep each extra simple and iconic: a crown is a gold ring with five points, glasses are two rings and a bridge, a lantern is a small glowing cube on a stalk.
- **Effects** (`Vfx`): a looping particle or light from `Pets.VfxKinds`, subtle at Common, obvious at Legendary and above. Rarity also adds: Epic a soft ground ring, Legendary a ring and rising sparkles, Mythic a ring, sparkles and a slow light pulse, Secret all of that with a rainbow rim.
- **Finishes**: Gold replaces all three colors with gold tones and adds Reflectance 0.25. Diamond uses pale blue Glass like tones with sparkle. Rainbow cycles hue on the client and leaves a short rainbow trail.
- **Motion** (procedural, on the client): idle bob and breathe, blink, a happy hop when its owner comes near, a head turn toward players, a sleep pose at night for day pets. Followers trail the player with spring motion and hop over curbs. Hover and fish rigs float with a sine drift.
- **Part budget**: 14 to 28 parts per pet, up to 40 for Mythic and Secret. No unions needed. Pets on plots are built on the client from `ReplicatedStorage.Assets.Pets` templates.
- **Prompt** in `Config/Pets` is a one line description for you: it says what the pet should read as. Use it when you design the pet and when you judge its capture.
- **Contact sheets**: after building a district's pets, place all of them on a neutral stage in rows, capture, and judge each against section 5 of `13-QUALITY-BAR.md`. Every pet must be recognizable from its name at phone size.

## 9. Guardians and generated meshes

Guardians are the stars of each district: about three times player height, funny, never scary.

| Guardian | Read | Signature motion |
|---|---|---|
| Mama Goose | A huge white goose with an orange beak and a ribbon | Neck stretched forward, wings out, angry honk, waddle run |
| Boss Crab | A wide red crab with one giant claw and sunglasses | Sideways scuttle, claw snaps |
| Captain Walrus | A round walrus in a captain cap | Belly bounce hop, tusk nod |
| Big Tom | A scruffy orange alley cat the size of a van | Low stalk, pounce |
| Old Grizzly | A sleepy bear with a ranger hat | Lumber, stand up roar that is more of a yawn |
| Lucky Cat Mech | A gold waving cat robot on stubby legs | Stomp, arm wave that swats |
| Storm Eagle | A stocky eagle with goggles | Low glide, wing flap gusts |
| Magma Rex | A small armed rock dinosaur with glowing cracks | Stompy run, head butt |
| Sky Whale | A gentle floating whale with cloud fins | Slow swim through the air, tail sweep |

- Build each guardian in code first, in the Toybox style at large scale, 60 to 140 parts, with a procedural animation set: idle, alert, run, lunge windup, bonk, celebrate.
- **Generated mesh trial.** `generate_mesh` may replace a code built guardian, a Legendary or better pet, or a hero prop only if all of these hold:
  1. The result is a real asset: after generation the MeshPart's mesh content is an `rbxassetid` and still loads after `save_place` and a fresh playtest. If you cannot confirm that, do not use it.
  2. It matches the flat, chunky look. Prompt for "low poly, flat colors, chunky toy proportions, no texture detail", set the triangle limit to 4,000 for pets and 8,000 for guardians, and remove or flatten any baked texture that fights the palette.
  3. In a side by side capture a critic subagent that does not know which is which picks the generated one as better and as matching the set.
  - Run the trial on Mama Goose and one Legendary pet first. If it fails, stay with code built for everything and do not spend more time on it. If it passes, apply it to guardians first, then Mythic and Secret pets. Never mix techniques inside one rarity of one district.
- `generate_procedural_model` and `generate_material` may be used for props and a few stylized surfaces if the result matches the look. They have daily limits; never depend on them.

## 10. Vehicles

- **Player cars are code built** so they can be painted and tuned by data. Style: toy cars. Big wheels, short overhangs, a tall cabin, rounded corners, clear silhouettes by class.
- Construction: a lower body with fender flares, a cabin of tinted `Glass` with body colored pillars and roof, bumpers, Neon headlights and taillights, a grille, mirrors, wheels (a dark tire cylinder and a rim disc), an exhaust. If CSG through `GeometryService` works from the Edit datamodel and its results persist after save, use it to cut wheel arches and round the body; if not, layer parts. Log which.
- One paintable group named `Paint` (takes the color and finish), one `Glass` group, one `Trim` group, four `Wheel` models with a `Rim` part, `Headlights`, `Taillights`, `Underglow` attachment, `Exhaust` attachment, seats.
- Proportions by body style (studs; length, width, height to roof, wheel diameter):

| Body | L x W x H, wheel | Notes |
|---|---|---|
| micro | 15 x 9 x 8, 3.6 | Tall bubble cabin, tiny hood |
| kart | 12 x 9 x 5, 3.2 | Open seat, roll hoop |
| compact | 18 x 10 x 8, 3.8 | Rounded two box |
| minitruck | 18 x 10 x 9, 3.8 | Cab forward, open bed |
| buggy | 17 x 11 x 7, 4.6 | Exposed frame, big tires |
| van | 22 x 11 x 12, 4.0 | Box with sliding door lines |
| hatch | 19 x 10.5 x 8, 4.0 | Sloped rear glass |
| sedan | 22 x 11 x 8, 4.0 | Three box |
| wagon | 23 x 11 x 8.5, 4.0 | Long roof, roof rails |
| pickup | 24 x 11.5 x 9.5, 4.6 | Bed with rails |
| suv | 22 x 12 x 10.5, 4.8 | Upright, roof rack |
| coupe | 21 x 11 x 7, 4.2 | Long hood, short cabin |
| muscle | 23 x 12 x 7, 4.6 | Hood scoop, wide rear |
| roadster | 19 x 11 x 5.5, 4.2 | Open top, low screen |
| sport | 21 x 12 x 6.5, 4.4 | Wedge nose, small wing |
| tuner | 20 x 11.5 x 6.5, 4.2 | Big wing, side skirts |
| super | 22 x 13 x 5.8, 4.6 | Mid cabin, side intakes |
| track | 21 x 13 x 5.2, 4.6 | Splitter, tall wing, roll cage |
| hyper | 23 x 13.5 x 5.5, 4.8 | Teardrop cabin, light bar tail |
| hotrod | 19 x 11 x 6.5, 5.0 rear | Exposed engine, big rear wheels |
| convertible | 22 x 11.5 x 6, 4.2 | Open four seater |

- Cars of the same body differ by details listed per car in a `Config/VehicleLooks` module you create (grille shape, light shape, stripe, wing, default paint). No two cars in the catalog may look the same from the side.
- **Paint finishes**: Gloss (SmoothPlastic, Reflectance 0.12), Matte (0), Metallic (Metal like tone, Reflectance 0.25), Pearl (two tone shift by view using a subtle gradient across parts), Chrome (Reflectance 0.6, light tone), Neon (Neon material trim lines over a dark body).
- **Lights**: headlights and taillights are Neon; real `SpotLight`s only on the local player's car at night.
- **Feedback**: suspension squash on landing, body roll in turns (visual only), exhaust puffs, tire smoke on handbrake, speed lines and a small field of view kick on nitro, a dust trail off road.
- **Role cars** carry their role color and a roof sign (taxi light, parcel box, paw, light bar, flag, number roundel).
- **Traffic and parked cars** use the Synty prop vehicles as they are.
- **Contact sheet**: every car in `Config/Vehicles`, three quarter view, on a neutral stage, judged against `13-QUALITY-BAR.md`.

## 11. People and creatures of the city

- **Residents**: R15 rigs built from simple colored parts with friendly faces, each with a fixed outfit color and a hat or hair shape. A "Resident" tag. They never look like real player avatars.
- **Pedestrians**: the same kit in smaller variety, low detail, client side.
- **Raccoons**: quad rig at twice pet size with a mask, a striped tail and a tiny sack. Sneaky tiptoe walk, panicked run when chased.
- **Strays** for Paws Rescue: plain Toybox dogs and cats in six coat colors with a red collar.
- **The Stork Express**: a white blimp shaped like a stork with a basket, drops crates on striped parachutes.

## 12. Effects library

Build each once in `ReplicatedStorage.Assets.Vfx` and play through one `Vfx` module. All use simple shapes (`ParticleEmitter` with default or Roblox built in textures, beams, tweened parts). No uploaded images.

- Coin burst and coin stream to the HUD, cash tick over stands.
- Hatch: wobble, cracks of light, burst by rarity (size, color, count and sound scale with rarity), confetti for Legendary and above, a sky beam for Mythic and Secret that the whole server sees.
- Bonk stars and a squash flop. Guardian alert mark. Lunge ground flash.
- Aura loops for each aura. Finish effects. Rarity rings.
- Nitro flame by trail type, tire smoke, landing dust, underglow.
- Gate Lock beams, snatch progress ring, alarm strobes.
- Speed Gate scan and unlock celebration: the barrier drops, lights sweep green, fireworks in the district color.
- Weather: rain streaks and splashes, lightning flash with a delayed rumble, heat shimmer, fog bank, aurora ribbons (beams with slow hue drift).
- Events: crate parachutes and smoke markers, meteor streaks and landing rings, raccoon dust clouds, rampage ground shakes (camera only, gentle).
- UI linked: level up ring, quest complete stamp, purchase sparkle.
- Reduce Motion setting cuts camera shake, kicks and big screen flashes.

## 13. Sound

- Music: two tracks per mood from `Config/Audio.Tracks` (`music_day_*`, `music_calm_*`, `music_night_*`, `music_shop_*`, `music_event`). Day tracks on the main island by day, night tracks at night, calm tracks in homes and Cloud Garden, shop tracks inside service buildings and menus, the event track during city events. Cross fade over 2 seconds. Music sits low: volume 0.35 under effects.
- Every interaction has a sound. Minimum set: UI click, open, close, tab, error, purchase, coin, grab, stash, hatch reveal by rarity tier, level up, quest complete, bonk, alarm, gate lock on and off, engine loop pitched by speed, nitro, skid, horn by type, door, footsteps by surface, treadmill loop, each guardian's call, raccoon chitter, ambient beds per zone (city, birds, waves, harbor, wind, arcade, airport, lava), weather.
- `Config/Audio` lists confirmed starting ids and a `SearchNeeded` list. For every sound: verify it loads and plays in a playtest before depending on it; find the missing ones with `search_asset` or the Creator Store audio search, preferring the two licensed publishers named in `12-STUDIO-WORKFLOW.md`; write each final id into `Config/Audio.Tracks` and set `Verified = true` when all are checked.
- Mix: spatial for world sounds with sensible roll off, 2D for UI. Duck music 30 percent during a hatch reveal and event stingers. Master, music and effects sliders in Settings.
- Never use audio that is not from the Creator Store's licensed library.

## 14. Listing art (staged at the end)

The game cannot write image files, so listing art is delivered as staged shots that Brandon exports with one click each.

- Build a Studio only command `stageShot(name)` on the test bus, and a "Listing shots" group in the admin panel that calls it. It sets the time of day, places the pets, cars and characters the shot needs, hides the HUD, nameplates and prompts, and puts the camera in place. `stageShot("list")` returns the names. `stageShot("clear")` puts everything back.
- Stage each shot, capture it, and judge it against `13-QUALITY-BAR.md` section 4. A listing shot aims for 8 or more. It gets the rounds `13-QUALITY-BAR.md` section 12 allows; a shot still under 8 after them keeps its score in `marketing/SHOTS.md` and is named in `kit/FOR-BRANDON.md` section 7 so Brandon can pick around it.
- Write `marketing/SHOTS.md`: one row per shot with its name, whether it is an icon or a thumbnail, what it shows, your verdict and score. If probe P7 showed captures can be kept as files, save them in `marketing/` too.
- Three square icon shots: a Legendary pet close up in front of the Bay Eye at golden hour; a supercar jumping the pier ramp with pets in the back; a Golden egg with Mama Goose looming behind.
- Ten wide thumbnail shots: the Loop from above at golden hour, a showcase yard at night, the hatch moment, Downtown from Main Street, the Speed Gate opening, Neon Arcade at night, the Sky Launch, the Caldera, Cloud Garden, a Raccoon Raid.
- They must be real gameplay views. Brandon exports and uploads them (`kit/FOR-BRANDON.md` tells him how).
