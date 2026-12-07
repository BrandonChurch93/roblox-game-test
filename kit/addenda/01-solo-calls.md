# Addendum 01 · Solo calls

Written 2026-12-07, while the Builder reported Phase 6. It works from any phase (section 2). It adds to the plan. It removes nothing that is built.

## 1. What changes and why

Hatch Bay must be fun for one player in an empty server. Jobs, races and residents already work alone. Role play does not: Bay Patrol has almost nothing to chase without other players, and there is no role whose work is the city itself. This addendum fills that gap.

- **Calls.** Short city emergencies that a role answers alone: a Sneak after a resident's pet (Bay Patrol), a fire (the new Firefighter role), a resident's lost pet (Rescuer). A dispatcher starts them. The emptier the server, the more often the city has one.
- **The Firefighter.** An eighth role with the Fire Engine, the hose, an outfit, a mastery pet and Bay Fire Station.
- **Rivals.** Three NPC pace cars in every race. Each one drives a medal's pace, so a medal is someone to beat, not a number.
- **Pedestrians with pets.** Some of the pedestrians walk a pet.

Rules that hold for all of it:

- A call never targets a player's plot and never takes, moves or changes anything a player owns.
- Nothing is ever damaged, burned, lost or hurt. A fire burns a small prop on open ground. It never burns a building, a person or a pet.
- No new word from the banned list. A caught Sneak sits on the Time Out bench. Nobody is arrested and there is no jail.
- Nothing new is sold. Call pay is cash from the job pay formula.

## 2. How to apply this file

`CLAUDE.md` says how an addendum is applied: write the status you found and this file's name under "Current step", set the status to `BUILDING Addendum 01`, apply it, pass its gate, set the status back, go on from PROGRESS.

What "apply" means here, because most of this file belongs to phases that are still ahead:

1. **Now**: section 18, "Now". It is Config, three copied files, tests and notes in PROGRESS. It builds nothing in the place and changes no screen, so the phase you were in is not disturbed.
2. **Each later phase**: section 18 lists steps by phase and section 19 lists gate lines by phase.
   - A phase that is `todo` or `doing`: copy its steps and its gate lines from this file into PROGRESS under that phase, and write there "Read first: kit/addenda/01-solo-calls.md". Do them in that phase, after the phase's own steps unless a step says where it goes. Run the gate lines at that phase's gate. They are part of that gate from now on.
   - A phase that is `done`: after the gate "Now" of section 19 has passed, do its steps in phase order and pass its gate lines. The status stays `BUILDING Addendum 01` until they have their evidence.
   - Keep the two lines you wrote under "Current step" until step 10 of section 18 "Now" is done. Then remove them and set the status back. The steps of later phases do not keep them. If a stop comes in between (`BLOCKED` or `QUALITY HOLD`) and those two lines are still there, the resume goes back to `BUILDING Addendum 01` and finishes "Now" first.
3. **Make it survive a lost context.** A later session of yours will not remember this file. PROGRESS is your memory, so write it there, where every session reads it first:
   - A new section "Addenda in force", placed right above "Stop notes", with one line: `kit/addenda/01-solo-calls.md` · read it at every session start after `kit/00-README.md` · it adds steps and gate lines to Phases 7, 8, 9, 10, 11, 12, 13, 14, 16, 17 and 18.
   - In the phase table, the word "Addendum 01" in the Notes column of each of those phases.
   - Under "Gate evidence", a heading for each of those phases (make it if it is not there yet) that holds the "Read first" line and the copied steps and gate lines.

**Do not edit the kit files `00` to `16`.** Where this file says "add to" a table or a list of one of them (the vocabulary, the tag table, the body table, the surfaces, the shot list, the gauntlet), the addition lives here and only here. Read that kit file as if it held it. The section "Addenda in force" in PROGRESS is what makes a later session of yours find it.

Where this file leaves a detail open, decide it by the nearest rule in the kit, and log it under "Decisions made by the Builder". Where a value on disk differs from an "old" value named here because you changed it earlier for a logged reason, keep your value unless this file changes that exact key, and log it.

The files that come with this addendum:

| File | What it is |
|---|---|
| `kit/addenda/01-solo-calls.md` | This file |
| `kit/addenda/01-Callouts.luau` | The new Config module, ready to copy |
| `kit/addenda/01-vectors.luau`, `01-vectors.json` | Reference results for the new formulas. The same values twice |
| `kit/addenda/01-expect.luau` | Every edit of section 15 as data a test checks |
| `kit/addenda/01-world-map.jpg` | The world map with Bay Fire Station on it. It replaces `kit/reference/world-map.jpg` wherever the kit names that file |
| `kit/addenda/01-ui-call-hud.jpg`, `01-ui-call-scene.jpg`, `01-ui-roles-jobs.jpg` | Three reference boards, drawn from the theme tokens by the same tool as the six in `kit/reference/ui/`: the HUD on a call while driving (desktop), the HUD at a fire on a phone, and the Roles screen beside the Calls tab of the Jobs screen. The same rules as those six: sample names and numbers, a flat sketch for the 3D view, simplified glyphs. They are the floor: match them, then do better |

## 3. Words

Add to the vocabulary of `kit/00-README.md`. Use these words and no synonyms.

| Word | Meaning |
|---|---|
| Call | A short city emergency that one role answers. Three kinds: a Sneak call, a fire call, a lost pet call |
| Sneak | An NPC who tries to snatch a pet from a resident's showcase stand. Always written with a capital S |
| Time Out bench | The bench in front of Bay Patrol HQ where a caught Sneak sits for a while |
| Hose | The Firefighter's tool. It works only on the flames of a fire call |
| Fire Engine | The Firefighter's role car |
| Rival | An NPC pace car in a race. It shows a medal's pace. It never takes a place or a prize |

`03-GAME-DESIGN.md` section 25 stays as it is. Never write rob, steal, thief, criminal, burglar, heist, arrest or jail, in copy or in a name a player can see. A Sneak "is caught" and "sits in time out".

## 4. Calls: the rules every call shares

All values are in `Config/Callouts`. `Callouts.Kinds[kind]` is the row of one kind.

- There are three kinds, in `Callouts.Order`. Each belongs to one role: `Kinds[kind].Role`.
- At most one call of each kind runs at a time.
- **Holder.** A player whose role is the kind's role. **Free holder.** A holder who is not in a job, not in a race and not a carrier (a snatched pet or a hot egg). Jobs and calls never mix: a player who wants calls quits the job, and a player who starts a job stops being free until it is quit. That is what keeps call pay from stacking on job pay (section 14).
- **A call's target** is a resident's plot or a city point. It is never a player's plot. A plot counts as a resident's only while its resident is settled: not moving in, not moving out.
- **Nothing is changed for good.** When a call ends, for any reason, every instance the call made is gone, and `Workspace.World`, `Workspace.Plots` and every home are as they were. The one thing that differs is a resident's pet that a Sneak got away with: it comes back by the rule residents already have (`Showcase.Rules.ResidentPetRespawnSeconds`).
- **How a call ends.**
  - Done: the kind's goal is met. Holders are paid by the kind's rule.
  - Missed: the kind's time ran out, or the Sneak got away. Nobody is paid.
  - Cancelled: the target's resident starts to move out, the Rescuer who carries a lost pet stops being free or leaves (section 8), `Callouts.Enabled` turns false, or the server is closing. Nobody is paid and no streak changes.
- **Pay.** Section 14. Only a free holder is paid the call's pay. Pay goes through `EconomyService` like all cash, with the source name `call_<kind>`.
- **Streak.** Each player has one call streak for the session. It is not saved. It rises by one each time the player is paid as a holder. It falls to zero when a call of the player's own kind ends as missed while the player holds the role, free or not, when the player changes role, and when the player leaves. A cancelled call changes nothing. A call that another holder finished changes nothing for a holder who took no part.
- **What a free holder sees and hears** when a call of their kind starts, and for as long as it runs and they stay free:
  - A short radio chirp (`call_chirp`).
  - The tracker (section 13) with the call's line, its time, and "Pays {amount}": the call's pay at the player's Reach and multiplier, before bonuses.
  - A beacon over the scene: a soft column of light in the role's color, `Callouts.BeaconHeightStuds` tall, drawn only on free holders' clients.
  - A marker on the minimap and on the Map screen.
- **What everyone sees.** Sneak calls and fire calls show a marker on the minimap and the Map screen for every player, and the scene itself is in the world for everyone. Lost pet calls show only to Rescuers. A holder who is not free sees what everyone sees, and no tracker.
- **The notice feed.** A call that starts while its kind is unstaffed writes one line to the feed for everyone (`Text.Calls.Notice.Sneak`, `.Fire`). A call that a player finishes writes one line (`.SneakCaught`, `.FireOut`, `.PetHome`). Both follow the feed's own rules (`Events.NoticeMinGapSeconds`, `Events.NoticeFeedMax`).
- **Anyone may take the role.** A player who sees a fire and is not a Firefighter can switch role in the Roles screen or at a board, under the rules roles already have, and answer it. That is on purpose: an unanswered call is an invitation.
- **Tuning.** These keys are pay numbers and never change without a new addendum: `PayFactor`, `ParSeconds`, `GemReward`, `MinShare`, `HelperPayShare`, `SpeedBonusMax`, `StreakBonusEach`, `StreakBonusMax`, `OnDutyGapSeconds`, `AmbientGapSoloSeconds`, `AmbientGapFullSeconds`, and `Roles.ById.firefighter.Perks.EngineSprayBonus`. The ids in it (`Order`, `Role`, `Glyph`, `Stat`, `MainIslandZones`, `TrackerOrder`) never change either. Every other number in `Config/Callouts` is a feel number: when a gate line or a playtest shows one is wrong, change it in Config and log the old value, the new value and the measurement under "Decisions made by the Builder".

## 5. The dispatcher

`CalloutService` owns it. Each kind has one countdown, in seconds. It runs down by the time of `ClockService`, which the test bus can advance, never by counting ticks. Every other timer of a call reads the same clock.

**The state of a kind**, worked out from who is in the server:

| State | When | The countdown |
|---|---|---|
| On duty | At least one free holder of the kind is in the server | Runs |
| Busy | Holders of the kind are in the server and none of them is free | Stands still |
| Unstaffed | No holder of the kind is in the server | Runs when `Kinds[kind].Ambient` is true. Stands still when it is false |

The countdown also stands still while a call of its kind runs. It is set again when that call ends.

**When the countdown is set.** A roll is one even draw inside a gap range (`Formulas.calloutGapRange`, section 14).

- At server start: a roll of the ambient range.
- When a call of the kind ends: a roll of `Callouts.OnDutyGapSeconds` if a holder of the kind is in the server, otherwise a roll of the ambient range.
- When the kind stops being unstaffed (its first holder appears): the smaller of what is left and a new roll of `OnDutyGapSeconds`.
- When the kind becomes unstaffed (its last holder changes role or leaves): a new roll of the ambient range.
- Going between on duty and busy sets nothing. The countdown stops and goes on. So time in a job, a race or a carry never brings a call closer, and going in and out of one never rolls again.

**The ambient range** lies between `AmbientGapSoloSeconds`, with one player in the server, and `AmbientGapFullSeconds`, with `Game.MaxPlayers` players, straight line between. An empty server counts as one player. Fewer players, more calls.

**At zero** the call starts only if every line below holds. If one does not, the countdown is set to `Callouts.RetrySeconds` and it tries again.

- `Callouts.Enabled` is true. Read it through `LiveConfig` (key `CalloutsEnabled`).
- The server has been up for `Callouts.FirstCallDelaySeconds`.
- `Callouts.PauseDuringCityEvents`: no city event is running or in its warning. A call that is already running goes on through an event.
- The kind is on duty, or it is unstaffed with `Ambient` true.
- If the kind is unstaffed: every real player in the server has at least `Callouts.AmbientHoldPlaytimeSeconds` of total playtime (`PlaytimeSeconds`). A brand new player's first minutes stay quiet. Simulated players do not count for this line.
- The kind's own rule finds a target (sections 6 to 8).

Also:

- Every roll of the dispatcher and of the kinds comes from one `Random` that `CalloutService` owns, so the test bus can seed it.
- With simulated players (`11-ARCHITECTURE.md` section 13) the dispatcher counts them as players and as holders, like every other system.

## 6. The Sneak call

A Sneak tries to take a pet from a resident's showcase stand. Bay Patrol catches it with a bonk.

**Target.** A resident's stand that holds a pet right now. Pick the resident evenly among residents that have one, then the stand evenly among that resident's stands with a pet. No such stand: no call.

**Points.** `World.Callouts.SneakPoints` are four spots at the corners of the Loop (section 12).

- The Sneak starts at the point nearest to the plot's front gate that is at least `Callouts.SpawnClearStuds` from every player. No such point: no call.
- Its exit is the nearest point to the gate other than its start. So it leaves along one side of the Loop, not across the park.
- A tie goes to the point that comes first in the list.

**Paths.** Start to gate, gate to stand, stand to gate, gate to exit. Compute each pair once with `PathfindingService` and cache it, as `11-ARCHITECTURE.md` section 9 says for raccoons. Create the path with the agent of `Callouts.PathAgent`: `AgentRadius` from `RadiusStuds`, `AgentHeight` from `HeightStuds`, `AgentCanJump` from `CanJump`. A Sneak's root glides and never jumps, so a path that holds a jump waypoint counts as no path. A pair with no path is marked unusable and logged once, and the dispatcher picks another target. A call never starts without all of its paths.

**Phases.** Speeds and times are `Callouts.Kinds.sneak` keys.

| Phase | What happens | Ends when |
|---|---|---|
| `approach` | Tiptoes from its start to the gate at `WalkSpeed` | It reaches the gate |
| `wait` | The resident's gate is locked: it waits beside the gate | The gate opens. After `WaitMaxSeconds` it gives up and walks to its exit: the call is missed |
| `grab` | Walks to the stand and channels for `ChannelSeconds`. The stand flashes and the plot alarm sounds, as for any snatch | The channel ends. If the pet is gone by then, it gives up and walks to its exit |
| `flee` | Carries the pet over its head to its exit at `CarrySpeed`. It shows as a carrier dot on every minimap | It reaches the exit: it slips away with a puff, and the pet respawns after `Showcase.Rules.ResidentPetRespawnSeconds` as if it had been scored. The call is missed |
| `bolt` | In `approach` or `wait`, a free Bay Patrol holder comes within `SpookStuds`: it drops the plan and runs at `CarrySpeed`, with no pet, the rest of its way to the gate and on to its exit. It shows as a carrier dot | It reaches the exit: the call is missed |
| `caught` | A bonk lands in any phase. It flops with stars for `FlopSeconds` | The flop ends: it leaves the scene with a puff, its root is removed and the call is done. A seat on the Time Out bench is taken in its name |

- **Where it runs.** A Sneak only ever moves forward along its four cached paths. Giving up in `wait` or `grab`, fleeing, and a bolt in `wait` use the path from the gate to the exit. A bolt in `approach` finishes the path to the gate at `CarrySpeed`, stays out of the yard, and goes on along the path from the gate to the exit. A Sneak never turns back. So every spook leaves a chase at least as long as the way from the gate to the exit, which a player on foot wins.
- A comic sting (`sneak_alert`) plays at the Sneak when it enters `flee` or `bolt`.
- While a Sneak is past a plot's gate, that resident's gate stays open. The lock cycle goes on when the Sneak leaves the yard or is caught.
- The resident walks to the gate when the alarm sounds and waves for help. Residents never chase a Sneak. On a catch the resident waves thanks.
- **The Bonker.** `03-GAME-DESIGN.md` section 11 now reads: the Bonker works only on carriers, raccoons, a rampaging guardian and Sneaks. A Sneak can be bonked in every phase, by any player on foot, with the Bonker's own range and cooldown.
- **A catch.**
  - A carried pet goes straight back to its stand, safe for `Showcase.Rules.ReturnedPetSafeSeconds`.
  - The bonker is a free Bay Patrol holder: paid the call's pay with the speed bonus for the seconds since the call started and their streak bonus. Streak plus one. `calls_done` plus one.
  - The bonker is anyone else: paid the helper pay (section 14). No streak, no `calls_done`.
  - Both: `sneaks_caught` plus one and `pets_saved` plus one.
  - The rescue bounty of `03-GAME-DESIGN.md` section 11 is not paid for a Sneak. The call's pay stands in its place.
- **The Time Out bench.** A caught Sneak sits on the bench for `TimeOutSeconds`, head down, with the `sorry` reaction over its head, then fades with a puff. The bench seats `BenchSeats`. When it is full, the Sneak that sat down first leaves early. The sitters are not part of any call and are not instances on the server: world state holds a list `CallBench` of seat number and leaving time, and each client draws the sitters from it. So a call that is done leaves nothing behind in `Workspace.Runtime.Calls`.
- A Sneak is clearly an NPC: the tag "Sneak" (`Text.Calls.World.SneakTag`) on a strip over its head, the look in section 13, no name.
- Sneaks take only from residents. A full server has no residents, so it has no Sneak calls. That is expected.

## 7. The fire call

A small fire on open ground. Firefighters put it out with the hose.

**Target.** With chance `Kinds.fire.ResidentShare` a resident's plot, picked evenly. Otherwise a city fire point, picked evenly from the tagged `FirePoint`s (section 12). If the rolled group is empty, use the other. Never the target of the fire call before this one, and never a point within `Callouts.SpawnClearStuds` of a player or of a player's car. No target left: no call.

**The fire set.** The server builds it under `Workspace.Runtime.Calls` when the call starts, as one atomic model, and removes it when the call ends.

- The anchor is the plot's `World.PlotLayout.FireSpot`, or the fire point.
- One prop at the anchor: `Kinds.fire.PlotProp` on a plot, the point's `Prop` at a city point. The props are in section 13. The story is always small: a grill flared up, a bin caught a spark.
- A number of flames rolled inside `Kinds.fire.Flames`. Flame `i` stands at `Kinds.fire.FlameOffsets[i]` from the anchor, in the anchor's own frame: across, then along. The first flame sits on the prop. Each flame has one anchored root part so the server can measure distance to it.
- A smoke column, `SmokeHeightStuds` tall, that the whole district can see. One light for the whole fire.
- The prop has simple collision. Flames, smoke and light have none. A player who walks into a lit flame is pushed back `BounceStuds` with a puff, the rule lava has. No damage, no stun.

**Heat.** Each flame has heat from one, lit, down to zero, out.

- **Spray.** A free Firefighter on foot within `HoseRangeStuds` of a lit flame sees the prompt "Spray" (`Text.Calls.Prompt.Spray`). One press of Interact starts the hose. It keeps running without holding. It stops on a second press, when no lit flame is within range, when the player sits in a car, when the player is no longer a free holder, and when the call ends. While a lit flame is in range the hose prompt comes before any other prompt.
- While a player sprays, on every tick of `Callouts.TickHz` the lit flame nearest to that player loses heat at one per `FlameSeconds`. The server picks the flame. The client only draws the water going there.
- **Near the Fire Engine** the hose is stronger: when the player's active car is the Fire Engine and it stands within `EngineRangeStuds` of the player, the loss is multiplied by one plus `Roles.ById.firefighter.Perks.EngineSprayBonus`.
- **Regrow.** A lit flame that nobody has sprayed for `RegrowDelaySeconds` gains heat at `RegrowPerSecond`, up to one. A flame at zero is out for good, with a puff of steam.
- A flame's size follows its heat, from `FlameMinScale` of its full size to full.

**The end.**

- Every flame out: the call is done. Each free Firefighter whose share of all the heat removed in this call is at least `MinShare` is paid the call's pay in full, with the speed bonus for the seconds since the call started and their own streak bonus. Each of them: streak plus one, `fires_out` plus one, `calls_done` plus one. Pay is not split: two Firefighters who both did their share are both paid.
- `WindowSeconds` after the start with a flame still lit: the fire burns itself out with a big soft puff. The call is missed.
- On a plot, the resident stands at the gate and waves for help while it burns, and cheers when it is out.
- When a fire call starts, the bell of Bay Fire Station rings (`fire_bell`) and its bay lights flash for `BellSeconds`.
- The hose does nothing to anything that is not a flame of a fire call.

## 8. The lost pet call

A resident's pet has wandered off. A Rescuer finds it and brings it home.

**Target.** A resident, picked evenly. The pet is a prop of the call, never a pet record: it is never added to anyone's storage or Index. Its look is the first pet id in `Pets.ByDistrict` of a district, Normal finish, Regular size. The district's order (`Districts.Order`) is the smaller of that resident's `PetDistrictOrder` and `Kinds.lost_pet.LookMaxDistrictOrder`, so the look is always a main island pet, whose model exists before Phase 11.

**Where it is.** At one tagged `StraySpot`, picked evenly among the spots that:

- are in a zone of `Callouts.MainIslandZones`;
- are at least `Kinds.lost_pet.MinStudsFromHome` from the resident's front gate;
- hold no stray right now;
- are at least `Callouts.SpawnClearStuds` from every player.

No such spot: no call. The pet sits at the spot with that spot's `Challenge` (roof, tree, boat, fence, skittish), exactly as a stray of Paws Rescue does.

**Phases.**

| Phase | What the Rescuer sees | Ends when |
|---|---|---|
| `search` | A circle on the minimap and the Map screen, radius `SearchRadiusStuds`. Its center is the spot moved by a random offset no longer than `SearchOffsetStuds`, fixed for the call, so the pet is always inside the circle. The pet's soft cry (`lost_pet_cry`) can be heard near it | A free Rescuer comes within `RevealStuds` of the pet |
| `found` | An alert mark over the pet and its exact dot on the minimap, for every Rescuer | A free Rescuer picks it up, by the stray pickup of Paws Rescue and the spot's challenge |
| `carry` | The pet rides with the Rescuer by every rule a carried stray has. The tracker points to the resident's home | The Rescuer comes within `DeliverStuds` of the plot's front gate |

**Borrowed from Paws Rescue, and only this:** the spot's challenge, the pickup interaction, and how a carried animal rides with the player. A lost pet is not a stray. Picking it up needs no job and starts none. It does not count toward `Jobs.rescue.ActiveStrays` or `FreeEggEvery`, and Paws Shelter does not take it. The Rescuer stays a free holder while carrying it.

**The end.**

- Delivered: the call is done. The resident runs to the gate and the pet jumps into their arms. The Rescuer is paid the call's pay with the speed bonus for the seconds since the call started and their streak bonus, plus `GemReward` gems. Streak plus one, `lost_pets_found` plus one, `calls_done` plus one.
- `WindowSeconds` after the start with the pet not picked up: it finds its own way home. The call is missed. Once the pet is picked up the window no longer ends the call.
- The carrying Rescuer stops being a free holder or leaves: the pet goes home by itself. The call ends as cancelled.
- A player who carries a lost pet cannot change role. The reason shown is `Text.Calls.Reasons.CarryingLostPet`.
- `rescues` and `jobs_done` do not count a lost pet. Those stay what `Config/Stats` says they are.

## 9. The Firefighter, the Fire Engine and the hose

- **The role.** `Roles.ById.firefighter` (section 15). It is the eighth role and follows every rule of `03-GAME-DESIGN.md` section 16: the tag in its color, the outfit, the role car while in the role, one perk, one mastery goal. Its tag glyph is `flame`.
- **Perk.** `Perks.EngineSprayBonus`, used in section 7.
- **Mastery.** `MasteryMetric` is `fires_out`. Reaching `MasteryGoal` grants Hydrant Hound (`role_hydrant_hound`), Bonded, once.
- **The Fire Engine.** `Vehicles.ById.fire_engine`, body `engine`. It drives by the same simulation and the same rules as every car. Its horn is a two tone siren (`siren_engine`) and its light bar flashes while the horn sounds. If role cars already take their horn from a rule you built for the Patrol Cruiser, follow that rule with this sound.
- **The hose.** Not a Roblox tool. A Firefighter's outfit carries a small tank on the back with the nozzle clipped to it. While the player sprays, the nozzle is in the right hand and a stream of water arcs to the flame.
- **Where the role is taken.** The Roles screen and the Job Center board, as for every role, and the desk in Bay Fire Station (`fire_desk`), which opens the Roles screen.
- **Calls on the role cards.** A role that is the `Role` of a call kind shows that kind as a chip on its card: the kind's `Glyph` and `Name`. Bay Patrol, Firefighter and Rescuer have one.

## 10. Rivals in races

`Config/Races.Rivals`. Three rivals, one for each medal.

- A rival exists only on the racing player's own client. The server does not know it. Nothing about timing, medals, checkpoints, prizes or places changes. `RaceService` is not touched.
- **The line is recorded, not worked out while racing.** `Config/RaceLines` is a generated Config module (`--!nonstrict`, never edited by hand). For each route id it holds one lap as a list of samples `{ x, y, z }`, from the start to the finish, neighbours at most `SampleStuds` apart. A lap starts at the route's start arch (`RaceStart`) and runs the way its checkpoints are numbered (`RaceCheckpoint`, `Index`). That also settles where a ring's lap begins and which way round it goes.
- **The recorder** is a module in `src/server/Build`. It runs in the Edit datamodel through the loader, after the roads of a route exist. It returns the text of the module and you write the file, like every sheet the game cannot write itself. Record a route again whenever a road it runs on is rebuilt in another shape.
  - A sample is the middle of the travel lane. Take the centerline `BuildRoads` built that road along, with its bends or its ring, from the road builder's own layout code. Move it to the right of the direction of travel by `LaneOffsetStuds`, and by `World.MedianWidth / 2` more on a road whose `Kind` is `boulevard`.
  - Where the route turns from one road onto another, join the two lane lines with an arc of `CornerRadiusStuds`.
  - On a route that is not a ring, the first and the last sample stand `EndInsetStuds` inside the ends of the line, so no sample lies on the end face of a deck.
  - `y` is the top of the deck at that spot: a ray straight down that can hit only the parts tagged `RoadDeck` (section 12). Verify at build time how `RaycastParams` takes an include list today.
  - A spot with no deck under it is an error in the road, not in the line: fix the road (A12.1 names one such corner).
- A route with no line in `Config/RaceLines` has no rivals. That is the state of the far routes until Phase 12.
- When the countdown starts, the three rivals stand in one file ahead of the player, the fastest in front: each `List[i].GridAheadStuds` along the line past its first sample. The player's car stands at the start arch, behind them. So no rival ever stands inside the player's car or inside another rival. Each is the player's own active car model, painted in the rival's `Paint` with the `Finish` finish, with the rival's `Name` on a strip over it.
- When the race starts, each rival drives the line at one even pace and crosses the finish at exactly its medal's time for the player's car: `Routes[i].LengthStuds / (MedalPace[Medal] * car.TopSpeed)`, the `raceParSeconds` rule. Its place on its line at any moment is the share of that time that has passed. Its line runs from where it stood to the finish, through all the laps: a route with more than one lap runs the recorded lap again.
- A rival sits at the samples' height, faces along the line and tilts with the slope, with its place between two samples worked out evenly. No ray is cast while racing, and nothing depends on what is streamed in.
- Rivals touch nothing: `CanCollide`, `CanQuery` and `CanTouch` off, anchored, moved by the client each frame. Each rival's model carries the tag `Rival`, so a test can prove none exists on the server.
- At its finish a rival stops on the last sample and fades over `FadeSeconds`. If the player leaves the race, the rivals go at once.
- **The race HUD** shows the player's place among the four cars (`Text.Rivals.Place`), by progress along the route.
- **The result** adds one line: the fastest rival the player beat (`Text.Rivals.Beat`), every rival (`.BeatAll`), or none (`.None`, with Penny's name). Beating a rival and earning its medal are the same thing by construction.
- **The Grand Prix** shows each player their own three rivals. Places and prizes are counted among players only, as before.
- `Rivals.Enabled` false: no rivals anywhere.

## 11. Pedestrians with pets

`Config/Budgets.PedestrianPets`. Client side, part of `AmbientLife`.

- Of the pedestrians a client shows, `floor(count * Share + 0.5)` walk a pet (`pedestrianPets` in the vectors).
- The pet follows its pedestrian the way a follower follows a player.
- The pet is drawn from `Pets.ByDistrict` of the district `ByZone` gives for the pedestrian's zone, among pets whose rarity order is at most `MaxRarityOrder`. Normal finish, Regular size.
- These pets count toward `Budgets.PetsRenderedMax` and are the first to be skipped when the budget is full.
- They are scenery. No prompt, no nameplate, no income, nothing to snatch.
- Neon Arcade is built in Phase 12. Its pedestrians and their pets come with it.

## 12. World

All in `Config/World` (section 15).

- **Bay Fire Station** (`fire_station`, Harbor Docks). On the south side of Pier Road, one block east of the Loop, so the Fire Engine reaches every home in seconds. Build it with the Harbor Docks step of Phase 7.
  - Outside: red brick with a pale band, two tall engine bays with roll doors that open north onto a concrete apron, a dropped curb from the apron to Pier Road so the Fire Engine drives out, a hose tower, a brass bell beside the door, a flag, the name from `Landmarks[i].Name` on a lit sign.
  - Inside: a watch room with the desk (`fire_desk`, service `roles`: it opens the Roles screen), lockers with helmets, a brass pole from the upper floor as decor. `roles` is a new service id: add it where your code maps the `Service` attribute of a `ServicePoint` to what its prompt opens.
  - It is a service building: a walk in interior, a `ServicePoint`, a `DoorPoint` on its street side. Its `Kind` is `shop`, as for Bay Patrol HQ: that marks a service building, not a size. Build it by its id from these lines, on its own lot.
  - Its zone mood is Harbor Docks: working, strong color, tidy.
- **Fire points.** One for each row of `World.Callouts.FirePoints`: an invisible anchor tagged `FirePoint` with attributes `Id`, `Zone` and `Prop`, placed by the builder of the row's landmark.
  - It stands inside the landmark's lot, on open ground outside the building, on the side away from the main street where the lot has one (a back yard, a loading side, a picnic corner).
  - Around it a rectangle `FireClear.AcrossStuds` by `FireClear.AlongStuds` holds no part that rises more than `PointProbe.FlatStuds` above the ground there, and the anchor's frame runs along that rectangle. Lawn, a path or a ground pad may lie under it. A player can walk to it from the street.
  - Never inside a habitat, on a road deck or on a sidewalk.
- **The fire spot of a plot.** `World.PlotLayout.FireSpot`, in the plot's frame like every `PlotLayout` key: on the lawn between the driveway and the showcase yard. Nothing but lawn may stand within the fire clear rectangle around it, in any home tier and style. If a home model has dressing there, move the dressing, not the spot. The anchor's frame runs along the plot's depth.
- **Sneak points.** One for each row of `World.Callouts.SneakPoints`: an invisible anchor tagged `SneakPoint` with attribute `Id`.
  - A spot is good when it is inside the `loop` zone, off every road deck and sidewalk, and no part within `PointProbe.ClearStuds` of it rises more than `PointProbe.FlatStuds` above the ground there. Lawn, a path or a ground pad may lie under it.
  - Place the anchor at the row's `Near` if that spot is good. Otherwise search outward in steps of `PointProbe.StepStuds`, up to `PointProbe.SearchStuds`, for the nearest good spot, and log where it landed.
  - No good spot in reach: change the row's `Near`, which is not locked, and log it.
- **The Time Out bench.** At the landmark `World.Callouts.TimeOutBench.Landmark`: a wooden bench on the forecourt beside the door, facing the street, with a small standing sign that reads `Text.Calls.World.TimeOut`. Tagged `TimeOutBench`. It has `Callouts.Kinds.sneak.BenchSeats` seat points.
- **Runtime.** Add the folder `Calls` to `World.Runtime.Folders`. Fire sets, the Sneak's root and the lost pet's root live there.
- **Tags** to add to the table of `04-WORLD.md` section 11: `FirePoint` (`Id`, `Zone`, `Prop`), `SneakPoint` (`Id`), `TimeOutBench`, and `RoadDeck` on every drivable deck part of a road, a ring, a bridge, the pier and the runway. `BuildRoads` adds `RoadDeck`. The recorder of the rivals' lines and its check find the road by it (section 10).
- **The map.** `kit/addenda/01-world-map.jpg` shows the station. W33 is compared with that file from now on.

## 13. Look, sound and interface

**Look.** Everything follows `05-ART-DIRECTION.md`: the same flat, friendly, toy like style, no pure black or white, colors from Config.

- **The Sneak.** The resident kit (`05-ART-DIRECTION.md` section 11), so it is plainly a city NPC: a striped shirt in two soft tones, an eye mask, a flat cap. Tiptoe walk in `approach`, a peek around the gate post in `wait`, a wide eyed run with arms up in `flee` and `bolt`, the flop with stars, a slump on the bench. Never menacing: it is funny, like the raccoons.
- **The Firefighter outfit.** A helmet in the role color with a pale crest, a jacket with two bright bands, the tank and nozzle on the back. Built from parts and welded on, like every role outfit.
- **The Fire Engine** (body `engine`, row in section 15): a cab forward crew cab, a long box body with roll door lines, a ladder on the roof, a hose reel on each side, a light bar, a chrome bell. The body is the paint `Cherry` of `VehicleCosmetics.PaintColors`, with a pale band. The role color is on the rear chevrons, the light bar housing and the wheel hubs. This is the one role car whose body is not its role color: a fire engine has to be red. Add to the table of `05-ART-DIRECTION.md` section 10: `engine | 26 x 12 x 11.5, 4.8 | Cab forward crew cab, box body, roof ladder, light bar`. Inside `Budgets.CarPartsMax`.
- **Hydrant Hound.** By the pet recipe, from its row.
- **Fire props** (`Kinds.fire.Props`), each a small model in the prop library: `grill`, a kettle grill on three legs with its lid tipped; `bins`, two wheeled bins, one lid open; `crates`, three wooden crates on a pallet; `cart`, a snack cart with a striped umbrella.
- **Flames.** Three nested teardrops of Neon in `Kinds.fire.Colors` (`Ember` outside, `Flame`, `Core` inside), between the two heights of `FlameHeightStuds`, that flicker by scale, with a few sparks. Soft and round, a cartoon flame. No scorch marks, ever.
- **Water and steam.** A stream in `Colors.Water` from the nozzle to the flame, a splash where it lands, a puff in `Colors.Steam` when a flame goes out, a ring of steam and a sparkle when the last one does.
- **Smoke.** One column in `Colors.Smoke`, soft, that thins as flames go out.
- All of it is built once in `ReplicatedStorage.Assets.Vfx` and played through the `Vfx` module (`05-ART-DIRECTION.md` section 12). Reduce Motion drops the flicker to a slow pulse.
- A fire set stays inside `Budgets.Calls.FireSetPartsMax`, a Sneak inside `Budgets.Calls.SneakPartsMax`.

**Sound.** Add these names to `Config/Audio.SearchNeeded` and find them by `12-STUDIO-WORKFLOW.md` section 7:

```
		"call_chirp",
		"fire_bell",
		"fire_crackle_loop",
		"hose_spray_loop",
		"steam_hiss",
		"siren_engine",
		"sneak_alert",
		"lost_pet_cry",
```

| Sound | Where it plays |
|---|---|
| `call_chirp` | 2D, for a holder when a call of their kind starts |
| `fire_bell` | At Bay Fire Station when a fire call starts |
| `fire_crackle_loop` | At the fire while a flame is lit. A seamless loop |
| `hose_spray_loop` | At the nozzle while a player sprays. A seamless loop |
| `steam_hiss` | At a flame when it goes out |
| `siren_engine` | The Fire Engine's horn. Two soft tones, never harsh |
| `sneak_alert` | At the Sneak when it enters `flee` or `bolt` |
| `lost_pet_cry` | At the lost pet until it is picked up |

All but the chirp are spatial.

**Interface.** No new component and no new glyph. Read the three reference boards in `kit/addenda/` with the Read tool before you build any of it.

- **The tracker** (`08-UI-UX.md` section 5) now serves four things, first match wins: `Callouts.TrackerOrder`. A call shows for a free holder of its kind:
  - Line one: the call's glyph and its line for the phase (`Text.Calls.Tracker`).
  - Line two: the time left (`Text.Calls.TimeLeft`) from the server clock, then `Text.Calls.Pays`. For a Sneak call, which has no window, the time shown is what is left of `ParSeconds` for the speed bonus, and nothing once it is used.
  - The bar: fire, the share of heat removed. Sneak and lost pet, no bar.
- **The prompt** for the hose is the interaction prompt with the verb `Text.Calls.Prompt.Spray`, and `.Stop` while spraying. No hold ring: one press.
- **Minimap and Map.** A call marker uses the kind's `Glyph`. The lost pet circle is a ring, not a fill.
- **Toasts.** One on the result for the player it concerns (`Text.Calls.Result`).
- **Roles screen** (`08-UI-UX.md` section 6, screen 16): eight role cards, and the call chip of section 9.
- **Jobs screen** (screen 17): a second tab, `Text.Calls.Tab`. One row for each call kind: glyph, name, `Text.Calls.ForRole` with the role's name, `Text.Calls.PayLine` with the pay at the player's Reach and multiplier, and for the player's own kind their streak (`Text.Calls.Streak`). Under the rows the line `Text.Calls.Hint`. Nothing to start or quit: calls come by themselves to a holder who is not in a job.
- **Race HUD and result**: section 10.
- **World labels**: the Sneak's tag and the bench sign sit on a `Shade` strip by the rule of `08-UI-UX.md` section 10.
- Copy lines are in section 15. They follow `CLAUDE.md`: no em dash, no exclamation point, no typed digit.

## 14. Formulas and reference results

Write these in `Formulas` beside the job pay formula. `kit/addenda/01-vectors.luau` holds the reference results. Copy it into the repo (section 18) and test against it. It is a file of its own: the two existing vector files are not changed by this addendum.

```
callBase(kind, reach)   = Balance.JobPayBaseIncomeSeconds * Districts[reach].BaseIncome * Callouts.Kinds[kind].PayFactor
callPay                 = callBase * (1 + speedBonus + streakBonus) * playerMult
callHelperPay           = callBase * Callouts.HelperPayShare * playerMult
callSpeedBonus(kind, s) = Callouts.SpeedBonusMax * clamp((ParSeconds - s) / ParSeconds, 0, 1)      ParSeconds is the kind's
callStreakBonus(streak) = min(Callouts.StreakBonusEach * streak, Callouts.StreakBonusMax)
```

- `reach` is the player's Reach as a district order. `playerMult` is the player multiplier of `07-ECONOMY.md` section 3, so Double Cash, VIP, Rank and boosts apply to call pay as they do to all income.
- `s` is the seconds from the start of the call to the moment the player is paid.
- `streak` is the player's streak before this call is added.

```
calloutGapRange(players, hasHolder):                          hasHolder: a holder of the kind is in the server, free or busy
    if hasHolder then return Callouts.OnDutyGapSeconds end
    t = (clamp(players, 1, Game.MaxPlayers) - 1) / (Game.MaxPlayers - 1)
    return { lerp(AmbientGapSoloSeconds[1], AmbientGapFullSeconds[1], t), lerp(AmbientGapSoloSeconds[2], AmbientGapFullSeconds[2], t) }
```

```
pedestriansWithPets(count) = math.floor(count * Budgets.PedestrianPets.Share + 0.5)
```

| Group | Inputs | Result |
|---|---|---|
| `callPay` | `kind`, `reach`, `speedBonus`, `streakBonus`, `playerMult`, `helper` | `cash`. With `helper` true it is the helper pay and the two bonuses are not used |
| `callSpeedBonus` | `kind`, `seconds` | `bonus` |
| `callStreakBonus` | `streak` | `bonus` |
| `calloutGap` | `players`, `holder` | `min`, `max` |
| `pedestrianPets` | `pedestrians` | `withPets` |
| `copyFill` | The same fields as the group of that name in `07-ECONOMY.md` section 10 | `text`. One row: the Firefighter's `PerkText` |

Numbers must match within 1e-6 relative error, strings exactly.

**Why these numbers.** For Brandon and the Partner, not a rule to build. Worked out from the values in Config when this was written:

- A player's own calls and jobs cannot be stacked. A holder is paid a call's pay only while free, a holder is free only outside a job, and with a holder in the server the kind's countdown runs only while one is free. The one overlap is helper pay, a small share, for a player of another role who bonks a Sneak.
- A delivery in the reference simulation earns about 18 base incomes a second while working, about 27 with a full streak, more for a Courier, and more again for a fast driver, whose deliveries also get shorter.
- A call pays the base `PayFactor` times, after a gap of `OnDutyGapSeconds` in which nothing is paid. At an easy pace that comes to about 5 to 17 base incomes a second. At the very best (the shortest gap, the full streak, a fire or a Sneak done in 20 seconds, a lost pet in 40) it comes to about 35. A lost pet brought home in 20 seconds comes to about 48, which a Courier at full speed and streak still matches. It can hardly be faster: it lies at least `MinStudsFromHome` from home.
- A call has two bonuses, speed and streak. A delivery has those two and the Courier's.
- So a player who answers calls full time earns about what the same player would earn delivering, and never clearly more. The pacing table of `07-ECONOMY.md` section 8 stands.

## 15. Config: files to copy, edits by hand, the expectation test

**Copy these three files exactly.** Use `cp`. Do not retype them.

| From | To |
|---|---|
| `kit/addenda/01-Callouts.luau` | `src/replicated/Shared/Config/Callouts.luau` |
| `kit/addenda/01-vectors.luau` | `src/replicated/Shared/Tests/VectorsAddendum01.luau` |
| `kit/addenda/01-expect.luau` | `src/replicated/Shared/Tests/ExpectAddendum01.luau` |

`Config/Callouts` is a Config module like the others: load it wherever Config modules are loaded and listed, and include it in the Config integrity suite and the copy audit. Its shape: named keys, and `Kinds` keyed by kind id.

**Edit these modules by hand.** Each block is in the shape the module has in the kit. If the module on disk has grown since (more keys in a row, another layout), keep its shape and put these values in it.

`Config/Roles`

- `Order`: add `"firefighter"` at the end. Old: seven ids. New: `{ "citizen", "courier", "cabbie", "rescuer", "racer", "patrol", "rascal", "firefighter" }`.
- `ById`: add

```
		firefighter = {
			Name = "Firefighter",
			TagColor = "#B6F03B",
			PerkText = "Your hose sprays {bonus} percent stronger near your Fire Engine.",
			Fill = { bonus = { From = "Roles.ById.firefighter.Perks.EngineSprayBonus", As = "percent" } },
			Perks = { EngineSprayBonus = 0.5 },
			Vehicle = "fire_engine",
			MasteryPet = "role_hydrant_hound",
			MasteryMetric = "fires_out",
			MasteryGoal = 25,
		},
```

`Config/Vehicles`

- `ById`: add

```
		fire_engine = {
			Name = "Fire Engine",
			Role = "firefighter",
			Body = "engine",
			TopSpeed = 84,
			AccelSeconds = 4,
			Handling = 5,
			NitroSeconds = 1,
			Trunk = 4,
			Seats = 4,
			Source = "role",
			Class = "Role",
			Price = 0,
		},
```

- `RoleOrder`: add `"fire_engine"` at the end. New: `{ "patrol_cruiser", "rascal_rod", "zipdrop_van", "baycab", "rescue_rover", "circuit_racer", "fire_engine" }`.
- `TotalCount`: 48 becomes 49.
- `Bodies`: add `"engine"` at the end.

`Config/VehicleLooks`

- `Bodies`: add a row `engine`. The design values, in the shape the rows had when this was written. `BoxBody`, `RoofLadder`, `LightBar` and `HoseReels` are new switches for the body builder:

```
		engine = { Size = { 26, 12, 11.5, 4.8 }, Wheelbase = 0.6, Belt = 0.46, Hood = 0.05, Cabin = 0.3, RoofShare = 0.9, CabinInset = 0.3, Windshield = 0.2, RearGlass = 0.03, BoxBody = true, RoofLadder = true, LightBar = true, HoseReels = true },
```

- The car's own row in `Cars` is written in Phase 9 with every other car: paint `Cherry`, the role color as accent.

`Config/Pets`

- `ById`: add, after the other role pets

```
		role_hydrant_hound = {
			Name = "Hydrant Hound",
			Rig = "quad",
			Rarity = "Rare",
			Time = "any",
			Source = "role_firefighter",
			Scales = true,
			Bonded = true,
			PaidSource = false,
			Body = "#FFFBF2",
			Accent = "#E63946",
			Belly = "#F4F6F9",
			Ears = "floppy",
			Tail = "long",
			Extras = { "spots", "helmet" },
			Vfx = "none",
			Prompt = "a white firehouse puppy with red spots and a red helmet",
		},
```

- `TotalCount`: 155 becomes 156. `DistrictPetCount` stays 126.

`Config/Stats`

- `List`: add

```
		{ Id = "sneaks_caught", CountsWhen = "The player bonks a Sneak on a call, as Bay Patrol or as a helper" },
		{ Id = "fires_out", CountsWhen = "A fire call ends with every flame out and the player is paid for it" },
		{ Id = "lost_pets_found", CountsWhen = "The player brings a lost pet to its resident's gate on a call" },
		{ Id = "calls_done", CountsWhen = "The player is paid as the role holder of a call: a Sneak caught as Bay Patrol, a fire put out as a Firefighter, a lost pet brought home as a Rescuer. Helper pay does not count" },
```

- `List`, row `pets_saved`: `CountsWhen` becomes `"The player bonks a carrier or a raccoon that holds a pet, frees a pet from the raccoon stash, or bonks a Sneak on a call. Saving your own pet counts"`.

`Config/Quests`

- `Daily`: add `{ Id = "d_calls", Text = "Answer {n} calls", Metric = "calls_done", Targets = { 2, 3, 5 }, Gems = 6, SeasonXp = 100 }`.
- `Weekly`: add `{ Id = "w_calls", Text = "Answer {n} calls", Metric = "calls_done", Targets = { 10, 15, 25 }, Gems = 25, SeasonXp = 400 }`.

`Config/Titles`

- `List`: add

```
		{ Id = "fire_chief", Name = "Fire Chief", Unlock = { Kind = "stat", Stat = "fires_out", Value = 100 } },
		{ Id = "sneak_catcher", Name = "Sneak Catcher", Unlock = { Kind = "stat", Stat = "sneaks_caught", Value = 100 } },
		{ Id = "pet_finder", Name = "Pet Finder", Unlock = { Kind = "stat", Stat = "lost_pets_found", Value = 50 } },
```

`Config/Game`

- `LiveKeys`: add `{ Key = "CalloutsEnabled", From = "Callouts.Enabled" }`. `10-LIVE-OPS.md` section 5 now lists nine live values.
- `LoadingTips`: add

```
		"Firefighters put out fires for cash. Pick a role at the Job Center.",
		"Bay Patrol catches Sneaks that go after residents' pets.",
```

`Config/News`

- `Entries`, the entry with `Version = "v1"`, `Lines`: add `"Answer calls as Bay Patrol, a Firefighter or a Rescuer."` as the fifth line.

`Config/World`

- `Landmarks`: add, with the other Harbor Docks landmarks

```
		{
			Id = "fire_station",
			Name = "Bay Fire Station",
			Zone = "harbor",
			Position = { 650, 108 },
			Y = 0,
			Size = { 160, 150 },
			RotationDeg = 0,
			Floors = 2,
			Kind = "shop",
			FollowsTerrain = false,
			Notes = "red brick station, two engine bays that open north onto Pier Road, a hose tower, a brass bell, the desk inside",
		},
```

- `ServicePoints`: add `{ Id = "fire_desk", Landmark = "fire_station", Service = "roles" }`.
- `PlotLayout`: add `FireSpot = { -16, 30 }`.
- `Runtime.Folders`: add `"Calls"`.
- Add the key `Callouts`:

```
	Callouts = {
		SneakPoints = {
			{ Id = "nw", Near = { -428, -428 } },
			{ Id = "ne", Near = { 428, -428 } },
			{ Id = "se", Near = { 428, 428 } },
			{ Id = "sw", Near = { -428, 428 } },
		},
		PointProbe = { ClearStuds = 4, SearchStuds = 30, StepStuds = 2, FlatStuds = 0.5 },
		FireClear = { AcrossStuds = 10, AlongStuds = 20 },
		FirePoints = {
			{ Id = "fire_diner", Landmark = "diner", Prop = "bins" },
			{ Id = "fire_warehouse_a", Landmark = "warehouse_a", Prop = "crates" },
			{ Id = "fire_warehouse_b", Landmark = "warehouse_b", Prop = "crates" },
			{ Id = "fire_market", Landmark = "westside_market", Prop = "grill" },
			{ Id = "fire_kickoff", Landmark = "kickoff_park", Prop = "cart" },
			{ Id = "fire_surf", Landmark = "surf_shack", Prop = "grill" },
			{ Id = "fire_job_center", Landmark = "job_center", Prop = "crates" },
			{ Id = "fire_tune", Landmark = "tune_shop", Prop = "bins" },
			{ Id = "fire_shore_park", Landmark = "north_shore_park", Prop = "grill" },
			{ Id = "fire_marina_apartments", Landmark = "west_apartments", Prop = "bins" },
			{ Id = "fire_harborview", Landmark = "apartments_c1", Prop = "bins" },
			{ Id = "fire_museum", Landmark = "museum", Prop = "crates" },
		},
		TimeOutBench = { Landmark = "patrol_hq" },
	},
```

`Config/Races`

- Add the key `Rivals`:

```
	Rivals = {
		Enabled = true,
		List = {
			{ Id = "penny", Name = "Penny", Medal = "Bronze", Paint = "#C9803E", GridAheadStuds = 40 },
			{ Id = "dash", Name = "Dash", Medal = "Silver", Paint = "#C9D2DC", GridAheadStuds = 70 },
			{ Id = "blaze", Name = "Blaze", Medal = "Gold", Paint = "#F2B91D", GridAheadStuds = 100 },
		},
		Finish = "metallic",
		LaneOffsetStuds = 8,
		CornerRadiusStuds = 24,
		SampleStuds = 8,
		EndInsetStuds = 4,
		ClearHeightStuds = 13,
		FadeSeconds = 2,
		FinishToleranceSeconds = 0.25,
		SurfaceToleranceStuds = 0.5,
	},
```

`Config/Budgets`

- Add `Calls = { SneakPartsMax = 40, FireSetPartsMax = 60 }`.
- Add `PedestrianPets = { Share = 0.3, MaxRarityOrder = 2, ByZone = { downtown = "downtown", westside = "green", boardwalk = "boardwalk", neon = "neon" } }`.

`Config/Audio`

- `SearchNeeded`: add the eight names of section 13. The expectation file has no rows for them: a name leaves `SearchNeeded` for `Tracks` when its sound is found, so a row would stop holding. GA0.3, GA9.2 and GA11.22 check them instead.

`Config/Text`

- Add the key `Calls`:

```
	Calls = {
		Tab = "Calls",
		Hint = "Calls come to you while you hold the role and are not in a job.",
		ForRole = "For {role}",
		PayLine = "{amount} a call",
		Streak = "Streak {count}",
		Pays = "Pays {amount}",
		TimeLeft = "{time} left",
		Tracker = {
			Sneak = "A Sneak is after {resident}'s pet",
			SneakRun = "Catch the Sneak",
			Fire = "Fire at {place}",
			FireSpray = "Spray the flames · {count} left",
			LostPet = "{resident}'s {pet} is lost",
			LostPetSearch = "Search the circle on your map",
			LostPetCarry = "Take {pet} home to {resident}",
		},
		Place = { Home = "{resident}'s home" },
		Prompt = { Spray = "Spray", Stop = "Stop" },
		Result = {
			SneakCaught = "Sneak caught. You earn {amount}.",
			SneakHelped = "You stopped a Sneak. You earn {amount}.",
			FireOut = "Fire out. You earn {amount}.",
			PetHome = "{pet} is home. You earn {amount}.",
			SneakGone = "The Sneak slipped away.",
			FireGone = "The fire burned out on its own.",
			PetGone = "{pet} found its own way home.",
			Ended = "The call ended.",
		},
		Notice = {
			Sneak = "A Sneak is after {resident}'s pet. Bay Patrol can catch it.",
			Fire = "A fire at {place}. Firefighters can put it out.",
			SneakCaught = "{player} caught a Sneak.",
			FireOut = "{player} put out the fire at {place}.",
			PetHome = "{player} brought {resident}'s {pet} home.",
		},
		World = { SneakTag = "Sneak", TimeOut = "Time Out" },
		Reasons = {
			NotFirefighter = "Only Firefighters carry the hose.",
			TooFar = "Get closer to the fire.",
			Busy = "Finish what you are doing first.",
			CarryingLostPet = "Take the lost pet home first.",
		},
	},
```

- Add `Rivals = { Place = "{place} of {total}", Beat = "You beat {rival}.", BeatAll = "You beat every rival.", None = "{rival} wins this one." }`.

Not changed, on purpose: the `PerkText` of Bay Patrol and Rescuer, the quest `d_save` and the badge `good_neighbor`. A caught Sneak counts as a pet saved, and those lines stay true enough. Changing them would change rows of the existing vectors.

**The expectation test.** `ExpectAddendum01.luau` returns a list of rows. Write the suite "Addendum 01 data" that checks every row against the loaded Config. Name the two new suite modules so that your test runner picks them up; the two copied data files are not suites and must not be run as suites.

- `Path` is split on dots. The first part is a Config module name. Walk the rest as keys.
- A row without `Key`: the value at `Path` is the subject.
- A row with `Key` and `Id`: `Path` is a list of rows. The subject is the row whose field `Key` equals `Id`. It must exist. With `Field`, the subject is that field of the row.
- `Value`: the subject must match it. Match means: a number equals within 1e-9 (the plain difference), a string or boolean equals, a list has the same length and each entry matches in order, a table with named keys has every key of `Value` with a matching value. The subject may have more named keys than `Value`. A table in `Value` is a list when it has an entry at index 1, and has named keys otherwise. No `Value` in the file holds an empty table.
- `Contains`: the subject is a list and one of its entries matches. Where the entry stands in the list is not checked.
- The same suite holds a copy check, with the rules of `Game.CopyRules` that your copy suites apply: each `Callouts.Kinds[kind].Name`, and every other string of section 15 a player can read (the role, the car, the pet, the quests, the titles, the tips, the news line, the landmark's name) whose field no existing copy suite already reads. The new lines of `Config/Text` are read by the suite that reads all of `Config/Text`.
- `Locked = true` marks a row that never changes without a new addendum: pay and prices, counts, ids, names and kinds, the rows of stats, quests and titles, which medal a rival stands for, the perk line the vectors fill, the pedestrian pet rule the vectors are computed from, and the limits a gate line measures against (`ClearHeightStuds`, `FinishToleranceSeconds`, `SurfaceToleranceStuds`, `PointProbe.ClearStuds`, `PointProbe.FlatStuds`). A row with `Locked = false` holds copy, look, feel or placement, the station's lot included: if a gate or a later decision of yours needs another value, change it in Config, change the same row in your copy of the file in the same commit, and log it. Some entries have two rows, one of each kind. Together they cover the whole entry.
- If you move the station, move the look at point of W36 with it, and write in PROGRESS where W33 now differs from `kit/addenda/01-world-map.jpg`.

**Tests that count.** A test that asserts an old count now fails by design: the number of roles, of role cars, of cars, of car bodies, of pets, of live keys, of Config modules (now with `Callouts`, and with `RaceLines` from Phase 11). Change the expected number to the new one. That is the only kind of edit to an existing test this addendum allows. List each one in the gate evidence.

## 16. Architecture

- **`CalloutService`** (server): the dispatcher, the three kinds, the fire sets, the Sneak, the lost pet, the bench, pay through `EconomyService`, the stats, the streaks. It has `init()` and `start()` like every service and starts after `RoleService`, `ResidentService`, `ShowcaseService`, `JobService` and `CityEventService`, or whichever of them exist when it is built.
- **`CalloutFx`** (client): flames, water, steam, smoke, the beacon, the Sneak's visual and animation on its root, the lost pet's visual, the bench sitters. **`RivalRenderer`** (client) and the recorder of `Config/RaceLines` (a module in `src/server/Build`): section 10. Pedestrian pets belong to `AmbientLife`.
- **Entities.** The Sneak and the lost pet follow `11-ARCHITECTURE.md` section 9: a small server record, one anchored root part under `Workspace.Runtime.Calls` that the server moves, the visual attached by clients, no Humanoid. Position updates go over the same unreliable channel guardians and raccoons use.
- **World state** gains `Calls`: for each running call its kind, phase, target (plot index or fire point id), start time, end time if it has one, and for a fire the heat of each flame. It also gains `CallBench`: for each sitter on the Time Out bench its seat number and the time it leaves. Clients draw from both. A holder's streak is in that player's private state under `Session`.
- **Remotes.** One new remote in `Net.luau`: `CalloutSpray`, client to server, one boolean. Server checks in the usual order: rate (the sensitive limit), type, the player is a free Firefighter, the player is on foot and not seated, a fire call is running, a lit flame is within `HoseRangeStuds` of the server's position of the character. A refusal carries its reason from `Text.Calls.Reasons`: not a Firefighter, `NotFirefighter`; in a job, in a race, a carrier or seated, `Busy`; no fire call or no lit flame in range, `TooFar`. A bonk on a Sneak goes through the Bonk remote. Picking up a lost pet goes through the stray pickup. Delivery is the server noticing the carrier at the gate.
- **Security.** The client never sends heat, a flame index, a pay amount or a position. The server decides all of it.
- **Assets.** `ReplicatedStorage.Assets.Vfx` gains the fire, water, steam and smoke effects. `ReplicatedStorage.Assets.Props` gains the four fire props. The Sneak's model lives where the resident models live. Rivals reuse the vehicle library.
- **Admin panel** (`10-LIVE-OPS.md` section 4), group City: start a call of each kind now, end the running calls. Checked on the server like every admin action.
- **Test bus.** `startCall(kind, target?)` (a plot index or a fire point id; without one the kind's own pick), `endCalls()`, `getCalls()` (what world state holds for calls and the bench, plus each kind's state and what is left of its countdown), `seedCalls(n)` (seeds the service's `Random`), `pickCallTarget(kind)` (runs the kind's target pick once and returns it, without starting a call). A forced start skips the dispatcher's conditions but never the rule about players' plots.
- **Analytics** (`10-LIVE-OPS.md` section 9), custom events: call started (kind, with or without a holder), call done (kind), call missed (kind).
- **Data.** No schema change. The new stats, role stat and mastery flag fit the maps that exist. Nothing about a running call is saved.
- **Performance.** At most one Sneak, one lost pet and one fire set exist at a time. With all three running, the server stays inside `Budgets.ServerScriptMsMax`.

## 17. Quality

Add to the table of `13-QUALITY-BAR.md` section 2. Each gets a score and a verdict like every surface, and the quality loop works them like every surface.

| Group | Surfaces |
|---|---|
| Calls | The fire call by day and by night; the Sneak call; the lost pet call. Each: look, feel and sound |
| Life | Add: pedestrians with pets, the Time Out bench with a Sneak on it |
| HUD | Add the state: on a call |
| Feel | Add: answering a fire call; chasing a Sneak; the lost pet search |

The Fire Engine is on the vehicle contact sheet, Hydrant Hound on the specials sheet, Bay Fire Station in the Harbor Docks zone, the Roles and Jobs screens are scored as the screens they are.

Checklist for a call, beside the checklists of `13-QUALITY-BAR.md` sections 4, 7 and 8:

- [ ] A player who has never seen it knows what to do within five seconds of arriving: the tracker line, the prompt and the scene say the same thing.
- [ ] The fire is the brightest thing on the street by day and at night, and reads as friendly: round flames, soft smoke, nothing charred.
- [ ] The water lands on the flame it is putting out, and the flame answers at once.
- [ ] The Sneak is funny in every phase and is never mistaken for a player or a resident.
- [ ] The end pays off: steam and a sparkle, the flop and the stars, the pet in the resident's arms. Then the scene is clean within two seconds.
- [ ] Sound: the chirp is quiet, the bell carries a block, the siren is pleasant, loops have no seam.

Add to the world shot list of `13-QUALITY-BAR.md` section 3:

| Shot | Camera | Target | When |
|---|---|---|---|
| W36 fire_station | 590, 16, -40 | 650, 14, 108 | golden, night |

Add to the thumbnails of `05-ART-DIRECTION.md` section 14, which makes eleven: a fire call at night, the Fire Engine with its lights on, a Firefighter spraying, smoke against the skyline. Item O4 of `15-QA-GAUNTLET.md` now reads: three icon shots and eleven thumbnail shots.

## 18. Steps

### Now

1. Stop any playtest. Read this file to the end, then the three Luau files.
2. Copy the three files of section 15 with `cp`.
3. Make the hand edits of section 15.
4. `Formulas`: the functions of section 14, with a suite "Addendum 01 formulas" against `VectorsAddendum01`. The `copyFill` row goes through `Copy.fill` like the rows of that group you already test.
5. The suite "Addendum 01 data" of section 15.
6. Fix the count asserts that now fail by design, and nothing else.
7. In PROGRESS: the three things of section 2, point 3.
8. Commit and `git push`, then bring the changed scripts into Studio the way this build does it.
9. Run the gate "Now" of section 19. Fix, commit and push again until every line has its evidence.
10. For each phase that is already `done`: its steps and its gate lines of this file, in phase order (section 2, point 2). Then set the status back as `CLAUDE.md` says and remove the two lines under "Current step".

### Phase 7 · The main island

- A7.1 With the Harbor Docks step: Bay Fire Station, by section 12. Its `ServicePoint` and `DoorPoint`.
- A7.2 With each landmark named in `World.Callouts.FirePoints`: its fire point. With Bay Patrol HQ: the Time Out bench. The four Sneak points on the Loop, in their own small generator step or with the Loop's props, added to `BuildAll`.
- A7.3 Shot W36. Build the minimap and the Map screen so that they can show a marker with any glyph of `Theme.Glyphs` and a ring of a given radius in studs: calls need both in Phase 11.
- A7.4 `BuildRoads` adds the tag `RoadDeck` to every drivable deck part. The roads of Phase 3 get it too: run their steps of `BuildAll` again.

### Phase 8 · Growth

- A8.1 While building home tiers 3 to 10: keep the fire clear rectangle around `World.PlotLayout.FireSpot` free in every tier and style, tiers 1 and 2 included.

### Phase 9 · The garage

- A9.1 The Fire Engine: its `VehicleLooks` rows, the `engine` body in the vehicle library builder, the siren and the flashing light bar. Find and verify the sound `siren_engine` now (`12-STUDIO-WORKFLOW.md` section 7); the other seven sounds wait for Phase 11.

### Phase 10 · Rivalry

- A10.1 Two things of this phase get a second user in Phase 11, so build them open now: the Bonker's rule for what it may hit takes a list of target kinds (carriers, and later raccoons, the rampaging guardian and Sneaks), and a resident's lock cycle can be held open and released by another service.

### Phase 11 · City life

Read first, added: this file, `Config/Callouts`.

- A11.1 With step 1, roles: eight roles. The Firefighter's tag, outfit, role car and mastery. Hydrant Hound with the role pets. The call chip on role cards.
- A11.2 After step 2, jobs: `CalloutService` with the dispatcher and the test bus commands of section 16. Then the three kinds, in this order: fire, Sneak, lost pet. Each with its `CalloutFx` part, its tracker lines, markers, toasts, notices, stats and pay.
- A11.3 The fire props, the flame, water, steam and smoke effects, the Firefighter's hose, the station bell and bay lights.
- A11.4 The Sneak's model and animation, the lock hold on a resident's gate, the Time Out bench sitters.
- A11.5 The Calls tab of the Jobs screen.
- A11.6 After step 3, races: record `Config/RaceLines` for every route whose roads exist (section 10). Then `RivalRenderer`, the place line on the race HUD, the result line.
- A11.7 With step 4, life: pedestrians with pets.
- A11.8 The other seven sounds of section 13, found and verified.

### Phase 12 · The far districts

- A12.1 Record the lines of the routes whose roads this phase built: `hill_climb`, `bridge_blitz` and any other. Where a route turns at the meeting of two road ends and the lane line has no deck under it (on `bridge_blitz`, the corner where `terminal_rd` meets `runway_link`), pave that corner with the roads' own deck and tag it `RoadDeck`. Pedestrians in Neon Arcade walk pets by section 11.

### Phase 13 · Sky and events

- A13.1 Calls and city events: no call starts during an event or its warning. Check it now that events exist. The Grand Prix shows each racer their own rivals.
- A13.2 The admin panel's City group gets the call actions.

### Phase 14 · The long game

- A14.1 The four new stats count at the moment their rows say. The two new quests draw and progress. The three new titles unlock.

### Phase 16 · Hardening

- A16.1 Security tests for `CalloutSpray` and for call pay. The three analytics events. The soak runs with one simulated holder of each call role answering calls.

### Phase 17 · The quality loop

- A17.1 The surfaces of section 17 are in the score table and are worked like every surface.

### Phase 18 · Gauntlet and handoff

- A18.1 The eleventh thumbnail. Section P of the gauntlet (section 20). The lines of section 22 in `kit/FOR-BRANDON.md`.

## 19. Gate

A line is passed by evidence in PROGRESS, like every gate line. Scores follow `13-QUALITY-BAR.md` section 12: 7 on every new surface, the rounds it allows, then carried.

### Now

- GA0.1 Right after the copy: `cksum` of each of the three copied files equals the `cksum` of its source.
- GA0.2 The suites "Addendum 01 data" and "Addendum 01 formulas" pass. Record their counts.
- GA0.3 Every suite passes: `TESTS passed=N failed=0`. The copy check of section 15 names the strings it read: record the count. List each count assert you changed, with its old and new number, or write that none needed a change. Each of the eight sound names of section 13 is in `Audio.SearchNeeded`.
- GA0.4 PROGRESS holds the section "Addenda in force", the note in the phase table, and under "Gate evidence" the steps and gate lines of this file for each phase section 18 names, with the Read first line.
- GA0.5 The scripts in Studio match disk, and a playtest boots with a clean console for one minute with the new Config loaded.

### Phase 7

- GA7.1 The tag audit of G7.1 also counts: one `FirePoint` for each row of `World.Callouts.FirePoints`, each with its `Id`, `Zone` and `Prop`, each inside its landmark's lot; four `SneakPoint`; one `TimeOutBench` with its seat points; the `ServicePoint` `fire_desk`; the landmark `fire_station` with its `LandmarkId`.
- GA7.2 A script checks every fire point: the fire clear rectangle holds no part that rises more than `PointProbe.FlatStuds` above the ground, it is not in a habitat, on a road deck or on a sidewalk, and `character_navigation` reaches it from the nearest street. Every Sneak point is a good spot by section 12. Record where each one stands.
- GA7.3 W36 at golden hour and at night, and the station's interior. 7 or more. `character_navigation` reaches the desk from the street. The Bean and the widest car you have drive from a bay across the apron onto Pier Road without a bump over `World.DeckSeamMaxStuds`.
- GA7.4 W33 matches `kit/addenda/01-world-map.jpg`.
- GA7.5 Through the client bus: the minimap and the Map screen each show a test marker with the glyphs `eye`, `flame` and `search`, and a test ring of `Callouts.Kinds.lost_pet.SearchRadiusStuds` whose drawn radius matches the map's scale. One capture of each.
- GA7.6 `RoadDeck`: at 50 evenly spaced points along the middle of each travel lane of every road built so far, a ray straight down that can hit only parts tagged `RoadDeck` hits one. Record the misses by road: none.

### Phase 8

- GA8.1 For each of the ten home tiers, in every style: an overlap check of the fire clear rectangle around the plot's fire spot finds nothing but lawn. Record the table.

### Phase 9

- GA9.1 The contact sheet of G9.1 counts `Vehicles.TotalCount` cars and the Fire Engine is on it. The telemetry of G9.2 also runs for `fire_engine`: launch, top speed, brake, straight and rest pass.
- GA9.2 `siren_engine` has a verified id in `Audio.Tracks`. The siren sounds and the light bar flashes with the horn. The Fire Engine drives out of each bay of Bay Fire Station onto Pier Road and back in, clear of the door frame, without a bump over `World.DeckSeamMaxStuds`. A capture of the Fire Engine by day and at night, 7 or more.

### Phase 10

- GA10.1 Name the function that decides what the Bonker may hit and the function that holds a resident's gate open, with their files. A unit test: a held gate stays open past `ResidentLockOpenSeconds` and goes back to its cycle when released.

### Phase 11

Run each as a scripted scenario through the test bus, with the clock advanced where a timer is long. Record pass or fail and each measured number beside its Config key.

- GA11.1 **Fire, alone.** Forced at a city point and at a resident's plot. The Firefighter's client shows the tracker, the beacon and the marker. One flame, sprayed without the Fire Engine near, is out in `FlameSeconds` within 10 percent. With the Fire Engine within `EngineRangeStuds`, in `FlameSeconds / (1 + EngineSprayBonus)` within 10 percent. An unsprayed lit flame gains `RegrowPerSecond` after `RegrowDelaySeconds`. The last flame out ends the call. Paid equals `callPay` for the measured seconds and streak: record expected and paid. `fires_out` and `calls_done` each rise by one.
- GA11.2 **Fire, left alone.** It ends at `WindowSeconds`. Nobody is paid. A free Firefighter's streak falls to zero.
- GA11.3 **Fire, two Firefighters** (the test player and a simulated one). Both at or above `MinShare`: both paid in full. One below it: that one is not paid.
- GA11.4 **Nothing is changed.** Before and after each of GA11.1 to GA11.3, and after a cancelled call: the instance counts of `Workspace.World`, `Workspace.Plots` and the target home are equal, and `Workspace.Runtime.Calls` is empty.
- GA11.5 **The hose.** Refused with its reason for a player who is not a Firefighter, for a Firefighter out of range, for a Firefighter seated in a car, for a Firefighter in a job, and when no fire call runs. Spraying stops by itself when the player walks out of range and when the player sits in a car. With a lit flame in range the prompt shown is the hose's, also next to another interactable. A flame bounces a player and changes nothing else about them. A fire is never placed within `SpawnClearStuds` of a player or of a player's car: 100 seeded picks with the test player's car parked beside a fire point never pick that point.
- GA11.6 **Sneak, phases.** Forced. `approach` at `WalkSpeed`, `wait` at a locked gate until it opens, `grab` for `ChannelSeconds` with the alarm, `flee` at `CarrySpeed` with the pet and a carrier dot. Left alone it reaches its exit, the call is missed, and the pet is back on the stand after `ResidentPetRespawnSeconds`. Its start is the nearest point to the gate and its exit the nearest other point, on four plots that hold residents, one in each quarter of the Loop (the test player holds plot 1, so plots 2, 5, 8 and 11).
- GA11.7 **Sneak, caught.** A bonk in each of `approach`, `wait`, `grab` and `flee` catches it. From `flee` the pet is on its stand and safe for `ReturnedPetSafeSeconds`. Bay Patrol is paid `callPay`: expected and paid. Another role is paid `callHelperPay`: expected and paid. `sneaks_caught` and `pets_saved` rise for both, `calls_done` only for Bay Patrol. No bounty is paid. The call is done when the flop ends and `Workspace.Runtime.Calls` is empty then. `CallBench` holds the sitter for `TimeOutSeconds`, and a second client (or the client bus) draws it on the same seat. With one more Sneak than `BenchSeats`, the first one leaves.
- GA11.8 **Sneak, spooked.** A free Bay Patrol holder walking to within `SpookStuds` of a Sneak in `approach` or `wait` makes it bolt: from `approach` on to the gate and then to its exit, from `wait` to its exit. It never turns back and never enters the yard. A bot at Sprint level 0 on foot catches it before its exit in both cases, at plots 2, 5, 8 and 11: once starting `SpookStuds` from a Sneak waiting at the gate, once spooking a Sneak right after it left its start point. No cached path holds a jump waypoint. A player of another role does not spook it. With every Sneak point within `SpawnClearStuds` of a player (simulated players stand on them), no Sneak call starts.
- GA11.9 **The resident's gate** stays open while a Sneak is past it and goes back to its cycle after.
- GA11.10 **Lost pet.** Forced. Over 100 seeded picks the pet is inside the circle every time, and the spot obeys the four conditions of section 8. Its look is a main island pet for every resident of `Showcase.Residents`. The pet shows at `RevealStuds`. Picked up by its spot's challenge, carried, delivered within `DeliverStuds` of the gate: paid `callPay` plus `GemReward` gems, `lost_pets_found` and `calls_done` rise. Not picked up by `WindowSeconds`: missed. Carrier changes to a race: cancelled. A role change while carrying is refused with its reason. A Citizen's client shows no marker for it.
- GA11.11 **Never a player's plot.** With simulated players on six plots and residents on six: 200 seeded target picks for each kind through `pickCallTarget`. No pick names a player's plot. Record the counts by plot.
- GA11.12 **A resident who moves out** during each kind of call (a simulated player joins and takes that plot): the call ends as cancelled, nobody is paid, no streak changes, everything is removed.
- GA11.13 **The dispatcher**, 60 simulated minutes each, seeded, with the timeline recorded from `getCalls()`:
  - A gap is what the kind's countdown ran between the end of one call and the start of the next. A gap may be longer than its range by whole steps of `RetrySeconds` when a start condition did not hold: name the condition beside it in the timeline.
  - The test player takes each call role in turn, after `FirstCallDelaySeconds` and at a moment when no call of that kind runs, and stays free: the first call of that kind starts no later than the top of `OnDutyGapSeconds` after the role is taken, and every gap between two calls that both started while the role was held is inside `OnDutyGapSeconds`. Retries are added as the line above says.
  - The test player holds a call role and is in a job for five minutes: the kind's countdown does not move in that time, and no call of the kind starts. Going in and out of a job ten times with the clock held does not change what is left of it.
  - The test player is a Citizen, alone: the gaps of the kinds with `Ambient` are inside `AmbientGapSoloSeconds`, and no lost pet call starts.
  - A Citizen with `Game.MaxPlayers` in the server through simulated players, none of them in a call role: the fire kind's gaps are inside `AmbientGapFullSeconds`, and no Sneak call starts, because no resident is left.
  - Never two calls of one kind at once. None in the first `FirstCallDelaySeconds`. None for an unstaffed kind while a player has less than `AmbientHoldPlaytimeSeconds` of playtime.
  - Taking a role while its kind is unstaffed with more than the top of `OnDutyGapSeconds` left pulls the countdown to inside `OnDutyGapSeconds`. Leaving the role sets it to a roll of the ambient range.
- GA11.14 **Streak and speed.** Two calls in a row: the second is paid with one step of `StreakBonusEach`. A call finished at half of `ParSeconds` is paid half of `SpeedBonusMax`. A role change sets the streak to zero. A missed call sets it to zero for a holder of its kind, also for one who was in a job when it ended.
- GA11.15 **Roles.** Eight cards. G11.3 holds for the Firefighter too: the switch cooldown, the perk's number in GA11.1, the Fire Engine granted in the role and removed out of it, Hydrant Hound granted once at `MasteryGoal`. The call chip shows on three cards.
- GA11.16 **Rivals.**
  - The lines, in Edit, for every route whose roads are built: `Config/RaceLines` holds its line, and neighbours are at most `SampleStuds` apart. At every sample, three rays straight down from `ClearHeightStuds` above it, one at the sample and one to each side across the line at half the width of the widest body of `VehicleLooks.Bodies`, with `RespectCanCollide` on, that skip everything tagged `SpeedGate`, `RaceStart`, `RaceCheckpoint` or `SewerGrate`: the first thing each hits is a part tagged `RoadDeck`, and the middle one hits within `SurfaceToleranceStuds` of the sample's height. Each line starts at its route's start arch and runs in checkpoint order. Record samples and misses by route: no misses.
  - The race, by bot on every main island route, at a pace between two medals: the three rivals stand in one file ahead of the bot's car, each `GridAheadStuds` past the first sample, and none overlaps another or the bot's car; each crosses the finish within `FinishToleranceSeconds` of its medal time for the bot's car; none has `CanCollide`, `CanQuery` or `CanTouch`; the race HUD shows the place line and it changes when the bot passes a rival; the result line names the right rival; at its finish each stops and is gone `FadeSeconds` later; when the bot leaves a race midway the rivals are gone within one second; during the race the client finds three instances tagged `Rival` and the server finds none.
  - With `Rivals.Enabled` false there are none. A route with no line has none and the race still runs.
- GA11.17 **Pedestrians with pets.** At the highest and the lowest quality level the number with a pet equals `pedestriansWithPets(count)`. Every such pet is of an allowed rarity and of the district `ByZone` names. Pets rendered never pass `Budgets.PetsRenderedMax`.
- GA11.18 **Load.** With a fire, a Sneak and a lost pet all running: server heartbeat script time inside `Budgets.ServerScriptMsMax`, and the parts of each inside `Budgets.Calls`.
- GA11.19 **Captures**, each 7 or more: a fire call by day and at night with water on a flame and the Fire Engine's lights; the Sneak in each phase; the Time Out bench with a Sneak; a lost pet found and delivered; the tracker on a call at the three sizes in each phase line; the Roles screen and the Calls tab at the three sizes; the Firefighter outfit; Hydrant Hound; the rivals on the start line and in a corner; two pedestrians with pets.
- GA11.20 **What others see.** With the test player as a Citizen and each of a fire call and a Sneak call forced while its kind is unstaffed: the feed shows the kind's notice line once, the minimap and the Map screen show its marker, and no tracker shows. A lost pet call shows the Citizen nothing. Finished by a simulated holder, the feed shows the result line with that player's name. With a Firefighter in the server the fire's notice line is not written.
- GA11.21 **The station.** The desk `fire_desk` opens the Roles screen. When a fire call starts, `fire_bell` plays at the station and its bay lights flash for `BellSeconds`.
- GA11.22 **Sounds.** Each of the eight names of section 13 has a verified id in `Audio.Tracks`, and each plays where the table of section 13 says: a short log from the client bus of sound name and position for one call of each kind.

### Phase 12

- GA12.1 Both checks of GA11.16, the lines and the race, hold for `hill_climb`, `bridge_blitz` and every other route whose road this phase built. One capture of a rival on a bend of Redwood Road and one on the bridge: on the deck, in its lane. Pedestrians in Neon Arcade walk pets by the count rule of GA11.17.

### Phase 13

- GA13.1 With a city event forced: no call starts from its warning to its end, a call that was running goes on, and the kinds' timers start calls again after it. Record the timeline.
- GA13.2 The admin panel starts a call of each kind and ends the running calls. Both are refused for a non admin (G13.5).
- GA13.3 In a forced Grand Prix with the test player and two simulated racers: the test player's client shows its own three rivals, the places and prizes are those of the three racers alone, and the server holds no instance tagged `Rival`.

### Phase 14

- GA14.1 Each of the four new stats has its test (G14.6): it counts when its row says and not otherwise. `pets_saved` counts a caught Sneak.
- GA14.2 `d_calls` and `w_calls` are drawn, progress only from `calls_done`, and pay once. Each of the three new titles is held at its value and not before.

### Phase 16

- GA16.1 The security table gains: `CalloutSpray` refused by each check of section 16 and by its rate limit; call pay cannot be raised by anything a client sends. The three analytics events of section 16 are logged once each for a call that starts, one that is done and one that is missed: show the log.
- GA16.2 The soak of G16.3, with one simulated holder of each call role answering calls throughout: zero errors, heartbeat inside budget, and the count of `Workspace.Runtime.Calls` at minute 5 and minute 30 shows no leak.
- GA16.3 The copy audit and the color audit of G16.4 run over `Config/Callouts`, the new Text lines and every new part: zero findings.

### Phase 17

- GA17.1 The surfaces of section 17 are in the final score table of G17.1, under the same rule as every surface.

### Phase 18

- GA18.1 Section P of the gauntlet passes. The eleventh thumbnail is in `marketing/SHOTS.md`. `kit/FOR-BRANDON.md` holds the lines of section 22.

## 20. Gauntlet section P · Solo calls

Add to `15-QA-GAUNTLET.md` after section O. Same rules as every section.

| # | Must be true | Evidence |
|---|---|---|
| P1 | On a fresh server with one player, each call kind starts, can be finished alone and pays `callPay` | Expected and paid, three rows |
| P2 | Over 200 seeded target picks for each kind with players on six plots, no pick is a player's plot | Counts by plot |
| P3 | After a call that was done, one that was missed and one that was cancelled, of each kind: the counts of `Workspace.World`, `Workspace.Plots` and the target home equal those before, and `Workspace.Runtime.Calls` is empty. The one difference allowed: the pet a Sneak got away with, until it respawns | Counts |
| P4 | The dispatcher over 60 simulated minutes, as each call role and as a Citizen: gaps inside Config, never two of a kind, none in the first delay, none during a city event, and a countdown that stands still while the holder is in a job | Timelines |
| P5 | Fire: flame time with and without the Fire Engine near, regrow, the `MinShare` rule with two Firefighters | Measured |
| P6 | Sneak: each phase's speed and time, the spook, the bench's seats and time, the pet's return after an escape | Measured |
| P7 | Lost pet: the circle holds the pet in 100 seeded picks, the reveal, the delivery, the gem | Measured |
| P8 | Streak and speed bonus in live calls equal `VectorsAddendum01` | Two calls in a row |
| P9 | The Firefighter's rows of H5 and H6: tag, perk number, Fire Engine granted and removed, Hydrant Hound once | One row |
| P10 | Every route has its line in `Config/RaceLines` and every sample passes the three ray check of GA11.16. Rivals finish within `Races.Rivals.FinishToleranceSeconds` of their medal times on every route and exist on the racing client only | One row per route |
| P11 | The copy audit covers `Config/Callouts` and the new lines with zero findings | The audit count |
| P12 | With `Callouts.Enabled` false through `LiveConfig`: no call starts and a running call ends as cancelled | Timeline |
| P13 | Each call kind by day and at night, the tracker on a call at the three sizes, the Roles and Jobs screens at the three sizes | Shot names, verdicts, each 7 or more |

## 21. Supersedes

The newest addendum wins for the topic it names (`kit/00-README.md`). This one adds to or replaces:

| Kit file | Section | What |
|---|---|---|
| `00-README.md` | Vocabulary | Six words (section 3) |
| `03-GAME-DESIGN.md` | 11 | The Bonker also works on Sneaks. No bounty for a Sneak |
| `03-GAME-DESIGN.md` | 12 | A resident's gate holds open while a Sneak is past it. Residents react to calls |
| `03-GAME-DESIGN.md` | 16 | Eight roles. A role change is refused while carrying a lost pet |
| `03-GAME-DESIGN.md` | 17 | Calls are not jobs. `jobs_done` does not count them. A player in a job gets no calls |
| `03-GAME-DESIGN.md` | 18 | Rivals |
| `03-GAME-DESIGN.md` | 20 | Four stats, the new meaning of `pets_saved`, two quests, three titles |
| `04-WORLD.md` | 7, 8, 10, 11 | Bay Fire Station, fire points, Sneak points, the Time Out bench, pedestrians with pets, four tags, the `Calls` runtime folder |
| `05-ART-DIRECTION.md` | 10 to 14 | The `engine` body and its color rule, the Sneak, the outfit, the fire effects and props, eight sounds, the eleventh thumbnail |
| `07-ECONOMY.md` | 6, 10 | The call formulas and their reference results, the shape of `Config/Callouts` |
| `08-UI-UX.md` | 5, 6 | The tracker's order, eight role cards with the call chip, the Calls tab, call markers on the Map |
| `10-LIVE-OPS.md` | 4, 5, 9 | Admin actions, the ninth live key, three analytics events |
| `11-ARCHITECTURE.md` | 4 to 7, 9, 12 | `CalloutService`, `CalloutFx`, `RivalRenderer`, `Config/RaceLines` and its recorder, one remote, the world state `Calls` and `CallBench`, two entities, their budgets |
| `13-QUALITY-BAR.md` | 2, 3 | Surfaces, a checklist, shot W36 |
| `14-BUILD-ORDER.md` | Phases 7, 8, 9, 10, 11, 12, 13, 14, 16, 17, 18 | Steps and gate lines (sections 18 and 19) |
| `15-QA-GAUNTLET.md` | New section P, and item O4 | Section 20. O4 counts eleven thumbnail shots |
| `reference/world-map.jpg` | The file | `kit/addenda/01-world-map.jpg` |
| `06-CONTENT-TABLES.md` | Roles, vehicles, pets, stats, quests, titles | Stale for those tables. Config is the truth, as always |

No earlier addendum exists.

## 22. For Brandon

Add these to `kit/FOR-BRANDON.md` in Phase 18, checked against the finished game:

- Section 5, Violence: "A foam mallet bonk makes a player, a Sneak or a creature flop for a moment with stars. A Sneak is a cartoon NPC who then sits on a bench."
- Section 5, a new line, Fire: "Small cartoon fires on open ground (a grill, bins, crates, a snack cart). Nothing is damaged, no building burns, nobody is in danger or hurt. A flame bounces a player back with a puff."
- Section 1: listen to the eight new sounds once, with their ids, the way the first two were listed.
- Section 7 may name a call if it is among the five things most worth his eyes.
