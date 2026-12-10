--!nonstrict
-- Constants for Races. Each value lives here once; read it from this module, never retype it.
-- Nonstrict on purpose: rows differ in shape, so strict inference would flag valid data.
return {
	Routes = {
		{
			Id = "loop_sprint",
			Name = "Loop Sprint",
			Zone = "loop",
			Laps = 2,
			Ring = { Center = { 0, 0 }, Radius = 182 },
			LengthStuds = 2287,
		},
		{
			Id = "downtown_circuit",
			Name = "Downtown Circuit",
			Zone = "downtown",
			Laps = 1,
			Points = {
				{ 0, -500 },
				{ 0, -700 },
				{ 240, -700 },
				{ 240, -920 },
				{ -240, -920 },
				{ -240, -700 },
				{ 0, -700 },
				{ 0, -500 },
			},
			LengthStuds = 1800,
		},
		{
			Id = "coast_run",
			Name = "Coast Run",
			Zone = "boardwalk",
			Laps = 1,
			Points = {
				{ -1100, 480 },
				{ 1100, 480 },
			},
			LengthStuds = 2200,
		},
		{
			Id = "harbor_dash",
			Name = "Harbor Dash",
			Zone = "harbor",
			Laps = 1,
			Points = {
				{ 520, 0 },
				{ 1100, 0 },
				{ 1100, 480 },
				{ 800, 480 },
				{ 800, -480 },
				{ 480, -480 },
				{ 480, 0 },
			},
			LengthStuds = 3120,
		},
		{
			Id = "hill_climb",
			Name = "Hill Climb",
			Zone = "hills",
			Laps = 1,
			Points = {
				{ -800, -640 },
				{ -1080, -1080 },
				{ -1360, -800 },
				{ -1500, -1000 },
				{ -1700, -1100 },
				{ -1640, -1160 },
			},
			LengthStuds = 1470,
		},
		{
			Id = "bridge_blitz",
			Name = "Bridge Blitz",
			Zone = "skyport",
			Laps = 1,
			Points = {
				{ 300, -1140 },
				{ 1780, -1140 },
				{ 1780, -1320 },
				{ 1140, -1320 },
			},
			LengthStuds = 2300,
		},
	},
	MedalPace = { Bronze = 0.5, Silver = 0.62, Gold = 0.74 },
	Rewards = {
		BronzeGems = 5,
		SilverGems = 10,
		GoldGems = 20,
		CashIncomeSeconds = 600,
		GrandPrixCashIncomeSeconds = 1800,
		GrandPrixGems = { 25, 15, 10 },
	},
	CountdownSeconds = 3,
	-- A checkpoint counts only for a car moving along its road: two routes cross, and Harbor Dash runs through one of its own checkpoints on another road.
	HeadingDot = 0.5,
	-- A run longer than the route at this share of the car's top speed is out of time: half of Bronze pace.
	TimeLimitPace = 0.25,
	ProgressWindowStuds = 120,
	-- A route that just ended starts again only after the car has been this far from its start: a ring's finish runs into its own start zone.
	RestartClearStuds = 60,
	Rivals = {
		Enabled = true,
		List = {
			-- ShiftStuds moves a rival off the racing line, right positive, so the grid reads staggered two wide: in single file it read as traffic (loop pass 1).
			{ Id = "penny", Name = "Penny", Medal = "Bronze", Paint = "#C9803E", GridAheadStuds = 40, ShiftStuds = 0 },
			{ Id = "dash", Name = "Dash", Medal = "Silver", Paint = "#C9D2DC", GridAheadStuds = 70, ShiftStuds = -6 },
			{ Id = "blaze", Name = "Blaze", Medal = "Gold", Paint = "#F2B91D", GridAheadStuds = 100, ShiftStuds = 0 },
		},
		Finish = "metallic",
		LaneOffsetStuds = 8,
		CornerRadiusStuds = 24,
		SampleStuds = 8,
		EndInsetStuds = 4,
		ClearHeightStuds = 13,
		FadeSeconds = 2,
		FinishToleranceSeconds = 0.25,
		SurfaceToleranceStuds = 0.5,
	},
}
