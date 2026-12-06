# PROGRESS

STATUS: NOT STARTED

This file is the Builder's memory. Read it first, every session. Update it after every step that changes the place, the repo or a decision. Write like a lab notebook: what you did, what you measured, what you decided, with dates. Newest entries go at the bottom of each section.

The `STATUS:` line above is the status. It holds exactly one of: `NOT STARTED`, `BUILDING Phase N`, `BUILDING Addendum NN`, `STUDIO SETUP STOP`, `QUALITY HOLD`, `BLOCKED`, `BUILD COMPLETE`. Set `BUILDING Phase N` at the start of every phase; the step you are on goes under "Current step" below. To change the status, replace that one line. Never add a second status line anywhere. When the kit says to set, write or remove a status, this line is what it means.

## Stop notes

What a stop has to say goes here, newest first, each with its date: the list of the Studio Setup Stop, the score table of a QUALITY HOLD, the evidence of a BLOCKED, the summary of BUILD COMPLETE. Leave old notes in place when the build goes on.

## Phase table

| Phase | Name | State | Gate passed on | Notes |
|---|---|---|---|---|
| 0 | Ground | todo | | |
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

Phase:
Step:
What is half done right now, and how to pick it up:

## Environment

- Operating system, and which shell tool Claude Code has here (Bash or PowerShell):
- `git` version:
- Studio tool prefix:
- `studio_id` (changes when the place is reopened; record the newest with its date):
- Place name and place id:
- Code sync mode: Script Sync or push mode
- The write way and the read way for script sources (probe P2):
- Captures: kept as files, or shown only (probe P7):
- Repo path on this machine:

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

## Decisions made by the Builder

One line each: the decision, why, the date. Include every fallback taken and every constant added to Config.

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
