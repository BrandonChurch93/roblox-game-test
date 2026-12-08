--!nonstrict
-- Constants for Sprint. Each value lives here once; read it from this module, never retype it.
-- Nonstrict on purpose: rows differ in shape, so strict inference would flag valid data.
return {
	Treadmills = {
		{ Tier = 1, Name = "Starter Belt", XpPerSecond = 1, Price = 0 },
		{ Tier = 2, Name = "Bronze Belt", XpPerSecond = 2, Price = 300 },
		{ Tier = 3, Name = "Silver Belt", XpPerSecond = 3.5, Price = 5000 },
		{ Tier = 4, Name = "Gold Belt", XpPerSecond = 5.5, Price = 80000 },
		{ Tier = 5, Name = "Platinum Belt", XpPerSecond = 8, Price = 1200000 },
		{ Tier = 6, Name = "Turbo Belt", XpPerSecond = 11, Price = 20000000 },
		{ Tier = 7, Name = "Hyper Belt", XpPerSecond = 15, Price = 300000000 },
		{ Tier = 8, Name = "Legend Belt", XpPerSecond = 20, Price = 5000000000 },
	},
	XpBase = 40,
	XpPerLevel = 12,
	MaxLevel = 44,
	GymBays = 8,
	-- Added by the Builder (Phase 8 step 3). The belt runs under the slowest walk speed (base times the carry factor), so every runner keeps up.
	BeltStuds = 14,
	TrainTickSeconds = 1,
	TrainMarginStuds = 1,
	TrainHeightStuds = 6,
	DeskRangeStuds = 14,
	RunCorrectPerStud = 0.35,
	-- The server sees a runner's position a moment late, so a fresh step onto a belt is asked again while the runner stays on it.
	TrainRetrySeconds = 0.15,
	TrainRetries = 4,
}
