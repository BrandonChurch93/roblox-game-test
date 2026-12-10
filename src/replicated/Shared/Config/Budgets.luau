--!nonstrict
-- Constants for Budgets. Each value lives here once; read it from this module, never retype it.
-- Nonstrict on purpose: rows differ in shape, so strict inference would flag valid data.
return {
	StaticInstancesMax = 160000,
	HomePartsMax = { Low = 450, High = 900 },
	HomePartsHighFromTier = 6,
	CarPartsMax = 90,
	GuardianPartsMax = 140,
	PetsRenderedMax = 120,
	-- Followers of other players beyond this many are not built; the local player's own always are.
	FollowersRenderedMax = 24,
	-- Max 30 from 28: the eye rim on near black pets adds two small parts (Phase 17).
	PetParts = { Min = 14, Max = 30, HighMax = 42, HighRarities = { Mythic = true, Secret = true } },
	-- 40: Moonlit and Meteor eggs were at 32 before each took its district's topper (Phase 17 decision 6).
	EggParts = { Max = 40 },
	GuardianParts = { Min = 60, Max = 140 },
	PersonParts = { Min = 16, Max = 48 },
	LightsInViewMax = 40,
	Traffic = { High = 24, Low = 6 },
	Pedestrians = { High = 30, Low = 8 },
	ParkedCars = { High = 36, Low = 10 },
	Gulls = { High = 16, Low = 5 },
	Pigeons = { High = 24, Low = 8 },
	Boats = { High = 6, Low = 2 },
	-- The engine's own level is locked to Roblox scripts; the player's saved choice is read instead, and Automatic counts as AutoShare.
	Quality = { Levels = 10, AutoShare = 1, AutoShareTouch = 0.45 },
	ServerScriptMsMax = 4,
	ClientFrameMsMax = 8,
	MemoryInvestigateMb = 1400,
	JoinSecondsMax = 8,
	NetKbPerSecondMax = 20,
	Generator = { MaxSeconds = 20, MaxInstances = 20000, YieldEvery = 400 },
	Library = {
		DecorMaxStuds = 6,
		FlatMaxStuds = 1.5,
		ShadowMinStuds = 6,
	},
	Calls = { SneakPartsMax = 40, FireSetPartsMax = 60 },
	PedestrianPets = { Share = 0.3, MaxRarityOrder = 2, ByZone = { downtown = "downtown", westside = "green", boardwalk = "boardwalk", neon = "neon" } },
}
