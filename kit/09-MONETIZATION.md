# 09 · Monetization

Everything sold, where it appears, the platform rules it must obey, and how it is wired. The catalog is `Config/Monetization`; `06-CONTENT-TABLES.md` shows it as tables. Payments are **built but switched off** in v1: every surface, flow and grant exists and is tested with Studio test purchases, and nothing can be bought until Brandon creates the items and turns it on.

## 1. Stance

- Fair money is a pillar. Nothing sold is needed to finish the game. The car that opens Cloud Garden, every district pet, every home tier and every Rank are earned by playing.
- What is sold: **time** (cash packs, boosts, hatch skips), **comfort** (fast travel, more incubators, more followers), **style** (designer homes, exclusive cars and pets), **more chances** (paid eggs, luck), and **a monthly membership**.
- Purchases say exactly what they do. Their names and descriptions are in Config with placeholders filled from the values the game uses (`08-UI-UX.md` section 2, Copy from Config), so a description can never drift from what the item does.
- The platform's rules below are not optional. A game that breaks them can be taken down.

## 2. The catalog

| Group | Items | Config |
|---|---|---|
| Passes (one time, permanent) | VIP, Double Cash, Fast Hatch, Lucky Hatcher, Entourage, Fast Travel, Supercar Pack, Designer Homes, Extra Incubators | `Passes` |
| Cash packs | Five sizes, each worth a number of minutes of the buyer's own income | `Products` kind `cash_minutes` |
| Eggs | Royal Egg and Festival Egg in packs of 1, 3 and 10 | kind `egg` |
| Boosts | Lucky Hour (server), Luck Boost, Cash Boost, Party Cash (server) | kinds `server_luck`, `personal_luck`, `personal_cash`, `server_cash` |
| Skips and extras | Hatch Now (four sizes), Sprint Shake, Gate Lockdown, Showcase Stand, Pet Storage | their kinds |
| Starter Pack | Once per account | kind `starter_pack` |
| Bay Pass | Premium track, and a ten tier skip | kinds `season_premium`, `season_tiers` |
| Gifts | VIP, Double Cash, Fast Hatch, Entourage for another player | kind `gift_pass` |
| Membership | Key to the City, monthly | `Subscription` |
| Ad reward | Double Welcome Back, only if rewarded ads are enabled | kind `ad_reward` |

`ReferencePrice` values are planning numbers in Robux. Live prices are read from Roblox at runtime and may differ by region or discount.

## 3. Where things are offered

- **The Shop screen**, opened by the player. Tabs: Featured, Passes, Boosts, Eggs, Cash, Membership.
- **In context, as one quiet button** next to the thing it helps:
  - Eggs screen: Hatch Now on a running incubator; "More incubators" on the last incubator slot.
  - Pets screen: "More followers", "More storage", "Add a stand".
  - Garage and Dealership: Premium tab cars link to their pass.
  - Home screen: Designer styles link to the pass. Gate Lock tab: Gate Lockdown.
  - Map: stations show Fast Travel if not owned.
  - Wallet: the plus on cash opens the Cash tab.
  - Welcome Back: "Watch to double" when ads are enabled and available.
  - Player list: Gift.
- **Server boosts announce the buyer**: "{name} started a Lucky Hour." or "{name} started Party Cash." in the event strip, with a thank you reaction button for others. A restricted player gets nothing from a Lucky Hour, so that player is not shown its strip, its announcement, its button or its boost chip on the HUD.
- **Never**: on join, on being bonked, on losing a pet, as a full screen pop up, on a timer that restarts, or with a pulsing or shaking button.
- The Starter Pack: a card in Featured and a one time "New" tag on the Shop button after the tutorial ends. It stays available until bought. It has no countdown.

## 4. Platform rules to build in (verify each at build time against the live docs)

Sources: `kit/research/B-monetization-policy.md` and the official pages it cites. Record what you verified in PROGRESS.

**Paid random items.** A random result bought with Robux, or with a currency that Robux can add to, is a paid random item, and so is anything bought that way that changes odds. In this game that is exactly what Config flags:

| What | Flag in Config |
|---|---|
| Royal Egg and Festival Egg products, Luck Boost, Lucky Hour | `IsPaidRandom` on the product |
| The Lucky Hatcher pass | `IsPaidRandomModifier` on the pass |
| The Lucky Charm upgrade (bought with cash) | `IsPaidRandomModifier` on the upgrade |
| The luck a Rank gives (Rank is bought with cash) | `Rank.LuckIsPaidRandomModifier` |
| The Luck Potion (bought with gems, also given as a reward) | `IsPaidRandomModifier` on `Rewards.PotionLuck` |

Eggs grabbed from nests, won in events or bought with tokens are free random rewards: nothing paid can add tokens (`07-ECONOMY.md` section 1), and that includes the Bay Pass tier skip (section 5). Code never tests ids for these rules. It reads the flags.

- Before purchase, the player can open **Details** and see every outcome with its percent, summing to 100, plus finish and size chances. The button is labeled with the word Details, not only an icon.
- Displayed odds are always the live odds the next roll will use, with every active luck source in them.
- Everything that sells luck states its number where it is sold: the product and pass descriptions, the Lucky Charm row (the luck its next level adds), the potion (its bonus and minutes).
- Every outcome has value: every egg always hatches a pet.
- Call `PolicyService:GetPolicyInfoForPlayerAsync` for each player on join (retry on failure, and treat a player as restricted until it succeeds). If `ArePaidRandomItemsRestricted` is true for a player:
  - Hidden from them and refused by the server: every product with `IsPaidRandom`, every pass and upgrade with `IsPaidRandomModifier`, and buying a Luck Potion with gems.
  - Their rolls use free luck only (`07-ECONOMY.md` section 4). Bought luck is zero for them whoever paid: their Rank, Lucky Charm levels they own, a potion, a pass that was gifted or bought before, a Lucky Hour another player started.
  - They can still Rank up for everything else a Rank gives. The Rank screen leaves the luck line out for them.
  - A `potion_luck` reward pays `Rewards.PotionLuck.GemPrice` gems for each potion instead.
  - An egg bought with Robux that they still hold waits and is not revealed (`03-GAME-DESIGN.md` section 8). The reveal is the random roll, so it must not run for them.
  - Everything else stays on sale to them: cash packs, cash boosts, every other pass, the Bay Pass and its tier skip, the membership, gifts. None of it can reach their odds: for them cash and gems buy nothing that changes odds, and no purchase gives tokens.
- Restricted players keep a free path to every pet in the Index. Festival Eggs are earnable with Festival Tokens, Guardian Eggs with Boss Tokens. The Royal Egg pets are extra variety with scaling income, not required for anything.
- Rewarded ads never grant an egg or anything random. Nothing flagged above can be gifted.

**Trading and snatching paid items**:

- Every pet record carries `Paid`: `"egg"`, `"luck"` or `"none"` (`03-GAME-DESIGN.md` section 7).
- A pet with `Paid` other than `"none"` can be traded only if `IsPaidItemTradingAllowed` is true for both players.
- A snatch also moves a pet from one player to another. A pet with `Paid = "egg"` can never be snatched. A pet with `Paid = "luck"` can be snatched only if `IsPaidItemTradingAllowed` is true for both its owner and the snatcher (`03-GAME-DESIGN.md` section 11).
- Treat a player as not allowed until `PolicyService` has answered for them.
- Nothing can be wagered on chance.

**Subscriptions**:

- Offer the membership only if `IsEligibleToPurchaseSubscription` is true for the player.
- Check status on the server with `GetUserSubscriptionStatusAsync` on join and on `Players.UserSubscriptionStatusChanged`. Grant ongoing benefits only while subscribed. Items granted once (the Keymaster car, the Key Keeper pet, the title) stay if the membership ends.
- The same benefits on every platform. No message that sends players to another platform to buy.

**Purchases in general**:

- Developer products are granted only in the receipt callback, only after the grant is saved, and exactly once per purchase id (section 6).
- Show prices from `GetProductInfoAsync` or `GetDeveloperProductsAsync`. Never hard code a Robux price in UI.
- No false scarcity, no countdown that is not real or that restarts, no "always on sale", no pressure words. Buttons say the price or "View".
- If a pass can end (a free trial or a refund), ongoing benefits end with it. Verify the current pass ownership APIs at build time and use the one the docs name for permanent grants.
- Gifts: the Gift button lists the products with `Giftable = true` (the `gift_pass` kind). The giver buys the gift product; the server grants the pass named in its `Payload` to the chosen player in the server and records it in that player's data under `Purchases.GiftedPasses`. If the recipient already owns it, the gift cannot be started. Nothing random can be gifted.

**Ads** (off by default): rewarded video only for eligible players of 13 and over, only as an explicit choice with the reward stated, the reward is the fixed ad reward product, never random.

**Listing and content**: no giveaway or Robux words in the title or thumbnails; the content questionnaire answered so the rating is Mild or lower.

## 5. What each item does (grant rules)

- **VIP**: `Balance.VipCashBonus`, the nameplate crown and title, the Goldline car, VIP lounge access, a second daily gift.
- **Double Cash**: `Balance.CashPassMultiplier` on income and job pay.
- **Fast Hatch**: hatch time times `Balance.FastHatchFactor`.
- **Lucky Hatcher**: `Balance.LuckyHatcherLuckBonus` of bought luck (`07-ECONOMY.md` section 4).
- **Entourage**: `Balance.PassExtraFollowers` more followers.
- **Fast Travel**: travel between unlocked stations from the Map. Not while a carrier or with a hot egg.
- **Supercar Pack**: every car in `Config/Vehicles` whose `Grant` is `pass_supercars`. **VIP** grants the car whose `Grant` is `pass_vip` the same way.
- **Designer Homes**: the styles in `Homes.PremiumStyles` and every decor theme whose `FreeWithPass` is this pass.
- **Extra Incubators**: `Balance.PassExtraIncubators` more incubators.
- **Cash packs**: `minutes x 60 x max(incomePerSecond, floor)` (`07-ECONOMY.md` section 6), computed at grant time on the server. The card shows the cash the player would get right now.
- **Eggs**: add that many eggs to the inventory; if the inventory is full the purchase is refused before the prompt.
- **Lucky Hour, Party Cash**: a server wide timed effect from `Payload`. Buying again while active extends it. They are stored in server memory only.
- **Luck Boost, Cash Boost**: a personal timed effect that keeps counting down only while the player is in game.
- **Hatch Now**: finishes every incubating egg whose remaining time is within the product's `MaxSeconds` (zero means any). The Eggs screen offers the cheapest product that covers the longest remaining timer.
- **Sprint Shake**: `Payload` Sprint levels, capped at the max. Refused before the prompt if already at the cap.
- **Gate Lockdown**: locks the gate for `Payload` minutes.
- **Showcase Stand**, **Pet Storage**: permanent, up to `ProductLimits`.
- **Starter Pack**: the listed pet (Bonded), Sprint levels, a timed Cash Boost and a paint finish. Once per account (`ProductLimits`).
- **Bay Pass**: sets premium for the current season id and grants all premium rewards already reached.
- **The tier skip** (`season_tiers`) adds its `Payload` to `BoughtTiers` in the season record. The rules (`07-ECONOMY.md` section 4, vectors `seasonTier`):
  - `earnedTier` comes from XP alone. `tier` is `earnedTier + BoughtTiers`, capped at `Season.Tiers`. The track shows `tier`.
  - Every reward on both tracks is paid at `tier`, except the kinds in `Season.EarnedOnlyKinds`: `tokens` and `potion_luck`. A reward of those kinds is paid only when `earnedTier` reaches its tier. This keeps tokens earned and never bought: without it Robux would turn into tokens and then into a Festival Egg, a random item, for players who may not buy one. It also keeps the skip from selling luck that its description does not name.
  - XP keeps counting until `earnedTier` reaches `Season.Tiers`, even when `tier` is already there, so every waiting reward can still be earned.
  - On the track, a reward that is waiting shows "Earn {xp} more XP to collect", with `{xp}` filled by the code from the XP still missing.
  - The skip is offered only while `Season.Tiers - tier` is at least its `Payload`, and is refused before the prompt otherwise, so a skip always moves the player up by its full count when it is bought.
- **Key to the City**: the ongoing values in `Subscription` while subscribed, and the items in `Subscription.GrantsOnce` the first time, kept for good. The daily Key Chest (`Subscription.DailyChest`) is claimed at the mailbox or in the Rewards screen, once per UTC day.
- **VIP's second daily gift**: once per UTC day, after the normal daily reward is claimed, the same day's reward can be claimed a second time. When that reward is `potion_luck`, the second claim pays `Rewards.PotionLuck.GemPrice` gems for each potion instead, so the pass never hands out luck it does not name.

## 6. Wiring

- One server module, `MonetizationService`, owns everything: the catalog, ownership, prompts, receipts, policy flags, grants. Clients only ask to open a prompt by item id.
- **Switches**: `Monetization.Enabled` (master), each item's id (zero means not for sale), `RewardedAdsEnabled`, `RobloxPlusPromptEnabled`.
- **Receipts**: a single receipt callback set once on the server. Steps:
  1. Find the player and profile. If either is missing, answer not processed yet.
  2. If the purchase id is already in `Profile.LastSavedData.Purchases.ReceiptIds`, answer granted.
  3. If it is in the live data but not yet in the saved data, go to step 5.
  4. Apply the grant to the profile and add the purchase id (keep the last `Balance.ReceiptHistoryMax`).
  5. Call `Profile:Save()`. It returns nothing and does not wait. Then wait for `Profile.OnAfterSave` until `Profile.LastSavedData.Purchases.ReceiptIds` holds the id. If that has not happened after `Balance.ReceiptSaveWaitSeconds`, or the session ends first, answer not processed yet: Roblox calls again later and step 2 or 3 picks it up without granting twice.
  6. Only then answer granted.
  - These are the names in the vendored `Packages/ProfileStore.luau`; read its header before you write this. Verify at build time whether the newer receipt handler binding exists and prefer what the docs recommend.
- **Passes**: check ownership on join and on the purchase finished event; cache in the session; never write "owned" into saved data except for gifted passes.
- **Policy**: `PolicyFlags` per player in session state, sent to the client so UI can hide what must be hidden. The server enforces; the client only hides.
- **Analytics**: log every shop view, card tap, prompt open and grant as funnel steps, and every grant as an economy event.
- **Catalog sync check**: on server start in Studio, a self test lists items whose id is zero and items whose live price differs from `ReferencePrice` by more than 20 percent, for Brandon to review.

## 7. Testing without real money

- In Studio, purchase prompts are test purchases and cost nothing. Use them to exercise every flow once the ids exist.
- A failed save is tested without the data store: the receipt steps of section 6 take the profile as an argument, and the unit test passes a fake profile whose `Save` does nothing until the test fires its `OnAfterSave`, with `Balance.ReceiptSaveWaitSeconds` replaced by a short wait passed in. Expected: the first call answers not processed yet and the grant is in the live data; a second call for the same purchase id, after the test fires `OnAfterSave` with the id in `LastSavedData`, answers granted; the item was granted exactly once.
- Until ids exist, `MonetizationService` exposes Studio only test hooks through the test bus (`11-ARCHITECTURE.md` section 13): `grantPass(id)`, `simulateReceipt(productId, purchaseId)`, `setPolicy(flags)`, `setSubscribed(bool)`, `printCatalog()`. The gauntlet uses these to prove every grant, the exactly once rule, the restricted player rules and the membership lapse.

## 8. What Brandon does later (write these into `kit/FOR-BRANDON.md` with click paths)

1. Publish the game and finish the content questionnaire.
2. Create every pass and developer product in `Config/Monetization` and the subscription in Creator Hub, with the names, descriptions and reference prices on the catalog sheet in `kit/FOR-BRANDON.md` (the test bus command `printCatalog` returns the rows with placeholders filled in, and the Builder writes them into that file). Paste each id into the Config module.
3. Decide the membership's price type (`Subscription.PriceKind`): local currency at the listed price, or Robux at `RobuxAlternative`.
4. Set the private server price (`PrivateServerReferencePrice`), create every badge in `Config/Badges` and paste their ids into that module.
5. Turn on `Monetization.Enabled`, run the catalog sync check, buy one item of each kind in Studio as a test.
6. Optional: enable rewarded ads and the Roblox Plus prompt once the game is eligible.

## 9. Other income Roblox pays (no build work beyond what is listed)

- A share of avatar item sales made through the Outfits screen at Thread.
- Daily engagement rewards for spenders who play at least ten minutes: one more reason the ten minute playtime gift exists.
- A bonus for new Roblox Plus subscribers if the prompt is enabled.
- Private server subscriptions.
