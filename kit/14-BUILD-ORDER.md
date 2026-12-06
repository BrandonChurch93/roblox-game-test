# 14 · Build order

Nineteen phases, 0 to 18. Work them in order. Each has **Read first** files, **Steps** and a **Gate**. A phase is done only when every gate line has evidence in PROGRESS.

## Rules for every phase

- Start: read PROGRESS, then this phase's Read first files, from disk. Set the `STATUS:` line of PROGRESS to `BUILDING Phase N`, set the phase to `doing` in the phase table, and keep "Current step" in PROGRESS up to date as you go.
- After each step: test it, look at it, log it in PROGRESS under the phase. Commit.
- Gate: run every line. Paste or summarize the evidence under "Gate evidence" for the phase: test counts, measured numbers, shot names with verdicts and scores. A line with no evidence is not passed.
- A failing gate line is fixed and rerun. It is never skipped, reworded or weakened. If a measured line still fails after five different approaches, each logged with its evidence and with the docs read, that is a blocker: stop as `BLOCKED` (`CLAUDE.md`, Stops) with the line and the five approaches. Only Brandon may change a gate, through an addendum.
- After the gate: `save_place` with the note "Phase N gate", commit, `git push`, set the phase to done in the phase table, add one line to the session log.
- If `save_place` fails, at this point or any other (in Phase 0 it first causes the Studio Setup Stop, once; this rule is for every time after that): log it, make "save the place: File > Save to Roblox" the first item of `kit/FOR-BRANDON.md` section 1 with the phase it started in, record the save as "`save_place` unavailable since Phase N", and go on. Try it again at every gate. It never holds a phase: the place can always be rebuilt from the repo.
- Quality minimum at a gate: 7 on every new surface (`13-QUALITY-BAR.md`), except Phase 2 and Phase 6, which need 8. Scores are the lower of yours and a critic's. A surface that is still under its minimum after the rounds `13-QUALITY-BAR.md` section 12 allows is carried to the quality loop in writing; the score part of the gate line passes with that note, and every other part of the line still needs its own evidence. This is the only way a score passes below its number, and it never applies to anything measured.
- Later phases reuse earlier work. If a later phase shows an earlier system is wrong, fix the system and rerun that earlier gate line. Log it.
- Fallbacks the kit allows (use only when the probe or the docs say the first choice is not available, and log it under "Decisions made by the Builder"):

| First choice | Fallback |
|---|---|
| Script Sync | Push mode (`12-STUDIO-WORKFLOW.md` section 4) |
| Terrain written from `execute_luau` | Land built from large parts in the same materials |
| CSG through `GeometryService` | Layered parts |
| Generated meshes | Code built parts (the baseline) |
| Input Action System | `ContextActionService` and `UserInputService` behind the same action names |
| `UIShadow` | A second frame behind each panel |
| `Theme.Font.Family` | `Theme.Font.Fallback` |
| `ConfigService` | `LiveConfig` returns Config defaults |
| Catalog search and avatar purchase prompts | Thread ships saved outfits only |
| Real multi client tests | Simulated players (`11-ARCHITECTURE.md` section 13) |
| Ordered data stores in Studio | An in memory list with the same interface (`11-ARCHITECTURE.md` section 8) |
| The `rbx-device-simulator-lua` skill | A Studio only viewport mode in `UIController`: every ScreenGui parents its root under one Frame of the device's pixel size, centered; the scale rule reads that Frame's height; safe area insets come from a test table. Capture the Frame |
| A critic that can see the capture | Your own second look (`13-QUALITY-BAR.md` section 10) |
| Capture files on disk | Written verdicts only. `kit/captures/` and image files in `marketing/` are never required |
| BillboardGui visible in captures | Inspect the instances and note the gap |
| A sound id that fails to load | Search for a replacement (`12-STUDIO-WORKFLOW.md` section 7) |
| The two Synty packs through `insert_asset` | Filler buildings, trees and props built in code in the same flat style. Note in `kit/FOR-BRANDON.md` that the packs could not be inserted |

Nothing else may be cut or swapped.

---

## Phase 0 · Ground

**Read first:** `CLAUDE.md`, `00-README.md`, `12-STUDIO-WORKFLOW.md`, `11-ARCHITECTURE.md` section 14.

**Steps**

1. Environment. Record in PROGRESS: operating system and shell (which shell tool your tool list has: Bash or PowerShell), `git --version`, the date. One command per call. Do not look for `node` or `python`: nothing in the kit needs either. If your tool list has PowerShell and no Bash, Git Bash was not found on this PC: follow the PowerShell line in `CLAUDE.md` (Shell and permissions) and add the Git for Windows step to `kit/FOR-BRANDON.md` section 1 as its first item.
2. Tools. Confirm the Roblox Studio tools are in your tool list. Record the exact prefix. If it is not `mcp__Roblox_Studio__`, use the real one everywhere and note it. Read the schema of every Studio tool and record anything that differs from `12-STUDIO-WORKFLOW.md` section 1.
3. Git. `git status`, `git remote -v` (expect the URL in `CLAUDE.md`), `git pull` if the tree is clean. If git has no user identity, set one for this repo only: name `Brandon Church`, email `BrandonChurch93@users.noreply.github.com`. Make one commit to prove commits work, then `git push` once to prove pushes work. A failed push is logged, not a blocker.
4. Studio. `list_roblox_studios`, record `studio_id`, place name and place id. `get_studio_state`. If no Studio is listed, follow the blocker rule.
5. Probes P1 to P17, P19 and P20 (`12-STUDIO-WORKFLOW.md` section 3). Fill the probe table.
6. Skills. List what the `skill` tool offers. Load `rbx-unit-test` and `rbx-device-simulator-lua` (or the nearest names it shows) and write three lines each on what they give you.
7. Place skeleton, in the Edit datamodel: create the Folders `ServerScriptService.Source` and `ReplicatedStorage.Source` if missing, `ReplicatedStorage.Assets`, `ServerStorage.Assets`, `ServerStorage.Library`, `ServerStorage.Quarantine`, `Workspace.World`, `Workspace.Plots`, `Workspace.Runtime`. Leave the default Baseplate and spawn in place until Phase 3 replaces them.
8. Studio settings: set and read back everything in `11-ARCHITECTURE.md` section 14 that probe P6 showed can be set. Every row that a script cannot set goes into `kit/FOR-BRANDON.md` section 2 with its exact name and value, marked "set before kickoff" if `16-KICKOFF.md` already asked Brandon for it. None of them blocks the build: all code must be right under either value (`11-ARCHITECTURE.md` section 14).
9. Calibration set (`12-STUDIO-WORKFLOW.md` section 10).
10. Sync check (`12-STUDIO-WORKFLOW.md` section 4, quick check).
11. `save_place` with the note "Phase 0".

**Gate**

- G0.1 The probe table is complete: every probe has works, fails with the error, or needs a human. P18 is the one exception: it is marked "deferred to Phase 6", where it runs.
- G0.2 A commit exists and the push result is recorded.
- G0.3 The place skeleton exists (list the instances found).
- G0.4 The settings table has one line for every row of `11-ARCHITECTURE.md` section 14: the read back value; or "cannot be read by script"; or the value read with "cannot be set by script" and the error. The last two name where the human step is written (`kit/FOR-BRANDON.md` section 2). Neither fails this line.
- G0.5 The sync check passed and `save_place` worked. If either did not, this is the Studio Setup Stop below. After that stop has happened once, this line also passes with "push mode" in place of the sync check, and with "`save_place` unavailable since Phase 0" in place of the save, once that is the first item of `kit/FOR-BRANDON.md` section 1.

### The Studio Setup Stop (the one planned stop)

Skip this stop when G0.5 passes. Items 6, 7 and 8 never cause a stop by themselves: they ride along only when the stop is already happening, and otherwise go to `kit/FOR-BRANDON.md` while the build uses its fallback.

When it does not, finish everything else in Phase 0, set the `STATUS:` line of PROGRESS to `STUDIO SETUP STOP`, write the list under "Stop notes", commit and push so the stop shows on GitHub, and end your turn with exactly this message, keeping only the numbered items that apply:

```
STUDIO SETUP STOP

Phase 0 is done. Roblox Studio needs these one time clicks from you. After this I do not stop again.

1. Save the place: File > Save to Roblox. Give it any name.
2. In the Explorer, right click ServerScriptService > Source, choose Script Sync > Sync with Directory, and pick this folder: <absolute path of src/server>
3. Right click ReplicatedStorage > Source, choose Script Sync > Sync with Directory, and pick this folder: <absolute path of src/replicated>
4. If Studio asks which side to keep, keep the files on disk.
5. File > Studio Settings, search for "sync". Set the Script Sync file extension to .luau, and set "Resume conflicted sync on place open" to the option that keeps disk.
6. <any property from 11-ARCHITECTURE.md section 14 that only a person can set and that does not read back right, with its exact name and value>
7. <only if probe P5 showed that inserting a model needs a person: Open the Toolbox, search the Creator Store for model id 6933556508, then 6933438443, and insert each once anywhere in Workspace>
8. <only if your tool list has no Bash tool: Install Git for Windows from https://git-scm.com/download/win with the default options, then close VS Code and open it again. The build's pre-approved commands need Git Bash>

Then paste this:
BUILD MODE. Continue from kit/PROGRESS.md.

If your Studio has no Script Sync menu, paste this instead:
BUILD MODE. Continue without Script Sync.
```

On resume:

- Run the sync check and `save_place` again.
- If the sync check passes: go on to "Then, in every case" below.
- If the message was "Continue without Script Sync", or the sync check still fails: use push mode for the whole build and log it. Do not stop a second time.
- If `save_place` still fails: follow the `save_place` rule in "Rules for every phase" and keep building.
- If Script Sync breaks later in the build, switch to push mode by yourself and log it.
- Then, in every case: write the evidence for G0.5 as it now stands, close Phase 0 the way every phase closes (save, commit, push, set it to done), and start Phase 1, which sets the `STATUS:` line to `BUILDING Phase 1`.

---

## Phase 1 · Skeleton

**Read first:** `11-ARCHITECTURE.md`, `07-ECONOMY.md`, `03-GAME-DESIGN.md` sections 2 and 24, `08-UI-UX.md` section 2 (Copy from Config), `data/test-vectors.json`.

**Steps**

1. Shared modules: `Types`, `Signal`, `Trove`, `Spring`, `Log`, `Format` (the number format and the rate format), `Formulas` (pet income, player multiplier, free and bought luck, luck adjusted odds, finish and size chances, the rolls, sprint, job pay, race medal times, cash minutes, Welcome Back, sell prices, the Bay Pass tier rule, the contrast ratio, the color blend), `Copy`, `Zones`. Every group in the test vectors gets its function here, so each has a suite at G1.1.
2. `Shared/Tests/Vectors.luau` is already in the repo: the same values as `kit/data/test-vectors.json`, as a Luau table. Require it in the tests. Never edit it by hand.
3. The test runner and the first suites: Format, Formulas (one suite per vector group), Copy, Zones (a point inside and outside every zone; `green` winning over `loop`; `hills` winning over `downtown` at the foot of the slope; a point on North Boulevard keeping the last zone), Config integrity, Copy integrity and the theme contrast check (`07-ECONOMY.md` section 9).
4. Boot: `Main.server.luau`, `Main.client.luau`, the service and controller lifecycle, loud failures in Studio.
5. `Net` with schemas, validation helpers, reason codes and rate limits. `StateService` and `StateController` with private, public and world state.
6. `DataService` on ProfileStore with the mock store in Studio, the full template from `11-ARCHITECTURE.md` section 8, reconcile, a migration table keyed by `SchemaVersion`, autosave, release on leave and on close, the kick message on a failed load.
7. `ClockService` (real time, game clock, a test offset), `ZoneService`, `EconomyService` (the only writer of cash, gems and tokens, with the economy log), `AnalyticsHub` (safe in Studio), `PolicyFlags`.
8. `AdminService` with the test bus and the client test bus. First commands: `ping`, `runTests`, `getState`, `giveCash`, `giveGems`, `advanceTime`, `teleport`, `dataRoundTrip`, `simulatePlayer`.

**Gate**

- G1.1 `runTests` prints `TESTS passed=N failed=0`. Record N and the count per suite. Every group in the test vectors has a suite.
- G1.2 A playtest boots with every service and controller logging init and start, and a clean console.
- G1.3 `dataRoundTrip`: start a session on a test key in the mock store, write a full template with changes, end the session, start it again, and compare every field. Record the result. A forced load failure kicks with the message and saves nothing.
- G1.4 From the Client datamodel, fire three remotes with wrong types, out of range values and 50 calls in one second. Record the reject and drop counts. Nothing changes on the server.
- G1.5 `giveCash` on the server shows on the client through `ClientTestBus.getState("Cash")` within half a second.
- G1.6 `script_grep` for `wait(`, `spawn(`, `delay(` used as globals, and for `--!strict` missing in logic modules: record zero findings.

---

## Phase 2 · Design system

**Read first:** `08-UI-UX.md`, every image in `reference/ui/`, `Config/Theme`, `13-QUALITY-BAR.md` sections 7 and 9, `05-ART-DIRECTION.md` section 13.

**Steps**

1. Theme access, the UI scale rule, safe areas, the ScreenGui layers (HUD, screens, overlays, toasts, world).
2. Every component in `08-UI-UX.md` section 3 with every state.
3. Every glyph in `08-UI-UX.md` section 4.
4. Input: the three contexts and every action in `08-UI-UX.md` section 9. Verify the Input Action System first.
5. `UIController`: the screen stack, open and close motion, focus for gamepad, Escape and B.
6. The HUD shell with every region bound to state: wallet, Next goal chip, event strip, minimap ring, boost chips, rail with badges, prompt pill with hold ring, carry strip, tracker, quick buttons, toasts, banner. Fill them from the test bus.
7. A Studio only **Gallery** screen: every component in every state, then the glyph sheet. Keep it for the whole build as the regression view.
8. UI sounds: verify the ids in `Config/Audio` (`12-STUDIO-WORKFLOW.md` section 7) and wire click, open, close, tab, error and success.

**Gate**

- G2.1 Gallery captures at 844 by 390, 1180 by 820 and 1920 by 1080, judged against `13-QUALITY-BAR.md` section 7. Score 8 or more, with a critic.
- G2.2 HUD shell captures at the three sizes in the states: idle, carrying, cooldown running, two toasts and a banner. Score 8 or more. The touch layout stays clear of the thumbstick and jump button (record where the engine puts them).
- G2.3 A script confirms `Glyph` builds every required name. Glyph sheet captured at 24, 48 and 96 pixels and judged.
- G2.4 `script_grep` in `Client/UI`: no `Color3.fromRGB`, `Color3.new`, `Color3.fromHex` or `Enum.Font` outside the theme access module. Record the counts.
- G2.5 Every interactive component is selectable and shows a focus ring (a script walks the Gallery and lists any that are not). Opening and closing ten screens in a row leaves no stray instances (count before and after).
- G2.6 Console clean.

---

## Phase 3 · The Loop

**Read first:** `04-WORLD.md`, `05-ART-DIRECTION.md` sections 1 to 6, `12-STUDIO-WORKFLOW.md` sections 5, 6 and 9, `13-QUALITY-BAR.md` sections 3 and 4, `11-ARCHITECTURE.md` sections 9, 12 and 14, `reference/world-map.jpg`, `Config/World`.

**Steps**

1. Asset library: insert both Synty packs, sanitize, sort into `ServerStorage.Library`, start `kit/ASSETS.md`. Record what the Library holds by category with counts. Capture a contact sheet of the building modules, the nature set and the prop vehicles so you know what you have.
2. Create `Config/WorldPalette`, `Config/Lighting`, `Config/HomePalette`, `Config/Budgets`.
3. `BuildLighting`: Lighting, Atmosphere, Sky, Clouds and post effects from `Config/Lighting`. The client side blend between key frames from the clock (`WorldFx`).
4. `Ground` (`04-WORLD.md` section 4) with its unit test against `World.HeightChecks`. `BuildTerrain` for every ground entry in `World.Land`, with shores, sea walls and banks, and the sea. This includes the land of the far districts, so the bluffs behind North Boulevard and the far shores are right from the start. The Cloud Garden islands are parts and come in Phase 12. Prove the loader loads fresh (`12-STUDIO-WORKFLOW.md` section 5) and log it.
5. `BuildRoads` for `sunset_loop`, the four `loop_ave` roads and the four boulevards, with curbs, sidewalks, markings, lamps and trees.
6. `BuildPlots`: the twelve anchors and the fixed plot dressing.
7. `BuildHomeLibrary` for tiers 1 and 2, with interiors, stands, incubators, mailbox and sign as parts of the home model.
8. `BuildHabitats` for `green`: the Lily Pond, nests, guardian post, rim wall, vehicle barrier. `BuildProps` and `BuildNature` for The Green and the Loop: paths, bandstand, benches, flower beds, the four corner lots, Loop Station, the sewer grates.
9. `BuildProxies` for every entry in `World.Proxies`, so the far skyline exists from the first day. Terrain streams like everything else, so the hills and the volcano need their proxies too: those two are built inside the real ground and never hidden (`04-WORLD.md` section 9).
10. `PlotService`: assign the lowest free plot on join, place the home for the player's tier, spawn the player at the plot's spawn point with the area streamed in. Free plots get a tier 1 home in a resident palette (behavior comes in Phase 10).
11. Night switching for lamps, lit windows and signs on the client.
12. `BuildAll` (the list of steps, `04-WORLD.md` section 12), run step by step, gives the counts by zone. Remove the Baseplate and the default spawn.

**Gate**

- G3.1 A script compares the place with Config: one plot anchor per entry of `World.Plots`, each within 0.1 studs; the nest count and guardian posts of `green`; one grate per entry of `World.SewerGrates`; the tags in `04-WORLD.md` section 11 that apply so far. Record the table.
- G3.7 Terrain heights: a script raycasts down onto Terrain at every point of `World.HeightChecks`. Record each measured height beside its `Y`. All within `World.HeightCheckToleranceStuds`.
- G3.2 Delete `Workspace.World` contents, run every step of `BuildAll`, and get the same counts. Record both runs.
- G3.3 Shots W01 to W04 and W33 at their listed times, judged against `13-QUALITY-BAR.md` section 4. Each 7 or more. W33 matches the map for everything built so far.
- G3.4 A playtest: the player spawns on plot 1 facing the park, walks to the pond and back with `character_navigation`, never stuck, never falling. Three eye level captures by day and three at night. Console clean.
- G3.5 Counts are inside `Config/Budgets` for what exists. Record client frame time standing on the Loop.
- G3.6 The streaming properties read back as `11-ARCHITECTURE.md` section 14 lists them. A property that probe P6 showed a script cannot read, or cannot set when it reads back wrong, is listed with its value and where its human step is written (`kit/FOR-BRANDON.md` section 2) instead; it does not fail this line.

---

## Phase 4 · Grab and hatch

**Read first:** `03-GAME-DESIGN.md` sections 1 to 9, `07-ECONOMY.md` sections 1 to 4, `05-ART-DIRECTION.md` sections 7 to 9, `08-UI-UX.md` sections 5, 6 and 8, `13-QUALITY-BAR.md` section 5.

**Steps**

1. `BuildPetLibrary` for the pets of `green` (`Pets.ByDistrict.green`): the rigs they need, ears, tails, extras, effects, the finish looks, the sizes. A contact sheet on the stage.
2. Egg models: day, night, Golden and Meteor looks for `green`.
3. `EggService`: nests, refill, the kind by clock, grab with the hold, carrying and its visuals, delivery on entering your plot, the egg inventory, selling.
4. `GuardianService` and Mama Goose, code built with her animation set. States, chase, bonk, leash, immunity. The client renderer, the alert mark, her call.
5. `IncubatorService`: incubators at the home, auto incubate, timers as start and duration, Ready, the reveal with the server rolls, the instant first egg.
6. `PetService`: records, interior slots and showcase stands (placing only; snatching is Phase 10), storage, selling, favorites, the Index data, Reach, the income tick.
7. `PetRenderer` and `EggRenderer`: pets on pads and stands with idle motion, eggs in nests, in arms, in incubators.
8. HUD wiring and the first screens: wallet with income, carry strip, prompts, the Pets screen (Home and Storage), the Eggs screen with Details from the server, the hatch reveal.
9. Walk speed set by the server from Sprint level 0.
10. Tests: nest refill, grab validation, capacity, the guardian rules, reveal marks, placement rules, income sums, sell prices, and the hatch distribution test of 200,000 rolls.
11. The bot `firstLoop`: grab at the Lily Pond, get home, hatch, place.

**Gate**

- G4.1 All suites pass. Record the new counts. The distribution test is inside 3 standard errors for every rarity at luck 1 and luck 3.
- G4.2 `firstLoop` from a fresh profile: egg in hand within `Balance.FirstSession.EggInHandSeconds` of spawn, first pet earning within `FirstPetEarningSeconds`. Record the times.
- G4.3 The same loop by real input: `character_navigation` to a nest, hold interact with the keyboard tool, run home, watch the reveal. A capture at each step. Console clean.
- G4.4 Guardian: standing still in the habitat with an egg gets bonked; the egg goes back to a nest; immunity holds for its time; without an egg nothing chases. Record the measured times against Config.
- G4.5 Refused on the server: a grab from out of range, a second egg over capacity, a grab from an empty nest, 20 grab calls in a second. Record the reason codes.
- G4.6 Captures at the three sizes: HUD on foot and carrying, Pets, Eggs, the Details table, the reveal at Common and at Legendary (forced through the bus). The `green` pet sheet and Mama Goose. Each 7 or more.

---

## Phase 5 · Driving

**Read first:** `11-ARCHITECTURE.md` section 10, `03-GAME-DESIGN.md` sections 5 and 13, `05-ART-DIRECTION.md` section 10, `08-UI-UX.md` sections 5 and 9, `13-QUALITY-BAR.md` sections 6 and 8.

**Steps**

1. Create `Config/VehiclePhysics` and `Config/VehicleLooks`. Start the looks with the five test cars: `bean`, `sandpiper`, `gull_gt`, `vortex`, `bay_legend`.
2. `BuildVehicleLibrary` for those five, code built, with the paint, glass and trim groups.
3. `VehicleService`: the starter car, spawn on the driveway, Valet, seats, enter and exit, network ownership, the abandon timer, recovery, collision groups for ghosting, the habitat barriers, the server speed check.
4. `VehicleController`: the simulation, keyboard, gamepad and touch input, the camera, squash, roll, smoke, the engine sound pitched by speed.
5. The driving HUD and the touch driving controls.
6. The trunk: stash near your car, deliver when the car enters your plot.
7. A test track kept in `ServerStorage` and cloned in during tests only: a flat strip of 1,200 studs, a 15 degree ramp, a curb, a cone slalom, a 90 degree corner.
8. The telemetry tests.

**Gate**

- G5.1 The telemetry table in `11-ARCHITECTURE.md` section 10: ten tests for each of the five cars, all pass. Record the measured numbers.
- G5.2 Real input: enter the Bean on the driveway with the keyboard tool, drive a full lap of the ring road, park at home. Captures along the way. No flip, no stuck, console clean.
- G5.3 The server check: a Studio only hook makes the client report three times its allowed speed. The server stops the car, returns it and logs a violation.
- G5.4 Ghosting: a simulated player's car parked across the road does not slow or move the test car (record speed before and after).
- G5.5 Trunk, with the Bean and no backpack: grab one egg and walk to the car, twice. Both stash by themselves (the trunk holds `Vehicles.ById.bean.Trunk`). Grab a third: it stays in hand because the trunk is full. Enter the car and drive onto the plot: all three are in the egg inventory.
- G5.6 Driving HUD captures at the three sizes, and a short video of launch, a handbrake turn and a jump, judged against `13-QUALITY-BAR.md` sections 6 and 8. Each 7 or more.

---

## Phase 6 · The golden slice

One small piece of the game, finished to the standard of the whole. Everything after this copies how it was made.

**The slice:** The Green and Sunset Loop by day and night, the far skyline, home tiers 1 and 2 inside and out, the showcase yard and incubators, the `green` pets, Mama Goose, the eggs and the reveal, the Bean and how it drives, the HUD on foot, carrying and driving, the Pets and Eggs screens, the sound of all of it, and the first five minutes.

**Read first:** `13-QUALITY-BAR.md`, `05-ART-DIRECTION.md`, `01-PRODUCT.md`, `03-GAME-DESIGN.md` section 23, `08-UI-UX.md`.

**Steps**

1. Onboarding: `TutorialController` and the server side step tracking with funnel events. Steps 1 to 5 now. Steps 6 to 8 are added in Phase 8.
2. Sound for the slice: verify ids, day and night music with the cross fade, the park and street beds, every interaction sound the slice uses.
3. Effects for the slice from `05-ART-DIRECTION.md` section 12.
4. The generated mesh trial (`05-ART-DIRECTION.md` section 9, probe P18). Record the verdict. It decides the technique for guardians and top rarity pets for the rest of the build.
5. The Next goal chip, the loading screen, Settings with volumes and Reduce Motion.
6. Polish, with critics, until every slice surface scores 8 or more. Work the lowest first.
7. Write "Slice recipes" in PROGRESS: how a pet is built, how a home tier is built, how a guardian is built and animated, the lighting values that held, the UI patterns that held. Later phases follow these recipes; they are data driven builders, so new content is new data.

**Gate**

- G6.1 The score table for every slice surface, each 8 or more, each with its shot names, your verdict and the critic's.
- G6.2 The first session, measured with real input where a tool allows it and the bot elsewhere, from a fresh profile, against `Balance.FirstSession`: egg in hand within `EggInHandSeconds`, first pet earning within `FirstPetEarningSeconds`, driving within `DrivingSeconds`. Tutorial steps 1 to 5 each fire their funnel event once.
- G6.3 Performance in the slice: server heartbeat script time, client frame time on the Loop on foot and driving, instance counts. Inside `Config/Budgets`.
- G6.4 The mesh trial verdict and the Slice recipes are written.
- G6.5 All tests pass. Console clean through a ten minute playtest of the slice.

---

## Phase 7 · The main island

**Read first:** `04-WORLD.md`, `05-ART-DIRECTION.md` sections 3 to 5 and 11, `13-QUALITY-BAR.md` sections 3 and 4, `Config/World`, `reference/world-map.jpg`, Slice recipes.

**Steps**

1. The rest of the main island roads in `World.Roads` (every road whose points lie on the main island, and the pier), with markings, intersections and street furniture.
2. Downtown: every service building with its interior, counter and sign; Trading Plaza; Bay Tower with the lift; Skyline Garden Tower with its ramps, the lift pad and the roof habitat inside its walkway; City Hall; Foothill Woods; the filler blocks from at least 14 distinct buildings.
3. Boardwalk Beach: the beach, the promenade and kiosks, the pier with its ramp and raised deck on piles, the Bay Eye on the pier head that players can ride, the Raccoon Hideout on the sand under the deck, the Tide Pools habitat.
4. Harbor Docks: Dock 9, the cranes, warehouses, the diner, the fuel depot, the ferry terminal, the lighthouse and its beam, North Shore Park.
5. Westside: the market, Bay Academy, Kickoff Park, the apartments, the marina.
6. Stations for the main island zones. The `hills` Speed Gate with the flat piece of `hill_rd` that leads to it (its first two points), barrier up. Trees on the hills slope and on its south bank, so the view from North Boulevard is finished. The other four gates stand on bridges and the runway and are built in Phase 12.
7. Job points: door points, taxi stands, stray spots, tagged. Race starts and checkpoint spots for `loop_sprint`, `downtown_circuit`, `coast_run`, `harbor_dash`.
8. At least `World.FunShortcutsMin` jumps and shortcuts.
9. `MinimapController` and the Map screen with districts, stations and markers.
10. Night dressing for everything new. Proxies of landmarks hide while their landmark is streamed in (`04-WORLD.md` section 9).

**Gate**

- G7.1 The tag audit against Config: `ServicePoint` one per `World.ServicePoints`, `Station` for five zones, `TaxiStand` equal to `Jobs.taxi.Stands`, `DoorPoint` at least `Jobs.delivery.MinDoorPoints`, `StraySpot` at least `Jobs.rescue.MinStraySpots` with all five challenge kinds, nests and guardian posts for districts 1 to 4, every landmark of the five main island zones present with its `LandmarkId`. Record the table.
- G7.2 A bot drives every road built so far end to end in the Bean and in `gull_gt`, the pier's ramp and deck included: never stuck, never through the ground, no bump over `World.DeckSeamMaxStuds` on the pier or at intersections (read the chassis height each step). On `hill_rd` the drive ends at the gate: the barrier is up and the bot has nothing unlocked. `character_navigation` walks from the beach to the Raccoon Hideout under the pier and back.
- G7.3 `character_navigation` reaches every service counter from the street, and every habitat entrance.
- G7.4 Shots W05 to W17, W31 to W33 at their times, and three eye level playtest captures per zone by day and at night. Each zone 7 or more. W33 matches the map.
- G7.5 Counts by zone and the whole world inside `Config/Budgets`. Client frame time driving through Downtown at graphics level 3.
- G7.6 The rebuild test: counts match after every step of `BuildAll` is run again.

---

## Phase 8 · Growth

**Read first:** `03-GAME-DESIGN.md` sections 7 to 10, 14, 15, 20 and 23, `07-ECONOMY.md`, `08-UI-UX.md` section 6, `05-ART-DIRECTION.md` sections 6, 8 and 9, Slice recipes.

**Steps**

1. Districts 2 to 4: their pets, eggs, and the guardians Boss Crab, Captain Walrus and Big Tom, by the recipes.
2. Reach and the income cap. Finishes and sizes on models. Fusing. Followers. Storage limits. Selling.
3. Sprint: the gym, treadmill bays, XP, levels, walk speed, getaway XP, the Gym screen, district signs with the recommended level.
4. Upgrades and the Egg Lab screen. Each upgrade changes what `03-GAME-DESIGN.md` section 15 says.
5. Homes: tiers 3 to 10 in `BuildHomeLibrary`, the upgrade with its build animation, pets moving to matching slots, wall and trim paint, decor themes, the Home screen. Resident homes now use their listed tier.
6. The Index screen and milestones.
7. Welcome Back.
8. Tutorial steps 6 to 8 and the Next goal logic for treadmills, cars and homes.

**Gate**

- G8.1 Suites for: the Reach cap on income, fusing (the next finish, auras dropped, mismatches refused, Bonded and favorite pets refused, and the `Paid` mark of the result: three `"egg"` pets give `"egg"`, a mix of `"luck"` and `"none"` gives `"luck"`, three `"none"` give `"none"`), Sprint against the vectors, each upgrade's effect, the home upgrade moving pets, Welcome Back against the vectors, Index milestones granted once. All pass.
- G8.2 A 20 minute real time bot run from a fresh profile that plays the loop and buys the cheapest useful thing. Record when it reached district 2, home tier 2 and district 3, next to the simulated times in `07-ECONOMY.md` section 8. District 2 must come within `Balance.FirstSession.SecondDistrictSeconds`. If the others are slower than twice the simulated time, find out why and write it under "Balance notes for Brandon".
- G8.3 Captures: pet sheets and guardians for districts 2 to 4; all ten home tiers from the street by day and night and inside; the finishes and sizes sheet; Home, Egg Lab, Gym, Index and Welcome Back at the three sizes. Each 7 or more.
- G8.4 The whole tutorial runs start to finish by bot, each step firing once, and can be switched off in Settings.

---

## Phase 9 · The garage

**Read first:** `03-GAME-DESIGN.md` section 13, `05-ART-DIRECTION.md` section 10, `11-ARCHITECTURE.md` section 10, `08-UI-UX.md` section 6, `Config/Vehicles`, `Config/VehicleCosmetics`.

**Steps**

1. `Config/VehicleLooks` and `BuildVehicleLibrary` for every car in `Config/Vehicles`.
2. The Dealership screen and the turntables at Bayline Motors (`World.DealershipTurntables`). Buying with cash.
3. The Garage screen, the active car, Valet.
4. The Tune Shop: paint, finish, rims, underglow, horn, nitro trail, saved per car.
5. Nitro. Passengers. Role and premium cars exist and are granted by a bus command until their owners arrive (roles in Phase 11, passes and the membership in Phase 15, the Bay Pass in Phase 14).
6. Speed Gates: the unlock rule, the celebration, the signs, keeping locked players out.

**Gate**

- G9.1 The contact sheet of every car (count it against `Vehicles.TotalCount`), 7 or more, and a critic confirms no two look the same from the side.
- G9.2 Telemetry for one car of each class plus every class X car: launch, top speed, brake, straight and rest pass.
- G9.3 Speed Gates. As a unit test of the access rule for all five gated districts: car speed, Rank, and the unlock staying after a switch to a slower car. In the world at the `hills` gate: a locked player who walks or drives past is returned to the gate, the sign shows the need and their best car, buying a car at or above `MinCarSpeed` plays the celebration and lowers the barrier for that player only.
- G9.4 Buying: the exact price leaves the wallet, a second purchase of the same car is refused, a purchase without enough cash is refused with the reason code.
- G9.5 A tuned car comes back the same after the data round trip.
- G9.6 Dealership, Garage and Tune at the three sizes; one car of each class in motion. Each 7 or more.

---

## Phase 10 · Rivalry

**Read first:** `03-GAME-DESIGN.md` sections 6, 11 and 12, `Config/Showcase`, `08-UI-UX.md` sections 5 and 6, `11-ARCHITECTURE.md` sections 7, 9 and 13.

**Steps**

1. Showcase stands as the snatch targets, the bonus, the stand labels.
2. Snatching: the channel, the alarm, carrying, scoring at your gate, the cooldown, new player protection.
3. The Bonker: range, cooldown, stun, the return of the pet with its safe time, the bounty.
4. The Gate Lock with its upgrades. Revenge.
5. Residents: profiles on free plots, moving out and in, their pets, the lock cycle, the chase, the respawn and revisit timers.
6. Contested eggs: the hot timer, drops and pickups. Golden nests at dawn with the notice, the marker and the Nest Radar warning.
7. The notice feed, the snatch alert, carrier dots on the minimap.

**Gate**

Run each as a scripted scenario with a simulated player and residents. Record pass or fail and the measured timers against Config.

- G10.1 Snatch from a resident, get chased, reach your gate: the pet is in storage with `Origin = "snatched"`, the Index updated, Reach unchanged.
- G10.2 Bonked by the resident on the way: the pet is back on its stand.
- G10.3 A simulated player snatches from the test player: alarm and alert fire; the test player bonks them; the pet returns and is safe for its time.
- G10.4 The Gate Lock refuses a new snatch and cancels a running channel. The cooldown and both upgrades change the timers as Config says.
- G10.5 Not snatchable: Bonded pets, `Paid = "egg"` pets, pets in safe time, pets of a protected new player. Bay Patrol cannot snatch (set the role flag through the bus). A `Paid = "luck"` pet: snatchable when both policy flags allow paid item trading, refused when the owner's is false, refused when the snatcher's is false (`setPolicy`). A pet fused from `"egg"` pets is not snatchable, and one fused from `"luck"` pets follows the `"luck"` rule.
- G10.6 A carrier cannot enter a car, fast travel or Go Home. Leaving the Loop zone sends the pet home. Either player leaving sends the pet home.
- G10.7 The Bonker does nothing to a player who is not a carrier.
- G10.8 A Golden nest appears in each habitat at dawn (advance the clock), is announced only to players who have that district, and its egg is hot: a bonk drops it, the rules for who may pick it up hold, it returns after its time.
- G10.9 Captures: the showcase yard by day and night, the alarm state, the Gate Lock on, resident homes of three tiers, the snatch alert, a carrier. Each 7 or more.

---

## Phase 11 · City life

**Read first:** `03-GAME-DESIGN.md` sections 16 to 18, `Config/Roles`, `Config/Jobs`, `Config/Races`, `04-WORLD.md` sections 8 and 10, `05-ART-DIRECTION.md` section 11, `08-UI-UX.md` sections 6 and 9.

**Steps**

1. Roles: the seven roles, the board at the Job Center, the Roles screen, tags and outfits, role cars while in the role, perks, mastery and the mastery pets (build the six role pets).
2. Jobs: the four jobs with markers, trackers, par times, streaks and pay. The Jobs screen.
3. Races: time trials on every route whose road exists, the countdown, checkpoints, medals, first time rewards, best times. `LeaderboardService` with the boards in `Config/Stats`.
4. Life: traffic and parked cars from the Synty prop vehicles, pedestrians, gulls, pigeons, boats, the blimp, the Bay Eye turning. Counts from `Config/Budgets` by quality level.
5. The reaction wheel and Roblox emotes.
6. Thread: verify the catalog and purchase APIs, then the Outfits screen or its fallback.
7. The VIP lift at Bay Tower (the access flag is granted through the bus until Phase 15).

**Gate**

- G11.1 By bot: three deliveries in a row (the streak bonus applies), a fare, one rescue of each of the five challenge kinds, a patrol loop. Each pay equals the formula. Record expected and paid.
- G11.2 By bot on each main island route: checkpoints in order, the medal for the time, a missed checkpoint ends the run, the server's time is the one recorded.
- G11.3 Roles: the switch cooldown, each perk's number applied, the role car granted and removed, mastery granting its pet once.
- G11.4 Traffic keeps right, stops for the player, never enters the Loop ring road. Record counts at the lowest and highest quality level.
- G11.5 Client frame time in Downtown with traffic and pedestrians on, inside budget.
- G11.6 Roles, Jobs, the job tracker, the race HUD, Leaderboards and Outfits at the three sizes; four life captures. Each 7 or more.

---

## Phase 12 · The far districts

**Read first:** `04-WORLD.md`, `05-ART-DIRECTION.md` sections 3 to 5, 8 and 9, `13-QUALITY-BAR.md` sections 3 to 5, `Config/World`, `Config/Districts`, Slice recipes.

**Steps**

1. Land: the ground of the far districts exists since Phase 3. Now finish it: the road ledge and bends on the hills, the shelf of Caldera Road between its basalt walls, the crater floor and the stair path from the notch, lava, the Cloud Garden main island and islets with their rainbow bridges, and the net under them.
2. Roads: `hill_rd`, `neon_causeway`, `neon_ring`, `skyport_bridge`, `terminal_rd`, `runway`, `runway_link`, `ember_bridge`, `ember_landing`, `ember_spiral`, `cloud_rail`. After this step every entry of `World.Roads` is built: check the list.
3. Every landmark of `hills`, `neon`, `skyport`, `ember` and `cloud`, each on its pad or following the ground. The woods and the vineyard on the slope. Stations. The Speed Gates for `neon`, `skyport`, `ember` and `cloud`. The Sky Launch cradle, fenced so the cloud gate is its only opening, and the Cloud Slide.
4. Habitats 5 to 9 with nests, posts, walls and barriers.
5. Districts 5 to 9: their pets, eggs, and the guardians Old Grizzly, Lucky Cat Mech, Storm Eagle, Magma Rex and the Sky Whale with their extra guardians, including the lunge.
6. Zone grading for Neon Arcade, Ember Isle and Cloud Garden. Lava that bounces.
7. The routes `hill_climb` and `bridge_blitz`. Door points and stray spots in the far districts.
8. Proxies checked from the Loop.

**Gate**

- G12.1 The full tag audit against Config: every district's nests and posts, one `Station` per entry of `World.Stations`, one `SpeedGate` per entry of `World.Gates`, a start and checkpoints for every route in `Races.Routes`. The `World.HeightChecks` raycast of G3.7 passes again with the roads built.
- G12.2 With every district unlocked through the bus, a bot drives every new road both ways in `halo_gt`: no stuck, no fall, no bump over `World.DeckSeamMaxStuds` on bridges. Redwood Road and Caldera Road are drivable up and down, bends included. The Sky Launch carries the car up in `Balance.SkyLaunchSeconds`, and the Cloud Slide brings it back to `World.SkyReturn` on the runway, where it is not launched again. A second launch needs a new drive in through the gate. No part of the hills or volcano proxy shows through Redwood Road, Caldera Road, the notch or the crater (drive both roads and look).
- G12.3 Guardians 5 to 9: the windup shows for its time, a sidestep dodges the lunge, a straight run does not. The in world Speed Gate test of G9.3 passes at the `neon`, `skyport` and `ember` gates, with Rank set through the bus where `Districts[id].MinRank` asks for one. At the `cloud` gate the lock is the cradle (`03-GAME-DESIGN.md` section 13): a locked player who walks into the cradle, and one who drives in, is set back in front of the gate with nothing launched; no path reaches the cradle except through the gate (walk the fence line with `character_navigation`); an unlocked player is launched. A player with `skyport` unlocked and `cloud` locked finishes `bridge_blitz` without meeting a barrier.
- G12.4 Shots W18 to W30, W32, W34 and W35 at their times, W33 for the whole map, and three eye level captures per district by day and night. Each 7 or more.
- G12.5 Pet sheets and guardians for districts 5 to 9. Each 7 or more.
- G12.6 The whole world against `Config/Budgets`: total instances, and client memory after driving through four districts.
- G12.7 The rebuild test for the whole world: every step of `BuildAll`, counts match.

---

## Phase 13 · Sky and events

**Read first:** `10-LIVE-OPS.md`, `03-GAME-DESIGN.md` section 21, `Config/Events`, `05-ART-DIRECTION.md` sections 4, 11 and 12, `08-UI-UX.md` section 5.

**Steps**

1. `WeatherService` and `WeatherFx`: the five weathers, the lead in, the play effects, auras on showcased pets.
2. `CityEventService` and `EventFx`: the schedule, warnings and markers, and the five events with their rewards. The Stork Express, crates, meteors, the start grid, raccoons with the hideout and the stash, the rampage.
3. Every special pet not built yet (the rows of `Pets.ById` with no `District`). Guardian Eggs for Boss Tokens and Festival Eggs for Festival Tokens at City Hall.
4. The event strip and results lines.
5. The admin panel, complete.

**Gate**

- G13.1 Each weather forced from the admin panel: a capture by day or night as fits, and its effect measured: tire grip times `Events.RainGripFactor`, hatch time shorter by `Events.RainHatchSpeedBonus`, nest markers hidden in fog, an aura gained on a showcased pet with the chance forced to 1, never more than `Finishes.MaxAurasPerPet`, the weakest replaced.
- G13.2 Each city event forced with one player: it starts after its warning, can be completed alone, pays its reward, shows its result. The Grand Prix also with two simulated racers.
- G13.3 A raccoon takes a pet from a stand, reaches a grate, the pet waits at the hideout earning nothing, the stash opens after `RaccoonBonksToFreeStash` bonks, and without bonks the pet returns after `RaccoonHoldMinutes` (advance the clock).
- G13.4 Sixty simulated minutes with the clock advanced: events start every `CityEventEveryMinutes`, never overlap, none in the first `FirstEventDelayMinutes`; weather rolls every `WeatherRollMinutes`. Record the timeline.
- G13.5 Every admin action works and is refused for a non admin outside Studio rules (call the server handler with a simulated non admin).
- G13.6 Captures: every weather, every city event, the event strip states, the admin panel, the specials pet sheet. Each 7 or more.

---

## Phase 14 · The long game

**Read first:** `03-GAME-DESIGN.md` sections 19, 20 and 22, `Config/Rank`, `Config/Quests`, `Config/Season`, `Config/Rewards`, `Config/Titles`, `Config/Badges`, `Config/Stats`, `08-UI-UX.md` section 6.

**Steps**

1. Every stat in `Config/Stats` counted at the moment its row says.
2. Rank: the desk, the screen, the rules.
3. Quests: draws, tiers, resets, claims.
4. The Bay Pass: XP, tiers, both tracks, claims, the premium flag (granted through the bus until Phase 15).
5. Daily rewards and the mailbox, playtime gifts, codes, the group and friend bonuses.
6. Titles and the picker. Badges.
7. Trading.
8. Leaderboards on the City Hall lawn and in the screen. The Rewards screen, What is new, Photo mode, Settings complete.

**Gate**

- G14.1 Rank up: a data diff before and after matches `Rank.Keeps` and `Rank.Resets` line by line; favorites are kept up to the limit; gems equal the sum of `ReleaseGemsByRarity`; the new title is held. With one egg bought through `simulateReceipt` in the inventory and one incubating: both are still there after the Rank up, and the free eggs are gone.
- G14.2 Quests: draws have no repeats, the tier follows `Quests.TierByReach`, `Requires` is respected, progress comes only from the named stat, daily and weekly resets happen at their times (advance the clock), a claim pays once.
- G14.3 Bay Pass: playtime XP stops at the daily cap, tiers follow `XpPerTier`, both tracks pay each reward kind in `03-GAME-DESIGN.md` section 20, turning premium on pays the premium rewards already reached. The `seasonTier` vectors pass. With tiers added through the bus as the tier skip adds them: every reward on the added tiers is paid except the kinds in `Season.EarnedOnlyKinds`; each waiting `tokens` and `potion_luck` reward is paid when XP alone reaches its tier; the skip is not offered when fewer tiers than its `Payload` remain. VIP's second daily gift on a `potion_luck` day pays gems.
- G14.4 Daily ladder with the clock advanced: seven days, the grace rule, the loop, the day seven pet once and gems after.
- G14.5 Trading with a simulated player: the Ready reset on any change, the countdown, cancel, the atomic swap, both profiles saved, the log entry; Bonded, favorite and slotted pets refused; a pet with `Paid` other than `"none"` refused when either side's policy flag is false.
- G14.6 One test per title unlock kind and per badge trigger kind. Each stat in `Config/Stats` has a test that it counts when its row says and not otherwise.
- G14.7 Leaderboard writes happen at most once per `Balance.LeaderboardRefreshSeconds` per player.
- G14.8 Rank, Quests, Bay Pass, Rewards, Trade, Leaderboards, Settings, Photo mode and What is new at the three sizes. Each 7 or more.

---

## Phase 15 · Monetization

**Read first:** `09-MONETIZATION.md`, `research/B-monetization-policy.md`, `Config/Monetization`, `08-UI-UX.md` sections 6 and 7.

**Steps**

1. Verify against the live docs and log: the receipt handler, pass ownership checks, the subscription APIs, the `PolicyService` fields, product info calls, purchase prompts, rewarded ads.
2. `MonetizationService`: the catalog, ownership, prompts, receipts, policy, and a grant for every item in `09-MONETIZATION.md` section 5.
3. The Shop screen and every in context button in `09-MONETIZATION.md` section 3.
4. Paid eggs with Details. Gifts. Server boosts with their announcement and the thank you reaction.
5. The membership: status, ongoing benefits, the items granted once, the lapse.
6. The Starter Pack, the Bay Pass premium and the tier skip, the ad reward behind its switch.
7. The catalog sync check. The `printCatalog` bus command, which returns the catalog sheet as rows (kind, id, name and description with placeholders filled in, reference price). Run it and write the rows into `kit/FOR-BRANDON.md` section 4 with your file tools: the game cannot write files.

**Gate**

- G15.1 A table with one row for every pass and every product in `Config/Monetization` and one for the membership: the expected effect from `09-MONETIZATION.md` section 5 and the measured effect after a test bus grant.
- G15.2 Receipts: the same purchase id twice grants once; a receipt with no profile answers not processed yet; with a save that never finishes (the fake profile of `09-MONETIZATION.md` section 7) the call answers not processed yet, the retry after the save lands answers granted, and the item was granted exactly once in total; `Purchases.ReceiptIds` never grows past `Balance.ReceiptHistoryMax`.
- G15.3 A restricted player (`setPolicy`), against `09-MONETIZATION.md` section 4. Absent from the client's state and refused by the server: every product with `IsPaidRandom`, every pass and upgrade with `IsPaidRandomModifier`, buying a Luck Potion with gems. With a Rank above zero, Lucky Charm levels owned, a potion running, Lucky Hatcher granted and another player's Lucky Hour active, this player's total luck equals free luck (the `totalLuck` vectors with `restricted`), the Details table shows the same, and hatches are marked `"none"`. The Rank screen shows them no luck line, and they are shown no Lucky Hour strip, announcement or boost chip. Buying the tier skip gives them no tokens for the added tiers. An egg bought with Robux that they hold is not incubated and not revealed, shows its lock on the Eggs screen, and hatches once the policy flag is cleared; the same holds for every player in the moment before `PolicyService` has answered. A `potion_luck` reward pays gems instead. Cash packs, cash boosts, passes without the flag, the Bay Pass and the membership are still offered.
- G15.4 `Paid` marks for a player who is not restricted: an egg bought with Robux hatches `"egg"`; a free egg hatched with any bought luck above zero (a Rank above zero, a Lucky Charm level, a potion, Lucky Hatcher, a Luck Boost or a Lucky Hour, each tested alone) hatches `"luck"`; a free egg with only free luck (Rank zero, Index luck and a live bonus) hatches `"none"`; a Festival Egg bought with tokens follows the same rule as a free egg.
- G15.5 The membership lapse: ongoing benefits end, the car, pet and title stay.
- G15.6 With `Monetization.Enabled` false: every buy button reads "Coming soon" and the server refuses to open any prompt. A bot that joins and idles for two minutes sees no prompt and no offer.
- G15.7 The copy audit. Write its script now, exactly as Phase 16 step 8 describes it (Phase 16 reuses it), and run it over what exists. Zero findings.
- G15.8 The Shop tabs, Details, the membership tab, the gift flow and each in context button at the three sizes. Each 7 or more.

---

## Phase 16 · Hardening

**Read first:** `11-ARCHITECTURE.md` sections 6, 11, 12 and 15, `10-LIVE-OPS.md` sections 5, 8 and 9, `08-UI-UX.md` sections 9 to 11, `CLAUDE.md`.

**Steps**

1. Security: go down the checklist in `11-ARCHITECTURE.md` section 11 and write a test for each line. `AntiExploit` for movement and rates.
2. Performance: profile with `rbx-perf-profiling` and `rbx-scene-analysis`, fix the hot spots, hold every budget in `11-ARCHITECTURE.md` section 12.
3. Streaming: far moves (Go Home, stations, the Sky Launch, respawn) never show a hole or drop a player.
4. Devices: every screen and HUD state at the three sizes; the touch controls; gamepad focus through every screen; the left handed layout.
5. Accessibility: a script computes the contrast ratio of every pair in `Theme.TextPairs`, of every rarity's `TextOn` color on its `Color`, of every rarity's `NameOnDark` on `Ink` and on `Shade`, and of every text color allowed on `Shade` against the worst case world strip (`08-UI-UX.md` section 10), and compares each with its minimum; UI code takes text colors only through the theme module's three lookups (`08-UI-UX.md` section 2); a search of the client finds no text placed on the scrim; Reduce Motion; no fast flashing.
6. Analytics wired as `10-LIVE-OPS.md` section 9 lists. `LiveConfig`. The restart banner and save.
7. Data: a migration test (a profile saved at schema 1 loads under a test schema 2 with a new field); the autosave timer; a live data store test only if probe P17 showed the service works.
8. Audits by script:
   - **Copy.** Player facing text is every string value in every Config module except the paths in `Game.CopyRules.NotPlayerFacing`, plus every string literal in `src/replicated/Client` that is shown as text. An entry of `NotPlayerFacing` is a path that starts with the module name, split on dots; `*` stands for any one key or list position; the entry skips the value at that path and everything under it. None may hold a character in `BannedCharacters`, a word in `BannedWords` or a phrase in `BannedPhrases`. Words match whole and without case ("better" does not match "bet"): in Luau, lower the text and use the frontier pattern `%f[%a]word%f[%A]`. Typed digits are checked only in the Copy from Config fields (`07-ECONOMY.md` section 9): place and pet names such as a dock number are fine.
   - **Color.** No BasePart, light or UI element whose own color is pure black or pure white. A part that carries a texture, a `SurfaceAppearance` or a `Decal` is skipped: its color comes from the image, and it is judged by eye.
   - Deprecated calls (`CLAUDE.md`), every `while true do` listed with its owner, R15 only.
9. The soak: 30 minutes with the test player's bot playing every system, simulated players filling the server to `Game.MaxPlayers`, and residents on the plots they leave free in turn.

**Gate**

- G16.1 The security table: checklist line, test, result. All pass.
- G16.2 The performance table against `11-ARCHITECTURE.md` section 12: every row measured.
- G16.3 The soak: zero errors, zero warnings that are ours, heartbeat inside budget throughout, memory at the start and the end, no instance leak (counts of `Workspace.Runtime` at minute 5 and minute 30).
- G16.4 Every audit in step 8 with its count of findings at zero.
- G16.5 The device matrix: every screen by three sizes, marked pass. The contrast table: every pair with its ratio and its minimum, none below.
- G16.6 The migration test passes. All suites pass; record the total.

---

## Phase 17 · The quality loop

**Read first:** `13-QUALITY-BAR.md`, `05-ART-DIRECTION.md`, `08-UI-UX.md`.

Run the loop in `13-QUALITY-BAR.md` section 11 exactly as written, with its time limit and its stop rule.

**Gate**

- G17.1 The final score table for every surface in `13-QUALITY-BAR.md` section 2, each with a fresh capture, your verdict and a critic's.
- G17.2 Every surface at 7 or more or marked `Accepted by Brandon`, and either every surface at 9 or more or the time log showing the limit was used.
- G17.3 All suites pass. For everything the loop changed, the gauntlet items that cover it are run now and pass, each recorded with its id. Phase 18 runs the whole gauntlet again.

---

## Phase 18 · Gauntlet and handoff

**Read first:** `15-QA-GAUNTLET.md`, `05-ART-DIRECTION.md` section 14, `09-MONETIZATION.md` section 8, `16-KICKOFF.md`.

**Steps**

1. The listing shots (`05-ART-DIRECTION.md` section 14): stage each one, capture it, judge it, and list it in `marketing/SHOTS.md` with its `stageShot` name. A listing shot aims for 8 and gets the rounds `13-QUALITY-BAR.md` section 12 gives it; after that its score stands as written.
2. Finish `kit/FOR-BRANDON.md`: every human step with its click path, the catalog sheet, the settings he must set, how to export the listing shots, the questionnaire answers the content supports, the balance notes, the launch checklist, and section 7, the five things most worth his eyes. Nothing in that file is left for later.
3. Run every item in `15-QA-GAUNTLET.md` and record the evidence. Steps 1 and 2 come first because the gauntlet checks their results.
4. A last rebuild test: every step of `BuildAll`, counts match.
5. In PROGRESS, in this order: write the evidence for G18.1 to G18.3 under "Gate evidence"; under "Stop notes" write the date, the final score table, the test totals and the list of anything Brandon should look at first; set Phase 18 to done in the phase table; and last of all set the `STATUS:` line to `BUILD COMPLETE`. Remove nothing else. G18.4 is the one gate line whose evidence is not written in PROGRESS: it is your final message.
6. `save_place` with the note "BUILD COMPLETE".
7. `git add -A`, commit, `git push`. This is the last thing you do, and it replaces the usual "after the gate" save, commit and push. Do not write the push result into a file: say it in your final message.

If a session ends between steps 5 and 7, the status already reads `BUILD COMPLETE`. `CLAUDE.md` says what a resume does then: steps 6 and 7 again, which are safe to repeat.

**Gate**

- G18.1 Every gauntlet item is pass with evidence.
- G18.2 `marketing/SHOTS.md` lists every listing shot with its `stageShot` name, your verdict and score. A shot under 8 after its rounds is also named in `kit/FOR-BRANDON.md` section 7. Image files are there too only if probe P7 showed captures can be kept.
- G18.3 `kit/FOR-BRANDON.md` is complete: every section filled, section 7 included.
- G18.4 The place is saved, `git status` shows a clean tree, and your final message states whether the last push succeeded. A failed push does not undo BUILD COMPLETE: say so and name the one command Brandon runs (`git push`). If `save_place` is unavailable, the line passes with "`save_place` unavailable since Phase N" in place of the save: say that in the final message too, with the click path from `kit/FOR-BRANDON.md` section 1.
