# 02 · Research

Why this game, and what the market and the platform said when the kit was written (2026-12-05). The five full reports are in `kit/research/`. This file is the short version with the decisions each finding led to. Facts about the platform go stale: when a rule matters to code, verify it at build time.

## 1. The market in December 2026

- **Pets and eggs are at the top.** Steal An Egg, published July 25 2026, is ranked second on the platform, with an all time peak of about 14.3 million concurrent players and several hundred thousand playing at any time (https://www.rotrends.com/game/10563114921/Steal-An-Egg, https://rowatcher.com/games/10563114921). Its loop: take eggs from guarded nests, hatch pets, earn money from them, upgrade a base and a treadmill for speed, take eggs from other players (https://www.player.one/robloxs-steal-egg-beating-some-platforms-biggest-games-164086).
- **Adopt Me** stays near the top after nine years on a hatch, raise, fuse and trade loop, and passed one million concurrent players during its December 2026 event (`research/C-city-rp-teardown.md` section 3).
- **Brookhaven RP** is the most visited game on the platform and led the live charts early in 2026 on a free house, a free car and a role, with no currency at all (https://steelseries.com/en-sg/blog/most-popular-games-in-roblox, `research/C-city-rp-teardown.md` section 1).
- **Sandbox role play needs a crowd.** With three people in a thirty player server the product, which is other players, is missing. Livetopia, built on Brookhaven's model, fell to a few thousand players. The one new city game to break into the top fifty in 2026, Criminal Simulator, is a small crew loop with goals, a timer and NPC police (`research/C-city-rp-teardown.md` sections 4, 12 and Synthesis).
- **The highest earners sell many small products, not many passes.** Adopt Me has 5 passes and 463 developer products. Typical prices: VIP 600 to 750 Robux, vehicle packs 250 to 600, earnings boosters 300 to 399, a season pass 399, an in game subscription at 2.99 US dollars a month (`research/C-city-rp-teardown.md`, price table).
- **Clones are a legal and a discovery risk.** The owners of the leading "steal" game have sued copies, Roblox reduces exposure for games whose listing or place closely resembles an existing game, and named meme characters are under a trademark claim (`research/B-monetization-policy.md` section 5).

## 2. What that decided

| Finding | Decision in this kit |
|---|---|
| The grab, hatch, earn, upgrade loop is the strongest loop on the platform | It is the core loop (`03-GAME-DESIGN.md` section 1) |
| City life games hold the biggest long term audiences | The loop lives inside a real city with homes, cars, roles and jobs |
| A new game has no crowd | Twelve player servers, NPC residents on free plots, guardians, traffic, city events and jobs give a solo player a full game |
| Winners reach the first meaningful action in seconds | The first egg, the first pet and the first drive each have a time target, measured by the gauntlet (`Balance.FirstSession`, `01-PRODUCT.md`) |
| Status that others can see drives collecting and spending | Showcase stands in front yards, followers, cars, home tiers |
| Daily ladders, codes and a group bonus are everywhere | All three are in v1 (`03-GAME-DESIGN.md` section 20) |
| Products out earn passes | A few passes, many small products, one membership (`09-MONETIZATION.md`) |
| Clone risk | An original name, world, pets, UI and rules. No "Steal a" title, no meme characters |

## 3. Platform rules that shaped the design

Full detail and sources: `research/B-monetization-policy.md`.

- **Who can play.** A new public game reaches only age checked players of 16 and over until its owner is verified, pays a refundable fee or holds a subscription, completes the content questionnaire with a Minimal, Mild or Moderate result, and passes an engagement evaluation. So the content target is Mild or lower, and the first players will be older than the core audience.
- **Private spaces and adult settings.** Social hangouts with bedrooms or bathrooms, and games set in bars or clubs, are restricted to adults. So homes have no bedrooms or bathrooms, the city has no bars or clubs, and the game never calls itself a hangout.
- **Chat.** Chat needs an age check and many players cannot talk to each other. So everything works without typing, and no player typed text is shown to others.
- **Paid random items.** Odds must be shown before purchase behind a labeled button, live odds when paid luck is active, and `PolicyService` decides who may buy them and who may trade them. So every egg has a Details table, pets carry a `Paid` mark, and restricted players get a complete game without paid randomness.
- **Subscriptions.** Offered only to eligible players, same benefits on every platform, checked on the server.
- **Discovery.** Recommendations weigh getting past the first minutes, coming back on later days, playtime per day and playing with friends. A custom thumbnail is required. So the first session is measured in the gauntlet, Welcome Back and the daily ladder bring players back, and friends raise income.

## 4. Engine and tools

- **Roblox Studio's built in MCP server** can run Luau in the edit, server and client datamodels, start and stop playtests, read the console, capture the viewport, drive the character and input, insert assets, and save the place. It cannot publish. Details, limits and known problems: `research/A-studio-mcp-workflow.md`.
- **Code sync.** Roblox's own Script Sync keeps scripts in Studio and files on disk in step, so the repo is the truth for code (`12-STUDIO-WORKFLOW.md`).
- **Engine facts**: lighting and streaming settings, data limits, deprecated calls, input, UI features, vehicles (`research/D-engine-tech.md`).
- **Art**: the two Synty packs published by Roblox are free, endorsed, script free and licensed for any Roblox game; free models need sanitizing; licensed audio comes from two publishers; generated meshes are promising and unproven for persistence (`research/E-assets-art.md`).

## 5. Risks to watch after launch

- The egg loop is a current trend. If it cools, the city systems (jobs, roles, races, homes, cars) must carry the game: watch what players do after the first hour.
- Players under 16 arrive only after the evaluation. Early numbers come from an older audience and may read differently.
- Driving feel on phones decides whether pillar one holds. Test on real devices.
- Paid random item rules differ by country and keep changing. Recheck them before every monetization change.
