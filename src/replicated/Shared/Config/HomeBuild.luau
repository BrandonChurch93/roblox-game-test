--!nonstrict
-- Constants for HomeBuild. Each value lives here once; read it from this module, never retype it.
-- Nonstrict on purpose: rows differ in shape, so strict inference would flag valid data.
-- Every point is in the plot frame of `World.PlotLayout` (x right, z into the plot), heights are above the lawn.
return {
	Folder = "Homes",
	ModelName = "Tier%02d",
	Wall = { ThicknessStuds = 1, LiningStuds = 0.2, GableThicknessStuds = 1 },
	-- Seams in a darker tone, not a wood texture: art direction keeps flat SmoothPlastic, and a flat floor did not read as wood.
	Floor = { ThicknessStuds = 0.15, FoundationLipStuds = 0.3, FoundationSinkStuds = 0.6, SeamEveryStuds = 6, SeamStuds = { 0.15, 0.03 } },
	Wainscot = { HeightStuds = 2, ProudStuds = 0.12, RailStuds = { 0.3, 0.3 } },
	Crown = { HeightStuds = 0.9, ProudStuds = 0.35 },
	Beam = { WidthStuds = 1.2, DepthStuds = 1 },
	Bench = { DepthStuds = 2.2, HeightStuds = 1.8, CushionStuds = 0.5, CushionInsetStuds = 0.3 },
	Curtain = { WidthStuds = 2, OverlapStuds = 0.5, DepthStuds = 0.25, DropStuds = 0.5, RiseStuds = 0.8, RodStuds = 0.3, RodReachStuds = 0.6 },
	Ceiling = { ThicknessStuds = 0.5 },
	Roof = { ThicknessStuds = 0.8, RidgeStuds = { 1.2, 0.7 }, FlatThicknessStuds = 0.8, FasciaStuds = { 0.4, 1 }, GableBandStuds = { 0.7, 0.25 } },
	Window = {
		FrameStuds = 0.5,
		FrameProudStuds = 0.2,
		FrameDepthStuds = 0.9,
		SillProudStuds = 0.5,
		SillReachStuds = 0.4,
		SillHeightStuds = 0.4,
		PaneThicknessStuds = 0.2,
		PaneTransparency = 0.35,
		MullionFromStuds = 9,
		MullionStuds = 0.4,
	},
	Door = {
		FrameStuds = 0.5,
		FrameProudStuds = 0.25,
		LeafThicknessStuds = 0.35,
		KnobStuds = 0.5,
		KnobHeightStuds = 3.6,
		PanelStuds = { 0.06, 0.5 },
	},
	FlowerBox = { HeightStuds = 1, DepthStuds = 1.4, InsetStuds = 0.6, BloomStuds = 1.1, BloomEveryStuds = 2.2 },
	Shutter = { WidthStuds = 1.6, ThicknessStuds = 0.3 },
	Stand = {
		RowZ = { 12, 24, 36 },
		ColumnX = { 7.5, 19.5, 31.5, 43.5 },
		-- On a thin base the stand read as a white puck from the street: a wide trim foot makes it an object.
		BaseStuds = { 6.4, 1 },
		-- At 1.4 an empty stand read as a white disc lost in the lawn from the street.
		PlinthStuds = { 5, 2.6 },
		-- A thin ring and the street lamp light left the stand dark at night: a thicker ring, and a short bright light of its own.
		-- A thin band: at 0.35 its glow outshone the pet at night.
		RingStuds = { 5.4, 0.18 },
		-- A point light at the ring lit the pet from below and washed the top white; one over the pet lit the plinth more than the pet. A spot aimed down makes the pet the brightest thing on the stand; at 3.5 it washed the stand body white.
		Light = { Kind = "Spot", AngleDeg = 50, Range = 9, Brightness = 2.2, Priority = true, LiftStuds = 5 },
		-- The pet sleeps on a cushion like the room's pads: a bare top read as a cake.
		CushionStuds = { 3.2, 0.3 },
		RingDropStuds = 0.2,
		-- An opaque coral band: the faint teal ring left the stand a pale puck from the road by day.
		RingTransparency = 0,
		-- Leaning out at 35 degrees the plate read as a ramp, and leaning on the foot as a loose slab: a plaque flat on the plinth face.
		-- A flat plate on the round face shows its ends as a box: narrow and sunk, so the ends stay near the face.
		PlateStuds = { 1.6, 0.8, 0.3 },
		PlateCenterStuds = 1.6,
		PlateSinkStuds = 0.26,
	},
	Incubator = {
		-- At 4 across in cream they read as small grey shapes behind the porch rail: larger, in the stand's colors.
		BaseStuds = { 6, 2 },
		CollarStuds = { 5.3, 0.3 },
		-- Clear glass read as a grey smudge against the lit window behind it: a pale aqua shell with an edge.
		DomeStuds = 5.6,
		DomeTransparency = 0.4,
		LampStuds = { 1.8, 0.3 },
		RingStuds = { 6.3, 0.3 },
		RingDropStuds = 0.2,
		-- Inside the dome the light left its outer face dark, and a glowing dome hid the egg: the light hangs just over the dome.
		Light = { Range = 8, Brightness = 1.4, LiftStuds = 4.6 },
		EggLiftStuds = 0.5,
	},
	Pad = { BaseStuds = { 5.6, 0.2 }, CushionStuds = { 5, 0.5 }, RugMarginStuds = 5, RugThicknessStuds = 0.1, RugBorderStuds = 0.4, RugStripeStuds = { 1.5, 0.6 } },
	-- At 1.6 wide the mailbox read as a dark speck beside the egg bed from the street; in the trim color it still read as a kiosk.
	Mailbox = { PostStuds = { 0.7, 3.6 }, BoxStuds = { 2.6, 2.4, 4 }, FlagStuds = { 0.25, 1.6, 0.8 }, DoorStuds = 0.2 },
	Sign = {
		PostStuds = { 0.5, 5 },
		PostGapStuds = 8.4,
		BoardStuds = { 9.6, 3.6, 0.4 },
		BoardBottomStuds = 2,
		PixelsPerStud = 40,
		TextShare = 0.56,
	},
	Light = { FixtureStuds = { 2.8, 1 }, DropStuds = 3, CordStuds = 0.2, Range = 26, Brightness = 1.5 },
	-- Green mounds with a small bloom on top: a grid of colored balls read as a tray of eggs.
	Bed = { EdgeStuds = 0.5, EdgeHeightStuds = 0.7, SoilRiseStuds = 0.15, MoundStuds = { 3.2, 2.6, 2.9 }, BloomStuds = 1.3, EveryStuds = 4.6, LeafEvery = 3, BloomColors = 3 },
	PorchLight = { PlateStuds = { 0.9, 1.8, 0.25 }, ArmStuds = 0.7, GlobeStuds = 1, CapStuds = { 0.9, 0.25 }, HeightStuds = 6.6, DoorGapStuds = 1.4 },
	Furniture = {
		Rug = { ReachStuds = 11, MarginStuds = 1.5 },
		-- Three equal squares of flat color read as paint swatches: a tall middle picture, and each holds a sun or a sea.
		Art = {
			SizesStuds = { { 3.2, 3.2 }, { 4, 5.2 }, { 3.2, 3.2 } },
			Motifs = { { Sun = true }, { Sun = true, Sea = true }, { Sea = true } },
			SunStuds = 1.2,
			SeaShare = 0.35,
			MotifThicknessStuds = 0.06,
			FrameStuds = 0.35,
			CenterStuds = 8,
			GapStuds = 4.8,
			ThicknessStuds = 0.2,
		},
		-- At 9 long the lounge read as a doll's corner of an empty hall.
		Sofa = { LengthStuds = 13.5, DepthStuds = 5, SeatStuds = 2, BackStuds = 4.6, ArmStuds = 1.1 },
		Table = { TopStuds = { 7, 0.5, 4.4 }, HeightStuds = 2 },
		Armchair = { WidthStuds = 4.4, DepthStuds = 3.8, SeatStuds = 1.8, BackStuds = 3, ArmStuds = 0.8 },
		-- At 3.2 the topiary by the door filled a quarter of the view from the doorway.
		BigPlant = { PotStuds = { 2, 1.8 }, LeafStuds = { 2.6, 2.1, 1.6 } },
		Palm = { PotStuds = { 3.8, 2.6 }, TrunkStuds = { 1.3, 8 }, CrownStuds = 2.2, FrondStuds = { 2.2, 0.2, 6 }, Fronds = 6, DroopDeg = 30 },
		Porthole = { RingStuds = { 4.6, 0.4 }, GlassStuds = 3.4 },
		Surfboard = { SizeStuds = { 2.2, 0.3, 9 }, LeanStuds = 1.2, StripeStuds = 0.4 },
		FloorLamp = { PoleStuds = { 0.3, 6.5 }, ShadeStuds = { 2, 1.6 } },
		Plant = { PotStuds = { 1.8, 1.6 }, LeafStuds = 2.6 },
		Shelf = { WidthStuds = 8, HeightStuds = 9, DepthStuds = 1.6, Boards = 3 },
		-- The plaque on top of the border must clear the crown molding: board bottom 2.8, plaque 1.2 tall.
		Trophy = { WidthStuds = 22, HeightStuds = 9, BottomStuds = 2.8, FrameStuds = 0.6, Shelves = 3, ShelfDepthStuds = 1, PlaqueStuds = { 6, 1.2, 0.3 }, EmblemStuds = 1, BorderStuds = 0.4, StripStuds = 0.25 },
	},
	-- A half lowered door: a fully open garage read as a black hole in the house from the street.
	Garage = { LipStuds = 3.6, Seams = 2, SeamStuds = { 0.15, 0.1 }, ShelfStuds = { 12, 0.4, 2 }, ShelfHeightsStuds = { 3.5, 6.5 } },
	Tiers = {
		{
			Tier = 1,
			FloorY = 1,
			WallHeight = 15,
			Body = { -22, 60, 40, 100 },
			Roof = { Kind = "gable_x", Rise = 8.5, Overhang = 2.4 },
			Garage = { Rect = { -46, 60, -22, 92 }, WallHeight = 11.5, Opening = { -43.5, -24.5, 9 }, Overhang = 1.2 },
			Door = { 11, 17, 8 },
			Windows = {
				Front = { { -16, -2, 3, 11 }, { 23, 36, 3, 11 } },
				Right = { { 70, 90, 3, 11 } },
				Back = { { 12, 34, 4, 11 } },
				Left = {},
			},
			FlowerBoxes = true,
			Shutters = true,
			Porch = {
				Deck = { -4, 50, 40, 60 },
				Step = { 2, 48.5, 12, 50 },
				PostX = { -3.2, 9, 19, 39.2 },
				PostZ = 50.8,
				PostStuds = 0.8,
				RoofLow = 11.6,
				RoofHigh = 14,
				RoofReach = 1.4,
				-- No rail: on a deck one step up it only crossed the incubators from the yard.
				Rails = {},
				RailHeights = { 1.2 },
				RailStuds = 0.3,
			},
			Incubators = { { 23, 53.2 }, { 29.5, 53.2 }, { 36, 53.2 }, { 5.5, 56.4 }, { -1, 56.4 } },
			Stands = { { 1, 1 }, { 1, 2 }, { 1, 3 }, { 1, 4 } },
			Pads = { Columns = { 12, 22, 32 }, Rows = { 76, 88 } },
			Living = {
				Sofa = { -18.3, 72 },
				Table = { -12.8, 72 },
				Armchair = { -11, 63.8 },
				FloorLamp = { -19.5, 64 },
				Plant = { -3, 63.2 },
				BigPlants = { { -19.5, 92.5 }, { 20.5, 63 } },
				Shelf = { -20.2, 85 },
			},
			TrophyX = -8,
			Lights = { { -8, 80 }, { 22, 80 } },
			Beams = { -8, 7, 22 },
			Bench = { 15, 31 },
			Bushes = { { -18, 57.5 }, { -10, 57.5 }, { 43.2, 66 }, { 43.2, 96 } },
			Trees = { { 30, 118 }, { -30, 112 } },
			Patio = { 8, 100, 34, 110 },
			Beds = { { -21, 9, -12, 42 } },
			Chimney = { 30, 84, 2.6, 9 },
		},
		{
			Tier = 2,
			-- At 3.5 the deck read as ground level: the cottage must look raised from the street.
			FloorY = 5.5,
			WallHeight = 15,
			Body = { -22, 60, 36, 104 },
			Roof = { Kind = "gable_z", Rise = 12, Overhang = 2.4, AtticWindow = { 5, 3.5, 5 }, Battens = { EveryStuds = 3.6, WidthStuds = 0.25, ProudStuds = 0.15 } },
			Garage = { Rect = { -46, 60, -22, 92 }, WallHeight = 13, Opening = { -43.5, -24.5, 9 }, Overhang = 1.2 },
			Door = { 11, 17, 8 },
			Windows = {
				Front = { { -16, -2, 2.5, 11.5 }, { 22, 33, 2.5, 11.5 } },
				Right = { { 66, 80, 2.5, 11.5 }, { 86, 99, 2.5, 11.5 } },
				Back = { { 10, 32, 4, 11 } },
				Left = {},
			},
			Shutters = true,
			Deck = {
				Front = { -22, 50, 46, 60 },
				Side = { 36, 60, 46, 92 },
				Stairs = { 0, 44, 14, 50, 6 },
				SkirtStuds = 0.4,
				PostEveryStuds = 8,
				PostStuds = 0.6,
				RailHeights = { 1.8, 3.4 },
				RailStuds = 0.3,
				BoardStuds = 0.5,
			},
			Awning = { From = -3, To = 31, Stripes = 17, High = 13, Low = 10.2, Reach = 7, ThicknessStuds = 0.3, PoleStuds = 0.4, Bulbs = { EveryStuds = 2.5, Studs = 0.9, DropStuds = 0.5 } },
			-- Behind the awning poles (z 53.4) and clear of the door (x 11 to 17); the last on the side deck.
			Incubators = { { 20.5, 56.4 }, { 27, 56.4 }, { 33.5, 56.4 }, { 40, 56.4 }, { 41, 64 } },
			Stands = { { 1, 1 }, { 1, 2 }, { 1, 3 }, { 1, 4 } },
			Pads = { Columns = { 4, 13, 22, 31 }, Rows = { 78, 90 } },
			Living = {
				Sofa = { -18.3, 72 },
				Table = { -12.8, 72 },
				Armchair = { -11, 63.8 },
				FloorLamp = { -19.5, 64 },
				Plant = { -3, 63.2 },
				BigPlants = { { 20, 63 } },
				Shelf = { -20.2, 86 },
				-- Tier 2 must read richer than the bungalow room: a palm, a surfboard and a porthole (z, height above the floor).
				-- The palm stands in the back corner: in the near corner its flat fronds were the crudest thing in the shot.
				Palm = { -16, 97 },
				Surfboard = 91.4,
				-- Over the surfboard: over the shelf it sat on the pendant's line from the room's door.
				Porthole = { 91.4, 11.6 },
			},
			-- In the navy trim the empty board read as a chalkboard slab, the heaviest shape in the room.
			TrophyPaint = "Wall",
			-- The front windows under the awning always glow, so the cottage outshines the bungalow at night.
			FrontAlwaysLit = true,
			TrophyX = -8,
			Lights = { { -8, 82 }, { 20, 82 } },
			Beams = { -8, 6, 20 },
			Bench = { 13, 29 },
			Bushes = { { -19, 48 }, { -10, 48 }, { 20, 48 }, { 30, 48 }, { 40, 48 } },
			Trees = { { 26, 124 }, { -32, 114 }, { -6, 130 } },
			Patio = { 6, 104, 34, 116 },
			Beds = { { -21, 9, -12, 42 } },
			Chimney = { -8, 88, 2.6, 9 },
		},
	},
}
