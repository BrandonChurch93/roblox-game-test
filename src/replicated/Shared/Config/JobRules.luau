--!nonstrict
-- How the four jobs of Config/Jobs run in the world. Config/Jobs holds the pay and par numbers; this holds the reach, the pace and the look.
-- Nonstrict on purpose: rows differ in shape, so strict inference would flag valid data.
return {
	Order = { "delivery", "taxi", "rescue", "patrol" },
	Glyphs = { delivery = "parcel", taxi = "taxi", rescue = "paw", patrol = "badge" },
	-- The role whose color a job wears on the Jobs screen.
	Colors = { delivery = "courier", taxi = "cabbie", rescue = "rescuer", patrol = "patrol" },
	-- The ZipDrop depot is the Job Center board: a delivery takes its first parcel there.
	Depot = "job_board",
	Shelter = "shelter_drop",
	Tags = { Door = "DoorPoint", Stand = "TaxiStand", Stray = "StraySpot" },
	TickSeconds = 0.2,
	-- Arriving: within these studs of a door, a stand, a checkpoint or the shelter, measured flat.
	ArriveStuds = 14,
	ArriveDriveStuds = 20,
	-- A fare boards only when the car has nearly stopped at the stand.
	BoardSpeed = 8,
	-- A new door or drop is at least this far, so a task is never a step away.
	MinTargetStuds = 160,
	PickupStuds = 9,
	-- A tree stray comes down to a player standing within this many studs of the trunk, measured flat.
	TreeReachStuds = 9,
	Skittish = { Studs = 18, MaxSpeed = 11 },
	StrayReturnSeconds = 25,
	StrayDistricts = { "green", "boardwalk", "harbor", "downtown" },
	StrayLookRarities = { Common = true, Uncommon = true },
	-- The patrol loop takes Jobs.patrol.Checkpoints door points spread round this center, one per slice of the circle.
	PatrolCenter = { 0, 0 },
	PatrolMinRadiusStuds = 250,
	Seeds = { Stray = 7101 },
}
