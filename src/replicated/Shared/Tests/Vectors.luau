--!nonstrict
-- Reference results for the unit tests. The same values as kit/data/test-vectors.json, written by the same script.
-- Never edit by hand. kit/07-ECONOMY.md section 10 says what each field means.
return {
	note = "Reference results computed by kit/tools/generate_config.py. Unit tests must reproduce every value within 1e-6 relative error (strings exactly). What each group's fields mean is listed in kit/07-ECONOMY.md section 10.",
	luckAdjustedOdds = {
		{
			egg = "green_egg",
			luck = 1,
			effectiveLuck = 1,
			percents = {
				{
					pet = "green_duckling",
					percent = 31,
				},
				{
					pet = "green_pond_frog",
					percent = 31,
				},
				{
					pet = "green_koi",
					percent = 13,
				},
				{
					pet = "green_park_squirrel",
					percent = 13,
				},
				{
					pet = "green_painted_turtle",
					percent = 4.5,
				},
				{
					pet = "green_mallard",
					percent = 4.5,
				},
				{
					pet = "green_silver_swan",
					percent = 2.4,
				},
				{
					pet = "green_golden_goose",
					percent = 0.5,
				},
				{
					pet = "green_lotus_drake",
					percent = 0.09,
				},
				{
					pet = "green_gosling_supreme",
					percent = 0.01,
				},
			},
		},
		{
			egg = "green_egg",
			luck = 1.25,
			effectiveLuck = 1.25,
			percents = {
				{
					pet = "green_duckling",
					percent = 30.097087379,
				},
				{
					pet = "green_pond_frog",
					percent = 30.097087379,
				},
				{
					pet = "green_koi",
					percent = 12.621359223,
				},
				{
					pet = "green_park_squirrel",
					percent = 12.621359223,
				},
				{
					pet = "green_painted_turtle",
					percent = 5.461165049,
				},
				{
					pet = "green_mallard",
					percent = 5.461165049,
				},
				{
					pet = "green_silver_swan",
					percent = 2.912621359,
				},
				{
					pet = "green_golden_goose",
					percent = 0.606796117,
				},
				{
					pet = "green_lotus_drake",
					percent = 0.109223301,
				},
				{
					pet = "green_gosling_supreme",
					percent = 0.012135922,
				},
			},
		},
		{
			egg = "green_egg",
			luck = 2,
			effectiveLuck = 2,
			percents = {
				{
					pet = "green_duckling",
					percent = 27.678571429,
				},
				{
					pet = "green_pond_frog",
					percent = 27.678571429,
				},
				{
					pet = "green_koi",
					percent = 11.607142857,
				},
				{
					pet = "green_park_squirrel",
					percent = 11.607142857,
				},
				{
					pet = "green_painted_turtle",
					percent = 8.035714286,
				},
				{
					pet = "green_mallard",
					percent = 8.035714286,
				},
				{
					pet = "green_silver_swan",
					percent = 4.285714286,
				},
				{
					pet = "green_golden_goose",
					percent = 0.892857143,
				},
				{
					pet = "green_lotus_drake",
					percent = 0.160714286,
				},
				{
					pet = "green_gosling_supreme",
					percent = 0.017857143,
				},
			},
		},
		{
			egg = "green_egg",
			luck = 3.5,
			effectiveLuck = 3.5,
			percents = {
				{
					pet = "green_duckling",
					percent = 23.846153846,
				},
				{
					pet = "green_pond_frog",
					percent = 23.846153846,
				},
				{
					pet = "green_koi",
					percent = 10,
				},
				{
					pet = "green_park_squirrel",
					percent = 10,
				},
				{
					pet = "green_painted_turtle",
					percent = 12.115384615,
				},
				{
					pet = "green_mallard",
					percent = 12.115384615,
				},
				{
					pet = "green_silver_swan",
					percent = 6.461538462,
				},
				{
					pet = "green_golden_goose",
					percent = 1.346153846,
				},
				{
					pet = "green_lotus_drake",
					percent = 0.242307692,
				},
				{
					pet = "green_gosling_supreme",
					percent = 0.026923077,
				},
			},
		},
		{
			egg = "green_egg_night",
			luck = 1,
			effectiveLuck = 1,
			percents = {
				{
					pet = "green_duckling",
					percent = 25,
				},
				{
					pet = "green_pond_frog",
					percent = 25,
				},
				{
					pet = "green_firefly",
					percent = 30,
				},
				{
					pet = "green_night_heron",
					percent = 14,
				},
				{
					pet = "green_moon_toad",
					percent = 5,
				},
				{
					pet = "green_lantern_koi",
					percent = 0.9,
				},
				{
					pet = "green_lotus_drake",
					percent = 0.09,
				},
				{
					pet = "green_gosling_supreme",
					percent = 0.01,
				},
			},
		},
		{
			egg = "green_egg_night",
			luck = 1.25,
			effectiveLuck = 1.25,
			percents = {
				{
					pet = "green_duckling",
					percent = 23.80952381,
				},
				{
					pet = "green_pond_frog",
					percent = 23.80952381,
				},
				{
					pet = "green_firefly",
					percent = 28.571428571,
				},
				{
					pet = "green_night_heron",
					percent = 16.666666667,
				},
				{
					pet = "green_moon_toad",
					percent = 5.952380952,
				},
				{
					pet = "green_lantern_koi",
					percent = 1.071428571,
				},
				{
					pet = "green_lotus_drake",
					percent = 0.107142857,
				},
				{
					pet = "green_gosling_supreme",
					percent = 0.011904762,
				},
			},
		},
		{
			egg = "green_egg_night",
			luck = 2,
			effectiveLuck = 2,
			percents = {
				{
					pet = "green_duckling",
					percent = 20.833333333,
				},
				{
					pet = "green_pond_frog",
					percent = 20.833333333,
				},
				{
					pet = "green_firefly",
					percent = 25,
				},
				{
					pet = "green_night_heron",
					percent = 23.333333333,
				},
				{
					pet = "green_moon_toad",
					percent = 8.333333333,
				},
				{
					pet = "green_lantern_koi",
					percent = 1.5,
				},
				{
					pet = "green_lotus_drake",
					percent = 0.15,
				},
				{
					pet = "green_gosling_supreme",
					percent = 0.016666667,
				},
			},
		},
		{
			egg = "green_egg_night",
			luck = 3.5,
			effectiveLuck = 3.5,
			percents = {
				{
					pet = "green_duckling",
					percent = 16.666666667,
				},
				{
					pet = "green_pond_frog",
					percent = 16.666666667,
				},
				{
					pet = "green_firefly",
					percent = 20,
				},
				{
					pet = "green_night_heron",
					percent = 32.666666667,
				},
				{
					pet = "green_moon_toad",
					percent = 11.666666667,
				},
				{
					pet = "green_lantern_koi",
					percent = 2.1,
				},
				{
					pet = "green_lotus_drake",
					percent = 0.21,
				},
				{
					pet = "green_gosling_supreme",
					percent = 0.023333333,
				},
			},
		},
		{
			egg = "green_egg_golden",
			luck = 1,
			effectiveLuck = 1,
			percents = {
				{
					pet = "green_silver_swan",
					percent = 30,
				},
				{
					pet = "green_moon_toad",
					percent = 30,
				},
				{
					pet = "green_golden_goose",
					percent = 17.5,
				},
				{
					pet = "green_lantern_koi",
					percent = 17.5,
				},
				{
					pet = "green_lotus_drake",
					percent = 4.5,
				},
				{
					pet = "green_gosling_supreme",
					percent = 0.5,
				},
			},
		},
		{
			egg = "green_egg_golden",
			luck = 1.25,
			effectiveLuck = 1.25,
			percents = {
				{
					pet = "green_silver_swan",
					percent = 30,
				},
				{
					pet = "green_moon_toad",
					percent = 30,
				},
				{
					pet = "green_golden_goose",
					percent = 17.5,
				},
				{
					pet = "green_lantern_koi",
					percent = 17.5,
				},
				{
					pet = "green_lotus_drake",
					percent = 4.5,
				},
				{
					pet = "green_gosling_supreme",
					percent = 0.5,
				},
			},
		},
		{
			egg = "green_egg_golden",
			luck = 2,
			effectiveLuck = 2,
			percents = {
				{
					pet = "green_silver_swan",
					percent = 30,
				},
				{
					pet = "green_moon_toad",
					percent = 30,
				},
				{
					pet = "green_golden_goose",
					percent = 17.5,
				},
				{
					pet = "green_lantern_koi",
					percent = 17.5,
				},
				{
					pet = "green_lotus_drake",
					percent = 4.5,
				},
				{
					pet = "green_gosling_supreme",
					percent = 0.5,
				},
			},
		},
		{
			egg = "green_egg_golden",
			luck = 3.5,
			effectiveLuck = 3.5,
			percents = {
				{
					pet = "green_silver_swan",
					percent = 30,
				},
				{
					pet = "green_moon_toad",
					percent = 30,
				},
				{
					pet = "green_golden_goose",
					percent = 17.5,
				},
				{
					pet = "green_lantern_koi",
					percent = 17.5,
				},
				{
					pet = "green_lotus_drake",
					percent = 4.5,
				},
				{
					pet = "green_gosling_supreme",
					percent = 0.5,
				},
			},
		},
		{
			egg = "harbor_egg_meteor",
			luck = 1,
			effectiveLuck = 3,
			percents = {
				{
					pet = "harbor_wharf_mouse",
					percent = 17.857142857,
				},
				{
					pet = "harbor_sardine",
					percent = 17.857142857,
				},
				{
					pet = "harbor_ink_squid",
					percent = 21.428571429,
				},
				{
					pet = "harbor_foghorn_owl",
					percent = 30,
				},
				{
					pet = "harbor_phantom_shark",
					percent = 10.714285714,
				},
				{
					pet = "harbor_beacon_narwhal",
					percent = 1.928571429,
				},
				{
					pet = "harbor_kraken_kid",
					percent = 0.192857143,
				},
				{
					pet = "harbor_walrus_pup",
					percent = 0.021428571,
				},
			},
		},
		{
			egg = "harbor_egg_meteor",
			luck = 1.25,
			effectiveLuck = 3.75,
			percents = {
				{
					pet = "harbor_wharf_mouse",
					percent = 16.129032258,
				},
				{
					pet = "harbor_sardine",
					percent = 16.129032258,
				},
				{
					pet = "harbor_ink_squid",
					percent = 19.35483871,
				},
				{
					pet = "harbor_foghorn_owl",
					percent = 33.870967742,
				},
				{
					pet = "harbor_phantom_shark",
					percent = 12.096774194,
				},
				{
					pet = "harbor_beacon_narwhal",
					percent = 2.177419355,
				},
				{
					pet = "harbor_kraken_kid",
					percent = 0.217741935,
				},
				{
					pet = "harbor_walrus_pup",
					percent = 0.024193548,
				},
			},
		},
		{
			egg = "harbor_egg_meteor",
			luck = 2,
			effectiveLuck = 6,
			percents = {
				{
					pet = "harbor_wharf_mouse",
					percent = 12.5,
				},
				{
					pet = "harbor_sardine",
					percent = 12.5,
				},
				{
					pet = "harbor_ink_squid",
					percent = 15,
				},
				{
					pet = "harbor_foghorn_owl",
					percent = 42,
				},
				{
					pet = "harbor_phantom_shark",
					percent = 15,
				},
				{
					pet = "harbor_beacon_narwhal",
					percent = 2.7,
				},
				{
					pet = "harbor_kraken_kid",
					percent = 0.27,
				},
				{
					pet = "harbor_walrus_pup",
					percent = 0.03,
				},
			},
		},
		{
			egg = "harbor_egg_meteor",
			luck = 3.5,
			effectiveLuck = 10.5,
			percents = {
				{
					pet = "harbor_wharf_mouse",
					percent = 8.620689655,
				},
				{
					pet = "harbor_sardine",
					percent = 8.620689655,
				},
				{
					pet = "harbor_ink_squid",
					percent = 10.344827586,
				},
				{
					pet = "harbor_foghorn_owl",
					percent = 50.689655172,
				},
				{
					pet = "harbor_phantom_shark",
					percent = 18.103448276,
				},
				{
					pet = "harbor_beacon_narwhal",
					percent = 3.25862069,
				},
				{
					pet = "harbor_kraken_kid",
					percent = 0.325862069,
				},
				{
					pet = "harbor_walrus_pup",
					percent = 0.036206897,
				},
			},
		},
		{
			egg = "cloud_egg",
			luck = 1,
			effectiveLuck = 1,
			percents = {
				{
					pet = "cloud_lamb",
					percent = 31,
				},
				{
					pet = "cloud_sun_finch",
					percent = 31,
				},
				{
					pet = "cloud_sky_bunny",
					percent = 13,
				},
				{
					pet = "cloud_rainbow_koi",
					percent = 13,
				},
				{
					pet = "cloud_halo_kitten",
					percent = 4.5,
				},
				{
					pet = "cloud_wind_fox",
					percent = 4.5,
				},
				{
					pet = "cloud_pegasus",
					percent = 2.4,
				},
				{
					pet = "cloud_starlight_unicorn",
					percent = 0.5,
				},
				{
					pet = "cloud_celestial_dragon",
					percent = 0.09,
				},
				{
					pet = "cloud_whalelet",
					percent = 0.01,
				},
			},
		},
		{
			egg = "cloud_egg",
			luck = 1.25,
			effectiveLuck = 1.25,
			percents = {
				{
					pet = "cloud_lamb",
					percent = 30.097087379,
				},
				{
					pet = "cloud_sun_finch",
					percent = 30.097087379,
				},
				{
					pet = "cloud_sky_bunny",
					percent = 12.621359223,
				},
				{
					pet = "cloud_rainbow_koi",
					percent = 12.621359223,
				},
				{
					pet = "cloud_halo_kitten",
					percent = 5.461165049,
				},
				{
					pet = "cloud_wind_fox",
					percent = 5.461165049,
				},
				{
					pet = "cloud_pegasus",
					percent = 2.912621359,
				},
				{
					pet = "cloud_starlight_unicorn",
					percent = 0.606796117,
				},
				{
					pet = "cloud_celestial_dragon",
					percent = 0.109223301,
				},
				{
					pet = "cloud_whalelet",
					percent = 0.012135922,
				},
			},
		},
		{
			egg = "cloud_egg",
			luck = 2,
			effectiveLuck = 2,
			percents = {
				{
					pet = "cloud_lamb",
					percent = 27.678571429,
				},
				{
					pet = "cloud_sun_finch",
					percent = 27.678571429,
				},
				{
					pet = "cloud_sky_bunny",
					percent = 11.607142857,
				},
				{
					pet = "cloud_rainbow_koi",
					percent = 11.607142857,
				},
				{
					pet = "cloud_halo_kitten",
					percent = 8.035714286,
				},
				{
					pet = "cloud_wind_fox",
					percent = 8.035714286,
				},
				{
					pet = "cloud_pegasus",
					percent = 4.285714286,
				},
				{
					pet = "cloud_starlight_unicorn",
					percent = 0.892857143,
				},
				{
					pet = "cloud_celestial_dragon",
					percent = 0.160714286,
				},
				{
					pet = "cloud_whalelet",
					percent = 0.017857143,
				},
			},
		},
		{
			egg = "cloud_egg",
			luck = 3.5,
			effectiveLuck = 3.5,
			percents = {
				{
					pet = "cloud_lamb",
					percent = 23.846153846,
				},
				{
					pet = "cloud_sun_finch",
					percent = 23.846153846,
				},
				{
					pet = "cloud_sky_bunny",
					percent = 10,
				},
				{
					pet = "cloud_rainbow_koi",
					percent = 10,
				},
				{
					pet = "cloud_halo_kitten",
					percent = 12.115384615,
				},
				{
					pet = "cloud_wind_fox",
					percent = 12.115384615,
				},
				{
					pet = "cloud_pegasus",
					percent = 6.461538462,
				},
				{
					pet = "cloud_starlight_unicorn",
					percent = 1.346153846,
				},
				{
					pet = "cloud_celestial_dragon",
					percent = 0.242307692,
				},
				{
					pet = "cloud_whalelet",
					percent = 0.026923077,
				},
			},
		},
		{
			egg = "royal_egg",
			luck = 1,
			effectiveLuck = 1,
			percents = {
				{
					pet = "royal_corgi",
					percent = 35,
				},
				{
					pet = "royal_velvet_cat",
					percent = 35,
				},
				{
					pet = "royal_crown_swan",
					percent = 14,
				},
				{
					pet = "royal_gem_tortoise",
					percent = 14,
				},
				{
					pet = "royal_king_lion",
					percent = 1.8,
				},
				{
					pet = "royal_diamond_dragon",
					percent = 0.2,
				},
			},
		},
		{
			egg = "royal_egg",
			luck = 1.25,
			effectiveLuck = 1.25,
			percents = {
				{
					pet = "royal_corgi",
					percent = 35,
				},
				{
					pet = "royal_velvet_cat",
					percent = 35,
				},
				{
					pet = "royal_crown_swan",
					percent = 14,
				},
				{
					pet = "royal_gem_tortoise",
					percent = 14,
				},
				{
					pet = "royal_king_lion",
					percent = 1.8,
				},
				{
					pet = "royal_diamond_dragon",
					percent = 0.2,
				},
			},
		},
		{
			egg = "royal_egg",
			luck = 2,
			effectiveLuck = 2,
			percents = {
				{
					pet = "royal_corgi",
					percent = 35,
				},
				{
					pet = "royal_velvet_cat",
					percent = 35,
				},
				{
					pet = "royal_crown_swan",
					percent = 14,
				},
				{
					pet = "royal_gem_tortoise",
					percent = 14,
				},
				{
					pet = "royal_king_lion",
					percent = 1.8,
				},
				{
					pet = "royal_diamond_dragon",
					percent = 0.2,
				},
			},
		},
		{
			egg = "royal_egg",
			luck = 3.5,
			effectiveLuck = 3.5,
			percents = {
				{
					pet = "royal_corgi",
					percent = 35,
				},
				{
					pet = "royal_velvet_cat",
					percent = 35,
				},
				{
					pet = "royal_crown_swan",
					percent = 14,
				},
				{
					pet = "royal_gem_tortoise",
					percent = 14,
				},
				{
					pet = "royal_king_lion",
					percent = 1.8,
				},
				{
					pet = "royal_diamond_dragon",
					percent = 0.2,
				},
			},
		},
	},
	finishChances = {
		{
			luck = 1,
			percents = {
				Rainbow = 0.02,
				Diamond = 0.2,
				Gold = 2,
				Normal = 97.78,
			},
		},
		{
			luck = 2,
			percents = {
				Rainbow = 0.04,
				Diamond = 0.4,
				Gold = 4,
				Normal = 95.56,
			},
		},
		{
			luck = 10,
			percents = {
				Rainbow = 0.2,
				Diamond = 2,
				Gold = 20,
				Normal = 77.8,
			},
		},
		{
			luck = 40,
			percents = {
				Rainbow = 0.8,
				Diamond = 8,
				Gold = 41.2,
				Normal = 50,
			},
		},
	},
	sizeChances = {
		{
			luck = 1,
			percents = {
				Huge = 0.3,
				Big = 4,
				Regular = 95.7,
			},
		},
		{
			luck = 2,
			percents = {
				Huge = 0.6,
				Big = 8,
				Regular = 91.4,
			},
		},
		{
			luck = 10,
			percents = {
				Huge = 3,
				Big = 40,
				Regular = 57,
			},
		},
		{
			luck = 40,
			percents = {
				Huge = 12,
				Big = 38,
				Regular = 50,
			},
		},
	},
	petIncomePerSecond = {
		{
			pet = "green_duckling",
			ownerReach = 1,
			finish = "Normal",
			size = "Regular",
			auras = {},
			showcase = false,
			income = 1,
		},
		{
			pet = "green_golden_goose",
			ownerReach = 1,
			finish = "Gold",
			size = "Big",
			auras = {},
			showcase = true,
			income = 135,
		},
		{
			pet = "cloud_whalelet",
			ownerReach = 9,
			finish = "Rainbow",
			size = "Huge",
			auras = {
				"aurora",
				"stardust",
			},
			showcase = true,
			income = 15840000000,
		},
		{
			pet = "cloud_whalelet",
			ownerReach = 3,
			finish = "Normal",
			size = "Regular",
			auras = {},
			showcase = false,
			income = 10000,
		},
		{
			pet = "royal_king_lion",
			ownerReach = 5,
			finish = "Normal",
			size = "Regular",
			auras = {
				"sunkissed",
			},
			showcase = false,
			income = 22500,
		},
		{
			pet = "ember_phoenix",
			ownerReach = 8,
			finish = "Diamond",
			size = "Regular",
			auras = {
				"stormcharged",
			},
			showcase = true,
			income = 21600000,
		},
		{
			pet = "harbor_octopus",
			ownerReach = 2,
			finish = "Normal",
			size = "Big",
			auras = {},
			showcase = false,
			income = 75,
		},
	},
	playerMultiplier = {
		{
			args = {
				rank = 0,
			},
			mult = 1,
		},
		{
			args = {
				rank = 3,
			},
			mult = 2.5,
		},
		{
			args = {
				rank = 6,
				cash_pass = true,
			},
			mult = 8,
		},
		{
			args = {
				rank = 2,
				vip = true,
				friends = 5,
				group = true,
				index_bonus = 0.15,
			},
			mult = 3.5,
		},
		{
			args = {
				rank = 20,
				cash_pass = true,
				vip = true,
				friends = 3,
				group = true,
				index_bonus = 0.15,
				boosts = 4,
			},
			mult = 154,
		},
		{
			args = {
				rank = 1,
				boosts = 8,
			},
			mult = 6,
		},
		{
			args = {
				rank = 4,
				friends = 2,
				global_cash = 2,
			},
			mult = 7.199999999999999,
		},
	},
	sprint = {
		xpToNext = {
			["0"] = 40,
			["1"] = 52,
			["10"] = 160,
			["43"] = 556,
		},
		totalXpToLevel = {
			["2"] = 92,
			["7"] = 532,
			["12"] = 1272,
			["44"] = 13112,
		},
		recommendedLevelByDistrict = {
			green = 0,
			boardwalk = 2,
			harbor = 7,
			downtown = 12,
			hills = 17,
			neon = 23,
			skyport = 29,
			ember = 35,
			cloud = 41,
		},
		walkSpeedAtLevel = {
			["0"] = 18,
			["10"] = 23,
			["44"] = 40,
		},
	},
	raceParSeconds = {
		{
			route = "loop_sprint",
			car = "bean",
			length = 2287,
			Bronze = 91.48,
			Silver = 73.7741935483871,
			Gold = 61.810810810810814,
		},
		{
			route = "loop_sprint",
			car = "gull_gt",
			length = 2287,
			Bronze = 46.673469387755105,
			Silver = 37.63989466754444,
			Gold = 31.536127964699396,
		},
		{
			route = "loop_sprint",
			car = "bay_legend",
			length = 2287,
			Bronze = 19.058333333333334,
			Silver = 15.369623655913978,
			Gold = 12.877252252252253,
		},
		{
			route = "downtown_circuit",
			car = "bean",
			length = 1800,
			Bronze = 72,
			Silver = 58.064516129032256,
			Gold = 48.648648648648646,
		},
		{
			route = "downtown_circuit",
			car = "gull_gt",
			length = 1800,
			Bronze = 36.734693877551024,
			Silver = 29.624753127057275,
			Gold = 24.820739106453395,
		},
		{
			route = "downtown_circuit",
			car = "bay_legend",
			length = 1800,
			Bronze = 15,
			Silver = 12.096774193548386,
			Gold = 10.135135135135135,
		},
		{
			route = "coast_run",
			car = "bean",
			length = 2200,
			Bronze = 88,
			Silver = 70.96774193548387,
			Gold = 59.45945945945946,
		},
		{
			route = "coast_run",
			car = "gull_gt",
			length = 2200,
			Bronze = 44.89795918367347,
			Silver = 36.20803159973667,
			Gold = 30.33645890788748,
		},
		{
			route = "coast_run",
			car = "bay_legend",
			length = 2200,
			Bronze = 18.333333333333332,
			Silver = 14.784946236559138,
			Gold = 12.387387387387388,
		},
		{
			route = "harbor_dash",
			car = "bean",
			length = 3120,
			Bronze = 124.8,
			Silver = 100.64516129032258,
			Gold = 84.32432432432432,
		},
		{
			route = "harbor_dash",
			car = "gull_gt",
			length = 3120,
			Bronze = 63.673469387755105,
			Silver = 51.34957208689928,
			Gold = 43.02261445118588,
		},
		{
			route = "harbor_dash",
			car = "bay_legend",
			length = 3120,
			Bronze = 26,
			Silver = 20.96774193548387,
			Gold = 17.56756756756757,
		},
		{
			route = "hill_climb",
			car = "bean",
			length = 1470,
			Bronze = 58.8,
			Silver = 47.41935483870968,
			Gold = 39.729729729729726,
		},
		{
			route = "hill_climb",
			car = "gull_gt",
			length = 1470,
			Bronze = 30,
			Silver = 24.193548387096776,
			Gold = 20.27027027027027,
		},
		{
			route = "hill_climb",
			car = "bay_legend",
			length = 1470,
			Bronze = 12.25,
			Silver = 9.879032258064516,
			Gold = 8.277027027027028,
		},
		{
			route = "bridge_blitz",
			car = "bean",
			length = 2300,
			Bronze = 92,
			Silver = 74.19354838709677,
			Gold = 62.16216216216216,
		},
		{
			route = "bridge_blitz",
			car = "gull_gt",
			length = 2300,
			Bronze = 46.93877551020408,
			Silver = 37.85385121790652,
			Gold = 31.715388858246,
		},
		{
			route = "bridge_blitz",
			car = "bay_legend",
			length = 2300,
			Bronze = 19.166666666666668,
			Silver = 15.456989247311826,
			Gold = 12.95045045045045,
		},
	},
	offlineEarnings = {
		{
			income = 100,
			elapsedSeconds = 3600,
			homeTier = 1,
			member = false,
			cash = 180000,
		},
		{
			income = 100,
			elapsedSeconds = 86400,
			homeTier = 1,
			member = false,
			cash = 360000,
		},
		{
			income = 5000,
			elapsedSeconds = 86400,
			homeTier = 7,
			member = true,
			cash = 216000000,
		},
	},
	cashMinutesValue = {
		{
			minutes = 5,
			income = 0,
			reach = 1,
			cash = 4800,
		},
		{
			minutes = 60,
			income = 2500,
			reach = 4,
			cash = 9000000,
		},
		{
			minutes = 20,
			income = 10,
			reach = 3,
			cash = 480000,
		},
	},
	jobPay = {
		{
			job = "delivery",
			reach = 1,
			speedBonus = 0,
			streakBonus = 0,
			roleBonus = 0,
			playerMult = 1,
			cash = 800,
		},
		{
			job = "taxi",
			reach = 4,
			speedBonus = 0.5,
			streakBonus = 0.25,
			roleBonus = 0.25,
			playerMult = 2.5,
			cash = 528000.0000000001,
		},
		{
			job = "rescue",
			reach = 9,
			speedBonus = 0,
			streakBonus = 0,
			roleBonus = 0.25,
			playerMult = 22,
			cash = 11440000000,
		},
		{
			job = "patrol",
			reach = 3,
			speedBonus = 0,
			streakBonus = 0,
			roleBonus = 0,
			playerMult = 1.5,
			cash = 7500,
		},
	},
	totalLuck = {
		{
			args = {},
			luck = 1,
			boughtLuck = 0,
		},
		{
			args = {
				charm_percent = 50,
				index_percent = 5,
				rank = 20,
				lucky_hatcher = true,
				potion = true,
				personal_boost = true,
				server_boost = true,
			},
			luck = 5.3,
			boughtLuck = 4.25,
		},
		{
			args = {
				charm_percent = 15,
				rank = 3,
			},
			luck = 1.3,
			boughtLuck = 0.30000000000000004,
		},
		{
			args = {
				potion = true,
				server_boost = true,
			},
			luck = 2.5,
			boughtLuck = 1.5,
		},
		{
			args = {
				charm_percent = 50,
				index_percent = 5,
				rank = 20,
				lucky_hatcher = true,
				potion = true,
				personal_boost = true,
				server_boost = true,
				restricted = true,
			},
			luck = 1.05,
			boughtLuck = 0,
		},
		{
			args = {
				charm_percent = 10,
				rank = 2,
				global_bonus = 0.5,
			},
			luck = 1.7,
			boughtLuck = 0.2,
		},
		{
			args = {
				index_percent = 5,
				rank = 1,
				global_bonus = 0.25,
				restricted = true,
			},
			luck = 1.3,
			boughtLuck = 0,
		},
		{
			args = {
				rank = 4,
			},
			luck = 1.2,
			boughtLuck = 0.2,
		},
		{
			args = {
				rank = 4,
				restricted = true,
			},
			luck = 1,
			boughtLuck = 0,
		},
		{
			args = {
				index_percent = 5,
			},
			luck = 1.05,
			boughtLuck = 0,
		},
	},
	formatNumber = {
		{
			n = 0,
			text = "0",
		},
		{
			n = 7,
			text = "7",
		},
		{
			n = 999,
			text = "999",
		},
		{
			n = 999.99,
			text = "999",
		},
		{
			n = 1000,
			text = "1K",
		},
		{
			n = 1234,
			text = "1.23K",
		},
		{
			n = 12345,
			text = "12.3K",
		},
		{
			n = 123456,
			text = "123K",
		},
		{
			n = 999999,
			text = "999K",
		},
		{
			n = 1000000,
			text = "1M",
		},
		{
			n = 1500000000,
			text = "1.5B",
		},
		{
			n = 2500000000000,
			text = "2.5T",
		},
		{
			n = 4000000000000000.0,
			text = "4Qa",
		},
		{
			n = 1.6e+22,
			text = "16Sx",
		},
		{
			n = 9.99e+35,
			text = "999Dc",
		},
		{
			n = 123456789,
			text = "123M",
		},
		{
			n = 1.5e+36,
			text = "1500Dc",
		},
		{
			n = 2.5e+40,
			text = "25000000Dc",
		},
		{
			n = -5,
			text = "0",
		},
	},
	formatRate = {
		{
			n = 0,
			text = "0",
		},
		{
			n = 1,
			text = "1",
		},
		{
			n = 1.5,
			text = "1.5",
		},
		{
			n = 2.25,
			text = "2.25",
		},
		{
			n = 7.129,
			text = "7.12",
		},
		{
			n = 12.345,
			text = "12.3",
		},
		{
			n = 99.99,
			text = "99.9",
		},
		{
			n = 123.9,
			text = "123",
		},
		{
			n = 999.99,
			text = "999",
		},
		{
			n = 1000,
			text = "1K",
		},
		{
			n = 1234.5,
			text = "1.23K",
		},
		{
			n = 18400,
			text = "18.4K",
		},
		{
			n = -0.5,
			text = "0",
		},
	},
	contrastRatio = {
		{
			text = "#1D2233",
			on = "#FFF9EF",
			ratio = 15.087161818842484,
		},
		{
			text = "#1D2233",
			on = "#F3E7D3",
			ratio = 12.929863937121484,
		},
		{
			text = "#1D2233",
			on = "#E9EEF5",
			ratio = 13.555306793091708,
		},
		{
			text = "#3A4158",
			on = "#FFF9EF",
			ratio = 9.652971831724916,
		},
		{
			text = "#3A4158",
			on = "#F3E7D3",
			ratio = 8.272703234162387,
		},
		{
			text = "#3A4158",
			on = "#E9EEF5",
			ratio = 8.67287010076907,
		},
		{
			text = "#5A6278",
			on = "#FFF9EF",
			ratio = 5.806130020829103,
		},
		{
			text = "#5A6278",
			on = "#F3E7D3",
			ratio = 4.975917410576056,
		},
		{
			text = "#5A6278",
			on = "#E9EEF5",
			ratio = 5.2166122865219435,
		},
		{
			text = "#17703A",
			on = "#FFF9EF",
			ratio = 5.870428139254844,
		},
		{
			text = "#17703A",
			on = "#F3E7D3",
			ratio = 5.0310216066230184,
		},
		{
			text = "#17703A",
			on = "#E9EEF5",
			ratio = 5.274381980513754,
		},
		{
			text = "#B92F36",
			on = "#FFF9EF",
			ratio = 5.691228236563727,
		},
		{
			text = "#B92F36",
			on = "#F3E7D3",
			ratio = 4.8774453152593376,
		},
		{
			text = "#B92F36",
			on = "#E9EEF5",
			ratio = 5.113376902989064,
		},
		{
			text = "#FFF9EF",
			on = "#1D2233",
			ratio = 15.087161818842484,
		},
		{
			text = "#FFF9EF",
			on = "#3A4158",
			ratio = 9.652971831724916,
		},
		{
			text = "#FFF9EF",
			on = "#141826",
			ratio = 16.870502117062667,
		},
		{
			text = "#FFF9EF",
			on = "#6D3FE0",
			ratio = 5.832156954497855,
		},
		{
			text = "#FFD23F",
			on = "#1D2233",
			ratio = 10.943555318622533,
		},
		{
			text = "#FFD23F",
			on = "#141826",
			ratio = 12.237110954854097,
		},
		{
			text = "#4FD67B",
			on = "#1D2233",
			ratio = 8.456212298753613,
		},
		{
			text = "#4FD67B",
			on = "#141826",
			ratio = 9.455757762887135,
		},
		{
			text = "#1D2233",
			on = "#1FB5AC",
			ratio = 6.218521520571848,
		},
		{
			text = "#1D2233",
			on = "#FF6B5B",
			ratio = 5.648574335643307,
		},
		{
			text = "#1D2233",
			on = "#FFD23F",
			ratio = 10.943555318622533,
		},
		{
			text = "#1D2233",
			on = "#E0A800",
			ratio = 7.352571229298632,
		},
		{
			text = "#1D2233",
			on = "#4FD67B",
			ratio = 8.456212298753613,
		},
		{
			text = "#1D2233",
			on = "#2FAE5A",
			ratio = 5.510697220132448,
		},
		{
			text = "#1D2233",
			on = "#5BB8FF",
			ratio = 7.333392158449933,
		},
		{
			text = "#1D2233",
			on = "#FF9A2E",
			ratio = 7.460318318237413,
		},
		{
			text = "#1D2233",
			on = "#12857E",
			ratio = 3.523332366411224,
		},
		{
			text = "#1D2233",
			on = "#D9483A",
			ratio = 3.716267829362471,
		},
		{
			text = "#FFF9EF",
			on = "#8B5CF6",
			ratio = 4.042546760881856,
		},
		{
			text = "#FFFFFF",
			on = "#000000",
			ratio = 21,
		},
		{
			text = "#777777",
			on = "#FFFFFF",
			ratio = 4.478089453577214,
		},
		{
			text = "#1D2233",
			on = "#1D2233",
			ratio = 1,
		},
		{
			text = "#AEB8C4",
			on = "#1D2233",
			ratio = 7.866188102363198,
		},
		{
			text = "#AEB8C4",
			on = "#141826",
			ratio = 8.795991229337329,
		},
		{
			text = "#4FD67B",
			on = "#1D2233",
			ratio = 8.456212298753613,
		},
		{
			text = "#4FD67B",
			on = "#141826",
			ratio = 9.455757762887135,
		},
		{
			text = "#3FA0FF",
			on = "#1D2233",
			ratio = 5.782170710122592,
		},
		{
			text = "#3FA0FF",
			on = "#141826",
			ratio = 6.465637763924044,
		},
		{
			text = "#A866FF",
			on = "#1D2233",
			ratio = 4.522320541095356,
		},
		{
			text = "#A866FF",
			on = "#141826",
			ratio = 5.056870150839185,
		},
		{
			text = "#FFAE1A",
			on = "#1D2233",
			ratio = 8.519608978115974,
		},
		{
			text = "#FFAE1A",
			on = "#141826",
			ratio = 9.526648088465912,
		},
		{
			text = "#FF4470",
			on = "#1D2233",
			ratio = 4.75056540058712,
		},
		{
			text = "#FF4470",
			on = "#141826",
			ratio = 5.312094124141799,
		},
		{
			text = "#FFF9EF",
			on = "#1D2233",
			ratio = 15.087161818842484,
		},
		{
			text = "#FFF9EF",
			on = "#141826",
			ratio = 16.870502117062667,
		},
		{
			text = "#FFF9EF",
			on = "#373A44",
			ratio = 10.830455038613376,
		},
		{
			text = "#FFD23F",
			on = "#373A44",
			ratio = 7.855929780834881,
		},
		{
			text = "#4FD67B",
			on = "#373A44",
			ratio = 6.070368184441401,
		},
	},
	blend = {
		{
			over = "#141826",
			under = "#FFF9EF",
			transparency = 0.15,
			color = "#373A44",
		},
		{
			over = "#141826",
			under = "#FFF9EF",
			transparency = 0.45,
			color = "#7E7D80",
		},
		{
			over = "#000000",
			under = "#FFFFFF",
			transparency = 0.5,
			color = "#808080",
		},
		{
			over = "#1FB5AC",
			under = "#FFD23F",
			transparency = 0.25,
			color = "#57BC91",
		},
	},
	seasonTier = {
		{
			xp = 0,
			boughtTiers = 0,
			earnedTier = 0,
			tier = 0,
			earnedOnlyTiers = {},
		},
		{
			xp = 950,
			boughtTiers = 0,
			earnedTier = 3,
			tier = 3,
			earnedOnlyTiers = {
				3,
			},
		},
		{
			xp = 950,
			boughtTiers = 10,
			earnedTier = 3,
			tier = 13,
			earnedOnlyTiers = {
				3,
			},
		},
		{
			xp = 3300,
			boughtTiers = 10,
			earnedTier = 11,
			tier = 21,
			earnedOnlyTiers = {
				3,
				5,
				7,
				11,
			},
		},
		{
			xp = 6000,
			boughtTiers = 20,
			earnedTier = 20,
			tier = 30,
			earnedOnlyTiers = {
				3,
				5,
				7,
				11,
				14,
				16,
				19,
			},
		},
		{
			xp = 9000,
			boughtTiers = 10,
			earnedTier = 30,
			tier = 30,
			earnedOnlyTiers = {
				3,
				5,
				7,
				11,
				14,
				16,
				19,
				23,
				24,
				27,
				29,
			},
		},
		{
			xp = 12000,
			boughtTiers = 0,
			earnedTier = 30,
			tier = 30,
			earnedOnlyTiers = {
				3,
				5,
				7,
				11,
				14,
				16,
				19,
				23,
				24,
				27,
				29,
			},
		},
	},
	copyFill = {
		{
			module = "Roles",
			row = "courier",
			field = "PerkText",
			index = 0,
			template = "Deliveries pay {bonus} percent more.",
			text = "Deliveries pay 25 percent more.",
		},
		{
			module = "Roles",
			row = "cabbie",
			field = "PerkText",
			index = 0,
			template = "Fares pay {bonus} percent more.",
			text = "Fares pay 25 percent more.",
		},
		{
			module = "Roles",
			row = "rescuer",
			field = "PerkText",
			index = 0,
			template = "Rescues pay {bonus} percent more and strays show on the map.",
			text = "Rescues pay 25 percent more and strays show on the map.",
		},
		{
			module = "Roles",
			row = "racer",
			field = "PerkText",
			index = 0,
			template = "Nitro recharges {nitro} percent faster and race prizes pay {bonus} percent more.",
			text = "Nitro recharges 30 percent faster and race prizes pay 25 percent more.",
		},
		{
			module = "Roles",
			row = "rascal",
			field = "PerkText",
			index = 0,
			template = "Snatch {bonus} percent faster. You show on the map while carrying.",
			text = "Snatch 30 percent faster. You show on the map while carrying.",
		},
		{
			module = "Badges",
			row = "rank1",
			field = "Description",
			index = 0,
			template = "Reach Rank {count}.",
			text = "Reach Rank 1.",
		},
		{
			module = "Badges",
			row = "rank5",
			field = "Description",
			index = 0,
			template = "Reach Rank {count}.",
			text = "Reach Rank 5.",
		},
		{
			module = "Badges",
			row = "rank10",
			field = "Description",
			index = 0,
			template = "Reach Rank {count}.",
			text = "Reach Rank 10.",
		},
		{
			module = "Badges",
			row = "index_half",
			field = "Description",
			index = 0,
			template = "Discover {count} pets.",
			text = "Discover 63 pets.",
		},
		{
			module = "Badges",
			row = "good_neighbor",
			field = "Description",
			index = 0,
			template = "Save {count} pets from carriers or raccoons.",
			text = "Save 50 pets from carriers or raccoons.",
		},
		{
			module = "Events",
			row = "rain",
			field = "Effect",
			index = 0,
			template = "Wet roads, less grip. Eggs hatch {faster} percent faster.",
			text = "Wet roads, less grip. Eggs hatch 20 percent faster.",
		},
		{
			module = "Monetization.Passes",
			row = "vip",
			field = "Description",
			index = 0,
			template = "A crown on your nameplate, {cash} percent more cash, the Goldline car, the VIP rooftop lounge and a second daily gift.",
			text = "A crown on your nameplate, 20 percent more cash, the Goldline car, the VIP rooftop lounge and a second daily gift.",
		},
		{
			module = "Monetization.Passes",
			row = "cash_x2",
			field = "Description",
			index = 0,
			template = "Your pets and jobs earn {times} times as much.",
			text = "Your pets and jobs earn 2 times as much.",
		},
		{
			module = "Monetization.Passes",
			row = "fast_hatch",
			field = "Description",
			index = 0,
			template = "Eggs hatch {times} times as fast.",
			text = "Eggs hatch 2 times as fast.",
		},
		{
			module = "Monetization.Passes",
			row = "lucky_hatcher",
			field = "Description",
			index = 0,
			template = "{luck} percent more luck on every egg you hatch. Odds on screen update to show it.",
			text = "25 percent more luck on every egg you hatch. Odds on screen update to show it.",
		},
		{
			module = "Monetization.Passes",
			row = "entourage",
			field = "Description",
			index = 0,
			template = "{count} more pets can follow you.",
			text = "3 more pets can follow you.",
		},
		{
			module = "Monetization.Passes",
			row = "incubators",
			field = "Description",
			index = 0,
			template = "{count} more incubators at your home.",
			text = "2 more incubators at your home.",
		},
		{
			module = "Monetization.Products",
			row = "cash_s",
			field = "Description",
			index = 0,
			template = "Cash worth {minutes} minutes of your own income.",
			text = "Cash worth 20 minutes of your own income.",
		},
		{
			module = "Monetization.Products",
			row = "cash_m",
			field = "Description",
			index = 0,
			template = "Cash worth {minutes} minutes of your own income.",
			text = "Cash worth 60 minutes of your own income.",
		},
		{
			module = "Monetization.Products",
			row = "cash_l",
			field = "Description",
			index = 0,
			template = "Cash worth {hours} hours of your own income.",
			text = "Cash worth 4 hours of your own income.",
		},
		{
			module = "Monetization.Products",
			row = "cash_xl",
			field = "Description",
			index = 0,
			template = "Cash worth {hours} hours of your own income.",
			text = "Cash worth 12 hours of your own income.",
		},
		{
			module = "Monetization.Products",
			row = "cash_xxl",
			field = "Description",
			index = 0,
			template = "Cash worth {hours} hours of your own income.",
			text = "Cash worth 36 hours of your own income.",
		},
		{
			module = "Monetization.Products",
			row = "royal_egg_3",
			field = "Name",
			index = 0,
			template = "Royal Egg x{count}",
			text = "Royal Egg x3",
		},
		{
			module = "Monetization.Products",
			row = "royal_egg_10",
			field = "Name",
			index = 0,
			template = "Royal Egg x{count}",
			text = "Royal Egg x10",
		},
		{
			module = "Monetization.Products",
			row = "festival_egg_3",
			field = "Name",
			index = 0,
			template = "Festival Egg x{count}",
			text = "Festival Egg x3",
		},
		{
			module = "Monetization.Products",
			row = "festival_egg_10",
			field = "Name",
			index = 0,
			template = "Festival Egg x{count}",
			text = "Festival Egg x10",
		},
		{
			module = "Monetization.Products",
			row = "lucky_hour",
			field = "Description",
			index = 0,
			template = "Players on this server get {luck} percent more luck for {minutes} minutes, wherever luck boosts are allowed.",
			text = "Players on this server get 100 percent more luck for 15 minutes, wherever luck boosts are allowed.",
		},
		{
			module = "Monetization.Products",
			row = "luck_boost",
			field = "Description",
			index = 0,
			template = "{luck} percent more luck for {minutes} minutes of play.",
			text = "100 percent more luck for 30 minutes of play.",
		},
		{
			module = "Monetization.Products",
			row = "cash_boost",
			field = "Description",
			index = 0,
			template = "Earn {times} times the cash for {minutes} minutes of play.",
			text = "Earn 2 times the cash for 30 minutes of play.",
		},
		{
			module = "Monetization.Products",
			row = "party_cash",
			field = "Description",
			index = 0,
			template = "Everyone here earns {times} times the cash for {minutes} minutes. Runs on this server.",
			text = "Everyone here earns 2 times the cash for 15 minutes. Runs on this server.",
		},
		{
			module = "Monetization.Products",
			row = "hatch_now_1",
			field = "Name",
			index = 0,
			template = "Hatch Now ({minutes} min or less)",
			text = "Hatch Now (15 min or less)",
		},
		{
			module = "Monetization.Products",
			row = "hatch_now_1",
			field = "Description",
			index = 0,
			template = "Finishes every egg with {minutes} minutes or less to go.",
			text = "Finishes every egg with 15 minutes or less to go.",
		},
		{
			module = "Monetization.Products",
			row = "hatch_now_2",
			field = "Name",
			index = 0,
			template = "Hatch Now ({minutes} min or less)",
			text = "Hatch Now (60 min or less)",
		},
		{
			module = "Monetization.Products",
			row = "hatch_now_2",
			field = "Description",
			index = 0,
			template = "Finishes every egg with {minutes} minutes or less to go.",
			text = "Finishes every egg with 60 minutes or less to go.",
		},
		{
			module = "Monetization.Products",
			row = "hatch_now_3",
			field = "Name",
			index = 0,
			template = "Hatch Now ({hours} hours or less)",
			text = "Hatch Now (4 hours or less)",
		},
		{
			module = "Monetization.Products",
			row = "hatch_now_3",
			field = "Description",
			index = 0,
			template = "Finishes every egg with {hours} hours or less to go.",
			text = "Finishes every egg with 4 hours or less to go.",
		},
		{
			module = "Monetization.Products",
			row = "sprint_shake",
			field = "Description",
			index = 0,
			template = "Gain {levels} Sprint levels at once.",
			text = "Gain 3 Sprint levels at once.",
		},
		{
			module = "Monetization.Products",
			row = "lockdown",
			field = "Description",
			index = 0,
			template = "Locks your gate for {minutes} minutes.",
			text = "Locks your gate for 10 minutes.",
		},
		{
			module = "Monetization.Products",
			row = "pet_storage",
			field = "Name",
			index = 0,
			template = "Pet Storage +{count}",
			text = "Pet Storage +5",
		},
		{
			module = "Monetization.Products",
			row = "pet_storage",
			field = "Description",
			index = 0,
			template = "Room for {count} more pets in storage. Yours for good.",
			text = "Room for 5 more pets in storage. Yours for good.",
		},
		{
			module = "Monetization.Products",
			row = "starter_pack",
			field = "Description",
			index = 0,
			template = "The Lucky Hatchling pet, {levels} Sprint levels, {times} times the cash for {minutes} minutes and Metallic paint.",
			text = "The Lucky Hatchling pet, 9 Sprint levels, 2 times the cash for 60 minutes and Metallic paint.",
		},
		{
			module = "Monetization.Products",
			row = "bay_pass_tiers",
			field = "Name",
			index = 0,
			template = "Bay Pass +{tiers} Tiers",
			text = "Bay Pass +10 Tiers",
		},
		{
			module = "Monetization.Products",
			row = "bay_pass_tiers",
			field = "Description",
			index = 0,
			template = "Adds {tiers} Bay Pass tiers. Festival Tokens and Luck Potions on those tiers still need their XP.",
			text = "Adds 10 Bay Pass tiers. Festival Tokens and Luck Potions on those tiers still need their XP.",
		},
		{
			module = "Monetization.Subscription",
			row = "subscription",
			field = "Benefits",
			index = 1,
			template = "A daily Key Chest: {cashMinutes} minutes of cash and {gems} gems.",
			text = "A daily Key Chest: 30 minutes of cash and 25 gems.",
		},
		{
			module = "Monetization.Subscription",
			row = "subscription",
			field = "Benefits",
			index = 2,
			template = "Extra incubators: {incubators}. Extra followers: {followers}.",
			text = "Extra incubators: 1. Extra followers: 1.",
		},
		{
			module = "Monetization.Subscription",
			row = "subscription",
			field = "Benefits",
			index = 3,
			template = "Welcome Back pays {rate} percent of your income for {times} times the hours.",
			text = "Welcome Back pays 100 percent of your income for 2 times the hours.",
		},
	},
	fillNumber = {
		{
			value = 3,
			text = "3",
		},
		{
			value = 25,
			text = "25",
		},
		{
			value = 2.5,
			text = "2.5",
		},
		{
			value = 30,
			text = "30",
		},
		{
			value = 2,
			text = "2",
		},
		{
			value = 4,
			text = "4",
		},
		{
			value = 0.4,
			text = "0.4",
		},
		{
			value = 33.333,
			text = "33.33",
		},
		{
			value = 1250,
			text = "1250",
		},
	},
}
