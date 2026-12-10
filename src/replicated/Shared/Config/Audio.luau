--!nonstrict
-- Constants for Audio. Each value lives here once; read it from this module, never retype it.
-- Nonstrict on purpose: rows differ in shape, so strict inference would flag valid data.
return {
	Verified = false,
	-- Music at 0.35 ran a mean level above the coin jingle's peak, so it masked the payouts (G6.1 sound).
	Volume = { Music = 0.28, Effects = 0.8, Ui = 0.6, Ambient = 0.5 },
	MusicFadeSeconds = 2,
	-- The share the music drops by under a reveal: 0.3 keeps it at 70 percent, the "duck 30 percent" of the art direction.
	DuckShare = 0.3,
	-- From Epic (rarity order 4) the sting is the moment, so the music steps further back while it plays.
	DeepDuck = { FromOrder = 4, Share = 0.5 },
	-- Seated, the engine is the bed: the music steps back so the engine sits over it, as effects sit over music (G6.1 sound round 7).
	DriveDuckShare = 0.25,
	DuckFadeSeconds = 0.4,
	-- The crack lands first and the sting follows, so the sting does not mask it (G6.1 sound round 7).
	RevealStingDelaySeconds = 0.15,
	-- While a guardian chases this player, a chase tune plays over a music bed pulled back to 30 percent (G6.1 sound round 8).
	Chase = { Track = "chase_tune", DuckShare = 0.7, FadeSeconds = 0.4 },
	-- Moods name the track pairs; a mood's tracks alternate, each played to its end.
	Moods = {
		day = { "music_day_a", "music_day_b" },
		night = { "music_night_a", "music_night_b" },
		calm = { "music_calm_a", "music_calm_b" },
		shop = { "music_shop_a", "music_shop_b" },
		event = { "music_event" },
	},
	ShopScreens = { "Shop" },
	-- Ambient beds fade by distance from the Loop's center: the park bed inside the Green, the street bed outside.
	Beds = {
		Park = { Day = "ambient_birds", Night = "ambient_city_night", NightShare = 0.4 },
		Street = { Day = "ambient_city", Night = "ambient_city_night" },
		ParkFullStuds = 120,
		ParkNoneStuds = 200,
		StreetInParkShare = 0.25,
		-- A district bed over the street bed, by the player's zone: every district outside the Green sounded like the same city (loop pass 1, sound).
		-- Neon and Skyport keep the street bed: the licensed library has no arcade or airport ambience.
		Zones = { boardwalk = "waves_loop", harbor = "harbor_loop", ember = "lava_rumble_loop", cloud = "wind_high_loop", hills = "ambient_birds" },
		StreetUnderZone = 0.35,
		FadeSeconds = 1.5,
		RefreshSeconds = 0.5,
	},
	Emitters = {
		{ Track = "fountain_loop", Landmark = "splash_park", HeightStuds = 4, MinStuds = 12, MaxStuds = 90 },
		{ Track = "pond_loop", Habitat = "green", HeightStuds = 1, MinStuds = 20, MaxStuds = 110 },
	},
	World = { MinStuds = 10, MaxStuds = 140 },
	-- One step per tier, every step above the egg crack (mixed peaks in kit/quality/sound-g6.md): shared sounds made a Rare sound like a Common (G6.1 sound round 1).
	Reveal = { "hatch_reveal_common", "hatch_reveal_uncommon", "hatch_reveal_rare", "hatch_reveal_epic", "hatch_reveal_legendary", "hatch_reveal_mythic", "hatch_reveal_secret" },
	Events = {
		grab = "egg_grab",
		stash = "trunk_stash",
		crack = "egg_crack",
	},
	-- Server notices that carry a sound of their own, by notice key.
	Notices = {
		["Eggs.Delivered"] = "chime",
		["Eggs.DeliveredMany"] = "chime",
		["Eggs.OverflowSold"] = "coin",
		["Eggs.Sold"] = "coin",
		["Home.Upgraded"] = "stinger_levelup",
		["Home.DecorBought"] = "sparkle",
		["Vehicle.CosmeticBought"] = "sparkle",
		["WelcomeBack.Claimed"] = "coin",
	},
	-- Weather beds fade with the weather's look; a call plays now and then while its weather runs, thunder after each flash.
	Weather = {
		Beds = { heatwave = "cicadas_loop", rain = "rain", thunderstorm = "rain", aurora = "aurora_chimes_loop" },
		Calls = { fog = { Track = "foghorn", MinSeconds = 28, MaxSeconds = 50 } },
		Thunder = "thunder",
		IndoorShare = 0.35,
	},
	Race = { Tick = "ui_click", Go = "sparkle", Checkpoint = "ui_click", Medal = "stinger_levelup", Missed = "error_soft" },
	Ui = {
		click = "ui_click",
		open = "menu_open",
		close = "menu_close",
		tab = "tab_switch",
		error = "error_soft",
		success = "sparkle",
	},
	-- Loop = { start, stop } in seconds of the file: a looped bed plays and loops only that window, past a silent or fading head and tail (G6.1 sound round 7).
	-- Each music Volume brings its measured mean to one level under the effects: the raw means ran 89 to 287 (G6.1 sound round 1).
	-- No compressor on the music: at -20 dB it cut the bed's mean by 65 percent and missed the short peaks, so peaks are held by the tracks chosen (G6.1 sound round 6).
	Tracks = {
		music_day_a = { AssetId = 1842914685, Title = "Summer Feels Good", Source = "APM", Volume = 0.6 },
		music_day_b = { AssetId = 1847758889, Title = "We Go Round And Round C", Source = "APM", Volume = 0.6 },
		music_calm_a = { AssetId = 9043887091, Title = "Lo-fi Chill A", Source = "APM", Volume = 0.61 },
		music_calm_b = { AssetId = 1837953051, Title = "Evening Grace Underscore", Source = "APM" },
		music_night_a = { AssetId = 1837257253, Title = "Night Drive", Source = "APM", Volume = 0.7 },
		music_night_b = { AssetId = 1847057478, Title = "Warm Flow A", Source = "APM" },
		music_shop_a = { AssetId = 1840383905, Title = "Happy Shoppers", Source = "APM", Volume = 1.5 },
		music_shop_b = { AssetId = 1845764031, Title = "Bossa Nova Party", Source = "APM", Volume = 0.66 },
		music_event = { AssetId = 1837301451, Title = "Epic Battle Simulator", Source = "APM", Volume = 0.7 },
		stinger_levelup = { AssetId = 139130415724627, Title = "In the Game to Win (stinger)", Source = "APM" },
		-- The UI set sits over the day music's peaks (85 to 101), the success over the error over the click (G6.1 sound round 8).
		ui_click = { AssetId = 9119717529, Title = "Switch Click On Or Off Toggle Button 1", Source = "ProSoundEffects", Volume = 1.3 },
		ui_click_alt = { AssetId = 9120231959, Title = "Trackball Mouse Clicking 2", Source = "ProSoundEffects" },
		menu_open = { AssetId = 9119668978, Title = "Suction Pop 3", Source = "ProSoundEffects", Volume = 0.8 },
		-- Close and tab had raw peaks under 30 and needed Volume 4; these sources need no boost (G6.1 sound round 2).
		menu_close = { AssetId = 9116402961, Title = "Magic Movement Airy Whips Swooshes 67", Source = "ProSoundEffects", Volume = 1.4 },
		tab_switch = { AssetId = 9119717529, Title = "Switch Click On Or Off Toggle Button 1", Source = "ProSoundEffects", Volume = 1.2, Speed = 1.3 },
		error_soft = { AssetId = 9119981676, Title = "Temple Blocks Impact Some Double Hits 21", Source = "ProSoundEffects", Volume = 0.95, Speed = 0.8 },
		purchase = { AssetId = 9113728049, Title = "Cash Register 2", Source = "ProSoundEffects" },
		coin = { AssetId = 9113849492, Title = "Coins Or Keys Jingle 6", Source = "ProSoundEffects", Volume = 2.8 },
		-- The success ding; in the Effects group it is also the getaway, over her honk and bonk (G6.1 sound round 8).
		sparkle = { AssetId = 9126073001, Title = "Synth Sparkle Tone High Pitch Bell Tone Ding", Source = "ProSoundEffects", Volume = 2.6 },
		-- A delivery ding of its own: on the reveal's chime a hatch sounded like a delivery (G6.1 sound round 1).
		chime = { AssetId = 9114302180, Title = "Elevator Bell Synth Chimes 3", Source = "ProSoundEffects", Volume = 1.8 },
		engine = { AssetId = 9125556863, Title = "Ferrari 308 Car Hollow Ticking Engine Start", Source = "ProSoundEffects" },
		-- An old-car ahooga and a small car's door fit a toy car; an air horn and a house door did not (G6.1 sound round 6).
		horn_classic = { AssetId = 9116942696, Title = "Model A Horn 2", Source = "ProSoundEffects", Volume = 0.7 },
		-- The Tune Shop horns, one key per VehicleCosmetics.Horns id. Region plays only the first seconds of a long take.
		horn_duck = { AssetId = 1845384542, Title = "Quack Quack", Source = "APM" },
		horn_melody = { AssetId = 9118193408, Title = "Roach Coach Horn 1", Source = "ProSoundEffects", Region = { 0, 2.6 } },
		horn_train = { AssetId = 9120247994, Title = "Train Horn 1 (diesel, dry)", Source = "ProSoundEffects", Volume = 0.6 },
		horn_squeak = { AssetId = 9120222027, Title = "Toy Squeak 1", Source = "ProSoundEffects" },
		horn_fanfare = { AssetId = 1844584907, Title = "Glamour Fanfare 7", Source = "APM", Region = { 0, 2.2 } },
		door = { AssetId = 9112952572, Title = "1965 Jaguar E- Type Car Driver Door 1", Source = "ProSoundEffects", Volume = 1.1 },
		-- The first birds bed measured a mean of 9 against 25 for the city bed; this one measures 15 over its whole length (G6.1 sound rounds 1 and 6).
		ambient_city = { AssetId = 9112758500, Title = "City Ambience 3", Source = "ProSoundEffects", Volume = 1.5, Loop = { 0.25, 47.95 } },
		ambient_city_night = { AssetId = 9112759731, Title = "City Night Ambience 3", Source = "ProSoundEffects", Loop = { 0.25, 62.05 } },
		-- District beds set to a mean of about 24 (measured PlaybackLoudness at volume 1: surf 42.3, harbor 54.4, lava 104.9, wind 36.7), under the city bed's 27.
		waves_loop = { AssetId = 9119677305, Title = "Surf Ocean Wave Impact On Zuma Beach 4", Source = "ProSoundEffects", Volume = 0.57, Loop = { 0.25, 40 } },
		harbor_loop = { AssetId = 9112791885, Title = "Harbor Constant Water Lap 2", Source = "ProSoundEffects", Volume = 0.44, Loop = { 0.25, 57.6 } },
		lava_rumble_loop = { AssetId = 9112823197, Title = "Lava Rumble 1", Source = "ProSoundEffects", Volume = 0.22, Loop = { 0.25, 50.8 } },
		wind_high_loop = { AssetId = 9125515917, Title = "Eastern Wind Constant Resonant Humming Ambience 1", Source = "ProSoundEffects", Volume = 0.6, Loop = { 0.25, 35.8 } },
		ambient_birds = { AssetId = 9117064941, Title = "Neighborhood Quiet Suburbs Happy Birds 1", Source = "ProSoundEffects", Volume = 2.1, Loop = { 0.5, 115.2 } },
		rain = { AssetId = 9112852836, Title = "Rain Continuous Drizzle 2", Source = "ProSoundEffects" },
		thunder = { AssetId = 9120016037, Title = "Thunder Cracks Big Rumbling Blasts Booming 1", Source = "ProSoundEffects" },
		-- Phase 13 weather beds and calls: no licensed foghorn exists in the store; a ferry horn twice over the water reads as the harbor calling through fog.
		cicadas_loop = { AssetId = 9112757161, Title = "Cicadas Constant 1", Source = "ProSoundEffects", Volume = 0.6, Loop = { 0.5, 55.5 } },
		foghorn = { AssetId = 9114406660, Title = "Ferry Boat Horn Medium Cu Clean Twice 1", Source = "ProSoundEffects", Volume = 0.6, Region = { 0, 7 } },
		aurora_chimes_loop = { AssetId = 9120750072, Title = "Wind Chimes 2", Source = "ProSoundEffects", Volume = 0.5, Loop = { 0.25, 30.8 } },
		alarm = { AssetId = 9113085764, Title = "Alarm Buzzer 5", Source = "ProSoundEffects" },
		siren = { AssetId = 9117810961, Title = "Police Siren Slow Vehicle Away 2", Source = "ProSoundEffects" },
		egg_crack = { AssetId = 9113959343, Title = "Crack Egg Crunchy 11", Source = "ProSoundEffects", Volume = 1.4 },
		-- The loss stays under the delivery, the getaway and the Uncommon reveal and up (G6.1 sound rounds 7 and 8).
		goose_honk = { AssetId = 138096010, Title = "Goose Honk", Source = "Creator Store", Volume = 0.55 },
		-- Peak loudness times Volume matches the honk's, near 160; the walrus clip peaks at 33 (Phase 8 step 1).
		crab_click = { AssetId = 9113957592, Title = "Crab Claw Repetitive Clicks 7", Source = "ProSoundEffects", Volume = 1.4 },
		-- No licensed walrus or sea lion exists in the store; a short bellowing grunt reads as the bark.
		walrus_bark = { AssetId = 9113630344, Title = "Bull Breaths 14", Source = "ProSoundEffects", Volume = 4.5 },
		cat_hiss = { AssetId = 9120042809, Title = "Tiger Hiss 4", Source = "ProSoundEffects", Volume = 2.4 },
		-- Raw peaks against the honk's 295 at Volume 1: tired roar 197, servo 104, hawk 92, lion blast 266, whale 74 (Phase 12 step 5).
		-- No licensed bear take exists; a tired, pitched down roar reads as a sleepy old bear.
		bear_growl = { AssetId = 9116304872, Title = "Lion Roar Tired 12", Source = "ProSoundEffects", Volume = 0.8 },
		-- No licensed robot voice under four seconds turned up; a servo squeal reads as a toy machine.
		robot_chirp = { AssetId = 9118340319, Title = "Robot Servo 12", Source = "ProSoundEffects", Volume = 1.5, Region = { 0, 1.4 } },
		eagle_screech = { AssetId = 9125598512, Title = "Hawk Bird Screeching Calls Long Whining Squeaks 1", Source = "ProSoundEffects", Volume = 1.7 },
		-- Slowed so a short lion blast sounds big and old.
		rex_roar = { AssetId = 9116302511, Title = "Lion Roar Short Blast Attack Angry Sharp 4", Source = "ProSoundEffects", Volume = 0.6, Speed = 0.8 },
		whale_call = { AssetId = 9126210261, Title = "Whale Vocal Underwater Talk With Sea Creature 1", Source = "ProSoundEffects", Volume = 2.1, Region = { 0, 2.6 } },
		bonk = { AssetId = 3765689841, Title = "Cartoon Bonk", Source = "Creator Store", Volume = 0.42 },
		chase_tune = { AssetId = 1844630869, Title = "Comedic Chase", Source = "APM", Volume = 0.4 },
		guardian_lunge = { AssetId = 9126229255, Title = "Whoosh By Fast Airy Swooshing Whipping Thuds", Source = "ProSoundEffects", Volume = 0.5 },
		engine_loop_small = { AssetId = 9112787518, Title = "Go Kart Engine Constant 2", Source = "ProSoundEffects", Volume = 0.75, Loop = { 0.25, 41.05 } },
		-- The squeal holds from 1.1 s to 4.0 s; the file around it is silence and a fade, which a held slide heard as a dropout. Raised a step so a heavy squeal reads light.
		tire_skid = { AssetId = 9120399191, Title = "Vehicle Skids Long Heavy Tire Squeal 4", Source = "ProSoundEffects", Volume = 0.7, Speed = 1.2, Loop = { 1.1, 4 } },
		car_land = { AssetId = 9113480915, Title = "Body Fall Thud 2", Source = "ProSoundEffects", Volume = 1.4 },
		car_bump = { AssetId = 9117447963, Title = "Plastic Break Impact Plastic Window Thud 2", Source = "ProSoundEffects", Volume = 0.5 },
		nitro_whoosh = { AssetId = 9114439997, Title = "Fire Whoosh 14", Source = "ProSoundEffects", Volume = 0.8 },
		fireworks = { AssetId = 9114447104, Title = "Fireworks Fast 2", Source = "ProSoundEffects" },
		-- The high and low tones up close are the first 1.6 s (loudness near 190, then the engine drives away); kept under the honk's 160.
		siren_engine = { AssetId = 9119163723, Title = "Siren Start And Away 1", Source = "ProSoundEffects", Volume = 0.65, Region = { 0, 1.6 } },
		-- The bubble pops measured near silent (peak loudness 1 to 8, against 300 to 400 for the bonk); G6.1 sound.
		egg_grab = { AssetId = 9113537815, Title = "Boink Wet Suction Pop Blip Hollow 3", Source = "ProSoundEffects", Volume = 0.4 },
		trunk_stash = { AssetId = 9113205534, Title = "Audi Car Trunk Opening Closing 1", Source = "ProSoundEffects", Volume = 1.2 },
		-- The soft chime family peaked near 19, under the egg crack it follows; these step up by tier (G6.1 sound round 1).
		hatch_reveal_common = { AssetId = 9116423786, Title = "Magic Transformation 33", Source = "ProSoundEffects", Volume = 1.7 },
		hatch_reveal_uncommon = { AssetId = 9116426026, Title = "Magic Transformation 7", Source = "ProSoundEffects", Volume = 1.3 },
		hatch_reveal_rare = { AssetId = 9116421639, Title = "Magic Transformation 8", Source = "ProSoundEffects", Volume = 0.9 },
		-- From Epic up each tier is its own sting, so a Secret never sounds like a louder Legendary (G6.1 sound round 2).
		-- Each sting's peak amplitude times its Volume times the Ui group stays under 0.9; at 1.7 the Secret reached 1.02 and clipped (G6.1 sound round 8).
		hatch_reveal_epic = { AssetId = 1845399641, Title = "Ta Dah", Source = "APM", Volume = 1.55 },
		hatch_reveal_legendary = { AssetId = 1841977084, Title = "Happy Daydream (sting)", Source = "APM", Volume = 0.87 },
		hatch_reveal_mythic = { AssetId = 1845411858, Title = "Top Prize", Source = "APM", Volume = 1.55 },
		hatch_reveal_secret = { AssetId = 1844584907, Title = "Glamour Fanfare 7", Source = "APM", Volume = 1.48 },
		fountain_loop = { AssetId = 9120557629, Title = "Water Fountain 1", Source = "ProSoundEffects", Volume = 0.6 },
		-- Lapping water for a still pond; the waterfall bed measured a mean of 18 and needed a boost (G6.1 sound round 4).
		pond_loop = { AssetId = 9120571708, Title = "Water Lap Light Water Onto Rocks 2", Source = "ProSoundEffects", Volume = 0.32, Loop = { 0.25, 39.6 } },
		-- The call sounds (Addendum 01 section 13): one shots peak near the honk's 160 times Volume, the beds sit near the fountain's mean of 32. Raw peaks: chirp 34, bell 78, hiss 434, slide whistle 26, whimper 120.
		call_chirp = { AssetId = 9125711308, Title = "Nextel Phone Receiving Beeps 5", Source = "ProSoundEffects", Volume = 3.5 },
		-- The bell rings for its first 1.5 s; the rest of the file is a faint tail.
		fire_bell = { AssetId = 9125544264, Title = "Elevator Alarm Bell Emergency Several Rings", Source = "ProSoundEffects", Volume = 2, Region = { 0, 1.6 } },
		fire_crackle_loop = { AssetId = 9112780462, Title = "Fireplace Constant Burning Flame 4", Source = "ProSoundEffects", Volume = 2.4, Loop = { 1, 42.5 } },
		hose_spray_loop = { AssetId = 9126200774, Title = "Water Spray Snakes Spluttery Hose Water Dirt 2", Source = "ProSoundEffects", Volume = 1.1, Loop = { 0.5, 8 } },
		-- A scuba regulator's rush reads as steam; the licensed steam takes were thumps or missing.
		steam_hiss = { AssetId = 9113073932, Title = "Air Regulator Scuba Tank 4", Source = "ProSoundEffects", Volume = 0.35, Region = { 0.25, 2.25 } },
		sneak_alert = { AssetId = 9119197913, Title = "Slide Whistle 2", Source = "ProSoundEffects", Volume = 5 },
		-- No licensed puppy whine turned up in the store; a small canine whimper, kept soft because it loops near the pet.
		lost_pet_cry = { AssetId = 9113951726, Title = "Coyote Cu Whimpering Yelping Crying 6", Source = "ProSoundEffects", Volume = 0.7, Loop = { 0.25, 3.75 } },
		-- No licensed power-up one shot turned up for the laser fence; the start of a buzzy force field hum stands in (12-STUDIO-WORKFLOW section 7).
		gate_lock_on = { AssetId = 9114524164, Title = "Force Field Constant Sci Fi 1", Source = "ProSoundEffects", Volume = 0.8, Region = { 0, 1.4 } },
		gate_lock_off = { AssetId = 9117869243, Title = "Power Down 1", Source = "ProSoundEffects", Volume = 0.8 },
	},
	SearchNeeded = {
		"footstep_pavement",
		"footstep_sand",
		"footstep_grass",
		"engine_loop_sport",
		"raccoon_chitter",
		"treadmill_loop",
		"rank_up_fanfare",
		"quest_complete",
		"notification_soft",
		-- No match in the ProSoundEffects library (searched 2026-12-10: arcade, pinball, airport, terminal, airliner).
		"arcade_ambience",
		"airport_ambience",
	},
}
