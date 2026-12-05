# B. Roblox monetization and policy facts (verified December 5, 2026)

## How this was verified

- WebFetch was blocked in this session (permission prompts timed out), so official pages were read another way:
  - **Creator Docs (create.roblox.com/docs):** read from Roblox's official source repo `github.com/Roblox/creator-docs`, latest commit `15274606` dated **Sat Dec 5 2026 10:08 UTC**. This is the markdown that create.roblox.com/docs renders. Each URL below gives the live docs path. The source date is the repo commit date unless noted.
  - **Help Center (en.help.roblox.com):** read through the public Zendesk API. Each finding gives the article's `edited_at` date.
  - **DevForum announcements:** read through Discourse's `.json` endpoint. Each finding gives the post creation date and its latest update.
  - **Newsroom (about.roblox.com / corp.roblox.com)** and **Community Standards (about.roblox.com/community-standards):** downloaded with curl on Dec 5 2026.
- Labels:
  - **MEASURED:** I read it in an official Roblox source.
  - **STATED:** a secondary source says it.
  - **UNKNOWN:** I could not verify it.
- Blocked URLs (WebFetch could not reach them; the content was read through the mirrors above instead): create.roblox.com/docs/production/monetization/subscriptions, .../paid-random-items, .../reference/engine/classes/PolicyService.

---

## 0. Platform changes since mid-2025 that reshape this project

1. **The audience is now split into three account tiers.** Roblox Kids covers ages 5-8 and allows Minimal or Mild content. Roblox Select covers ages 9-15 and allows content up to Moderate. Standard Roblox requires an age check showing 16+. Users who have not been age checked are placed by self-declared age: under 9 goes to Kids and 9+ goes to Select, both with chat off. **MEASURED.**
   - Sources: https://create.roblox.com/docs/production/publishing/kids-and-select (2026-12-05) and https://en.help.roblox.com/hc/en-us/articles/48163847200532 (edited 2026-11-10).
   - Announced Apr 2026 at https://about.roblox.com/newsroom/2026/04/introducing-roblox-kids-and-select-accounts. Global launch Jun 16 2026 at https://about.roblox.com/newsroom/2026/06/age-based-roblox-kids-and-select-accounts-now-globally-available.
2. **A new public game reaches only age-checked users 16+ at first.** Answering "No" to the first age-restricted-content question gives a "Content May Vary" rating, which means 16+ only. To reach anyone under 16, the creator must:
   - be verified: facial age estimation (FAE) if under 18, government ID if 18+
   - enable 2-Step Verification (2FA)
   - pay a one-time refundable 1,000 Robux publishing fee per game, or have held Roblox Plus or Premium for 2 consecutive months
   - complete the full questionnaire and receive a Minimal, Mild, or Moderate rating
   - pass the evaluation: "100 unique plays by highly engaged age-checked users within a 60-day window"
   - **MEASURED.** Sources: https://create.roblox.com/docs/production/publishing/publish-games-and-places (2026-12-05) and kids-and-select (2026-12-05).
3. **The evaluation thresholds have moved several times, so check the live Creator Hub numbers before launch.**
   - A DevForum update on Jul 16 2026 said 500 Highly Engaged Players are needed to enter, and 25 to stay eligible. Source: https://devforum.roblox.com/t/4685717 (created 2026-06-16, updated 2026-07-16).
   - The Dec 5 2026 docs say "100 unique plays by highly engaged age-checked users within a 60-day window."
   - The expedited review fee was 100,000 Robux at the June 2026 launch. The Dec 2026 docs say 50,000 Robux.
   - **MEASURED (both sources; they disagree).**
4. **Chat requires an age check, and players can only chat within nearby age bands.** Chat has required an age check worldwide since Jan 7 2026. The groups are under 9, 9-12, 13-15, 16-17, 18-20, and 21+. By default a user can chat with their own group and the groups directly above and below it. Trusted Connections (13+) can chat across groups. **MEASURED.**
   - Sources: https://about.roblox.com/newsroom/2026/01/roblox-age-checks-required-to-chat (Jan 2026) and https://corp.roblox.com/newsroom/2025/11/roblox-requires-age-checks-limits-minor-and-adult-chat (Nov 2025).

---

## 1. Monetization products

### Passes
1.1 **What a pass is.** A pass is a one-time Robux purchase. The icon must be 512x512 or smaller and is cropped to a circle. Ownership is checked with `MarketplaceService:UserOwnsGamePassAsync`, the purchase is prompted with `PromptGamePassPurchase`, and `PromptGamePassPurchaseFinished` fires when it completes. **MEASURED.** Source: https://create.roblox.com/docs/production/monetization/passes (2026-12-05).

1.2 **Free trials for passes (new).** These have been live since **Dec 2 2026** and are off by default for each pass.
- A trial lasts one session, and each player gets one trial per pass.
- During a trial, `UserOwnsGamePassAsync` returns true.
- For permanent grants (currency, saved data), confirm ownership with `GetPassOwnershipAsync().Owned`.
- Docs: "If you want players to trade an item, sell it as a developer product instead of granting it through a pass." Pass ownership can end at any time, for example on a refund or when a trial ends.
- **MEASURED.** Source: same page.

### Developer Products
1.3 **Price and receipts.** Price ranges from 1 to 1,000,000,000 Robux. Purchases are prompted with `PromptProductPurchase`. Grants **must** go through the `ProcessReceipt` callback, never through `PromptProductPurchaseFinished`. A product sold from the Store tab of the game page must be Listed and have a working ProcessReceipt. Roblox checks this continuously and hides flagged products from surfaces outside the game. **MEASURED.** Source: https://create.roblox.com/docs/production/monetization/developer-products (2026-12-05).

1.4 **How ProcessReceipt behaves:**
- Set the callback once, in a single server Script.
- Return `PurchaseGranted` only after the grant has been saved.
- `NotProcessedYet` is retried only on the player's next purchase or rejoin. There is no timer-based retry and no timeout.
- If no callback is set, receipts are auto-acknowledged and lost.
- The callback can run on two servers at once. A PurchaseGranted result can still fail to record, which leaves the purchase unresolved. Grants must therefore be idempotent, keyed on PurchaseId.
- **MEASURED.** Source: https://create.roblox.com/docs/reference/engine/classes/MarketplaceService (ProcessReceipt) (2026-12-05).

### Platform fee on passes and products
1.5 **The creator receives 70%** of the Robux price on passes, developer products, subscriptions, and paid access games. The Roblox Plus table shows "Non-subscriber 100 Robux → creator earnings 70 → effective revenue share 70%." Roblox pays for Plus discounts, so the creator's earnings per sale do not drop. **MEASURED.** Source: https://create.roblox.com/docs/production/monetization/roblox-plus (2026-12-05).

### Subscriptions inside experiences
1.6 **Eligibility, prices, and payout:**

| | Robux | Local currency |
|---|---|---|
| Who can sell | All creators | Account verified by ID or phone |
| Platforms | All | Web, App Store, Google Play |
| Countries | All | Not Argentina, China, Colombia, India, Indonesia, Japan, Russia, Taiwan, Türkiye, UAE, Ukraine, Vietnam |
| Price | Any amount, 49 Robux or more | $2.99, $4.99, $7.99, $9.99, or $14.99 |
| Regional pricing | Always on | Not available |
| Creator payout | 70% every month | 70% in month 1, then 100% from month 2 |

- "This revenue split is consistent across all platforms."
- Robux pricing launched Apr 1 2026. Source: https://devforum.roblox.com/t/4552995.
- **MEASURED.** Source: https://create.roblox.com/docs/production/monetization/subscriptions (2026-12-05).

1.7 **Cap, renewal, and edits:**
- Up to **50 subscriptions per game**, counting active and inactive.
- Subscriptions auto-renew monthly.
- Tiers cannot be mutually exclusive (no Bronze/Silver/Gold), and a user can own every subscription at once.
- A Robux price can change once every 60 days. Price increases need 30 days' notice, which Roblox sends.
- A local-currency price cannot change.
- A shortened game name must be confirmed on first activation and is permanent.
- Payout holds: local-currency earnings are held 30 days; Robux earnings about 5 days.
- Robux subscriptions cannot be refunded. If you delete a local-currency subscription, every current subscriber must be refunded.
- Subscriptions cannot be cross-sold and earn no affiliate fees.
- **MEASURED.** Source: same page.

1.8 **APIs:**
- Purchase prompts: `MarketplaceService:PromptSubscriptionPurchase(player, "EXP-…")` and the `PromptSubscriptionPurchaseFinished` event.
- Status: `MarketplaceService:GetUserSubscriptionStatusAsync(player, id)` returns `.IsSubscribed`. It must be called from the server. Pair it with the `Players.UserSubscriptionStatusChanged` event.
- Other functions: `GetSubscriptionProductInfoAsync`, `GetUserSubscriptionPaymentHistoryAsync`, `PromptCancelSubscription`.
- Webhooks fire on purchased, renewed, cancelled, and refunded.
- Eligibility check: `PolicyService` field `IsEligibleToPurchaseSubscription`.
- **MEASURED.** Sources: subscriptions page and PolicyService reference (2026-12-05).

1.9 **Subscription rules:**
- Benefits must be the same on every platform.
- No in-game messages telling users to buy on another platform.
- Do not revoke benefits behind the scenes.
- Do not require extra tasks after payment. Battle passes are allowed.
- Only offer subscriptions where they are supported.
- **MEASURED.** Source: same page.

1.10 **Minimum creator age for subscriptions.** UNKNOWN. The docs only require ID or phone verification for local-currency subscriptions.

### Roblox Plus (new platform subscription, launched Apr 30 2026)
1.11 **What Plus subscribers get:**
- 10% off eligible Robux purchases, rising to 20% from month 3. Roblox pays the discount, so creators still earn 70%.
- Free paid private servers.
- Free Robux transfers.

**What creators earn from Plus:**
- Up to 750 Robux per new subscriber brought in with `PromptRobloxSubscriptionPurchase`, paid as 250 Robux a month for 3 months with a 60-day hold.
- Up to 100 Robux per subscriber per month when that subscriber spends 60+ minutes in a paid private server they created in your game.
- 10% of in-game Robux transfers made with `PromptRobuxTransferAsync` (10-500 Robux each). This income can be cashed out through DevEx.

Hard-coded prices will show Plus users the wrong price. Use `GetProductInfoAsync` or `GetDeveloperProductsAsync` instead. **MEASURED.** Sources: roblox-plus page (2026-12-05) and https://devforum.roblox.com/t/4567894 (created 2026-04-10, updated 2026-11-12).

### Private servers
1.12 **Pricing rules:**
- Private servers can be free or charge a monthly Robux fee.
- Changing the price **cancels all active private-server subscriptions**.
- They cannot be combined with paid access.
- The game must be public.
- Under-13 users may be unable to join, depending on privacy and parental settings.
- In-game prompt: `MarketplaceService:PromptVIPServerPurchase(player)`.
- **MEASURED.** Source: https://create.roblox.com/docs/production/monetization/private-servers (2026-12-05).
- Minimum or maximum private-server price: **UNKNOWN**.

### Paid access
1.13 **Robux paid access:**
- Price is 25-1,000 Robux.
- About 7 days of escrow, and no refunds.
- Demo mode is available; check ownership with `PlayerOwnsAssetAsync`.
- The game must be public, with no private servers.

**Local-currency paid access:** creator share depends on the desktop price tier: $9.99 → 50%, $29.99 → 60%, $49.99 → 70%.

**MEASURED.** Sources: https://create.roblox.com/docs/production/monetization/paid-access-robux and .../paid-access-local-currency (2026-12-05).

### Ads
1.14 **Immersive ads (`AdGui`: image, video, portal):**
- Publisher requirements:
  - public game
  - owner aged 13+ and ID-verified, with 2FA (group owner, for group games)
  - an approved questionnaire
  - **2,000 unique visitors per month**
- Pay basis: per impression for image and video ads, per 15-second view for click-to-play video, and per teleport for portal ads.
- Earnings are paid on the 25th of the following month.
- Ineligible users see a fallback image. Check `PolicyService.AreAdsAllowed`.
- Resubmitting the questionnaire temporarily removes ad eligibility.
- **MEASURED.** Source: https://create.roblox.com/docs/production/monetization/immersive-ads (2026-12-05).

1.15 **Rewarded video:**
- APIs: `AdService:GetAdAvailabilityNowAsync(Enum.AdFormat.RewardedVideo)`, `AdService:CreateAdRewardFromDevProductId`, `AdService:ShowRewardedVideoAdAsync`, and `RegisterAdOpportunityAsync`.
- Game requirements:
  - public and unrestricted
  - **no free-form user creation, strong language, romance, or social hangouts with private spaces**
  - 2,000 or more monthly unique visitors
- Publisher requirements: 13+, ID-verified, 2FA.
- How the ad must be offered:
  - a clear opt-in action
  - a stated reward
  - the reward granted right after the ad ends
  - no ad used as a progress gate
- Reward rules: the reward must be a developer product, **not a randomized item**, and must not inflate the economy.
- There is also a mobile-only "Join with Reward" placement on the game details page.
- **MEASURED.** Source: https://create.roblox.com/docs/production/promotion/rewarded-video-ads (2026-12-05).

1.16 **Who sees rewarded video.** Ad integrations must "Only show rewarded video ads to users 13 and older." The Community Standards also say "Ads may not be personalized for users under the age of 18." **MEASURED.** Sources: https://create.roblox.com/docs/production/promotion/ad-integrations (2026-12-05) and https://about.roblox.com/community-standards (fetched 2026-12-05).
- Whether under-13 users see *immersive* ads: **UNKNOWN**. The docs defer to `AreAdsAllowed`.
- Typical rewarded-video payout (EPM): **UNKNOWN**. Roblox publishes only a per-game calculator, not a number.

### Selling avatar items in-game
1.17 **Commission:** in-game sales of Marketplace avatar items pay the **game owner a 40% affiliate commission**. The item creator gets 30% and the platform 30%. There is a 30-day escrow. Progressive revenue share applies only to sales made in the Marketplace itself.

**Setup:**
- The item creator adds the game's start Place ID to the item's Sale Location.
- The game owner enables the asset under Monetization → Avatar Items.

**APIs:**
- `MarketplaceService:PromptPurchase` (assets) and `PromptBundlePurchase`/`PromptBulkPurchase`.
- `AvatarEditorService` prompts such as `PromptSaveAvatar` and `PromptCreateOutfit`. The docs say purchases made in-game through the avatar inspect menu or AvatarEditorService also earn the owner a commission.

**MEASURED.** Sources: https://create.roblox.com/docs/marketplace/marketplace-fees-and-commissions, .../production/monetization/avatar-items, and .../production/monetization (2026-12-05).

### Creator Rewards (replaced Premium Payouts)
1.18 **Engagement-Based Payouts ended on Jul 24 2025** and were replaced by **Creator Rewards**. **MEASURED.** Source: https://create.roblox.com/docs/production/monetization/engagement-based-payouts (2026-12-05).

1.19 **Daily Engagement:**
- 5 Robux per day for each Active Spender who plays your game 10+ minutes, when it is one of the first three games they launch that day.
- An Active Spender has made $9.99 or more in Qualifying Purchases in the last 60 days and is not new or reactivated.

**Audience Expansion:**
- 35% revenue share on the first $100 of purchases, over 60 days, from new or reactivated users you bring in via a Share Link, a direct link, or a search for your game's exact name.
- The game must average 100+ DAU over that period.

Rewards are paid in Earned Robux with a 60-day hold. **MEASURED.** Source: https://create.roblox.com/docs/creator-rewards (2026-12-05).

### DevEx
1.20 **Rates:**
- Standard rate: **$0.0038 per Earned Robux**, which is $114 per 30,000. It was $0.0035 before Sep 5 2025, and older balances still cash out at that rate first.
- **U.S. 18+ rate: $0.0054.** Effective **Jun 8 2026**. It applies to developer products, passes, subscriptions, and private servers bought by U.S. users age-checked as 18+. Player characters must be R15 or custom for 100% of playtime; no R6.

**Requirements to cash out:**
- age 13+
- **30,000 Earned Robux** minimum
- verified email
- DevEx portal (Tipalti) account
- full compliance with the Terms of Use and Community Standards

**MEASURED.** Sources: https://create.roblox.com/docs/production/monetization/developer-exchange and .../18-plus-devex-rate (2026-12-05).

### Regional pricing, price optimization, and managed pricing
1.21 **Managed Pricing** combines regional pricing and price optimization under one opt-in. Path: Creator Hub → Monetization → Managed Pricing.
- New games and new items are enrolled by default.
- Subscriptions (Robux), private servers, and developer servers are regionalized automatically.
- Regional prices stay between 30% and 100% of the default price.
- Price optimization tests need about **60,000 transactions in the previous 30 days** and run at least every 90 days.
- Prices must be read dynamically with `GetProductInfo`/`GetDeveloperProductsAsync`.
- To enable regional pricing on developer products, you must first implement `MarketplaceService:GetUsersPriceLevelsAsync` to stop arbitrage in trades and gifts.

**MEASURED.** Sources: https://create.roblox.com/docs/production/monetization/managed-pricing, .../regional-pricing, and .../price-optimization (2026-12-05).

### Gifting
1.22 **Roblox has no documented native player-to-player gifting of passes or products.**
- Gifting is something games build themselves. The common approach is that the giver buys a developer product and the server grants the pass benefit to the recipient.
- The docs refer to "gift flows" twice:
  - check the recipient's `GetPassOwnershipAsync().Owned` (not `UserOwnsGamePassAsync`), because free trials make a player look like an owner
  - regulate gifts and trades between price regions with `GetUsersPriceLevelsAsync`
- **MEASURED** for the two doc references. **UNKNOWN** whether any official native gifting feature exists or any gift-specific policy beyond these.
- Sources: passes and regional-pricing pages (2026-12-05).

1.23 **Robux transfers** (Plus subscribers only) use a Roblox-controlled UI for 10-500 Robux. Parental approval is required under 18. **MEASURED.** Sources: https://create.roblox.com/docs/production/monetization/robux-transfers (2026-12-05) and DevForum 4567894.

---

## 2. Purchase and fairness policy

2.1 **What counts as a paid random item.** Any random outcome bought with Robux, or with currency bought with Robux, is a paid random item. **Hatching an egg for a pet** is listed by name. Luck boosts, pity systems, rate-up items, and combining rare eggs also count. A bundle or pack that contains a random item makes the **entire bundle** a paid random item. **MEASURED.** Sources: https://create.roblox.com/docs/production/monetization/paid-random-items (2026-12-05) and the Community Standards "Paid Random Items" section (fetched 2026-12-05).

2.2 **Odds disclosure:**
- List every outcome with numeric odds as percentages that sum to exactly 100%. Rounding is allowed with a disclaimer.
- The list must be visible **before purchase**. A pop-up is fine if it has a labeled "Info" or "Details" button; a bare (i) icon is not enough.
- If an outcome can only be obtained once, update each user's odds to reflect what remains.
- Paid odds modifiers must explain their numeric effect, and the displayed odds must update live while they are active.
- This also covers indirect purchases such as keys, tickets, and re-rolls.
- **Every outcome must give some benefit; no outcome may leave the buyer with nothing.**
- Free random rewards earned through gameplay need no odds disclosure.
- **MEASURED.** Same sources.

2.3 **PolicyService fields** (`PolicyService:GetPolicyInfoForPlayerAsync`):

| Field | Meaning |
|---|---|
| `ArePaidRandomItemsRestricted` | When true, the player cannot use paid random generators. |
| `IsPaidItemTradingAllowed` | When true, the player can trade items bought with Robux or Robux-bought currency. |
| `AllowedExternalLinkReferences` | "This is a legacy field. It always returns an empty array." |
| `IsSubjectToChinaPolicies` | When true, enforce the China compliance changes. |
| `AreAdsAllowed` | Whether the player can see immersive ads. |
| `IsContentSharingAllowed` | Whether the player can use UGC-sharing features. |
| `IsEligibleToPurchaseSubscription` | Whether the player can buy subscriptions. |
| `IsEligibleToPurchaseCommerceProduct` | Whether the player can buy commerce products. |
| `IsEndlessContentLoadAllowed` | Whether the player can use endless-scroll features. |
| `IsEndlessContentAutoplayAllowed` | Whether the player can use auto-playing media features. |
| `IsPhotoToAvatarAllowed` | Whether the player can use the Photo-to-Avatar API. |

**MEASURED.** Source: https://create.roblox.com/docs/reference/engine/classes/PolicyService (2026-12-05).

2.4 **When `ArePaidRandomItemsRestricted` is true**, apply one of these:
- give a free, earnable path to the item (for example, eggs granted at gameplay milestones)
- use a fixed, disclosed order of outcomes
- sell the specific outcome directly at an expected-value price
- remove or hide the item
- block the purchase with a message
- teleport the player away

When `IsPaidItemTradingAllowed` is false, the player must not be able to trade anything that came from a paid random item or any other paid item. Using PolicyService is **required**. **MEASURED.** Sources: paid-random-items page and https://create.roblox.com/docs/production/monetization (2026-12-05).

2.5 **Restricted countries and ages:**
- Belgium is the example given: "no paid random items for users in Belgium." **MEASURED.** Source: https://en.help.roblox.com/hc/en-us/articles/47965190783892 (edited 2026-04-29).
- **Brazil:** users under 18 cannot access paid random items, and must be age-checked 18+. Games that declare paid random items but say they do not use PolicyService **are no longer playable for users under 18 in Brazil**. **MEASURED.** Source: https://en.help.roblox.com/hc/en-us/articles/48706630819476 (edited 2026-12-03).
- The full country and age list is **UNKNOWN**. Roblox does not publish it, which is why the API exists.

2.6 **Simulated gambling is banned.**
- Community Standards: "we prohibit both simulated and actual gambling activities… No real money, Robux, or in-game items of value may be exchanged in connection with any gambling activities." Unplayable gambling imagery is allowed.
- The questionnaire describes playable gambling as "betting, wagering, or casino-style mechanics" and "interactive slot machines," which are prohibited.
- Games with **unplayable** gambling content (casino props) "are only available to players that are at least 13 years old."
- The gambling category "does not apply to paid random items." Spin wheels and lucky blocks bought with Robux therefore fall under the Paid Random Items rules, not the gambling ban.
- Wagering items of value on chance (bet pets on a coin flip) is prohibited.
- Whether a slot-machine *look* on a compliant random-item UI raises the rating: **UNKNOWN**.
- **MEASURED.** Sources: Community Standards (fetched 2026-12-05) and https://create.roblox.com/docs/production/promotion/content-ratings (2026-12-05).

2.7 **Pressure and misleading offers:**
- Discounts must be genuine and fair. An item that is "always on sale" does not count as a discount, and very short windows that pressure users are not fair.
- Do not claim false scarcity or a time limit that is not real.
- **Do not use a countdown timer that isn't accurate or restarts automatically for the same item.**
- Avoid "GET IT NOW," "LAST CHANCE," and "BUY BEFORE IT'S GONE" with minors. Use "View Item," "See Price," or "Open Shop" instead.
- Promotions must suit all audiences by default.
- **MEASURED.** Sources: https://create.roblox.com/docs/production/monetization (2026-12-05) and Help Center 47965190783892.

2.8 **Other economy rules in the Community Standards:**
- Do not remove paid functionality without proper notice.
- No off-platform sales of in-game items.
- No promo bundles unless contracted with Roblox.
- Donation and crowdfunding prompts are banned. Tip jars are OK if they are clear that nothing is given in return.
- No contests or games of chance with real-value prizes.

**MEASURED.** Source: Community Standards (fetched 2026-12-05).

2.9 **Refunds.** Robux purchases are not refundable to users ("there is not a way to get Robux back once you have made a purchase"). Roblox shows a purchase-confirmation pop-up. **MEASURED.** Source: https://en.help.roblox.com/hc/en-us/articles/203313290 (edited 2026-04-07).
- Local-currency subscription refunds are reversed from the creator's balance; for group games, any shortfall is taken from the group owner.
- A paid-access game that is reported broken can be quarantined, with escrow refunded to buyers.
- **MEASURED.** Sources: subscriptions and paid-access-robux pages (2026-12-05).

---

## 3. Content maturity and age rules (December 2026)

3.1 **What each label allows (Help Center):**

| Label | May contain |
|---|---|
| Minimal | Occasional mild violence, light unrealistic blood, occasional mild fear |
| Mild | Repeated mild violence, heavy unrealistic blood, mild crude humor, repeated mild fear |
| Moderate | Moderate violence, light realistic blood, moderate crude humor, **unplayable gambling content**, social hangouts without private spaces, free-form creation, moderate fear |
| Content May Vary | Any of the above. The full questionnaire was not completed. **16+ only.** |
| 16+ | Sensitive-issue themes, plus social hangouts and free-form creation |
| Restricted (18+, age-checked) | Strong violence, heavy realistic blood, romantic themes, alcohol, strong language, social hangouts with private spaces, extended AI interaction |

**MEASURED.** Source: https://en.help.roblox.com/hc/en-us/articles/8862768451604 (edited 2026-11-10).

3.2 **Which accounts see which labels:**
- Minimal and Mild → Kids and Select.
- Moderate → Select and 16+.
- Content May Vary → age-checked 16+.
- Restricted → age-verified 18+.

**IARC ratings are being added.** Ratings start showing to players in Jan 2027, beginning with Australia. A Kids/Select game without IARC ratings by **Jan 26 2027** may be pulled from the Australian Kids/Select catalog. **MEASURED.** Sources: content-ratings doc (2026-12-05) and Help Center 48163847200532.

3.3 **Violence questions.** The questionnaire asks:
- whether violence is against humans or non-humans
- whether the setting is fantastical or realistic ("contemporary cities" count as realistic)
- whether the style is animated or realistic
- how characters react (characters that "poof" when defeated count as unrealistic)
- frequency and camera distance (Roblox's default camera means "often and far away" plus "rarely and close up")
- whether violence is direct, inferred, or referenced

Roblox's own metadata example accepts "sheriff… robbers… Arrest… jail… guns-blazing shoot-out." The IARC question on "realistic descriptions of crimes (e.g., robbery, kidnapping) or techniques that can be used in criminal offenses" must be answered No, because that content is prohibited.

What I could **not** find: an exact label for cartoon cops-and-robbers, arrests, vehicle theft, or a bank/store robbery. The label comes out of the questionnaire, not from a published lookup table. **UNKNOWN** which label a given design gets; Moderate is likely for a realistic city with direct violence against human characters, but that is inference.

**MEASURED** for the questionnaire structure. Sources: content-ratings doc and publish-games-and-places metadata examples (2026-12-05).

3.4 **Alcohol, bars, nightclubs:**
- The Community Standards prohibit depicting alcohol and intoxicated behavior outside Restricted games.
- The questionnaire lists "Adult businesses and locations that provide or sell alcohol, such as bars or liquor stores" as content allowed only in games with the strictest age restriction.
- The Aug 2025 policy made games that primarily take place in "adult settings like night clubs, dance clubs, or bars" ID-verified 17+. That age-gated tier is now 18+.
- **Do not put bars, clubs, or liquor stores in an all-ages city.**
- **MEASURED.** Sources: Community Standards (fetched 2026-12-05), content-ratings doc (2026-12-05), and https://devforum.roblox.com/t/3882864 (2025-08-15).

3.5 **Romance.** Romantic or flirtatious content and dating mechanics are banned everywhere. Non-sexual romantic themes are allowed only in Restricted (18+) games. **MEASURED.** Sources: Community Standards; https://en.help.roblox.com/hc/en-us/articles/15869919570708 (edited 2026-10-12).

3.6 **Crude humor.** Burps, boogers, and fart sounds sit at a lower tier; whimsical poop and vomit higher; realistic urine or feces higher still. Labels: mild crude humor is allowed at Mild, moderate crude humor at Moderate. **MEASURED.** Source: content-ratings doc.

3.7 **The social hangout policy, exact text and timeline:**
- **Aug 15 2025** (DevForum "Strengthening Our Safety Policies and Tools" and the newsroom post "extending-roblox-policy-on-romantic-and-sexual-content"):
  - "making any Social Hangout that includes 'private spaces' (such as bedrooms or bathrooms) unavailable to any users under 17, and restricted to ID-verified 17+ users"
  - "Bathroom simulators and experiences that primarily take place in adult settings like night clubs, dance clubs, or bars will also only be available to users who are ID-verified 17+"
  - Newsroom wording: "experiences that primarily take place in these private spaces, and in settings intended for adults (such as bars and clubs), will also be restricted."
- **Aug 16 2025 FAQ:** "Are bathrooms/bedrooms banned outright? … No… Experiences that primarily take place in bedrooms or bathrooms, and Social Hangouts that include bedrooms or bathrooms, are now 17+."
- **Nov 6 2025:** Restricted access raised to 18+. Source: https://devforum.roblox.com/t/3905863.
- **May 19 2026:** all Social Hangouts, free-form creation, and sensitive issues raised from 13+ to **16+**. Source: DevForum 3882864, update of May 12 2026.
- **MEASURED.** Sources: https://devforum.roblox.com/t/3882864 (created 2025-08-15, updated 2026-05-13) and https://about.roblox.com/newsroom/2025/08/extending-roblox-policy-on-romantic-and-sexual-content.

3.8 **Definitions (current docs):**
- **Social hangout:** a game where "the primary theme or activity is to talk to or interact with other players using voice or text chat. This includes hangouts, vibe games, socializing spaces, and supportive places like sad rooms."
- "This question does **not** apply to games where the primary theme or activity is roleplay. To be considered a roleplay game, roleplay components must be central to the game, such as adopting a new role and using in-game items to play your role with."
- "If your title or description includes content referencing social hangouts, your game will be classified as a social hangout."
- **Private space:** an enclosed space designed for personal, secluded activity (sleeping, changing, bathing) **and** for one person or very few people (a bathroom stall, bedroom, or small tent).
- **MEASURED.** Source: content-ratings doc (2026-12-05).

3.9 **What a Brookhaven-style house role-play game must do to stay all-ages.** Based on the rules above:
- (a) Be a **roleplay game**, not a hangout. That means jobs, roles, and role items at the center, and no "hangout," "vibe," or "chill" wording in the title or description.
- (b) Avoid making the game "primarily take place" in bedrooms or bathrooms.
- (c) Rate Mild or Moderate through the full questionnaire.
- (d) Have no free-form drawing or painting.
- (e) Contain no bars, clubs, or alcohol.

Roblox's newsroom note: "Many experiences, such as dollhouses or simulations, include individual beds or bathroom assets, but the larger gameplay scenario and the overall design… may not inspire the kind of violative user behavior." Roblox also **recommends single-occupancy logic for private spaces** (toilets, beds), because "Roblox shuts down server instances when violations occur within these private spaces." Berry Avenue's open-source Private Space Claiming System is cited.

- **MEASURED** for the quoted guidance.
- **UNKNOWN:** whether the "primarily takes place in private spaces" rule from Aug 2025 is still enforced as written. The Dec 2026 docs now state only the social-hangout version.
- Sources: newsroom Aug 2025 and DevForum 3882864 (May 12 2026 update).

3.10 **Free-form user creation:**
- Covers freehand drawing, painting, writing, or spray paint on any surface; blank pixel canvases; and temporary drawings other players can see.
- Its presence makes the game **16+ only**, and the game also becomes ineligible for rewarded video.
- Not covered: assembling 3D assets (building a house, making an outfit) or anything Roblox moderates before publishing.
- **MEASURED.** Sources: content-ratings doc and Help Center 15869919570708.

3.11 **Custom text and signs:**
- Player-editable text that others see (signs, pet names, license plates, bulletin boards) is allowed only if it is:
  - (1) filtered with `TextService:FilterStringAsync` plus `GetNonChatStringForBroadcastAsync`
  - (2) rate-limited to **one submission per minute per player**
- Any player-to-player messaging that allows replies within 60 seconds must go through `TextChatService`. That covers phones, radios, DMs, and custom chat. Otherwise "Roblox might take your game down."
- Use `TextChatService:CanUserChatAsync`/`CanUsersChatAsync` to hide chat UI.
- **Preset phrases must go through Quick Words by May 2027.**
- **MEASURED.** Source: https://create.roblox.com/docs/chat/guidelines (2026-12-05).

3.12 **Chat age checks and what they mean for role-play games:**
- No age check means no chat at all.
- Under-9s need parental consent.
- Age-banded chat applies (see 0.4).
- Kids and Select users who have not been age checked have chat off.
- Roblox has added a Text Chat matchmaking signal so players who can chat with each other land in the same server, and `TextChatService:GetChatGroupsAsync()`/`VoiceChatService:GetVoiceGroupsAsync()` let a game group players by who can talk to whom.
- **Implication for role-play:** many players in one server cannot talk to each other. Role-play must work without typed chat (emotes, Quick Words, contextual actions).
- **MEASURED.** Sources: newsroom Jan 2026 and Nov 2025; https://devforum.roblox.com/t/4238626 (created 2026-01-09); https://en.help.roblox.com/hc/en-us/articles/43611824582292 (edited 2026-10-05).

3.13 **Rules on who can join servers together.** I found no rule that stops mixed ages from sharing a server. Each player's account tier decides which games they can enter. Chat is limited by age, and server grouping by chat ability is a matchmaking signal only. Private servers can be blocked for under-13s by their settings. **MEASURED** for these points. **UNKNOWN** whether any rule forces separate servers by age.

3.14 **Unrated games.** A game without content ratings is restricted for everyone except its developers and testers. Since Dec 17 2025, publishing or updating a public game requires the publisher to meet an eligibility check. That check is now folded into the age-check and verification rules in 0.2. **MEASURED.** Sources: content-ratings doc and https://devforum.roblox.com/t/4143953 (created 2025-12-11).

---

## 4. Publishing and discovery (2026)

4.1 **Requirements to go public:**
- **16+ audience:**
  - account in good standing and 2+ days old
  - age check (FAE or ID)
  - answer the age-restricted-content question
  - no fee
- **All ages (Kids and Select):** everything above, plus:
  - ID (18+) or FAE (under 18) verification
  - 2FA
  - 1,000 Robux refundable fee or 2 months of Plus/Premium
  - full questionnaire with a Minimal/Mild/Moderate result
  - the evaluation
- These requirements apply to **every release action**, including updates.
- At most 5 never-released games may be released per day.
- Expedited review: 50,000 Robux refundable, 48-hour review.
- **MEASURED.** Source: publish-games-and-places (2026-12-05).
- The docs disagree on the publishing-fee refund: "after 25 highly engaged players for 60 days" in one place, "90 days after eligibility" in another. MEASURED (conflicting).

4.2 **The Home "Recommended for You" algorithm:**
- It works in two stages, retrieval then ranking. **Ranking uses only users who arrived organically from Recommended for You.**
- **Most important signals:**
  - play-through rate
  - first-play bounce rate (sessions under 60 s, and 61-180 s; a negative signal)
  - play days per user
  - playtime per user, capped at 60 minutes per user per day
  - Each is measured at D1, D2-7, and D8-28.
- **Important signals:**
  - intentional co-play days (with friends, including private servers)
  - qualified play sessions
  - spend days per user
  - Robux spent per user
- All signals are per-user averages, so bigger games get no advantage from size.
- **A custom thumbnail is required to receive Home recommendation impressions.**
- Exposure is reduced for: titles that lead with giveaways or Robux, metadata that does not match the game, and "non-unique games" whose metadata or place files closely resemble existing games.
- **MEASURED.** Sources: https://create.roblox.com/docs/discovery and .../discovery-faq (2026-12-05).

4.3 **Benchmarks.** Roblox publishes **no fixed "good" numbers**. The analytics dashboard shows each game's similar-game 50th-90th percentile band. The docs' worked example is a Day 1 retention band of 12.11%-18.73%, labeled as an example only. Benchmarks do not affect ranking. **MEASURED.** Sources: https://create.roblox.com/docs/production/analytics/analytics-dashboard and discovery-faq (2026-12-05).

4.4 **Charts and Discover.** Charts are described only qualitatively. **UNKNOWN** which signals drive Charts.

4.5 **Thumbnails, icons, and titles:**
- **Thumbnails:** up to 10 images or videos, 16:9 at 1920x1080, under 3 MB. Videos (3 uploads a month) must show real gameplay: no fake mechanics, no artificially enhanced graphics, no real-world footage, and no ad claims such as "50% off" or "Free UGC!".
- **Icon:** square, at least 512x512.
- **Name:** no keyword spam or repeated words, at most one or two emojis, and avoid frequent renames.
- **Description:** summarize the game in the first line, and do not spam unrelated game names.
- Public-facing material must suit general audiences.
- **MEASURED.** Sources: https://create.roblox.com/docs/production/publishing/thumbnails, .../experience-icons, .../publish-games-and-places (2026-12-05), and Help Center 15869919570708.

4.6 **Group-owned games:**
- The Kids/Select verification and 2FA requirements, and ads eligibility, apply to the **group owner**.
- Publishing eligibility applies to whoever publishes.
- Subscription refunds that exceed the group balance are taken from the group owner.
- Group payouts are Earned Robux only if they are genuine payment for collaborative development.
- **MEASURED.** Sources: kids-and-select, immersive-ads, subscriptions, developer-exchange, and Community Standards (2026-12-05).

---

## 5. IP and clone risk

5.1 **Community Standards on copying.** They prohibit "Deceptive, sensational, duplicative, or otherwise misleading content or metadata - including content that is confusingly similar to that of other creators - used to drive discoverability, monetization, or engagement," and "Repeatedly uploading content identical or nearly identical to existing content." Roblox "may also proactively delete or archive assets if we suspect that the content may be infringing." Discovery deprioritizes non-unique games. **MEASURED.** Sources: https://about.roblox.com/community-standards (fetched 2026-12-05) and discovery doc.
- I found **no Roblox rule that names "Steal a…" titles** specifically. **UNKNOWN.** The "confusingly similar" and "non-unique" rules are the ones that apply.

5.2 **The Steal a Brainrot legal disputes:**
- Steal a Brainrot was released May 16 2025.
- In Sep 2025, Mementum Lab, which represents the creator "Noxa," sent a cease-and-desist over **Tung Tung Tung Sahur** and also sent notices to Roblox under the EU Digital Services Act. The developer temporarily removed the character.
- In Nov 2025, Spyder Games/DoBig restored the character and sued in N.D. California for a declaration that the AI-made characters are not protected.
- Mementum counterclaimed for **trademark** infringement and unfair competition. It holds a French trademark registered through the Madrid System and claims a Jan 2026 license deal with Epic for Fortnite.
- Mementum has also emailed Roblox developers asking them to remove unlicensed versions of its characters.
- **STATED.** Sources:
  - NPR, Aug 19 2026: https://www.npr.org/2026/08/19/nx-s1-5867638/artificial-intelligence-brainrot-memes-copyright-spyder-tung-tung-sahur
  - IPKat, Nov 2026: https://ipkitten.blogspot.com/2026/11/the-law-or-lore-of-infamous-generative.html
  - Plagiarism Today, Oct 7 2026: https://www.plagiarismtoday.com/2026/10/07/who-owns-this-brainrot-character/
  - allthings.how (undated): https://allthings.how/steal-a-brainrot-and-the-tong-tong-sahur-dispute-explained/

5.3 **Steal a Brainrot's owners also sue clones.** They have filed at least four suits against copies (as of Mar 2026), including a $1.8M-plus statutory damages claim against a clone website and a suit against a Fortnite copy. They claim copyright in the game's UI, artwork, layout, and overall look, but **not** in the brainrot characters themselves. Epic has removed brainrot-style copies from Fortnite. **STATED.** Sources:
- Bloomberg via The Star, Mar 25 2026: https://www.thestar.com.my/tech/tech-news/2026/03/25/robloxs-hit-game-steal-a-brainrot-battles-its-many-imitators
- PC Gamer (undated): https://www.pcgamer.com/games/a-brainrot-themed-roblox-game-is-taking-a-brainrot-themed-fortnite-game-to-court-for-being-a-copy/

5.4 **Using "brainrot" or meme names in a title:**
- The **word "brainrot"** on its own: no takedown or trademark claim found. **UNKNOWN.**
- **Named characters** (Tung Tung Tung Sahur, Ballerina Cappuccina, Tralalero, and others) are claimed by Mementum Lab under trademark, and that case is pending. **STATED.**
- A title shaped like "Steal a …" plus a matching look runs into Roblox's "confusingly similar" rule (**MEASURED**) and into active litigation by the Steal a Brainrot owners (**STATED**).

---

## Rules the game design must obey (checklist)

**Audience and publishing**
- [ ] Owner account: age-checked, ID-verified (18+) or FAE (under 18), 2FA on. For a group, all of these apply to the group owner.
- [ ] Complete the **full** Content Ratings Questionnaire. Target **Mild or Moderate** to reach Select (9-15). A Moderate rating excludes Kids (5-8).
- [ ] Budget the 1,000 Robux refundable fee, or hold Plus/Premium for 2 months, to reach under-16s.
- [ ] Plan a 16+ launch phase until the highly-engaged-player threshold is met, or pay for expedited review.
- [ ] Use a custom thumbnail. No giveaway or Robux claims in the title or thumbnails, no keyword spam, and video that shows real gameplay.
- [ ] Re-submit the questionnaire whenever an update changes any answer.

**City and home role-play content**
- [ ] Make it a **roleplay** game, with jobs and roles at the center. Never call it a "hangout," "vibe," or "chill" game in the title or description.
- [ ] Do not let gameplay primarily take place in bedrooms or bathrooms. Use **single-occupancy** logic on beds, toilets, showers, and changing areas.
- [ ] **No bars, nightclubs, liquor stores, or alcohol.**
- [ ] No romance or dating mechanics: no marriage, kissing, or "date" emotes.
- [ ] No free-form drawing, painting, or spray tools. Furniture and outfit building from 3D assets is fine.
- [ ] Signs, pet names, plates, and house names: filtered with `TextService`, at most one edit per minute per player, and no replies.
- [ ] Every player-to-player messaging feature (phones, radios, DMs) goes through `TextChatService`. Preset phrases move to Quick Words by May 2027.
- [ ] Design role-play so it works **without chat**: emotes, contextual prompts, Quick Words.
- [ ] Heists stay cartoon-style: characters that poof or get sent to jail, no blood, no realistic crime techniques. Use real-gun-looking weapons only as in-game items. No casino or slot props, which would push the game to 13+.

**Eggs, random pets, trading**
- [ ] Before any purchase, show odds for every outcome as percentages summing to 100%, behind a labeled "Details" button. Update the odds live for active luck boosts. Every outcome must have value.
- [ ] Check `ArePaidRandomItemsRestricted` per player. When it is true, offer a free earnable egg path or direct-purchase pets, or hide paid eggs.
- [ ] Check `IsPaidItemTradingAllowed`. When it is false, block trading of any pet or item that came from a paid egg or paid purchase.
- [ ] Treat paid bundles that include an egg as paid random items.
- [ ] No wagering of pets or currency on chance: no coin flips, no "double or nothing."
- [ ] Rewarded-video rewards must not be eggs or other random items.
- [ ] Track the paid or free origin of every pet so trade gating works.
- [ ] Use `GetUsersPriceLevelsAsync` to limit trades and gifts across price regions if Managed Pricing is on.

**Purchases**
- [ ] Grant developer products only in `ProcessReceipt`, idempotent per PurchaseId, and return PurchaseGranted only after saving.
- [ ] Read prices dynamically (`GetProductInfoAsync`/`GetDeveloperProductsAsync`), never hard-coded, so Plus discounts and Managed Pricing work.
- [ ] No fake timers, no false scarcity, no "always on sale," and no "BUY NOW" language.
- [ ] Sell anything tradeable as a developer product, not a pass.
- [ ] Gift flows check the recipient's `GetPassOwnershipAsync().Owned`.

**Monthly subscription**
- [ ] Check `IsEligibleToPurchaseSubscription`. Price in Robux (49 or more, all countries), or local currency at $2.99, $4.99, $7.99, $9.99, or $14.99.
- [ ] Check status server-side with `GetUserSubscriptionStatusAsync` and handle `UserSubscriptionStatusChanged`. Revoke benefits cleanly when a subscription lapses.
- [ ] Use distinct benefit sets (no Bronze/Silver/Gold tiers) and the same benefits on every platform. Do not point users to cheaper platforms.

**IP**
- [ ] No "Steal a…" title and no brainrot-named characters (Tung Tung Tung Sahur and others). Use an original title, art, and UI.
