# A. Roblox Studio built-in MCP + Claude Code workflow (research as of 2026-12-05)

Labels: MEASURED = read in an official doc, changelog, staff announcement, registry or tool source. STATED = secondary source (community post, bug report, third-party README). UNKNOWN = could not verify.

Primary sources used (all fetched 2026-12-05):
- Official MCP doc: https://create.roblox.com/docs/en-us/studio/mcp (last_updated 2026-12-04)
- Open Cloud via MCP doc: https://create.roblox.com/docs/en-us/studio/mcp-open-cloud (last_updated 2026-12-04)
- Script Sync doc: https://create.roblox.com/docs/en-us/scripting/sync (last_updated 2026-12-04)
- File-based workflows doc: https://create.roblox.com/docs/en-us/projects/file-based-workflows (2026-12-04)
- Rojo docs on Roblox: https://create.roblox.com/docs/en-us/projects/rojo , /projects/rojo/partially-managed , /projects/rojo/syncback (2026-12-04)
- DevForum staff announcements (dates in each finding)

Blocked during research (not reachable from this session): github.com release pages for rojo-rbx/rojo, rojo-rbx/rokit, argon-rbx/argon, newreleases.io project pages. Versions below come from crates.io, Homebrew's API and cached GitHub page reads instead.

---

## 1. Built-in Studio MCP server: tools, parameters, limits

**1.1 Current tool list (31 tools).** MEASURED. Source: https://create.roblox.com/docs/en-us/studio/mcp (2026-12-04) plus https://create.roblox.com/docs/en-us/studio/mcp-open-cloud (2026-12-04) for `open_cloud_invoke`.

| Group | Tool | What the doc says |
|---|---|---|
| Scripts | `script_read` | Read a script by dot path (`game.ServerScriptService.MyScript`), whole or line range |
| | `multi_edit` | Several edits to one script in one call; creates the script if the path doesn't exist; needs `datamodel_type` (Edit) |
| | `script_search` | Fuzzy search by script name, max 10 results |
| | `script_grep` | String search across all scripts, max 50 matches |
| Asset and content generation | `generate_animation` | R15 animation from text, or R6 to R15 by asset ID; target rig; duration up to 10 s |
| | `generate_mesh` | Textured 3D mesh from a text prompt |
| | `generate_material` | Custom MaterialVariant; returns base material + variant name |
| | `generate_procedural_model` | ProceduralModel built from primitive parts, configurable attributes, reference images, custom part schemas |
| | `wait_job_finished` | Wait for a procedural model job, return final status |
| | `generate_avatar` | Rigged R15 avatar (body, head, clothing) from a prompt |
| | `search_asset` | Search Creator Store and Creator Inventory (user, group, universe); filter by type, price, tags, scope |
| | `insert_asset` | Insert by numeric asset ID: models, meshes, images, audio, video, animations, packages |
| | `upload_image` | Upload a batch of images from HTTP URLs, returns path to asset ID map |
| | `store_image` | Load a local image file, return an image URI usable by other tools (e.g. as a reference image) |
| Data model exploration | `subagent` | Launch a subagent: types `explore` and `playtest` |
| | `search_game_tree` | Instance hierarchy as a flat JSON array; filter by path, class, keywords; depth limit |
| | `inspect_instance` | All readable properties, attributes, summary of children/descendants |
| Luau execution | `execute_luau` | Run Luau; returns result or error; needs `datamodel_type` = Edit, Client or Server |
| Playtesting | `get_studio_state` | Play state and available datamodel types |
| | `start_stop_play` | Start or stop playtesting |
| | `get_console_output` | Output log |
| | `screen_capture` | Viewport image; optional custom camera position and look-at target; can record video during a playtest |
| Player input | `character_navigation` | Move character to a position or instance path; speed multiplier |
| | `user_keyboard_input` | Ordered key down/up/press, text input, wait; can target UI instances |
| | `user_mouse_input` | Ordered move, click, button down/up, scroll, wait; target instances or screen coordinates |
| Docs and skills | `http_get` | Fetch allowed Roblox doc URLs only (Engine API, Creator docs, Cloud API, perf guides), keyword search |
| | `skill` | Load Roblox skills (debugging, device simulation, docs search, etc.) |
| Place management | `save_place` | Same as File > Save; new place version for cloud places or writes back to local .rbxl/.rbxlx; works with Team Create; no dialogs; never publishes; optional version-history note; the place must have been saved once by a human first |
| Session | `list_roblox_studios` | Connected Studio instances: name, Studio instance ID, place ID (local places by name only) |
| Feedback | `submit_feedback` | Sends a report to Roblox about tool problems; agent may send without asking but tells the user |
| Open Cloud | `open_cloud_invoke` | `method`, `endpoint` (path under https://apis.roblox.com), `body`, `scopes`, `files`; gated by per-game MCP Permissions |

**1.2 `studio_id` on every call.** MEASURED. "Every tool call takes a `studio_id` parameter... Use `list_roblox_studios` to look up the ID." `set_active_studio` was removed on 2026-08-19. Sources: MCP doc (2026-12-04); https://devforum.roblox.com/t/4820583 (2026-08-19). A Studio gets a new Studio ID when it switches places (https://devforum.roblox.com/t/4975849, 2026-11-04), so the Builder must re-list after reopening a place.

**1.3 Tools from your earlier list: confirmation.** MEASURED (same doc). Confirmed present: get_studio_state, start_stop_play, get_console_output, screen_capture, character_navigation, user_keyboard_input, search_game_tree, inspect_instance, http_get, skill, execute_luau (the "run Luau" tool), script_read / multi_edit / script_search / script_grep (script tools), search_asset + insert_asset (Creator Store). Also present and possibly missing from your list: user_mouse_input, generate_mesh, generate_material, generate_procedural_model, wait_job_finished, generate_animation, generate_avatar, upload_image, store_image, subagent, save_place, list_roblox_studios, submit_feedback, open_cloud_invoke.

**1.4 Tools that do NOT exist in the built-in server.** MEASURED by absence from the 2026-12-04 doc. No dedicated camera-control tool (camera is a parameter of `screen_capture`), no terrain tool, no publish tool, no multi-client test tool, no `insert_model` / `run_code` / `run_script_in_play_mode` / `get_studio_mode` (those were names in the archived OSS server; README tools: run_code, insert_model, get_console_output, start_stop_play, run_script_in_play_mode, get_studio_mode; repo archived 2026-04-03, https://github.com/Roblox/studio-rust-mcp-server). `insert_from_creator_store` and the old Creator Store search were replaced by `search_asset`/`insert_asset` on 2026-06-18 (https://devforum.roblox.com/t/4690993).

**1.5 Timeline of additions since March 2026.** MEASURED (staff announcements):
- 2026-02-21 (OSS server): get_console_output, start_stop_play, run_script_in_play_mode, get_studio_mode. https://devforum.roblox.com/t/4415631
- 2026-03-05: server built into Studio; full parity with Assistant tools; list_roblox_studios, set_active_studio; user_mouse_input, user_keyboard_input, character_navigation. https://devforum.roblox.com/t/4474643
- 2026-03-19: insert_from_creator_store, generate_mesh, generate_material, screen_capture ("captures the current Studio viewport in play mode"). https://devforum.roblox.com/t/4527258
- 2026-04-09: playtest subagent (Studio Beta: File > Beta Features > Playtest Agent). https://devforum.roblox.com/t/4566767
- 2026-04-24: explore (Data Model Search) subagent; Quick connect for clients incl. Claude Code. https://devforum.roblox.com/t/4596579
- 2026-06-18: search_asset / insert_asset replace old store tools. https://devforum.roblox.com/t/4690993
- 2026-07-09: creator-authored Skills, usable by MCP clients; `rbx-unit-test` skill. https://devforum.roblox.com/t/4728447
- 2026-08-19: studio_id on every call; set_active_studio removed; place ID in list_roblox_studios. https://devforum.roblox.com/t/4820583
- 2026-11-04: open_cloud_invoke + MCP Permissions; skills rbx-open-cloud-usage, rbx-permissions, rbx-import-asset; playtests no longer pull Studio to the front. https://devforum.roblox.com/t/4975849
- 2026-11-20: screen_capture video recording, save_place, submit_feedback. https://devforum.roblox.com/t/4998177
- 2026-12-03: legacy Open Cloud scopes (badges), rbx-ugc-validation skill; "Publishing through the MCP Server is next." https://devforum.roblox.com/t/5014640
- Generation tools generate_animation, generate_procedural_model, wait_job_finished, generate_avatar, upload_image, store_image appear in the current doc; exact launch dates UNKNOWN.

**1.6 Per-tool parameter schemas.** Partially UNKNOWN. The doc gives descriptions, not JSON schemas. Confirmed parameter names: `execute_luau` takes `code`, `datamodel_type` ("Edit" etc.), `studio_id` (STATED, from a tool-call JSON in https://devforum.roblox.com/t/4909614, 2026-10-02). `open_cloud_invoke` parameters MEASURED (1.1). Everything else: the Builder must read the live schemas from Claude Code's tool list at startup.

**1.7 `execute_luau` context.** MEASURED: target chosen by `datamodel_type` = Edit, Client or Server (MCP doc). STATED: while a playtest runs, tools targeting the Edit datamodel fail (staff reply, https://devforum.roblox.com/t/4820583, 2026-08-19). STATED: in a multi-client local test only one Client and one Server datamodel are addressable, and `require()` from execute_luau returned a fresh module instance rather than the running game's (separate VM), so module-level runtime state is invisible (https://devforum.roblox.com/t/4849810, 2026-09-04, no staff answer). Reading `.Source` and instance properties worked.

**1.8 `execute_luau` security / capabilities.** Mixed.
- STATED: execute_luau runs through the built-in Assistant's `ExecuteLuauTool` -> `CommandExecution` (traceback in https://devforum.roblox.com/t/4994775, 2026-11-17).
- MEASURED: it runs on a capability-restricted thread whose `DataStore` access (via **Save & load data** scopes) and `Network` capability (via **Connect to the internet** + domain allow list) are granted per game in MCP Permissions; "Other capabilities can't be granted." https://create.roblox.com/docs/en-us/studio/mcp-open-cloud (2026-12-04).
- STATED: the full set normally includes LoadUnownedAsset, ScriptGlobals, DataStore, Network; regressions in Sep 2026 (Studio 0.738/0.741, could not `require` modules or parent scripts) and Nov 2026 (0.746, no Network: could not parent scripts, require modules or use HttpService) were fixed by staff on 2026-09-18 and 2026-11-06/11-11. https://devforum.roblox.com/t/4872775 , /t/4909614 , /t/4976763
- STATED: DataStore/MemoryStore writes from execute_luau in Edit fail with "502 Access forbidden"/"InternalError" unless the **Save & load data** write scopes are on; reads work; server scripts in a playtest can write. https://devforum.roblox.com/t/4994775 (2026-11-17, staff reply)
- MEASURED: HTTP from execute_luau needs a place saved to Roblox (known issue: unsaved places can't add allow-list domains). https://devforum.roblox.com/t/4975849 (update 2026-11-05)
- STATED: setting script source from execute_luau via `ScriptEditorService:UpdateSourceAsync` is used in practice (https://devforum.roblox.com/t/4739952, 2026-07-16).
- UNKNOWN (no official statement found): direct `Script.Source` assignment, `InsertService:LoadAsset`, `GeometryService` CSG, Terrain voxel writes (`WriteVoxels`, `FillBlock`), `AssetService:CreateEditableMesh` + MeshPart creation, `MarketplaceService`, and whether plugin-security-only APIs (e.g. `StudioTestService:ExecuteMultiplayerTestAsync`) are callable. Builder must probe these at build time.
- MEASURED (Studio confirmation): Studio shows "Dangerous Command Detected" dialogs for some command-bar code; how this interacts with execute_luau beyond DataStores is UNKNOWN.

**1.9 `execute_luau` timeouts, output size, crash risks.**
- UNKNOWN: Roblox's own execution timeout and result-size cap for execute_luau.
- MEASURED (Claude Code side): stdio MCP servers have no per-request timer; tool timeout defaults to `MCP_TOOL_TIMEOUT` (about 28 hours if unset); default max MCP output 25,000 tokens (`MAX_MCP_OUTPUT_TOKENS`); text results over 50,000 chars are saved to a file; warning at 10,000 tokens. https://code.claude.com/docs/en/mcp (fetched 2026-12-05)
- STATED: deeply nested source (3,000 nested parentheses) crashes Studio via execute_luau (no recursion guard), Studio 0.748. https://devforum.roblox.com/t/5010839 (2026-12-01). Do not send generated deeply nested expressions.

**1.10 `screen_capture`.**
- MEASURED: "Captures the current Studio viewport and returns the image data. Optionally accepts a custom camera position and look-at target. During a playtest, it can also record video... Screenshots remain the default because they're much cheaper." (MCP doc 2026-12-04; video added 2026-11-20).
- MEASURED (Assistant's screen-capture subagent, which wraps the same tool): captures "your 3D viewport (both Edit and Play modes)"; MCP clients "have direct access to the underlying screenshot tool." https://create.roblox.com/docs/en-us/assistant/guide (2026-12-04). So Edit-mode capture is supported; the camera parameters make positioning `workspace.CurrentCamera` via execute_luau unnecessary (whether that also works: UNKNOWN).
- STATED: viewport only, not the whole Studio window; output matched viewport pixel size (1920x668 in the report); in Play mode the capture omitted BillboardGui, default ProximityPrompt UI and the Roblox top bar. https://devforum.roblox.com/t/4736693 (2026-07-14). Fix status UNKNOWN.
- STATED: Play-mode execute_luau / screen_capture / keyboard input returned "Target is not reachable" on Windows, fixed 2026-05-27. https://devforum.roblox.com/t/4648112

**1.11 Generation limits.** MEASURED: procedural models capped at 50 per rolling 24 h (Assistant guide, 2026-12-04; presumably shared with MCP, UNKNOWN). generate_mesh max triangle count optional, default 10,000 (https://devforum.roblox.com/t/4527258, 2026-03-19); STATED max 20K (staff, Q&A video 2026-03-31). generate_animation max 10 s (MCP doc). Playtest subagent: Beta flag required, 50 turns max, daily usage cap, false passes possible, no real-time reflexes (https://devforum.roblox.com/t/4566767, 2026-04-09).

**1.12 Multi-client tests.** MEASURED: `start_stop_play` starts a single Play Client session. Multi-client is `StudioTestService:ExecuteMultiplayerTestAsync(n, args)`: plugin scripts only, up to 8 clients, one session per Studio, `AddPlayers`/`EndTest` from the server DataModel. https://create.roblox.com/docs/en-us/reference/engine/classes/StudioTestService (2026-12-04). Whether execute_luau can call it: UNKNOWN. STATED: the community plugin "Rehearse" wraps this with 1-8 clients and is driven by agents over the Studio MCP; tested on macOS Studio 0.748 (https://devforum.roblox.com/t/5001342, 2026-11-23).

**1.13 Logs.** MEASURED: `LogService:GetLogHistoryAsync` reads Team Test server/collaborator logs (512 messages max), usable by agents over MCP; Team Test only. https://devforum.roblox.com/t/4989734 (2026-11-13).

---

## 2. Setup on macOS for Claude Code

**2.1 Enable in Studio.** MEASURED: Assistant > `…` > **Manage MCP Servers** > turn on **Enable Studio as MCP server**; green indicator shows connected clients. Status also in Studio's bottom-right "MCP" button (since 2026-11-04). MCP doc 2026-12-04.

**2.2 Binary path.** MEASURED: `/Applications/RobloxStudio.app/Contents/MacOS/StudioMCP`, stdio transport. JSON server key used by Roblox: `Roblox_Studio`. MCP doc.

**2.3 Claude Code connection.** MEASURED: Quick connect supports Claude Code (Assistant Settings > MCP Servers > Quick connect > toggle Claude Code; then restart the client). Manual: Claude Code's syntax is `claude mcp add [options] <name> -- <command> [args...]` with `--scope user|project|local` (https://code.claude.com/docs/en/mcp). Resulting command (assembled from the two MEASURED sources):
```
claude mcp add --scope user Roblox_Studio -- /Applications/RobloxStudio.app/Contents/MacOS/StudioMCP
```
or a project `.mcp.json`: `{"mcpServers":{"Roblox_Studio":{"command":"/Applications/RobloxStudio.app/Contents/MacOS/StudioMCP"}}}`.

**2.4 Tool name prefix.** MEASURED rule: Claude Code names tools `mcp__<server>__<tool>`. STATED in the wild: `mcp__Roblox_Studio__execute_luau` (Claude transcript in https://devforum.roblox.com/t/4872775, 2026-09-14). So expect `mcp__Roblox_Studio__*`. Quick connect's server name is presumably `Roblox_Studio` too (UNKNOWN; check `claude mcp list`).

**2.5 Known issues.**
- STATED, fixed: Claude Code 2.1.281+ broke the connection (~2026-09-25); staff workaround `MCP_PROTOCOL_NEGOTIATION=legacy claude`; Studio-side fix 2026-09-27. https://devforum.roblox.com/t/4896239
- STATED, macOS: new Studio windows sometimes don't start the MCP server until "Enable Studio as MCP server" is toggled off/on; staff diagnostic involves `killall RobloxStudio` and clearing `~/Library/Roblox/AssistantSettings/`. https://devforum.roblox.com/t/4858349 (2026-09-08). Fixed status UNKNOWN; 2026-11-04 notes fix for the setting turning itself off after restart.
- STATED: periodic disconnects (every 5-15 min, July), list_roblox_studios returning none until re-listed (Nov). https://devforum.roblox.com/t/4717243 , /t/4737086 , /t/4970750. MEASURED fixes for "method not implemented" and server disabling itself (2026-08-19) and "No clients connected" / drop after reconnect (2026-11-04).
- MEASURED: playtests started from MCP no longer pull Studio to the front (2026-11-04). STATED: focus stealing still sometimes happens on start/stop (Windows report, https://devforum.roblox.com/t/4986004, 2026-11-10). Studio does not need focus to run tools: no source says it does (UNKNOWN for certain).
- STATED: script_read / script_grep can return stale source for scripts open in an editor tab and edited during the session; edits computed from them can corrupt scripts. Ground truth: `ScriptEditorService:GetEditorSource(script)`. https://devforum.roblox.com/t/4739952 (2026-07-16)
- STATED: multi_edit fails on whitespace mismatches (aligned `=`), and fails if the target script name collides with a property/method name of its parent (e.g. `Workspace.Remove`). https://devforum.roblox.com/t/4684713 (2026-06-16), /t/4760715 (2026-07-28)
- MEASURED: save_place works only after a human has saved the place once. Publishing is not available through MCP yet (2026-12-03). `open_cloud_invoke` with `universe-places:write` can "publish place versions" through Open Cloud (MCP Open Cloud doc), but that needs a place file upload; whether the agent can do that end to end: UNKNOWN.
- MEASURED: DataStores in Studio need a published game, **Game Settings > Security > Enable Studio Access to API Services**, and for execute_luau also MCP Permissions **Save & load data** scopes. Studio uses live data stores. https://create.roblox.com/docs/en-us/studio/mcp-open-cloud , https://create.roblox.com/docs/en-us/cloud-services/data-stores (2026-12-04). STATED: `GetDataStore` throws in an unpublished place (https://devforum.roblox.com/t/5001342).
- STATED: MCP Permissions can't be saved for a local .rbxl with no universe ("no universe context"). https://devforum.roblox.com/t/4981995 (title only read).
- MEASURED: MCP Permissions default to **Balanced** per game; only the human can change them; the agent cannot. Uploads are permanent and cannot be deleted by Open Cloud.

---

## 3. Official Roblox Studio plugin for Claude Code

**3.1** UNKNOWN whether one exists now; none found. MEASURED (2026-07-09 staff reply): "currently we don't package roblox mcp as a plugin." https://devforum.roblox.com/t/4728447. No official `/plugin` marketplace entry from Roblox appeared in searches; the Claude Code plugin marketplaces found (WEPPY, nocodehack, scenario-labs) are third-party (STATED).

**3.2** MEASURED: Roblox delivers its skills to MCP clients through the `skill` tool automatically, including creator-authored skills from the Assistant Skills tab. Built-in skills: rbx-configs-experimentation, rbx-create-skill, rbx-debug, rbx-device-simulator-lua, rbx-docs-search, rbx-instrument-analytics, rbx-perf-profiling, rbx-scene-analysis, rbx-unit-test (https://create.roblox.com/docs/en-us/assistant/skills, 2026-12-04), plus rbx-open-cloud-usage, rbx-permissions, rbx-import-asset (2026-11-04) and rbx-ugc-validation (2026-12-03). Tool names are unchanged by any of this.

---

## 4. Source control workflow (December 2026)

**4.1 Roblox's official framing.** MEASURED: three workflows: Studio-native (Script Sync copies scripts to Git; place is source of truth), partially managed (Rojo; Git owns code, place owns world), fully managed (Rojo + CI). Roblox says start with the simplest; Studio-native fits fewer than five creators on a single-place game. "Roblox is working toward first-party, file-based workflows." https://create.roblox.com/docs/en-us/projects/file-based-workflows (2026-12-04)

**4.2 Script Sync (Studio built-in).** MEASURED (https://create.roblox.com/docs/en-us/scripting/sync, 2026-12-04):
- Two-way sync of Script, LocalScript, ModuleScript and Folder instances with a disk directory. Setup: Explorer > right-click folder > **Script Sync > Sync with Directory…** > pick directory (a native file dialog, so a human step).
- Remembered per place; resumes automatically on reopen ("Auto resume sync on place open"). Conflicts on resume open a dialog unless **Resume conflicted sync on place open** is set to prefer disk or Studio (default "Do not resume").
- Children created/renamed/deleted on disk sync automatically under a synced folder. Limits 10,000 scripts per top-level synced instance, 128 top-level instances.
- Naming: `name.luau` ModuleScript, `name.server.luau` Script (RunContext Server), `name.client.luau` Script (RunContext Client), `name.local.luau` LocalScript, `name.legacy.luau`, `name.plugin.luau`, `name/init.*.luau` script with children.
- Caveats: other instance types inside a synced folder are ignored; don't sync scripts with attributes or tags (data loss risk); don't sync folders mixing scripts and other instances.
- Status: the June 2026 Roblox video called it "still in beta" (https://create.roblox.com/docs/en-us/videos/how-to-start-coding-with-ai-on-roblox-mcp, 2026-06-11); the current doc has no beta label. Whether it still needs a Beta Features toggle: UNKNOWN. A Sep 2026 regression (sync icons missing) was a UI bug, reverted 2026-09-14 (https://devforum.roblox.com/t/4860231).
- Roblox's own MCP getting-started video uses Script Sync + Studio MCP + git (2026-06-11).

**4.3 Rojo.** MEASURED:
- Latest: 7.7.1 (crates.io, published 2026-10-02; Homebrew formula 7.7.1 with arm64 bottles). Roblox docs pin `rojo-rbx/rojo@7.7.1`.
- 7.7.0 (crates.io 2026-07-02): `rojo syncback` (one-time import from a saved place/model file into project files, scoped by `syncbackRules`); serve moved from long polling to websockets + MessagePack; DNS-rebinding protection; `init.plugin.luau`. https://newreleases.io/project/github/rojo-rbx/rojo/release/v7.7.0 and https://create.roblox.com/docs/en-us/projects/rojo/syncback
- Commands: `rojo plugin install`, `rojo init`, `rojo build -o x.rbxl`, `rojo serve`, `rojo sourcemap`. https://create.roblox.com/docs/en-us/projects/rojo
- Connecting needs a human click: "In Studio, click **Connect** in the Rojo plugin" (Roblox partially-managed doc). STATED: "Rojo's plugin has no API for other plugins" (Rojo Manager author, https://devforum.roblox.com/t/4980026, 2026-11-07). Third-party Rojo Manager 1.5.1 (macOS beta) adds auto-connect via a patched bridge plugin and its own MCP server.
- Rojo overwrites Studio edits to Rojo-managed scripts on next sync; use `$ignoreUnknownInstances: true` for content folders; MeshParts can't be synced by Rojo. MEASURED, partially-managed doc.

**4.4 Argon.** STATED: README advertises two-way sync of code and other instances, building, CI. https://github.com/argon-rbx/argon. Version and auto-connect: UNKNOWN (release page blocked).

**4.5 What AI developers actually do.** STATED:
- Script Sync folder + agent + VS Code for diffs (https://devforum.roblox.com/t/4684713, 2026-06-15).
- "rojo (or a two-way sync like azul) so your scripts live as files on disk; claude code / codex pointed at that folder; the studio MCP turned on" (https://devforum.roblox.com/t/4988062, 2026-11-13).
- One Claude Code user uses Studio MCP only to inspect, never for playtests, because it is slow (same thread 4684713, 2026-09-02).
- Roblox staff (2026-03-31 Q&A): MCP-written scripts go straight into the DataModel with no setup, but for git "the recommended way right now is either use Rojo or file sync"; much of MCP's token use comes from script text going through the channel. https://create.roblox.com/docs/en-us/videos/assistant-mcp-server-and-more-roblox-staff-q-a

**4.6 Recommendation: (b) Studio Script Sync**, with these rules:
- Code lives only in the repo; the Builder writes `.luau` files with its normal file tools; Script Sync pushes them into Studio. It uses MCP for the world (execute_luau), inspection, playtests, screenshots and `save_place`, and never edits scripts through `multi_edit` / execute_luau source writes (anything it does write that way still syncs back to disk, so git catches it).
- Why not Rojo: needs a human Connect click every Studio session, and overwrites any MCP script edit. Why not MCP push: git is not the source of truth, token-heavy, stale-read bug, and regressions in script parenting (Sep and Nov 2026).
- Inference, not a finding: a minimal Rojo project file that maps the same folders can still be used only for `rojo sourcemap` so `luau-lsp analyze` resolves instance requires. Script Sync's `.server.luau`/`.client.luau`/`init` naming matches Rojo's, but `.local.luau`/`.legacy.luau` do not (UNKNOWN how Rojo's sourcemap treats them; avoid them).
- Make the world reproducible from git (recommendation): keep world-building Luau as repo files that the Builder runs through execute_luau, so the place can be rebuilt; `save_place` with notes gives Roblox version history.

One-time human steps per option:
- (b) Script Sync: install Studio; create/publish the place (File > Publish to Roblox, which also enables DataStores/HTTP/MCP Permissions) or save once; enable Studio MCP and Quick connect Claude Code; in Studio Settings set "Resume conflicted sync on place open" to prefer disk; create one script-only Folder per runtime location (e.g. ServerScriptService/Server, ReplicatedStorage/Shared, StarterPlayer/StarterPlayerScripts/Client) and do **Script Sync > Sync with Directory…** for each into the repo; set MCP Permissions; enable Studio API access if DataStores are used.
- (a) Rojo: `rokit install` (or brew), `rojo plugin install`, open the place, then every session: run `rojo serve` and click **Connect** (and accept the initial sync prompt) in the Rojo plugin. Plus the same MCP/permissions steps.
- (c) MCP push: only the MCP/permissions steps; no file sync at all.

---

## 5. Terminal tooling on macOS (Apple Silicon)

| Tool | Latest version (source, date) | Install | Apple Silicon |
|---|---|---|---|
| Rojo | 7.7.1 (crates.io, 2026-10-02) | `brew install rojo` or rokit | Yes: Homebrew arm64 bottles (MEASURED) |
| Rokit | 1.2.0 (crates.io, 2025-09-30); GitHub may be newer (UNKNOWN) | `curl -sSf https://raw.githubusercontent.com/rojo-rbx/rokit/main/scripts/install.sh \| bash`, then `rokit init`, `rokit add <owner/repo>`, `rokit install` (https://github.com/rojo-rbx/rokit, cached read) | UNKNOWN from README; recommended by Roblox docs |
| luau-lsp | 1.70.1 (GitHub releases, 2026-09-27, cached read) | `rokit add JohnnyMorganz/luau-lsp`; Roblox's partially-managed doc says `rokit install` gets luau-lsp | UNKNOWN asset name; not in Homebrew |
| selene | 0.33.0 (crates.io, 2026-11-30) | `brew install selene` or rokit | Yes (arm64 bottles) |
| StyLua | 2.6.0 (crates.io, 2026-10-10) | `brew install stylua` or rokit | Yes |
| Lune | 0.11.2 (crates.io + Homebrew, 2026-11-30) | `brew install lune` or rokit | Yes |
| Wally | 0.3.2 stable; 0.4.0-alpha.1 (crates.io, 2026-10-12) | `brew install wally` or rokit | Yes |
| Aftman | 0.3.0 (2024-05-21) | superseded in Roblox docs by Rokit | Yes (bottles) |
| luau (luau-analyze CLI) | 0.749 (Homebrew) | `brew install luau` | Yes |
| Jest-Lua | jest-globals 3.10.0 (README, Wally) | `JestGlobals = "jsdotlua/jest-globals@3.10.0"` in wally.toml dev-dependencies | runs only inside Roblox, not Lune (README) |
| TestEZ | UNKNOWN (GitHub blocked) | Wally | n/a |

Notes:
- MEASURED: Roblox's example `rokit.toml` pins `rojo-rbx/rojo@7.7.1`, `upliftgames/wally@0.3.2`, `lune-org/lune@0.10.4` (older than current Lune). https://create.roblox.com/docs/en-us/projects/rojo
- MEASURED: Roblox's `rbx-unit-test` skill detects Jest-Lua or TestEZ, else uses a built-in harness, and runs tests in Play (https://create.roblox.com/docs/en-us/assistant/skills).
- STATED: LuneTest (community, 0.x, Rojo-based) runs pure-logic specs in Lune in ~0.2 s for 6,000 tests and sends engine-dependent specs to a background Studio. https://devforum.roblox.com/t/4914875 (2026-10-04)
- Lune can run pure Luau modules from the terminal (MEASURED: Roblox doc calls it a "standalone Luau runtime"); modules that touch Roblox services need stubs.
- Homebrew bottle data: https://formulae.brew.sh/api/formula/<name>.json (fetched 2026-12-05).

---

## 6. Guidance and pitfalls from developers building with agents + Studio MCP

All STATED unless marked.
1. Keep scripts on disk, not in the MCP channel; agent edits files, MCP is for seeing and running Studio (https://devforum.roblox.com/t/4988062, 2026-11-13; https://devforum.roblox.com/t/4684713, 2026-06-15; Roblox's own video, MEASURED, 2026-06-11).
2. Large script edits through multi_edit fail on whitespace and stale reads; verify with `ScriptEditorService:GetEditorSource` (t/4684713, t/4739952).
3. Separate-VM trap: requiring a module from execute_luau during a test gives a fresh copy, so its state is not the game's state; read instances/attributes instead (t/4849810).
4. Playtests via MCP are slow and token-heavy; screenshots are cheap, video only for motion (staff, MEASURED, t/4998177). Use the playtest subagent (beta) to offload playtests to Roblox's model, but expect false passes (MEASURED, t/4566767).
5. Explicit `studio_id`, re-list after reopening a place; Edit-targeted tools fail while a playtest is running (MEASURED, t/4820583 and t/4975849).
6. Short project notes file (CLAUDE.md) with folder layout and naming, small tasks, playtest after every change (t/4988062).
7. Token-efficient pattern from Roblox staff: drive the StudioMCP binary from a script (e.g. `uv run python test.py /Applications/RobloxStudio.app/Contents/MacOS/StudioMCP`) to make CLIs/skills instead of many chat tool calls (staff Urukeli, https://devforum.roblox.com/t/4988381, 2026-11-18).
8. Plugins are not reachable by MCP unless the plugin exposes its own API (e.g. bindable events); see flipbook-labs/agent-gateway (staff reply, t/4988381).
9. Multiplayer testing: StudioTestService-based plugins like Rehearse (1-8 clients, ~8-12 s per session start) (t/5001342).
10. Community skill libraries exist (roblox-brain v3, 23 skills incl. a Studio MCP skill, https://devforum.roblox.com/t/4894055, 2026-11-30 update).
11. No published full-game post-mortem from an AI-built Roblox game with concrete metrics was found (UNKNOWN).

---

## Open questions the Builder must verify at build time

1. Run `claude mcp list` and read the live tool schemas; confirm the server name (`Roblox_Studio`) and prefix (`mcp__Roblox_Studio__`), and record each tool's exact parameters.
2. `list_roblox_studios` returns the target place; record `studio_id`; re-list after any reopen.
3. Probe execute_luau in Edit: print `tostring(SecurityCapabilities.fromCurrent())`; test `Instance.new("Script")` parenting, `script.Source = ...` vs `ScriptEditorService:UpdateSourceAsync`, `InsertService:LoadAsset`, `GeometryService:SubtractAsync`, `workspace.Terrain:FillBlock`, `AssetService:CreateEditableMesh` + `CreateMeshPartAsync`, `HttpService`, `DataStoreService` reads/writes, `MarketplaceService`.
4. Measure execute_luau's timeout and maximum returned text size with a controlled long loop and a large return string.
5. screen_capture: confirm it works in Edit mode with the camera position/look-at parameters; note output resolution; check whether BillboardGui/ProximityPrompt UI now appear in Play captures.
6. Confirm Script Sync is available without a Beta Features toggle in this Studio build, that the human-configured folders are syncing (edit a file on disk, read it back through MCP), and whether disk changes apply during Play mode.
7. Confirm `save_place` works (human must have saved once) and that version-history notes appear.
8. If DataStores are used: confirm the place is published, Studio API access is on, MCP Permissions **Save & load data** scopes are on; test a read and a write.
9. Check whether `start_stop_play` steals focus on macOS in this build and whether tools keep working with Studio in the background.
10. Check whether execute_luau can call `StudioTestService:ExecuteMultiplayerTestAsync`; if not, multi-client tests need a local plugin (e.g. Rehearse) or are out of scope.
11. Confirm `generate_mesh` / `generate_procedural_model` / `generate_material` quotas (procedural models: 50 per 24 h in Assistant) and whether generated assets need human confirmation dialogs.
12. Check whether `insert_asset` shows a selection/approval UI to the human or inserts directly.
13. Verify Rokit's current version and Apple Silicon builds for luau-lsp before pinning in `rokit.toml`.
14. Check whether publishing via MCP has shipped (Roblox said 2026-12-03 it is "next").
