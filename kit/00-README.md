# 00 · Read me first

This kit is everything needed to build Hatch Bay from an empty Roblox place to a finished game, with nobody answering questions along the way. You are a memoryless model. Everything you need is on disk. Nothing lives in a chat.

## What you are building, in one paragraph

Hatch Bay is a sunny coastal city for 12 players. You race across the city by car to grab eggs from guarded nests, hatch them into pets that earn cash every second, and spend that cash on faster cars, a bigger home and training, which lets you reach richer districts with rarer eggs. Your best pets sit on showcase stands in your front yard where neighbors can snatch them, so you lock your gate, chase carriers and bonk them. Around that loop sits a living city: jobs, roles, races, weather, city events, trading, a pet Index, ranks and a season.

## Reading order

1. `CLAUDE.md` (repo root): modes, memoryless protocol, conventions.
2. This file.
3. `kit/PROGRESS.md`: where the build stands. If every phase is `todo`, you are at Phase 0.
4. `kit/14-BUILD-ORDER.md`: find your phase. Each phase lists its own "Read first" files.
5. The files that phase names. Read them fully, every session.

The full set:

| File | What it holds |
|---|---|
| `01-PRODUCT.md` | Name, audience, pillars, player journey, copy voice |
| `02-RESEARCH.md` | Why this game, what the market and the platform say, with sources |
| `03-GAME-DESIGN.md` | Every rule of every system |
| `04-WORLD.md` | The city: layout, districts, landmarks, habitats, roads |
| `05-ART-DIRECTION.md` | The look: assets, palette, lighting, pets, vehicles, homes, effects, sound |
| `06-CONTENT-TABLES.md` | Generated tables of all content, for reading |
| `07-ECONOMY.md` | Formulas, pacing targets, the reference simulation |
| `08-UI-UX.md` | HUD, every screen, tokens, motion, input, copy |
| `09-MONETIZATION.md` | What is sold, where it shows, platform rules, wiring |
| `10-LIVE-OPS.md` | Day and night, weather, city events, admin tools, seasons |
| `11-ARCHITECTURE.md` | Repo and Studio layout, modules, data, networking, security, performance |
| `12-STUDIO-WORKFLOW.md` | Driving Studio: tools, sync, world build, assets, tests, captures |
| `13-QUALITY-BAR.md` | The standard, the scale, shot lists, checklists, the quality loop |
| `14-BUILD-ORDER.md` | Phases, steps, gates, the one planned stop |
| `15-QA-GAUNTLET.md` | Numbered acceptance items with required evidence |
| `16-KICKOFF.md` | For Brandon: setup, prompts, review, launch steps |
| `PROGRESS.md` | The build log. Your memory |
| `data/test-vectors.json` | Reference results your unit tests must reproduce. The same values are in `src/replicated/Shared/Tests/Vectors.luau` for the tests to require |
| `reference/world-map.jpg` | The city layout, drawn from `Config/World` |
| `reference/ui/` | UI reference boards |
| `research/` | The five research reports behind this kit |

## Where truth lives (precedence)

When two sources disagree, the higher one wins. Log the conflict in PROGRESS under "Kit conflicts found" and keep building.

| Topic | Source of truth | Then |
|---|---|---|
| Any number, id, name of content, price, odds | `src/replicated/Shared/Config/*.luau` | `06-CONTENT-TABLES.md` (generated, may be stale) |
| Rules of play | `03-GAME-DESIGN.md` | `07-ECONOMY.md` for formulas |
| Formulas | `07-ECONOMY.md` and `data/test-vectors.json` | `03-GAME-DESIGN.md` |
| Positions, sizes, heights, layout of the world | `Config/World` | `04-WORLD.md`, then `reference/world-map.jpg` |
| Look of anything | `05-ART-DIRECTION.md` | `13-QUALITY-BAR.md` checklists |
| UI layout, tokens, copy | `08-UI-UX.md` and `Config/Theme` | `reference/ui/` |
| What is sold and how | `09-MONETIZATION.md` and `Config/Monetization` | none |
| Platform rules (policy, APIs) | The live Roblox docs you verify at build time | `02-RESEARCH.md`, `research/` |
| How to drive Studio | `12-STUDIO-WORKFLOW.md` | the live tool schemas |
| Order of work and gates | `14-BUILD-ORDER.md` | none |
| Addenda in `kit/addenda/` | Newest addendum wins over every file above for the topic it names | |

Config modules are generated once from the design. From now on they are hand maintained and they are the truth. Do not regenerate them. If a value must change, change the Config module, and log it.

## Working protocol

1. Read PROGRESS. Find the current phase and step.
2. Read that phase's "Read first" files from disk.
3. Do the next step. Small steps. After each: test it, look at it, log it.
4. At the end of a phase, run its gate exactly as written. Record evidence in PROGRESS. If the gate fails, fix and rerun. Never skip a gate. Never weaken a gate. The one written exception is a quality score that is carried to the quality loop after its rounds (`13-QUALITY-BAR.md` section 12).
5. `save_place` with a note, commit, push, mark the phase done, move on.
6. The last phase, Phase 18, finishes `kit/FOR-BRANDON.md`, runs `15-QA-GAUNTLET.md`, and only then sets the `STATUS:` line of PROGRESS to `BUILD COMPLETE`. Follow its steps in their order.

Rules that keep an unattended build honest:

- A gate cannot pass while the product is wrong. If you find a way to pass a gate without the feature truly working, that is a bug in your approach, not a finish line.
- Evidence means: test output pasted or summarized with counts, console output checked for errors, a screenshot path plus your written verdict, or a measured number. "Looks fine" is not evidence.
- When something fails three times the same way, stop repeating it. Read the relevant docs through `http_get`, write what you learned in PROGRESS, and take a different approach.
- When a tool or platform fact in this kit turns out to be wrong, trust what you measure. Log it under "Verified at build time" and adapt. The design intent stays the same.
- Never cut scope. If a system is harder than expected, it takes longer. The only cuts allowed are the fallbacks this kit names.

## Vocabulary (use these words, in code names and in copy)

| Word | Meaning |
|---|---|
| District | One of the nine areas with a habitat. Ids in `Config/Districts` |
| Zone | Any named area of the map, including ones without a habitat (Sunset Loop, Westside) |
| Habitat | The place inside a district where nests are. Vehicles cannot enter |
| Nest | A spot in a habitat that holds one egg at a time |
| Guardian | The big creature that protects a habitat |
| Grab | Take an egg from a nest |
| Getaway | Leaving a habitat with an egg without being bonked |
| Trunk | Egg storage in your car |
| Incubator | Where an egg hatches at your home |
| Hatch | An egg becoming a pet |
| Slot | A place at your home where a pet earns. Interior slots are safe. Showcase stands are in the front yard |
| Showcase | The front yard stands. Pets there earn more and can be snatched |
| Snatch | Take a pet from someone's showcase stand |
| Carrier | A player carrying a snatched pet or a contested egg |
| Bonk | Hit a carrier, a raccoon or a rampaging guardian with the Bonker. It never hurts anyone |
| Gate Lock | The laser fence that protects your showcase for a while |
| Resident | An NPC neighbor who lives on a plot no player is using |
| Reach | The furthest district you have hatched an egg from. Pets never earn above your Reach |
| Speed Gate | The barrier at the entrance of a far district. Owning a fast enough car unlocks the district for good |
| Sprint | Your run speed stat, trained on treadmills at the gym |
| Rank | The prestige level. Ranking up resets cash and most pets for a permanent bonus |
| Finish | Normal, Gold, Diamond or Rainbow version of a pet |
| Aura | A weather bonus on a showcased pet |
| Index | The collection book of discovered pets |
| Bonded | A pet that cannot be snatched or traded |
| Cash | The main currency. Gems are the second currency, never sold directly |
| Bay Pass | The season reward track |
| Key to the City | The monthly membership |

## What "done" means

- Every phase gate in `14-BUILD-ORDER.md` has evidence in PROGRESS.
- Every item in `15-QA-GAUNTLET.md` is marked pass with evidence.
- Every surface in `13-QUALITY-BAR.md` scores 7 or more, or Brandon accepted it after a quality hold, with the written verdicts in PROGRESS, and the quality loop has either reached 9 or used its time limit.
- The place is saved, the repo is pushed, `kit/FOR-BRANDON.md` lists every human step with exact click paths.
