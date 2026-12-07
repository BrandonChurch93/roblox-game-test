# Slice sound · mix sheet (G6.1)

No tool plays audio to the Builder, so the sound surface is judged from measurements and play counts. A listening pass by Brandon is in `kit/FOR-BRANDON.md` section 1.

## Method

Each id is played in a playtest, in a muted SoundGroup at Sound volume 0.005, and `Sound.PlaybackLoudness` (0 to 1000, independent of volume) is sampled every frame. One shots are sampled for their whole length; music and loops for 10 seconds from a quarter of the way in (or 20 s), all at once. "Peak" and "mean" are raw asset levels. The level a player hears is raw × the track's `Volume` in `Config/Audio.Tracks` × its group's volume in `Config/Audio.Volume`, before the player's sliders. A one shot's mean includes its silent tail, so peak is the fair figure for one shots and mean for loops and music. PlaybackLoudness is read per Sound, ahead of any group effect, and is not perceived loudness (LUFS); it says nothing of timbre. Per frame sampling can miss the peak of a very short tick (under about 0.1 s). In round 6 Studio ran near 15 frames a second and the coin's peak read 9 to 66 across runs, so a short one shot keeps the highest figure measured at normal speed; at a quarter speed the readings repeat exactly but shift with pitch (the click 48 against 131), so they are not used as levels.

## Groups

| Group | Round 0 | Round 1 on |
|---|---|---|
| Music | 0.35 | 0.28 (a compressor in rounds 3 to 5, removed in round 6) |
| Effects | 0.8 | 0.8 |
| Ui | 0.6 | 0.6 |
| Ambient | 0.5 | 0.5 |

## Music (a Volume per track sets every mean to about 40)

| Track | Mood | Raw peak / mean (10 s) | Track volume | Mixed peak / mean |
|---|---|---|---|---|
| music_day_a | day | 600 / 224 | 0.6 | 101 / 38 |
| music_day_b | day | 505 / 240 | 0.6 | 85 / 40 |
| music_night_a | night | 396 / 205 | 0.7 | 78 / 40 |
| music_night_b (Warm Flow A, round 6, 151 s) | night | 304 / 140 | 1 | 85 / 39 |
| music_calm_a | home | 534 / 235 | 0.61 | 91 / 40 |
| music_calm_b (Evening Grace Underscore, round 6, 177 s) | home | 206 / 140 | 1 | 58 / 39 |
| music_shop_a | shop | 233 / 89 | 1.5 | 98 / 37 |
| music_shop_b | shop | 361 / 216 | 0.66 | 67 / 40 |
| music_event | event | 430 / 205 | 0.7 | 84 / 40 |

Every music peak (58 to 101) sits under the coin (111), the chime (108) and the crack (104); every mean is 37 to 40.

No compressor (round 6). Rounds 3 to 5 put a `CompressorSoundEffect` on the Music group (threshold -20 dB, ratio 4, attack 0.01 s) to hold the peaks. Round 6 measured that setting on the audio graph: an `AudioPlayer` per music track at its track Volume, wired to an `AudioCompressor` with the same settings and an `AudioAnalyzer` after it, against a ratio 1 copy as the baseline (the compressor node halves `RmsLevel` even at ratio 1, so only the ratio to that baseline counts). Over 12 s from a quarter of the way in, it cut each track's RMS to 0.29 to 0.37 of the baseline (a mean of 40 heard as about 13) and its peaks only to 0.32 to 0.52: it turned the bed down rather than taming it. With the group's 0.28 applied ahead of it instead, it cut RMS to 0.77 and left the peaks alone (0.98). Gentler settings did not help: -10 dB ratio 2 cut the peaks to 0.72 to 1.00 and the RMS to 0.75 to 0.89. Which order the engine's legacy group effect uses cannot be read, and either order fails the job, so the compressor is gone (from `Config/Audio` and `UI/Sfx`). The two tracks whose peaks ran far over their mean were swapped for flatter ones: calm_b (174 mixed) for Evening Grace Underscore, night_b ("Infinite Void", a cold title for a warm, lit night) for Warm Flow A. day_a and shop_a came down a little (0.64 to 0.6, 1.6 to 1.5) to bring their peaks under the chime.

A Common to Rare reveal lowers the Music group by 30 percent, Epic and up by 50 (`DeepDuck`, round 5) (`DuckShare` 0.3: `Sfx` multiplies by 1 - 0.3, so the music keeps 70 percent, the art direction's "duck 30 percent"), measured at step 2 as 0.350 to 0.245 group volume and back after; at 0.28 the same share gives 0.196. Three more ducks share the mechanism, and the music drops by the deepest one held:
- Driving: 25 percent (round 7).
- A chase of this player: 70 percent (round 8).
- An Epic or higher reveal: 50 percent.

## The egg loop, in order (mixed peak; the group is named per row)

Found in round 5: the crack, the reveal stings and the server notices (the delivery chime, the coin) play flat in the Ui group (0.6), not Effects (0.8), so rounds 1 to 4 overstated each of them by a third. The figures below use each sound's real group.

| Moment | Sound | Group | Raw peak | Track volume | Mixed peak |
|---|---|---|---|---|---|
| Grab from the nest | egg_grab (a boink; it replaced a bubble pop that measured 2) | Effects | 379 | 0.4 | 121 |
| Her alert, the chase starts | goose_honk | Effects | 310 | 0.55 | 136 |
| The chase, while she chases this player (round 8) | chase_tune (APM "Comedic Chase", 63.5 s, looped from the top each chase) | Effects | peak 297 / mean 144 | 0.4 | 95 / 46, over the music pulled to 30 percent |
| Her hit | bonk | Effects | 414 | 0.42 | 139 |
| The getaway | sparkle | Effects | 72 | 2.6 | 150 |
| Into a trunk | trunk_stash | Effects | 104 | 1.2 | 100 |
| Delivered home | chime (an elevator bell ding, its own asset) | Ui | 138 | 1.8 | 149 |
| Reveal opens (the sting follows 0.15 s later, `Audio.RevealStingDelaySeconds`) | egg_crack | Ui | 124 | 1.4 | 104 |
| Reveal Common | Magic Transformation 33 | Ui | 124 | 1.7 | 126 |
| Reveal Uncommon | Magic Transformation 7 | Ui | 193 | 1.3 | 151 |
| Reveal Rare | Magic Transformation 8 | Ui | 329 | 0.9 | 178 |
| Reveal Epic | Ta Dah (APM, 5.3 s) | Ui | 219 | 1.55 | 204 |
| Reveal Legendary | Happy Daydream sting (APM, 4.3 s) | Ui | 444 | 0.87 | 232 |
| Reveal Mythic | Top Prize (APM, 4.8 s) | Ui | 276 | 1.55 | 257 |
| Reveal Secret | Glamour Fanfare 7 (APM, 5.0 s) | Ui | 315 | 1.48 | 280 |
| Sold | coin | Ui | 66 | 2.8 | 111 |

Reveal ladder: the crack 104 (round 6; it was 74, the quietest sound in the loop) just under every sting, and from round 7 alone for 0.15 s before the sting starts (measured on a Rare hatch: egg_crack at 2.832 s, hatch_reveal_rare at 2.982 s, the music already at 0.196), then 126, 151, 178, 204, 232, 257, 280 (round 8; each step 1.09 to 1.20 times the last, the Common 21 percent over the crack).

Clipping (round 8): each sting's peak amplitude was read on the audio graph (`AudioPlayer` at a quarter speed into an `AudioAnalyzer`, `PeakLevel`).

| Sting | Peak amplitude |
|---|---|
| Common | 0.22 |
| Uncommon | 0.53 |
| Rare | 0.43 |
| Epic | 0.72 |
| Legendary | 0.96 |
| Mythic | 0.78 |
| Secret | 1.00 |

Times its Volume and the Ui group, the round 7 Secret reached 1.02 at the output and clipped. Every sting now stays under 0.9: 0.23, 0.41, 0.23, 0.67, 0.50, 0.72 and the Secret 0.89. The ladder's top is held to 280 by that limit. The other boosted sounds stay far under it: the coin 0.27, the chime 0.31, the getaway 0.24, the bonk 0.24 and the chase tune 0.16. Common to Rare are three ProSoundEffects magic transformations, Epic to Secret four different APM stings: no two tiers share an asset. The loss sits under the loop's rewards (round 8): the honk 136 and the bonk 139 against the delivery chime 149, the getaway 150 and the reveals from Uncommon (151) up. Secret is 2.0 times the bonk.

The chase (round 8): while a guardian chases this player (her state chase, windup or lunge with this player as `Target`), `GuardianRenderer` plays `Audio.Chase.Track`, looped and flat in Effects, and pulls the music back 70 percent under its own duck key (`Audio.Chase.DuckShare`). When the chase ends it fades the tune out over `Audio.Chase.FadeSeconds` 0.4 s and releases the duck. A getaway plays the sparkle as it does. Measured by real input (an E hold at `green_4`, then a run home):

| Time | Mama Goose | Chase tune | Music group |
|---|---|---|---|
| 16.13 s | alert | none | 0.280 |
| 19.60 s | chase | starts | 0.084 by 19.98 s (0.28 × 0.3) |
| 29.13 s | return | fades out by 29.58 s | 0.280 by 29.51 s |

The getaway sparkle played once. The delivery chime and an Uncommon hatch followed, with the music at 0.196 under the card. The music drops 30 percent under a Common to Rare card and, from Epic up (`Audio.DeepDuck`: order 4, share 0.5), 50 percent, so the top stings stand out by the music stepping back, not by their own level alone. Measured in play on a Mythic hatch: the Music group 0.140 while the card was up (0.28 × 0.5), 0.280 after it closed; a separate `Sfx` copy gave 0.196 at share 0.3, 0.140 at 0.5, 0.280 released.

## Driving (Effects group)

| Sound | Raw | Track volume | Mixed |
|---|---|---|---|
| engine_loop_small (loop 0.25 to 41.05 s, pitch 0.75 to 1.6 with speed) | peak 100 / mean 60 | 0.75 | 60 / 36, over the seated music's 28 to 30 |
| tire_skid (loop 1.1 to 4.0 s at Speed 1.2, fades in to its track Volume while sliding) | peak 104 / mean 59 in its window | 0.7 | 58 / 33 |
| car_bump (Plastic Break Impact Plastic Window Thud 2: a hollow plastic knock, a toy car's body) | 266 | 0.5 | 106 |
| car_land (new: Body Fall Thud 2, on a landing faster than 25 studs/s down) | 89 | 1.4 | 100 |
| nitro_whoosh | peak 237 | 0.8 | 152 |
| horn_classic (Model A Horn 2, round 6: an old-car ahooga for a toy car; it was a Ferrari dual air horn) | peak 146 | 0.7 | 82 |
| door (1965 Jaguar E- Type Car Driver Door 1, round 6: a small car's door; it was a house's front door latch) | peak 102 | 1.1 | 90 |

Seated (round 7): the music steps back 25 percent while the player drives (`Audio.DriveDuckShare`, held by `VehicleController` from seat to exit under its own duck key), so the engine sits over the music as effects do: the Music group measured 0.210 seated and 0.280 after the exit. Round 5's critic asked for the engine under the music, round 6's for it over; the art direction's rule is music under effects, and the engine is an effect, so it sits over.

Found in round 4: `VehicleController.loop` set the engine's Volume to `VehiclePhysics.Sound.Volume` 0.35, ignoring the track Volume, so the engine every earlier round reported at 60 actually played at 60 × 0.35 = a mean of 17. `loop` now scales the track's own Volume (the engine by 1, the skid starting at 0), and `Sound.Volume` is gone from `VehiclePhysics`. A bump is forward speed falling by `BumpDropSpeed` 12 studs/s in one frame from above `BumpMinSpeed` 14 (brakes take 1.6 s from top speed), at most once per `BumpGapSeconds` 0.5.

## UI (Ui group; mixed peak)

| Sound | Raw peak | Track volume | Mixed peak |
|---|---|---|---|
| ui_click | 131 | 1.3 | 102 |
| menu_open (Suction Pop 3) | 230 | 0.8 | 110 |
| menu_close (Magic Movement Airy Whips Swooshes 67, 0.7 s) | 123 | 1.4 | 103 |
| tab_switch (the click asset at Speed 1.3, a higher tick than the click: one family, so a tab reads as a lighter press; `ui_click_alt` measured a peak of 4, too faint to use) | 131 | 1.2 | 94 |
| error_soft (temple blocks, Speed 0.8) | 185 | 0.95 | 105 |
| sparkle (success; also the getaway, in Effects) | 72 | 2.6 | 112 |

Round 8: the UI set (94 to 112) sits over every day music peak (85 to 101) as well as twice over its mean. Success (112) sits over error (105), and error over the click (102). The error is a wooden double knock, a different timbre from the click, so it is told apart by sound as well as level. The Ui group follows the player's Effects slider (`Sfx` maps Ui to Effects), so lowering effects lowers the reveals with every other effect, and no slider mutes the reveals alone.

## Ambient (Ambient group; mixed mean)

| Bed | Raw mean (10 s) | Track volume | Mixed mean |
|---|---|---|---|
| ambient_city (street, day) | 25 | 1.5 | 19 |
| ambient_city_night (both, night) | 45 | 1 | 22 |
| ambient_birds (park, day; Neighborhood Quiet Suburbs Happy Birds 1, round 6; mean over the whole 115 s) | 15 | 2.1 | 16 |
| fountain_loop (spatial, 12 to 90 studs) | 54 | 0.6 | 16 |
| pond_loop (spatial, 20 to 110 studs; Water Lap Light Water Onto Rocks 2, round 5, lapping water for a still pond) | 101 | 0.32 | 16 |

Seventeen ProSoundEffects bird beds were measured over rounds 5 and 6. Eight more in round 6 (Birds Park 1 and 2, Sonoma Birds 2, Light Jungle Birds 1, Kileau Birds 1, Neighborhood Birds 1 among them) measured means of 1 or 2. Neighborhood Quiet Suburbs Happy Birds 1 measured 33 over 10 s from a quarter in, and 15 over its whole length at four times speed, where Morning Birds 3 gave 9 by the same method. So the boost falls from 2.7 to 2.1. A Volume scales the birds and the recording's own floor alike, so a boost raises the hiss no more than the birds; the source's floor is the listening pass's to judge. The pond's waterfall bed is replaced by lapping water strong enough to sit at 0.32.

## Loop seams (round 7)

Each looped file was played across its end and `PlaybackLoudness` read in 0.25 s bins over its last 4 s and first 2 s. The skid was the fault: its first 1 s is silence and its last 1.25 s a fade to silence, so a held slide dropped out for over 2 s every 6.8 s. The beds dip in their first and last quarter second: city 13 and 18 against 25, night city 17 against 35, pond 47 against 80, birds 0 and 4 against 10, engine 26 against 40. The fountain runs straight through. A track's `Loop` (`{ start, stop }`, seconds) makes `Sfx.make` set `PlaybackRegionsEnabled`, `PlaybackRegion` and `LoopRegion` (checked in the Engine API docs, round 7), so the bed plays and loops only that window: skid 1.1 to 4.0, engine 0.25 to 41.05, city 0.25 to 47.95, night city 0.25 to 62.05, birds 0.5 to 115.2, pond 0.25 to 39.6. Measured in play on the live sounds:
- The skid wrapped 4.0 to 1.1 s four times in 9 s, once every 2.4 s at Speed 1.2. Its lowest reading at a wrap was 38 and mid-window 37, so it has no dropout.
- Each bed was moved 1.5 s before its loop end and read across the wrap. Birds: 8 at the wrap, 4 elsewhere. City: 18 at the wrap, 14 elsewhere. Engine, at idle pitch: 21 at the wrap, 27 elsewhere, against a mean of 38.
- The pond and fountain are spatial and read 0 from the plot. Profiled on their own, the pond holds 63 to 104 through its window and the fountain needs no window.

## Peaks of very short sounds (round 7)

The coin's `PlaybackLoudness` peak read 8 to 81 over ten plays even at 78 frames a second: its jingle is sparse clicks shorter than a frame. Cross-checked on the audio graph: `AudioPlayer` at `PlaybackSpeed` 0.25 into an `AudioAnalyzer` stretches each click over several frames. Resampling keeps the peak amplitude, so `PeakLevel` repeats run to run. Peak amplitudes from three runs:

| Sound | Peak amplitude |
|---|---|
| coin | 0.14 to 0.19 |
| chime | 0.29 |
| error | 0.31 |
| sparkle | 0.12 |
| menu_open | 0.40 |
| crack | 0.48 |

The coin's amplitude is about 0.55 of the chime's, and its highest loudness reading (66) is 0.48 of the chime's (138). The two methods agree, so 66 stands and the coin's Volume 2.8 rests on it. At 2.8 the coin's amplitude is about 0.45 before its group, far from clipping.

## Moments that share a sound on purpose

- The egg knocked loose: the bonk plays at the hit and the egg goes back to its nest, so the loss has its sound at the moment the player feels it. A second drop sound on top of the bonk would blur the hit.
- Her chase: the honk starts it, the chase tune carries it (round 8), the bonk or the getaway ends it. Mama Goose does not lunge (lunges start at `Balance.GuardianLungeFromDistrictOrder`); for the guardians that do, the lunge plays `guardian_lunge` (ProSoundEffects "Whoosh By Fast Airy Swooshing Whipping Thuds", raw 430, Volume 0.5, mixed 172), set per guardian as `GuardianBuild.Guardians.<id>.Lunge`. Checked in play by setting her state to lunge once: the whoosh played once.
- The getaway (new in round 4): a chase ends without a bonk when the player leaves her habitat past `Balance.GuardianLeashStuds` or outlasts `GuardianChaseSeconds`; then the player she chased hears the success sparkle, flat, in the Effects group (`GuardianBuild.EscapeSound`; 72 raw × 2.6 × 0.8 = 150 mixed from round 8, over the honk and the bonk). Checked by real input: grab at `green_4`, run home; her states alert, chase, return, and the sparkle count rose by one at "return". The delivery chime at the plot follows later.
- The grab boink and the menu open pop are both pops, but in different groups (Effects, spatial at the nest; Ui, flat) and never at the same moment: the grab is in the world with the menus closed.

## Play counts

Step 2: grab 2, crack 2, reveal Common 2, delivery chime 1, door 1 over a scripted grab, carry, deliver and hatch run; the engine pitch with speed; the skid loop rising on a handbrake turn and back to 0; one nitro whoosh per boost; day music switches to night music at clock 22 with a two second cross fade; the park bed fades in and the street bed down toward the Green. Round 2: every reveal id, the chime, grab, bonk, engine, birds, menu close and tab preload with a length in a playtest. Round 3: the Epic, Mythic and Secret stings, menu close, tab, sparkle, stash and calm_b load with their Volume and Speed from Config; the Music group carries the compressor. Round 4, in play by real keys: the Bean entered (door 1), W held 7 s into the Green's barrier: engine at Volume 0.80 (was 0.35), car_bump 1, the car stopped; lifted 12 studs and dropped: car_land 1 and no false bump. `runTests` 516 passed, 0 failed, console clean, after each round. Every sound is a licensed ProSoundEffects or APM id, or the Creator Store bonk and honk. Round 5: a Mythic hatch ducked Music to 0.140 and back to 0.280; hatch_reveal_mythic 1, egg_crack 1; `runTests` 516 passed, console clean. Round 6: the Music, Effects, Ui and Ambient groups carry no effect; the new calm_b (176.5 s), night_b (150.8 s), birds (115.5 s), horn (3.1 s) and door (5.1 s) load in play with their Config Volume; the Bean entered by the bus (door 1), T pressed by real input (horn_classic 1), the engine loop playing at Volume 0.55. `runTests` 516 passed, 0 failed, console clean. Round 6, G6.5 (ten minutes of the slice): egg_crack 14, hatch reveals Common 10, Uncommon 2, Rare 1, Epic 1, egg_grab 1, chime 1, car_bump 4, car_land 1, door 2, horn_classic 1, menu_open 2, menu_close 2, sparkle 1; no errors. Round 7: seated the Music group 0.210, after the exit 0.280; the engine and skid carry their loop windows; a Rare hatch played the crack, then the sting 0.150 s later; `runTests` 516 passed, 0 failed, console clean. Round 8: a real chase and getaway (above): chase tune on at the chase and off at the return, the music 0.084 under it, sparkle 1, chime 1, egg_grab 1, egg_crack 1, hatch_reveal_uncommon 1; `runTests` 516 passed, 0 failed, console clean.

## Not in the slice

- `purchase` (shop, Phase 10), `alarm` and `siren` (events, Phase 15), `stinger_levelup` (rank, Phase 11) are in `Tracks` for later systems and wired there.
- Footsteps are the engine's default character sounds (`footstep_*` still in `Audio.SearchNeeded`). In round 7 the ProSoundEffects catalog (`userId` 7462895450) was searched again for "footsteps" and "walking": 200 results, all robots, creatures, dinosaurs, puddles and bathtub legs, no person on pavement or grass. Stone and ground steps exist only from other uploaders, outside the two licensed publishers `kit/12-STUDIO-WORKFLOW.md` section 7 names, so surface steps wait for a licensed set.
- Shop music (`music_shop_a` and `_b`) plays only in shop screens (`Audio.ShopScreens`), which arrive in Phase 10. Its peaks against the UI set are that phase's mix.
- Seven of the nine music tracks are the kit's; calm_b and night_b were swapped in round 6 (above). Whether each mood's pair suits the mood is the listening pass's call.
- Not heard by ear; `Audio.Verified` stays false until Brandon's listening pass.

## Earlier rounds, for reference

- Round 7 (critic 7): rewards (chime 108, getaway 109) under the setbacks (honk 161, bonk 166); no tension during a chase; footsteps; music peaks over the UI set; Common 8 percent over the crack; the boosted stings unchecked for clipping; a claimed UI slider that would mute the reveals (there is none: Ui follows the Effects slider).
- Round 6 (critic 7): the bonk (248) and honk (223) over the Epic and Legendary stings; the crack masked by a sting at the same instant; music peaks over the UI set; the coin's level on a reading of 9 to 66; the engine (26) under the music; a heavy squeal; no seam check; footsteps.
- Round 5 (critic 7): the compressor's effect unmeasured; the coin (79) under the music's peaks; the engine (38) level with the music (40); the crack (74) buried under the sting; a Ferrari air horn and a house door on a toy car; "Infinite Void" for a cozy night; the birds boosted 2.7; tab the click sped up.
- Round 4 (critic 7): car_bump 149 over the chime; calm_b's peak; birds boosted 3.5 and a waterfall for a pond; Secret far over the bonk (it was, on the misread group, 1.7 times); error under the click.

- Round 3 (critic 6): Secret 554 and Mythic 442 (too far over the bonk), sparkle 95 above error 111 in the wrong order, calm_b at 0.8 (mean 31), pond 9, skid 37 under the music, the engine misreported as 60.
- Round 2 (critic 6): Epic a 9 s ProSoundEffects stinger at raw 107 and Volume 3 (257); Legendary, Mythic and Secret one APM sting at Volume 1, 1.2, 1.3 (355, 426, 462); menu close and tab at Volume 4 on raw peaks of 29 and 26; sparkle 43 and stash 58.
- Round 1 (critic 5): Common and Rare reveals one soft chime family at 61 and 72 mixed, under the egg crack (99); the delivery chime was the Common reveal's asset; music means ran 23 to 78 mixed; birds 4, pond 2; menu close 26, tab 31; egg grab 182, bonk 331.
