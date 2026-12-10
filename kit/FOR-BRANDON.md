# For Brandon

Things only a person can do. The Builder adds to this file as it goes and finishes it in Phase 18. Nothing here ever blocks the build.

Builder: keep every item as an exact click path with the value to enter. Put new items under "Found during the build" with the date. Fill the sections marked "Builder fills this".

## 1. Found during the build

Builder fills this. One item per line: date, what is needed, the click path, why.

- **First, 2026-12-10 · Git cannot commit: clear a broken lock.** At 02:20 MST something left `.git/index.lock` (81 KB) behind and `.git/index` missing, with no git process running. Since then `git add` fails with "index.lock: File exists", and `git status` lists every file as deleted and untracked. Your files are all intact on disk, and the last commit (c836cfd) is pushed. The Builder may not touch `.git/`, so it cannot fix this itself. In a terminal, in the repo folder, run these one at a time: `rm .git/index.lock`, then `git reset` (this rebuilds the index from the last commit and leaves your files alone), then `git status`, which should list only the Builder's recent changes as modified or new. After that the Builder commits and pushes again; any work since c836cfd is on disk, uncommitted, and named in `kit/PROGRESS.md`. Likely cause: the repo is on the Desktop, which iCloud Drive syncs. The lock is from the Builder's own commit at 02:20 (that commit finished and is pushed); git's last step, renaming `index.lock` to `index`, did not land, and `.git` also holds an `index 2` from Dec 9 17:59, the name iCloud gives a file it duplicated. To stop it happening again, either move the folder out of Desktop (for example to `~/Developer/roblox-game`, then reopen it in VS Code and tell the Builder the new path) or turn off **System Settings > Apple Account > iCloud > iCloud Drive > Desktop & Documents Folders**. You can delete `.git/index 2` once `git status` looks right.

- Done 2026-12-08 · Save the place once (started in Phase 0). Brandon saved it to `/Users/brandonchurch/HatchBay.rbxl`; the Builder's `save_place` wrote to that file at 11:44 MST. Nothing left to do.
- 2026-12-06 · A macOS prompt is waiting on screen: "Visual Studio Code would like to access the microphone". Choose **Don't Allow**. Why: the Builder caused it at 01:07 by starting a second copy of Studio from the terminal while trying to fix the blank view; macOS put Studio's microphone request under VS Code's name. That copy of Studio was closed a minute later. Nothing in the build needs the microphone.
- 2026-12-06 · Your clipboard was overwritten with the word "hatch" at 01:04. Why: a second copy of Studio froze while reading the clipboard, and replacing the clipboard was what released it. Whatever you had copied before is gone.
- 2026-12-06 · Keep the Studio window open and not minimized. If you minimize it, the Builder's captures turn blank (this was the whole cause of the blank 3D view on the first night). The Builder can bring it back by itself, so this is only so you know why the window keeps coming back.
- 2026-12-06 · Set up Script Sync, if you want it. In the Explorer: right click ServerScriptService > Source > Script Sync > Sync with Directory, pick `/Users/brandonchurch/Desktop/roblox-game/src/server`. Then right click ReplicatedStorage > Source > Script Sync > Sync with Directory, pick `/Users/brandonchurch/Desktop/roblox-game/src/replicated`. If Studio asks which side to keep, keep the files on disk. Why: the sync check found both `Source` folders empty, so the build runs in push mode (the Builder writes each script into Studio itself). Push mode is complete by itself; Script Sync only matters if you want to edit the code on disk later and see it in Studio at once.
- 2026-12-06 · The earlier macOS dialog was "Allow RobloxStudio to find devices on local networks?". It was on screen from 00:45 and is gone as of 01:10. The Builder did not answer it. If Studio playtests ever fail to start, check System Settings > Privacy & Security > Local Network > RobloxStudio.
- 2026-12-06 · This build runs on your MacBook, not the Windows PC that `16-KICKOFF.md` describes. The `powercfg` lines there do not apply. The Builder keeps the Mac awake with `caffeinate` while its session runs. For a long unattended run, also set System Settings > Lock Screen > "Require password after screen saver begins or display is turned off" to Never, or simply leave the lid open and the Mac unlocked.
- 2026-12-06 · One public commit carries your Gmail address. Commit 7830afe on `main` was made under your global git identity before the Builder switched this repo to `BrandonChurch93@users.noreply.github.com`. The repo is public. Nothing to do unless you mind; rewriting pushed history is not something the Builder may do.
- 2026-12-06 · Try a controller once, two minutes. Plug in or pair any gamepad, press Play in Studio, and check: the D pad opens Pets (up), Garage (right), Quests (down) and Shop (left); B closes a screen; a focus ring moves over buttons with the left stick. Why: this Mac has no gamepad, and a simulated pad button does not reach the Input Action System, so the Builder could build the gamepad bindings but not press them.
- 2026-12-06 · On a real iPhone, held sideways, look at the bottom edge once. Open the game from the Roblox app (after a private publish, section 3), walk up to a nest so the "Grab egg" pill shows, and open any screen from the top row. Check that the pill and the screen's bottom buttons sit clear of the home indicator bar. Why: Studio's phone simulator reports no inset at the bottom, so the Builder could not measure it; a critic estimated the pill ends about 20 points above the edge, where the bar takes about 21.
- 2026-12-06 · The icon set did not reach the score the kit asks for. It ended at 6 of 10 after the eight rounds the kit allows (it needs 8); the buttons and the HUD passed at 8. Nothing to do now: the Builder works on it again in the quality loop near the end. The icons to look at when you review: the waving hand, the backpack, the shoe and the gear. To see them: press Play in Studio, click into the game view, open View > Command Bar, paste `game.Players.LocalPlayer.PlayerScripts.ClientTestBus:Invoke("uiOpen", { Name = "Gallery" })` and press Enter, then pick the Glyphs tab. The Gallery is a Studio only screen and has no button in the game.
- 2026-12-06 · Listen to two sounds once, about a minute. Mama Goose's honk is Creator Store sound 138096010 ("Goose Honk") and the bonk is 3765689841 ("Cartoon Bonk"). Click path: Creator Hub > Creator Store > Audio, search each number, press play. Or in Studio: Toolbox > Audio, search the number. Why: the Builder checked that both load, but cannot hear them. If either is wrong (too loud, not funny, not a goose), say so and the Partner writes the swap; the ids live once in `Config/Audio`.
- 2026-12-06 20:28 MST · Listen to the first five minutes once, about five minutes, with sound on. Press Play in Studio, walk from your home into the park, grab an egg, run home, watch the hatch, then hop in the car and drive with a handbrake turn. Why: the Builder checked that every sound loads and plays at the right moment, but cannot hear the mix. Listen for: music too loud or too quiet under the birds and city, a sound that feels wrong for its moment (egg grab is a water pop, the trunk is a car trunk thud, the reveal is a soft chime, Legendary and up get a short happy sting), and the engine and tire squeal while driving. Say what to change; every id and level lives once in `Config/Audio` (and the engine in `Config/VehiclePhysics.Sound`).
- 2026-12-07 22:40 MST · (Resolved 2026-12-08: with Brandon's permission the Builder removed the lock, rebuilt the index with `git add -A`, and pushed 4997d7e. The Builder now clears this lock itself if it comes back.) The git lock is back, ten seconds. In Terminal: `rm /Users/brandonchurch/Desktop/roblox-game/.git/index.lock`. It came back after commit 3783636 (pushed), the same way as before: the index was left as `index.lock`. Nothing is lost; the Builder keeps working through push mode and commits everything with `git add -A` once the file is gone. To stop it for good, move the repo off the Desktop (for example to `~/Developer/roblox-game`) or turn off System Settings > Apple Account > iCloud > iCloud Drive > "Desktop & Documents Folders".
- 2026-12-07 · Also listen once to the three new guardian calls in `Config/Audio`: Boss Crab 9113957592 (claw clicks), Captain Walrus 9113630344 (a bull grunt; no walrus sound is licensed in the store) and Big Tom 9120042809 (a tiger hiss). Same click path as the goose honk above. Say if one is wrong for its character.
- 2026-12-07 · **Done by Brandon.** The two git items below are resolved: the folder is Keep Downloaded and the lock is gone. Commit 5486da1 and merge 595ee93 are pushed. Still worth doing once, so it cannot happen again: turn off "Optimize Mac Storage" or move the repo out of the Desktop.
- 2026-12-06 16:22 MST · (Resolved 2026-12-07) Delete one stuck git file, ten seconds. In Terminal: `rm /Users/brandonchurch/Desktop/roblox-game/.git/index.lock`. Why: the commit at 16:12 (fa3cddc, pushed) left its index as `index.lock` and never renamed it to `index`, most likely iCloud Drive racing git on the Desktop folder. Git now refuses every commit, and the Builder may not write inside `.git`. Nothing is lost: the work stays on disk and reaches Studio by push mode, and the Builder commits all of it at the next gate once the file is gone. For good, consider moving the repo out of iCloud Drive (for example to `~/Developer/roblox-game`), or turning off System Settings > Apple Account > iCloud > iCloud Drive > "Desktop & Documents Folders". Checked again 2026-12-07: `git status` lists every tracked file as deleted and again as untracked. That only means the real `index` file is missing, which matches the lock never being renamed. The files on disk are all there. Removing the lock is still the whole fix: the Builder's next `git add -A` rebuilds the index from the files on disk.
- 2026-12-07 04:20 MST · **Most important item.** Bring the repo's files back from iCloud, about two minutes. In Finder, open the Desktop, right click the `roblox-game` folder and choose **Keep Downloaded**. Wait until the cloud icons beside its files are gone. Then delete the stuck git file (the item above). For good, also turn off System Settings > Apple Account > iCloud > iCloud Drive > Options > "Optimize Mac Storage", or move the repo out of the Desktop. Why: the Mac is 93 percent full (29 GB free), so macOS moved 1,337 of the repo's files to iCloud and left empty placeholders on disk: 102 scripts under `src/`, six kit documents, and `.git/HEAD` with most of git's objects. That, not the lock file alone, is why git says "not a git repository" and nothing has been committed or pushed since 16:12 yesterday. Nothing is lost: every byte is in iCloud, and every script is also in the open Studio place. The Builder cannot bring the files back itself: a file read from its sandbox does not trigger the download, and `brctl download` was tried and did nothing. Until you do this, the Builder restores any script it needs to edit from Studio's copy, and commits everything at the first gate after git works again.

- 2026-12-10 01:40 MST · Your Roblox account name was in 24 screenshots in this public repo. Commits made before 01:40 today held them: the home tier shots `kit/captures/17/tiers/d01` to `d10` and `n01` to `n10` (the plot sign over the gate), `W03_plot_front_golden_p1` and `_night_p1` (plot sign), `W09_golden_p1` (City Hall leaderboard) and `hud_onfoot_home_desktop_p1` (part of the plot sign). The Builder took them out of the repo today, and they stay on this Mac only, in the session scratchpad. They are still in the git history, and rewriting pushed history is not something the Builder may do. If you mind, either make the repo private (GitHub > the repo > Settings > General > Danger Zone > Change visibility > Make private), or ask for a history rewrite in a session where you approve it. Every capture now taken in Play leaves out the plot sign and the lawn leaderboards, or is taken in Edit, where they are blank.

## 2. Studio and Game Settings

Builder: confirm each and replace the note with what you found.

| Setting | Value | Where | Status |
|---|---|---|---|
| Max players | `Config/Game.MaxPlayers` (12) | Game Settings > Places > the start place > Max Player Count, or Creator Hub > the place > Access | to do after publish |
| Avatar type | R15 only | Game Settings > Avatar | to do |
| Studio access to API services | On | Game Settings > Security | only needed to test real saving in Studio |
| Model streaming and signals | `ModelStreamingBehavior = Improved`, `SignalBehavior = Deferred` | Explorer > Workspace, then the Properties panel | to do by hand. Confirmed on 2026-12-06 that a script cannot read either one ("is not a valid member of Workspace"), so the Builder cannot tell whether they are set. Measured instead on 2026-12-06: signals behave as Deferred in this place already (a listener runs after the firing line, not on it), so only `ModelStreamingBehavior` is still unknown. The code is written to be right under either value |
| Streaming and lighting | `StreamOutBehavior = Opportunistic`, `StreamingIntegrityMode = PauseOutsideLoadedArea` on Workspace; `LightingStyle = Realistic`, `PrioritizeLightingQuality` on, on Lighting | Explorer > Workspace or Lighting, then the Properties panel | done, nothing for you to do. Read back on 2026-12-06: `StreamOutBehavior` Opportunistic and `StreamingIntegrityMode` PauseOutsideLoadedArea were already right in the new Baseplate; `PrioritizeLightingQuality` was already on; `LightingStyle` was Soft and the Builder set it to Realistic by script |
| Script Sync file extension | `.luau` | File > Studio Settings, search "sync" | asked for in `16-KICKOFF.md`; the Builder notes it here if Studio writes `.lua` files |
| Admin user ids | Your Roblox user id | `src/replicated/Shared/Config/Game.luau` `AdminUserIds` | to do |
| Group | Your group id, if the group owns the game | `Config/Game.GroupId` | optional |
| Credits | A line with your name or studio, if you want one | `src/replicated/Shared/Config/Game.luau` `Credits` | optional |

## 3. Launch checklist

In order. Roblox rules and numbers change; the ones below were read from the official docs on 2026-12-05 (`kit/research/B-monetization-policy.md`). Check the current page before you pay anything.

1. **Play the game** and give your notes to the Partner (`/partner`).
2. **Test on a real phone.** A Studio playtest is not a phone. Look for frame rate in Downtown, touch controls while driving, and text size.
3. **Publish**: File > Publish to Roblox. If your group will own it, publish to the group.
4. **Content questionnaire**: Creator Hub > the game > Content Maturity (or Questionnaire). Section 5 below lists what the game contains so the answers are honest. The target is Mild or lower. Without the full questionnaire a game is "Content May Vary" and reaches only age checked players of 16 and over.
5. **Reaching players under 16.** The docs list these for a new game:
   - The owner account is ID verified with 2 step verification on. For a group game this applies to the group owner.
   - A one time refundable 1,000 Robux publishing fee for the game, or Roblox Plus or Premium held for 2 months in a row.
   - The full questionnaire with a Minimal, Mild or Moderate result.
   - An evaluation: 100 unique plays by highly engaged, age checked players within 60 days. Until then the game is shown to age checked players of 16 and over.
   - An expedited review exists for 50,000 Robux, refundable, with a 48 hour review. It is optional.
   - The docs disagree with themselves on when the publishing fee is refunded. Read the current wording before paying.
6. **Icon and thumbnails**: export the listing shots (section 8), pick the best, upload them. A custom thumbnail is required for Home recommendations. No Robux or giveaway words in the title or the images.
7. **Listing text**: the title is `Game.Name`, an egg emoji, then `Game.ListingTagline`. Call it a role play and collection game. Never use the words hangout, vibe or chill in the title or description.
8. **Monetization**, when you are ready (`09-MONETIZATION.md` section 8):
   - Creator Hub > the game > Monetization: create every pass, developer product and the subscription from the catalog sheet in section 4.
   - Paste each id into `src/replicated/Shared/Config/Monetization.luau` (`GamePassId`, `ProductId`, `SubscriptionId`).
   - Create the badges in `Config/Badges` and paste their ids. Check the price Roblox shows for creating badges first.
   - Set `Monetization.Enabled = true`. In Studio, run the catalog sync check and buy one item of each kind as a test purchase.
   - Because the game sells random items (paid eggs and luck), answer the questionnaire's paid random items question with yes and say the game uses PolicyService. The game does.
9. **Private servers**: set a price if you want them paid (`PrivateServerReferencePrice` is the planning number).
10. **After launch**: watch the funnels and economy charts in Creator Hub > Analytics. `10-LIVE-OPS.md` section 9 lists what the game logs. The one-time funnel `progression` has three steps: first car bought, first district opened, first Rank.
11. **Live values without an update** (optional, any time after publishing): Creator Hub > the game > Configs. Add a key with exactly one of these names and a value of the same type as the default, then publish the config. Running servers pick it up within about 5 minutes. A value of the wrong type is ignored, and the game keeps its own value.
    - `GlobalCashMultiplier` (number, default 1) and `GlobalLuckBonus` (number, default 0): free for everyone, never marked as paid.
    - `WeatherChance` (number, default 0.35).
    - `CityEventWeights` (JSON object of event id to weight, for example `{"egg_rush": 0}` takes Egg Rush out of the draw).
    - `FeaturedItem` (string, a pass or product id from the catalog sheet; anything else is ignored).
    - `Codes` (JSON list of `{"Code": "NEWCODE", "Reward": {"Kind": "gems", "Value": 10}}`; it adds to the built-in codes and never reaches players' devices).
    - `SeasonEndUtc` (number, Unix seconds; 0 means no end).
    - `MaintenanceMessage` (string; shows to everyone as a calm banner while it is not empty, so follow the copy rules: no exclamation points, no em dashes).
    - `CalloutsEnabled` (boolean, default true).
12. **Updates**: restart servers from Creator Hub > the game > the "..." menu > Restart Servers (or "Migrate to latest update"). Players see "This server restarts for an update in 4:56. Your progress is saved." with a countdown, and everyone is saved at once.

## 4. Catalog sheet

Builder fills this in Phase 15 with the `printCatalog` command: every pass, product and the membership with its filled in name, description, reference price and the Config field its id goes in. Then every badge with its name and description.

From `printCatalog`, 2026-12-09. Create each item in Creator Hub with this name, description and price, then paste its id into the field named. Passes go in `src/replicated/Shared/Config/Monetization.luau`, `Passes`, the row with that id, field `GamePassId`. Products go in the same file, `Products`, field `ProductId`. The membership goes in `Subscription.SubscriptionId`.

**Passes** (Creator Hub: your game, Monetization, Passes, Create a Pass)

| Id | Name | Description | Robux |
|---|---|---|---|
| vip | VIP | A crown on your nameplate, 20 percent more cash, the Goldline car, the VIP rooftop lounge and a second daily gift. | 599 |
| cash_x2 | Double Cash | Your pets and jobs earn 2 times as much. | 399 |
| fast_hatch | Fast Hatch | Eggs hatch 2 times as fast. | 349 |
| lucky_hatcher | Lucky Hatcher | 25 percent more luck on every egg you hatch. Odds on screen update to show it. | 449 |
| entourage | Entourage | 3 more pets can follow you. | 199 |
| fast_travel | Fast Travel | Travel between the stations of districts you have unlocked. | 299 |
| supercars | Supercar Pack | The Prism, Umbra and Halcyon supercars. | 899 |
| designer_homes | Designer Homes | Extra exterior styles for every home tier and the Royal decor theme. | 499 |
| incubators | Extra Incubators | 2 more incubators at your home. | 299 |

**Developer products** (Creator Hub: your game, Monetization, Developer Products, Create a Developer Product)

| Id | Name | Description | Robux |
|---|---|---|---|
| cash_s | Pocket Change | Cash worth 20 minutes of your own income. | 49 |
| cash_m | Payday | Cash worth 60 minutes of your own income. | 99 |
| cash_l | Windfall | Cash worth 4 hours of your own income. | 249 |
| cash_xl | Fortune | Cash worth 12 hours of your own income. | 499 |
| cash_xxl | Treasury | Cash worth 36 hours of your own income. | 999 |
| royal_egg_1 | Royal Egg | Royal pets earn at your furthest district. Check Details for the chances. | 99 |
| royal_egg_3 | Royal Egg x3 | Royal pets earn at your furthest district. Check Details for the chances. | 249 |
| royal_egg_10 | Royal Egg x10 | Royal pets earn at your furthest district. Check Details for the chances. | 799 |
| festival_egg_1 | Festival Egg | Festival pets earn at your furthest district. Also earned with Festival Tokens. Check Details for the chances. | 79 |
| festival_egg_3 | Festival Egg x3 | Festival pets earn at your furthest district. Also earned with Festival Tokens. Check Details for the chances. | 199 |
| festival_egg_10 | Festival Egg x10 | Festival pets earn at your furthest district. Also earned with Festival Tokens. Check Details for the chances. | 649 |
| lucky_hour | Lucky Hour | Players on this server get 100 percent more luck for 15 minutes, wherever luck boosts are allowed. | 149 |
| luck_boost | Luck Boost | 100 percent more luck for 30 minutes of play. | 79 |
| cash_boost | Cash Boost | Earn 2 times the cash for 30 minutes of play. | 79 |
| party_cash | Party Cash | Everyone here earns 2 times the cash for 15 minutes. Runs on this server. | 129 |
| hatch_now_1 | Hatch Now (15 min or less) | Finishes every egg with 15 minutes or less to go. | 19 |
| hatch_now_2 | Hatch Now (60 min or less) | Finishes every egg with 60 minutes or less to go. | 39 |
| hatch_now_3 | Hatch Now (4 hours or less) | Finishes every egg with 4 hours or less to go. | 79 |
| hatch_now_4 | Hatch Now (any) | Finishes every egg in your incubators. | 149 |
| sprint_shake | Sprint Shake | Gain 3 Sprint levels at once. | 59 |
| lockdown | Gate Lockdown | Locks your gate for 10 minutes. | 39 |
| showcase_slot | Showcase Stand | Adds a showcase stand to your home. Yours for good. | 199 |
| pet_storage | Pet Storage +5 | Room for 5 more pets in storage. Yours for good. | 99 |
| starter_pack | Starter Pack | The Lucky Hatchling pet, 9 Sprint levels, 2 times the cash for 60 minutes and Metallic paint. | 149 |
| bay_pass | Bay Pass | Unlocks the premium track of this season's Bay Pass. | 449 |
| bay_pass_tiers | Bay Pass +10 Tiers | Adds 10 Bay Pass tiers. Festival Tokens and Luck Potions on those tiers still need their XP. | 199 |
| gift_vip | Gift: VIP | Gives VIP to a player in your server. | 599 |
| gift_cash_x2 | Gift: Double Cash | Gives Double Cash to a player in your server. | 399 |
| gift_fast_hatch | Gift: Fast Hatch | Gives Fast Hatch to a player in your server. | 349 |
| gift_entourage | Gift: Entourage | Gives Entourage to a player in your server. | 199 |
| ad_double_offline | Ad Reward: Double Welcome Back | Watch a short video to double your Welcome Back cash. | No price. Create it only when you turn on rewarded ads (`Monetization.RewardedAdsEnabled`, `09-MONETIZATION.md` section 8 step 6); the ad grants this product |

**Membership** (Creator Hub: your game, Monetization, Subscriptions, Create a Subscription)

| Id | Name | Description | Price |
|---|---|---|---|
| key_to_the_city | Key to the City | A daily Key Chest: 30 minutes of cash and 25 gems. Extra incubators: 1. Extra followers: 1. Welcome Back pays 100 percent of your income for 2 times the hours. The Keymaster car and the Key Keeper pet, yours to keep. A gold key on your nameplate and the Key Holder title. | $2.99 a month (local currency), or 299 Robux if you choose Robux pricing (`Subscription.PriceKind`) |

**Badges** (Creator Hub: your game, Engagement, Badges, Create a Badge). Paste each id into `src/replicated/Shared/Config/Badges.luau`, `List`, the row with that id, field `BadgeId`.

| Id | Name | Description |
|---|---|---|
| welcome | New in Town | Join the game. |
| first_hatch | First Hatch | Hatch your first egg. |
| first_car | Keys in Hand | Buy your first car. |
| first_home | Moving Up | Upgrade your home. |
| d2 | Beach Day | Hatch an egg from Boardwalk Beach. |
| d3 | Dock Worker | Hatch an egg from Harbor Docks. |
| d4 | City Lights | Hatch an egg from Downtown. |
| d5 | Hill Climber | Hatch an egg from Uptown Hills. |
| d6 | Arcade Star | Hatch an egg from Neon Arcade. |
| d7 | Cleared for Takeoff | Hatch an egg from Skyport. |
| d8 | Hot Stuff | Hatch an egg from Ember Isle. |
| d9 | Above the Clouds | Hatch an egg from Cloud Garden. |
| legendary | Legendary | Hatch a Legendary pet. |
| mythic | Mythic | Hatch a Mythic pet. |
| secret | Secret Keeper | Hatch a Secret pet. |
| rainbow | Full Spectrum | Own a Rainbow pet. |
| huge | Big Friend | Hatch a Huge pet. |
| rank1 | Local | Reach Rank 1. |
| rank5 | Collector | Reach Rank 5. |
| rank10 | Champion | Reach Rank 10. |
| index_half | Halfway There | Discover 63 pets. |
| index_full | Curator | Discover every district pet. |
| gold_all | Road King | Earn a gold medal on every route. |
| good_neighbor | Good Neighbor | Save 50 pets from carriers or raccoons. |

After pasting ids: set `Monetization.Enabled` to true, press Play in Studio, and read the Output line "Catalog sync check". It counts the items still without an id and the live prices more than `Monetization.SyncPriceTolerance` (20 percent) away from the reference above.

## 5. What the game contains (for the questionnaire)

Builder: confirm each line against the finished game and correct it.

- Violence: none against people. A foam mallet "bonk" makes a player or creature flop for a moment with stars. No health, no damage, no blood, no weapons.
- Fear: none. Guardians are large comic animals.
- Crude humor, language: none. No player typed text is shown to others.
- Romance, alcohol, gambling: none. No bars, clubs, casinos, slot machines or card tables. No wagering of any kind.
- Social: Roblox's own chat only, emotes and icon reactions, pet trading between players, no private spaces, no bedrooms or bathrooms.
- Paid random items: yes. Royal Eggs and Festival Eggs bought with Robux, and luck that can be bought with Robux, cash or gems (luck boosts, the Lucky Hatcher pass, the Lucky Charm, Luck Potions, and the luck a Rank gives). Odds are shown before purchase behind a Details button, they update live, and the game checks PolicyService for each player: a restricted player cannot buy or use any of it, and a pet hatched with bought luck is traded or snatched only between players who are allowed to trade paid items.
- Real money trading and off platform links: none.
- Free form creation by players: none.

## 6. Balance notes

Builder: copy the "Balance notes for Brandon" from PROGRESS here at the end, each with the measurement and the Config value it concerns.

## 7. What to look at first

Builder fills this in Phase 18, before the gauntlet: the five things most worth your eyes, best and worst. Below them, any listing shot that stayed under 8, by name, so you can pick around it.

## 8. Listing shots

The Builder stages the icon and thumbnail views and lists them in `marketing/SHOTS.md`. The game cannot save pictures, so you export them:

1. In Studio press **Play**.
2. Open the menu (**Tab**), choose **Settings**, then **Admin**, and choose **Listing shots**. F8 opens the same panel when Studio does not take the key for itself.
3. Pick a shot. The HUD hides and the camera moves into place.
4. Take the picture: **View > Screen Shot** in Studio, or **Win + Shift + S** on Windows.
5. Choose **Clear** in the same group, then pick the next shot.

Builder: if any shot needs something else (a time of day to wait for, a second step), write it here beside the shot's name.
