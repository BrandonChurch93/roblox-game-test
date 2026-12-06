# 12 · Studio workflow

How to drive Roblox Studio through its built in MCP server for this build. Facts here were read from the official docs on 2026-12-05 (`research/A-studio-mcp-workflow.md`). Tools change: at the start of the build read the live tool schemas in your tool list and trust them over this file. Log every difference under "Verified at build time".

## 1. The tools and what you use them for

Tool names are `mcp__Roblox_Studio__<tool>`. Every call takes `studio_id`.

| Tool | Use in this build |
|---|---|
| `list_roblox_studios` | First call of every session. Find the Studio instance and its `studio_id`. Re-run after any reconnect |
| `get_studio_state` | Is a playtest running, which datamodels exist |
| `execute_luau` | Run Luau in the `Edit`, `Server` or `Client` datamodel. Edit: run generators, probe, set properties. Server and Client during a playtest: call the test bus, read state |
| `search_game_tree`, `inspect_instance` | Look at the place. Cheap ways to check what exists |
| `script_read`, `script_grep`, `script_search` | Read scripts in Studio to confirm sync. Can be stale for scripts open in an editor tab |
| `multi_edit` | Do not use on synced scripts. Only for the fallback sync mode |
| `start_stop_play` | Start and stop a playtest (one client) |
| `get_console_output` | Read the output log after every playtest step. It must be clean |
| `screen_capture` | Look at the viewport, in Edit or Play, optionally from a camera position and look at target you pass |
| `character_navigation`, `user_keyboard_input`, `user_mouse_input` | Drive the player in a playtest: walk somewhere, press keys, click UI |
| `insert_asset`, `search_asset` | Only for the allow list in section 6, and audio search |
| `generate_mesh`, `generate_procedural_model`, `wait_job_finished`, `generate_material`, `generate_animation` | Only under the trial rule in `05-ART-DIRECTION.md` section 9 |
| `http_get`, `skill` | Read official docs and load Roblox's own skills. Known on 2026-12-05: `rbx-unit-test`, `rbx-device-simulator-lua`, `rbx-perf-profiling`, `rbx-scene-analysis`, `rbx-docs-search`, `rbx-debug`, `rbx-instrument-analytics`, `rbx-configs-experimentation`, `rbx-create-skill`. The list can change: use the names the `skill` tool shows. Use them whenever the kit says verify |
| `save_place` | Save with a note. Works only after a human saved the place once |
| `subagent` | Roblox's explore and playtest subagents. Optional. Never accept a pass from the playtest subagent as gate evidence without your own check |
| `upload_image`, `store_image`, `generate_avatar`, `open_cloud_invoke` | Not used in v1 |
| `submit_feedback` | Not used |

## 2. Session start (every session, every time)

1. `list_roblox_studios`. Record `studio_id`, the place name and id in PROGRESS under Environment. If no Studio is listed, retry once a minute for 15 minutes, then stop as BLOCKED.
2. `get_studio_state`. If a playtest is running, stop it.
3. `git status` and `git log -1`. If the working tree has changes you do not recognize from PROGRESS, read the diff before doing anything.
4. Read PROGRESS, `00-README.md`, the phase's Read first files.
5. Confirm sync still works with the quick check in section 4. In push mode there is no sync to check: verify the checksums of the pushed files instead (section 4) and push again any that differ.

## 3. Phase 0 probes

Run each probe once, in the Edit datamodel unless noted, and record the result in PROGRESS under "Probe results" as works, fails (with the error) or needs a human. Later phases read that table instead of guessing.

| Probe | What to try |
|---|---|
| P1 Instances | Create a Folder, a Part and a Model under Workspace, set properties, tag them, read them back, delete them |
| P2 Scripts | Create a ModuleScript by code under `ServerStorage`. Find a way to write its source, trying in this order: `ScriptEditorService:UpdateSourceAsync`, assigning `.Source`, the `multi_edit` tool. Find a way to read it back, in this order: `ScriptEditorService:GetEditorSource`, reading `.Source`, the `script_read` tool. Require it, delete it. Record the first write way and the first read way that work: they are "the write way" and "the read way" for the whole build |
| P3 Terrain | `workspace.Terrain:FillBlock` a small block of Grass and of Water far from the origin, read voxels back, clear it |
| P4 CSG | `GeometryService:SubtractAsync` a cylinder from a block; parent the result; note whether it is a normal union |
| P5 Insert | `insert_asset` the Synty Nature Pack id from `05-ART-DIRECTION.md`. Note where it lands, whether a dialog appeared, its script count |
| P6 Studio properties | For every row of the table in `11-ARCHITECTURE.md` section 14: read it, set it if it differs, read it back. Record one of: set, already right, cannot be set by script (with the error and the value it reads), cannot be read by script. `Workspace.ModelStreamingBehavior` and `Workspace.SignalBehavior` are known to be closed to scripts. Whether `execute_luau` may set the other streaming properties and the two Lighting properties is not certain, so Brandon sets all of them by hand before the build (`16-KICKOFF.md`) and this probe only confirms. Everything later that touches these properties follows what this probe recorded |
| P7 Capture in Edit | `screen_capture` with a camera position and look at target. Note the image size, and whether the tool gives you a file you can keep or only shows you the image. Then set `workspace.CurrentCamera.CFrame` by code and capture without parameters; note which method works. Check the image is a real view of the place and not black or frozen |
| P8 Save | `save_place` with the note "probe". Note the result |
| P9 Playtest | Start play, wait for the character, `execute_luau` on Server (`return #game.Players:GetPlayers()`) and on Client, read the console, capture, stop |
| P10 Bindable from execute_luau | In a playtest, have a server script create a `BindableFunction` in ServerStorage that returns its argument doubled; invoke it from `execute_luau` on Server. If it fails, try the StringValue mailbox described in `11-ARCHITECTURE.md` section 13 |
| P11 Input | In a playtest, `character_navigation` to a point 40 studs away; `user_keyboard_input` a jump; confirm both happened by reading the character's position |
| P12 UI in captures | In a playtest, show a ScreenGui label, a BillboardGui label and a SurfaceGui label; capture; note which of the three appear in the image |
| P13 Device simulation | Load the `rbx-device-simulator-lua` skill and capture the test ScreenGui at a phone viewport. If it cannot be done, the fallback in `14-BUILD-ORDER.md` applies |
| P14 Unit test skill | Load the `rbx-unit-test` skill; note the harness it recommends |
| P15 Fonts | `Font.fromName` with `Theme.Font.Family` in a TextLabel; capture; note whether it rendered |
| P16 Audio | In a playtest, load three ids from `Config/Audio` with `ContentProvider:PreloadAsync`, check `IsLoaded` and `TimeLength` |
| P17 Data store | In a playtest, check whether `DataStoreService` works (it needs a published place and API access). Either result is fine: Studio uses the mock store |
| P18 Mesh generation | Only when Phase 6 reaches the trial: generate one mesh, read its mesh content id, save, start a playtest, confirm it still renders |
| P19 Multi client | Check whether `StudioTestService` can be called from `execute_luau`. If not, multi player behavior is tested with simulated players |
| P20 Limits | Return a 60,000 character string from `execute_luau`; run a loop for 20 seconds. Note any size or time limit |

## 4. Getting code into Studio

**Primary: Script Sync** (built into Studio, two way, resumes by itself).

- Mapping: `src/server` to the Folder `ServerScriptService.Source`; `src/replicated` to the Folder `ReplicatedStorage.Source`.
- File names decide the script type: `Name.luau` is a ModuleScript, `Name.server.luau` a Script that runs on the server, `Name.client.luau` a Script that runs on the client, a folder is a Folder. Do not use the `.local`, `.legacy` or `.plugin` forms. Do not put tags or attributes on scripts. Do not put anything but scripts and folders in the two synced folders.
- Setting it up needs a human once, with a file dialog. Brandon does it before the build (`16-KICKOFF.md`). If it is not there, that is the Studio Setup Stop (`14-BUILD-ORDER.md`).
- Script Sync must write `.luau` files. If a file made in Studio shows up on disk as `.lua`, the "File extension" option in Studio's Script Sync settings is wrong: note it in `kit/FOR-BRANDON.md` and keep writing `.luau` yourself.
- **Quick check** (each session and after any long gap): `src/server/SyncProbe.luau` is a permanent file. Overwrite it so it returns a new string (the current time), wait up to 10 seconds, read `ServerScriptService.Source.SyncProbe` in Studio with the read way from probe P2, and compare. Never delete it: the build has no need to delete files, and a delete can ask for approval.
- Working rhythm: stop the playtest, write files with your normal file tools, wait two seconds, start the playtest. For the first ten edits confirm in Studio that the changed script has the new source; after that spot check.
- If a file fails to sync (a name clash or bad characters), fix the name on disk. Never fix it by editing in Studio.

**Fallback: push mode.** Use only if Script Sync cannot be set up or stops working and Brandon is not there.

- For each changed file, run `execute_luau` in Edit with code that finds or creates the script at the mapped path with the right class and RunContext, and sets its source with the write way from probe P2, passing the file's exact text inside a long bracket string whose level does not occur in the text. If the write way is `multi_edit`, create the empty script with `execute_luau` first and then replace its whole source with `multi_edit`: push mode is the one case where `multi_edit` on a script under `Source` is allowed.
- After each push, compare checksums (below). They must match.
- Keep a list of pushed files and checksums in PROGRESS. On session start, verify all of them and re-push any that differ.
- The repo stays the truth in both modes.

**Checksums** (push mode, and the gauntlet's check that Studio matches the disk in either mode). They need no `node` and no `python`:

- On disk: `cksum <file>` prints two numbers, the POSIX CRC of the file and its size in bytes. It takes several files at once. Git Bash has it.
- In Studio: compute the same CRC over the script's source, read with the read way. Write it once as a Studio only helper:

```lua
local TABLE = table.create(256)
for i = 0, 255 do
	local c = bit32.lshift(i, 24)
	for _ = 1, 8 do
		c = if bit32.btest(c, 0x80000000) then bit32.bxor(bit32.lshift(c, 1), 0x04C11DB7) else bit32.lshift(c, 1)
	end
	TABLE[i + 1] = c
end
local function cksum(text: string): number
	local crc = 0
	local function feed(byte: number)
		crc = bit32.bxor(bit32.lshift(crc, 8), TABLE[bit32.bxor(bit32.rshift(crc, 24), byte) + 1])
	end
	for i = 1, #text do
		feed(string.byte(text, i))
	end
	local n = #text
	while n > 0 do
		feed(bit32.band(n, 0xFF))
		n = bit32.rshift(n, 8)
	end
	return bit32.bnot(crc)
end
```

- **Line endings.** Every file in this repo uses LF: `.gitattributes` makes git check them out that way and the Write tool writes them that way. Studio may hand a source back with carriage returns, so the Studio side always strips them before it computes: `text = string.gsub(source, "\r", "")`, then the CRC and the size of `text`.
- Prove the helper once on `SyncProbe.luau`: its CRC and size in Studio must equal what `cksum src/server/SyncProbe.luau` prints.
- With no Bash tool there is no `cksum`. Compare inside Studio instead: pass the file's exact text into `execute_luau`, the way push mode passes it, and test it for equality with the script's source after stripping carriage returns from both.
- If one file will not match: compare against the disk file with its carriage returns removed, `tr -d '\r' < <file> | cksum` (both commands are pre-approved). If that matches, the file on disk has carriage returns: write it again with the Write tool and move on. If it still does not match after two tries, stop pushing that file in a loop: log both checksums and both sizes in PROGRESS, read the two texts side by side, and fix the real difference.

## 5. Running generators

- Generators are ModuleScripts under `src/server/Build` (synced to `ServerScriptService.Source.Build`). Each returns a table with `run(ctx)`.
- **Always load fresh.** `require` keeps the first result for a ModuleScript for the whole Studio session, for the generator and for every module it requires, Config included. A plain `require` after an edit runs old code against old numbers. So generators are run through this loader, pasted at the top of every `execute_luau` call that runs one:

```lua
local scratch = game.ServerStorage:FindFirstChild("BuildScratch") or Instance.new("Folder")
scratch.Name = "BuildScratch"
scratch.Parent = game.ServerStorage
local seen = {}
local function load(module)
	if seen[module] == nil then
		local clone = module:Clone()
		clone.Parent = scratch
		local ok, result = pcall(require, clone)
		clone:Destroy()
		if not ok then error(result, 0) end
		seen[module] = result
	end
	return seen[module]
end
local Source = game.ServerScriptService.Source
return load(Source.Build.BuildRoads).run({ load = load })
```

- Inside `src/server/Build`, and in any module a generator uses, never call `require` on a module from the repo. Take it from `ctx.load(instance)` inside `run`, with the instance written as a full path from `game` (for example `ctx.load(game.ReplicatedStorage.Source.Shared.Config.World)`). Roblox services are fetched with `game:GetService` as usual. The clone lives in `ServerStorage.BuildScratch`, outside the synced folders, so it never reaches the disk.
- A module that both the game and a generator use (`Ground` is one) must not require anything itself. It takes what it needs as arguments. The game passes modules it got from `require`; a generator passes what it got from `ctx.load`.
- Proof it works, once in Phase 3 and logged: change a number in a Config module on disk, wait for sync, run a generator that prints it, and see the new number.
- Each generator: clears its own output folder, builds, sets collision and streaming properties, adds tags and attributes, returns a table of counts (parts, models, tags by name). Record the counts.
- Keep single calls short. If a generator would run longer than about 20 seconds or create more than about 20,000 instances, split it by zone or block and call it several times.
- `BuildAll` is never one call. It is the ordered list of steps in `Build/BuildAll.luau` (`04-WORLD.md` section 12). Running it means one `execute_luau` call per step and the counts added up. A gate that says "run `BuildAll`" means every step.
- Never build static world content by hand with one off `execute_luau` snippets. If it is in the place, a generator in the repo made it.
- After generators change the place: `save_place` with a note that names what was built.

## 6. Assets: allow list, sanitize, manifest

**Allow list for `insert_asset`** (the only ids you may insert without a logged, argued decision):

- `6933556508` Synty City Pack and `6933438443` Synty Nature Pack, both published by the Roblox account.
- Audio ids for sounds, found as described in section 7.

For anything else: it must be published by the Roblox account or be endorsed, it must be needed, and the decision with the asset's creator, script count and reason goes in PROGRESS before the insert. Never insert an asset whose name contains "Synty" from any other publisher.

**Sanitize every inserted model**, even from the allow list:

1. Insert into `ServerStorage.Quarantine`.
2. Delete every `Script`, `LocalScript` and `ModuleScript` under it, wherever it sits. Count them.
3. Delete every `Tool`, `ClickDetector`, `ProximityPrompt`, `RemoteEvent`, `RemoteFunction`, `BindableEvent`, `ObjectValue` and `StringValue` under it.
4. Delete `Sound` instances you did not choose.
5. Anchor all parts, turn off `CanTouch`, set collisions by the rules in `11-ARCHITECTURE.md` section 12.
6. `script_grep` the whole place for `require(` followed by digits, `getfenv`, `loadstring`, `HttpService`, `MarketplaceService`, `TeleportService`. Nothing may match outside `ServerScriptService.Source` and `ReplicatedStorage.Source`.
7. Sort the clean models into `ServerStorage.Library/<pack>/<category>` with clear names. Generators clone from the Library. The Library itself never ships to clients.

**Manifest**: keep `kit/ASSETS.md` listing every asset id used in the place (models, audio, generated meshes), its creator, what it is used for, and the date added.

**Credits**: for each outside model pack the place really uses, add one plain line to `Game.Credits` that names the pack's maker (for the two Synty packs: one line for Synty Studios). Audio is covered by the line already there. The line follows the copy rules.

**Uploads**: none in v1. No images, no meshes, no audio. Icons are code drawn. If a generated mesh passes the trial it is created by Studio's own tool, not uploaded by you.

## 7. Audio

- Start from `Config/Audio.Tracks`. For each id: in a playtest, create a `Sound`, preload it, check `IsLoaded` and `TimeLength > 0`, and listen for load errors in the console. Mark it verified in PROGRESS.
- For ids that fail and for every entry in `Config/Audio.SearchNeeded`: use `search_asset` with the audio type, or fetch `https://apis.roblox.com/toolbox-service/v2/assets:search?searchCategoryType=Audio&query=<words>&maxPageSize=30&sortCategory=Top` and prefer results from the two licensed publishers: APMOfficial (user id 7462718749) for music and ProSoundEffects (user id 7462895450) for effects. Add `&userId=<that id>` to search one publisher.
- Pick by title and length, verify the same way, then write the id, title and source into `Config/Audio.Tracks` under the key the code uses.
- If nothing suitable exists for a sound, build it from what does: pitch, layer or loop an existing verified sound. Log it.

## 8. Playtests

- One client only. `start_stop_play` to start, wait until `get_studio_state` shows the Server and Client datamodels, then act.
- Read `get_console_output` after starting, after each scripted step and before stopping. Any error or warning that is ours fails the step.
- Drive the game three ways, cheapest first:
  1. **The test bus** (`11-ARCHITECTURE.md` section 13): commands through `execute_luau` on Server. Use it to set up states, advance time, and read results.
  2. **Bots**: server side scripts started through the bus that play through a flow and return a result table.
  3. **Real input**: `character_navigation`, keyboard and mouse tools, for things that must be proven through the real controls and UI: the first minutes of play, driving, every screen opening and closing, a purchase flow, touch layout.
- Multi player behavior is tested with simulated players created by the bus (a fake player record that owns a plot, pets and a position) unless probe P19 showed real multi client tests are possible.
- Stop the playtest before any edit. Edit tools fail during play.
- The `rbx` skills worth loading when their topic comes up: `rbx-unit-test`, `rbx-debug`, `rbx-device-simulator-lua`, `rbx-perf-profiling`, `rbx-scene-analysis`, `rbx-docs-search`, `rbx-instrument-analytics`. List what exists with the `skill` tool in Phase 0 and use the names it shows.

## 9. Captures

Captures are how you see. Take many.

- Use `screen_capture`. In Edit mode pass a camera position and a look at target (or set the camera by code first, whichever probe P7 showed works). In Play mode capture what the player sees.
- Take stills. Record video only to judge motion (a hatch reveal, a car landing, a guardian chase), and then keep it short.
- The shot lists are in `13-QUALITY-BAR.md`. Each shot has a name. For each capture write in PROGRESS: the shot name, the phase, and a verdict against the checklist with a score. If probe P7 showed the tool gives you a file, keep it under `kit/captures/<phase>/<shot>.jpg`. If it only shows you the image, the written verdict is the record and `kit/captures/` stays empty: that is fine, and no gate asks for image files.
- **Capture health.** Studio only draws when its window is on a screen that is on. If a capture comes back black, frozen (the same image after the camera moved) or tiny, wait a minute and try again. If captures stay unusable for 15 minutes, that is a true blocker: write `BLOCKED` with what you saw and stop. `16-KICKOFF.md` tells Brandon to keep the display on and Studio visible.
- Look at the image before you judge it. Describe what is actually in it, then compare with what should be. If you cannot see something the checklist asks about, take another capture closer.
- UI captures: use the `rbx-device-simulator-lua` skill (or the fallback in `14-BUILD-ORDER.md`) for the phone and tablet sizes in `08-UI-UX.md` section 11. If probe P12 showed BillboardGui does not appear in captures, judge nameplates by inspecting their instances and by a SurfaceGui stand in during tests, and note the gap.
- Contact sheets: pets, vehicles, glyphs, homes and guardians are each captured on a neutral stage generated by a Build module (`BuildStage`), lit with the golden hour key frame, in rows with name labels.
- Top down map check: a capture from high above the origin looking straight down, compared by eye with `reference/world-map.jpg`.

## 10. Calibration set (Phase 0, optional but valuable)

Collect a handful of public thumbnails from the games that set the bar, to compare your captures against.

- Candidates by name: Brookhaven RP, Adopt Me, Steal An Egg, Driving Empire, Jailbreak, Dress To Impress, Fisch, Welcome to Bloxburg.
- How: find each game's page through a web search and read the place id from its address (`roblox.com/games/<placeId>/...`). Fetch `https://apis.roblox.com/universes/v1/places/<placeId>/universe` for the universe id. Fetch `https://games.roblox.com/v1/games?universeIds=<id>` and check the `name` is the game you meant. Then fetch `https://thumbnails.roblox.com/v1/games/multiget/thumbnails?universeIds=<id>&countPerUniverse=3&size=768x432&format=Png`, download the image urls with `curl` into `kit/reference/calibration/`, and look at them with the Read tool.
- Write five lines in PROGRESS on what the best of them do well (color, density, lighting, UI) and where Hatch Bay should beat them.
- These are for looking only. Never copy a layout, a character, a logo or a UI. If the endpoints are blocked, skip this without penalty and log it.

## 11. Saving and committing

- `save_place` with a note after every gate, after every generator run that changed the world, and at least every 30 minutes while editing the place.
- `git add -A`, commit with a message that names the phase and step, after every meaningful change. `git push` after every gate.
- What lives where: code, Config, kit and logs in git. Geometry, assets and settings in the place, reproducible from the generators in git.
- Never delete `Workspace.World` wholesale to "start clean" without first confirming the generators can rebuild all of it.

## 12. When things go wrong

| Symptom | Do |
|---|---|
| A tool says no Studio or target not reachable | `list_roblox_studios` again, use the new `studio_id`. Retry up to 15 minutes, a minute apart. Then BLOCKED |
| Edit tool fails | A playtest is probably running. Stop it |
| A script in Studio does not match the file | Sync check. If Script Sync shows a conflict dialog you cannot answer, fall back to push mode for that file and note it for Brandon |
| `script_read` shows old code | Read with the read way from probe P2 instead. A script open in a Studio editor tab can lag |
| A capture is black, frozen or tiny | The capture health rule in section 9 |
| A shell command is refused or asks for approval | Do not try another spelling of it. Use the file tools or a command `CLAUDE.md` lists, and log it |
| `execute_luau` returns nothing or times out | The code ran too long or returned too much. Split the work, return counts instead of lists |
| Studio seems frozen after a big generator | Wait, then `get_studio_state`. Never fire the same generator again until you know the first finished |
| The same error three times | Stop. Load `rbx-debug` or read the docs with `http_get`. Write what you learned. Change approach |
| A probe result turns out wrong later | Fix the probe table and add a line under Verified at build time |
| Something only a human can do | Write it in `kit/FOR-BRANDON.md` with the click path, find the path around it, keep going |

## 13. Research at build time

- Prefer `http_get` and the `rbx-docs-search` skill for Roblox facts. Use WebFetch on `create.roblox.com/docs` as a second source.
- Always verify before first use: the Input Action System API, `UIShadow`, `Font.fromName` families, receipt handling, pass ownership checks, subscription APIs, `PolicyService` fields, `ConfigService`, streaming properties, `AnalyticsService` method names, the restart scheduled signal, catalog search and avatar purchase prompts, `StudioTestService`.
- For each: one line in PROGRESS with the fact, the doc page and the date.

## 14. Never

- Never publish, never change who can access the place, never touch monetization items, never spend Robux.
- Never insert from outside the allow list without the logged decision.
- Never leave a playtest running while you write files or run generators.
- Never claim a gate from memory of an earlier session. Rerun or reread the evidence.
