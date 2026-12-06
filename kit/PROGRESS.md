# PROGRESS

STATUS: STUDIO SETUP STOP

This file is the Builder's memory. Read it first, every session. Update it after every step that changes the place, the repo or a decision. Write like a lab notebook: what you did, what you measured, what you decided, with dates. Newest entries go at the bottom of each section.

The `STATUS:` line above is the status. It holds exactly one of: `NOT STARTED`, `BUILDING Phase N`, `BUILDING Addendum NN`, `STUDIO SETUP STOP`, `QUALITY HOLD`, `BLOCKED`, `BUILD COMPLETE`. Set `BUILDING Phase N` at the start of every phase; the step you are on goes under "Current step" below. To change the status, replace that one line. Never add a second status line anywhere. When the kit says to set, write or remove a status, this line is what it means.

## Stop notes

What a stop has to say goes here, newest first, each with its date: the list of the Studio Setup Stop, the score table of a QUALITY HOLD, the evidence of a BLOCKED, the summary of BUILD COMPLETE. Leave old notes in place when the build goes on.

### 2026-12-06 00:54 MST · STUDIO SETUP STOP

G0.5 did not pass: the sync check failed (both `Source` folders are empty, Script Sync was never set up on this Mac) and `save_place` returned `NeedsUserAction` (the place has never been saved). Everything else in Phase 0 is finished. The list given to Brandon:

1. Save the place: File > Save to Roblox. Any name.
2. Right click ServerScriptService > Source, Script Sync > Sync with Directory, pick `/Users/brandonchurch/Desktop/roblox-game/src/server`.
3. Right click ReplicatedStorage > Source, Script Sync > Sync with Directory, pick `/Users/brandonchurch/Desktop/roblox-game/src/replicated`.
4. If Studio asks which side to keep, keep the files on disk.
5. File > Studio Settings, search "sync": file extension `.luau`, "Resume conflicted sync on place open" set to keep disk.
6. Explorer > Workspace > Properties: `ModelStreamingBehavior` = Improved, `SignalBehavior` = Deferred (a script can neither read nor set them).

Items 7 and 8 of the kit's list do not apply: `insert_asset` works (P5) and the shell is Bash.

One more thing rides along with this stop, because it also needs a person at the Mac and would otherwise become a BLOCKED on the first capture after the resume. **Studio does not draw the 3D world.** Evidence:

- Nine captures between 00:45 and 00:53 MST, in Edit (both camera methods) and in Play: a flat dark field. 2D draws (ScreenGui labels, the top bar, the player list, the axis letters). No sky, Baseplate, character, Neon test part or ViewportFrame content.
- `Stats.RenderGPUFrameTime` reads 0.0000004 to 0.0000005 while `SceneTriangleCount` is 28 and `SceneDrawcallCount` is 3: the scene is submitted and no GPU frame is produced. `RenderStepped` runs at 15 per second, the rate of a window that is not in front.
- Brandon opened Studio and the Baseplate through Jump Desktop; `pmset -g assertions` showed "Jump Desktop Connect virtual display active" until about 00:50. After it ended the built in display is the main display and online, the screen is not locked, the lid is open, and the view is still blank.
- `lsappinfo front` names `UserNotificationCenter`, started at 00:45:32: a macOS dialog has been waiting on screen since then. The Builder cannot see it and did not answer it blind.
- `open -a RobloxStudio` (to bring the window forward) changed nothing.
- Studio's console: "Assistant plugin version changed from c45ba58 to 9062069 ... Please restart Roblox Studio to fix."

The capture rule gives 15 minutes of retries before BLOCKED. The stop came at 8 minutes because the planned stop was reached first and its fix needs the same person at the same Mac. What was asked of Brandon for this: answer the dialog, save, restart Studio on the saved place, keep its window in front on the real screen.

On resume, in this order: `list_roblox_studios` (the id changes after a restart); start `caffeinate -dimsu` in the background again; check the skeleton folders and the settings table still hold and set them again by script if the place was reopened without them; run probe P7 again and the BillboardGui and SurfaceGui part of P12, and correct the probe table; then the sync check and `save_place`; then the "On resume" rules of the Studio Setup Stop in `14-BUILD-ORDER.md`. If captures are still blank, the capture health rule starts its 15 minutes from that first capture.

## Phase table

| Phase | Name | State | Gate passed on | Notes |
|---|---|---|---|---|
| 0 | Ground | doing | | Started 2026-12-06. At the Studio Setup Stop: G0.5 waits for the first save and the sync |
| 1 | Skeleton | todo | | |
| 2 | Design system | todo | | |
| 3 | The Loop | todo | | |
| 4 | Grab and hatch | todo | | |
| 5 | Driving | todo | | |
| 6 | The golden slice | todo | | |
| 7 | The main island | todo | | |
| 8 | Growth | todo | | |
| 9 | The garage | todo | | |
| 10 | Rivalry | todo | | |
| 11 | City life | todo | | |
| 12 | The far districts | todo | | |
| 13 | Sky and events | todo | | |
| 14 | The long game | todo | | |
| 15 | Monetization | todo | | |
| 16 | Hardening | todo | | |
| 17 | The quality loop | todo | | |
| 18 | Gauntlet and handoff | todo | | |

State is `todo`, `doing` or `done`.

## Current step

Phase: 0
Step: stopped at the Studio Setup Stop. Steps 1 to 10 are done. Step 11 (`save_place`) needs Brandon's first save.
What is half done right now, and how to pick it up: nothing is half written. Read the newest entry under "Stop notes": it lists what to do on resume, in order. Two probes must be run again before Phase 1 leans on them: P7 (the 3D view was blank) and the 3D half of P12. `src/server/SyncProbe.luau` holds the string of the last sync check. The Synty Nature Pack from probe P5 sits unsanitized in `ServerStorage.Quarantine` for Phase 3 step 1; if the place was reopened without it, Phase 3 inserts it again.

## Environment

- Operating system, and which shell tool Claude Code has here (Bash or PowerShell): macOS (`uname -sr` prints Darwin 24.6.0). The shell tool is Bash (zsh profile). The kit's kickoff notes assume a Windows PC; this build runs on a Mac, so the Git Bash and `powercfg` notes do not apply here. Recorded 2026-12-06 00:31 MST.
- `git` version: git version 2.49.0
- Studio tool prefix: `mcp__Roblox_Studio__` (as the kit expects)
- `studio_id` (changes when the place is reopened; record the newest with its date): none yet. `list_roblox_studios` returned `{"studios":[]}` on 2026-12-06 at 00:31 and 00:32 MST.
- 2026-12-06 00:41 MST: Studio is listed for the first time, after 16 empty tries: id `9abb5eeb-9a1a-4aae-9626-4375e8eeb5fc`, mode Unavailable, state "Place is not open". Brandon opened Studio and was asked to open a new Baseplate place and save it to Roblox once.
- Keeping the Mac awake: Brandon gave permission on 2026-12-06 to stop the MacBook from locking. `caffeinate -dimsu` runs as a background task of the Claude Code session. It changes no setting and ends with the session or a restart, so a new session starts it again (one command, in the background) before it relies on captures.
- 2026-12-06 00:44 MST: `studio_id` `9abb5eeb-9a1a-4aae-9626-4375e8eeb5fc` now in mode Edit. Brandon opened a new Baseplate from another room; he is away from the computer.
- Place name and place id: `Place1`, place id 0, game id 0, `persistedToCloud` false: a new Baseplate that has never been saved. Studio version 0.749.0.7491426. Found in it: Workspace has Camera, Baseplate, Terrain, SpawnLocation; Lighting has Sky, SunRays, Atmosphere, Bloom, DepthOfField; ServerScriptService, ReplicatedStorage and ServerStorage are empty (no `Source` folders, so Script Sync is not set up).
- Code sync mode: Script Sync or push mode: not decided yet (needs Studio)
- The write way and the read way for script sources (probe P2): not probed yet
- Captures: kept as files, or shown only (probe P7): not probed yet
- Repo path on this machine: /Users/brandonchurch/Desktop/roblox-game (cloned from origin on 2026-12-06; the folder was empty before that)

## Probe results

| Probe | Result | Notes |
|---|---|---|
| P1 Instances | works | Folder, Part and Model made under Workspace; size, position, color, material and an attribute read back; three tags added and counted; `ModelStreamingMode = Atomic` set and read; all deleted, tag count back to 0. 2026-12-06 |
| P2 Scripts | works | The write way is `ScriptEditorService:UpdateSourceAsync`. The read way is `ScriptEditorService:GetEditorSource`. Assigning and reading `.Source` also work from `execute_luau`. `require` returned the written table. `Script.RunContext` can be set by code. Studio drops carriage returns on write: a source written with CR LF read back with LF only |
| P3 Terrain | works | `FillBlock` Grass and Water at (6000, 40, 6000), `ReadVoxels` gave occupancy 1.00 for both, `FillWedge` works, clearing with Air works. A raycast in the same call as the fill finds nothing; after `task.wait(0.5)` it hits. Measured: a block filled from y 32 to y 48 is hit at y 50.00, two studs above the box. Phase 3 has to allow for this when it matches `World.HeightChecks` |
| P4 CSG | works | `GeometryService:SubtractAsync` of a cylinder from a block returned one `UnionOperation`, anchored, 112 triangles, `CollisionFidelity` Default. It parents like a normal union |
| P5 Insert | works | `insert_asset` 6933438443 with `parentPath` `game.ServerStorage.Quarantine` landed there as one Model named by `assetName`, with no dialog. 239 descendants: 200 MeshPart, 11 Model, 28 SurfaceAppearance, 0 scripts. The tool adds a tag `Assistant:<guid>` to the root; the sanitize step removes it. The model stays in Quarantine until Phase 3 step 1 |
| P6 Studio properties | works | See "Studio settings". Set by script: `GlobalWind`, `LightingStyle`, `CameraMaxZoomDistance`, `EnableMouseLockOption`. Already right: the four streaming rows, `PrioritizeLightingQuality`, `CharacterAutoLoads`. Cannot be read: `ModelStreamingBehavior` and `SignalBehavior` ("is not a valid member of Workspace") |
| P7 Capture in Edit | fails so far | Both methods move the camera (the axis gizmo turns) and the image is 1310 by 918 for a 655 by 459 viewport. The tool shows the image and also names a JPEG file under the session's `tool-results` folder, so a capture can be kept with `cp`. But the 3D scene is not drawn: a flat dark field with the gizmo only, in Edit and in Play, from 00:45 MST on. 2D UI draws. See the note under this table |
| P8 Save | needs a human | `save_place` returned `NeedsUserAction`: "This place has never been saved. Ask the user to save it once with File > Save to Roblox or File > Save to File" |
| P9 Playtest | works, except the picture | Play started; state showed Client and Server; Server saw 1 player (R15, walk speed 16); Client saw the local player; console held only an engine notice (below). The capture showed the top bar, the player list and a ScreenGui label, and no 3D world |
| P10 Bindable from execute_luau | works | A `BindableFunction` made in ServerStorage by one Server call and invoked from a later Server call returned 42 for 21. The test bus can be a bindable |
| P11 Input | works | `character_navigation` to (44, 4, 4) moved the character from x 3.86 to x 43.07. `user_keyboard_input` Space: the Humanoid entered Jumping and reached y 10.31 from 3.00 |
| P12 UI in captures | partly known | ScreenGui: appears. BillboardGui and SurfaceGui: not seen, but nothing 3D was drawn at all, so this says nothing about them yet. Run this part again once P7 works |
| P13 Device simulation | works | `StudioDeviceSimulatorService` from `execute_luau` in Edit. Built in devices match the kit's three sizes: "iPhone 14" 844 by 390, "iPad 10th Generation" 1180 by 820, "HD 1080" 1920 by 1080. `CreateDeviceAsync` also works. Scaling mode `ScaleToPhysicalSize` gave a 402 by 186 capture; `ActualResolution` gave 1688 by 780 for the phone, so the build uses `ActualResolution` (the mode persists in Studio; it was `ScaleToPhysicalSize` before). Setters fail on the play server: set the device before starting play. The custom probe device was removed |
| P14 Unit test skill | works | `rbx-unit-test` loads. It says to conform to a framework if the place has one, else use its own harness: case modules return `function(t)` and use `t.test(name, fn)` and `t.expect` (equal, deepEqual, near, throws, truthy, falsy), run on the server in Play, results read from the console |
| P15 Fonts | works | `Font.fromName("BuilderSans", weight)` rendered in ExtraBold, Bold and Medium in a capture; `Montserrat` Bold too. `Theme.Font.Family` needs no fallback |
| P16 Audio | works | `music_day_a` 1842914685 loaded, 177.05 s. `ui_click` 9119717529 loaded, 0.23 s. `egg_crack` 9113959343 loaded, 1.02 s. `PreloadAsync` status Success for all three, in an unsaved place |
| P17 Data store | fails with the error | "You must publish this place to the web to access DataStore." Studio uses the mock store, as planned |
| P18 Mesh generation | deferred to Phase 6 | |
| P19 Multi client | not usable from a playtest | `StudioTestService` is reachable from `execute_luau` and has `ExecutePlayModeAsync`, `ExecuteRunModeAsync`, `ExecuteMultiplayerTestAsync`, `EndTest`, `GetTestArgs`. Starting a multi client test from a script was not tried: `start_stop_play` drives one client and the capture and input tools follow it. Multi player behavior uses simulated players |
| P20 Limits | works | A 60,000 character return arrives whole, but Claude Code stores a result that long in a file instead of showing it: keep returns under about 25,000 characters. A loop of 20.2 seconds with `task.wait` inside ran to the end |

Notes on the probes, 2026-12-06:

- Console during play held one engine line, twice: "Assistant plugin version changed from c45ba58 to 9062069. This may cause instability when using Assistant or the MCP server. Please restart Roblox Studio to fix." It is Studio's own, not ours.
- The blank 3D view (P7). What was measured: `RenderStepped` fires 15 times a second in play; the camera, Lighting, Sky and Baseplate are all present and normal; a Neon part 14 studs in front of the camera and a part inside a ViewportFrame are not drawn either; the ViewportFrame's own background is. The screen is not locked (`IOConsoleLocked = No`) and the lid is open. `pmset -g assertions` showed Brandon was connected through Jump Desktop with "Jump Desktop Connect virtual display active": Studio's window was on a remote desktop's virtual display. The remote session ended at about 00:49. Captures at 00:45, 00:46, 00:47, 00:49 and 00:50 were all blank.
- Sync check, 00:50 MST: `src/server/SyncProbe.luau` rewritten; after 10 seconds `ServerScriptService.Source` holds 0 children. Script Sync is not set up (the repo was only cloned to this Mac tonight).

## Studio settings

| Where | Property | Wanted | Read back | Set by |
|---|---|---|---|---|
| Workspace | `StreamingEnabled` | true | true | already right |
| Workspace | `StreamingMinRadius` / `StreamingTargetRadius` | 64 / 1024 | 64 / 1024 | already right |
| Workspace | `StreamOutBehavior` | Opportunistic | Opportunistic | already right |
| Workspace | `StreamingIntegrityMode` | PauseOutsideLoadedArea | PauseOutsideLoadedArea | already right |
| Workspace | `ModelStreamingBehavior` | Improved | cannot be read by script ("ModelStreamingBehavior is not a valid member of Workspace") | Brandon: `kit/FOR-BRANDON.md` section 2 |
| Workspace | `SignalBehavior` | Deferred | cannot be read by script ("SignalBehavior is not a valid member of Workspace") | Brandon: `kit/FOR-BRANDON.md` section 2 |
| Workspace | `AuthorityMode` | default, recorded | Automatic | nobody |
| Workspace | `GlobalWind` | (4, 0, 2) | (4, 0, 2) | script, was (0, 0, 0) |
| Lighting | `LightingStyle` | Realistic | Realistic | script, was Soft |
| Lighting | `PrioritizeLightingQuality` | true | true | already right |
| Players | `CharacterAutoLoads` | true | true | already right |
| StarterPlayer | `CameraMaxZoomDistance` | 48 | 48 | script, was 128 |
| StarterPlayer | `EnableMouseLockOption` | false | false | script, was true |
| StarterGui | Default leaderboard and backpack | hidden by client code | not built yet (Phase 2) | code |
| Game Settings | Avatar type | R15 | the playtest character is R15; the setting itself cannot be read by script | Brandon: `kit/FOR-BRANDON.md` section 2 |
| Game Settings | Max players | `Game.MaxPlayers` | cannot be read by script; the place is not published | Brandon: `kit/FOR-BRANDON.md` section 2 |
| Game Settings | Enable Studio Access to API Services | On, only for the live data test | cannot be read by script; the place is not published (P17) | Brandon: `kit/FOR-BRANDON.md` section 2 |

Also read: `Lighting.Technology` and `Workspace.PlayerScriptsUseInputActionSystem` cannot be read ("lacking capability RobloxScript"). These settings live in the unsaved place: they are lost if Studio closes before Brandon saves it, and a script sets them again in a minute.

## Verified at build time

One line each: the fact, the doc page or the measurement, the date.

- Studio tool schemas read from the live tool list, differences from `12-STUDIO-WORKFLOW.md` section 1. 2026-12-06.
  - The `skill` tool is two tools: `list_roblox_skills` and `get_roblox_skill` (argument `skill_name`). Both take `studio_id`.
  - Skills offered: `rbx-configs-experimentation`, `rbx-create-skill`, `rbx-debug`, `rbx-device-simulator-lua`, `rbx-docs-search`, `rbx-import-asset`, `rbx-instrument-analytics`, `rbx-network-simulator`, `rbx-open-cloud-usage`, `rbx-perf-profiling`, `rbx-permissions`, `rbx-scene-analysis`, `rbx-unit-test`. Four are new against the kit's list: `rbx-import-asset`, `rbx-network-simulator`, `rbx-open-cloud-usage`, `rbx-permissions`.
  - There is no `generate_animation` tool and no `generate_avatar` tool. There is `auto_setup_avatar`. Extra tools the kit does not name: `video_capture`, `generate_scene`, `generate_texture`, `segment_mesh`, `create_skill`, `edit_skill`.
  - `screen_capture` requires a `capture_id` string. `camera_position` and `look_at_position` are optional arrays of three numbers. Its description says "edit-time screen".
  - `save_place` takes `notes` (not `note`). It returns a status: Saved, NotNeeded, NeedsUserAction, Busy or Failed. Notes pass text moderation and are ignored for local place files. Its description asks not to save after every edit: each save to Roblox makes a place version. The kit's rule (every gate, every 30 minutes of edits) stays.
  - `execute_luau` takes `datamodel_type` of Edit, Client or Server. Code runs on Studio's main thread: heavy work must be split into chunks with one `task.wait()` per chunk, and big subtrees parented in small pieces. This backs the kit's 20 second and 20,000 instance rule for generators.
  - `http_get` only fetches `create.roblox.com/docs` pages whose address ends in `.md` or `llms.txt` (and `github.com/Roblox/libmp`). It takes an optional `query` to return matching sections only.
  - `wait_job_finished` waits at most 45 seconds per call for an outside client; call it again while the status is Running.
  - `multi_edit` works in the Edit datamodel only. `character_navigation`, `user_keyboard_input`, `user_mouse_input` and `video_capture` work in the Client datamodel only.
  - `video_capture` returns file paths (video, manifest, frame times), not inline media.
  - After Studio connected, four more tools appeared: `generate_animation`, `generate_avatar`, `list_plugin_actions`, `open_plugin`. So `generate_animation` does exist, as the kit says.
- `rbx-device-simulator-lua` (loaded 2026-12-06). It gives `StudioDeviceSimulatorService`: list devices, `SetDeviceAsync`, `CreateDeviceAsync` for a custom size, orientation, scaling mode, `StopSimulationAsync`. Every setter fails on the play server, so the device is set in Edit before play starts, and each setter needs a `task.wait(0.2)` after it. Scaling mode persists across devices and sessions; the device list is read fresh by name, never hard coded by id.
- `rbx-unit-test` (loaded 2026-12-06). It says to detect a framework in the place and conform to it, else use its harness: a runner that discovers case modules, each returning `function(t)` with `t.test` and `t.expect`. Tests run on the server in Play and results are read from the console; only ModuleScripts are testable. It insists tests assert the contract, not what the code happens to return, and that a failing contract test is reported, never bent. Its harness lives in ServerStorage through `multi_edit`; this build's code must live in the repo, so Phase 1 keeps the same case shape in an in repo runner (`11-ARCHITECTURE.md` section 13 allows either).
- Terrain surface offset: a `FillBlock` whose top face is at y 48 is hit by a downward raycast at y 50.00, measured in Edit after a 0.5 second wait. 2026-12-06.
- This place loads public licensed audio while unsaved: three ids from `Config/Audio` preloaded with status Success. 2026-12-06.

## Decisions made by the Builder

One line each: the decision, why, the date. Include every fallback taken and every constant added to Config.

- Commit email for this repo set to `BrandonChurch93@users.noreply.github.com` with `git config user.email` (repo only). Git already had a global identity, so the kit did not ask for this, but the first Phase 0 commit (7830afe) went out under the global Gmail address and this repo is public. Later commits use the noreply address the kit names. History is not rewritten. 2026-12-06.
- The stop message adds one item the kit's list does not have: the blank 3D view, with the macOS dialog, the Studio restart and the window in front. Reason: it needs the same person at the same Mac as the save and the sync, and leaving it out would turn the first capture after the resume into a BLOCKED. 2026-12-06.
- Four shell commands outside the pre-approved list were run to diagnose the blank view, all read only: `ioreg` (lock and lid state), `pmset -g assertions`, `system_profiler SPDisplaysDataType`, `lsappinfo`. One that acts: `open -a RobloxStudio`, to bring Studio's window forward. And `caffeinate -dimsu`, with Brandon's permission. None was refused. `gh` was used once before the repo existed on this Mac, to find and clone it; it is denied by `.claude/settings.json` and is not used again. 2026-12-06.
- Calibration images are kept on disk in `kit/reference/calibration/` and kept out of git: added `kit/reference/calibration/*.png` to `.gitignore`. They are other studios' pictures and the repo is public; the kit says they are for looking only. The written notes below are the record. 2026-12-06.
- Calibration set, Phase 0 step 9. One 768 by 432 thumbnail each from Brookhaven RP (universe 1686885941), Adopt Me (383310974), Jailbreak (245662005), Driving Empire (1202096104), Dress To Impress (5203828273), Fisch (5750914919), Welcome to Bloxburg (88070565) and Steal An Egg (10563114921). Each name was checked against `games.roblox.com/v1/games`. What the best of them do well, and where Hatch Bay should beat them. 2026-12-06.
  - Color: every one commits to a single strong key. Steal An Egg is flat saturated orange on sky blue. Jailbreak is one dusk magenta wash. Bloxburg is cool night blue with warm window light. None is grey or muddy. Hatch Bay's golden hour has to be that decided: warm key, blue shade, nothing in between.
  - Subject: one large readable hero fills a third of the frame (the egg held overhead, the car, the pets with huge eyes). Silhouettes read at thumbnail size. Our pets and eggs need the same oversized, simple shapes and big eyes; detail comes second.
  - Lighting: Bloxburg and Driving Empire show what sells quality: lit windows and headlights against a dark scene, soft bounce, a clean reflective car body. Our night dressing (lit windows, lamps, signs) and car paint are where a low poly world earns its polish.
  - Density: Brookhaven's street is sparse: a flat road, a plain lawn, blocky trees. This is the easiest one to beat. Hatch Bay should show layered depth in every street view: curb, sidewalk, lamp, tree, yard, home, skyline.
  - UI and copy: Steal An Egg prints the income rate right on the picture, in huge rainbow type with arrows and alarm marks. It works, and it is loud. Hatch Bay shows the same promise (a pet that earns every second) through calm, well set type and motion, with no shouting, per the copy rules.

## Kit conflicts found

One line each: the two places that disagree, which one won by the precedence table, the date.

## Slice recipes

Written at the end of Phase 6. How a pet, a home tier, a guardian and a screen are built, and the lighting and UI values that held.

## Library

What the asset library holds after sanitizing, by category with counts.

## Gate evidence

One subsection per phase. Under each, one line per gate id with its evidence.

### Phase 0

- G0.1 The probe table is complete as of 2026-12-06 00:54 MST: P1 to P6, P10, P11, P13 to P16 and P20 work; P8 needs a human; P17 fails with its error; P19 is recorded; P18 is deferred to Phase 6. P7 is recorded as failing with what was seen, and P12 as partly known. Both are run again on resume (Stop notes), so this line is written again then.
- G0.2 Commits 7830afe and d7a3f58 exist. `git push` on 2026-12-06 00:32 MST: `1e4a011..7830afe  main -> main`, success.
- G0.3 Found in the Edit datamodel at 00:53 MST: `ServerScriptService.Source` (Folder, 0 children), `ReplicatedStorage.Source` (Folder, 0), `ReplicatedStorage.Assets` (Folder, 0), `ServerStorage.Assets` (Folder, 0), `ServerStorage.Library` (Folder, 0), `ServerStorage.Quarantine` (Folder, 1: the probe's Nature Pack), `Workspace.World` (Folder, 0), `Workspace.Plots` (Folder, 0), `Workspace.Runtime` (Folder, 0). `Workspace.Baseplate` and `Workspace.SpawnLocation` are still in place.
- G0.4 The settings table above has a line for all seventeen rows of `11-ARCHITECTURE.md` section 14. Read back right: twelve. Cannot be read by script: `ModelStreamingBehavior`, `SignalBehavior` and the three Game Settings rows; each names `kit/FOR-BRANDON.md` section 2.
- G0.5 Not passed. Sync check at 00:50 MST: `SyncProbe` not found, `ServerScriptService.Source` has 0 children. `save_place`: `NeedsUserAction`. This is the Studio Setup Stop.

## Quality scores

| Surface | Phase scored | Shot names | Your score | Critic score | Final | Weakest two things |
|---|---|---|---|---|---|---|

Final is the lower of the two scores, or `Accepted by Brandon` with the date after a quality hold.

## Carried to the quality loop

A surface that was still under its gate's minimum after the rounds `13-QUALITY-BAR.md` section 12 allows. One entry each: the surface, the gate, its score, what each round tried, the critic's three changes. The quality loop works these first and strikes each one through when it reaches 7.

## Capture verdicts

One line per capture: shot name, phase, what is in it, verdict, score.

## Quality loop log

Quality loop limit, in hours: (write the limit from `13-QUALITY-BAR.md` section 11 when the loop starts; add any hours Brandon grants after a hold, with the date)

Time stamps: one when a session of the loop starts, one after every change, one at the end of every pass (`13-QUALITY-BAR.md` section 11). Hours used so far, worked out from the stamps. What changed in each pass.

## Balance notes for Brandon

Measurements that suggest a price or a rate is off. Never retune; write it here.

## Performance record

| Date | Where | Server heartbeat ms | Client frame ms | Memory MB | Instances |
|---|---|---|---|---|---|

## Pushed files (push mode only)

| File | Checksum | Pushed on |
|---|---|---|

## QA results

One line per gauntlet item: id, pass or fail, evidence.

## Session log

One line per session or per gate: date, what was finished, the commit hash, the push result.

- 2026-12-06 · Session 1. The repo was cloned to this Mac (the folder was empty). Phase 0 steps 1 to 10: environment, tool schemas, git proof, probes P1 to P17, P19 and P20, both skills, the place skeleton, the settings, the calibration set, the sync check. Ended at the Studio Setup Stop: no save yet, no Script Sync, and Studio's 3D view blank. Commits 7830afe (pushed) and d7a3f58, then the stop commit; its hash and push result are in `git log`.
