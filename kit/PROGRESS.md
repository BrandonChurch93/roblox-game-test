# PROGRESS

STATUS: BUILDING Phase 2

This file is the Builder's memory. Read it first, every session. Update it after every step that changes the place, the repo or a decision. Write like a lab notebook: what you did, what you measured, what you decided, with dates. Newest entries go at the bottom of each section.

The `STATUS:` line above is the status. It holds exactly one of: `NOT STARTED`, `BUILDING Phase N`, `BUILDING Addendum NN`, `STUDIO SETUP STOP`, `QUALITY HOLD`, `BLOCKED`, `BUILD COMPLETE`. Set `BUILDING Phase N` at the start of every phase; the step you are on goes under "Current step" below. To change the status, replace that one line. Never add a second status line anywhere. When the kit says to set, write or remove a status, this line is what it means.

## Stop notes

What a stop has to say goes here, newest first, each with its date: the list of the Studio Setup Stop, the score table of a QUALITY HOLD, the evidence of a BLOCKED, the summary of BUILD COMPLETE. Leave old notes in place when the build goes on.

### 2026-12-06 01:11 MST · Resumed from the Studio Setup Stop without the clicks

Brandon answered the stop at 00:55 with: keep working until finished, unblock yourself, he is asleep. So none of the stop's clicks were made, and the build goes on with the fallbacks the kit names. What was found and done between 00:55 and 01:11:

- **The blank 3D view is fixed.** The cause was not the remote desktop: Studio's main window was minimized (the window list showed "Place1 - Roblox Studio" with `onscreen=no` on the only Space). A minimized Studio draws 2D into captures and no 3D. Fix, one command: `osascript -e 'tell application id "com.Roblox.RobloxStudio" to reopen'`, the same signal a Dock click sends. After it the window is on screen and captures show the world. If captures ever go flat and dark again, run this first.
- What did not work, so nobody tries it again: `open -a RobloxStudio` (starts a new launcher process that exits, never reaches the running one); `activate` through AppleScript or `NSRunningApplication` (activates, does not un-minimize); `open -n -a RobloxStudio <file.rbxlx>` (starts a second Studio that stops at its start page and never opens the file); running the Studio binary from the shell with `-task EditFile -localPlaceFile` (starts, but macOS then asks for the microphone in VS Code's name, because the shell is VS Code's child).
- The idea behind those launches was a local place file, so `save_place` would work without a person. It did not get a place open, so it is dropped. The three extra Studio processes were closed and the temporary file and folder (`~/HatchBay`) deleted. The first Studio, with the place, was never closed.
- Side effects, all listed in `kit/FOR-BRANDON.md` section 1: a macOS prompt "Visual Studio Code would like to access the microphone" is on screen (the answer is Don't Allow); the clipboard was overwritten with the word "hatch" (a second Studio hung for two minutes reading a clipboard entry whose owner did not answer; replacing the clipboard released it).
- The dialog that sat on screen from 00:45 was read from a screenshot: "Allow RobloxStudio to find devices on local networks?". It is no longer on screen at 01:10. The Builder did not answer it and cannot say who did. A remote desktop session seems to have been connected between 01:02 and 01:08 (the screen was 1158 by 730 with the screen sharing mark in the menu bar, and went back to 2056 by 1329 at 01:08:06).
- `save_place` at 01:11: `NeedsUserAction` again. Recorded as "`save_place` unavailable since Phase 0". Studio's own auto save still writes a recovery file every 300 seconds (seen in its log).
- Sync check at 01:11: `ServerScriptService.Source` holds 0 children, no `SyncProbe`. Push mode for the whole build.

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
| 0 | Ground | done | 2026-12-06 | Push mode. `save_place` unavailable since Phase 0 |
| 1 | Skeleton | done | 2026-12-06 | 01:13 to 01:58 MST. 399 tests, 40 suites |
| 2 | Design system | doing | | Started 2026-12-06 01:58 MST |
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

Phase: 2
Step: the gate (2026-12-06 03:02 MST). Steps 1 to 8 are written, committed and in Studio at 3f3783f (`files=116 same=115` on the pull; full hash 3f3783fea26dfeee6822494316b6c86788779fc5; working tree clean). `runTests`: 410 passed, 0 failed, 41 suites. The gate capture set is being taken device by device: phone (`iphone_14`) HUD three states and Gallery six shots done; tablet (`ipad_10th_generation`) HUD three states, Gallery four shots and glyph sheet four shots done; phone glyph shots predate the wave and moon redraw and are taken again. What is left, in this order: desktop set (stop play, `SetDeviceAsync("hd_1080")` in Edit, play, stage with the bus, capture HUD idle, carrying, cooldown with two toasts and a banner, then the Gallery and glyph sheet); phone glyph sheet again; my scores against `13-QUALITY-BAR.md` section 7 and a fresh Opus critic per surface (the critic reads the capture files; it gets only the paths, the checklist and the scale); rounds until 8 or carried after 8 rounds; G2.3 `glyphCheck`; G2.4 `script_grep`; G2.5 `uiWalk` on the Gallery and a modal, ten screens opened and closed with `uiState` counts; G2.6 console; `StopSimulationAsync()`; `save_place`; commit; push; Phase 3.
How a gate capture is staged: in Edit, `StudioDeviceSimulatorService:SetDeviceAsync(id)`, `task.wait(0.3)`, then for the phone and tablet `SetOrientationAsync(Enum.ScreenOrientation.LandscapeLeft)` (orientation before a device errors). Start play. Server: `giveCash {Amount = 48200}`, `giveGems {Amount = 1240}`. Client bus: `hudSet` for Rate 312, Goal {Thing "Bronze Belt", Price 300, Progress 0.72}, Badge (Pets 2, Quests 3), Boosts (two), Warning {Line "Egg Rush in {time}", Seconds}; carrying adds Prompt, Carry and Tracker; the third state adds Cooldown, two `toast` calls and a `banner`. Gallery: `uiOpen {Name = "Gallery"}`, `uiScroll {Share}`, `uiTab {Id = "Glyphs"}`.
Client bus commands added for this phase: `toast`, `banner`, `hudSet {Region, Data}`, `hudLayout`, `uiOpen {Name}`, `uiClose`, `uiConfirm`, `uiState`, `uiTab {Id}`, `uiScroll {Share | Pixels}`, `uiWalk`, `uiSelect {Name}`, `glyphCheck`, `uiReduceMotion {On}`, `inputState`, `inputMode {Mode}`.
Design rules settled for the UI code: every size is a design pixel at the 1080 reference; each layer's Root is sized `1 / scale` and scaled back by its UIScale, so its inner space is the viewport divided by the scale (a phone is 1361 by 629 design pixels at the minimum scale 0.62). Strokes sit inside the bounds (`BorderStrokePosition.Inner`). A control's drawn size is its layout size; its hit area is a centered invisible button of at least `Layout.TouchTargetMin`. Rings are two half circles with a stepped `UIGradient` on the stroke. Panels fade through a `CanvasGroup`. Render probes run in Play on the Client datamodel only (see "Verified": Edit caches `require`).
Phase 1 is closed (gate evidence below; commit 0c04087 is in Studio, `files=71 same=71`).
What exists to build on (all proven at the Phase 1 gate): the test bus (`game.ServerStorage.TestBus:Invoke(name, args)` from `execute_luau` on the Server, returns `{ ok, result }` or `{ ok = false, error }`), the client bus (`Players.LocalPlayer.PlayerScripts.ClientTestBus`, same shape), and the commands `ping`, `runTests`, `listActors`, `getState` (`Path`, `Target`), `getPublic`, `getWorld`, `giveCash`, `giveGems`, `giveTokens`, `advanceTime`, `clock`, `teleport` (`Position = {x, y, z}`), `dataRoundTrip`, `dataLoadFailure`, `simulatePlayer` (`Name`, `Position`), `removeSimulated`, `setPolicy`, `netCounters`, `economyLog`. A new service goes in `src/server/Services`, gets `init` and `start`, and its name is added to `ORDER` in `Main.server.luau`; a new controller the same way in `Main.client.luau`. A new remote is declared once in `Net.Remotes` with its schema.
How code reaches Studio (push mode, pull form): commit, `git push`, then `execute_luau` in Edit: `return shared.HatchPush.tree("<full commit hash>")`. It sets every script under `src/` that differs and prints `cksum` style lines; compare with `cksum` on disk. If `shared.HatchPush` is nil (Studio was reopened), load it first: fetch `kit/tools/push_helper.luau` from the raw repo address with `HttpService:GetAsync` and run it with `loadstring` (the top of that file says how). Small edits can go through `shared.HatchPush.patch(path, old, new)` or `.text(path, text)` without a commit.
What is half done right now, and how to pick it up: nothing is half written. The build runs in push mode and without `save_place` (newest entry under "Stop notes"). `src/server/SyncProbe.luau` holds the string of the last sync check. The Synty Nature Pack from probe P5 sits unsanitized in `ServerStorage.Quarantine` for Phase 3 step 1; if the place was reopened without it, Phase 3 inserts it again. If a capture comes back flat and dark, Studio's window is minimized: run the `reopen` command in the newest stop note.

## Environment

- Operating system, and which shell tool Claude Code has here (Bash or PowerShell): macOS (`uname -sr` prints Darwin 24.6.0). The shell tool is Bash (zsh profile). The kit's kickoff notes assume a Windows PC; this build runs on a Mac, so the Git Bash and `powercfg` notes do not apply here. Recorded 2026-12-06 00:31 MST.
- `git` version: git version 2.49.0
- Studio tool prefix: `mcp__Roblox_Studio__` (as the kit expects)
- `studio_id` (changes when the place is reopened; record the newest with its date): none yet. `list_roblox_studios` returned `{"studios":[]}` on 2026-12-06 at 00:31 and 00:32 MST.
- 2026-12-06 00:41 MST: Studio is listed for the first time, after 16 empty tries: id `9abb5eeb-9a1a-4aae-9626-4375e8eeb5fc`, mode Unavailable, state "Place is not open". Brandon opened Studio and was asked to open a new Baseplate place and save it to Roblox once.
- Keeping the Mac awake: Brandon gave permission on 2026-12-06 to stop the MacBook from locking. `caffeinate -dimsu` runs as a background task of the Claude Code session. It changes no setting and ends with the session or a restart, so a new session starts it again (one command, in the background) before it relies on captures.
- 2026-12-06 00:44 MST: `studio_id` `9abb5eeb-9a1a-4aae-9626-4375e8eeb5fc` now in mode Edit. Brandon opened a new Baseplate from another room; he is away from the computer.
- Place name and place id: `Place1`, place id 0, game id 0, `persistedToCloud` false: a new Baseplate that has never been saved. Studio version 0.749.0.7491426. Found in it: Workspace has Camera, Baseplate, Terrain, SpawnLocation; Lighting has Sky, SunRays, Atmosphere, Bloom, DepthOfField; ServerScriptService, ReplicatedStorage and ServerStorage are empty (no `Source` folders, so Script Sync is not set up).
- Code sync mode: push mode, for the whole build (decided 2026-12-06 01:11 MST; Script Sync was never set up on this Mac)
- The write way and the read way for script sources (probe P2): write with `ScriptEditorService:UpdateSourceAsync`, read with `ScriptEditorService:GetEditorSource`
- Captures: shown, and also kept as a JPEG under the session's `tool-results` folder; the tool result names the path (probe P7). The capture is the 3D viewport only, 1310 by 838 at the current window size
- `save_place`: unavailable since Phase 0 (the place was never saved by a person). Tried again at every gate
- The Studio window must not be minimized. Check and fix: the newest entry under "Stop notes"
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
| P7 Capture in Edit | works | Run again 2026-12-06 01:10 MST after the window was un-minimized: with `camera_position` and `look_at_position` the capture shows the sky, the Baseplate with its grid and the spawn pad, 1310 by 838. The tool shows the image and also names a JPEG file under the session's `tool-results` folder, so a capture can be kept with `cp`. The first run (00:45 to 00:53) was a flat dark field because Studio's window was minimized |
| P8 Save | needs a human | `save_place` returned `NeedsUserAction`: "This place has never been saved. Ask the user to save it once with File > Save to Roblox or File > Save to File" |
| P9 Playtest | works | Play started; state showed Client and Server; Server saw 1 player (R15, walk speed 16); Client saw the local player; console held only an engine notice (below). Run again 01:10 MST: the play capture shows the R15 character on the spawn pad, the Baseplate, the sky and the probe parts |
| P10 Bindable from execute_luau | works | A `BindableFunction` made in ServerStorage by one Server call and invoked from a later Server call returned 42 for 21. The test bus can be a bindable |
| P11 Input | works | `character_navigation` to (44, 4, 4) moved the character from x 3.86 to x 43.07. `user_keyboard_input` Space: the Humanoid entered Jumping and reached y 10.31 from 3.00 |
| P12 UI in captures | works | ScreenGui: appears. Run again 01:10 MST with a probe part: a BillboardGui label and a SurfaceGui label both appear, sharp and readable, in the Edit capture and in the Play capture; a Neon part and part shadows draw too. The probe model was deleted |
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
- Signal behavior, measured 01:10 MST on the play server: a `BindableEvent` listener had not run on the line after `Fire` and had run after one `task.wait()`. Signals are deferred in this place, which is what the kit wants. The property still cannot be read.
- The blank 3D view (P7), first run, kept for the record. Solved at 01:10: the window was minimized (Stop notes). What was measured: `RenderStepped` fires 15 times a second in play; the camera, Lighting, Sky and Baseplate are all present and normal; a Neon part 14 studs in front of the camera and a part inside a ViewportFrame are not drawn either; the ViewportFrame's own background is. The screen is not locked (`IOConsoleLocked = No`) and the lid is open. `pmset -g assertions` showed Brandon was connected through Jump Desktop with "Jump Desktop Connect virtual display active": Studio's window was on a remote desktop's virtual display. The remote session ended at about 00:49. Captures at 00:45, 00:46, 00:47, 00:49 and 00:50 were all blank.
- Sync check, 00:50 MST: `src/server/SyncProbe.luau` rewritten; after 10 seconds `ServerScriptService.Source` holds 0 children. Script Sync is not set up (the repo was only cloned to this Mac tonight).

## Studio settings

| Where | Property | Wanted | Read back | Set by |
|---|---|---|---|---|
| Workspace | `StreamingEnabled` | true | true | already right |
| Workspace | `StreamingMinRadius` / `StreamingTargetRadius` | 64 / 1024 | 64 / 1024 | already right |
| Workspace | `StreamOutBehavior` | Opportunistic | Opportunistic | already right |
| Workspace | `StreamingIntegrityMode` | PauseOutsideLoadedArea | PauseOutsideLoadedArea | already right |
| Workspace | `ModelStreamingBehavior` | Improved | cannot be read by script ("ModelStreamingBehavior is not a valid member of Workspace") | Brandon: `kit/FOR-BRANDON.md` section 2 |
| Workspace | `SignalBehavior` | Deferred | cannot be read by script ("SignalBehavior is not a valid member of Workspace"). Measured by behavior on 2026-12-06: signals are deferred | Brandon: `kit/FOR-BRANDON.md` section 2, to confirm only |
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
- `HttpService:GetAsync` works from `execute_luau` in the Edit datamodel with no dialog and without touching `HttpEnabled` (measured 2026-12-06, about 01:20 MST: a 5,847 byte file from raw.githubusercontent.com). `loadstring` works there too. The `shared` table of the Edit datamodel keeps its values between `execute_luau` calls. None of this is used by the game: it is build tooling in Edit only.
- Push helper proven on `SyncProbe.luau`: Studio 2970815244 52, `cksum src/server/SyncProbe.luau` 2970815244 52. All 42 files of commit 8f79fd2 match `cksum` on disk. The largest, `Pets.luau` (67,610 bytes), went through whole. 2026-12-06.
- `AnalyticsService` (the `rbx-instrument-analytics` skill, read 2026-12-06). Server only. `LogEconomyEvent(player, flowType: Enum.AnalyticsEconomyFlowType Source or Sink, currency, amount always positive, endingBalance after the change, transactionType: the `.Name` of `Enum.AnalyticsEconomyTransactionType` (IAP, TimedReward, Onboarding, Shop, Gameplay, ContextualPurchase) or a custom string, itemSku?, customFields?)`. `LogOnboardingFunnelStepEvent(player, step, stepName?, customFields?)`. `LogFunnelStepEvent(player, funnelName, funnelSessionId, step, stepName?, customFields?)`. `LogCustomEvent(player, eventName, value?, customFields?)`. Custom fields: only the keys `Enum.AnalyticsCustomFieldKeys.CustomField01` to `03` by `.Name`, string values. Limits: 120 + 20 per player requests a minute across all kinds, 10 currencies, 10 funnels, 100 steps, 100 custom event names. Events from Studio are not recorded. A simulated player has no `Player`, so the hub skips the call for it.
- `PolicyService:GetPolicyInfoForPlayerAsync(player)` (engine reference, page dated 2026-12-04). Yields, must be in `pcall`. Fields this build uses: `ArePaidRandomItemsRestricted`, `IsPaidItemTradingAllowed`, `IsEligibleToPurchaseSubscription`, `AreAdsAllowed`. Others on the page: `IsContentSharingAllowed`, `IsEligibleToPurchaseCommerceProduct`, `IsPhotoToAvatarAllowed`, `IsSubjectToChinaPolicies`, `IsEndlessContentLoadAllowed`, `IsEndlessContentAutoplayAllowed`, `AllowedExternalLinkReferences` (legacy, always empty).
- The vendored ProfileStore, read in the file on 2026-12-06: a profile key longer than 50 characters throws ("profile_key is too long"), so test and simulated keys use a GUID without dashes. Its `Mock.StartSessionAsync` passes only the key on and drops the options table, so `Cancel` does nothing on the mock store (the live store takes it). A mock load is instant, so nothing depends on it in Studio. The file is "vendored, do not edit" and was not changed. On boot in an unpublished place it prints "[ProfileStore]: Roblox API services unavailable - data will not be saved": its own line, true here, not ours.
- Replication delay, measured 2026-12-06 01:52 MST in a Studio playtest: `giveCash` on the server was visible in the client's state 0.047 s later (both stamps from `workspace:GetServerTimeNow()`); the same through the `AdminAction` remote from the client took 0.066 s there and back.
- Input Action System (engine reference pages `InputAction`, `InputBinding`, `InputContext`, dated 2026-12-04, read 2026-12-06). Three instance classes. `InputContext`: `Enabled`, `Priority` (higher runs first), `Sink` (true stops lower priority contexts from getting the same input); nesting contexts does nothing. `InputAction`: registers with its first `InputContext` ancestor; `Type` is `Enum.InputActionType` (`Bool`, `Direction1D`, `Direction2D`, `Direction3D`, `ViewportPosition`); `Enabled`; events `Pressed`, `Released` (Bool only), `StateChanged(value)`; `GetState()`; `PreferredBinding` (the binding child that matches the current device). `InputAction:Fire` is deprecated. `InputBinding` (child of an action, several allowed): `KeyCode`; composite keys `Up`, `Down`, `Left`, `Right`, `Forward`, `Backward`; `PrimaryModifier`, `SecondaryModifier`; `UIButton` (a `GuiButton` wired to a Bool action); `UIModifier`; `PressedThreshold` 0.5 and `ReleasedThreshold` 0.2 for triggers; `Type` is `Enum.InputBindingType` (`Automatic`, or `Scriptable`, which is driven only by `InputBinding:Fire(state)`); `DisplayName`, `DisplayImage`. Lesson kept: these pages are long; every `http_get` takes a `query`.
- UI engine facts, measured in the Edit viewport with a probe ScreenGui on 2026-12-06 02:02 MST (two captures, probe deleted). `UIShadow` exists and draws (properties `Offset` UDim2, `Color`, `Transparency`, `BlurRadius` UDim, `Spread`, `Enabled`, `ZIndex`): no fallback frame needed. `UIStroke` has `BorderStrokePosition` (Outer by default, Inner works on a rounded frame) and `StrokeSizingMode`; its thickness grows with a `UIScale` above it (thickness 4 under scale 2 drew twice as thick). A stroke with a stepped transparency `UIGradient`, inside a half width clipping frame, draws a clean arc: rotation 0 to 180 fills the right half clockwise from the top, 180 to 360 the left half. A rotated rounded bar and a stroked circle are crisp at 24, 48 and 96 pixels. `Enum.ScreenInsets` has None, DeviceSafeInsets, CoreUISafeInsets, TopbarSafeInsets. `Path2D` and `UIDragDetector` exist. The Edit viewport is 655 by 419 points drawn at twice that in captures (1310 by 838).
- The Edit datamodel caches `require` results across `execute_luau` calls: a Config module required earlier stays stale after a pull (a render probe in Edit failed on three constants that were in the file). Render probes run in Play on the Client datamodel, where every run is fresh. Measured 2026-12-06.
- `AutomaticSize` quirk, measured in Play 2026-12-06: a frame with `AutomaticSize` X grows far past its content (327.5 of a 655 wide row) when a scale sized child (`Size = fromScale(1, 1)`) holds a descendant with an offset in its Position or Size (the Button's shine strip; `UIPadding` offsets do it too). Found by removing children one at a time. In flow fixed size children are fine. Rule kept: no `AutomaticSize` on a root that has a scale sized face; the Button's width follows a hidden sizer's `AbsoluteSize`.
- `TextLabel.TextBounds` is 0 until the label is parented, and is in screen pixels (130 at scale 1, 67 under a `UIScale` of 0.5). `TextService:GetTextBoundsAsync` gave 130 in 0.4 ms. Measured 2026-12-06.
- Input Action System, proven in a playtest 2026-12-06: an `InputContext` with `InputAction` and `InputBinding` children fires `Pressed` and `Released` for keys E, G and J when parented under PlayerScripts, PlayerGui or ReplicatedStorage. Tab fires only once the PlayerList core GUI is hidden (it took Tab before). Escape never reaches scripts (no `UserInputService.InputBegan`, no action): the engine menu toggles and `GuiService.MenuOpened` and `MenuClosed` fire. A simulated `ButtonB` reaches `UserInputService.InputBegan` but not an action while no gamepad is connected (`GetConnectedGamepads` is empty), so gamepad bindings cannot be proven on this Mac. `UserInputService.PreferredInput` exists (`Enum.PreferredInput`: KeyboardAndMouse, Gamepad, Touch, MicroGamepad). `InputContext.Sink` defaults to false, `Priority` to 1000. `Enum.InputActionType` also has `CFrame`.
- A `CanvasGroup` under a `UIScale` of 0.5 draws crisp in a capture (Toast and Banner probe). 2026-12-06.
- Device simulator order, measured 2026-12-06: `SetOrientationAsync` before `SetDeviceAsync` fails with "orientation can only be set on mobile devices". Set the device, wait 0.3 s, then the orientation. Device ids: `iphone_14`, `ipad_10th_generation`, `hd_1080`. The phone capture is 1688 by 780 (twice the points); the tablet capture is 1554 by 1080 (scaled down from 1180 by 820 points at 2x).
- Engine touch layout on iPhone 14 landscape (844 by 390 points), measured in Play 2026-12-06 about 02:55 MST. `Camera.ViewportSize` is 750 by 390: the device safe inset takes 47 points on each side. `GuiService:GetGuiInset()` top is 58. `GuiService.TopbarInset` is (164, 0) to (750, 58): the engine's own buttons hold the top left 164 points. In the space below the top bar, `TouchGui` puts `JumpButton` at [655, 242, 70, 70] and `DynamicThumbstickFrame` at [-100, 110.7, 400, 321.3] (x, y, width, height). Our UI scale is 0.62, `Sheet` is true, device class Touch. The quick buttons sit at Bonk [576, 241], Valet [596, 196], Go Home [637, 168], each 44.6 points, 34 points clear of the jump button.
- Engine touch layout on iPad 10th generation landscape (1180 by 820 points), same run: UI scale 0.759, `Sheet` false, `JumpButton` [1010, 552, 120, 120], `DynamicThumbstickFrame` [-100, 254, 572, 608]. The quick buttons sit on an arc clear of the jump button (seen in `G2_tablet_hud_*`).
- `GuiService.TouchControlsEnabled` can be read and set from a LocalScript and hides the whole `TouchGui`. Used while a screen is open. Measured 2026-12-06.
- Glyph stroke clipping: a clip window that ends less than a full stroke width from a hidden arc shows a sliver of it (the moon's stray dot). Clip windows leave a stroke width of margin. 2026-12-06.
- `AutomaticSize` quirk, second case: an auto width parent also grows past its content when a fixed in flow child (the Prompt's ring) holds scale sized children with offset descendants. Same cure: a fixed root size worked out from a label's `AbsoluteSize`. 2026-12-06.
- UI sound ids, checked in Play 2026-12-06 about 02:50 MST: all 31 entries of `Audio.Tracks` load with `TimeLength` above 0 (`menu_open` 0.47 s, `menu_close` 0.60, `tab_switch` 0.12, `error_soft` 0.48, `ui_click` 0.23, `sparkle` 1.16).
- Terrain surface offset: a `FillBlock` whose top face is at y 48 is hit by a downward raycast at y 50.00, measured in Edit after a 0.5 second wait. 2026-12-06.
- This place loads public licensed audio while unsaved: three ids from `Config/Audio` preloaded with status Success. 2026-12-06.

## Decisions made by the Builder

One line each: the decision, why, the date. Include every fallback taken and every constant added to Config.

- Commit email for this repo set to `BrandonChurch93@users.noreply.github.com` with `git config user.email` (repo only). Git already had a global identity, so the kit did not ask for this, but the first Phase 0 commit (7830afe) went out under the global Gmail address and this repo is public. Later commits use the noreply address the kit names. History is not rewritten. 2026-12-06.
- The stop message adds one item the kit's list does not have: the blank 3D view, with the macOS dialog, the Studio restart and the window in front. Reason: it needs the same person at the same Mac as the save and the sync, and leaving it out would turn the first capture after the resume into a BLOCKED. 2026-12-06.
- Four shell commands outside the pre-approved list were run to diagnose the blank view, all read only: `ioreg` (lock and lid state), `pmset -g assertions`, `system_profiler SPDisplaysDataType`, `lsappinfo`. One that acts: `open -a RobloxStudio`, to bring Studio's window forward. And `caffeinate -dimsu`, with Brandon's permission. None was refused. `gh` was used once before the repo existed on this Mac, to find and clone it; it is denied by `.claude/settings.json` and is not used again. 2026-12-06.
- Resumed from the Studio Setup Stop without its clicks. Brandon's reply at 00:55 on 2026-12-06 was to keep working until finished and to unblock myself; he is asleep. The kit's resume rules cover it: push mode in place of Script Sync, the `save_place` rule in place of the first save. 2026-12-06.
- Fallback taken: push mode for the whole build (`12-STUDIO-WORKFLOW.md` section 4). The sync check failed twice (00:50 and 01:11): Script Sync was never set up on this Mac. 2026-12-06.
- `save_place` unavailable since Phase 0. It is the first item of `kit/FOR-BRANDON.md` section 1 and is tried again at every gate. 2026-12-06.
- More shell commands outside the pre-approved list, to find and fix the blank view (none was refused): `screencapture -x` and `sips` (to see the Mac's screen), `osascript` (window list, the `reopen` signal), `sample` (where a hung Studio was stuck), `pbcopy` (released the clipboard hang), `open -n -a RobloxStudio`, `kill` on the three extra Studio processes I had started myself, `mkdir`, `rm` and `rmdir` on my own temporary `~/HatchBay`. From here on the build needs none of them except the `reopen` signal if the window is minimized again. 2026-12-06.
- Push mode takes its text from the pushed repo. The kit's push mode passes each file's text inside the `execute_luau` call. This build has about 360 KB of source before Phase 1 writes a line, and every file would be typed twice (once to disk, once into the call). Instead `kit/tools/push_helper.luau` fetches each file of a pushed commit from the repo's raw address inside Studio (Edit only), sets the source with the write way, reads it back with the read way and prints `cksum` style lines. Everything the kit's push mode guarantees still holds: the repo is the truth, every pushed file is compared with `cksum` on disk, the list is in PROGRESS. `text` and `patch` in the same helper are the kit's own way for a quick edit. The helper is never in the place: it lives in `shared` of the Edit datamodel. Cost: a `git push` before each pull, so pushes happen more often than at gates. 2026-12-06.
- The "Pushed files" table is rewritten whole from `shared.HatchPush.sums()` at every gate. Between gates each pull is one line in the session notes of the phase with its commit and count. 2026-12-06.
- Time stamps come from `date` only, from here on. Three stamps written during Phase 1 were typed from a guess and were wrong (01:50 and 01:55 for the push helper, 02:20 for the first test run); by the commit times they were about 01:20, 01:25 and 01:31. They are corrected where they still stood. 2026-12-06 01:56 MST.
- The "Pushed files" table holds one row per gate, replacing the decision two lines up. The proof is the same and shorter: `shared.HatchPush.tree(<commit>)` compares every script in Studio with the file of that commit and reports `files=N same=N`, and `git status` shows `src/` equal to the commit. The full `sums()` list is printed at the gate and kept in the tool output, not typed into this file: at 71 files it is already 71 rows and it will be several hundred. 2026-12-06.
- Constants added to Config in Phase 1, each because code needed a number the kit did not give. `Game.Messages` (`DataLoadFailed`, `SessionEnded`: the two kick lines). `Game.Net` (`DefaultRatePerSecond` 10, `SensitiveRatePerSecond` 2, `RateWindowSeconds` 1, `IdMaxLength` 64, `AdminTargetMin`, `AdminTargetMax`, `AdminAmountMax`: sanity limits of the admin remote). `Game.Testing.SimulatedSpawn` (where a simulated player stands when no position is given). `Balance.ZoneCheckHz` 5, `PolicyRetrySeconds` 4, `PolicyRetryMax` 5, `EconomyLogMax` 200, `AnalyticsRecentMax` 200, `ClockTimerSlackSeconds` 0.05, `ClockMaxCatchUpChanges` 4. New module `Config/Settings` (`Defaults` for the eleven settings of the data template, `TradeRequestModes`, `VolumeMin`, `VolumeMax`). 2026-12-06.
- Two modules the kit's tables do not name. `Shared/Lifecycle`: the one place that requires, inits and starts modules in order for both entries, logs each step and stops a Studio boot at the first failure. `SettingsService`: the owner of the `Settings` subtree and of the `SetSetting` remote, so no other service writes settings. 2026-12-06.
- Data template details the kit leaves open. `Home.Style`, `Home.Wall` and `Home.Trim` are stored as `""` until `Config/HomePalette` exists (Phase 6) and a home reads `""` as its tier's default. Vehicle paint is stored by the `Name` of a `PaintColors` row. Every map inside saved data has string keys (claimed tiers are `"1"`, `"2"`), because a data store turns number keys of a sparse table into strings anyway and a round trip must compare equal. `Purchases.ReceiptIds` is saved and never replicated. 2026-12-06.
- No `ClockSync` remote. The time base is `workspace:GetServerTimeNow()` plus a test offset, and the offset and the pause state replicate as world state (`Clock`), so the client works out the same game clock with no extra remote. 2026-12-06.
- State replication design. A client sends `StateReady` once; the server answers with one `StateSnapshot` (private, public, world, each with a sequence number) and from then on sends batches (`StatePatch`, `PublicPatch`, `WorldPatch`) once per Heartbeat, only when something changed. The client drops any batch at or below its snapshot's sequence. Session values (zone, policy) ride in the private state under `Session` and are never saved. 2026-12-06.
- The forced load failure is forced at the store, not through `Cancel` (the mock drops it, see "Verified"). `dataLoadFailure` first saves a full sample under a test key, then runs the same `load` a join runs against a store whose session does not start (returns nil, or throws with `Throws = true`), and then reads the key back: kicked with the message, nobody admitted, the stored sample unchanged. A `StartSessionAsync` that throws is now caught and logged and takes the same kick path; before, it would have left the player in the server with no data. 2026-12-06.
- Rarity colors are checked against the small text minimum in the theme contrast suite, and the hatch distribution suite uses seed 20261206, 200,000 rolls and a tolerance of 4 standard errors. 2026-12-06.
- Phase 2 Config additions, each because code needed a value the kit did not give. New module `Config/Text` (every interface line, with `{placeholders}`). New module `Config/Input` (contexts with priority and sink, the action table with keys and pad buttons, the D pad list, the action to screen map, key labels, `PadHoldSeconds` 0.4). `Config/Theme`: more `Motion` values (`RisePixels`, `PopFrom`, shake, shine, pulse, `TurnDegreesPerSecond`), the tables `Component` (every component dimension) and `Hud` (every HUD dimension), `Glyphs` (the required names) and `GlyphSheetSizes`. `Config/Audio`: `Volume`, `MusicFadeSeconds` and the `Ui` map from interface events to track names. 2026-12-06.
- The required glyph list has 72 names, not 73: `08-UI-UX.md` section 5 lists 72 when counted name by name. 2026-12-06.
- Three components beyond the kit's table: `Surface` (the fading card every panel, modal and toast sits on), `IconButton` (round glyph button: rail, close, quick buttons) and `Chip` (rarity and state tags). A second scrim layer, `OverlayScrim` at DisplayOrder 29, so a modal dims the panel under it. 2026-12-06.
- Escape closes a screen through `GuiService.MenuOpened`, because the engine keeps the key (see "Verified"). The gamepad close is `ButtonB` in the `Menus` context. 2026-12-06.
- One D pad direction carries a tap action and a hold action; the split is done in `InputController` with `PadHoldSeconds`, since a binding has no hold time of its own. 2026-12-06.
- The left handed touch layout is built with the settings screen, not in Phase 2: the HUD reads its side from one place (`HudController.layout`), so the switch is one branch. 2026-12-06.
- Gamepad bindings are built from `Config/Input` and counted by `inputState`, but cannot be pressed on this Mac (no gamepad, see "Verified"). The focus ring walk (`uiWalk`) proves selection without one. It is on Brandon's list as a two minute check with a controller. 2026-12-06.
- Phase 2 step 8: the four missing UI sounds were chosen with `search_asset` from ProSoundEffects by title and length and moved from `Audio.SearchNeeded` into `Audio.Tracks`: `menu_open` 9119668978, `menu_close` 9119227893, `tab_switch` 9113885761, `error_soft` 9119981676. `Audio.Verified` stays false until every `SearchNeeded` name has an id (`05-ART-DIRECTION.md` section 13 sets it only when every sound is checked). 2026-12-06.
- HUD decisions taken while judging captures against boards 02 to 04, 2026-12-06. The HUD root and the engine touch controls hide while a screen is open (board 04 shows no HUD behind a panel). `Theme.Component.ToastBottomOffset` 196 to 88, and the toast stack moves with a tween: toasts sat over the character. The banner's top offset follows the event strip's height. The Tracker shows its detail under the title and its clock at the right. Wallet cash is set at `Headline`, gems at `Title`. A thin `TabRule` sits under a panel's tab row. The Next goal chip overlaps the top of the thumbstick's start zone on the phone, as on board 02; it is a button and takes the touch. The `wave` glyph is drawn as a raised hand, and the moon's inner arc clip was widened.
- The Gallery footer keeps two buttons and a hint line; the tip, toast and banner buttons are small ghost buttons in the Notices section (five buttons overflowed the phone sheet). 2026-12-06.
- `Copy.named` keeps its contract: a placeholder with no value stays visible in the line (an existing test asserts it). A test of mine that expected a throw was removed, not the contract. 2026-12-06.
- New suite "Interface copy" (11 tests) over `Config/Text`, `Config/Input` and `Audio.Ui`: banned characters and words, no typed digit, placeholders fill, key names are real `KeyCode`s, no key bound twice in one context, every UI sound name has a track. 2026-12-06.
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
- After the resume, 2026-12-06 01:11 MST:
  - G0.1 again: P7, P9 and P12 now read "works" (captures in Edit and Play show the 3D world, a BillboardGui and a SurfaceGui). Every probe has works, fails with the error, or needs a human; P18 is deferred to Phase 6.
  - G0.3 again: the same nine folders found, `Quarantine` with 1 child, Baseplate and SpawnLocation in place.
  - G0.4 again: read back unchanged: streaming true, 64 / 1024, Opportunistic, PauseOutsideLoadedArea, `GlobalWind` (4, 0, 2), `LightingStyle` Realistic, `PrioritizeLightingQuality` true, zoom 48, mouse lock false, auto loads true.
  - G0.5 passes in its second form, the stop having happened once: "push mode" in place of the sync check (the check failed again at 01:11), and "`save_place` unavailable since Phase 0" in place of the save (`NeedsUserAction` again at 01:11). The save is the first item of `kit/FOR-BRANDON.md` section 1.

### Phase 1

All lines measured 2026-12-06 between 01:47 and 01:56 MST, in Studio playtests on commits 3a582de, fea14c0 and 0c04087 (the last one is the gate's code; G1.1, G1.2, G1.3 and G1.6 were run again on it).

- G1.1 `runTests` through `TestBus` printed `TESTS passed=399 failed=0`, 40 suites. Per suite: Config integrity 21, Config prices 6, Copy integrity 6, copyFill 46, fillNumber 9, Copy 8, Data template 6, Data sessions 2, Data migrations 4, formatNumber 21, formatRate 14, Format 5, luckAdjustedOdds 24, finishChances 4, sizeChances 4, petIncomePerSecond 7, playerMultiplier 7, sprint 21, raceParSeconds 18, offlineEarnings 4, cashMinutesValue 3, jobPay 4, totalLuck 10, contrastRatio 54, blend 4, seasonTier 8, Formulas 8, Hatch distribution 5, Net validators 8, Net remotes 3, StateService 8, EconomyService 5, SettingsService 2, ZoneService 2, ClockService 3, Theme contrast 6, Signal 6, Trove 2, Spring 4, Zones 17. Checked by script against `Vectors`: its 18 groups each have a suite of the same name (the 19th key, `note`, is a sentence, not a group). The runner's failure path was proven earlier with a probe of five wrong assertions.
- G1.2 The playtest console, in order: the ten services log init (AnalyticsHub, ActorService, StateService, ClockService, PolicyFlags, ZoneService, EconomyService, SettingsService, AdminService, DataService), then start in the same order, then "[Server] Boot complete: 10 services"; the client logs "First state snapshot received", init and start for StateController and ClientTestBus, then "Boot complete: 2 controllers". No error and no warning from our code. Two lines that are not ours: ProfileStore's notice that an unpublished place cannot save (see "Verified"), and Studio's Assistant plugin notice from Phase 0.
- G1.3 `dataRoundTrip`: `{ Equal = true, Fields = 147, Differences = {} }`. A session on a test key in the mock store, a full sample written (every field of the template changed or filled), the session ended, a second session started, 147 leaf values compared, the key removed. `dataLoadFailure`, both ways: `{ Kicked = true, Message = "Your save could not load. Nothing was lost. Please join again in a moment.", Admitted = false, Saved = false }` for a store that returns no session and for one that throws. `Saved = false` means the sample stored under the key before the failure read back unchanged after it. The first try of both commands failed and found two real faults (a 51 character key; the mock ignoring `Cancel`); both are under "Decisions".
- G1.4 From the Client datamodel, straight on the remote instances. `StateReady`: 3 calls with arguments it does not take, then 50 in one burst. `SetSetting`: 5 with wrong types, 5 out of range or unknown, 3 with a valid shape and the wrong pairing (`Music = true`), then 50 in one burst. `AdminAction`: 6 with wrong types or out of range amounts (answer `false, bad_arguments` each), 2 with commands a remote may not run (`false, not_found`), then 50 in one burst (2 `bad_arguments`, 48 `rate_limited`). Server counters after: Rejected `StateReady` 5, `SetSetting` 23, `AdminAction` 8; Dropped `StateReady` 48, `SetSetting` 40, `AdminAction` 48. Each number is what the limits predict (2, 10 and 2 a second). Before and after on the server: Settings identical, Cash 0, Gems 0, economy log 0 entries.
- G1.5 `giveCash` 250 on the server at 1796547149.3470 (server time); a watcher on the client reading `ClientTestBus` `getState` `Cash` every frame saw 250 at 1796547149.3941: 0.047 s. A second run through the `AdminAction` remote from the client: asked, answered and visible in 0.066 s; Cash 350, LifetimeCash 350.
- G1.6 `script_grep` in Edit for `[^%.:%w_]wait%(`, `[^%.:%w_]spawn%(` and `[^%.:%w_]delay%(`: no matches, three times. (During play the first pattern finds seven lines, all in Roblox's own `Health`, `Animate` and `PlayerModule` scripts, none under `Source`.) The same search on disk over `src/`: no matches. Files without `--!strict`: the 30 Config modules and `Tests/Vectors` (all `--!nonstrict`, generated data, on purpose) and `Packages/ProfileStore` (vendored, not edited). Every logic module has `--!strict`.
- Also run at the gate, beyond the list: `simulatePlayer` and `removeSimulated` (a simulated actor gets a zone, a policy, its own gems; its public entry appears and goes), `advanceTime` 120 (the clock moved from 7.43 to 8.93 and the world state carried the offset to the client), `teleport` to (0, 20, -700) (zone changed from `loop` to `downtown` within 0.6 s), and the client's snapshot (`Purchases` arrives without `ReceiptIds`).
- `save_place` at 01:55 MST with the note "Phase 1 gate": `NeedsUserAction`, as since Phase 0.

### Phase 2

Session notes (pulls between gates, one line each):

- 26f6eac "component library, focus ring, UI sound, interface copy": `tree` reported `files=99 same=73` on the pull (26 set). About 02:25 MST.
- 3a3c4c1 "UI, input, notification and HUD controllers, HUD regions, Gallery screen": `files=115 same=89` on the pull (26 set). 02:38 MST. First run: boot clean; `Viewport3D:58` threw every frame once the Gallery opened (fixed next commit).
- 07477fa, then f7f0bef (`files=116 same=109`), 6efa3e0 (`same=112`), 4675e72 (`same=115`), 07cbb1d (`same=113`), 3f3783f (`same=115`), all pushed and pulled between 02:44 and 03:00 MST. What they fixed, each seen in a capture first: the Viewport3D turn rate; the Gallery footer; the warning chip running under the rail; the banner covering the notice feed; the goal chip showing a raw number; the Tracker clock overwriting its detail; the Prompt pill 46 design pixels too wide; toasts mid screen; the `wave` and `moon` glyphs. `runTests` on 3f3783f: `TESTS passed=410 failed=0`, 41 suites ("Interface copy" 11).
- Round 1 of the gate scores, 2026-12-06 about 03:35 MST, on 3f3783f plus the wallet rate at `Body` (patched, not yet committed). Three fresh Opus critics read the capture files with only the checklist, the scale and the boards. Gallery 7, HUD 6, glyph sheet 7 (table under "Quality scores"). The critics' other findings, all to be fixed in round 2: the prompt pill's bottom edge is 10 points from the screen bottom on the phone, lower than the engine's jump button; the phone and tablet carrying shots showed no tracker; hover differs from idle only by scale; the hold ring sits under the button's shine; the scroll bar looks like the engine default; card art mixes a model with paw glyph fallbacks; the odds preview shows a pet that is not in the list; "Egg Rush starts soon" has no period while toasts do; the gear's teeth float; the pause bars are heavier than the stroke; the 96 pixel rows from `key` to `taxi` were cut by the scroll edge in every capture.
- First run of the measured lines on the same code (run again on the final code): `glyphCheck` Required 72, Built 72, Failed none. `uiWalk` on the Gallery, Components tab: 56 hits, 56 selectable, none without a ring, none under the touch minimum. `uiWalk` on a confirm and on a hold to confirm modal: 2 of 2 each. Ten Gallery opens and closes with tab changes: PlayerGui 651 instances before, 651 after; a modal opened and closed twice: 5366 before, 5366 after.

## Quality scores

| Surface | Phase scored | Shot names | Your score | Critic score | Final | Weakest two things |
|---|---|---|---|---|---|---|
| Gallery (components), round 1 | 2 | `G2_phone_gallery_1..6`, `G2_tablet_gallery_1..4`, `G2_desktop_gallery_1..5` | 8 | 7 | 7 | Phone: drawn control sizes and the sheet 7.5 points from the top and bottom edge, under the engine top bar. Layout: content stops 80 to 100 pixels short of the edge the footer uses; progress bars change length with their labels; the odds preview sits lower than the first odds row |
| HUD shell, round 1 | 2 | `G2_phone_hud_*`, `G2_tablet_hud_*`, `G2_desktop_hud_*` (idle, carrying, cooldown_toasts_banner) | 7 | 6 | 6 | Secondary text too small at all sizes (rate line, notice line, tracker detail, key hints, badge counts, the minimap N). The cooldown state replaces the button's glyph and color with a gray number |
| Glyph sheet, round 1 | 2 | `G2_tablet_glyphs_1..4`, `G2_desktop_glyphs_1..3` | 8 | 7 | 7 | About ten glyphs a stranger cannot name (book, scroll, shield, trunk, mask, sort, badge, crown and parcel at 24, car). `wave`, `flame` and `thumbs_up` are rougher than the rest |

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
| all 42 files of commit 8f79fd2 (29 Config modules, 9 shared modules, `Tests/Runner`, `Tests/Vectors`, `Packages/ProfileStore`, `SyncProbe`) | each equal to `cksum` on disk | 2026-12-06 |
| Phase 1 gate: all 71 files of commit 0c04087 | `tree` reports `files=71 same=71`; `git status` clean; every file changed since 8f79fd2 also compared line by line with `cksum` on disk (22, then 2, then 7 files) | 2026-12-06 01:55 MST |

## QA results

One line per gauntlet item: id, pass or fail, evidence.

## Session log

One line per session or per gate: date, what was finished, the commit hash, the push result.

- 2026-12-06 · Session 1. The repo was cloned to this Mac (the folder was empty). Phase 0 steps 1 to 10: environment, tool schemas, git proof, probes P1 to P17, P19 and P20, both skills, the place skeleton, the settings, the calibration set, the sync check. Ended at the Studio Setup Stop: no save yet, no Script Sync, and Studio's 3D view blank. Commits 7830afe (pushed) and d7a3f58, then the stop commit; its hash and push result are in `git log`.
- 2026-12-06 01:11 MST · Phase 0 gate. Resumed without the stop's clicks, on Brandon's word. The blank 3D view is fixed (Studio's window was minimized). P7, P9 and P12 run again and work. Push mode from here on; `save_place` unavailable since Phase 0. The commit is "Phase 0 gate"; its hash and push result are in `git log`.
- 2026-12-06 01:58 MST · Phase 1 gate. Shared modules, the runner and 40 suites (399 tests), `Net`, the lifecycle, ten services, two controllers, both test buses. All six gate lines pass. Code commits 8f79fd2, 51f82b2, 3a582de, fea14c0, 0c04087, all pushed. The gate commit is "Phase 1 gate"; its hash and push result are in `git log`.
