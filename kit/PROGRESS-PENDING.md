# Waiting to be merged

The build log entries that ran here from 03:54 to 04:50 MST on 2026-12-10 are merged into `kit/PROGRESS.md`. One item is left: `kit/FOR-BRANDON.md` is still held in iCloud (`dataless`), so this note waits here until it can be copied into its section 1. Then delete this file.

## For Brandon (copy into `kit/FOR-BRANDON.md` section 1)

- The repo sits in an iCloud Drive Desktop folder with "Optimize Mac Storage" on, and macOS has evicted most of its files to the cloud (`ls -lO` shows `dataless`). This is very likely also what broke git at 02:20 (the stuck `.git/index.lock`). Nothing is lost. To bring the files back: in Finder, right-click the `roblox-game` folder on the Desktop and choose "Download Now", and wait for the cloud icons to clear. To stop it happening again, either move the repo out of iCloud (for example to `~/dev/roblox-game`) or turn off System Settings > Apple Account > iCloud > iCloud Drive > Optimize Mac Storage. Then fix git as section 1 already says (`rm .git/index.lock`, `git reset`).

## For the Builder: `kit/13-QUALITY-BAR.md` section 11, the QUALITY HOLD text (copied while that file is dataless)

At the limit, if a surface is under 7: set the status to `QUALITY HOLD`, and under "Stop notes" write the score table, what was tried, and what you would do next. Commit, push, and end the turn with exactly this message:

```
QUALITY HOLD

The quality loop used its time limit and these surfaces are still under 7:
<surface, score, what is wrong, one line each>

Paste one of these:
BUILD MODE. Quality hold: keep going for 12 more hours.
BUILD MODE. Quality hold: accept the scores and finish.
```

On resume: "keep going for N more hours" adds N to the limit (write it beside "Quality loop limit"), status back to `BUILDING Phase 17`, surfaces under 7 first. "accept the scores and finish" marks every surface under 7 `Accepted by Brandon` with the date, status back to `BUILDING Phase 17`, close Phase 17 (G17.1 to G17.3 evidence, `save_place`, commit, `git push`, phase done), then Phase 18. Anything else, including a plain "Continue from kit/PROGRESS.md", counts as "keep going for 12 more hours". Each hold ends the turn. Never raise a score without a new capture. Delete this section once `13-QUALITY-BAR.md` reads again.
