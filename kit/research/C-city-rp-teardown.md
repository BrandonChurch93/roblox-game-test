# Roblox City / Life RP / Cops-and-Robbers / Car-Collection Teardown (as of Dec 5, 2026)

## Method and labels

- **MEASURED**: read directly on an official Roblox page, an official studio page/newsroom, or the game's community wiki (Fandom).
- **STATED**: read on a secondary source (stats sites such as rolimons / rotrends / rowatcher / bloxodes, aggregator wikis such as bloxodes.com/wiki, press, guide sites). Stats sites mirror the Roblox API but each snapshot was taken at a different moment, so figures differ between sites.
- **UNKNOWN**: not found in any source I could reach.
- Access limits: Roblox game pages (roblox.com/games/...) render without stats or store data to the fetcher, and several direct URLs (rolimons game pages for Bloxburg, Adopt Me, Jailbreak; roblox.com page for ER:LC) were blocked because they were not surfaced by search. A direct call to the Roblox public API from the shell was refused by the permission system, so no API data is used. Private-server prices were not visible on any reachable page and are UNKNOWN throughout.
- Source quality warning: earnaldo.com pages are promotional (free-Robux site) and several of their claims conflict with better sources. Where earnaldo is the only source, it is flagged "low confidence". Its Nov 2026 top-50 ranking (methodology: six-hourly CCU medians, Nov 8 to 16, 2026, read from Roblox's games API) is used for chart position only.
- Top-50 chart source (STATED): https://earnaldo.com/blog/best-roblox-games-2026.html

---

## Market snapshot (Nov 8 to 16, 2026 CCU medians, STATED, source above)

| Rank | Game | Median CCU | Visits | Note |
|---|---|---|---|---|
| 2 | Brookhaven RP | ~402.6K | 89.56B | ~347.4K on Nov 23 to 30 |
| 8 | Adopt Me! | ~174.1K | 45.43B | ~233.4K on Nov 23 to 30; 1.1M live during Dec event (see below) |
| 21 | Dress To Impress | ~51.9K | 11.36B | RP & Avatar Sim (dress-up) |
| 26 | Berry Avenue RP | ~43.3K | 8.99B | |
| 36 | Driving Empire | ~31.4K | 3.45B | jumped from ~19K to ~32.6K after Nov 13 Vehicle Refresh |
| 38 | LifeTogether RP | ~30.1K | 4.13B | life RP with in-game social app |
| 47 | Criminal Simulator | ~24.4K | 27.9M | **published Oct 8, 2026**, the only new 2026 city/crime entrant in the top 50 |
| n/a | Welcome to Bloxburg | ~18.5K 7-day avg | 10.2B | not in top 50 |
| n/a | Car Dealership Tycoon, Jailbreak, ER:LC, Greenville, SWFL, Livetopia, Bronx games | all well under 23K | | not in top 50 |

Huss Valley (#41, Aug 31, 2026) was checked and is a tag/battleground game, not city RP (STATED, https://www.ofzenandcomputing.com/huss-valley-beginners-guide-how-to-play-tips-and-tricks/). Murderers VS Sheriffs: Duels (#19) is a duel shooter, not cops-and-robbers sandbox.

---

## 1. Brookhaven RP

**Ownership (verified).** Voldex acquired Brookhaven from Wolfpaq Games, announced Feb 4, 2025, financed by equity led by Raine with Makers Fund, QIA, MIT and others and debt led by Shamrock Capital (STATED, https://esports.gg/news/roblox/voldex-owns-brookhaven-rp-most-popular-roblox/ ; https://www.aol.com/top-roblox-game-brookhaven-acquired-152500208.html). Group is now "Brookhaven by Voldex" (STATED, https://www.rolimons.com/game/4924922222). Price undisclosed; "estimated $100M+" is a press estimate (STATED, https://rowatcher.com/news/bloxburg-vs-brookhaven-two-visions-of-roblox-roleplay).

**1. Core loop.** Zero-friction sandbox: claim a free house, spawn a car, pick a cosmetic job, roleplay with others. No meters, no currency grind (STATED, rowatcher above). First two minutes: open the right-side sidebar, claim a house marked "Vacant", spawn a free vehicle beside you, pick a role (STATED, https://pixeltwelve.com/articles/brookhaven-beginner-guide-houses-cars-jobs).

**2. Progression and economy.** No soft currency; jobs pay no wages (STATED, pixeltwelve). All gating is Robux game passes. No levels or prestige (STATED). Note: earnaldo claims jobs pay cash for houses; this conflicts with two better sources and is treated as wrong.

**3. Social.** Max 30 players per server (STATED, rolimons; corroborated 30 by earnaldo API read). One property per player at a time; if no plot is vacant try apartment, motel or another server (STATED, pixeltwelve). ~68 free houses, 24 Premium houses, 15 special houses; estate lots on North, South and Island; Land Unlocked adds 5+ locations; Penthouse adds a rooftop lot (STATED, https://bloxodes.com/wiki/brookhaven-rp/houses). Interiors: houses sit on fixed world plots (claim-a-plot model); instancing UNKNOWN. 80+ roles via Jobs menu and outfit givers (STATED, https://games.gg/brookhaven-rp/guides/brookhaven-rp-update-history-every-major-recent-change/). "Start a Party" system (Jan 23, 2026). Family feature (Oct 2025). Trading: none (STATED).

**4. World.** Single connected town with downtown, neighborhoods, lake, subway with stops Crown Pointe, Downtown, Blackhawk, Lake Madison (STATED, pixeltwelve); landmarks include Bank (rebuilt with vault Aug 14, 2026), Hospital, Fire Station, Prison landmark (paid), Jett's Restaurant (STATED, https://earnaldo.com/blog/brookhaven-rp-update-log ; games.gg). Getting around: spawned vehicles, horses, boats at water, aircraft on pads, subway (STATED, pixeltwelve). Day/night: earnaldo says yes (low confidence); otherwise UNKNOWN. Map size: UNKNOWN.

**5. Everything it sells** (rolimons live list, Dec 5, 2026, STATED; benefits from bloxodes wiki Nov 17, 2026, STATED):

| Pass | Robux | What |
|---|---|---|
| VIP | 749 | 100+ VIP items, rainbow name, no house cooldown, extra props/vehicles |
| Prison Landmark | 699 | Max-security prison, tear gas, warden pistol, prisoner bus |
| Vehicle Pack | 599 | 20+ vehicles |
| Estates Unlocked | 599 | 10+ estate houses on premium lots |
| House Pets | 599 | 6 extra pets |
| Land Unlocked | 375 | 5+ house locations |
| Disaster Pass | 375 | 10+ disasters (fire, flood, zombies, aliens) |
| Premium | 320 | Premium houses, helicopter, jet, pools, NPC companions |
| Theme Pack | 299 | 10+ map themes |
| Boat Pack | 299 | 10+ boats |
| Vehicle Customization | 299 | Wraps, underglow, effects |
| Music Unlocked | 199 | 300+ songs |
| Vehicle Speed Unlocked | 199 | Higher speeds, turbo |
| Vehicle Boost Upgrade | 199 | Boost with flames |
| Penthouse | 180 | Rooftop lot |
| Horse Upgrade | 85 | Breeds, 50 mph |
| On Demand Fire | 40 | Start fires instantly |
| Vehicle Upgrade | 35 | Speed |

Developer products: Birthday/Dance/Taco Party 9 each; Military Command Bundle 399; Monster Bundle 399. Limited passes: Midnight Manor 199 (Halloween 2025), Frosty Manor 399 (Winter 2025, sold ~2 weeks). "House & Motorcycle" bundle granted with 2,000+ Robux desktop purchase (STATED, https://bloxodes.com/wiki/brookhaven-rp/gamepasses). Price volatility: earnaldo reported Vehicle Customization 399 (launched at 159 in Jan 2026), Vehicle Pack 799, House Pets 799, Land 499 in Sept 2026; rolimons shows lower prices on Dec 5, so prices are actively tested (STATED). Paid parties 25 / 9 Robux (STATED, games.gg). Subscription: none listed. Private server price UNKNOWN; private servers get prop saving, server-wide music, freecam, higher prop limits (STATED, https://rowatcher.com/games/1686885941/brookhaven-rp). 18 passes, 63 dev products, earning rank #7 (STATED, https://www.rotrends.com/game/1686885941/Brookhaven-RP).

**6. Retention hooks.** Weekly Friday updates (STATED, games.gg; earnaldo). Branded events: LEGO Firefighter (Apr 2026), Jurassic "mystery event" (Sep 18, 2026), LEGO event Nov 13, BUILD A LEGO HOUSE to Nov 27, CLUB BROOKS Nov 27 to Dec 3 (STATED). Limited seasonal houses sold for ~2 weeks. Daily rewards, codes: none found (UNKNOWN). Collections: none.

**7. HUD/UI.** Right-side icon sidebar: Houses, Vehicles, Jobs, Avatar Editor; no keyboard shortcut (STATED, pixeltwelve). Vehicle menu on the right includes a speaker icon for music codes (STATED, https://www.sportskeeda.com/roblox-news/roblox-brookhaven-rp-everything-new-player-needs-know). Mobile: Roblox default joystick plus jump; on-screen X to mount bikes/horses.

**8. Scale.** 90.06B visits, 456K playing at fetch, all-time peak 1,296,208 on Dec 19, 2025, 31.3M favorites (STATED, rolimons). Revenue: rowatcher model ~$2.27M/month, confidence 0.58 (STATED, estimate). Voldex says Brookhaven brings 120M+ MAU (STATED, aol).

**9. Complaints.** Audience skews under 12; parent groups and Common Sense Media flagged online dating, inappropriate behavior and bullying; moderation struggles (STATED, rowatcher vs article). Driving controls cramped on mobile (STATED, earnaldo, low confidence). Customized cars were lost on vehicle swap/rejoin until Sept 11, 2026 fix (STATED, earnaldo).

---

## 2. Welcome to Bloxburg

**Owner:** Coffee Stain (acquired via Embracer for est. ~$100M, Aug 2022; Coffee Stain spun off from Embracer Dec 2025) (STATED, https://rowatcher.com/news/welcome-to-bloxburg-at-14k-players-can-roblox-s-building-icon-stage-a-comeback). Group: Bloxburg Development (MEASURED, https://roblox.com/games/185655149).

**1. Core loop.** Sims-style: work a job for money, satisfy 5 needs (hunger, energy, hygiene, fun, social), level 8 skills, build/decorate a house on your plot (STATED, rowatcher vs article). Roblox page: build homes, roleplay, jobs for pay, drive, level skills (MEASURED, roblox.com/games/185655149). First two minutes: UNKNOWN in sources (no onboarding page found).

**2. Economy.** Money from 15 jobs; pay depends on experience, efficiency and mood (STATED, https://bloxodes.com/wiki/welcome-to-bloxburg). Premium currency Blockbux (used for some event vehicles) (STATED). Skills cap at level 10 (STATED). House bills every few game days scale with home value; unpaid bills cut water and power (MEASURED, https://welcome-to-bloxburg.fandom.com/wiki/House). Went free-to-play June 15, 2024 (was 25 Robux) (STATED, https://progameguides.com/roblox/bloxburg-transitioning-to-free-to-play-model-rewards-promised-for-buyers/).

**3. Social.** Public servers show 12/12 players (STATED, bloxodes wiki). One 30x30 plot per player; 50x50 with Large Plot (MEASURED, fandom House). Owner sets house permissions per person (MEASURED). Neighborhoods added in 1.0 (June 28, 2025): Bloxy Acres, Riverside Estates, Lakeview Heights, Sunset Pointe (STATED, rowatcher). Trading: none found.

**4. World.** 42 locations incl. beach, pier, town center, Peak Mountain, high school (STATED, bloxodes). 1.0 added mountain biome, cave mine, observatory, expanded roads, bike rentals (STATED, rowatcher). Day/night: UNKNOWN.

**5. Sells.** 8 passes, 100 to 600 Robux, median 275 (STATED, https://bloxodes.com/stats/games/welcome-to-bloxburg-88070565). Named prices (STATED, bloxodes wiki): Basements 100, Marvelous Mood 180, Large Plot 250, Advanced Placing 250, Excellent Employee 300, Premium 300. A third list adds Multiple Floors 300, Build-mode 200, Transform 600 (STATED, https://sites.google.com/view/bloxburgrblx/gamepasses). +20% plot data for 59 Robux (MEASURED, fandom House). 52 developer products (STATED, https://rotrends.com/game/88070565/Welcome-to-Bloxburg). IKEA collab Jan 2026 (STATED, rowatcher).

**6. Retention.** Weekly item drops in autumn 2026 (Boho Aug 27 to Gothic Oct 15 to 22) (STATED, bloxodes). 2026 roadmap: pets, elder age group, vehicle spawning, build mode improvements (STATED, rowatcher). Skills/trophies are the collection layer.

**7. HUD/UI.** UNKNOWN from sources.

**8. Scale.** 10.2B visits; ~29.7K CCU at fetch; peak 592.5K (date not given) (STATED, rotrends); rowatcher reports record "over 900,000" during June 2025 meteor event, which conflicts with rotrends' 592.5K. Avg session 23.7 min. Earning rank #24 (STATED, rotrends).

**9. Complaints.** RP players say dev focus was building while jobs and social systems stayed unchanged for years; building depth intimidates casual players; spikes don't retain (STATED, rowatcher). F2P split community (fear of exploiters) (STATED, progameguides).

---

## 3. Adopt Me!

**1. Core loop.** Hatch pets from eggs, raise them by meeting needs, combine 4 full-grown into Neon and 4 Neons into Mega-Neon, trade (STATED, https://wikiwand.com/en/articles/Adopt_Me!). Pet ailments pay 10 to 20 Bucks each (MEASURED, https://adoptme.fandom.com/wiki/Bucks). First two minutes: UNKNOWN.

**2. Economy.** Bucks from ailments, jobs (up to 50/game day), Task Board, paychecks (10 Bucks/10 min, returned Sept 12, 2025), Money Tree furniture (8 Bucks/5 min, cap 100/day), player-run stands; daily cap 300 Bucks per game day (500 with Pet Handler Pro) (MEASURED, fandom Bucks). Event currencies (Gingerbread, Candy, Tickets) (MEASURED/STATED). Stars from daily reward (MEASURED).

**3. Social.** 35 players per server (STATED, earnaldo API read). Each player gets a house; Premium Plots pass moves it to a glowing plot on Adoption Island (STATED, sportskeeda); houses are entered as separate spaces (instancing details UNKNOWN). Trading: trade license required above rare since Nov 5, 2020; trade history and unfair-trade alerts (STATED, wikiwand). 100,000+ active traders submit value data daily (STATED, rowatcher roadmap).

**4. World.** Adoption Island hub with shops, nursery, VIP room; event zones swap in. Travel by vehicles and pets. Details UNKNOWN.

**5. Sells.** Only 5 passes but 463 developer products; earning rank #4 on Roblox (STATED, https://rotrends.com/game/383310974/Adopt-Me). Passes/products and prices (STATED, https://www.sportskeeda.com/roblox-news/exploring-gamepasses-roblox-adopt-me, sale prices): VIP 600 (was 750), Millionaire Pack 875 (was 1,250), Cozy Home Lure 1,200, Celebrity Mansion 560 (was 800), Mermaid Mansion 280 (was 400), Modern Mansion 245 (was 350), Premium Plots 330 (was 449), Hotdog Stand 67 (was 95). Stands 50, Taxi Driver Bundle 350 (MEASURED, fandom Bucks). Event Robux pets (Winter 2025): Arctic Dusk Dragon 1,000, Frost Phoenix 500, Bunny Swirl 99, Mega Neon Paint 49, Yarn Beanie 250 for 10 (MEASURED, https://adoptme.fandom.com/wiki/Winter_Event_(2025)). 2026 Robux pets Candicorn 1,000, Latte Kitsune 600 (STATED, rowatcher roadmap). **Subscription: Pets Plus $2.99/month (US)**: VIP perks, two pets equipped, higher Bucks cap, streak protection, monthly sticker pack (STATED, https://sportskeeda.com/roblox-news/adopt-me-pets-plus-subscription-benefits-content-price).

**6. Retention.** Daily reward ladder 25/50/100/200 Bucks, gift day 5, Cracked Egg day 30 (MEASURED, fandom Bucks). 25-door advent calendar Dec 5 to 25 with Ultra-Rare pet on day 25 and vehicle at 20 doors (MEASURED, Winter 2025). Weekly Friday updates; weekly event rollouts; recurring free "2D Tuesday" in three timed slots (STATED, rowatcher roadmap). Double-Bucks weekends (MEASURED). Rotating limited pets (Giant Panda) (STATED).

**7. HUD/UI.** Money tab for Bucks purchase (MEASURED, fandom). Otherwise UNKNOWN.

**8. Scale.** 45.6B visits; **1,108,955 CCU at fetch during "[DAY 5]" December event**; 7-day avg 559K (up 131%); peak 2.1M; avg session 41.6 min (STATED, rotrends). Revenue ~$60M/year (STATED, wikiwand, undated).

**9. Complaints.** Trust-trade scams targeting young players; large child spending cases (STATED, wikiwand). Community wishlist: house building, pet accessories, inventory slots (STATED, rowatcher).

---

## 4. Livetopia

**Developer:** Century Makers (STATED, https://rotrends.com/game/2549475383/Livetopia-RP). Brookhaven-like: jobs, houses, cars, explore (STATED, https://www.pocketgamer.com/roblox/livetopia-codes). 27 passes, 94 dev products; prices UNKNOWN (STATED, rotrends). Codes in upper-left gear menu with red redeem button (STATED, pocketgamer). **Scale:** 5.5B visits, ~2.6K CCU, 7-day avg 3,860 (down 4.7%), peak 65.8K, session 12.2 min, last update Sep 4, 2026 (STATED, rotrends). This is a decline case: the Brookhaven clone without a differentiator. Everything else UNKNOWN.

---

## 5. Berry Avenue RP

**Developer:** Amberry Games; created Jan 7, 2022 (STATED, https://rotrends.com/game/3240075297/Berry-Avenue-RP).

**1. Core loop.** "No grind, no combat, no money to chase": pick role from phone, customize avatar, claim house, grab vehicle, stage scenes (STATED, https://bloxodes.com/wiki/berry-avenue-rp). Avatar import by catalog ID is a signature feature; 279 active ID codes (STATED, bloxodes wiki).

**2. Economy.** No currency, paychecks or levels (STATED, bloxodes wiki; earnaldo agrees).

**3. Social.** 30 per server (STATED, bloxodes wiki shows 30/30; earnaldo API read says 31). 11 jobs, instant, unpaid (STATED). Houses claimed via phone (counts UNKNOWN). Trading: none.

**4. World.** 78 locations; central "Heart" (school, hospital, shops) plus French, Greek, Swiss, Korean themed districts; airport flights to Paris with ticket, gate and boarding flow (STATED, bloxodes wiki). Smaller and denser than Brookhaven (STATED, earnaldo, low confidence).

**5. Sells.** Conflicting lists. Bloxodes wiki (STATED): Luxury Yacht 149, Rustic Mountain Mansion 200, Palm Springs Mansion 240, Classic Cars Pack 249, Luxurious Cars Pack 299, Top Floor Penthouse 479. Bloxodes stats: 10 passes 149 to 799, median 399 (STATED, https://bloxodes.com/stats/games/berry-avenue-rp-3240075297). Earnaldo lists 799 house permits, 599 penthouse, 599 First Class Travel, 299 VIP (low confidence, https://earnaldo.com/blog/berry-avenue-best-game-passes). 11 dev products; earning rank #104 (STATED, rotrends). Licensed music event: LE SSERAFIM takeover Apr 24 to May 8, 2026 (STATED).

**6. Retention.** Big themed revamps roughly monthly: High School (Feb), Mansion (Mar), LE SSERAFIM (Apr/May), Hospital (May), Law & Order (Jun), Hotel (Nov 8 to 15, 2026) (STATED, bloxodes wiki). The Hunt: Roblox 20 quest (Oct 2026) (STATED).

**7. HUD/UI.** Phone menu is the hub for jobs, avatar, houses, vehicles; avatar button on right; in-game map with icons (STATED, bloxodes wiki).

**8. Scale.** 9.1B visits; 55.9K CCU at fetch; 7-day avg 31.6K; 30-day peak 125.3K; all-time 200.6K; session 12.2 min (STATED, rotrends; bloxodes).

**9. Complaints.** UNKNOWN (none in sources).

---

## 6. Emergency Response: Liberty County (ER:LC)

**Developer:** Police Roleplay Community; released Nov 1, 2018; went free (paid-access supporters got car, badge, revolver) (MEASURED, https://emergency-response-liberty-county.fandom.com/wiki/Emergency_Response:_Liberty_County).

**1. Core loop.** Pick a team (Police, Sheriff, Fire & Rescue, DOT, Civilian with 11 jobs); criminal is a status gained by committing crimes. Earn paychecks $500 to $1,000 every few minutes; robberies $1K to $5K; XP per team unlocks vehicles/items (MEASURED, fandom). First two minutes: UNKNOWN.

**2. Economy.** $ cash; buy up to $2,000,000 per Robux purchase via menu or ATM (MEASURED). Group join = +10% paycheck (STATED, earnaldo).

**3. Social.** Public servers up to 40 (STATED, earnaldo, low confidence). Private servers recommended for RP; Robux purchases disabled in private servers (MEASURED). Private Server API V2 (Feb 2026) lets owners set caps, rules, weather (STATED, earnaldo). The game's real product is hosting for Discord RP communities (many "server" Discords). Housing: Premium Housing pass exists (STATED).

**4. World.** Fictional US county: River City, Springfield, countryside; +40% area 2020, enlarged 2022 (MEASURED). ~72 vehicles (MEASURED, with internal conflict). Spring map overhaul Mar 2026 (STATED).

**5. Sells** (STATED, earnaldo, June 2026, low confidence): SWAT 750, FD Special Ops 400, Emergency Vehicle Customization 400, Unlawful Upgrades 250, Big Guns 185, Classic Cars 180, Premium Housing 135, Expanded Stamina 100, Permanent Scanner 85, Instant Fuel 75. Private server price UNKNOWN.

**6. Retention.** Team XP ranks, codes ($6K to $10K), monthly-ish updates in 2026 (Jan console matchmaking, Feb PS API, Mar map, Apr vehicles, May Police Week) (STATED, earnaldo).

**7. HUD/UI.** UNKNOWN.

**8. Scale.** 1.46B to 1.62B visits; ~5.1K public CCU; all-time peak 45K Sept 2026; rating ~91%; revenue model ~$56K/month (confidence 0.6) (STATED, https://rowatcher.com/games/903807016/emergency-response-liberty-county). Public CCU understates use because play concentrates in private servers (inference, not measured).

**9. Complaints.** UNKNOWN.

---

## 7. Jailbreak

**Developer:** Badimo (asimo3089, badcc); released Apr 2017 (STATED, https://www.wikiwand.com/en/articles/Jailbreak_(Roblox)).

**1. Core loop.** Prisoner escapes, becomes criminal, robs (Bank, Jewelry, Museum, Power Plant, Cargo Train/Ship, Oil Rig, etc.), escapes police; police arrest for bounty (STATED, wikiwand; https://jailbreak.fandom.com/wiki/Features MEASURED for robbery names and open/closed icon colors). No levels or XP (MEASURED, Features).

**2. Economy.** Cash from robberies and police paychecks (paid 5 AM game time) (MEASURED). Vehicles bought with cash. Seasons with XP-style track (99-Robux season pass, rebought each season) (MEASURED, https://jailbreak.fandom.com/wiki/Gamepasses).

**3. Social.** Max players UNKNOWN. Teams: prisoner, criminal, police. Trading Island and VIP Trading pass (MEASURED). Cash drop used for bribery (MEASURED).

**4. World.** Open map with prison, cities, military base, robbery POIs; minimap bottom-left (top-right on mobile when expanded) (MEASURED, Features). 100+ vehicles incl. helicopters, jet (STATED).

**5. Sells** (MEASURED, fandom Gamepasses): VIP 1,000 (+20% cash, 10 garage slots, daily cash and fuel), Pro Garage 450, SWAT 400 (425 per trivia), Crime BOSS 400, VIP Trading 350, Bigger Duffel Bag 290, Car Stereo 250, Season pass 99 per season, Get Out of Jail Card (ban jail only). 7 passes, 66 dev products, earning rank #201 (STATED, https://rotrends.com/game/245662005). Partnerships: NERF, NASCAR (STATED).

**6. Retention.** Weekly or bi-weekly Friday/Saturday updates since late Oct 2025 (MEASURED, https://jailbreak.fandom.com/wiki/Update_Log). 2026 events: Season 31 (Feb), Chapter 4 live event (Jun 13 to Jul 4), Season 33 JURASSIC (Aug 14 to Oct 12), The Hunt (Sep), The TakeBack (Nov 18 to 23) (STATED, https://bloxodes.com/events/jailbreak). Limited season vehicles.

**7. HUD/UI.** Speedometer bottom center in vehicles; vehicle controls on right sidebar; mobile radial menu for sirens; Mobile Garage fuel from bottom bar (MEASURED, Features).

**8. Scale.** 8.1B visits; ~5K to 7.5K CCU now; 7-day avg 5,046 (down 19.8%); peak 173K June 2026 (Chapter 4 live event) per rowatcher, 177.1K per rotrends (STATED). First-quarter revenue >$1M in 2017 (STATED, wikiwand).

**9. Complaints.** Steep early learning curve; precise chase driving hard on phones (STATED, earnaldo, low confidence). Otherwise UNKNOWN.

---

## 8. Car Dealership Tycoon (CDT)

**Developer:** Foxzie; created ~Mar 2018 (STATED, https://rowatcher.com/games/605887098/car-dealership-tycoon).

**1. Core loop.** Drive around the city to earn cash per mile (2X boost doubles), spend on dealership "pads" (floors, platforms, desks, doors), showroom cars earn passively; races (Rally with checkpoints and lap vote); speed traps pay Trade Tokens (STATED, https://allthings.how/?p=376198, Nov 30, 2026). First pads: Floor $3,500, Platform $1,000 ... $68,900 to reach 50% (STATED). Auto Drive (AFK) unlocks at 25 miles (STATED).

**2. Economy.** Cash, Trade Tokens, Stars, Trophies; season pass tracks (STATED). Passive showroom income per tick (STATED).

**3. Social.** Tycoon plot per player; trading (trade value lists exist; Trade Tokens). Max players UNKNOWN.

**4. World.** City map with highways (best earning), desert rally area (STATED). Day/night/weather emoji in title "[🌧 / 📻]" suggests weather; details UNKNOWN.

**5. Sells.** Season Pass 399 (31 tiers free + Elite), Elite upgrade 599 with 10 tiers skipped, all-seasons 1,599 (STATED, https://www.sportskeeda.com/roblox-news/car-dealership-tycoon-season-14-pass-all-rewards-price, Season 14, Nov 2024). Other passes UNKNOWN.

**6. Retention.** Seasonal tasks ("Drive 15 miles", "Smash 30 leaf piles"), collectible hunts (40 golden turkeys, 20 presents), timed free car prizes, mileage badges (STATED, allthings.how). Codes exist (STATED).

**7. HUD/UI.** UNKNOWN.

**8. Scale.** ~2.45B to 2.55B visits; 3K to 8.8K CCU (conflicting); peak 36K Dec 2024; revenue model ~$86.5K/month (confidence 0.8) (STATED, rowatcher; page carried an April Fools banner, so treat as noisy).

**9. Complaints.** UNKNOWN.

---

## 9. Driving Empire

**Developer:** Voldex (STATED, https://rotrends.com/experience/1202096104).

**1. Core loop.** Drive, collect, customize, race (street, drag, time trial); starter car on join (STATED, https://earnaldo.com/blog/driving-empire-vs-jailbreak, low confidence).

**2. Economy.** Cash cars $160K to $8.5M; Robux cars (Lamborghini Fenomeno 3,000; Audi R8 GT 800 in Audi Pack; Porsche Duo 1,100); Track Pass gates some cars (price UNKNOWN) (STATED, https://robloxden.com/game-codes/driving-empire/guides/the-best-cars-in-driving-empire-free-and-paid, Aug 18, 2026). Group members +15% cash (STATED, rowatcher).

**3. Social.** Max players UNKNOWN. 

**4. World.** 200+ licensed cars and boats (Lamborghini, McLaren, Porsche, Audi, Pagani) (STATED, https://rowatcher.com/games/1202096104/driving-empire-new-limited). NASCAR World area; official 2026 NASCAR season content (Daytona 500 update) (MEASURED, official Voldex site https://voldex-website.pages.dev/news/driving-empire-nascar-2026-daytona-500).

**5. Sells.** 8 passes, **552 developer products** (car sales as dev products), earning rank #43 (STATED, rotrends). 2x Cash, VIP, seasonal vehicle packs (STATED, earnaldo; prices UNKNOWN). Limited cars ("NEW LIMITED" in title).

**6. Retention.** Licensed brand drops, Vehicle Refresh (Nov 13, 2026) lifted median CCU from ~19K to ~32.6K; limited event Nov 20 (STATED, earnaldo ranking). Codes (HAPPY2026). Egg Hunt events.

**7. HUD/UI.** UNKNOWN.

**8. Scale.** 3.5B visits; ~32.7K CCU; 7-day avg 26.4K; peak 89.6K (Aug 2026 per rowatcher); rating 93%; revenue model ~$289K/month (confidence 0.81) (STATED, rotrends; rowatcher).

**9. Complaints.** UNKNOWN.

---

## 10. Tha Bronx 3 / South Bronx: The Trenches (hood RP)

**Tha Bronx 3 loop** (STATED, https://deltiasgaming.com/?p=237890; fan wiki https://tha-bronx-3.pages.dev/money/): spawn with $1,000; legit jobs (construction to $1.2K/block at level 12; mop job $45); crime ladder: trap house looting, studio robbery ($3K / $7.5K / $16K with 60 s / 3 min / 5 min cooldowns), card scams, bank robbery (C4, duffel, ski mask); dirty money laundered at laundromat; food and sleep needs; guns from Gunstop and black market; group-join money bonus. Time-limited "switch" pass sold for ~2 hours during updates (STATED, https://grindnstrat.com/roblox-tha-bronx-3-guide/). Main universe stats UNKNOWN; a re-upload created Aug 18, 2026 shows 21.2M visits, ~2.1K CCU, peak 11.8K, 17 passes, session 15.1 min (STATED, https://www.rotrends.com/game/10737656087/THA-BRONX-3).

**South Bronx: The Trenches** (STATED, https://sportskeeda.com/roblox-news/south-bronx-the-trenches-citizen-guide): start with no guidance; jobs at boxing gym or restaurant; get fake ID, open bank account, ATM card; rob stores (low vs high profile risk); store valuables in apartment because death drops backpack. Stats: 447M visits, ~1.9K CCU, 7-day avg 1,054, peak 25.7K, **44 game passes**, 23 dev products, session 19.4 min (STATED, https://rotrends.com/game/3734304510/South-Bronx-The-Trenches).

Max players, HUD, price list: UNKNOWN. Complaints: UNKNOWN.

---

## 11. Greenville and Southwest Florida (realistic driving RP)

**Greenville** (STATED, https://www.rolimons.com/game/891852901): group "Greenville, Wisconsin"; created Jun 28, 2017; **30 max players**; 1.50B visits; ~4.9K CCU; peak 74,385 on Jul 25, 2026. Passes: Sports Vehicles 500, Luxury Vehicles 250, More Vehicle Storage 150, Zero Emissions Vehicles 125, Premium Customize 110, Public Services 75, Classic Vehicles 75; seasonal pass (Easter 26: Eggtector) off-sale. 20 dev products, earning rank #126, session 19.0 min (STATED, https://rotrends.com/game/371263894/Greenville). Licensed Ford update (STATED, allthings.how title). Large Discord RP community ecosystem (STATED, discord listings).

**Southwest Florida** (creator Strigid; created May 28, 2020): 786M visits; 12.3K CCU at fetch, 7-day avg 4.6K, peak 29.5K; 15 passes, 9 dev products; session 23.3 min (STATED, https://rotrends.com/game/1769712451/Southwest-Florida-Beta). Passes (STATED, https://www.sportskeeda.com/roblox-news/exploring-gamepasses-roblox-southwest-florida, undated): Double Job Earnings 399, Double Pay Speed 399, Double Promotion Speed 299, Assault Rifles Pack 249, Increase Garage Limit 199 (50 to 100), Criminal Double Break-In 179, Law Enforcement+ 149 (Sheriff role), Shotgun 149, Fire Hose x2 75, Car Colors+ 49, Car Radio+ 49, Custom Plate 49, Advanced Tuning 49, Car Reflectance 19. Jobs with promotions and salary day; criminal heists (STATED).

---

## 12. New 2026 entrants and other relevant risers

**Criminal Simulator** (published Oct 8, 2026; #47, ~24.4K median; 27.9M visits) (STATED, earnaldo ranking). Credited to Pigged Out Studios (image credit only). Night-time city: crews of up to 4 sneak into houses past residents, burgle, evade police and dogs, fence loot before a deadline; currencies cash and "God Mode" uses; CODES button top-right; group-join $500 bonus (STATED, https://www.gamesradar.com/games/simulation/criminal-simulator-codes/, Dec 1, 2026). This is a session-based co-op crime loop that works with 1 to 4 friends, not a 30-player sandbox.

**LifeTogether RP** (Cinnamon Software, created Jul 5, 2023): 4.2B visits, 40.9K CCU, peak 114.1K, **0 game passes, 35 developer products**, earning rank #114, session 14.3 min (STATED, https://rotrends.com/game/4839802560/LifeTogether-RP). 28 per server (STATED, earnaldo API read). In-game Snapchat-style phone app with snaps and filters; avatar customization first, then build menu and plot (STATED, https://sportskeeda.com/roblox-news/how-play-roblox-lifetogether-rp).

---

## Platform change that affects pricing (late 2026)

- **Roblox Plus** launched Apr 30, 2026 at $4.99/month: 10% (later 20%) discount on in-experience purchases (Roblox pays the difference), **free unlimited private servers**, Robux transfers, item trading (MEASURED, https://about.roblox.com/newsroom/2026/04/introducing-roblox-plus-subscription). Creators get up to 100 Robux per Plus subscriber who spends 60+ minutes in a paid private server in 30 days, and 250 Robux/month for 3 months per subscriber who signs up from inside the game via PromptRobloxSubscriptionPurchase (MEASURED). Roblox Premium closed to new sign-ups (MEASURED).
- From Sep 24, 2026, Plus includes **one free private server per game**; extra servers are bought at the creator's price (MEASURED, https://devforum.roblox.com/t/changes-to-roblox-plus-private-server-limits/4739922).
- Implication: "Premium benefits" in-game and private-server revenue now route through Plus; the in-game Plus prompt is a new paid acquisition hook for creators.

---

## Synthesis

### Patterns shared by the winners
- **Loop**: The top two life games reach a first meaningful action in seconds. Brookhaven and Berry Avenue give a free house, car and role with no currency at all; the friction is zero and the fun is other players. Adopt Me pairs that with a care-and-collect loop (pets, Neon fusion, trading) that works solo. Bloxburg's grind-first model is the cautionary case: highest depth, lowest current CCU of the big four, 12-player servers.
- **Social**: 28 to 35 player servers, a fixed set of claimable world plots (one property per player), roles via a menu not tests, parties/family systems, phone or sidebar as the hub. Trading only where items are scarce (Adopt Me, CDT, Jailbreak).
- **Monetization**: Robux passes are permission unlocks for content categories (house tiers, vehicle packs, boats, themes, music, VIP), typically 15 to 20 passes from 35 to 750 Robux. The highest earners lean on developer products, not passes: Adopt Me 463 products with 5 passes (earning rank #4), Driving Empire 552 products. Limited seasonal houses or pets for 1 to 2 weeks, branded IP collaborations (LEGO, IKEA, NASCAR, LE SSERAFIM, Jurassic), and small subscriptions (Pets Plus $2.99).
- **Cadence**: Weekly Friday updates (Brookhaven, Adopt Me, Jailbreak since Oct 2025); multi-week events with weekly drops; Advent calendars; Driving Empire showed a single Vehicle Refresh lifting CCU ~70%.
- **UI**: Persistent right-side sidebar or phone menu (Houses, Vehicles, Jobs, Avatar); vehicles spawn beside you from a list; codes behind a gear or CODES button top-left or top-right; minimap bottom-left; mobile-first touch targets.

### What a new entrant with no audience must do differently
- Sandbox RP needs a crowd; with 3 people in a 30-slot server the core product (other players) is missing. Evidence: Livetopia, a Brookhaven-style clone, fell to ~3.9K average CCU; the 2026 breakout in the space, Criminal Simulator, is a 1-to-4 player crew loop with goals, a timer and police AI.
- Give a solo or small-group goal loop from minute one: jobs or heists with payouts and cooldowns (Bronx, SWFL), a collection layer (cars, pets) and passive income (CDT showroom, Adopt Me Money Tree). Make NPCs carry the world (police AI, residents, customers, quest givers) until humans arrive, as devforum threads recommend; consider bot fill in lobbies.
- Use small servers at launch (Bloxburg runs 12) so a few concurrent players still fill servers and feel populated; raise caps later.
- Put the daily ladder, codes and group-join bonus in on day one (all winners use them; ER:LC +10%, Driving Empire +15%, Criminal Simulator $500).
- Use the Plus in-game subscription prompt and paid private servers as early revenue, and court Discord RP communities as ER:LC, Greenville and SWFL do.

### Gaps and underserved wants (late 2026)
- Bloxburg-depth life sim with Brookhaven-level ease: prebuilt starter homes, assisted building, pets, and RP systems (rowatcher recommendation; Bloxburg's own roadmap adds pets and vehicle spawning).
- Meaningful jobs and social interactions in free sandboxes (Bloxburg complaint; Brookhaven and Berry jobs pay nothing).
- Small-crew crime in a living city: one hit (Criminal Simulator) and no sizeable competitor yet; Jailbreak is at ~5K CCU.
- Car culture with a tycoon spine: Driving Empire and CDT share the licensed-car and passive-income space but neither is in the top 30.
- Safety: parents flag Brookhaven for dating, bullying and moderation gaps; a visibly safer RP with structured interactions is unclaimed.
- Persistence: saving customized cars (Brookhaven only fixed this Sept 2026), prop saves, outfits.

### Typical price points (Robux)

| Category | Low | Typical | High | Examples |
|---|---|---|---|---|
| Vehicle pack / car class unlock | 75 | 250 to 600 | 799 | Greenville 75 to 500; Berry 249 to 299; Brookhaven Vehicle Pack 599 (799 in Sept) |
| Single premium car (dev product) | 800 | 1,100 | 3,000 | Driving Empire Audi Pack 800, Porsche Duo 1,100, Fenomeno 3,000 |
| Vehicle mods (speed, customization) | 19 | 199 to 299 | 450 | SWFL reflectance 19; Brookhaven 35 to 299; Jailbreak Pro Garage 450 |
| House / plot unlock | 100 | 180 to 600 | 875 | Bloxburg Large Plot 250; Brookhaven Penthouse 180, Land 375, Estates 599; Adopt Me Millionaire 875 |
| Limited seasonal house | 199 | 399 | 399 | Brookhaven Midnight Manor 199, Frosty Manor 399 |
| VIP | 299 | 600 to 750 | 1,000 | Adopt Me 600; Brookhaven 749; Jailbreak 1,000 |
| Role or team pass | 149 | 400 | 750 | SWFL Law Enforcement+ 149; Jailbreak SWAT/BOSS 400; ER:LC SWAT 750 (low confidence) |
| Earnings boosters | 290 | 300 to 399 | 399 | Bloxburg Excellent Employee 300; SWFL Double Job Earnings 399; Jailbreak Duffel 290 |
| Season / battle pass | 99 | 399 | 599 (elite), 1,599 all seasons | Jailbreak 99 per season; CDT 399 / 599 / 1,599 |
| Robux pets or event items | 49 | 500 to 1,000 | 1,000 | Adopt Me Bunny Swirl 99, Frost Phoenix 500, Dragon 1,000 |
| Bundles / dev products | 9 | 399 | 1,200 | Brookhaven parties 9; Military/Monster Bundle 399; Adopt Me Cozy Home Lure 1,200 |
| Cash bundles | UNKNOWN | UNKNOWN | UNKNOWN | ER:LC sells up to $2,000,000 per purchase; Robux prices not visible |
| Starter pack | UNKNOWN | UNKNOWN | UNKNOWN | Adopt Me Starter Pack exists (200 Bucks), price not found |
| In-game subscription | $2.99/mo | | | Adopt Me Pets Plus; platform Roblox Plus $4.99/mo |
| Private server | UNKNOWN | UNKNOWN | UNKNOWN | not visible on any reachable page |
