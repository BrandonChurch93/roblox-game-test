--!nonstrict
-- Constants for Finishes. Each value lives here once; read it from this module, never retype it.
-- Nonstrict on purpose: rows differ in shape, so strict inference would flag valid data.
return {
	Finishes = {
		{ Id = "Normal", IncomeMult = 1, HatchChancePercent = 0, Look = "default colors" },
		{
			Id = "Gold",
			IncomeMult = 2,
			HatchChancePercent = 2,
			Look = "all body colors replaced by gold with a soft reflectance",
		},
		{
			Id = "Diamond",
			IncomeMult = 4,
			HatchChancePercent = 0.2,
			Look = "pale blue faceted glass look with sparkle particles",
		},
		{
			Id = "Rainbow",
			IncomeMult = 8,
			HatchChancePercent = 0.02,
			Look = "animated hue cycle across body with a rainbow trail",
		},
	},
	FuseCount = 3,
	Sizes = {
		{ Id = "Regular", IncomeMult = 1, HatchChancePercent = 0, Scale = 1 },
		{ Id = "Big", IncomeMult = 1.5, HatchChancePercent = 4, Scale = 1.35 },
		{ Id = "Huge", IncomeMult = 3, HatchChancePercent = 0.3, Scale = 1.9 },
	},
	Auras = {
		{ Id = "sunkissed", Name = "Sunkissed", IncomeBonus = 0.25 },
		{ Id = "misty", Name = "Misty", IncomeBonus = 0.25 },
		{ Id = "stormcharged", Name = "Stormcharged", IncomeBonus = 0.5 },
		{ Id = "stardust", Name = "Stardust", IncomeBonus = 0.75 },
		{ Id = "aurora", Name = "Aurora", IncomeBonus = 1 },
	},
	MaxAurasPerPet = 2,
	VariantChanceCapPercent = 50,
}
