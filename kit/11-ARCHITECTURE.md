# 11 · Architecture

How the game is put together: files, modules, data, networking, security, tests, budgets. Decisions here are made; where a platform fact must be checked first, it says "verify at build time".

## 1. Repo layout

```
CLAUDE.md, README.md, .claude/, docs/, licenses/
kit/                              the build kit and the build log
marketing/                        SHOTS.md, the staged listing shots (made at the end)
src/
  server/                         syncs to ServerScriptService.Source
    Main.server.luau              the only server Script (RunContext Server)
    Services/                     one ModuleScript per service
    Build/                        world and asset generators, run in the Edit datamodel
    SyncProbe.luau                the sync check file, rewritten by the check, never deleted
    Tests/                        server side unit tests
    Packages/ProfileStore.luau    vendored, do not edit
  replicated/                     syncs to ReplicatedStorage.Source
    Client/
      Main.client.luau            the only client Script (RunContext Client)
      Controllers/                one ModuleScript per controller
      UI/Components, UI/Screens, UI/Glyph.luau, UI/Hud
    Shared/
      Config/                     constants, the single source of truth
      Types.luau, Net.luau, Formulas.luau, Format.luau, Copy.luau, Zones.luau, Signal.luau, Trove.luau, Spring.luau, Log.luau
      Tests/                      tests for shared pure modules
```

Synced folders hold only scripts and folders. Models, sounds, UI templates and other instances live in `ReplicatedStorage.Assets` and `ServerStorage.Assets`, made by the generators. Scripts never carry tags or attributes.

## 2. Studio layout

| Place | Holds |
|---|---|
| `ServerScriptService.Source` | The synced server code |
| `ReplicatedStorage.Source` | The synced client and shared code |
| `ReplicatedStorage.Assets` | Templates clients need: `Pets`, `Eggs`, `Vehicles`, `Vfx`, `Sounds`, `Props` |
| `ServerStorage.Assets` | Templates only the server clones: `Homes`, `Guardians`, `Residents`, `Raccoon`, `EventProps` |
| `ReplicatedStorage.Remotes` | Created by the server at boot |
| `Workspace.World`, `Workspace.Plots`, `Workspace.Runtime` | `04-WORLD.md` section 11 |
| `StarterGui` | Empty. All UI is created by client code |
| `StarterPlayer` | Default character scripts. No custom LocalScripts |

## 3. Boot and module lifecycle

- `Main.server.luau` requires every service, calls `init()` on each in a fixed order, then `start()` on each. `init` may only set up its own state and read Config. `start` may talk to other services and connect signals.
- `Main.client.luau` does the same for controllers, after `game:IsLoaded()` and after the first state snapshot arrives.
- Services and controllers are plain tables. No framework dependency.
- A failed `init` or `start` is logged with the module name and stops the boot loudly in Studio. In a live server it logs and continues with the rest.

## 4. Server services

| Service | Owns |
|---|---|
| `DataService` | ProfileStore sessions, the data template, migrations, autosave, release on leave |
| `StateService` | The per player state table and its replication to that client; public state for all clients |
| `PolicyFlags` | Policy flags per player from Roblox's PolicyService, retry, restricted by default until known |
| `ClockService` | Game clock, day and night, server time, dawn and dusk signals |
| `ZoneService` | Which zone each player is in (list order, first match; no match keeps the last zone), district access checks, returns locked players to the gate |
| `PlotService` | Plot assignment, home placement by tier and style, residents moving in and out |
| `EconomyService` | The only place cash, gems and tokens change. Income ticks. Logs economy events |
| `EggService` | Nests, refills, Golden nests, grabbing, carrying, trunk, delivery, egg inventory, selling |
| `IncubatorService` | Incubators, timers, reveals, the rolls |
| `PetService` | Pet records, slots, storage, fusing, selling, favorites, followers, auras, Index |
| `GuardianService` | Guardian simulation and bonks |
| `ShowcaseService` | Snatching, carriers, bonks on carriers, Gate Lock, revenge, bounties |
| `ResidentService` | Resident homes, their pets, lock cycle, chase |
| `VehicleService` | Ownership, spawn, valet, seats, validation, Speed Gates, cosmetics |
| `SprintService` | Sprint XP, treadmills, walk speed |
| `UpgradeService` | Egg Lab upgrades and their effects |
| `RoleService` | Roles, role vehicles, mastery |
| `JobService` | The four jobs |
| `RaceService` | Time trials and the Grand Prix |
| `RankService` | Rank up |
| `QuestService`, `SeasonService`, `RewardService` | Quests, Bay Pass, daily, playtime, Index milestones, codes, titles, badges |
| `WeatherService`, `CityEventService` | `10-LIVE-OPS.md` |
| `TradeService` | Trading |
| `LeaderboardService` | Ordered stores, cached boards |
| `MonetizationService` | `09-MONETIZATION.md` |
| `AnalyticsHub` | Funnel, economy and custom events |
| `AdminService` | Admin actions and the test bus |
| `LiveConfig` | `10-LIVE-OPS.md` section 5 |
| `AntiExploit` | Movement and rate checks, violation log |

## 5. Client controllers

`StateController` (state mirror and change signals), `UIController` (screen stack, scale, input contexts), `HudController`, one screen module per screen in `08-UI-UX.md`, `InputController`, `CameraController` (follow, drive, reveal, photo), `VehicleController` (the driving simulation for the local car), `PetRenderer` (builds and animates all visible pets from state), `EggRenderer`, `GuardianRenderer`, `ResidentRenderer`, `HomeFx` (lit windows, gate beams, incubator rings), `WorldFx` (lamps, signs, zone grading), `WeatherFx`, `EventFx`, `AmbientLife` (traffic, pedestrians, birds, boats), `AudioController`, `TutorialController`, `NotificationController`, `MinimapController`, `NameplateController`.

## 6. Networking

- `Shared/Net.luau` declares every remote by name with its direction, argument schema and rate limit. The server creates them under `ReplicatedStorage.Remotes` at boot. Nothing else creates remotes.
- Clients send **intents** ("grab nest 4", "place pet uid in showcase 2"). They never send results, amounts or positions the server can compute.
- Every server handler, in this order: check the rate limit, check argument types and ranges, check the player's state allows it, check distance to the thing being used against the server's own positions, then act. A failed check returns a reason code the client can show.
- Default rate limit: 10 calls per second per remote per player, lower where it makes sense (purchases, trades, rank up: 2 per second). Over the limit: drop and count. `AntiExploit` logs counts.
- Use `RemoteFunction` only client to server for requests that need an answer. The server never invokes a client.
- Use `UnreliableRemoteEvent` for guardian, resident and raccoon position updates (10 Hz, under 900 bytes per packet) and for nothing that must arrive.
- Remote names and reason codes are constants in `Net.luau`.

## 7. State replication

- **Private state**: one table per player (cash, gems, pets, eggs, incubators, vehicles, quests and so on). `StateService.set(player, path, value)` changes it and queues a patch. Patches for a player are sent together once per frame. The client applies them and fires change signals by path. On join the client gets a full snapshot.
- **Public state**: what other players need: name, role, title, Rank, VIP and member flags, home tier and style, showcase pets (id, finish, size, auras, safe until), followers, active car and its look, carrier status. Sent to all clients through one channel with per player patches.
- **World state**: nests (which have eggs and of what kind), weather, city event, clock offset, server boosts. One channel.
- Clients never read another player's private state.
- Pets are not Instances on the server. The server holds records. Each client builds pet models for plots it has streamed in and for followers near it, from public state. Showcase stands and interior slot pads are server parts, so snatching targets something the server owns.

## 8. Player data

Stored with ProfileStore under `Game.DataStoreName`, key `"p_" .. UserId`. The template (write it in `DataService` with exact types in `Shared/Types.luau`):

```
SchemaVersion, CreatedAt, LastSeenAt
Cash, Gems, LifetimeCash, Rank, Reach
UnlockedDistricts = { [districtId] = true }
Home = { Tier, Style, Wall, Trim, Decor, OwnedDecor = {}, ExtraStands }
Sprint = { Level, Xp, Treadmill }
Upgrades = { [upgradeId] = level }
Pets = { [uid] = { Id, Finish, Size, Auras = {}, Favorite, Bonded, Paid, Origin, HatchedAt, Slot } }
    Paid is set once, at the hatch or the fuse, and never changes (03-GAME-DESIGN.md sections 7 and 9)
    Slot is nil (storage) or { Kind = "interior" | "showcase", Index }
PetStorageExtra, Followers = { uid, ... }
Eggs = { [eggId] = { Free, Paid } }
Incubators = { { EggId, Paid, StartedAt, Duration } | false, ... }
Trunk = { [eggId] = count }             grabbed eggs only: an egg bought with Robux goes straight to the inventory and never enters the trunk
Vehicles = { Active, Owned = { [vehicleId] = { Paint, Finish, Rims, Underglow, Horn, Trail } } }
Cosmetics = { PaintFinishes, Rims, Underglow, Horns, Trails, Titles, ActiveTitle }
    Titles holds only granted titles (unlock kinds season_reward and membership_once); the rest are worked out from data
Role, RoleStats = { [metric] = count }, RoleMasteryClaimed = { [roleId] = true }
Index = { [petId] = true }, IndexClaimed = { [count] = true }
Stats = { [statId] = number }             the lifetime counters listed in Config/Stats
Quests = { DailyKey, Daily = { { Id, Tier, Progress, Claimed } }, WeeklyKey, Weekly = { ... } }
Seasons = { [seasonId] = { Xp, BoughtTiers, Premium, ClaimedFree = {}, ClaimedPremium = {}, Tokens, XpDayKey, XpToday } }
    Xp is earned only. BoughtTiers counts tiers added by the tier skip (09-MONETIZATION.md section 5)
Daily = { Streak, LastClaimAt, VipLastClaimAt }, MemberChestDayKey, PlaytimeSeconds, DaysPlayed, LastDayKey
Races = { [routeId] = { BestTime, Medal } }
Boosts = { [kind] = secondsLeft }, Potions = { luck = count }, BossTokens
Purchases = { ReceiptIds = {}, ProductCounts = {}, GiftedPasses = {}, StarterPack, MemberGranted }
BadgesAwarded = { [badgeId] = true }
Codes = { [code] = true }
Trades = { last entries }
Settings = { ... }, Tutorial = { Step, Done }, NewsSeen
SavedIncome                                income per second at last save, for Welcome Back
```

Rules:

- Only plain tables, strings, numbers and booleans. Ids are Config ids. Times are numbers.
- `DataService` loads with `StartSessionAsync`, calls `Reconcile`, runs migrations by `SchemaVersion`, and ends the session on leave and on server close. If a session cannot start, the player is kicked with a calm message; default data is never saved over a failed load.
- In Studio, when `Game.UseMockStoreInStudio` is true, use ProfileStore's mock store so tests never touch live data.
- Pet uids are short unique strings made on the server.
- Config ids are never renamed. Removing content later means a migration.
- Leaderboards (`Config/Stats.Leaderboards`) use ordered data stores written at most once per player every `Balance.LeaderboardRefreshSeconds` and read into a cache at the same interval. Ordered stores hold integers only, and cash grows past what an integer can hold: store cash boards as `math.floor(math.log10(value + 1) * 1000000)` and turn the number back for display. Store race times in milliseconds and read that board in ascending order. In Studio with the mock store, leaderboards use an in memory list with the same interface.
- Cash and income are plain Luau numbers (doubles). Late game values pass 2^53 and lose single unit precision. That is expected: never compare cash for exact equality, and always show it through the number format.
- Budget check: verify the current data store request limits at build time and keep steady use under a quarter of them for a full server.

## 9. Runtime world

- **Plots**: `PlotService` clones the home model for the owner's tier and style from `ServerStorage.Assets.Homes` into `Workspace.Runtime.Homes`, pivots it to the plot, and tags its stands, pads, incubators, gate and mailbox with the plot index. Homes are atomic streaming models.
- **Eggs in nests** are server parts cloned from `ReplicatedStorage.Assets.Eggs`.
- **Guardians, residents, raccoons**: the server keeps a small record per entity (position, facing, state, target) and steps it on a fixed timer. Each has one anchored root part in `Workspace.Runtime` that the server moves, so streaming and distance checks work. Clients attach the visual model to it and animate. No Humanoids.
- **Movement for server entities**: straight line steering with simple obstacle avoidance inside their small arenas. Use `PathfindingService` only for raccoons and residents crossing the Loop, with paths computed once and cached per start and goal pair.
- **Zones**: `Shared/Zones.luau` answers "which zone is this position in" from `Config/World.Zones` with plain math, on both sides, testing the list in order and returning the first match or nil. `ZoneService` keeps each player's last zone for the nil case (`04-WORLD.md` section 3). No touch events.
- **Streaming**: verify and set the Workspace streaming properties in section 14. Use `Player:RequestStreamAroundAsync` before moving a player far (Go Home, stations, the Sky Launch, respawn).

## 10. Vehicles

Decision: classic network ownership with a custom arcade simulation on the driver's client, validated by the server. Server Authority mode is not used in v1: it is new, it changes how every system must be written, and it has open limits around animation and emotes. Leave `Workspace.AuthorityMode` at its default and record its value.

- A car is a model with an invisible `Chassis` part that carries all mass, the visual body welded to it, four wheel attachments, a `VehicleSeat` or `Seat` for the driver and seats for passengers. Wheels are visual only.
- When a driver sits, the server gives them network ownership of the chassis. When they leave, ownership returns to the server and the car is anchored after it stops.
- `VehicleController` runs the simulation for the local player's car in a fixed step before physics:
  - **Suspension**: four downward raycasts from the wheel attachments. A spring and damper force at each grounded wheel.
  - **Drive**: a force along the car's forward axis that brings forward speed to the throttle target. Acceleration is `TopSpeed / AccelSeconds`. Top speed is `TopSpeed`, times `1 + NitroSpeedBonus` while boosting.
  - **Grip**: at each grounded wheel, a force against sideways velocity scaled by `Handling`. The handbrake lowers rear grip. Rain multiplies grip by `Events.RainGripFactor`.
  - **Steering**: front steer angle shrinks as speed rises so high speed is stable.
  - **Stability**: low center of mass, a gentle torque toward upright in the air, angular damping.
  - **Collisions**: the chassis collides with the world. Player cars use a collision group that ignores other players' characters and cars.
- Tuning constants go in a `Config/VehiclePhysics` module you create. Per car values come only from `Config/Vehicles`.
- **Server validation**: every half second the server compares each driven car's travel with what its top speed allows times `Balance.VehicleSpeedTolerance`, and checks it stayed in bounds and out of habitats and locked districts. On a violation it takes ownership back, stops the car and returns it to the last valid position.
- **Camera**: a spring follow camera behind and above the car, field of view widening with speed, a look back key.
- **Telemetry tests** (must pass for `bean`, `sandpiper`, `gull_gt`, `vortex` and `bay_legend` on a flat generated test strip):

| Test | Pass when |
|---|---|
| Launch | Reaches 95 percent of `TopSpeed` within `AccelSeconds` plus 10 percent |
| Top speed | Settles within 3 percent of `TopSpeed`; for a car with nitro, within 3 percent of the boosted speed while boosting |
| Brake | Stops from top speed within `Balance.VehicleBrakeSecondsMax` |
| Straight | Holds a straight line for 600 studs at top speed with no steering, drifting less than 4 studs sideways |
| Slalom | Passes five cones 80 studs apart at 60 percent of top speed without spinning past 90 degrees |
| Turn | Completes a 90 degree corner at half speed within a lane and a half of width |
| Jump | Leaves a 15 degree ramp at 70 percent of top speed and lands upright, ten times out of ten |
| Curb | Crosses a curb at 45 degrees at half speed without flipping, ten out of ten |
| Rest | Sits still for 10 seconds without creeping or shaking |
| Recover | Placed upside down, is upright within `Balance.VehicleAutoFlipSeconds` plus one second |

The tests drive the car with scripted inputs through the same controller code a player uses, in a playtest, and read position and velocity each step.

## 11. Security checklist

- The server decides everything of value: currency, rolls, pets, unlocks, timers, race times (the server times checkpoints itself), job completion (the server checks the player or car reached the door), event rewards.
- Position checks use the server's view of the character or car, with a tolerance for lag.
- Walk speed is set by the server. `AntiExploit` flags a character moving faster than its speed allows over two seconds, and teleports beyond 80 studs that the server did not cause.
- Grabs are limited by nest state on the server, so duplicates are impossible.
- Trades and purchases are atomic and saved before they are confirmed.
- Remote arguments are never trusted as tables with extra fields; read only the fields the schema names.
- Admin actions check `Game.AdminUserIds` on the server. In a live game Studio only tools do not exist: the test bus and debug remotes are created only when `RunService:IsStudio()` is true.
- No `loadstring`, no requiring by asset id, no HTTP from the game.

## 12. Performance budgets

Targets to hold and to check at every world gate. Roblox publishes no hard mobile numbers, so these are conservative working budgets; measure them in a Studio playtest and record them. Create `Config/Budgets` with the numbers code needs (pets rendered, traffic and pedestrian counts by quality level, lights) and read them from there.

| Thing | Budget |
|---|---|
| Static parts and meshes, whole world | 160,000 instances or fewer |
| One home, tiers 1 to 5 / 6 to 10 | 450 / 900 parts or fewer |
| One player car | 90 parts or fewer, no moving constraints |
| One pet | `05-ART-DIRECTION.md` section 8 |
| Pets rendered at once on one client | 120 (nearest first; farther ones are skipped) |
| Guardians | 140 parts or fewer each |
| Real lights in view | 40 or fewer; none cast shadows |
| Transparent parts in view | Avoid values other than 0 or 1 except glass and effects |
| Traffic cars / pedestrians per client | 24 / 30 at the highest quality, scaling down to 6 / 8 |
| Server heartbeat with 12 players and all systems | Under 4 ms average script time |
| Client frame on the development PC at graphics level 3, in Downtown, driving | Under 8 ms |
| Client memory after ten minutes of play across four districts | Record it; investigate anything above 1,400 MB |
| Join to control | Under 8 seconds in Studio |
| Network: steady send from server per player | Under 20 KB per second |

Also:

- Turn `CastShadow` off on small props, pets, particles of parts and anything that moves often.
- Anchor everything static. No unanchored props.
- Collision: decorative detail uses `CanCollide = false` and `CanQuery = false`; big shapes carry simple collision.
- Use `rbx-perf-profiling` and `rbx-scene-analysis` (`12-STUDIO-WORKFLOW.md`) to find hot spots. Use `rbx-device-simulator-lua` for phone viewports.
- Note for Brandon in `FOR-BRANDON.md`: test on a real mid range phone before launch. A Studio playtest is not a phone.

## 13. Tests

- **Unit tests** for every pure module (`Formulas`, `Format`, `Copy`, `Zones`, odds, rolls, quest progress, trade validation, receipt handling with a fake profile, rank release rules, config integrity). Use the harness of the `rbx-unit-test` skill if it is available (verify at build time), otherwise a small in repo runner: each test module returns a list of named functions; `Tests.runAll()` runs them and prints a summary line `TESTS passed=N failed=M`. Run them in a playtest on the server and read the console.
- **Vectors**: `src/replicated/Shared/Tests/Vectors.luau` ships in the repo. It holds the same values as `kit/data/test-vectors.json` as a Luau table, and the tests compare against it. Never change a value in it on your own, and never make a failing test pass by editing it. The one allowed edit: an addendum that changes a formula, or a Config value the vectors use, lists the rows to replace; copy those rows in exactly as the addendum gives them, in both files, and log it.
- **The test bus** (`AdminService`, Studio only): a `BindableFunction` named `TestBus` in `ServerStorage`. `execute_luau` on the Server datamodel invokes it with a command name and arguments, and gets a result table back. Verify at build time that a bindable can be invoked from `execute_luau` into the running game; if it cannot, use a folder of StringValues as a mailbox that `AdminService` watches. Commands cover everything the admin panel can do (unlocking a district and setting Rank included) plus `getState(player)`, `teleport(player, position)`, `simulatePlayer(name)` (creates a fake player record with a plot for showcase tests), `advanceTime(seconds)` for timers that support it, `runBot(script)`, `printCatalog()` (`09-MONETIZATION.md` section 8) and `stageShot(name)` (`05-ART-DIRECTION.md` section 14). The game cannot write files: a command returns its result as a table and you write any file with your own tools.
- **The client test bus** (Studio only): `Main.client` creates a `BindableFunction` named `ClientTestBus` under the local player's `PlayerScripts`. `execute_luau` on the Client datamodel invokes it. Commands: `getState(path)` (the client's mirror of state), `getScreen()` (the open screen and overlay names), `getHud()` (which HUD parts are visible and their text), `openScreen(name)`, `closeAll()`, `act(actionName)` (runs an input action as if pressed), `setReduceMotion(bool)`, `getFps()`. Use it to prove that what the server did reached the screen.
- **Simulated players**: `simulatePlayer(name)` makes a server side stand in with its own profile from the mock store, a plot, pets, a position and simple scripted behavior (walk to a point, snatch from a stand, carry home, offer a trade, press Ready). Systems must accept a stand in anywhere they accept a player for these flows: write them against a small `Actor` interface (user id, name, position, profile) instead of reaching into `Player` directly.
- **The playtest bot**: server side scripts that drive the real systems for a test player through the test bus and character navigation: complete the tutorial, do a full egg run in each unlocked district, hatch, fuse, snatch from a resident, get bonked by a guardian, do one of each job, run a race, rank up, trade with a simulated player, receive each kind of purchase. The gauntlet lists them.
- Tests never depend on real time longer than a few seconds: systems read time from `ClockService`, which the test bus can advance.

## 14. Studio settings to set or confirm

Probe P6 tries every row from `execute_luau` in the Edit datamodel. Set what a script can set and read it back. What a script cannot set is a human step: `16-KICKOFF.md` asks Brandon to set the Workspace and Lighting rows marked "Brandon" before the build, and anything that still reads back wrong goes into `kit/FOR-BRANDON.md` section 2. None of these ever stops the build.

| Where | Property | Value | Who sets it |
|---|---|---|---|
| Workspace | `StreamingEnabled` | true | Script; if refused, Brandon |
| Workspace | `StreamingMinRadius` / `StreamingTargetRadius` | 64 / 1024 | These are the defaults. A script confirms, and sets them if they differ and it can |
| Workspace | `StreamOutBehavior` | Opportunistic | Brandon before the build; a script confirms, and sets it if it can |
| Workspace | `StreamingIntegrityMode` | PauseOutsideLoadedArea | Brandon before the build; a script confirms, and sets it if it can |
| Workspace | `ModelStreamingBehavior` | Improved | Brandon. Closed to scripts: it can be neither read nor set |
| Workspace | `SignalBehavior` | Deferred | Brandon. Closed to scripts |
| Workspace | `AuthorityMode` | Leave at default, record it if it can be read | Nobody |
| Workspace | `GlobalWind` | A light breeze, about (4, 0, 2) | Script |
| Lighting | `LightingStyle`, `PrioritizeLightingQuality` | Realistic, true | Brandon before the build; a script confirms, and sets them if it can |
| Players | `CharacterAutoLoads` | true | Script |
| StarterPlayer | `CameraMaxZoomDistance` | 48 | Script |
| StarterPlayer | `EnableMouseLockOption` | false (Shift is the nitro key) | Script |
| StarterGui | Default leaderboard and backpack | Hidden by client code through `SetCoreGuiEnabled` | Code |
| Game Settings | Avatar type | R15 | Brandon, in `FOR-BRANDON.md`. New places are R15 by default |
| Game Settings | Max players | `Game.MaxPlayers` | Brandon, in `FOR-BRANDON.md` |
| Game Settings | Enable Studio Access to API Services | On, only for the live data test | Brandon, in `FOR-BRANDON.md` |

Because two of these cannot be confirmed by a script, and others may not be settable by one, write code that is right under any value of the streaming rows:

- **Signals.** Never rely on a connected function running at once inside the call that fired the signal. After firing or changing something, do not read state that a listener was meant to set in the same step. Do not connect and expect to catch an event fired earlier in the same frame. This is correct under Deferred and under Immediate.
- **Model streaming.** Treat every model as able to stream out and back in at any time: set `ModelStreamingMode` yourself on every model that needs a guarantee (Atomic for homes, landmarks and cars, Persistent for proxies), and on the client reach instances only through tags and `WaitForChild` on atomic roots.

## 15. Logging and errors

- `Shared/Log.luau`: `Log.info`, `Log.warn`, `Log.error` with a module tag. Errors in a live server also count into an analytics custom event by tag.
- No silent `pcall`. Every caught error is logged with context.
- The console must be clean: a playtest with warnings or errors in the output fails its gate until they are fixed or explained in PROGRESS as coming from the engine.
