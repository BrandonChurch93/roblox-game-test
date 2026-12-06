# 10 · Live ops

How the city keeps moving: the clock, weather, city events, the admin panel, live tuning, seasons. Values are in `Config/Events`, `Config/Season` and `Config/Rewards`.

## 1. The server clock

- One module, `ClockService`, owns time. It exposes the in game clock (0 to 24), whether it is day or night, and the real server time (`workspace:GetServerTimeNow()`), which every timer in the game uses.
- A full cycle is `Events.DayLengthMinutes` of day (clock `DayStartClock` to `NightStartClock`) then `Events.NightLengthMinutes` of night. Day and night run at different speeds so that day lasts longer.
- The cycle position is derived from real time (`os.time()` modulo the cycle length), so every server is at the same time of day and players who hop servers do not lose a night.
- Clients animate `Lighting.ClockTime` and the look key frames (`05-ART-DIRECTION.md` section 4) locally from the shared clock. The server never tweens lighting.
- Dawn and dusk are events other systems listen to: nests re-roll, the Golden nests appear at dawn, lamps and windows switch, day music and night music cross fade, day pets sleep and night pets wake.

## 2. Weather

- Every `Events.WeatherRollMinutes` the server rolls: with chance `Events.WeatherChance` a weather starts, chosen by `Weight` among those allowed now (`NightOnly` ones only at night). Otherwise the sky is clear.
- Weather lasts its `Minutes`. Only one at a time. Weather is per server.
- A lead in of `Events.WeatherLeadInSeconds`: the sky starts to change and a banner names it.

| Weather | Look and sound | Play effect |
|---|---|---|
| Heatwave | Warm tint, heat shimmer over roads, cicadas | Showcased pets can gain Sunkissed |
| Sea Fog | Dense low fog, soft horn from the harbor, lamps on | Nest markers hidden on the minimap. Showcased pets can gain Misty |
| Rain | Rain streaks, wet shine on roads, puddle splashes, grey blue sky | Tire grip times `Events.RainGripFactor`. Hatch time shorter by `Events.RainHatchSpeedBonus` |
| Thunderstorm | Dark clouds, rain, lightning flashes with rumble | Showcased pets can gain Stormcharged |
| Aurora | Night only. Green and violet ribbons, soft chimes | Showcased pets can gain Aurora |

- Aura checks: once a minute while a weather or a city event whose row names an `Aura` is running, each showcased pet rolls `Events.AuraChancePerMinute` for that aura. Rules for holding auras are in `03-GAME-DESIGN.md` section 9.
- Weather must stay readable and comfortable: fog never hides a guardian within `Events.FogMinVisibilityStuds`; lightning never flashes the whole screen white; Reduce Motion softens all of it.

## 3. City events

- Every `Events.CityEventEveryMinutes` the server picks an event by `Weight` among those that can run now, announces it `Events.CityEventWarningSeconds` ahead in the event strip with a map marker, runs it for its `Minutes`, then shows a short results line.
- An event can run when its needs are met:

| Event | Needs |
|---|---|
| Egg Rush | A district at least one player has unlocked. Prefers the furthest district that at least half the server has unlocked |
| Meteor Shower | Always |
| Grand Prix | A route at least half the server has unlocked |
| Raccoon Raid | At least one showcased, snatchable pet on any plot, player or resident |
| Guardian Rampage | Always. The guardian is from the furthest district that at least half the server has reached |

- Rules of each event are in `03-GAME-DESIGN.md` section 21. Rewards and counts are in `Events.Rewards`.
- With one player in the server every event still works and is worth doing.
- Events never run during the first `Events.FirstEventDelayMinutes` of a server, and never overlap.
- Taking part in any event counts for quests.

## 4. Admin panel

For the user ids in `Game.AdminUserIds`, and for everyone inside Studio. Opened with F8 or from Settings. Every action is checked on the server and logged.

| Group | Actions |
|---|---|
| Time | Set clock, pause clock, skip to dawn or dusk |
| Weather | Start any weather, clear |
| Events | Start any city event now, end the current one |
| Eggs | Spawn a Golden nest in a district, drop a crate or a meteor at my position |
| Server boosts | Start Lucky Hour or Party Cash without a purchase, with a duration |
| Players | Give cash, gems, tokens, eggs, a pet (id, finish, size), a car, Sprint levels; set Rank, Reach, home tier; unlock a district; reset tutorial; wipe my data (Studio only) |
| City | Announce a line in the event strip from a fixed list of preset lines; fireworks; spawn residents; force a raccoon |
| Debug | Toggle the economy overlay, show zones and habitats, show streaming stats, run the unit tests, run the playtest bot |
| Listing shots | Stage any shot of `05-ART-DIRECTION.md` section 14, clear the stage (Studio only) |

- Announcements use preset lines only. Admins cannot type free text that other players see.
- The panel is also the driver for the test bus used by the gauntlet.

## 5. Live tuning without republishing

- Verify at build time whether the built in config service for experiences (`ConfigService`) is available in this place. If it is, wrap it in `LiveConfig`: a small module that reads named keys with a default from the Config modules, refreshes when an update is available, and exposes a changed signal. If it is not, `LiveConfig` just returns the defaults.
- The keys that go through `LiveConfig`, and only these, are listed in `Game.LiveKeys`. Each row has the live `Key` and `From`, the Config value used when nothing is set. A row with a `Field` overrides that field in each row of the list at `From` (the city event weights). Code reads these eight values only through `LiveConfig.get(key)`, never straight from the Config module.
- `GlobalCashMultiplier` and `GlobalLuckBonus` are terms of the formulas in `07-ECONOMY.md` sections 3 and 4. `MaintenanceMessage`, when not empty, shows as a calm banner to everyone; it is the one live value that is player facing copy, so whoever sets it follows the copy rules. `FeaturedItem` is the id of the pass or product shown first on the Featured tab.
- Anything a live key changes must be visible to players the same way a normal value would be. The global luck bonus is free luck: it applies to everyone, restricted players included, and marks nothing as paid.

## 6. Season and events calendar

- The first season is `Season.Id` ("Grand Opening"). It has no end until Brandon sets `EndUtc`. Until then there is no countdown anywhere.
- Festival Tokens come from the free track of the Bay Pass, on tiers reached with XP, and buy Festival Eggs at City Hall for `Events.Rewards.FestivalEggTokenPrice`. No paid item may ever give tokens, the tier skip included (`07-ECONOMY.md` section 1, `09-MONETIZATION.md` section 5). A later season keeps this rule.
- To add a later season: a new season id, a new rewards table, a new token name, new seasonal eggs and pets. Player data keeps one record per season id. Nothing in code may assume there is only one season.
- A suggested rhythm after launch, for Brandon: a small update every week (one new car or pet set, one new code), a themed event every month (a limited egg earnable with tokens and also sold, a decoration pass over one district, a new city event variant), a new season every two to three months. This is advice for later, not something to build now.

## 7. News, codes, notices

- `Config/News.Entries`: one entry per release, newest last, each with a `Version`, a `Title` and up to five short `Lines`. The "What is new" card shows the newest entry once per player per `Version`.
- Codes: `Rewards.Codes`, through `LiveConfig` so new ones can be added live.
- Server notices in the event strip, with one consistent style: rare hatches (Legendary and above), Golden nests, snatches of Rare and above, district unlocks ("{name} opened Uptown Hills"), Rank ups, server boosts. At most one notice every `Events.NoticeMinGapSeconds`; extra ones queue up to `Events.NoticeFeedMax` and the oldest drop.

## 8. Server lifecycle

- Updates use Roblox's own server restart tools. Listen for the restart scheduled signal (verify its name at build time), show a calm banner with the time left, save everyone, and let Roblox move players.
- Player data saves on leave, every `Balance.AutosaveSeconds`, after every purchase grant and after every trade.
- If a server boost is running when a server closes, it is simply lost. Say so in the product description: "Runs on this server."

## 9. What to measure after launch (wire the events now)

Log these through `AnalyticsService` so the Creator Hub dashboards are useful from day one:

- Onboarding funnel: each tutorial step.
- Funnels: first car bought, first district unlocked, first Rank, shop opened to prompt to grant.
- Economy: every source and sink by name.
- Custom events: egg grabbed (district), hatch (rarity), bonked by guardian (district), snatch started, snatch scored, bonk saved, job done (kind), race medal, event joined (kind), trade done, district reached, session length bucket on leave.
- These map to what Roblox's recommendations weigh most: getting past the first minutes, coming back on later days, playtime per day, playing with friends.
