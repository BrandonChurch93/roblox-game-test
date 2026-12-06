# 03 · Game design

Every rule of play. Numbers are named by their Config key and never repeated here except as examples marked "example". When this file names a key like `Balance.NestRespawnSeconds`, the value is in `src/replicated/Shared/Config/Balance.luau`.

Shorthand: `Module[id].Key` means the row with that id in that module, whatever the module's exact shape. `Eggs[id]` is `Eggs.ById[id]`; `Homes.Tiers[tier]` is the entry whose `Tier` is that number. The exact shape of every module is in `07-ECONOMY.md` section 10.

## 1. The loops

- **Core loop (2 to 5 minutes).** Go to a habitat, grab eggs past the guardian, bring them home, hatch them, place the pets, watch income rise.
- **Growth loop (10 to 60 minutes).** Spend cash on Sprint, upgrades, a better home and a faster car, which opens the next district with eggs worth about five times more.
- **Rivalry loop (any time).** Put your best pets on showcase stands for a bonus. Snatch from neighbors and residents. Lock your gate, chase carriers, bonk them. Race for Golden eggs and event eggs.
- **Collection loop (days).** Fill the Index, fuse finishes, catch auras, collect cars, master roles, climb the Bay Pass.
- **Prestige loop (weeks).** Rank up: give up cash and most pets for a permanent multiplier, more luck and access to the last districts and homes.

## 2. Player state in short

| Stat | Starts at | Grows by |
|---|---|---|
| Cash | `Balance.StartingCash` | pets, jobs, races, events, selling |
| Gems | `Balance.StartingGems` | quests, Index, medals, daily rewards, Bay Pass, the membership chest, releasing pets at Rank up. Never sold directly |
| Reach | district 1 | hatching your first egg from a further district |
| Sprint level | 0 | treadmills, getaways |
| Home tier | 1 | buying the next tier |
| Rank | 0 | ranking up |
| Unlocked districts | the four on the main island | owning a fast enough car (and Rank) for a Speed Gate |

## 3. Districts, habitats, nests

- Nine districts in a fixed order (`Config/Districts.Order`). Each has one habitat (`Config/World.Habitats`), one egg family and one guardian type.
- A habitat is a circle. Vehicles cannot enter it: a low wall, bollards or terrain mark the edge, and an invisible barrier in the Vehicles collision group enforces it. Players walk in.
- Each habitat has `Habitats[i].Nests` nest spots. A nest holds zero or one egg.
- An empty nest refills after `Balance.NestRespawnSeconds`. The egg it gets depends on the clock: a day egg by day, a night egg by night (`Districts[id].Eggs`).
- At dusk and at dawn every nest re-rolls to the matching kind with a soft sparkle. Eggs already carried or stored keep their kind.
- **Golden nest.** When `Events.GoldenNestAtDawn` is true, at each dawn one random nest in every habitat holds a Golden egg (`Districts[id].Eggs.Golden`) until someone takes it. Players who have unlocked that district get a notice and a map marker. The `nest_radar` upgrade gives its warning that many seconds before dawn.
- Golden eggs, Meteor eggs and crate eggs are **contested**: see section 6.

## 4. Guardians

A guardian is a big, funny creature. It can bonk players. It can never be hurt (except the event boss in section 21).

- Count per habitat: `Districts[id].GuardianCount`. Speed: `Districts[id].GuardianSpeed`.
- States:
  - **Idle.** Wanders slowly inside the habitat.
  - **Alert.** A player is inside the habitat. It turns to face the nearest player and shows an alert mark.
  - **Chase.** A player in the habitat is carrying an egg from this habitat. It runs at the nearest such player at its speed. With several guardians, each picks a different carrier where possible.
  - **Return.** Walks back to its post.
- Chase ends when the target leaves the habitat radius plus `Balance.GuardianLeashStuds`, or after `Balance.GuardianChaseSeconds`, or when the target has no eggs left.
- **Bonk.** If a guardian comes within `Balance.GuardianTouchStuds` of its target: the player flops for `Balance.GuardianBonkStunSeconds`, every egg they carry on foot returns to an empty nest (or is lost if none is empty), and they are immune for `Balance.GuardianBonkImmunitySeconds`. Eggs in a trunk are safe.
- **Lunge.** From district order `Balance.GuardianLungeFromDistrictOrder` up, a chasing guardian lunges every `Balance.GuardianLungeEverySeconds`: a ground flash for `GuardianLungeWindupSeconds`, then `GuardianLungeSeconds` at `GuardianLungeSpeedFactor` times its speed in a straight line. Sidestepping beats it.
- The server simulates guardians (position, state, target) at `Balance.GuardianTickHz`. Clients render and animate them. The server decides bonks.
- A player who leaves the habitat with at least one egg scores a **getaway**: Sprint XP equal to `Balance.GetawayXpSeconds` seconds of their current treadmill's rate, and the `getaways` stat.
- Sprint is what makes a district possible. `Districts[id].RecommendedSprintLevel` is shown on the district sign and in the map screen. It is advice, never a lock.

## 5. Grabbing, carrying, the trunk

- **Grab.** Stand within `Balance.NestGrabRangeStuds` of a nest that has an egg and hold the interact input for `Balance.NestGrabHoldSeconds`. The server checks range, capacity and that the nest still has the egg.
- **Carry capacity on foot.** `Balance.CarryCapacityBase`, or the `backpack` upgrade value once bought. Carried eggs show stacked in the player's arms and as icons on the HUD.
- **Carry speed.** Walk speed times `Balance.CarryEggSpeedFactor` while carrying any egg.
- **Trunk.** Your active car has `Vehicles[id].Trunk` egg slots. When you are on foot within `Balance.TrunkStashRangeStuds` of your own car, carried eggs move into the trunk automatically, with a small hop animation, until the trunk is full. The HUD shows trunk count.
- Trunk eggs travel with the active car. If you switch to a car with a smaller trunk, extra eggs are sold at the egg sell price and a toast says so.
- You may enter a car while carrying eggs, unless one of them is contested and still hot.
- **Delivery.** When you or your active car enter your own plot, carried and trunk eggs move to your egg inventory. If the inventory is full (`Balance.EggInventoryMax`), extra eggs are sold at the egg sell price.
- **Egg sell price.** `Balance.EggSellSecondsOfIncome` times the base income of the egg's district times your player multiplier. Eggs can also be sold by hand at the Egg Lab.

## 6. Contested eggs

Golden eggs, Meteor eggs and Egg Rush crate eggs are worth fighting over.

- When picked up, a contested egg is **hot** for `Balance.ContestedEggHotSeconds`. A hot carrier glows, shows on everyone's minimap, cannot enter a vehicle and cannot fast travel or go home.
- Any other player can bonk a hot carrier. The carrier flops for the bonk stun time and the egg drops on the ground. Anyone but the bonked player can pick it up at once; the bonked player after `Balance.DroppedEggBonkedLockSeconds`. A dropped egg that nobody takes for `Balance.DroppedEggReturnSeconds` returns to where it spawned (or despawns for crates and meteors).
- When the hot timer ends the egg is safe and behaves like any egg.
- A player carries at most one contested egg at a time.

## 7. Eggs at home, incubators, hatching

- **Egg inventory.** Counts per egg id, split into earned and bought with Robux, up to `Balance.EggInventoryMax` in total.
- **Incubators.** `Homes.Tiers[tier].Incubators`, plus `Balance.PassExtraIncubators` with the Extra Incubators pass, plus `Monetization.Subscription.ExtraIncubators` for members. They stand on the porch.
- With **Auto incubate** on (default), free incubators take eggs from the inventory, highest district first, contested and premium eggs before plain ones. The Eggs screen lets the player choose by hand, sell eggs, and see odds.
- **Hatch time.** `Eggs[id].HatchSeconds`, reduced by the `hatch_speed` upgrade percent, multiplied by `Balance.FastHatchFactor` with the Fast Hatch pass, and reduced by `Events.RainHatchSpeedBonus` while it rains. Reductions multiply. The timer is a start time and a duration, so it keeps running while the player is away or offline.
- A player's very first egg hatches instantly.
- **Reveal.** A finished egg waits as Ready. When the player is on their plot it reveals: with Auto hatch on (default) one after another, otherwise on tap. The reveal is described in `08-UI-UX.md`. Each roll happens on the server at reveal time:
  1. Compute total luck `L` (section 8) times `Eggs[id].LuckMultiplier`, and note the bought luck inside it.
  2. Roll the pet from the egg's odds adjusted by `L`.
  3. Roll the finish, then the size, each adjusted by `L` (`07-ECONOMY.md`).
  4. Create the pet record. Mark `Paid = "egg"` if this copy of the egg was bought with Robux (the inventory and the incubator remember that per egg), else `Paid = "luck"` if the bought luck in this roll was above zero, else `"none"`. The mark never changes afterward: a pet keeps its `Paid` when it is placed, stored, snatched or traded. `Pets[id].PaidSource` in Config is only a note for the catalog and never decides this mark.
  5. Add the pet id to the Index if new. If the egg's district is beyond the player's Reach and the egg is a district egg they grabbed or won themselves, raise Reach.
- **Placement.** A new pet goes to the first free interior slot, otherwise to storage. If storage is full the player must sell, release or swap before the next reveal. The cap is `Balance.PetStorageBase` plus bought storage.

## 8. Luck

- Luck comes in two groups. The formula is in `07-ECONOMY.md` section 4.
  - **Free luck**: Index milestones, and a live bonus if one is set (`10-LIVE-OPS.md` section 5). Nothing that can be bought adds to it.
  - **Bought luck**: Rank, the Lucky Charm upgrade, a Luck Potion, the Lucky Hatcher pass, a Luck Boost and a Lucky Hour. Each is bought with Robux, or with cash or gems, and paid items can add cash and gems. The platform treats every one of them as a paid change to odds, so the game does too. In Config they carry `IsPaidRandom` or `IsPaidRandomModifier` (Rank carries `Rank.LuckIsPaidRandomModifier`).
- Total luck is `1 + free luck + bought luck`.
- Luck multiplies the weight of every outcome of rarity order `Balance.LuckAppliesFromRarityOrder` (Rare) and above, then all weights are scaled to sum to 100 percent. Finish and size chances are multiplied by total luck and capped (`Finishes.VariantChanceCapPercent` in total for the non default outcomes).
- The exact algorithm and reference results are in `07-ECONOMY.md` and `data/test-vectors.json`.
- **The odds the player sees are always the live, luck adjusted odds**, for every egg, behind a button labeled "Details". This is a platform rule and a pillar.
- **Eggs bought with Robux and restricted players.** A restricted player cannot buy such an egg, but may hold one from before, and every player counts as restricted until `PolicyService` has answered. For a restricted player an egg bought with Robux waits: Auto incubate skips it, it cannot be put in an incubator by hand, and one that is already incubating keeps its timer but is not revealed. Its card on the Eggs screen shows a lock and says why. Nothing is lost: it hatches as soon as the player is no longer restricted.
- **Restricted players.** A player whom `PolicyService` flags as restricted from paid random items rolls with free luck only. Bought luck is always zero for them, whoever paid for it: their own Rank and Lucky Charm levels, a potion, a pass, another player's Lucky Hour. They cannot buy or use anything flagged `IsPaidRandom` or `IsPaidRandomModifier` and do not see it. They can still Rank up: they get everything a Rank gives except its luck, and the Rank screen does not show them a luck line. A Luck Potion they would receive as a reward is paid as `Rewards.PotionLuck.GemPrice` gems instead. Everything else in the game and in the Shop is the same for them (`09-MONETIZATION.md` section 4).

## 9. Pets

- A pet record: `Id`, `Finish`, `Size`, `Auras`, `Favorite`, `Bonded`, `Paid`, `Origin`, `HatchedAt`, `Slot`.
- **Income per second** of one pet:
  `base income of the effective district x rarity multiplier x finish multiplier x size multiplier x (1 + sum of aura bonuses) x (showcase bonus if on a stand)`.
  - Effective district: for district pets, the lower of the pet's district and the owner's Reach. For special pets (`Pets[id].Scales`), the owner's Reach.
  - So a pet never earns above what its owner has reached. A snatched or traded far district pet earns at the owner's Reach until they get there themselves. The UI says "Earns more once you reach {district}".
- **Player multiplier** on all income: `(1 + Rank x Balance.RankCashBonusPerRank) x (Double Cash pass) x (1 + VIP + friends + group + Index cash bonus) x boosts`, with boosts capped at `Balance.BoostMultiplierCap`.
- **Finishes.** Normal, Gold, Diamond, Rainbow (`Config/Finishes`). A hatch can roll a finish directly. **Fusing** `Finishes.FuseCount` pets with the same id, finish and size makes one of the next finish. Auras are lost in a fuse. Fusing is done in the Pets screen and plays a short merge animation.
  - The fused pet is a new record with `Origin = "fused"`. Its `Paid` is the strongest mark among the pets that went in: `"egg"` beats `"luck"`, which beats `"none"`. So fusing can never turn a paid pet into a free one.
  - Bonded pets and favorites cannot be fused.
- **Sizes.** Regular, Big, Huge. Only from hatching.
- **Auras.** Earned only on showcase stands, during a weather or a city event whose row names an aura (`Events.Weather[i].Aura`, `Events.CityEvents[i].Aura`; section 21). At most `Finishes.MaxAurasPerPet`. A new aura replaces the weakest when full.
- **Selling.** `Balance.PetSellSecondsOfIncome` times the pet's income times the player multiplier. Bonded pets cannot be sold.
- **Favorites.** The player marks favorites. Favorites survive Rank up (up to the limit) and cannot be sold or fused until unmarked.
- **Followers.** Up to `Balance.FollowerSlotsBase` owned pets follow the player around the city, plus `Balance.PassExtraFollowers` with the Entourage pass, plus `Monetization.Subscription.ExtraFollowers` for members. Followers are for show. A following pet can also sit in a slot and earn; what follows is its double. Followers hide while their owner drives.
- **Bonded** pets cannot be snatched, traded or sold. Pets with `Paid = "egg"` cannot be snatched. A pet with `Paid = "luck"` changes hands, by trade or by snatch, only between two players who are both allowed to trade paid items (section 11, section 22).

## 10. Homes

- Every player owns one plot on Sunset Loop for the session. Plots are assigned on join, lowest free index first. The player's home tier decides the building.
- A home has: a driveway and garage, a porch with incubators, a front yard with showcase stands, a front gate with the Gate Lock, a mailbox for daily rewards, and an interior with the pet lounge (interior slots), a living room and a trophy wall that shows Index progress. No bedrooms, no bathrooms.
- **Tiers.** `Config/Homes.Tiers`. Buying a tier needs cash and `MinRank`. The home swaps with a build animation. Pets move to the matching slots.
- **Garage.** `Homes.Tiers[tier].GarageSlots` is how many of the owner's cars the home shows parked: the active car on the driveway, the most recently driven others inside the garage. It is for show. It never limits how many cars a player owns or drives.
- **Slots.** Interior slots are inside and safe. Showcase stands are in the yard, visible from the street, earn `Balance.ShowcaseBonus` and can be snatched from. The player decides which pets go where in the Pets screen.
- **Styles and decor.** Exterior paint from a fixed palette is free. Decor themes (`Homes.DecorThemes`) swap the furniture and accent set, bought with gems. The extra exterior styles in `Homes.PremiumStyles` come with the Designer Homes pass, which also unlocks any decor theme whose `FreeWithPass` names it. There is no free placement building in v1.
- **Go Home.** A button returns the player to their plot. Cooldown `Balance.GoHomeCooldownSeconds`. Not allowed while carrying or hauling any egg, while a carrier, or during a job or race.
- **Welcome Back.** While offline, pets earn at `Balance.OfflineIncomeRate` of their rate for up to `Homes.Tiers[tier].OfflineHours`. Members earn at `Balance.MemberOfflineIncomeRate` for `Monetization.Subscription.OfflineHoursMultiplier` times the hours. On join a card shows what was earned.

## 11. Showcase, snatching, bonking

All rule values are in `Config/Showcase.Rules`.

- **Snatch.** Stand at a showcase stand that holds a snatchable pet and hold interact for `SnatchChannelSeconds` (shorter for Rascals, `RevengeChannelSeconds` on a revenge). Moving away, being bonked or the gate locking cancels it.
  - Not snatchable: Bonded pets, pets with `Paid = "egg"`, pets in their safe time, anything behind an active Gate Lock, pets of a player still inside new player protection (`NewPlayerProtectionMinutes` of total playtime), your own pets.
  - A pet with `Paid = "luck"` can be snatched only when `PolicyService` allows both its owner and the snatcher to trade paid items. A snatch moves a pet between players, so it follows the trading rule (`09-MONETIZATION.md` section 4). For anyone else the stand shows the same "cannot be snatched" lock as a Bonded pet. Residents and raccoons are not players and are not limited by this.
  - Bay Patrol cannot snatch.
- **Alarm.** The moment a snatch starts, the stand flashes, the plot alarm sounds, the owner gets a HUD alert with a direction arrow. If the pet's rarity is at least `SnatchAnnounceMinRarity`, the server feed announces it.
- **Carry.** The snatcher is now a carrier: the pet rides above their head, speed times `Balance.CarryPetSpeedFactor`, no vehicles, no fast travel, no Go Home. Rascal carriers show on everyone's minimap. Leaving the Sunset Loop zone drops the pet back home.
- **Score.** Reaching the carrier's own front gate makes the pet theirs: it moves to their storage with `Origin = "snatched"`. The Index updates. Reach does not change.
- **Bonk.** Every player has the Bonker, a foam mallet. It works only on carriers (pet or hot egg), raccoons and a rampaging guardian. It does nothing to anyone else, so it cannot be used to grief. Range, cooldown and stun: `BonkRangeStuds`, `BonkCooldownSeconds`, `BonkStunSeconds` (longer with the `bonker` upgrade).
  - Bonking a pet carrier sends the pet straight back to its stand, safe for `ReturnedPetSafeSeconds`.
  - If the bonker is not the owner, they earn a bounty: `RescueBountyIncomeSeconds` times that pet's income. Bay Patrol earns more (`Roles.ById.patrol.Perks.BountyBonus`).
- **Cooldown.** After any snatch attempt that started a carry, the snatcher waits `SnatchCooldownSeconds`.
- **Gate Lock.** The owner presses the gate button (on the gate, or on the HUD while on the plot). A laser fence protects all stands for `GateLockSeconds` (or the `gate_lock_time` upgrade value), then recharges for `GateLockCooldownSeconds` (or the `gate_lock_cooldown` value). The Gate Lockdown product adds a long lock.
- **Revenge.** For `RevengeMinutes` after losing a pet, the owner sees a marker on the snatcher's home and snatches there with the shorter channel.
- If the owner or the snatcher leaves the server mid carry, the pet returns home.

## 12. Residents (NPC neighbors)

Plots without a player are never empty.

- Each free plot is home to a resident from `Config/Showcase.Residents`, in list order by plot index. A resident has a home of the listed tier and showcase pets of the listed district order.
- When a player joins, the resident on the lowest free plot moves out (a moving van drives off) and the plot becomes the player's. When a player leaves, a resident moves back in.
- A resident's stands hold pets rolled from their district's day egg, capped at `ResidentMaxRarity`, always Normal finish.
- Their gate runs a visible cycle: open `ResidentLockOpenSeconds`, locked `ResidentLockClosedSeconds`.
- Players can snatch from residents under the same rules. The resident then chases the carrier at the guardian speed of the pet's district plus `ResidentChaseSpeedBonus` and bonks on touch. Residents never leave the Loop zone.
- A snatched resident pet respawns after `ResidentPetRespawnSeconds`. A player cannot snatch from the same resident again for `ResidentRevisitCooldownSeconds`.
- Residents never snatch from players. They wave, water plants, sit on the porch and react when you honk.
- Residents are clearly NPCs: a "Resident" tag under the name, a distinct look, no player like usernames.

## 13. Vehicles

- Everyone gets the starter car (`Vehicles.StarterVehicle`) free. Others are bought at Bayline Motors with cash, granted by roles while in that role, or come from passes, the membership and the Bay Pass (`Vehicles[id].Source`).
- **One active car.** The player picks it in the Garage screen or at the driveway. **Valet** spawns the active car beside the player on the nearest road, cooldown `Balance.ValetCooldownSeconds`. An empty car far from its owner for `Balance.VehicleAbandonSeconds` returns to the garage.
- **Stats.** `TopSpeed` (studs per second, shown as MPH one to one), `AccelSeconds` (zero to top), `Handling` (1 to 10), `NitroSeconds`, `Trunk`, `Seats`.
- **Nitro.** Hold to boost top speed by `Vehicles.NitroSpeedBonus` for up to `NitroSeconds`; recharges fully in `Vehicles.NitroRechargeSeconds`. Class D cars have none.
- **Feel targets** (measured, see `11-ARCHITECTURE.md`): reaches top speed in `AccelSeconds` within 10 percent; holds a line at top speed; never flips on flat ground; lands jumps upright; drifts a little when handbraking; stops from top speed within `Balance.VehicleBrakeSecondsMax`.
- **Ghosting.** A player's car does not collide with other players or their cars. It collides with the world. This removes ramming and road blocking.
- **Seats.** Friends may ride as passengers. Only the owner drives.
- **Recovery.** Upside down for `Balance.VehicleAutoFlipSeconds`: auto flip. In deep water or out of bounds: respawn on the nearest road. A Reset button does the same.
- **Speed Gates.** Each far district has a gate (`Config/World.Gates`) and a requirement (`Districts[id].MinCarSpeed`, `MinRank`). The first time a player owns a car with `TopSpeed` at or above the requirement and has the Rank, the district unlocks for good, with a celebration. At the gate, a locked player sees the barrier up and a sign with what they need and their best car's speed. The server keeps locked players out of the district zone by returning them to the gate.
- **Cloud Garden** is reached by the Sky Launch at the runway end: a guided launch along a rail lasting `Balance.SkyLaunchSeconds`, camera pulled back. The Cloud Slide is the way back: the same guided ride in reverse, ending on the runway at `World.SkyReturn`, west of the cloud gate, never in the cradle. The Cloud Garden zone is in the sky, so its lock is the cradle itself: the server launches only a player who has Cloud Garden unlocked. A locked player who enters the cradle, on foot or in a car, is set back in front of the cloud gate and sees its sign.
- **Customizing.** At the Tune Shop: paint color (free), finish, rims, underglow, horn, nitro trail (gems, `Config/VehicleCosmetics`). Saved per car.
- **Traffic and pedestrians** are ambient, client side, and cannot be driven or hurt. Traffic brakes for players. Honking makes pedestrians wave.

## 14. Sprint and the gym

- Sprint level sets walk speed: `Balance.WalkSpeedBase + Balance.WalkSpeedPerSprintLevel x level`, capped at `Sprint.MaxLevel`.
- **Treadmills** are at PowerHouse Gym. Stepping on one starts auto run. The player gains XP per second at the rate of the best treadmill tier they own (`Sprint.Treadmills`). Tiers are bought once with cash at the gym desk.
- XP to the next level: `Sprint.XpBase + Sprint.XpPerLevel x level`.
- Getaways also give XP (section 4). Sprint Shakes give levels.
- The gym has `Sprint.GymBays` treadmill bays so players train side by side. A progress ring shows over each runner.

## 15. Upgrades (Egg Lab)

`Config/Upgrades`. Each has levels with a value and a price. Bought with cash at the Egg Lab counter or from the Home screen.

- `backpack`: eggs carried on foot.
- `hatch_speed`: hatch time reduction.
- `lucky_charm`: luck.
- `nest_radar`: early warning for Golden nests, and nest markers on the minimap.
- `bonker`: longer bonk stun.
- `gate_lock_time`, `gate_lock_cooldown`: the Gate Lock.

## 16. Roles

`Config/Roles`. A role is an identity with a tag color, an outfit accent, a free role vehicle while in the role, one perk and one mastery goal.

- Switch at the Job Center board or in the Roles screen, cooldown `Roles.SwitchCooldownSeconds`. Not while a carrier, in a job or in a race.
- Citizen is the default. Courier, Cabbie and Rescuer boost one job each. Racer boosts nitro and race prizes. Bay Patrol earns bigger bounties and cannot snatch. Rascal snatches faster and is visible while carrying.
- **Perk math** (`Roles.ById[role].Perks`):
  - `DeliveryPayBonus`, `TaxiPayBonus`, `RescuePayBonus`: the `roleBonus` term of the job pay formula for that job.
  - `RacePayBonus`: race cash prizes (medals and the Grand Prix) times `1 + bonus`. Gems are unchanged.
  - `NitroRechargeBonus`: nitro recharge time divided by `1 + bonus`.
  - `SnatchSpeedBonus`: the snatch channel time divided by `1 + bonus`.
  - `BountyBonus`: the rescue bounty times `1 + bonus`.
  - `CanSnatch = false`: snatching is refused. `ShownOnMapWhenCarrying = true`: the carrier dot shows for everyone.
- **Mastery.** Each role counts one stat (`MasteryMetric`). Reaching `MasteryGoal` grants that role's Bonded pet, once.
- Roles show as a colored tag and icon above the player. No other player facing text.
- Role outfits are a hat and a vest or sash built from parts and welded on. They sit on top of the player's own avatar and never replace it.

## 17. Jobs

`Config/Jobs`. One job at a time. Start at the Job Center board, a job marker, or the Jobs screen. Quit any time.

- **Pay** for one completed task: `Balance.JobPayBaseIncomeSeconds x base income of your Reach district x job PayFactor x (1 + speed bonus + streak bonus + role bonus) x player multiplier`.
- **ZipDrop Delivery.** Take a parcel at the depot, a marker points to a random door among at least `MinDoorPoints` doors in districts you have unlocked, deliver it. Par time is `ParSecondsPer100Studs` per 100 studs of straight line distance. Beating par gives up to `SpeedBonusMax`, scaled by how much time is left. Each delivery in a row without quitting adds `StreakBonusEach` up to `StreakBonusMax`. The next parcel is offered at the door.
- **BayCab Fare.** Needs a car with at least `MinSeats` seats. Pick up a waiting NPC at one of `Stands` stands, drive to their stop. Same par, speed and streak rules. The passenger reacts to speed and bumps.
- **Paws Rescue.** `ActiveStrays` stray animals are loose in the city at spots chosen from at least `MinStraySpots`. Each has a small challenge: on a roof, up a tree, on a boat, behind a fence, or skittish (approach slowly or it runs). Pick it up and carry it to Paws Shelter. Pays cash and `GemReward`. Every `FreeEggEvery` rescues gives a free egg of your Reach district. Rescuers see strays on the minimap.
- **Bay Patrol Beat.** Bay Patrol only. Drive a loop of `Checkpoints` checkpoints around the city. Each checkpoint pays `PayFactor` of a task.
- Jobs feed quests, role mastery and the `jobs_done` stat.

## 18. Races

`Config/Races`.

- The routes are in `Races.Routes`. Each has a start gate in the world. Drive into it to start a time trial: a countdown of `Races.CountdownSeconds`, checkpoint rings, a finish.
- **Medals.** Time targets depend on the car: `length / (pace x the car's TopSpeed)` with `Races.MedalPace`. Nitro is allowed. Missing a checkpoint ends the run.
- First time rewards per medal (`Races.Rewards`): gems, and cash equal to `CashIncomeSeconds` of income. Best times are saved per route and feed leaderboards.
- Routes in locked districts show as locked.
- The Grand Prix event (section 21) runs one route for everyone at once.

## 19. Rank

`Config/Rank`.

- Rank up at City Hall's Rank desk or the Rank screen when you have the cash for the next cost.
- **You give up:** all cash, trunk eggs, the eggs in the inventory and in incubators that were not bought with Robux, and every pet that is not a favorite (up to your favorite limit), Bonded, or from a paid egg. Each released pet pays gems by rarity (`Rank.ReleaseGemsByRarity`). An egg bought with Robux is never taken: it stays in the inventory, or keeps incubating.
- **You keep:** everything in `Rank.Keeps`.
- **You gain:** one Rank: more cash multiplier, more luck (`Balance.RankLuckBonusPerRank`, which is bought luck: section 8), one more favorite slot, the Rank title (the title in `Config/Titles` whose unlock is that Rank), and access to anything gated by that Rank (`Districts[id].MinRank`, `Homes.Tiers[i].MinRank`).
- The screen shows exactly what will be kept and released before the player confirms, with a hold to confirm button.

## 20. Index, quests, Bay Pass, rewards

- **Index.** One page per district plus a Specials page. Undiscovered pets show as silhouettes with their rarity color. Milestones by number of district pets discovered: `Rewards.IndexMilestones`. Cash and luck bonuses from milestones are permanent and additive.
- **Quests.** `Quests.DailyCount` daily and `Quests.WeeklyCount` weekly quests, drawn from the pools without repeats, each with a difficulty tier chosen by the player's Reach through `Quests.TierByReach`. A quest with a `Requires` field is drawn only while that condition holds (`friend_in_server`: at least one friend is in the server at the draw). Daily reset at `DailyResetHourUtc`, weekly at that hour on `WeeklyResetWeekdayUtc`, which uses Lua's `wday` numbering (1 is Sunday, 2 is Monday). Rewards: gems and Bay Pass XP.
- **Bay Pass.** `Config/Season`. XP from quests and from playtime (`PlaytimeXpPer10Minutes`, up to `PlaytimeXpDailyCap` a day). A free track for everyone and a premium track. The tier a player stands on, and what the tier skip does and does not pay, are in `09-MONETIZATION.md` section 5. If `StartUtc` and `EndUtc` are zero the season has no end date and the UI shows no countdown. A countdown is shown only for a real end date.
- **Daily reward.** A ladder of days at the mailbox and in the menu (`Rewards.Daily`). Missing more than `DailyStreakGraceHours` restarts at day one. After the last day it loops; the pet on the last day is given once, then gems.
- **Playtime gifts.** Per session, at the minutes in `Rewards.Playtime`. A gift button shows the time to the next one.
- **Codes.** A text box in Settings redeems the codes in `Rewards.Codes`, once per account. This is the only text field in the game and nothing typed is shown to other players.
- **Group.** Players in the creator group (`Game.GroupId`, when set) get `Balance.GroupCashBonus` and the group pet.
- **Friends.** `Balance.FriendBonusEach` more cash for each friend in the same server, up to `Balance.FriendBonusMaxFriends`.
- **Stats.** Every lifetime counter is listed once in `Config/Stats.List` with the exact moment it counts. Quests, role mastery, titles, badges and leaderboards read those ids and nothing else. Add a counter there before using it.
- **Titles.** `Config/Titles.List`. A player shows one title on the nameplate, chosen in Settings from the titles they hold; the default is `Titles.DefaultTitle`. Each title has an `Unlock` rule:
  - `rank`: held when Rank is at least `Value`. `index_count`: district pets discovered at least `Value`. `sprint_max`: Sprint at `Sprint.MaxLevel`. `vehicles_owned`: cars bought with cash at least `Value`. `gold_all_routes`: a Gold medal on every route. `stat`: the named stat at least `Value`. `pass`: held while the pass is owned. These are worked out from current data and never stored.
  - `season_reward` and `membership_once` are granted once and stored.
- **Badges.** `Config/Badges.List`. Each has a `Trigger` with the same kinds plus `join`, `home_tier`, `reach`, `hatch_rarity` (a hatch of exactly that rarity), `own_finish` (by hatch or fuse) and `hatch_size`. When a trigger is met and `BadgeId` is not zero, award it once through `BadgeService`. While ids are zero nothing is awarded and nothing errors.
- **Leaderboards.** `Config/Stats.Leaderboards`: which value each board ranks. Racers has one board per route, ranked by best time.

Reward kinds used across these tables:

| Kind | Meaning |
|---|---|
| `cash_minutes` | That many minutes of the player's current income, with the floor in `07-ECONOMY.md` |
| `gems` | Gems |
| `potion_luck` | Luck potions (`Rewards.PotionLuck`), used from the menu. Also sold for gems at `GemPrice`. A restricted player gets `GemPrice` gems for each potion instead (section 8). No Robux purchase hands one out: on the Bay Pass it is paid only on a tier reached with XP, and VIP's second daily gift pays `GemPrice` gems in its place (`09-MONETIZATION.md` section 5) |
| `pet`, `pet_or_gems` | A Bonded pet; gems instead if already owned |
| `egg_best_district`, `gems_and_egg` | One day egg of the player's Reach district (plus gems) |
| `cash_bonus_percent`, `luck_bonus_percent` | Permanent Index bonuses |
| `title` | A nameplate title (`Config/Titles`) |
| `tokens` | Season tokens. Only the free track gives them, and only on a tier the player reached with XP: a tier added by the tier skip pays its tokens once the XP alone reaches it (`Season.EarnedOnlyKinds`, `09-MONETIZATION.md` section 5). No paid item gives them, so an egg bought with tokens is a free reward for everyone |
| `paint_finish`, `rims`, `underglow`, `horn`, `nitro_trail`, `decor_theme`, `vehicle` | Unlocks the named cosmetic or car |

## 21. Time, weather and city events

Details and tuning are in `10-LIVE-OPS.md`. The rules that touch play:

- A full day is `Events.DayLengthMinutes` of day and `Events.NightLengthMinutes` of night.
- **Weather** may roll every `WeatherRollMinutes`. During weather that has an aura, each showcased pet has `AuraChancePerMinute` to gain it, checked once a minute. Rain shortens hatch time and lowers tire grip. Fog hides nest markers.
- **City events** start every `CityEventEveryMinutes`, announced `CityEventWarningSeconds` ahead:
  - **Egg Rush.** The Stork Express airship crosses one district that at least one player has unlocked and drops `EggRushCrates` crates by parachute. Opening a crate takes a hold of `Balance.CrateOpenHoldSeconds` and gives a contested egg of that district: Golden with chance `Balance.GoldenEggCrateChance`, otherwise the day or night egg.
  - **Meteor Shower.** `MeteorEggs` Meteor eggs land across unlocked districts with a streak and a soft thud. Contested. Showcased pets can gain Stardust.
  - **Grand Prix.** A start grid opens on a random unlocked route. Players have `Events.Rewards.GrandPrixSignupSeconds` to drive in. Everyone starts together. Top three earn gems; every finisher earns cash.
  - **Raccoon Raid.** Raccoons climb out of the sewer grates around the Loop, one per home with a showcased pet, up to `Events.Rewards.RaccoonMax`. Each sneaks to a stand, takes `RaccoonChannelSeconds` to grab a snatchable pet, then runs for the nearest grate at `RaccoonCarrySpeed`. Bonk it and the pet goes home; the bonker earns cash and a gem. If it escapes with a player's pet, the pet waits at the Raccoon Hideout under the pier: the owner or any Bay Patrol frees it with `RaccoonBonksToFreeStash` bonks on the stash, and it returns by itself after `RaccoonHoldMinutes` anyway. It earns nothing while held. Nothing is ever lost to raccoons.
  - **Guardian Rampage.** A giant version of a guardian stomps into Trading Plaza. Players bonk it together. It needs `RampageBonksNeededPerPlayer` bonks per player present. It swats, flopping players briefly. When it tires out it bows and leaves; everyone who landed a bonk gets `RampageBossTokens`, the top bonker gets a bonus. Boss Tokens buy Guardian Eggs at City Hall.

## 22. Trading

- Open from the player list, the Trade screen or a kiosk at Trading Plaza. A request needs the other player's accept.
- Both players need `Balance.TradeMinPlaytimeMinutes` of total playtime and trading enabled in Settings (everyone, friends only, off).
- Each side offers up to `Balance.TradeMaxPetsPerSide` pets. Only pets. No cash, gems, eggs or cars.
- Not tradeable: Bonded pets, favorites, pets in a slot (move them to storage first).
- If any offered pet has `Paid` other than `"none"`, both players must be allowed to trade paid items by `PolicyService`. Otherwise that pet cannot be added and the reason is shown.
- Flow: both add pets, both press Ready, any change clears both Ready states, when both are Ready a `Balance.TradeCountdownSeconds` countdown runs, either can cancel, then the server swaps atomically and saves both profiles.
- Every completed trade is logged in both players' data (the last `Balance.TradeLogMax`) and can be reviewed.
- Nothing may ever be wagered on chance. There is no coin flip, no gamble, no "double or nothing".

## 23. Onboarding

A soft guide, never a lock. One marker in the world, one line of text at the bottom, a three step checklist. Skippable in Settings. Each step logs an onboarding funnel event.

| Step | Marker and line | Done when |
|---|---|---|
| 1 | Lily Pond nest: "Grab an egg from the pond." | First egg grabbed |
| 2 | Your gate: "Mama Goose is chasing you. Run home." | Egg delivered |
| 3 | Incubator: "Your egg is hatching." | First pet revealed and placed (instant) |
| 4 | Lily Pond: "Grab {n} more eggs." (`Balance.TutorialExtraEggs`) | Eggs delivered |
| 5 | Driveway: "Your first car is ready. Hop in." | Seated in the Bean |
| 6 | PowerHouse Gym: "Train Sprint to outrun bigger guardians." | Sprint level `Balance.TutorialSprintLevel` |
| 7 | Tide Pools: "The beach has better eggs." | First Tide Egg delivered |
| 8 | Home sign: "Upgrade your home for more room." | Home tier 2 bought, or skipped after `Balance.TutorialHomeStepSkipSeconds` |

After step 8 the guide ends and the Quests button pulses once. From then on, an unobtrusive "Next goal" chip in the HUD always names the cheapest meaningful step (next treadmill, next car for a gate, next home).

## 24. Failure and edge rules

- **Disconnects.** Timers are timestamps. Eggs in hand are lost; trunk and inventory eggs are saved. A pet being carried returns home.
- **Full storage or inventory.** The game never destroys a pet silently. Eggs overflow by selling with a toast. Pet overflow blocks the next reveal with a clear prompt.
- **Data.** Session locked profiles. A profile that fails to load never gets default data saved over it; the player is kicked with a clear message and can rejoin.
- **Fairness.** Any exploit sized result (teleport, impossible speed, impossible grab rate) is rejected on the server and logged, never trusted.
- **Respawn.** Falling off the world or into deep water respawns the player on their plot, or at the last station in a far district.
- **AFK.** Standing on a treadmill is allowed. Nothing else rewards doing nothing: jobs, quests and events need input.

## 25. Content limits (keep the rating Mild or lower)

- Bonks flop players for a moment with stars. No health, no damage numbers, no blood, no knockouts that last.
- No guns or blades. The only tool is the foam Bonker.
- Words: snatch, carrier, bonk, rascal. Never rob, steal, thief, criminal, burglar, heist, arrest, jail.
- No bars, clubs, alcohol, casinos, slot machines or card tables anywhere in the world.
- No bedrooms or bathrooms. No romance, dating or marriage mechanics, emotes or props.
- No free drawing, painting or typing that others can see. No custom pet names, house signs or plates in v1.
- All chat is Roblox's own chat. The game adds emotes and icon reactions only.
