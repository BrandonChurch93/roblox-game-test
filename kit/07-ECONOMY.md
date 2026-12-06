# 07 · Economy

Formulas, the reference results they must match, and the pacing this economy was tuned for. Values live in Config. `kit/data/test-vectors.json` holds reference results computed from the same formulas; your unit tests must reproduce every one.

The formulas below use short names such as `Districts[order].BaseIncome`. Section 10 lists the exact shape of every Config module and what each field of the test vectors means.

## 1. Currencies

| Currency | Earned by | Spent on | Sold for Robux |
|---|---|---|---|
| Cash | Pets, jobs, races, events, selling eggs and pets, Welcome Back | Cars, homes, treadmills, upgrades, Rank | Yes, as cash packs sized in minutes of your own income |
| Gems | Quests, Index, medals, daily rewards, the Bay Pass, the membership chest, rescues, releasing pets at Rank up | Cosmetics, decor, luck potions | Not directly. Some paid items include gems: the premium track of the Bay Pass, the tier skip (the gem rewards on the tiers it adds), VIP's second daily gift and the membership chest |
| Festival Tokens | The free track of the Bay Pass, on tiers reached with XP | Festival Eggs | Never, and no paid item gives them. The tier skip adds tiers but never tokens (`09-MONETIZATION.md` section 5) |
| Boss Tokens | Guardian Rampage | Guardian Eggs | Never, and no paid item gives them |

Two consequences, both on purpose:

- Cash and gems can come from paid items, so anything they buy that changes odds (Rank, the Lucky Charm, a Luck Potion) counts as bought luck (section 4).
- Tokens can only be earned by playing, so an egg bought with tokens is a free reward for every player, restricted or not. Keep it that way: never add tokens to a paid item.

## 2. Number format

All cash and large counts use one formatter. Below 1,000 show the whole number. From 1,000 up, divide by the largest power of 1,000 that fits and show three significant digits, cut not rounded, trailing zeros removed, with the suffix: K, M, B, T, Qa, Qi, Sx, Sp, Oc, No, Dc.

- Below 10: two decimals at most. Below 100: one decimal at most. From 100: none.
- Cut, never round up: a player must never see more than they have.
- The exact steps, so every implementation agrees to the last digit:

```
SUFFIX = { [0] = "", "K", "M", "B", "T", "Qa", "Qi", "Sx", "Sp", "Oc", "No", "Dc" }
if n < 1000 then return tostring(math.floor(n)) end
exp = math.min(math.floor(math.log10(n) / 3), 11)
val = n / 1000 ^ exp
if val >= 1000 then exp = math.min(exp + 1, 11); val = n / 1000 ^ exp end
if val >= 100 then     shown = math.floor(val + 1e-9)                 -- no decimals
elseif val >= 10 then  shown = math.floor(val * 10 + 1e-9) / 10       -- at most one decimal
else                   shown = math.floor(val * 100 + 1e-9) / 100     -- at most two decimals
end
write shown without trailing zeros or a trailing dot, then the suffix
```

- The `1e-9` guards against a value like 123 arriving as 122.99999999999999 after the division.
- Past the last suffix the number of Dc is shown whole: 1.5e36 is "1500Dc".
- Nothing shown is ever negative. Both formatters start with `n = math.max(n, 0)`. Where a loss is shown, the code writes the minus sign and formats the size of the loss.
- Reference: `formatNumber` in the test vectors (for example 1234 is "1.23K", 999999 is "999K", 4e15 is "4Qa").
- **Rates.** A per second value below 1,000 is not floored to a whole number, or a new player with one pet on a stand would read "$1/s" while earning more. `formatRate(n)`: from 1,000 up it is `formatNumber(n)`. Below 1,000 it applies the same three steps to `n` itself (no decimals from 100, one from 10, two below 10; cut, not rounded; trailing zeros removed). Reference: `formatRate` (1.5 is "1.5", 12.345 is "12.3", 123.9 is "123").
- Cash is shown with a leading `$`. Wallet amounts and prices use `formatNumber`. Income and anything else per second uses `formatRate` and adds "/s".

## 3. Pet income

```
effectiveOrder = Scales and ownerReach or min(petDistrictOrder, ownerReach)
petIncome = Districts[effectiveOrder].BaseIncome
          * Rarities[rarity].IncomeMult
          * Finishes[finish].IncomeMult
          * Sizes[size].IncomeMult
          * (1 + sum of Auras[a].IncomeBonus)
          * (onShowcase and Balance.ShowcaseBonus or 1)
```

```
playerMult = (1 + Balance.RankCashBonusPerRank * rank)
           * (hasDoubleCash and Balance.CashPassMultiplier or 1)
           * (1 + (vip and Balance.VipCashBonus or 0)
                + Balance.FriendBonusEach * min(friendsInServer, Balance.FriendBonusMaxFriends)
                + (inGroup and Balance.GroupCashBonus or 0)
                + indexCashBonus)
           * min(product of active cash boosts, Balance.BoostMultiplierCap)
           * globalCashMultiplier
```

`globalCashMultiplier` is the live value of `Balance.GlobalCashMultiplier` (`10-LIVE-OPS.md` section 5). `indexCashBonus` is the sum of the `cash_bonus_percent` Index milestones the player has claimed, divided by 100.

`incomePerSecond = sum of petIncome over placed pets * playerMult`. The server adds income every `Balance.IncomeTickSeconds`. Stored and following pets that are not in a slot earn nothing. Pets held by raccoons earn nothing.

Reference: `petIncomePerSecond` and `playerMultiplier` in the test vectors.

## 4. Luck and odds

```
freeLuck   = index luck percent / 100
           + globalLuckBonus

boughtLuck = Balance.RankLuckBonusPerRank * rank
           + lucky_charm value / 100
           + (Lucky Hatcher pass and Balance.LuckyHatcherLuckBonus or 0)
           + (potion active and Rewards.PotionLuck.LuckBonus or 0)
           + (Luck Boost active and its Payload.LuckBonus or 0)
           + (Lucky Hour active and its Payload.LuckBonus or 0)
if the player is restricted then boughtLuck = 0 end

totalLuck     = 1 + freeLuck + boughtLuck
effectiveLuck = totalLuck * Eggs[id].LuckMultiplier
```

- `index luck percent` is the sum of the `luck_bonus_percent` Index milestones the player has claimed.
- `lucky_charm value` is `Upgrades.ById.lucky_charm.Values[level]`, zero at level 0.
- `globalLuckBonus` is the live value of `Balance.GlobalLuckBonus`. It is free luck: it applies to everyone and marks nothing as paid.
- Rank luck is bought luck because Rank is bought with cash and cash can be bought (section 1). `Rank.LuckIsPaidRandomModifier` is its flag.
- The Luck Boost and Lucky Hour bonuses are the `Payload.LuckBonus` of the products `luck_boost` and `lucky_hour`.
- **Restricted players** (`03-GAME-DESIGN.md` section 8) always have `boughtLuck = 0`, so their Rank adds no luck either.
- **The `Paid` mark.** A hatch from an egg that was not bought with Robux is marked `"luck"` when `boughtLuck` was above zero for that roll, and `"none"` otherwise.

**Pet roll.** For each entry in `Eggs[id].Odds`: `weight = Percent * (rarityOrder >= Balance.LuckAppliesFromRarityOrder and effectiveLuck or 1)`. Then `percent = weight / sum of weights * 100`. Roll one uniform number against the cumulative percents in list order.

A consequence to expect, not a bug: when every pet in an egg is at or above that rarity (Golden eggs and the three premium eggs), all weights grow by the same factor, so luck leaves the pet percents unchanged. Luck still raises that egg's finish and size chances. The Details panel says so for such eggs: "Every pet in this egg is Rare or better, so luck raises finish and size chances only." Build that line from the rarity name at `Balance.LuckAppliesFromRarityOrder`.

**Finish roll, then size roll.** `Finishes.Finishes` and `Finishes.Sizes` each run from the default outcome, first, to the rarest, last. For the non default outcomes, from the rarest to the most common (so from the end of the list toward the front): `p = min(HatchChancePercent * effectiveLuck, Finishes.VariantChanceCapPercent - alreadyAssigned)`. The default outcome takes the rest. Roll one uniform number, rarest first.

**What the player sees.** The Details panel of an egg lists every pet with its live percent, then the live finish and size chances, using the player's current `effectiveLuck`, updated whenever a luck source changes. Percents show up to four significant digits, and a line says "Chances are rounded." The server computes the table and the client only displays it.

Reference: `luckAdjustedOdds`, `finishChances`, `sizeChances`, `totalLuck` (which also gives `boughtLuck` for each case).

**Bay Pass position.** `earnedTier = min(Season.Tiers, floor(Xp / Season.XpPerTier))` and `tier = min(Season.Tiers, earnedTier + BoughtTiers)`. Every reward on a tier is paid at `tier`, except a reward whose kind is in `Season.EarnedOnlyKinds` (`tokens`, `potion_luck`), which is paid at `earnedTier` (`09-MONETIZATION.md` section 5). Reference: `seasonTier`.

## 5. Sprint

- `xpToNext(level) = Sprint.XpBase + Sprint.XpPerLevel * level`
- `totalXpToLevel(level)` is the sum of `xpToNext(n)` for n from 0 to `level - 1`.
- `walkSpeed(level) = Balance.WalkSpeedBase + Balance.WalkSpeedPerSprintLevel * level`
- On a treadmill: XP per second is the rate of the best owned tier.
- A getaway gives `Balance.GetawayXpSeconds * that rate` XP.
- `Districts[id].RecommendedSprintLevel` is the lowest level whose walk speed is at least `Districts[id].GuardianSpeed + Balance.SprintRecommendMargin`. The stored value and the computed value must agree; a test checks it.

Reference: `sprint`.

## 6. Jobs, races, rewards

```
jobPay = Balance.JobPayBaseIncomeSeconds * Districts[reach].BaseIncome * Jobs[job].PayFactor
       * (1 + speedBonus + streakBonus + roleBonus) * playerMult
```

- `speedBonus = SpeedBonusMax * clamp((par - time) / par, 0, 1)`. `streakBonus = min(StreakBonusEach * streak, StreakBonusMax)`.
- Race medal time: `Routes[i].LengthStuds / (MedalPace[medal] * car.TopSpeed)`.
- `cash_minutes` rewards and cash packs: `minutes * 60 * max(incomePerSecond, Balance.CashMinutesFloorIncomeMult * Districts[reach].BaseIncome)`. The floor means a brand new player still gets something worth having.
- Welcome Back: `incomePerSecond * rate * min(secondsAway, offlineHours * 3600)` with the rate and hours from `03-GAME-DESIGN.md` section 10. The income used is the saved income at logout without timed boosts.
- Egg sell price: `Balance.EggSellSecondsOfIncome * Districts[eggDistrict].BaseIncome * playerMult`.
- Pet sell price: `Balance.PetSellSecondsOfIncome * petIncome * playerMult`.
- Rescue bounty: `Showcase.Rules.RescueBountyIncomeSeconds * petIncome * (1 + role BountyBonus)`.

Reference: `jobPay`, `raceParSeconds`, `cashMinutesValue`, `offlineEarnings`.

## 7. Sinks and sources by stage

| Stage | Main sources | Main sinks |
|---|---|---|
| Minutes 0 to 30 | Jobs, first pets | Treadmills, Sprint, home tiers 2 and 3, small cars, backpack |
| Hours 0.5 to 3 | Pets in districts 3 to 5, showcase bonus | Class B and A cars, home tiers 4 to 6, upgrades, first Rank |
| Hours 3 to 12 | Pets in districts 6 to 8, finishes and auras | Class S and X cars, home tiers 7 and 8, Ranks 2 to 6 |
| Beyond | District 9, Rainbow pets, high Ranks | The last cars and homes, Ranks 7 to 20, Lucky Charm top levels |

Cash packs scale with the buyer's own income, so they never let anyone skip more than the minutes on the label, at any stage.

## 8. Pacing targets and the reference simulation

`kit/tools/sim.py` simulates a free player with no passes who plays efficiently the whole time, never goes offline, and never benefits from luck, finishes, auras, friends or events. It is a floor for how fast progress can go by grinding and a guide for prices. Median of seven runs with the shipped Config:

| Milestone | Simulated time |
|---|---|
| District 2 (Boardwalk Beach) | 4.5 minutes |
| Home tier 2 | 10 minutes |
| District 3 (Harbor Docks) | 15 minutes |
| District 4 (Downtown) | 26 minutes |
| First Class B car and district 5 (Uptown Hills) | 41 to 44 minutes |
| Rank 1 | 53 minutes |
| District 6 (Neon Arcade) | 1.7 hours |
| District 7 (Skyport) | 3.3 hours |
| District 8 (Ember Isle, needs Rank 3) | 5.8 hours |
| Home tier 9 | 8.7 hours |
| District 9 (Cloud Garden, needs Rank 6) | 12.6 hours |
| Rank 7 | 16.5 hours |
| Home tier 10 | 19.4 hours |
| Ranks 8 to 20 | Tens of hours each, the long tail |

How to read it:

- A real player is slower at the game and faster through luck, Welcome Back earnings and boosts. Expect a typical player to take about twice the simulated active time, spread over days.
- The first two hours deliver something new every few minutes. That is on purpose: the first session decides whether a player returns.
- After that each district is a multi session goal, and Rank is the weekly goal.

Medal pace is one set of numbers for every route, so a straight route is easier than a twisting one, and a slow nimble car is the easy way to a Gold on a twisting route. That is accepted for v1. Record the best pace your bot reaches on each route under "Balance notes for Brandon".

Do not retune prices during the build. If a playtest shows a broken step (something unaffordable for far too long, or trivially cheap), log it under "Balance notes for Brandon" in PROGRESS with the measurement. Config changes to prices come only from an addendum.

## 9. Economy checks you must build

- A unit test that loads every Config module and asserts: every egg's odds sum to 100; every pet id referenced anywhere exists; every vehicle, title, cosmetic, role pet and reward id resolves; every stat id used by a quest, a role, a title, a badge or a leaderboard is in `Config/Stats`; every aura is named by exactly one weather or city event; every `Game.LiveKeys[i].From` path resolves.
- Prices rise along `Homes.Tiers`, `Sprint.Treadmills`, each upgrade's `Prices`, `Rank.Costs` and the cars of `Vehicles.CashOrder`. For the districts whose `MinCarSpeed` is above zero, taken in order, the cheapest cash car at or above that speed costs more than the one for the district before.
- A unit test for the theme, with the ratio function checked against `contrastRatio` and the blend function against `blend` in the vectors. Each of these meets its contrast minimum (`08-UI-UX.md` section 10):
  - every pair in `Theme.TextPairs`;
  - every rarity's `TextOn` on its `Color`;
  - every rarity's `NameOnDark` on `Ink` and on `Shade`;
  - every text color that `Theme.TextPairs` allows on `Shade`, measured against `Shade` at `Theme.TextStripTransparency` blended over `Paper`.
- A unit test for the ground: `Ground.heightAt(World, x, z)` is within `World.HeightCheckMathToleranceStuds` of the `Y` of every point in `World.HeightChecks` (`04-WORLD.md` section 4).
- A unit test for copy: in the fields listed in `08-UI-UX.md` section 2 (Copy from Config), no digit is typed, every `{placeholder}` has a `Fill` entry, every `Fill` entry is used, and every `From` path resolves to a number. Quest text holds `{n}` and no digit.
- A unit test per formula against the vectors (`Shared/Tests/Vectors.luau`, the same values as `test-vectors.json`).
- A hatch distribution test: 200,000 simulated rolls of one day egg at luck 1 and luck 3, drawn from `Random.new` with a fixed seed written in the test so every run is the same; each rarity's share must be within 4 standard errors of the computed percent. If it fails, the roll is wrong: do not change the seed to make it pass.
- A server side economy log: every cash and gem change goes through one function that records source or sink, amount and balance through `AnalyticsService:LogEconomyEvent`, so the live dashboard matches section 7.
- A debug overlay (Studio only) that shows income per second, player multiplier and its factors, total luck and its terms.

## 10. Config shapes and what the vectors mean

**Config modules.** Every module returns one table. The formulas use these shapes:

| Module | Shape |
|---|---|
| `Districts` | `Order` is the list of district ids, so `Order[n]` is the district of order n. `ById[id]` holds the row. `Districts[order].BaseIncome` in a formula means `ById[Order[order]].BaseIncome` |
| `Rarities` | `Order` is the list of rarity names from Common up. `ById[name]` holds `Order`, `IncomeMult`, `Color`, `TextOn`, `NameOnDark` |
| `Eggs` | `ById[eggId]`: `Name`, `District`, `Kind`, `HatchSeconds`, `LuckMultiplier`, `Paid`, `Odds` (a list of `{ Pet, Percent }`, rolled in list order). Hatch time lives only here |
| `Pets` | `ById[petId]`, `ByDistrict[districtId]` (a list of pet ids), the counts, and the lists of rig, ear, tail, extra and effect kinds. A pet has either a `District` (a district pet) or `Scales` (a special pet), never both. `PaidSource` says the pet normally comes from something bought; it is for the catalog only and never sets a pet record's `Paid` mark (`03-GAME-DESIGN.md` section 7) |
| `Finishes` | `Finishes`, `Sizes` and `Auras` are lists of rows with an `Id`. The first row of `Finishes` and of `Sizes` is the default outcome and the last is the rarest. Find a row by its `Id` |
| `Homes` | `Tiers` is a list; `Tiers[n]` is tier n |
| `Vehicles` | `ById[id]`, and the id lists `CashOrder`, `RoleOrder`, `PremiumOrder` |
| `Upgrades` | `Order`, `ById[id]` with `Values` and `Prices` by level. Level 0 is not bought and has no value. `IsPaidRandomModifier` marks the ones that change odds |
| `Sprint` | `Treadmills` is a list by tier |
| `Roles` | `Order`, `ById[id]` |
| `Jobs` | A table keyed by job id |
| `Races` | `Routes` (a list), `MedalPace`, `Rewards`, `CountdownSeconds` |
| `Rank` | `Costs[n]` is the cost of reaching Rank n. `LuckIsPaidRandomModifier` marks the luck a Rank gives as bought luck |
| `Events` | Flat keys, plus the lists `Weather` and `CityEvents` and the table `Rewards` |
| `Monetization` | `Passes` and `Products` are lists of rows with an `Id`; `Subscription`; `ProductLimits`; `FeaturedItem` |
| `Rewards`, `Quests`, `Season`, `Titles`, `Badges`, `Stats`, `Showcase` | Lists of rows as `06-CONTENT-TABLES.md` shows them |
| `Balance`, `Theme`, `Game`, `World`, `News`, `Audio`, `VehicleCosmetics` | Named keys |

In the formulas, `Districts[order]` takes a district order and `Districts[id]` takes an id. `Rarities[rarity]` is `Rarities.ById[rarity]`. `Finishes[finish]`, `Sizes[size]` and `Auras[a]` are the rows of those lists with that `Id`. `Routes[i]` and `MedalPace[medal]` are in `Races`. `Eggs[id]` is `Eggs.ById[id]`.

**Test vectors.** Numbers must match within 1e-6 relative error, strings exactly.

| Group | Inputs | Result |
|---|---|---|
| `luckAdjustedOdds` | `egg`, `luck` (total luck) | `effectiveLuck`, and `percents`: one `{ pet, percent }` per entry of the egg's `Odds`, in the same order |
| `finishChances`, `sizeChances` | `luck` (effective luck) | `percents` by `Id` |
| `petIncomePerSecond` | `pet`, `ownerReach` (a district order), `finish`, `size`, `auras` (ids), `showcase` | `income` |
| `playerMultiplier` | `args`: `rank`, `cash_pass` (Double Cash), `vip`, `friends` (friends in the server, before the cap), `group`, `index_bonus` (a fraction), `boosts` (the product of active cash boosts, before the cap), `global_cash`. A missing key means false, zero, or for `boosts` and `global_cash` one | `mult` |
| `sprint` | A level or a district id | `xpToNext`, `totalXpToLevel`, `walkSpeedAtLevel`, `recommendedLevelByDistrict` |
| `raceParSeconds` | `route`, `car`, `length` | Seconds for `Bronze`, `Silver`, `Gold` |
| `offlineEarnings` | `income`, `elapsedSeconds`, `homeTier`, `member` | `cash` |
| `cashMinutesValue` | `minutes`, `income`, `reach` | `cash` |
| `jobPay` | `job`, `reach`, `speedBonus`, `streakBonus`, `roleBonus`, `playerMult` | `cash` |
| `totalLuck` | `args`: `charm_percent` (the Lucky Charm value), `index_percent`, `rank`, `lucky_hatcher`, `potion`, `personal_boost` (a Luck Boost), `server_boost` (a Lucky Hour), `global_bonus`, `restricted`. A missing key means false or zero | `luck` (total luck) and `boughtLuck` |
| `seasonTier` | `xp`, `boughtTiers` | `earnedTier`, `tier`, and `earnedOnlyTiers`: the tiers whose `tokens` or `potion_luck` reward on the free track is paid |
| `formatNumber`, `formatRate` | `n` | `text` |
| `contrastRatio` | `text`, `on` (hex colors) | `ratio` |
| `blend` | `over` (the color of a fill), `under` (what lies behind it), `transparency` of the fill | `color`: each channel is `math.floor(over * (1 - transparency) + under * transparency + 0.5)`, written as two upper case hex digits |
| `copyFill` | `module`, `row`, `field`, `index`, `template` (`08-UI-UX.md` section 2). `module` names where the row lives: `Roles` (`ById[row]`), `Badges` (the row of `List` with that `Id`), `Events` (the row with that `Id` in `Weather`, or else in `CityEvents`), `Monetization.Passes` and `Monetization.Products` (the row with that `Id`), `Monetization.Subscription` (the table itself; `row` is then `subscription`) | `text` |
| `fillNumber` | `value` | `text` |
