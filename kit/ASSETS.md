# Assets

Every outside asset id the place uses: models, audio, generated meshes. The Builder keeps this file current. Nothing is uploaded in v1.

## Models

| Asset id | Name | Creator | Used for | Added |
|---|---|---|---|---|
| 6933556508 | Synty City Pack | Roblox (models by Synty Studios) | Filler buildings, shop fronts, street dressing, signs, roof clutter, traffic and parked cars. Sanitized by `Build/BuildLibrary` into `ServerStorage.Library.SyntyCity` | 2026-12-06 |
| 6933438443 | Synty Nature Pack | Roblox (models by Synty Studios) | Trees, bushes, hedges, flowers, reeds, lily pads, rocks, logs, fences and stone walls. Sanitized by `Build/BuildLibrary` into `ServerStorage.Library.SyntyNature` | 2026-12-06 |

How to get them back in a new place: `insert_asset` each id into `ServerStorage.Quarantine` with the names `SyntyCityPack` and `SyntyNaturePack`, then run `Build/BuildLibrary` through the loader.

## Audio

The ids live in `src/replicated/Shared/Config/Audio.luau` (`Tracks`). Source APM is the Creator Store account APMOfficial; ProSoundEffects is the account of that name. "Kit" in the last column means the id came with the kit's first Config.

| Key | Asset id | Title | Source | Used for | Added |
|---|---|---|---|---|---|
| music_day_a | 1842914685 | Summer Feels Good | APM | Day music | Kit |
| music_day_b | 1847758889 | We Go Round And Round C | APM | Day music | Kit |
| music_calm_a | 9043887091 | Lo-fi Chill A | APM | Calm music | Kit |
| music_calm_b | 9046862941 | Sunset Chill (Bed Version) | APM | Calm music | Kit |
| music_night_a | 1837257253 | Night Drive | APM | Night music | Kit |
| music_night_b | 1842960025 | Infinite Void | APM | Night music | Kit |
| music_shop_a | 1840383905 | Happy Shoppers | APM | Shop music | Kit |
| music_shop_b | 1845764031 | Bossa Nova Party | APM | Shop music | Kit |
| music_event | 1837301451 | Epic Battle Simulator | APM | Event music | Kit |
| stinger_levelup | 139130415724627 | In the Game to Win (stinger) | APM | Rank up stinger | Kit |
| ui_click | 9119717529 | Switch Click On Or Off Toggle Button 1 | ProSoundEffects | Button press | Kit |
| ui_click_alt | 9120231959 | Trackball Mouse Clicking 2 | ProSoundEffects | Second button press | Kit |
| menu_open | 9119668978 | Suction Pop 3 | ProSoundEffects | A screen opens | 2026-12-06 |
| menu_close | 9119227893 | Slow Whoosh Beefy Airy Pass By 2 | ProSoundEffects | A screen closes | 2026-12-06 |
| tab_switch | 9113885761 | Computer Track Ball 57 | ProSoundEffects | A tab changes | 2026-12-06 |
| error_soft | 9119981676 | Temple Blocks Impact Some Double Hits 21 | ProSoundEffects | A refused action | 2026-12-06 |
| purchase | 9113728049 | Cash Register 2 | ProSoundEffects | A purchase | Kit |
| coin | 9113849492 | Coins Or Keys Jingle 6 | ProSoundEffects | Cash arrives | Kit |
| sparkle | 9126073001 | Synth Sparkle Tone High Pitch Bell Tone Ding | ProSoundEffects | Small rewards | Kit |
| chime | 9116395089 | Magic Glows Soft Clusters Of Chiming Hits 4 | ProSoundEffects | Notices | Kit |
| engine | 9125556863 | Ferrari 308 Car Hollow Ticking Engine Start | ProSoundEffects | Car engine | Kit |
| horn_classic | 9114402619 | Ferrari 308 Car Honking Dual Air Horns 9 | ProSoundEffects | Car horn | Kit |
| door | 9114539628 | Front Door Latch 1 | ProSoundEffects | Doors | Kit |
| ambient_city | 9112758500 | City Ambience 3 | ProSoundEffects | Day ambience | Kit |
| ambient_city_night | 9112759731 | City Night Ambience 3 | ProSoundEffects | Night ambience | Kit |
| ambient_birds | 9119383684 | Sonoma Morning Birds California Chirping 2 | ProSoundEffects | Park ambience | Kit |
| rain | 9112852836 | Rain Continuous Drizzle 2 | ProSoundEffects | Rain | Kit |
| thunder | 9120016037 | Thunder Cracks Big Rumbling Blasts Booming 1 | ProSoundEffects | Storms | Kit |
| alarm | 9113085764 | Alarm Buzzer 5 | ProSoundEffects | Alarms | Kit |
| siren | 9117810961 | Police Siren Slow Vehicle Away 2 | ProSoundEffects | Bay Patrol | Kit |
| egg_crack | 9113959343 | Crack Egg Crunchy 11 | ProSoundEffects | Hatching | Kit |

## Generated meshes

None yet. The trial is in Phase 6.
