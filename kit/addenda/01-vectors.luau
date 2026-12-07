--!nonstrict
-- Reference results for addendum 01. The same values as kit/addenda/01-vectors.json, written by the same script.
-- Never edit by hand. kit/addenda/01-solo-calls.md section 14 says what each field means.
return {
	note = "Reference results for addendum 01. Unit tests must reproduce every value within 1e-6 relative error (strings exactly). kit/addenda/01-solo-calls.md section 14 says what each field means.",
	callPay = {
		{
			kind = "sneak",
			reach = 1,
			speedBonus = 0,
			streakBonus = 0,
			playerMult = 1,
			helper = false,
			cash = 1200,
		},
		{
			kind = "fire",
			reach = 4,
			speedBonus = 0.5,
			streakBonus = 0.25,
			playerMult = 2.5,
			helper = false,
			cash = 630000,
		},
		{
			kind = "lost_pet",
			reach = 9,
			speedBonus = 0.2,
			streakBonus = 0.5,
			playerMult = 22,
			helper = false,
			cash = 23936000000,
		},
		{
			kind = "fire",
			reach = 2,
			speedBonus = 0.125,
			streakBonus = 0.05,
			playerMult = 1,
			helper = false,
			cash = 7050,
		},
		{
			kind = "sneak",
			reach = 3,
			speedBonus = 0,
			streakBonus = 0,
			playerMult = 1.5,
			helper = true,
			cash = 11250,
		},
		{
			kind = "sneak",
			reach = 6,
			speedBonus = 0,
			streakBonus = 0,
			playerMult = 4,
			helper = true,
			cash = 3600000,
		},
	},
	callSpeedBonus = {
		{
			kind = "fire",
			seconds = 0,
			bonus = 0.5,
		},
		{
			kind = "fire",
			seconds = 45,
			bonus = 0.25,
		},
		{
			kind = "fire",
			seconds = 67.5,
			bonus = 0.125,
		},
		{
			kind = "fire",
			seconds = 90,
			bonus = 0,
		},
		{
			kind = "fire",
			seconds = 200,
			bonus = 0,
		},
		{
			kind = "sneak",
			seconds = 30,
			bonus = 0.375,
		},
		{
			kind = "sneak",
			seconds = 120,
			bonus = 0,
		},
		{
			kind = "lost_pet",
			seconds = 60,
			bonus = 0.3,
		},
		{
			kind = "lost_pet",
			seconds = 149,
			bonus = 0.0033333333333333335,
		},
	},
	callStreakBonus = {
		{
			streak = 0,
			bonus = 0,
		},
		{
			streak = 1,
			bonus = 0.05,
		},
		{
			streak = 4,
			bonus = 0.2,
		},
		{
			streak = 10,
			bonus = 0.5,
		},
		{
			streak = 25,
			bonus = 0.5,
		},
	},
	calloutGap = {
		{
			players = 0,
			holder = false,
			min = 300,
			max = 480,
		},
		{
			players = 1,
			holder = false,
			min = 300,
			max = 480,
		},
		{
			players = 4,
			holder = false,
			min = 414.5454545454545,
			max = 643.6363636363636,
		},
		{
			players = 6,
			holder = false,
			min = 490.9090909090909,
			max = 752.7272727272727,
		},
		{
			players = 12,
			holder = false,
			min = 720,
			max = 1080,
		},
		{
			players = 30,
			holder = false,
			min = 720,
			max = 1080,
		},
		{
			players = 1,
			holder = true,
			min = 45,
			max = 75,
		},
		{
			players = 12,
			holder = true,
			min = 45,
			max = 75,
		},
	},
	pedestrianPets = {
		{
			pedestrians = 30,
			withPets = 9,
		},
		{
			pedestrians = 24,
			withPets = 7,
		},
		{
			pedestrians = 16,
			withPets = 5,
		},
		{
			pedestrians = 8,
			withPets = 2,
		},
		{
			pedestrians = 0,
			withPets = 0,
		},
	},
	copyFill = {
		{
			module = "Roles",
			row = "firefighter",
			field = "PerkText",
			index = 0,
			template = "Your hose sprays {bonus} percent stronger near your Fire Engine.",
			text = "Your hose sprays 50 percent stronger near your Fire Engine.",
		},
	},
}
