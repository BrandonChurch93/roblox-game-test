--!nonstrict
-- Constants for the city's life: traffic, parked cars, pedestrians, birds, boats, the blimp, flags (AmbientLife on the client).
-- Each value lives here once; read it from this module, never retype it. Counts by quality level live in Config/Budgets.
-- Nonstrict on purpose: rows differ in shape, so strict inference would flag valid data.
return {
	Folder = "Life",
	ResyncSeconds = 1.5,
	FadeSeconds = 0.6,
	-- Things spawn this far from the camera at least, out of its view when they can.
	SpawnMinStuds = 90,
	-- Past this a car or a walker may appear in view, fading in.
	SpawnInViewStuds = 260,
	ViewDot = 0.35,
	Traffic = {
		Folder = "Traffic",
		Kinds = { street = true, boulevard = true },
		Models = { "Car_Medium_01", "Car_Taxi_01", "Car_Small_01", "Car_Sedan_01", "Car_Van_01", "Car_Muscle_01", "Car_Ambo_01", "Car_Police_01" },
		-- How often each model is picked, by its place in Models. Service vans are rare.
		Weights = { 5, 4, 5, 5, 3, 2, 1, 1 },
		-- The blue bodied models take a tint, a VertexColor multiplier over the shared atlas: the pack's blue, violet, sea green, sage, warm olive.
		TintModels = { Car_Medium_01 = true, Car_Small_01 = true, Car_Sedan_01 = true },
		Tints = { { 1, 1, 1 }, { 1.3, 0.82, 1.08 }, { 0.62, 1.18, 0.95 }, { 0.8, 1.28, 0.75 }, { 1.35, 1.15, 0.7 } },
		-- Turns the mesh so its nose leads. The Synty car meshes already face the part's LookVector (checked by capture).
		NoseYawDeg = 0,
		CruiseStuds = 30,
		TurnStuds = 13,
		UTurnStuds = 8,
		AccelStuds = 14,
		BrakeStuds = 34,
		StopSeconds = 1.1,
		-- Gap between the nose and the stop bar.
		StopClearStuds = 1.2,
		-- Bumper gap kept to anything ahead.
		FollowGapStuds = 5,
		LookAheadStuds = 34,
		LaneCheckStuds = 4.5,
		-- A player or a player's car is kept this far off the nose, looked for this far ahead and this wide.
		PlayerGapStuds = 7,
		PlayerLookStuds = 40,
		PlayerCheckStuds = 6,
		CharacterRadiusStuds = 1.5,
		VehicleRadiusStuds = 5,
		-- A junction is entered only when its exit lane is clear this far.
		ExitClearStuds = 24,
		-- A U-turn at a dead end stops this far before the end of the deck.
		DeadEndClearStuds = 14,
		-- The share of exits that go straight on when straight on is one of them.
		StraightShare = 0.5,
		CurveStepStuds = 2,
		YawSharpness = 14,
		SpawnMaxStuds = 520,
		DespawnStuds = 640,
		-- A car held still with a player close by, or with a player's car close behind or beside it this long, gives way:
		-- it fades and comes back elsewhere, so no path is blocked for long (H7).
		YieldSeconds = 2,
		YieldRadiusStuds = 18,
		-- A player's car in the lane behind, up to this far back, counts as held up: a racer that rams a slow car falls
		-- back past the yield radius before it catches up again.
		TailStuds = 40,
		StuckSeconds = 8,
		-- Keeps spawned cars off junctions.
		SpawnJunctionClearStuds = 20,
		SpawnGapStuds = 30,
		SpawnTries = 12,
		-- A car spawns rolling at this share of cruise speed, not from a standstill.
		SpawnSpeedShare = 0.5,
		-- Under this speed a car counts as still.
		StillStuds = 0.5,
	},
	Parked = {
		Kinds = { street = true },
		SpacingStuds = 34,
		-- Of the spots along the curbs, this share holds a car; the choice is fixed by Seed.
		FillShare = 0.55,
		Seed = 41,
		CurbGapStuds = 0.6,
		JunctionClearStuds = 22,
		TaxiClearStuds = 30,
		-- A recorded race line closer than this to a parked car's inner side moves the car away.
		RaceClearStuds = 6,
		ShowStuds = 420,
	},
	Pedestrians = {
		Looks = { "walker_a", "walker_b", "walker_c", "walker_d", "walker_e", "walker_f", "walker_g", "walker_h" },
		SpeedStuds = { 4.2, 6 },
		-- Offsets from the curb's outer edge across the sidewalk.
		WalkInsetStuds = { 5, 7.5 },
		CornerRadiusStuds = 4,
		SpacingStuds = 26,
		ShowStuds = 360,
		-- Out and back walks stop at each end and look around.
		EndPauseSeconds = { 1.5, 4 },
		StepAsideStuds = 2.4,
		StepAsideLookStuds = 10,
		StopForStuds = 3,
		ProbeEverySeconds = 0.3,
		ProbeRadiusStuds = 1,
		ProbeAheadStuds = 5,
		ProbeLiftStuds = 1.6,
		AvoidSharpness = 5,
		-- Extra room between two side probes, and how long a sidestep is held past the obstacle.
		ProbeStepGapStuds = 0.6,
		AvoidHoldSeconds = 0.5,
		SpawnTries = 8,
		-- Under this speed a pedestrian stands and looks around.
		MovingStuds = 0.4,
		IdleLookDeg = 15,
		IdleLookHz = 0.3,
		HonkWaveStuds = 45,
		WaveSeconds = 2.2,
		-- Past this, a pedestrian moves without its pose being worked out every frame.
		PoseStuds = 160,
		FarPoseEvery = 3,
		Pet = { BehindStuds = 3.2, SideStuds = 1.6, Finish = "Normal", Size = "Regular" },
		-- A probe hit whose surface faces up more than this is ground, such as the pier's ramp, not something in the way.
		GroundNormalY = 0.7,
		Walks = {
			{ Kind = "block", X = { "west_ave", "second_ave" }, Z = { "north_blvd", "market_st" } },
			{ Kind = "block", X = { "second_ave", "main_st" }, Z = { "north_blvd", "market_st" } },
			{ Kind = "block", X = { "main_st", "fourth_ave" }, Z = { "north_blvd", "market_st" } },
			{ Kind = "block", X = { "fourth_ave", "east_ave" }, Z = { "north_blvd", "market_st" } },
			{ Kind = "block", X = { "west_ave", "second_ave" }, Z = { "market_st", "civic_st" } },
			{ Kind = "block", X = { "second_ave", "main_st" }, Z = { "market_st", "civic_st" } },
			{ Kind = "block", X = { "main_st", "fourth_ave" }, Z = { "market_st", "civic_st" } },
			{ Kind = "block", X = { "fourth_ave", "east_ave" }, Z = { "market_st", "civic_st" } },
			{ Kind = "block", X = { "west_ave", "second_ave" }, Z = { "civic_st", "shoreline_dr" } },
			{ Kind = "block", X = { "second_ave", "fourth_ave" }, Z = { "civic_st", "shoreline_dr" } },
			{ Kind = "block", X = { "fourth_ave", "east_ave" }, Z = { "civic_st", "shoreline_dr" } },
			{ Kind = "block", X = { "coast_rd", "marina_rd" }, Z = { "north_blvd", "market_row" } },
			{ Kind = "block", X = { "marina_rd", "west_ave" }, Z = { "north_blvd", "market_row" } },
			{ Kind = "block", X = { "coast_rd", "marina_rd" }, Z = { "market_row", "ocean_drive" } },
			{ Kind = "block", X = { "marina_rd", "west_ave" }, Z = { "market_row", "ocean_drive" } },
			-- Along the pier from the foot of the ramp to the head, at these offsets from its centerline.
			{ Kind = "line", Road = "pier", From = 512, To = 928, Offsets = { -11, -5, 5, 11 } },
			-- Round the inner sidewalk of the Arcade Loop, whole all the way round; the outer one is cut by the causeway.
			{ Kind = "ring", Road = "neon_ring" },
		},
	},
	Gulls = {
		Template = "Gull",
		Circles = {
			{ Center = { 1320, -120 }, RadiusStuds = 130, Y = 62 },
			{ Center = { -320, 720 }, RadiusStuds = 150, Y = 48 },
			{ Center = { 420, 760 }, RadiusStuds = 120, Y = 55 },
			{ Center = { 0, 1010 }, RadiusStuds = 90, Y = 72 },
			{ Center = { -1250, 100 }, RadiusStuds = 85, Y = 42 },
		},
		SpeedStuds = { 18, 26 },
		BobStuds = 3,
		BobHz = 0.12,
		BankDeg = 22,
		FlapHz = 3.2,
		FlapDeg = 38,
		GlideDeg = 6,
		-- Each gull flaps for a while, then glides.
		FlapSeconds = { 0.8, 1.6 },
		GlideSeconds = { 1.5, 4 },
		RadiusJitterStuds = 30,
		HeightJitterStuds = 12,
	},
	Pigeons = {
		Template = "Pigeon",
		-- On downtown sidewalks: a road, a place along it and a side, as the road's own lamps are placed.
		Flocks = {
			{ Road = "market_st", T = -120, Side = -1 },
			{ Road = "market_st", T = 120, Side = 1 },
			{ Road = "civic_st", T = -120, Side = -1 },
			{ Road = "civic_st", T = 120, Side = 1 },
			{ Road = "second_ave", T = -810, Side = 1 },
			{ Road = "fourth_ave", T = -590, Side = -1 },
			{ Road = "main_st", T = -590, Side = 1 },
			{ Road = "north_blvd", T = -120, Side = -1 },
		},
		FlockRadiusStuds = 2.6,
		ShowStuds = 260,
		PeckHz = { 0.6, 1.4 },
		PeckDeg = 40,
		HopEverySeconds = { 1.5, 5 },
		HopStuds = 1.2,
		HopSeconds = 0.25,
		-- A car moving faster than ScatterSpeedStuds within ScatterStuds, or anyone within FootStuds, sends the flock up.
		ScatterStuds = 22,
		ScatterSpeedStuds = 6,
		FootStuds = 5,
		FleeSeconds = 2.4,
		FleeStuds = { 26, 40 },
		FleeHeightStuds = { 14, 26 },
		AwaySeconds = { 6, 10 },
		LandSeconds = 2.6,
		FlapHz = 9,
		FlapDeg = 55,
		-- On the ground the wings sweep back along the body; hinged down they read as legs.
		FoldSweepDeg = 80,
		MaxPerFlock = 6,
		AwayCircleStuds = 6,
		AwayCircleSeconds = 3,
		LandArcStuds = 6,
		-- A landing pigeon flaps for this first share of the descent, then glides in.
		LandFlapShare = 0.6,
		FleeSpreadDeg = 60,
		HopLiftStuds = 0.3,
	},
	Boats = {
		Templates = { "Motorboat", "Sailboat" },
		Routes = {
			{ Points = { { -900, 900 }, { -300, 860 }, { -220, 1240 }, { -800, 1360 } } },
			{ Points = { { 300, 900 }, { 980, 900 }, { 1040, 1300 }, { 400, 1360 } } },
			{ Points = { { 1380, -700 }, { 1720, -520 }, { 1720, 280 }, { 1380, 440 } } },
			{ Points = { { -700, -1300 }, { 560, -1300 }, { 560, -1560 }, { -700, -1560 } } },
		},
		SpeedStuds = { 7, 11 },
		BobStuds = 0.35,
		BobHz = 0.25,
		RollDeg = 2.5,
		PitchDeg = 1.5,
		-- Pitch and roll run at these multiples of the bob so the two never line up.
		PitchRate = 0.8,
		RollRate = 1.3,
		CurveStepStuds = 6,
		ShowStuds = 1400,
	},
	Blimp = {
		Template = "Blimp",
		Center = { 0, -150 },
		RadiusStuds = 820,
		Y = 230,
		LapSeconds = 300,
		BobStuds = 2,
		BobHz = 0.05,
		PitchDeg = 2,
		PitchRate = 2,
	},
	Flags = {
		Tag = "WindFlag",
		-- Sway about the pole, scaled by Workspace.GlobalWind's length over WindFull.
		WindFull = 5,
		-- Strong wind turns the flag at most this many times its full sway.
		WindMaxShare = 1.5,
		SwayDeg = 9,
		FlutterDeg = 3,
		SwayHz = 0.35,
		FlutterHz = 2.4,
		ShowStuds = 300,
	},
	-- The templates BuildLifeLibrary makes in ReplicatedStorage.Assets[Folder]. Sizes in studs, colors as hex.
	Build = {
		Gull = {
			Body = { 0.9, 0.8, 2.2 },
			Head = 0.75,
			HeadAt = { 0, 0.35, -1.05 },
			Beak = { 0.18, 0.16, 0.5 },
			Wing = { 2.6, 0.12, 0.9 },
			WingTip = { 0.9, 0.13, 0.7 },
			Tail = { 0.7, 0.12, 0.6 },
			Colors = { Body = "#F2EFE8", Wing = "#B9C0C8", Tip = "#3B3F48", Beak = "#F2B134", Eye = "#2A2D34" },
		},
		Pigeon = {
			Body = { 0.7, 0.65, 1.1 },
			Head = 0.42,
			HeadAt = { 0, 0.42, -0.5 },
			Neck = { 0.5, 0.35, 0.4 },
			Beak = { 0.1, 0.1, 0.22 },
			Wing = { 0.9, 0.08, 0.6 },
			Tail = { 0.4, 0.08, 0.45 },
			Leg = { 0.08, 0.28, 0.08 },
			Colors = { Body = "#8C939E", Head = "#6E7480", Neck = "#4E8C86", Wing = "#7B828D", Bar = "#4A4F58", Beak = "#3A3A40", Leg = "#C9736A", Eye = "#E8873A" },
		},
		Motorboat = {
			Hull = { 7, 3.2, 20 },
			DraftShare = 0.38,
			Stripe = 0.5,
			Deck = { 6, 0.4, 15 },
			Cabin = { 4.6, 2.6, 5.5 },
			CabinZ = -1,
			Screen = { 4.4, 1.6, 0.2 },
			Rail = 0.25,
			Colors = { Hull = "#F2EFE8", Stripe = "#2F7FB5", Deck = "#C8A27A", Cabin = "#F2EFE8", Glass = "#7FB8C9", Rail = "#B9C0C8" },
		},
		Sailboat = {
			Hull = { 6, 3, 18 },
			DraftShare = 0.4,
			Stripe = 0.45,
			Deck = { 5, 0.4, 13 },
			Cabin = { 3.4, 1.6, 4.5 },
			CabinZ = 1.5,
			Mast = { 0.35, 20 },
			MastZ = -1,
			Boom = { 0.3, 7 },
			BoomLift = 2.4,
			Sail = 0.15,
			SailShare = 0.92,
			JibShare = 0.7,
			Colors = { Hull = "#F2EFE8", Stripe = "#E86F5A", Deck = "#C8A27A", Cabin = "#F2EFE8", Mast = "#D9D4C8", Sail = "#FBF6EC", Glass = "#7FB8C9" },
		},
		Blimp = {
			Envelope = { 22, 22, 80 },
			Band = 3,
			BandAt = { -18, 0, 18 },
			Fin = { 0.8, 10, 12 },
			FinAt = 32,
			Gondola = { 6, 4.5, 16 },
			GondolaY = -12.2,
			Window = { 0.2, 1.4, 12 },
			Colors = { Envelope = "#F4EBD9", Band = "#E86F5A", Fin = "#2F7FB5", Gondola = "#3E4A52", Window = "#FFE6A8" },
		},
	},
}
