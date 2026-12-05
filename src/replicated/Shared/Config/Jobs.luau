--!nonstrict
-- Constants for Jobs. Each value lives here once; read it from this module, never retype it.
-- Nonstrict on purpose: rows differ in shape, so strict inference would flag valid data.
return {
	delivery = {
		Name = "ZipDrop Delivery",
		PayFactor = 1,
		ParSecondsPer100Studs = 3.2,
		SpeedBonusMax = 0.5,
		StreakBonusEach = 0.05,
		StreakBonusMax = 0.5,
		MinDoorPoints = 40,
	},
	taxi = {
		Name = "BayCab Fare",
		PayFactor = 1.1,
		ParSecondsPer100Studs = 3,
		SpeedBonusMax = 0.5,
		StreakBonusEach = 0.05,
		StreakBonusMax = 0.5,
		MinSeats = 2,
		Stands = 6,
	},
	rescue = {
		Name = "Paws Rescue",
		PayFactor = 1.3,
		GemReward = 1,
		FreeEggEvery = 10,
		MinStraySpots = 30,
		ActiveStrays = 3,
	},
	patrol = { Name = "Bay Patrol Beat", PayFactor = 0.25, Checkpoints = 10 },
}
