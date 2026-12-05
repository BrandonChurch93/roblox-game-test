--!nonstrict
-- Constants for Upgrades. Each value lives here once; read it from this module, never retype it.
-- Nonstrict on purpose: rows differ in shape, so strict inference would flag valid data.
return {
	Order = {
		"backpack",
		"hatch_speed",
		"lucky_charm",
		"nest_radar",
		"bonker",
		"gate_lock_time",
		"gate_lock_cooldown",
	},
	ById = {
		backpack = {
			Name = "Backpack",
			Effect = "Eggs carried on foot",
			Values = { 2, 3, 4, 5 },
			Prices = { 1000, 50000, 5000000, 500000000 },
			IsPaidRandomModifier = false,
		},
		hatch_speed = {
			Name = "Warm Lamps",
			Effect = "Hatch time reduction percent",
			Values = { 8, 16, 24, 32, 40 },
			Prices = { 2000, 40000, 800000, 16000000, 320000000 },
			IsPaidRandomModifier = false,
		},
		lucky_charm = {
			Name = "Lucky Charm",
			Effect = "Luck bonus percent",
			Values = { 5, 10, 15, 20, 25, 30, 35, 40, 45, 50 },
			Prices = { 3000, 24000, 192000, 1500000, 12000000, 98000000, 786000000, 6300000000, 50000000000, 400000000000 },
			IsPaidRandomModifier = true,
		},
		nest_radar = {
			Name = "Nest Radar",
			Effect = "Seconds of early warning for rare nests",
			Values = { 10, 20, 30 },
			Prices = { 10000, 1000000, 100000000 },
			IsPaidRandomModifier = false,
		},
		bonker = {
			Name = "Bonker Grip",
			Effect = "Bonk stun seconds on carriers",
			Values = { 2.25, 2.5, 2.75, 3, 3.25 },
			Prices = { 5000, 100000, 2000000, 40000000, 800000000 },
			IsPaidRandomModifier = false,
		},
		gate_lock_time = {
			Name = "Gate Lock Timer",
			Effect = "Gate lock seconds",
			Values = { 70, 80, 90, 100, 110, 120 },
			Prices = { 4000, 40000, 400000, 4000000, 40000000, 400000000 },
			IsPaidRandomModifier = false,
		},
		gate_lock_cooldown = {
			Name = "Gate Lock Recharge",
			Effect = "Gate lock cooldown seconds",
			Values = { 165, 150, 135, 120 },
			Prices = { 20000, 600000, 18000000, 540000000 },
			IsPaidRandomModifier = false,
		},
	},
}
