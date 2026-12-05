--!nonstrict
-- Constants for Rewards. Each value lives here once; read it from this module, never retype it.
-- Nonstrict on purpose: rows differ in shape, so strict inference would flag valid data.
return {
	Daily = {
		{ Day = 1, Reward = { Kind = "cash_minutes", Value = 5 } },
		{ Day = 2, Reward = { Kind = "gems", Value = 10 } },
		{ Day = 3, Reward = { Kind = "potion_luck", Value = 1 } },
		{ Day = 4, Reward = { Kind = "gems", Value = 20 } },
		{ Day = 5, Reward = { Kind = "cash_minutes", Value = 20 } },
		{ Day = 6, Reward = { Kind = "gems", Value = 30 } },
		{ Day = 7, Reward = { Kind = "pet_or_gems", Pet = "daily_sunny_sloth", Gems = 60 } },
	},
	DailyStreakGraceHours = 48,
	Playtime = {
		{ Minutes = 5, Reward = { Kind = "cash_minutes", Value = 2 } },
		{ Minutes = 10, Reward = { Kind = "egg_best_district", Value = 1 } },
		{ Minutes = 20, Reward = { Kind = "cash_minutes", Value = 8 } },
		{ Minutes = 30, Reward = { Kind = "gems", Value = 10 } },
		{ Minutes = 45, Reward = { Kind = "potion_luck", Value = 1 } },
		{ Minutes = 60, Reward = { Kind = "gems_and_egg", Value = 20 } },
	},
	IndexMilestones = {
		{ Count = 10, Reward = { Kind = "cash_bonus_percent", Value = 5 } },
		{ Count = 25, Reward = { Kind = "gems", Value = 50 } },
		{ Count = 40, Reward = { Kind = "luck_bonus_percent", Value = 5 } },
		{ Count = 63, Reward = { Kind = "pet", Value = "index_archivist_owl" } },
		{ Count = 80, Reward = { Kind = "cash_bonus_percent", Value = 10 } },
		{ Count = 100, Reward = { Kind = "gems", Value = 150 } },
		{ Count = 126, Reward = { Kind = "pet", Value = "index_curator_cat" } },
	},
	Codes = {
		{ Code = "WELCOME", Reward = { Kind = "gems", Value = 10 } },
		{ Code = "OPENING", Reward = { Kind = "potion_luck", Value = 1 } },
		{ Code = "GOOSE", Reward = { Kind = "gems", Value = 25 } },
	},
	PotionLuck = { Minutes = 15, LuckBonus = 0.5, GemPrice = 60, IsPaidRandomModifier = true },
	GroupJoin = { Pet = "group_buddy_bee" },
}
