# Hatch Bay

A Roblox game built in Roblox Studio by Claude Code from the kit in this repo. "Hatch Bay" is a working title.

Race across a sunny coastal city to grab rare eggs, hatch pets that make you rich, and build the best home on the block.

## Start here

- **Brandon**: `kit/16-KICKOFF.md` has the setup steps and the prompt that starts the build.
- **The Builder** (Claude Code): `CLAUDE.md`, then `kit/00-README.md`.
- **The Partner**: type `/partner` in Claude Code, or read `docs/partner.md`.

## What is in the repo

| Path | What |
|---|---|
| `CLAUDE.md` | Rules for every Claude Code session in this repo |
| `kit/` | The build kit: design, world, art direction, economy, UI, monetization, architecture, workflow, quality bar, build order, QA |
| `kit/PROGRESS.md` | The build log. The first line is the current status |
| `kit/FOR-BRANDON.md` | Steps only a person can do, and the launch checklist |
| `kit/research/` | The research behind the kit |
| `kit/tools/` | The scripts that generated the first Config modules, the content tables and the test vectors |
| `src/server` | Server code. Syncs to `ServerScriptService.Source` in Studio |
| `src/replicated` | Client and shared code, and `Shared/Config`, the single source of every number |
| `docs/partner.md` | The Partner role |
| `licenses/` | Third party notices |
| `marketing/` | The staged listing shots, listed at the end of the build |

The world is not stored here as geometry. It is built in the Studio place by the generator scripts in `src/server/Build`, so the place can always be rebuilt from this repo.
