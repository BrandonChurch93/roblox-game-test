# 16 · Kickoff

For Brandon. How to start the build, what to expect while it runs, how to review it, and what is left for you at the end.

## 1. Before you start (once, about ten minutes)

All of this happens on the Windows PC that runs the build.

**Get the repo**

1. In VS Code open **Terminal > New Terminal** and paste:

```
git --version
```

2. The answer should have the word `windows` in it, like `git version 2.47.1.windows.1`. That means Git for Windows is installed, and with it Git Bash, the shell the Builder's pre-approved commands run in. If the command is not found or the word is missing, install Git for Windows from https://git-scm.com/download/win with the default options and reopen VS Code.
3. Press **Ctrl + Shift + P**, run **Git: Clone**, paste `https://github.com/BrandonChurch93/roblox-game-test`, pick a folder, and choose **Open** when it finishes.
4. Open **Terminal > New Terminal** again in the new window and paste:

```
git push
```

5. If a GitHub sign in window opens, finish it. The command should end with "Everything up-to-date". This is so the Builder can push without anyone signing in later.

**Roblox Studio**

1. Open Studio and start a new **Baseplate** place.
2. **File > Save to Roblox**. Any name works. The Builder can only save a place that a person saved once.
3. Assistant panel > the three dots > **Manage MCP Servers**. Make sure **Enable Studio as MCP server** is on, and under **Quick connect** that **Claude Code** is on.
4. In the **Explorer** click **Workspace**. In the **Properties** panel set these four. A script cannot set the first two and may not be allowed to set the others:
   - **ModelStreamingBehavior**: `Improved`
   - **SignalBehavior**: `Deferred`
   - **StreamOutBehavior**: `Opportunistic`
   - **StreamingIntegrityMode**: `PauseOutsideLoadedArea`
5. In the **Explorer** click **Lighting**. In **Properties** set **LightingStyle** to `Realistic` and turn on **PrioritizeLightingQuality**.
6. **File > Studio Settings**, search for `sync`. Set the Script Sync file extension to `.luau`. Set **Resume conflicted sync on place open** to the option that keeps the files on disk.
7. In the **Explorer**: right click **ServerScriptService** > Insert Object > **Folder**, and rename it `Source`. Do the same under **ReplicatedStorage**.
8. Right click `ServerScriptService > Source` > **Script Sync > Sync with Directory**, and pick the repo folder `src\server`.
9. Right click `ReplicatedStorage > Source` > **Script Sync > Sync with Directory**, and pick the repo folder `src\replicated`.
10. When Studio asks which side to keep, keep the files on disk.
11. Leave Studio open on that place, not minimized. The Builder looks through its viewport.

**VS Code**

1. Close and reopen the Claude Code panel so it loads `CLAUDE.md` and `.claude/settings.json` from the repo.
2. When it asks **Trust this folder in Claude Code?**, accept. The pre-approved commands in the repo only apply after that.
3. In the Claude Code panel: `/model opus`, effort high.
4. In the mode selector at the bottom of the panel, pick **Auto**. If Auto is not listed, pick **Accept edits**. VS Code remembers this pick for new conversations.
5. Stay for the first two minutes after you paste the kickoff prompt. If the panel asks to approve a Roblox Studio tool or a git command, choose the answer that says not to ask again. After Phase 0 nothing new should ask.

**Keep the PC awake and the screen on**

In the VS Code terminal paste these, one at a time:

```
powercfg /change standby-timeout-ac 0
```

```
powercfg /change monitor-timeout-ac 0
```

Studio only draws while its window is on a screen that is on, and the Builder judges its work from those pictures. So do not lock the PC (Win + L) while it builds. To put things back after the build:

```
powercfg /change standby-timeout-ac 30
```

```
powercfg /change monitor-timeout-ac 10
```

## 2. The kickoff prompt

Paste this into the Claude Code panel:

```
BUILD MODE. Read kit/00-README.md and build the whole game from the kit. Work every phase in kit/14-BUILD-ORDER.md in order, verify every gate, log everything in kit/PROGRESS.md, commit and push after every gate, and stop only at the Studio Setup Stop, a QUALITY HOLD, a true blocker, or BUILD COMPLETE.
```

## 3. The resume prompt

Any time the session ends, the PC restarts, or the Builder stopped and you have done what it asked:

```
BUILD MODE. Continue from kit/PROGRESS.md.
```

Before you paste it, look at the mode selector at the bottom of the panel. It should still say **Auto** (or **Accept edits** if that is what you picked). Pick it again if it does not. Studio must be open on the place, not minimized.

## 4. What to expect

- **Phase 0 takes a few minutes.** With the Studio steps above done, the Builder goes straight on. If its sync check fails, it stops once with a short list of clicks (the Studio Setup Stop) and the prompt to paste afterward.
- **Then it runs by itself**, through nineteen phases. It writes code on disk, builds the world with generator scripts, playtests in Studio, takes captures, scores them, and fixes what scores low.
- **If it stops because a usage limit was reached**, paste the resume prompt when the limit resets. It picks up from the log.
- **You can watch from anywhere.** After every phase gate it pushes. Open `kit/PROGRESS.md` on GitHub: the `STATUS:` line at the top, then the phase table, the scores and the session log.
- **If GitHub shows no new commits after the first hours**, pushes are failing. The build does not stop for that: it commits on the PC and keeps going. Run `git push` in the VS Code terminal when you are back.
- **Studio will start and stop playtests on its own.** Leave it alone while the build runs. If you want to look around the place, do it between phases, and do not save over the Builder's work with changes of your own.
- **It ends in one of three ways**, written on the `STATUS:` line of `kit/PROGRESS.md`:
  - `BUILD COMPLETE`: everything passed.
  - `QUALITY HOLD`: the quality loop used its time limit and something is still under 7. Its message lists what, and gives you two prompts to choose from: keep going for more hours, or accept the scores and finish.
  - `BLOCKED`: Studio could not be reached or its captures were unusable for 15 minutes, the place was lost, the repo could not be written, or one measured gate could not be passed after five different approaches. The reason is under "Stop notes" in `kit/PROGRESS.md`. Fix what it names, then paste the resume prompt. For a gate that cannot be passed, open the Partner (section 5): it reads the notes and writes the change.

## 5. Reviewing with the Partner

When you want to look at the build with a second pair of eyes, open the repo in VS Code, set the Claude Code panel to the model you want for review, and type:

```
/partner
```

The Partner reads the kit and PROGRESS, looks at the place through Studio, takes your notes, and writes either a short fix prompt for the Builder or a numbered addendum in `kit/addenda/`. It never edits game code or the place. To hand its output to the Builder, paste the fix prompt it gives you, or:

```
BUILD MODE. Apply kit/addenda/<number>-<name>.md, then continue from kit/PROGRESS.md.
```

## 6. Decisions made for you, and the one place to change each

| Decision | Where it lives | To change it |
|---|---|---|
| The name "Hatch Bay" is a working title | `Config/Game.Name` | Change the string. Nothing else holds the name |
| 12 players per server, one home plot each | `Config/Game.MaxPlayers`, `World.PlotCount`, `Showcase.Residents` | These three move together and the plot ring is built for 12. Ask the Partner for an addendum rather than editing by hand |
| Monetization is built and switched off | `Config/Monetization.Enabled` | Follow `kit/FOR-BRANDON.md` after launch prep, then set it to true |
| Reference prices in Robux | `Config/Monetization` `ReferencePrice` | They are planning numbers. The live price is whatever you set in Creator Hub |
| Membership at 2.99 US dollars a month | `Monetization.Subscription` | `PriceKind`, `ReferencePrice`, `RobuxAlternative` |
| Gems are never sold directly | `07-ECONOMY.md` section 1 | A design rule. Changing it needs an addendum |
| Where paid random items are restricted, players get free luck only and cannot buy eggs or luck. Luck from Rank counts as bought, because Rank costs cash and cash is sold | `09-MONETIZATION.md` section 4 | A platform rule. The flags are `IsPaidRandom`, `IsPaidRandomModifier` and `Rank.LuckIsPaidRandomModifier` in Config |
| The Bay Pass tier skip never pays Festival Tokens. Tokens always need the XP | `09-MONETIZATION.md` section 5 | Keeps token eggs a free reward. Changing it makes them paid random items |
| The look: low poly Synty style, golden hour | `05-ART-DIRECTION.md` | An addendum |
| No player typed text, no bedrooms, no clubs | `03-GAME-DESIGN.md` section 25 | These keep the content rating Mild or lower. Changing them changes who can play |
| The quality loop's time limit | `13-QUALITY-BAR.md` section 11 | Edit the number before kickoff, or add hours when it holds |
| Economy pacing | `Config` prices and `07-ECONOMY.md` section 8 | The Builder logs "Balance notes for Brandon" instead of retuning. Decide after you play |
| Admins | `Config/Game.AdminUserIds` | Add your Roblox user id. Inside Studio everyone is an admin |

## 7. After BUILD COMPLETE

`kit/FOR-BRANDON.md` is the list of things only you can do, with click paths, written by the Builder as it goes. It ends with the launch checklist. In short:

1. Play it. Give notes to the Partner.
2. Game Settings: the player count, R15, the genre and description.
3. Publish. Answer the content questionnaire.
4. Create the passes, products, membership and badges from the catalog sheet. Paste the ids into Config. Turn monetization on. Test one of each in Studio.
5. Export the listing shots, pick the icon and thumbnails, upload them.
6. Do the steps Roblox requires before a new game can reach players under 16 (they are listed in `kit/FOR-BRANDON.md` with the numbers found in the research).
7. Test on a real phone.

## 8. Costs

- The build runs on your Claude plan. Nothing in the kit calls a paid API.
- Robux and fees only start at launch prep and are listed in `kit/FOR-BRANDON.md`.

## 9. If something is missing

- Claude Code is waiting on a permission prompt when you come back: approve it with the "don't ask again" choice. That answer is saved on your PC for this repo, so the same thing will not ask again, and the build carries on.
- No **Script Sync** entry in the right click menu: skip Studio steps 6 and 8 to 10. The Builder stops once after Phase 0. Reply with `BUILD MODE. Continue without Script Sync.` and it pushes code into Studio itself.
- Claude Code shows no Roblox Studio tools: in Studio, turn **Enable Studio as MCP server** off and on, then close and reopen the Claude Code panel.
- The Builder says it cannot save the place: do **File > Save to Roblox** once and paste the resume prompt.
- `git push` says git is not found: install Git for Windows from git-scm.com, then reopen VS Code.
