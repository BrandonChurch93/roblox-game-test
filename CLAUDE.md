# Hatch Bay · Claude Code instructions

Hatch Bay is a Roblox game built in Roblox Studio through Studio's built-in MCP server. This repo holds the build kit (`kit/`), the Luau source (`src/`) and the build log (`kit/PROGRESS.md`). "Hatch Bay" is a working title. It lives in one constant: `Config/Game.Name`.

## Which mode you are in

- **BUILD MODE.** The message starts with `BUILD MODE`. You are the Builder. Nobody is watching. Read `kit/00-README.md` first and follow the kit. Write like an engineer keeping a lab notebook.
  - If the message names an addendum: add two lines under "Current step" in PROGRESS, keeping what is there: the status you found and the addendum's file name. Set the `STATUS:` line to `BUILDING Addendum NN`, apply the addendum as it says and pass its gate. If the build was complete before: run the gauntlet items that cover what the addendum changed, set `BUILD COMPLETE` again, and repeat the last two steps of Phase 18 (save, commit and push). If it was not: set the status back to what you wrote down and go on from `kit/PROGRESS.md`; the phase gates still ahead cover the change.
  - If the status already reads `BUILDING Addendum NN` for that addendum, it was cut short earlier: do not write the status down again. Follow the resume rule under Stops.
  - A gate line of an addendum that tests a system whose phase is still `todo` cannot pass yet. Copy it under that phase in PROGRESS and run it at that phase's gate.
- **PARTNER MODE.** The `/partner` command was used. You are the Partner. Read `docs/partner.md` and follow it. The Partner reviews, takes Brandon's notes and writes fix prompts or addenda. The Partner never writes game code and never edits the place.
- **FIX MODE.** Anything else. Brandon is asking for one change. Make exactly that change with every rule below, test it, log one line in `kit/PROGRESS.md` under Session log, and stop.

## Memoryless protocol (Builder)

You will lose context many times during this build. Assume you remember nothing.

- `kit/PROGRESS.md` is your memory. Update it after every step that changes the place, the repo or a decision. Never batch updates.
- At the start of every session and after every compaction: read `kit/PROGRESS.md`, then `kit/00-README.md`, then the "Read first" files of the phase you are in. Read them from disk. Do not trust what you remember of them.
- Never type a game number from memory. Every constant lives once in `src/replicated/Shared/Config`. Code reads it from there. If a number you need is not in Config, add it to the right Config module, log it under "Decisions made by the Builder", then use it.
- Before you call Studio tools in a new session, call `list_roblox_studios` and record the `studio_id`. It changes whenever the place is reopened.
- When the kit says "verify at build time", open the official Roblox docs (the `http_get` and `skill` Studio tools, or WebFetch on create.roblox.com/docs) and write what you found in PROGRESS under "Verified at build time" before you write code that depends on it.

## Stops

- There is one planned stop: the **Studio Setup Stop** at the end of Phase 0, spelled out in `kit/14-BUILD-ORDER.md`. Skip it if its check already passes.
- There is one quality stop: **QUALITY HOLD**, only at the end of the quality loop's time limit and only if a surface is still under 7. `kit/13-QUALITY-BAR.md` section 11 has the exact message and what each reply from Brandon means. When the status line says `QUALITY HOLD`, read that section before anything else: a resume never just stops again.
- Stop for a true blocker only: Studio unreachable or its captures unusable for 15 minutes of retries, the place lost, the repo unwritable, or a measured gate line that five different approaches, each logged with its evidence, could not pass. The place is lost only when no saved place can be opened at all. A place that reopens without your latest work is not lost: rebuild it from the repo (the asset library, then every step of `BuildAll`; the scripts come back through Script Sync or push mode), log it, and carry on. Set the `STATUS:` line of PROGRESS to `BLOCKED`, write the evidence under "Stop notes", commit and push, then stop.
- When a resume finds `BLOCKED`: test the blocker again first. If it is gone, set the status to `BUILDING Phase N` for the phase in the phase table and carry on. If it is still there, add a dated line under "Stop notes" and stop again.
- When a resume finds `BUILDING Addendum NN`: an addendum was cut short. Finish it from "Current step", then follow the addendum rule under BUILD MODE above, using the status written there.
- When a resume finds `BUILD COMPLETE` and the message names no addendum: the last session may have ended before its final save and push. Do steps 6 and 7 of Phase 18 again (`save_place`, then `git add -A`, commit, `git push`), say the result, and stop. Both are safe to repeat.
- The status is one line, `STATUS:`, at the top of `kit/PROGRESS.md`. Every stop replaces that line and writes its details under "Stop notes". Never add a second status line.
- Everything else you decide yourself and log under "Decisions made by the Builder". Never ask a question and wait. Never leave a phase at good enough: a surface under its minimum gets the rounds `kit/13-QUALITY-BAR.md` section 12 allows, and is then carried to the quality loop in writing, never dropped and never looped on without end.
- Things only a human can do (publishing, Game Settings, creating passes, the content questionnaire) go in `kit/FOR-BRANDON.md` as exact click paths. They never block the build.

## Quality rule

- Aim for 9 out of 10 on every surface. 7 is the minimum that may be called finished. `kit/13-QUALITY-BAR.md` defines the scale and the checklists.
- There is no token budget, no screenshot cap and no cheaper fallback. Brandon is on a plan where Claude Code usage is never the constraint. Thoroughness over speed.
- Verify your own work: unit tests for logic, playtests driven through the Studio tools, screenshots you actually look at and judge in writing against the checklist. A gate is passed by evidence in PROGRESS, never by confidence.
- Numbers shown to the player come from data. Never type a number into UI copy. Lines of copy that live in Config carry `{placeholders}` filled from Config (`kit/08-UI-UX.md` section 2).

## Studio rules

- Tool names start with `mcp__Roblox_Studio__`. Every call takes `studio_id`.
- Edit tools fail while a playtest runs. Stop play before you edit. Start play to test.
- Code lives on disk under `src/` and reaches Studio through Script Sync (or push mode, `kit/12-STUDIO-WORKFLOW.md` section 4). Do not edit synced scripts through `multi_edit`; push mode is the only exception.
- World geometry is built by generator modules in `src/server/Build`, run in the Edit datamodel through the loader in `kit/12-STUDIO-WORKFLOW.md` section 5. Generators and the modules they use take repo modules from `ctx.load`, never from `require`, so they always run the newest code and Config. The place must always be rebuildable from the repo.
- The game cannot write files. Anything that must land on disk (a catalog sheet, a shot list) is returned by a bus command and written by you.
- Call `save_place` with a note after every gate and at least every 30 minutes of place edits.
- Never publish. Never try to change Game Settings, permissions or monetization items. Never upload an asset unless `kit/12-STUDIO-WORKFLOW.md` says that upload is allowed.
- Never insert a Creator Store asset outside the allow list and sanitize procedure in `kit/12-STUDIO-WORKFLOW.md`.
- Only one agent edits Studio at a time. Subagents may read files and judge captures. The only Studio tool a subagent may call is `screen_capture`, on a state you staged (`kit/13-QUALITY-BAR.md` section 10). Every subagent runs on Opus.

## Code conventions (Luau)

- `--!strict` at the top of every logic module. Generated Config modules are `--!nonstrict` on purpose.
- One server entry `src/server/Main.server.luau`, one client entry `src/replicated/Client/Main.client.luau`. Everything else is a ModuleScript with `init()` and `start()`.
- The server owns all game state. Clients send intents. Every remote validates type, range, ownership, distance and rate on the server.
- Current APIs only. Use `task.wait`, `task.spawn`, `task.delay`, `GetProductInfoAsync`, `AwardBadgeAsync`, `ApplyDescriptionAsync`, `SearchCatalogAsync` and `AnalyticsService:Log*`. Never use `wait()`, `spawn()`, `delay()`, `GetProductInfo`, `AwardBadge`, `ApplyDescription`, `SearchCatalog` or `AnalyticsService:Fire*`.
- No polling where a signal exists. No `while true do` without a clear owner and a way to stop.
- Signals may be deferred. Never rely on a listener having run by the next line after you fire or change something (`kit/11-ARCHITECTURE.md` section 14).
- Never index a streamed instance directly on the client. Use tags and `WaitForChild` on atomic model roots.
- Almost no comments. A comment is allowed only when it states a non obvious WHY that someone could otherwise undo. Never narrate what code does.
- Names: PascalCase modules and types, camelCase locals and functions, UPPER_SNAKE constants. Config ids are snake_case strings and never change once saved in player data.
- R15 avatars only. Never R6.

## Copy conventions (every word a player can read)

- No em dashes. Use a period, a colon, a comma or the middle dot.
- No exclamation points. Excitement comes from motion, color and sound.
- Present tense, plain words, short lines. Say what happens: "Your egg is hatching."
- No model names or version strings. No "hangout", "vibe" or "chill" in anything a player can read, including the listing.
- No gambling words: no bet, spin to win, jackpot, lucky draw. No "buy now", "last chance", "hurry". The full list the copy audit uses is `Config/Game.CopyRules`.
- The vocabulary is fixed in `kit/00-README.md`. Use those words and no synonyms.
- No player typed text is ever shown to another player in v1. Codes are the only text field.

## Visual conventions

- No pure black (`#000000`) and no pure white (`#FFFFFF`), in UI or in the world. In UI the darkest tone is `Theme.Color.Shade` and the lightest is `Theme.Color.Paper`. A part whose color comes from a texture is judged by eye, not by its color property.
- UI is built from the tokens in `Config/Theme`. No one off colors, sizes or fonts. Text and fill colors are used only in the pairs listed in `Theme.TextPairs`.
- Icons are drawn in code (the Glyph set). No image uploads for UI in v1.

## Git

- The remote is `origin` at https://github.com/BrandonChurch93/roblox-game-test. Work on `main`.
- Commit after every meaningful step. Push `main` after every phase gate and at BUILD COMPLETE with a plain `git push`.
- Write a commit message as one quoted line: `git commit -m "Phase 3: roads and plots"`. For a second line, add a second `-m "..."`. Never build the message with `$(...)`, a heredoc or `cat`, and put no backtick and no `$` inside it: those forms are not pre-approved and can wait for a person.
- Never force push, rewrite pushed history, delete a remote branch, or create, rename or delete a repository. Never change repo visibility.
- A failed push is logged in PROGRESS and retried at the next gate. It is never a blocker.
- Nothing secret belongs in this repo. If a key or token ever appears in a file, stop tracking it and note it in `kit/FOR-BRANDON.md`.

## Shell and permissions (so an unattended run never waits on a prompt)

- A command that needs approval stops the build until a person answers. `.claude/settings.json` pre-approves a fixed set of Bash commands. Stay inside that set.
- On Windows the shell tool is Bash (Git Bash). The pre-approved commands are Bash rules and apply only there. If your tool list has PowerShell and no Bash, Git Bash was not found on this PC and nothing is pre-approved: run only the plain git commands this file lists, one per call, write `Git Bash missing` under "Decisions made by the Builder", and make "install Git for Windows, then restart VS Code" the first item of `kit/FOR-BRANDON.md` section 1.
- Use the file tools (Read, Write, Edit, Glob, Grep) for all file work. Use the shell only for git, for `cksum`, for `date`, for `curl` downloads the kit asks for, and for the few basics the settings list. Nothing in the kit needs `node` or `python`. Do not run them: in Auto mode an interpreter is not pre-approved, and a blocked run counts against the limit below.
- One simple command per call. No `git -C`, no pipes or chains that mix in anything unlisted, no `bash -c` or `powershell -Command` wrappers, no script blocks that hide other commands.
- Git commands exactly as written here: `git --version`, `git status`, `git remote -v`, `git config user.name "..."`, `git config user.email "..."`, `git add -A`, `git commit -m "..."`, `git push`, `git pull`, `git log`, `git log -1`, `git diff`, `git rm <path>`.
- Deleting a file is rarely needed. When it is: `git rm <path>` for a tracked file, `rm <path>` for an untracked one, one file per call, with a path that starts with `src/`, `kit/` or `marketing/`. Never a wildcard, never `-r`.
- Never write inside `.claude/`, `.git/` or `.vscode/`, and never create `.mcp.json`. Those paths always ask a person.
- If a command or a tool call is refused or would prompt, never try it again in another spelling. In Auto mode, three blocked actions in a row, or twenty in one session, switch every later action back to asking a person, which stops the build. Listed commands, the file tools and the Studio tools are approved before anything can block them, so stay with those. A subagent's task is reviewed before it starts and its report before you read it: give critics a plain task with only the capture, the checklist and the scale. When something is blocked, find a way with the file tools or a listed command, and log it.

## Map of the repo

- `kit/00-README.md` reading order, precedence, protocol, vocabulary
- `kit/01` to `kit/11` the product and its systems
- `kit/12-STUDIO-WORKFLOW.md` how to drive Studio, sync code, build the world, test, capture
- `kit/13-QUALITY-BAR.md`, `kit/14-BUILD-ORDER.md`, `kit/15-QA-GAUNTLET.md`
- `kit/16-KICKOFF.md` and `kit/FOR-BRANDON.md` for Brandon
- `kit/tools/` the scripts that generated the first Config, tables, vectors, map and boards. Reference only: never run the generator, it would overwrite Config. `check_world.py` shows the ground height rule in code
- `docs/partner.md` the Partner role
- `kit/PROGRESS.md` the build log and memory
- `kit/data/test-vectors.json` reference results your unit tests must reproduce. `src/replicated/Shared/Tests/Vectors.luau` holds the same values as a Luau table
- `kit/reference/` the world map and UI references
- `kit/research/` the research reports behind the kit
- `kit/addenda/` numbered addenda the Partner writes after v1
- `marketing/SHOTS.md` the staged listing shots, written at the end
- `src/server` syncs to `ServerScriptService.Source`. `src/server/SyncProbe.luau` is the sync check file: rewrite it, never delete it
- `src/replicated` syncs to `ReplicatedStorage.Source`
