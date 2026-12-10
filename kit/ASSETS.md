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
| music_calm_b | 1837953051 | Evening Grace Underscore | APM | Calm music | 2026-12-07 |
| music_night_a | 1837257253 | Night Drive | APM | Night music | Kit |
| music_night_b | 1847057478 | Warm Flow A | APM | Night music | 2026-12-07 |
| music_shop_a | 1840383905 | Happy Shoppers | APM | Shop music | Kit |
| music_shop_b | 1845764031 | Bossa Nova Party | APM | Shop music | Kit |
| music_event | 1837301451 | Epic Battle Simulator | APM | Event music | Kit |
| stinger_levelup | 139130415724627 | In the Game to Win (stinger) | APM | Rank up stinger | Kit |
| ui_click | 9119717529 | Switch Click On Or Off Toggle Button 1 | ProSoundEffects | Button press | Kit |
| ui_click_alt | 9120231959 | Trackball Mouse Clicking 2 | ProSoundEffects | Second button press | Kit |
| menu_open | 9119668978 | Suction Pop 3 | ProSoundEffects | A screen opens | 2026-12-06 |
| menu_close | 9116402961 | Magic Movement Airy Whips Swooshes 67 | ProSoundEffects | A screen closes | 2026-12-06 |
| tab_switch | 9119717529 | Switch Click On Or Off Toggle Button 1 (at Speed 1.3) | ProSoundEffects | A tab changes | 2026-12-06 |
| error_soft | 9119981676 | Temple Blocks Impact Some Double Hits 21 | ProSoundEffects | A refused action | 2026-12-06 |
| purchase | 9113728049 | Cash Register 2 | ProSoundEffects | A purchase | Kit |
| coin | 9113849492 | Coins Or Keys Jingle 6 | ProSoundEffects | Cash arrives | Kit |
| sparkle | 9126073001 | Synth Sparkle Tone High Pitch Bell Tone Ding | ProSoundEffects | Small rewards | Kit |
| chime | 9114302180 | Elevator Bell Synth Chimes 3 | ProSoundEffects | Notices (a delivery) | 2026-12-06 |
| engine | 9125556863 | Ferrari 308 Car Hollow Ticking Engine Start | ProSoundEffects | Car engine | Kit |
| horn_classic | 9116942696 | Model A Horn 2 | ProSoundEffects | Car horn (Classic) | 2026-12-07 |
| horn_duck | 1845384542 | Quack Quack | APM | Tune Shop horn (Duck) | 2026-12-08 |
| horn_melody | 9118193408 | Roach Coach Horn 1 | ProSoundEffects | Tune Shop horn (Melody), first 2.6 s | 2026-12-08 |
| horn_train | 9120247994 | Train Horn 1 (diesel, dry) | ProSoundEffects | Tune Shop horn (Train) | 2026-12-08 |
| horn_squeak | 9120222027 | Toy Squeak 1 | ProSoundEffects | Tune Shop horn (Squeak) | 2026-12-08 |
| horn_fanfare | 1844584907 | Glamour Fanfare 7 | APM | Tune Shop horn (Fanfare), first 2.2 s | 2026-12-08 |
| door | 9112952572 | 1965 Jaguar E- Type Car Driver Door 1 | ProSoundEffects | Car door | 2026-12-07 |
| ambient_city | 9112758500 | City Ambience 3 | ProSoundEffects | Day ambience | Kit |
| ambient_city_night | 9112759731 | City Night Ambience 3 | ProSoundEffects | Night ambience | Kit |
| ambient_birds | 9117064941 | Neighborhood Quiet Suburbs Happy Birds 1 | ProSoundEffects | Park ambience | 2026-12-07 |
| rain | 9112852836 | Rain Continuous Drizzle 2 | ProSoundEffects | Rain | Kit |
| thunder | 9120016037 | Thunder Cracks Big Rumbling Blasts Booming 1 | ProSoundEffects | Storms | Kit |
| alarm | 9113085764 | Alarm Buzzer 5 | ProSoundEffects | Alarms | Kit |
| siren | 9117810961 | Police Siren Slow Vehicle Away 2 | ProSoundEffects | Bay Patrol | Kit |
| siren_engine | 9119163723 | Siren Start And Away 1 | ProSoundEffects | Fire Engine horn, first 1.6 s | 2026-12-08 |
| fireworks | 9114447104 | Fireworks Fast 2 | ProSoundEffects | A Speed Gate opens | 2026-12-08 |
| egg_crack | 9113959343 | Crack Egg Crunchy 11 | ProSoundEffects | Hatching | Kit |
| goose_honk | 138096010 | Goose Honk | Creator Store | Mama Goose's call | 2026-12-06 |
| crab_click | 9113957592 | Crab Claw Repetitive Clicks 7 | ProSoundEffects | Boss Crab's call | 2026-12-07 |
| walrus_bark | 9113630344 | Bull Breaths 14 | ProSoundEffects | Captain Walrus's call | 2026-12-07 |
| cat_hiss | 9120042809 | Tiger Hiss 4 | ProSoundEffects | Big Tom's call | 2026-12-07 |
| bonk | 3765689841 | Cartoon Bonk | Creator Store | A guardian bonk | 2026-12-06 |
| chase_tune | 1844630869 | Comedic Chase | APM | While a guardian chases the player | 2026-12-07 |
| engine_loop_small | 9112787518 | Go Kart Engine Constant 2 | ProSoundEffects | Engine loop, pitched by speed | 2026-12-06 |
| tire_skid | 9120399191 | Vehicle Skids Long Heavy Tire Squeal 4 | ProSoundEffects | Skid loop while sliding | 2026-12-06 |
| nitro_whoosh | 9114439997 | Fire Whoosh 14 | ProSoundEffects | Nitro starts | 2026-12-06 |
| car_land | 9113480915 | Body Fall Thud 2 | ProSoundEffects | The car lands hard | 2026-12-06 |
| car_bump | 9117447963 | Plastic Break Impact Plastic Window Thud 2 | ProSoundEffects | The car hits something | 2026-12-06 |
| guardian_lunge | 9126229255 | Whoosh By Fast Airy Swooshing Whipping Thuds | ProSoundEffects | A guardian lunges | 2026-12-06 |
| egg_grab | 9113537815 | Boink Wet Suction Pop Blip Hollow 3 | ProSoundEffects | An egg is grabbed | 2026-12-06 |
| trunk_stash | 9113205534 | Audi Car Trunk Opening Closing 1 | ProSoundEffects | Eggs go in the trunk | 2026-12-06 |
| hatch_reveal_common | 9116423786 | Magic Transformation 33 | ProSoundEffects | Reveal, Common | 2026-12-06 |
| hatch_reveal_uncommon | 9116426026 | Magic Transformation 7 | ProSoundEffects | Reveal, Uncommon | 2026-12-06 |
| hatch_reveal_rare | 9116421639 | Magic Transformation 8 | ProSoundEffects | Reveal, Rare | 2026-12-06 |
| hatch_reveal_epic | 1845399641 | Ta Dah | APM | Reveal, Epic | 2026-12-06 |
| hatch_reveal_legendary | 1841977084 | Happy Daydream (sting) | APM | Reveal, Legendary | 2026-12-06 |
| hatch_reveal_mythic | 1845411858 | Top Prize | APM | Reveal, Mythic | 2026-12-06 |
| hatch_reveal_secret | 1844584907 | Glamour Fanfare 7 | APM | Reveal, Secret | 2026-12-06 |
| fountain_loop | 9120557629 | Water Fountain 1 | ProSoundEffects | Splash Park fountain | 2026-12-06 |
| pond_loop | 9120571708 | Water Lap Light Water Onto Rocks 2 | ProSoundEffects | The Green's pond, quiet | 2026-12-06 |
| call_chirp | 9125711308 | Nextel Phone Receiving Beeps 5 | ProSoundEffects | A call of the holder's kind starts | 2026-12-08 |
| fire_bell | 9125544264 | Elevator Alarm Bell Emergency Several Rings | ProSoundEffects | Bay Fire Station bell, first 1.6 s | 2026-12-08 |
| fire_crackle_loop | 9112780462 | Fireplace Constant Burning Flame 4 | ProSoundEffects | A lit flame, looped | 2026-12-08 |
| hose_spray_loop | 9126200774 | Water Spray Snakes Spluttery Hose Water Dirt 2 | ProSoundEffects | The hose sprays, looped | 2026-12-08 |
| steam_hiss | 9113073932 | Air Regulator Scuba Tank 4 | ProSoundEffects | A flame goes out, 0.25 s to 2.25 s | 2026-12-08 |
| sneak_alert | 9119197913 | Slide Whistle 2 | ProSoundEffects | A Sneak flees or bolts | 2026-12-08 |
| lost_pet_cry | 9113951726 | Coyote Cu Whimpering Yelping Crying 6 | ProSoundEffects | A lost pet's cry, looped | 2026-12-08 |
| cicadas_loop | 9112757161 | Cicadas Constant 1 | ProSoundEffects | Heatwave bed, looped 0.5 s to 55.5 s | 2026-12-09 |
| foghorn | 9114406660 | Ferry Boat Horn Medium Cu Clean Twice 1 | ProSoundEffects | A far horn now and then in fog, first 7 s | 2026-12-09 |
| aurora_chimes_loop | 9120750072 | Wind Chimes 2 | ProSoundEffects | Aurora bed, looped 0.25 s to 30.8 s | 2026-12-09 |
| gate_lock_on | 9114524164 | Force Field Constant Sci Fi 1 | ProSoundEffects | Gate Lock turns on, first 1.4 s | 2026-12-09 |
| gate_lock_off | 9117869243 | Power Down 1 | ProSoundEffects | Gate Lock turns off | 2026-12-09 |

## Generated meshes

None yet. The trial is in Phase 6.
