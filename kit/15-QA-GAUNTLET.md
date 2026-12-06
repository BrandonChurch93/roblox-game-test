# 15 · QA gauntlet

The last proof before `BUILD COMPLETE`. Run every item in step 3 of Phase 18, on the final build, after the listing shots and `kit/FOR-BRANDON.md` are finished. Start clean: read PROGRESS and this file from disk, call `list_roblox_studios`, stop any playtest, run every step of `BuildAll` once, `save_place`, then start a new playtest. Trust nothing remembered from earlier phases: every item is run again now. Record each under "QA results" in PROGRESS as `pass` with its evidence, or `fail` with what happened. A failed item is fixed, then that item and every item in the same group are run again. An item that five different approaches cannot pass is a blocker, as for a gate line (`14-BUILD-ORDER.md`, Rules for every phase).

Rules:

- Evidence is a test count, a measured number, a console summary, or a shot name with a written verdict. Never "checked".
- Use a fresh profile from the mock store unless the item says otherwise.
- "By bot" means the playtest bot through the test bus. "By input" means the Studio input tools driving the real controls. "By capture" means you looked at the image.
- Phone, tablet and desktop mean 844 by 390, 1180 by 820 and 1920 by 1080.
- An item that depends on a logged fallback (`14-BUILD-ORDER.md`) is run against the fallback and says so.

## A. Build integrity

| # | Must be true | Evidence |
|---|---|---|
| A1 | Everything is committed except the logs this run is writing (`kit/PROGRESS.md`, `kit/FOR-BRANDON.md`, `marketing/SHOTS.md`), and `git status` does not say the branch is behind `origin/main` | Command output |
| A2 | Every script under `ServerScriptService.Source` and `ReplicatedStorage.Source` matches its file on disk | `cksum` of the files on disk against the same checksum of the sources in Studio (`12-STUDIO-WORKFLOW.md` section 4); count of files, zero mismatches |
| A3 | No script exists in the place outside the two synced folders, except engine defaults | `script_grep` and a tree search; list is empty |
| A4 | Every step of `BuildAll` (the asset builders, then the world generators) rebuilds the asset libraries and `Workspace.World` with the same counts as the saved place | Both count tables |
| A5 | Every asset id in the place is in `kit/ASSETS.md`, and every model there was sanitized | A script lists mesh, sound and image ids; zero unknown |
| A6 | All unit suites pass | `TESTS passed=N failed=0` and N |
| A7 | A ten minute playtest of mixed play ends with a clean console | Console summary |
| A8 | No deprecated call, no missing `--!strict` in a logic module, no `while true do` without a listed owner | The audit counts |
| A9 | `Monetization.Enabled` is false and every id in `Config/Monetization` and `Config/Badges` is zero or empty | A script prints the non zero ids; none |
| A10 | The Studio only tools (test bus, client test bus, Gallery, debug overlay) are created only when `RunService:IsStudio()` is true | Code path shown and a grep for their names outside that guard |

## B. First session

| # | Must be true | Evidence |
|---|---|---|
| B1 | From join to control in under 8 seconds in Studio | Measured |
| B2 | The player spawns on their own plot facing the park, with the home, the yard and the street streamed in | Capture |
| B3 | Egg in hand within `Balance.FirstSession.EggInHandSeconds` of spawn, following only the guide | Bot or input, time |
| B4 | First pet earning within `Balance.FirstSession.FirstPetEarningSeconds` | Time |
| B5 | Driving the Bean within `Balance.FirstSession.DrivingSeconds` | Time |
| B6 | District 2 reached within `Balance.FirstSession.SecondDistrictSeconds` | Time |
| B7 | Tutorial steps 1 to 8 each complete and each log their funnel event once | Event log |
| B8 | With the guide switched off in Settings, no marker or line appears and nothing is blocked | Capture and bot |
| B9 | The Next goal chip names an affordable next step at minutes 1, 5 and 15 | Three readings through the client bus |
| B10 | Nothing in the first ten minutes opens a purchase prompt or a shop by itself | Bot log |

## C. Core loop in every district

Run C1 to C6 once per district, 1 to 9. Use the bus to set Sprint, Rank and a car that meets the district's needs.

| # | Must be true | Evidence |
|---|---|---|
| C1 | Every nest holds the day egg by day and the night egg by night, and refills after `Balance.NestRespawnSeconds` | Counts and a measured refill |
| C2 | A grab works at range and is refused out of range, over capacity and on an empty nest | Reason codes |
| C3 | Every guardian of the district alerts, chases a carrier, bonks at `GuardianTouchStuds`, gives up at the leash, and from district 5 lunges | Measured times |
| C4 | A getaway at the recommended Sprint level succeeds by bot at least four times in five | Tally |
| C5 | Delivery on foot and by trunk moves eggs to the inventory | State before and after |
| C6 | Each of the district's four eggs hatches into a pet from its own odds table; 2,000 forced hatches of the day egg produce every pet in the table at least once except those under 0.1 percent | Tally by pet |
| C7 | Reach rises only on a first hatch of a district egg the player got themselves, and income is capped by Reach | Two scenarios |
| C8 | The first egg ever is instant; later eggs take `Eggs.ById[id].HatchSeconds` adjusted by the upgrade, the pass flag and rain | Four measured timers |
| C9 | A timer keeps running across leave and rejoin | Round trip |
| C10 | Full storage blocks the next reveal with the prompt; a full egg inventory sells overflow with a toast | Captures |
| C11 | Fusing `Finishes.FuseCount` matching pets gives the next finish and drops auras; mismatched, Bonded and favorite pets are refused; the result carries the strongest `Paid` mark of its inputs | Test output |
| C12 | Selling pays the formula; Bonded pets and favorites cannot be sold | Expected and paid |

## D. Economy

| # | Must be true | Evidence |
|---|---|---|
| D1 | Every formula suite reproduces `data/test-vectors.json` | Suite counts |
| D2 | Income per second on the HUD equals the sum computed from the profile, for five mixed profiles | Five pairs |
| D3 | Every cash and gem change in a 20 minute bot run appears in the economy log with a named source or sink, and the log sums to the wallet | Totals |
| D4 | Welcome Back pays the formula for 1 hour, for more than the cap, and for a member | Three pairs |
| D5 | Every purchase with cash or gems is refused when short, leaves the wallet unchanged, and tells the client how much more is needed | Reason codes |
| D6 | The number format matches the vectors everywhere it shows: wallet, prices, income, leaderboards | Captures of four values |
| D7 | Prices and rewards on screen equal Config for ten spot checks across homes, cars, treadmills, upgrades and cosmetics | Ten pairs |
| D8 | The bot run of G8.2 was repeated on the final build and its three times are recorded next to the simulation | Times |

## E. Homes and showcase

| # | Must be true | Evidence |
|---|---|---|
| E1 | Every tier in `Homes.Tiers` can be bought in order with the cash and Rank it needs, and the home swaps with pets kept in matching slots | Bot log |
| E2 | Interior slots, stands, incubators and cars on show (`GarageSlots`) equal `Homes.Tiers` for every tier | Table |
| E3 | Paint and decor change the home, persist, and show to other players | Round trip and public state |
| E4 | Go Home respects its cooldown and its refusals | Reason codes |
| E5 | No home has a bedroom or a bathroom; interiors are a pet lounge, a living room and a trophy wall | Capture of each tier inside |
| E6 | The showcase bonus applies only on stands | Income before and after a move |

## F. Vehicles

| # | Must be true | Evidence |
|---|---|---|
| F1 | Telemetry: all ten tests for `bean`, `sandpiper`, `gull_gt`, `vortex`, `bay_legend` | The table |
| F2 | Every car in `Config/Vehicles` spawns, seats a driver, drives 300 studs and stops | Bot tally against `Vehicles.TotalCount` |
| F3 | Every car's top speed on the strip is within 3 percent of Config | Table |
| F4 | For one car of each class that has nitro: it raises top speed by `Vehicles.NitroSpeedBonus`, lasts `NitroSeconds`, and refills in `NitroRechargeSeconds`. A car whose `NitroSeconds` is zero shows no nitro bar and ignores the input | Measured |
| F5 | No car can enter a habitat; no car collides with another player's car or character | Bot |
| F6 | A flipped car rights itself; a car in deep water or out of bounds returns to a road | Three cases |
| F7 | The server stops a car that reports impossible travel | Violation log |
| F8 | Every Speed Gate opens for a qualifying car and Rank, stays open, and keeps locked players out. For `cloud`, the Sky Launch cradle is what keeps them out | One row per entry of `World.Gates` |
| F9 | The Sky Launch and the Cloud Slide carry a car and its passengers both ways | Bot |
| F10 | Keyboard, gamepad mapping and touch controls all drive the car | Input run for keyboard; mapping table and touch capture |
| F11 | Paint color applies and costs nothing. Finish, rims, underglow, horn and trail each apply, cost their `GemPrice` once (a zero price costs nothing), and persist per car | Round trip |

## G. Rivalry

| # | Must be true | Evidence |
|---|---|---|
| G1 | The scenarios of gate lines G10.1 to G10.8 pass on the final build | Eight results |
| G2 | A snatch of a pet at or above `SnatchAnnounceMinRarity` is announced; below it is not | Feed log |
| G3 | The rescue bounty equals the formula in `07-ECONOMY.md` section 6, with and without the Bay Patrol `BountyBonus` | Expected and paid |
| G4 | A resident's stolen pet respawns after its time and the same resident cannot be revisited early | Measured |
| G5 | With `Game.MaxPlayers` players (the test player and simulated ones), every plot has a player; when one leaves, a resident moves in | Plot table before and after |
| G6 | The copy audit (M1) finds nothing in rivalry text | Audit count |

## H. City life

| # | Must be true | Evidence |
|---|---|---|
| H1 | Every job in `Config/Jobs` completes by bot and pays the formula | Expected and paid |
| H2 | Par time, speed bonus and streak follow Config | One delivery under par, one over |
| H3 | Every route in `Races.Routes` runs by bot; medals follow `Races.MedalPace`; a missed checkpoint ends the run | One result per route |
| H4 | First time medal rewards pay once | Second run pays nothing |
| H5 | Each role: the tag shows, the perk's number applies, the car is granted in the role and removed out of it | One row per role |
| H6 | Each mastery pet is granted once at its goal | One row per role that has one |
| H7 | Traffic and pedestrians never block a job or race path for longer than 3 seconds | Bot log |
| H8 | The reaction wheel shows each icon in `Theme.Reactions` above the head for `Theme.ReactionSeconds` | Capture |

## I. Weather and events

| # | Must be true | Evidence |
|---|---|---|
| I1 | The day and night cycle lasts `DayLengthMinutes` plus `NightLengthMinutes`, and two servers started at different times would agree on the clock (compute from two start times) | Numbers |
| I2 | Dawn and dusk switch nests, lamps, windows and music | Captures at both |
| I3 | Each weather: its look, its sound, its play effect | Five rows |
| I4 | Each city event runs alone with one player and pays | Five rows |
| I5 | The schedule test of G13.4 on the final build | Timeline |
| I6 | Nothing is ever lost to raccoons | The hideout scenario |
| I7 | Night is readable: a guardian, a nest and the road are clear in a phone size capture at ClockTime 0 in every district | One capture per district |

## J. Long game

| # | Must be true | Evidence |
|---|---|---|
| J1 | Rank up 1 through 3 by bot: costs, keeps, resets, gems, titles | Data diffs |
| J2 | Rank gates: every district and every home tier whose `MinRank` is above zero refuses below that Rank | Reason codes |
| J3 | Quests draw, progress, reset and pay as Config says | Test output |
| J4 | The Bay Pass pays every tier on both tracks once, with XP alone and no tier skip. In a second run with the tier skip, the `tokens` and `potion_luck` rewards of added tiers wait for the XP (G14.3) | Claim log: two rewards per tier of `Season.Tiers`; the waiting list of the second run |
| J5 | Daily rewards, playtime gifts and codes pay once each; a used code is refused | Logs |
| J6 | Every title unlock kind and badge trigger kind fires at its threshold | Test output |
| J7 | Every stat in `Config/Stats` counted at least once during the gauntlet run and matches its row | Stat table |
| J8 | Trading passes the scenarios of G14.5 | Results |
| J9 | Index: every district page shows one entry per pet in `Pets.ByDistrict[id]`; milestones pay once; bonuses apply to cash and luck | Captures and state |
| J10 | Leaderboards show the boards in `Config/Stats` and refresh no more often than the limit | Write log |

## K. Monetization (off, proven by test hooks)

| # | Must be true | Evidence |
|---|---|---|
| K1 | The grant table of G15.1 on the final build | The table |
| K2 | The receipt rules of G15.2 | Results |
| K3 | The restricted player rules of G15.3 | Results |
| K4 | The `Paid` marks of G15.4 | Results |
| K5 | Paid eggs show Details with every outcome, summing to 100, plus finish and size chances, before any buy button can be pressed | Capture and a sum |
| K6 | With a bought luck source active, Details shows the adjusted odds, and they equal the vectors for that luck | Capture and comparison |
| K7 | Every price on a button comes from Roblox at run time or reads "Coming soon"; no Robux number is typed in code or Config copy | Grep |
| K8 | No countdown that restarts, no pressure words (the copy audit, M1), no pulsing Shop button, no offer on join | Audit count and a two minute idle capture |
| K9 | The membership is offered only when the eligibility flag is true; its lapse removes ongoing benefits and keeps the granted items | Two scenarios |
| K10 | Gifts: refused when the receiver already owns the pass; granted and recorded when not | Two scenarios |
| K11 | The catalog sheet in `kit/FOR-BRANDON.md` section 4, written from `printCatalog`, lists every pass, product and the membership with filled names and descriptions and reference prices | Row count against Config |

## L. Interface

| # | Must be true | Evidence |
|---|---|---|
| L1 | Every screen and overlay in `08-UI-UX.md` section 6 opens and closes by its key, by the rail or menu, and by gamepad | Matrix |
| L2 | Every screen at phone, tablet and desktop: no clipped or overlapping text, nothing under the safe area, targets at least `Layout.TouchTargetMin` | Capture matrix |
| L3 | The HUD in each state (on foot, carrying, driving, job, race, event, on plot) at the three sizes | Capture matrix |
| L4 | The touch HUD stays clear of the thumbstick and the jump button | Capture |
| L5 | Every empty state shows its line and points somewhere | Captures |
| L6 | A request that the server never answers shows busy, then fails with a line after `Theme.RequestTimeoutSeconds` and can be retried (block one remote through the bus) | Capture |
| L7 | Reduce Motion removes springs, shakes and big flashes | Before and after |
| L8 | Every pair in `Theme.TextPairs`, every rarity's `TextOn` on its fill, every rarity's `NameOnDark` on `Ink` and `Shade`, and every text color allowed on a world strip at its worst case, meets its minimum (`08-UI-UX.md` section 10). No text sits on the scrim | The contrast table |
| L9 | Every glyph name in `08-UI-UX.md` section 4 renders | Sheet |
| L10 | The game is fully playable with no typed chat: finish B3 to B6 with chat disabled | Bot |

## M. Words and content

| # | Must be true | Evidence |
|---|---|---|
| M1 | The copy audit of `14-BUILD-ORDER.md` Phase 16 step 8 finds nothing: no character, word or phrase from `Game.CopyRules` in any player facing string | Count of strings checked; zero findings |
| M2 | No typed digit in the Copy from Config fields; every placeholder filled (`07-ECONOMY.md` section 9) | Test output |
| M3 | No model name or version string anywhere a player can read | Zero |
| M4 | The game name appears only through `Game.Name` | Grep for the working title in `src/`; one hit |
| M5 | No bar, club, casino, slot machine, bedroom or bathroom anywhere in the world; no weapon but the Bonker; no health or damage | A written walk through of every zone and building list |
| M6 | No player typed text is shown to another player; the code box is the only text field | List of every `TextBox` in the client |
| M7 | Residents and pedestrians read as NPCs: the tag, the look, no player like names | Captures |
| M8 | Every sign in the world is spelled right and uses the game font | Capture review by zone |

## N. Performance, data and safety

| # | Must be true | Evidence |
|---|---|---|
| N1 | Every row of `11-ARCHITECTURE.md` section 12 measured on the final build and inside budget | The table |
| N2 | The 30 minute soak on the final build: zero errors, steady heartbeat, no instance leak | Numbers |
| N3 | The data round trip of a profile that owns one of everything | Field count compared |
| N4 | A forced load failure kicks and saves nothing; a forced save failure retries and is logged | Two scenarios |
| N5 | The migration test | Result |
| N6 | The security table of G16.1 on the final build | The table |
| N7 | Every remote has a schema, a rate limit and at least one rejection test | Count of remotes and tests |
| N8 | Far moves (Go Home, each station, the Sky Launch, respawn) land on streamed ground every time in ten tries each | Tally |
| N9 | Only R15 characters; the color audit of `14-BUILD-ORDER.md` Phase 16 step 8 finds nothing | Audit counts |

## O. Quality and handoff

| # | Must be true | Evidence |
|---|---|---|
| O1 | Every surface in `13-QUALITY-BAR.md` section 2 has a final score of 7 or more, or is marked `Accepted by Brandon`, with a capture, your verdict and a critic's | The score table |
| O2 | The W shots at their times, final versions, saved or described | List |
| O3 | W33 matches `reference/world-map.jpg` | Verdict |
| O4 | `marketing/SHOTS.md` lists three icon shots and ten thumbnail shots, each staged without HUD by its `stageShot` name, captured and judged | The shot list |
| O5 | `kit/FOR-BRANDON.md` is complete: every one of its numbered sections is filled in, section 7 included, and no "Builder fills this" note is left unanswered | Section list |
| O6 | `kit/PROGRESS.md` has evidence for every gate line of Phases 0 to 17. A quality line may read "carried: <surface>" only if that surface is in the final score table at 7 or more, or `Accepted by Brandon`. Phase 18's own lines are written after the gauntlet | A script or a read through lists gate ids without evidence; none |
| O7 | Saving and pushing are tried now: `save_place` with the note "gauntlet", and a `git push` of the last commit. Both results are recorded. This item passes when both work. It also passes with "`save_place` unavailable since Phase N" when that is already the first item of `kit/FOR-BRANDON.md` section 1, and with a failed push when its output is recorded: a push is never a blocker. The final save and push come after this, in Phase 18 | Tool result and command output |
