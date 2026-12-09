--!nonstrict
-- How BuildCity dresses the far district lots, in the same lot frame as Config/City: x across the front, z from the front (-) to the back (+),
-- heights from the lot's pad. Positions and lot sizes stay in Config/World.Landmarks. Colors are WorldPalette paths.
-- Nonstrict on purpose: rows differ in shape, so strict inference would flag valid data.
return {
	-- A coin telescope on a post: the head tilts up toward the view.
	Viewer = { FootStuds = { 2.4, 0.5 }, PostStuds = { 0.6, 3.4 }, HeadStuds = { 1.6, 1.5, 2.8 }, EyeStuds = { 0.7, 1.4 }, TiltDeg = 14, Color = "Hills.Primary", Post = "MetalDark", Eye = "Gold" },
	Lots = {
		-- The dome faces Redwood Road (bearing 51 from the knoll's middle, measured from the road's samples); the stair runs down to it.
		observatory = {
			Kind = "observatory",
			FrontDeg = 51,
			Terrace = { RadiusStuds = 50, ThicknessStuds = 3, Color = "Hills.Stone", Edge = "Hills.StoneDark", EdgeStuds = 1.2 },
			Rail = { HeightStuds = 3.2, PostEveryDeg = 10, PostStuds = 0.5, BarStuds = 0.35, Color = "BuildingWhite", GapDeg = 14 },
			Drum = { RadiusStuds = 19, HeightStuds = 18, Color = "BuildingWhite", Band = "Hills.Terracotta", BandStuds = 1.6, Cornice = "Hills.Cream", CorniceStuds = 1.4 },
			Dome = { Color = "Hills.Dome", Slit = "Hills.Slit", SlitWidthStuds = 5, SlitYawDeg = 150, SlitFromDeg = 8, SlitPieces = 9 },
			Scope = { PitchDeg = 38, LengthStuds = 26, DiameterStuds = 4.4, Color = "Hills.Cream", Ring = "Gold", RingStuds = 5.4 },
			Door = { WidthStuds = 7, HeightStuds = 10, Color = "Hills.Primary", Frame = "Hills.Cream" },
			Portico = { DepthStuds = 6, ColumnStuds = 1.4, HeightStuds = 12, RoofStuds = { 14, 1.2, 8 }, Color = "BuildingWhite", Roof = "Hills.Terracotta" },
			Sign = { At = { 0, -42 }, Size = { 18, 3.4, 0.6 }, PostStuds = { 0.5, 3 } },
			Benches = { { -26, -26, 225 }, { 26, -26, 135 }, { -34, 10, 270 }, { 34, 10, 90 } },
			Lanterns = { { -14, -44 }, { 14, -44 }, { -44, -6 }, { 44, -6 } },
			Viewers = { { -30, 34, 200 }, { 30, 34, 160 } },
			LawnBeds = { { -20, 30 }, { 20, 30 } },
			-- The knoll falls about 1.1 studs per stud: at a 2 stud tread the stair ended 16 studs above the road.
			Stair = { WidthStuds = 10, TreadStuds = 1.2, RiseStuds = 1, SinkStuds = 2, Color = "Hills.Stone", Edge = "Hills.StoneDark", EdgeStuds = 0.8, RoadMarginStuds = 2, MaxStuds = 260, LampEveryStuds = 24 },
		},
		-- The deck looks out over the bay (bearing 108 toward the Loop); the station stands on its north side.
		lookout = {
			Kind = "lookout",
			FrontDeg = 108,
			Pad = "Hills.Stone",
			PavingGrid = { Rect = { -30, -30, 30, 30 }, EveryStuds = 6, LineStuds = 0.4, LiftStuds = { 0.01, 0.04 }, StepStuds = 0.005, Color = "Hills.StoneDark" },
			Rail = { Runs = { { -30, -30, 30, -30 }, { 30, -30, 30, 12 }, { -30, -30, -30, 12 } }, HeightStuds = 3.4, PostEveryStuds = 4, PostStuds = 0.45, BarStuds = 0.35, Bars = 2, Color = "BuildingWhite", Cap = "Hills.Terracotta" },
			Viewer = { At = { 0, -24, 0 } },
			Benches = { { -14, -18, 0 }, { 14, -18, 0 } },
			Lanterns = { { -26, -26 }, { 26, -26 }, { -26, 20 }, { 26, 20 } },
			Planters = { { -20, 24 }, { 20, 24 } },
			Sign = { At = { 0, 26 }, Size = { 16, 3.2, 0.6 }, PostStuds = { 0.5, 3 } },
		},
		villa_row = {
			Kind = "villas",
			FrontDeg = 90,
			Seed = 512,
			-- At FrontDeg 90 the lot's x runs south along world z and its z runs west: the lane runs north to south through the lot.
			Lane = { Z = 5, FromX = -76, ToX = 76, WidthStuds = 14, Color = "Concrete", Edge = "Hills.StoneDark", EdgeStuds = 0.8, ThicknessStuds = 0.6 },
			-- From the lane's north end to Redwood Road's west edge (world x, z of the far end).
			Connector = { FromX = -70, To = { -1466, -918 } },
			-- z of each row's villa centers and the way they face (lot degrees: 0 faces -z, 180 faces +z), x of each villa.
			Rows = { { Z = -42, Deg = 180 }, { Z = 48, Deg = 0 } },
			X = { -57, -19, 19, 57 },
			Villa = {
				BodyStuds = { 22, 26 },
				FloorStuds = 11,
				Floors = 2,
				Roof = { RiseStuds = 7, OverhangStuds = 1.6, ThicknessStuds = 0.6 },
				Base = "Hills.StoneDark",
				BaseStuds = 1.2,
				Windows = { WidthStuds = 3.6, HeightStuds = 5, SillStuds = 3, EveryStuds = 7, Shutter = "Hills.Primary", ShutterStuds = 1.6, ProudStuds = 0.25 },
				Door = { WidthStuds = 4.6, HeightStuds = 8.4, Color = "Hills.Primary", Frame = "Hills.Cream" },
				Balcony = { WidthStuds = 10, DepthStuds = 3, RailStuds = 2.6, Color = "BuildingWhite" },
				Chimney = { Studs = { 2.6, 6, 2.6 }, Color = "Hills.StoneDark" },
				DriveStuds = 8,
				Garage = { WidthStuds = 9, HeightStuds = 8, Color = "Hills.Cream" },
				Hedge = { HeightStuds = 2.4, WidthStuds = 1.6, Color = "Foliage.2" },
				Yard = { Color = "Foliage.1", ThicknessStuds = 0.4 },
			},
			Trees = { { -76, -66 }, { 76, -66 }, { -76, 68 }, { 0, 68 }, { 76, 68 }, { -38, 70 }, { 38, 70 } },
			Lanterns = { { -38, -4 }, { 0, -4 }, { 38, -4 }, { -19, 14 }, { 19, 14 } },
		},
		-- Terraces step up the slope toward its high west side; vines run along each terrace, across the slope.
		vineyard = {
			Kind = "vineyard",
			FrontDeg = 90,
			Seed = 31,
			Terrace = { WidthStuds = 20, LiftStuds = 0.4, SinkStuds = 2, Color = "Hills.Stone", Cap = "Hills.StoneDark", CapStuds = 0.6, EndInsetStuds = 4 },
			Vines = { RowsPerTerrace = 2, InsetStuds = 5, PostEveryStuds = 12, PostStuds = { 0.5, 4.6 }, Post = "Wood", Canopy = { 1.8, 3, "Hills.Vine" }, CanopyDark = "Hills.VineDark", Grapes = 5, GrapeStuds = 1, Grape = "Hills.Grape", WireStuds = 0.12 },
			Path = { WidthStuds = 3, Color = "PathGravel" },
			RoadClearStuds = 8,
		},
	},
}
