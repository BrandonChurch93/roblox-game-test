# PROGRESS

STATUS: BUILDING Phase 0

This file is the Builder's memory. Read it first, every session. Update it after every step that changes the place, the repo or a decision. Write like a lab notebook: what you did, what you measured, what you decided, with dates. Newest entries go at the bottom of each section.

The `STATUS:` line above is the status. It holds exactly one of: `NOT STARTED`, `BUILDING Phase N`, `BUILDING Addendum NN`, `STUDIO SETUP STOP`, `QUALITY HOLD`, `BLOCKED`, `BUILD COMPLETE`. Set `BUILDING Phase N` at the start of every phase; the step you are on goes under "Current step" below. To change the status, replace that one line. Never add a second status line anywhere. When the kit says to set, write or remove a status, this line is what it means.

## Stop notes

What a stop has to say goes here, newest first, each with its date: the list of the Studio Setup Stop, the score table of a QUALITY HOLD, the evidence of a BLOCKED, the summary of BUILD COMPLETE. Leave old notes in place when the build goes on.

## Phase table

| Phase | Name | State | Gate passed on | Notes |
|---|---|---|---|---|
| 0 | Ground | doing | | Started 2026-12-06 |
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
Step: 4 (Studio). Steps 1 and 3 are done. Step 2 is done as far as the schemas go (see "Verified at build time").
What is half done right now, and how to pick it up: `list_roblox_studios` returns an empty list. Retrying once a minute for 15 minutes from 00:31 MST on 2026-12-06 (`12-STUDIO-WORKFLOW.md` section 2). Steps 5 to 8, 10 and 11 all need Studio and have not started. Step 9 (calibration set) needs no Studio.

## Environment

- Operating system, and which shell tool Claude Code has here (Bash or PowerShell): macOS (`uname -sr` prints Darwin 24.6.0). The shell tool is Bash (zsh profile). The kit's kickoff notes assume a Windows PC; this build runs on a Mac, so the Git Bash and `powercfg` notes do not apply here. Recorded 2026-12-06 00:31 MST.
- `git` version: git version 2.49.0
- Studio tool prefix: `mcp__Roblox_Studio__` (as the kit expects)
- `studio_id` (changes when the place is reopened; record the newest with its date): none yet. `list_roblox_studios` returned `{"studios":[]}` on 2026-12-06 at 00:31 and 00:32 MST.
- Place name and place id: not known yet
- Code sync mode: Script Sync or push mode: not decided yet (needs Studio)
- The write way and the read way for script sources (probe P2): not probed yet
- Captures: kept as files, or shown only (probe P7): not probed yet
- Repo path on this machine: /Users/brandonchurch/Desktop/roblox-game (cloned from origin on 2026-12-06; the folder was empty before that)

## Probe results

| Probe | Result | Notes |
|---|---|---|
| P1 Instances | | |
| P2 Scripts | | |
| P3 Terrain | | |
| P4 CSG | | |
| P5 Insert | | |
| P6 Studio properties | | |
| P7 Capture in Edit | | |
| P8 Save | | |
| P9 Playtest | | |
| P10 Bindable from execute_luau | | |
| P11 Input | | |
| P12 UI in captures | | |
| P13 Device simulation | | |
| P14 Unit test skill | | |
| P15 Fonts | | |
| P16 Audio | | |
| P17 Data store | | |
| P18 Mesh generation | | |
| P19 Multi client | | |
| P20 Limits | | |

## Studio settings

| Where | Property | Wanted | Read back | Set by |
|---|---|---|---|---|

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

## Decisions made by the Builder

One line each: the decision, why, the date. Include every fallback taken and every constant added to Config.

- Commit email for this repo set to `BrandonChurch93@users.noreply.github.com` with `git config user.email` (repo only). Git already had a global identity, so the kit did not ask for this, but the first Phase 0 commit (7830afe) went out under the global Gmail address and this repo is public. Later commits use the noreply address the kit names. History is not rewritten. 2026-12-06.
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
