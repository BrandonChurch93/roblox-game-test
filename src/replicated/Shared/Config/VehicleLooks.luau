--!nonstrict
-- Constants for VehicleLooks. Each value lives here once; read it from this module, never retype it.
-- Nonstrict on purpose: rows differ in shape, so strict inference would flag valid data.
-- Bodies: Size is { length, width, height to roof, wheel diameter } in studs (05-ART-DIRECTION.md section 10).
-- Shares are of the body length (along) or height (up). Cars of one body differ by their row in Cars.
return {
	Folder = "Vehicles",
	Groups = { Paint = "Paint", Glass = "Glass", Trim = "Trim", Accent = "Accent", Lights = "Lights" },
	Parts = {
		Chassis = "Chassis",
		Body = "Body",
		DriverSeat = "DriverSeat",
		PassengerSeat = "PassengerSeat",
		Wheel = "Wheel_%s",
		Tire = "Tire",
		Rim = "Rim",
		Hub = "Hub",
		Headlights = "Headlights",
		Taillights = "Taillights",
		Underglow = "Underglow",
		Exhaust = "Exhaust",
		WheelAttachment = "WheelAttach_%s",
		Spring = "Spring_%s",
		RearSeat = "PassengerSeat%d",
		Siren = "Siren",
	},
	-- A siren lens flashes with the horn; its Phase attribute says which half of the beat it lights.
	SirenPhaseAttribute = "Phase",
	-- Lenses rest unlit so the flash reads. Seconds matches the siren_engine Region.
	SirenFlash = { OffMaterial = "SmoothPlastic", BeatSeconds = 0.2, Seconds = 1.6 },
	-- A car listed here honks with its siren track in place of its tuned horn; the server marks the car with the Siren attribute.
	SirenHorns = { fire_engine = "siren_engine" },
	SirenAttribute = "Siren",
	WheelKeys = { "FL", "FR", "RL", "RR" },
	Colors = {
		Tire = "#3A3F4D",
		Rim = "#D9DEE6",
		Hub = "#9AA3B2",
		Trim = "#4A5163",
		-- At #4F7CA8 the glass was close to the paint in value and the cabins did not read on the contact sheet (loop pass 1).
		Glass = "#3A5679",
		Headlight = "#FFF6D6",
		Taillight = "#FF4D5E",
		Grille = "#3E4556",
		Seat = "#C9B79C",
		Liner = "#323745",
		SirenBlue = "#4DA3FF",
		Parcel = "#C99A62",
		Tape = "#F0E4C8",
	},
	GlassMaterial = "SmoothPlastic",
	-- At 0.35 the glass read as an empty frame; at 0.2 the seats showed through as floating cubes.
	GlassTransparency = 0.1,
	-- At 0.3 the sky washed the darker glass back to pale cyan on the sheet (loop pass 1).
	GlassReflectance = 0.15,
	-- A low screen is a thin plate with nothing behind it, so it can be clearer than a cabin.
	ScreenTransparency = 0.45,
	Common = {
		ClearanceShare = 0.55,
		BeltOverWheelShare = 0.86,
		WheelWidthShare = 0.46,
		WheelInsetStuds = 0.15,
		RimShare = 0.62,
		RimDepthStuds = 0.3,
		HubShare = 0.22,
		ArchGapStuds = 0.35,
		-- A painted tub TubStuds thick closes an arch that breaks the deck by more than TubMinStuds: low bodies showed the tire tops as dark blocks on the deck.
		TubStuds = 0.45,
		TubMinStuds = 0.1,
		EdgeRadiusShare = 0.32,
		BumperDepthStuds = 0.7,
		BumperHeightShare = 0.18,
		-- At 0.92 a bumper stood past the rounded nose.
		BumperWidthShare = 0.84,
		LightDepthStuds = 0.3,
		MirrorStuds = { 0.5, 0.7, 1.0 },
		MirrorStalkStuds = 0.18,
		MirrorReachStuds = 0.75,
		DoorSeamStuds = { 0.08, 0.06 },
		FenderStuds = { 0.45, 0.2, 0.8 },
		SillStuds = { 0.12, 0.45 },
		SideStripeShare = 0.1,
		DoorHandleStuds = { 0.14, 0.22, 0.8 },
		DoorGapStuds = 0.4,
		HubRingShare = 0.44,
		HubCapShare = 0.1,
		BezelShare = 1.35,
		VentStepShare = 0.07,
		VentWidthShare = 0.3,
		VentStuds = 0.14,
		LinerStuds = 0.12,
		-- A CSG cylinder's facet (measured about 18 degrees); each cylinder cut runs SmoothTurns times, turned a share of it, to multiply the facets.
		SmoothFacetDegrees = 18,
		SmoothTurns = 3,
		PillarStuds = 0.55,
		RoofThicknessStuds = 0.45,
		RoofOverhangStuds = 0.2,
		ExhaustDiameterStuds = 0.6,
		ExhaustLengthStuds = 0.9,
		SeatStuds = { 2.2, 1, 2.2 },
		-- Taller backs showed through the glass as squares.
		SeatBackStuds = { 2.2, 1.6, 0.5 },
		SeatSideShare = 0.24,
		SeatAlongShare = 0.08,
		SeatHeadroomStuds = 3.6,
		SeatMinLiftStuds = 0.4,
		StripeWidthStuds = 0.9,
		StripeGapStuds = 0.6,
		StripeLiftStuds = 0.04,
		-- A car with more than two seats puts a second row SeatRowStuds behind the first.
		SeatRowStuds = 2.6,
		-- Open tops: a cockpit cut up to CockpitDepthStuds into the body (never past CockpitMaxShare of it) over a dark floor; a low screen leans back ScreenRake studs per stud of height and reaches the body height.
		CockpitDepthStuds = 1.7,
		CockpitMaxShare = 0.7,
		ScreenRake = 0.7,
		ScreenThicknessStuds = 0.15,
		ScreenFrameStuds = 0.22,
		HoopStuds = 0.35,
		HoopBehindStuds = 0.5,
		FrameStuds = 0.3,
		FrameBraceShare = 0.8,
		RailStuds = 0.3,
		RailLiftStuds = 0.35,
		RailInsetStuds = 0.6,
		RackBars = 3,
		-- Width, height, length; the hood scoop sits ScoopAlongShare of the way down the hood; the mouth is a dark face MouthShare of the scoop.
		ScoopStuds = { 3.4, 0.55, 3.6 },
		ScoopAlongShare = 0.55,
		RoofScoopStuds = { 1.6, 0.6, 2.4 },
		ScoopMouthShare = 0.7,
		WideRearStuds = 0.55,
		SkirtStuds = { 0.25, 0.45 },
		SplitterStuds = { 0.92, 0.15, 0.8 },
		-- A fin stands FinStuds[2] over the deck at its rear edge and is FinStuds[1] thick. At 1.4 the rear fender humps hid it from the side.
		FinStuds = { 0.25, 2.4 },
		WingInsetStuds = 0.4,
		WingThicknessStuds = 0.22,
		WingPostStuds = 0.25,
		WingPostShare = 0.3,
		GrilleOverBumperStuds = 0.3,
		-- Span is a share of the width; Lift the plank's height over the deck; a wing with no posts sits on the deck as a lip. A lip at Lift 0.15 did not show from the side.
		Wings = {
			small = { Span = 0.8, Chord = 1.0, Lift = 0.6, Posts = true, Endplate = { 0.1, 0.6 } },
			big = { Span = 0.92, Chord = 1.5, Lift = 1.4, Posts = true, Endplate = { 0.12, 1.1 } },
			tall = { Span = 0.96, Chord = 1.7, Lift = 2.2, Posts = true, Endplate = { 0.14, 1.3 } },
		},
		-- Panel: a painted box over the rear Panel share of a van's cabin, PanelProudStuds proud of the glass, with one window each side PanelWindow { height share, length share, middle at height share }. An all glass van read as a greenhouse.
		PanelProudStuds = 0.05,
		PanelWindow = { 0.4, 0.45, 0.62 },
		-- A bare glass slab on a flat side read as a placeholder box (loop pass 1, vans): a trim frame round the window, a sliding door seam
		-- AlongShare of the panel from its rear, and a beltline stripe in the accent color GapStuds under the frame.
		PanelFrameStuds = 0.15,
		PanelSeam = { Studs = 0.08, HeightShare = 0.85, LiftShare = 0.05, AlongShare = 0.62 },
		PanelBelt = { Studs = 0.25, GapStuds = 0.15 },
		-- Fairing: a hump behind each front seat FairingStuds { diameter, length, axis lift over the deck }; FoldedTop: a stowed hood FoldedTopStuds across behind the seats. At 1.4 on the deck the humps hid behind the rear fender from the side.
		FairingStuds = { 1.9, 3.6, 0.45 },
		-- Teardrop canopy: arched along the car down to EndShare of its height and across by SideDropStuds.
		Teardrop = { EndShare = 0.12, SideDropStuds = 1.6 },
		FoldedTopStuds = 1.1,
		-- Spare: a wheel on the tail Share of the wheel diameter, its middle LiftShare up the lower body. Board: a surfboard on the roof rack. FinTwinShare: a twin fin stands this share of the width out from the middle.
		Spare = { Share = 0.8, DepthStuds = 0.8, RimShare = 0.55, LiftShare = 0.85 },
		Board = { LengthStuds = 10, WidthStuds = 2.4, ThickStuds = 0.3 },
		FinTwinShare = 0.3,
		-- A splitter centered on the nose edge stood out ahead of the rounded nose with a gap above it, like an open jaw; it now leads the nose by SplitterLeadStuds. A spine fin rises SpineShare of the roof height behind the cabin and falls to the tail.
		SplitterLeadStuds = 0.25,
		SpineShare = 1,
		-- Hot rod: the engine stands proud of the hood; the front wheels are FrontWheelShare of the rear.
		Engine = { BlockShare = { 0.42, 0.62 }, BlockStuds = 1.1, HeadStuds = 0.45, HeadShare = 0.3, CleanerStuds = { 1.5, 0.45 }, Headers = 3, HeaderStuds = 0.28 },
		FrontWheelShare = 0.72,
		-- Fire engine: a box body behind the crew cab, roll doors above a pale band, a ladder on the roof, a hose reel each side, chevrons at the back.
		-- With the box level with the cab and pale doors it read as a bus: the box stands RiseStuds over the cab.
		-- Body color doors and a thin four rung ladder read as a van (W36 interior critic): each roll door is now a metal shutter with Slats lines and a Handle bar, welded with them into one union, and the ladder's rails and rungs are one union, which keeps the engine inside Budgets.CarPartsMax.
		Box = { GapStuds = 0.3, DropStuds = 0.6, RiseStuds = 1.6, ProudStuds = 0.05, Doors = 3, DoorGapStuds = 0.35, DoorProudStuds = 0.08, BandShare = 0.12, BandStuds = 0.6, MarginStuds = 0.4, DoorColor = "Rim", Slats = 5, SlatStuds = 0.09, SlatColor = "Hub", HandleStuds = { 0.22, 0.18 }, HandleShare = 0.6, HandleColor = "Trim" },
		Ladder = { RailStuds = 0.5, Rungs = 9, RungStuds = 0.26, WidthShare = 0.42, LiftStuds = 0.8, EndInsetStuds = 0.6, OverhangStuds = 1.6, FootStuds = 0.5 },
		-- HoseReels: a side reel read as a spare wheel on its side, so each side carries a pump panel in its place: a metal plate, round gauges over red valve wheels, and a pale hose folded across it; one union a side.
		Reel = { DiameterStuds = 2.4, WidthStuds = 0.7, HubShare = 0.4 },
		Pump = { LengthStuds = 3, PlateStuds = 0.12, PlateColor = "Rim", Gauges = 2, GaugeStuds = 0.8, GaugeRingStuds = 0.2, GaugeFace = "Tape", GaugeRing = "Trim", GaugeLiftShare = 0.78, Valves = 2, ValveStuds = 0.7, ValveDepthStuds = 0.18, ValveLiftShare = 0.22, ValveColor = "Taillight", HoseStuds = 0.42, HoseRows = 2, HoseGapStuds = 0.5, HoseLiftShare = 0.5, HoseColor = "Tape" },
		-- A ladder up the back, right of the chevrons: one union.
		RearLadder = { RailStuds = 0.22, Rungs = 5, RungStuds = 0.16, WidthStuds = 1.4, SideInsetStuds = 1, ProudStuds = 0.35, BottomStuds = 0.6 },
		Chevrons = { PerSide = 2, Studs = { 0.5, 2.2 }, HeightShare = 0.35 },
		BellStuds = 0.8,
		-- The roof light bar: a housing in the role color under Lenses Neon lenses that alternate the car's SirenColors (default Colors); each lens's Phase is 1 or 2.
		LightBar = { Studs = { 4.6, 0.25, 1.1 }, Lenses = 4, LensStuds = 0.42, GapStuds = 0.08, CabinShare = 0.8, Colors = { "Taillight", "SirenBlue" } },
		-- A roof sign stands on the roof's middle; sizes are width, height, depth. The paw's toes stand ToeDegrees from straight up, ToeReach pads from its middle.
		Signs = {
			taxi = { Studs = { 3.2, 0.9, 1.3 }, BandShare = 0.3 },
			parcel = { Studs = { 2.6, 1.7, 2.6 }, TapeStuds = 0.35 },
			paw = { PadStuds = 1.3, ToeStuds = 0.6, ToeReach = 0.95, ToeDegrees = { -54, -18, 18, 54 }, PadDropShare = 0.15, ProudStuds = 0.06, PlateStuds = { 0.2, 2.6, 2.8 }, PostStuds = { 0.4, 0.5 } },
			flag = { MastStuds = { 0.14, 3.6 }, FlagStuds = { 0.08, 1.2, 1.8 }, InsetStuds = 1.0 },
			roundel = { DiameterStuds = 2.4, RingShare = 0.78, ProudStuds = 0.06, LowShare = 0.85 },
		},
	},
	Bodies = {
		-- Bubble: the glass is a box cut by two cylinders, arched along the car down to EndShare of its height and across it by SideDropStuds, under a painted cap CapStuds proud and CapDepthStuds deep. A flat roof on pillars read as a cage; bare glass read as a fish tank, so painted hoops PillarGrowStuds proud cross it at PillarShares of the cabin length.
		-- Fenders: painted half rings FenderStuds[1] thick over each arch, FenderStuds[2] proud of the side and FenderStuds[3] deep; Sill: a dark strip along the foot between the arches. Without them the side read as a flat slab.
		-- Bubble also rounds the body: EdgeShare of the body height at each end (a capsule), corners PlanCornerStuds round seen from above, shoulders ShoulderStuds round, sides bowed SideBulgeStuds, tail lamps at TailShare of it with RearVents louvres above. Square ends and shoulders read as a sedan.
		micro = { Size = { 13.5, 9, 7.4, 3.6 }, Wheelbase = 0.62, Belt = 0.55, Hood = 0.14, Cabin = 0.72, RoofShare = 0.62, CabinInset = 1.1, Windshield = 0.32, RearGlass = 0.22, DoorLines = true, Fenders = true, Sill = false, Bubble = { EdgeShare = 0.46, ShoulderStuds = 0.9, SideBulgeStuds = 0.3, TailShare = 0.74, RearVents = 3, PlanCornerStuds = 3, EndShare = 0.18, SideDropStuds = 2.4, CapStuds = 0.12, CapDepthStuds = 1.8, PillarShares = { 0.2, 0.52, 0.84 }, PillarGrowStuds = 0.12 } },
		kart = { Size = { 12, 9, 5, 3.2 }, Wheelbase = 0.62, Belt = 0.45, Hood = 0.25, Cabin = 0.45, RoofShare = 0, CabinInset = 1, Windshield = 0.2, RearGlass = 0.2, OpenTop = true, RollHoop = true },
		compact = { Size = { 18, 10, 8, 3.8 }, Wheelbase = 0.62, Belt = 0.5, Hood = 0.24, Cabin = 0.58, RoofShare = 0.6, CabinInset = 0.5, Windshield = 0.3, RearGlass = 0.22 },
		minitruck = { Size = { 18, 10, 9, 3.8 }, Wheelbase = 0.64, Belt = 0.48, Hood = 0.06, Cabin = 0.36, RoofShare = 0.8, CabinInset = 0.4, Windshield = 0.2, RearGlass = 0.04, Bed = true },
		buggy = { Size = { 17, 11, 7, 4.6 }, Wheelbase = 0.64, Belt = 0.42, Hood = 0.26, Cabin = 0.44, RoofShare = 0, CabinInset = 1, Windshield = 0.2, RearGlass = 0.2, OpenTop = true, RollHoop = true, Frame = true },
		van = { Size = { 22, 11, 12, 4 }, Wheelbase = 0.66, Belt = 0.45, Hood = 0.08, Cabin = 0.9, RoofShare = 0.92, CabinInset = 0.3, Windshield = 0.2, RearGlass = 0.04, DoorLines = true, Panel = 0.55 },
		hatch = { Size = { 19, 10.5, 8, 4 }, Wheelbase = 0.63, Belt = 0.5, Hood = 0.26, Cabin = 0.6, RoofShare = 0.55, CabinInset = 0.5, Windshield = 0.3, RearGlass = 0.3 },
		sedan = { Size = { 22, 11, 8, 4 }, Wheelbase = 0.62, Belt = 0.52, Hood = 0.28, Cabin = 0.44, RoofShare = 0.58, CabinInset = 0.5, Windshield = 0.3, RearGlass = 0.26 },
		wagon = { Size = { 23, 11, 8.5, 4 }, Wheelbase = 0.62, Belt = 0.5, Hood = 0.26, Cabin = 0.64, RoofShare = 0.82, CabinInset = 0.5, Windshield = 0.28, RearGlass = 0.06, RoofRails = true },
		pickup = { Size = { 24, 11.5, 9.5, 4.6 }, Wheelbase = 0.64, Belt = 0.52, Hood = 0.28, Cabin = 0.3, RoofShare = 0.72, CabinInset = 0.45, Windshield = 0.28, RearGlass = 0.06, Bed = true, BedRails = true },
		suv = { Size = { 22, 12, 10.5, 4.8 }, Wheelbase = 0.62, Belt = 0.5, Hood = 0.24, Cabin = 0.62, RoofShare = 0.82, CabinInset = 0.45, Windshield = 0.24, RearGlass = 0.06, RoofRack = true },
		coupe = { Size = { 21, 11, 7, 4.2 }, Wheelbase = 0.62, Belt = 0.55, Hood = 0.4, Cabin = 0.36, RoofShare = 0.5, CabinInset = 0.6, Windshield = 0.38, RearGlass = 0.36 },
		muscle = { Size = { 23, 12, 7, 4.6 }, Wheelbase = 0.62, Belt = 0.56, Hood = 0.42, Cabin = 0.32, RoofShare = 0.55, CabinInset = 0.6, Windshield = 0.34, RearGlass = 0.3, Scoop = true, WideRear = true },
		roadster = { Size = { 19, 11, 5.5, 4.2 }, Wheelbase = 0.62, Belt = 0.62, Hood = 0.4, Cabin = 0.3, RoofShare = 0, CabinInset = 0.6, Windshield = 0.18, RearGlass = 0.2, OpenTop = true, LowScreen = true, Fairing = true },
		sport = { Size = { 21, 12, 6.5, 4.4 }, Wheelbase = 0.62, Belt = 0.56, Hood = 0.36, Cabin = 0.36, RoofShare = 0.46, CabinInset = 0.7, Windshield = 0.42, RearGlass = 0.36, Wedge = true, Wing = "small" },
		tuner = { Size = { 20, 11.5, 6.5, 4.2 }, Wheelbase = 0.63, Belt = 0.55, Hood = 0.32, Cabin = 0.42, RoofShare = 0.5, CabinInset = 0.6, Windshield = 0.36, RearGlass = 0.32, Wing = "big", Skirts = true },
		-- Super, track and hyper stand a stud taller than 05-ART section 10's table: at its heights the cabin top met the arch tops and the cars read as empty tubs.
		super = { Size = { 22, 13, 6.8, 4.6 }, Wheelbase = 0.6, Belt = 0.55, Hood = 0.3, Cabin = 0.38, RoofShare = 0.42, CabinInset = 0.9, Windshield = 0.46, RearGlass = 0.4, Wedge = true, Intakes = true },
		-- Track: a roof scoop stands in for the roll cage, which a cabin of nearly opaque glass hides.
		track = { Size = { 21, 13, 6.2, 4.6 }, Wheelbase = 0.6, Belt = 0.55, Hood = 0.3, Cabin = 0.36, RoofShare = 0.42, CabinInset = 0.9, Windshield = 0.44, RearGlass = 0.4, Wedge = true, Splitter = true, Wing = "tall", RoofScoop = true },
		-- Teardrop: the cabin is one glass dome (Common.Teardrop) with no roof or pillars. TailBar: one lamp across the tail.
		hyper = { Size = { 23, 13.5, 6.4, 4.8 }, Wheelbase = 0.6, Belt = 0.52, Hood = 0.28, Cabin = 0.44, RoofShare = 0.3, CabinInset = 1, Windshield = 0.5, RearGlass = 0.5, Wedge = true, Teardrop = true, TailBar = true, Intakes = true },
		hotrod = { Size = { 19, 11, 6.5, 5 }, Wheelbase = 0.64, Belt = 0.5, Hood = 0.38, Cabin = 0.32, RoofShare = 0.7, CabinInset = 0.6, Windshield = 0.16, RearGlass = 0.1, ExposedEngine = true, BigRear = true },
		convertible = { Size = { 22, 11.5, 6, 4.2 }, Wheelbase = 0.62, Belt = 0.62, Hood = 0.36, Cabin = 0.42, RoofShare = 0, CabinInset = 0.6, Windshield = 0.2, RearGlass = 0.2, OpenTop = true, LowScreen = true, FoldedTop = true },
		-- LightBar: the roof light bar whose lenses flash with the horn.
		engine = { Size = { 26, 12, 11.5, 4.8 }, Wheelbase = 0.6, Belt = 0.46, Hood = 0.05, Cabin = 0.3, RoofShare = 0.9, CabinInset = 0.3, Windshield = 0.2, RearGlass = 0.03, BoxBody = true, RoofLadder = true, LightBar = true, HoseReels = true },
	},
	Shapes = {
		Grille = { "wide", "round", "split", "slot", "mesh", "smile" },
		Lights = { "round", "square", "slit", "twin" },
		Bumper = { "Trim", "Accent" },
		Stripe = { "none", "racing", "side", "hood" },
	},
	Cars = {
		-- Tail, TailScale, Bumper, Bezel and RearBumperShare are optional: Tail sets the taillight shape (default the headlight shape), TailScale its size (default 0.8), Bumper the group bumpers paint with (default Trim), Bezel puts an Accent ring round round lamps, RearBumperShare thins the rear bumper. Round lamps and dark bumpers at both ends made the Bean's front and rear twins.
		-- Also optional: Body overrides the body row key by key (false turns a feature off), so cars of one body differ from the side; TwoTone paints the roof and pillars in Accent; Sign names a role car's roof sign; SirenColors the light bar's two lens colors; RoleHubs puts the role color on the hubs and Hubs = "Accent" the accent.
		bean = { Grille = "smile", Lights = "round", Tail = "round", TailScale = 1, Bezel = true, RearBumperShare = 0.7, Bumper = "Accent", Stripe = "side", Paint = "Mint", Accent = "#F0E4C8" },
		scoot = { Grille = "round", Lights = "round", Tail = "round", Bezel = true, Stripe = "hood", Paint = "Lemon", Accent = "#1B2238" },
		biscuit = { Grille = "wide", Lights = "round", Bumper = "Accent", Stripe = "none", TwoTone = true, Paint = "Sand", Accent = "#7A4F2E", Body = { Size = { 16.5, 10, 8.2, 3.8 }, Cabin = 0.62 } },
		puddle_jumper = { Grille = "split", Lights = "square", Stripe = "side", Paint = "Cherry", Accent = "#F4F6F9", Body = { Fenders = true } },
		dune_bug = { Grille = "mesh", Lights = "round", Tail = "square", Stripe = "hood", Paint = "Tangerine", Accent = "#1B2238", Body = { Fenders = true, ExposedEngine = true, BigRear = true } },
		-- Loop pass 1 contact sheet: the van sides read as bare slabs, so the vans take door seams; balloon fenders came off the pickup and two SUVs;
		-- seven fast cars shared one flat deck, so each of them took a top of its own (open, hoop, hatch, bubble, taller roof).
		mailbox = { Grille = "wide", Lights = "round", Stripe = "side", Paint = "Royal Blue", Accent = "#F4F6F9", Body = { Size = { 16, 10.5, 11, 3.8 }, Hood = 0.2, Windshield = 0.3, Panel = 0.5, DoorLines = true } },
		tidepool = { Grille = "slot", Lights = "square", Stripe = "side", Paint = "Lilac", Accent = "#F0E4C8", Body = { Sill = true } },
		coastline = { Grille = "wide", Lights = "square", Stripe = "none", Paint = "Sky", Accent = "#D9DEE6", Body = { DoorLines = true, Sill = true } },
		longboard = { Grille = "wide", Lights = "round", Stripe = "side", Paint = "Forest", Accent = "#A0703F", Body = { DoorLines = true } },
		sandpiper = { Grille = "wide", Lights = "square", Stripe = "side", Paint = "Tangerine", Accent = "#FFF1D6" },
		boardwalker = { Grille = "wide", Lights = "square", Stripe = "side", Paint = "Sunset Coral", Accent = "#39D5E6", Body = { Board = true } },
		wahoo = { Grille = "round", Lights = "round", Bezel = true, Stripe = "side", Paint = "Bubblegum", Accent = "#F0E4C8", Body = { Size = { 20, 11, 7.4, 4.2 }, Cabin = 0.4, Fenders = true } },
		harbor_hauler = { Grille = "mesh", Lights = "twin", Stripe = "none", Paint = "Olive", Accent = "#F0E4C8", Body = { Size = { 25, 12, 10, 4.5 }, Cabin = 0.38, BedRack = true } },
		ridgeback = { Grille = "split", Lights = "round", Stripe = "none", Paint = "Royal Blue", Accent = "#E3C48C", Body = { Size = { 21, 12, 11.5, 4.4 }, Windshield = 0.12, RoofShare = 0.9, RoofRack = false, RoofRails = true, Sill = true, Spare = true } },
		gull_gt = { Grille = "slot", Lights = "twin", Stripe = "racing", Paint = "Sky", Accent = "#F4F6F9", Body = { Cabin = 0.5, RoofShare = 0.22, Windshield = 0.36, RearGlass = 0.9 } },
		breaker = { Grille = "wide", Lights = "round", Stripe = "racing", Paint = "Cherry", Accent = "#F4F6F9" },
		skiff = { Grille = "slot", Lights = "round", Bezel = true, Stripe = "side", Bumper = "Accent", Paint = "Bay Teal", Accent = "#F0E4C8", Body = { Size = { 19, 11, 6.2, 4.2 }, Fenders = true } },
		cutter = { Grille = "mesh", Lights = "slit", Stripe = "none", TwoTone = true, Paint = "Cherry", Accent = "#F0E4C8", Body = { Size = { 24, 11.2, 7.2, 4.2 }, Wheelbase = 0.68, Hood = 0.34, Cabin = 0.42, RearGlass = 0.08, Skirts = true } },
		cargo_king = { Grille = "mesh", Lights = "square", Stripe = "side", Paint = "Peach", Accent = "#2F5BEA", Body = { Size = { 24.5, 11.5, 11, 4.4 }, Hood = 0.22, RoofRack = true, Panel = 0.5, DoorLines = true } },
		switchback_xr = { Grille = "mesh", Lights = "twin", Stripe = "hood", Paint = "Lime", Accent = "#4A4C55", Body = { Size = { 22, 12.5, 11, 5.2 }, Wheelbase = 0.66, Belt = 0.6, Hood = 0.32, Cabin = 0.56, RoofShare = 0.9, Windshield = 0.14, Sill = true } },
		undertow = { Grille = "mesh", Lights = "square", Stripe = "side", Paint = "Forest", Accent = "#F0E4C8", Body = { Wing = "small", Cabin = 0.42, RoofShare = 0.25, RearGlass = 0.9 } },
		riptide = { Grille = "slot", Lights = "slit", Stripe = "racing", Paint = "Aqua", Accent = "#1B2238", Body = { Size = { 21, 12, 7.0, 4.4 }, Cabin = 0.5, RoofShare = 0.3, Windshield = 0.4, RearGlass = 0.9 } },
		glowline = { Grille = "mesh", Lights = "slit", Stripe = "side", Paint = "Lilac", Accent = "#39D5E6", Body = { Size = { 20, 11.5, 7.6, 4.2 }, Cabin = 0.52, RoofShare = 0.62, Windshield = 0.3, RearGlass = 0.14 } },
		glider = { Grille = "slot", Lights = "twin", Stripe = "side", TwoTone = true, Paint = "Ice", Accent = "#2F5BEA", Body = { Size = { 23, 12, 6, 4.4 }, Hood = 0.44, Wing = false, OpenTop = true, LowScreen = true, Fairing = true, RoofShare = 0 } },
		rampart = { Grille = "split", Lights = "slit", Stripe = "none", TwoTone = true, Paint = "Forest", Accent = "#E3C48C", Body = { Size = { 23, 12.5, 10.5, 5.8 }, RoofRack = false, Sill = true, Wing = "small" } },
		halo_gt = { Grille = "slot", Lights = "slit", Stripe = "none", Paint = "Rose Gold", Accent = "#F0E4C8", Body = { Size = { 23.5, 13, 7.2, 4.6 }, Belt = 0.68, Hood = 0.4, Cabin = 0.34, RoofShare = 0.3, Teardrop = true, Skirts = true, Wing = "small" } },
		thunderclap = { Grille = "wide", Lights = "twin", Stripe = "side", Paint = "Royal Blue", Accent = "#F4F6F9", Body = { Size = { 24, 12.5, 7, 4.8 }, Hood = 0.46 } },
		nightjar = { Grille = "mesh", Lights = "slit", Stripe = "racing", Paint = "Midnight", Accent = "#5BB8FF", Body = { Wing = "small", RoofScoop = true } },
		vortex = { Grille = "mesh", Lights = "slit", Stripe = "racing", Hubs = "Accent", Paint = "Lime", Accent = "#1B2238", Body = { Size = { 21, 13, 6.6, 4.6 }, Hood = 0.3, Cabin = 0.38, Teardrop = true, Wing = "big", Intakes = false } },
		arrowhead = { Grille = "mesh", Lights = "slit", Stripe = "racing", Paint = "Tangerine", Accent = "#1B2238", Body = { OpenTop = true, RollHoop = true, LowScreen = true, RoofShare = 0, RoofScoop = false, Fin = true } },
		apex_one = { Grille = "mesh", Lights = "slit", Stripe = "none", Hubs = "Accent", Paint = "Cherry", Accent = "#F4F6F9", Body = { Size = { 25.5, 13.5, 6.4, 4.8 }, Wheelbase = 0.56, Hood = 0.16, Cabin = 0.38, Wing = false, RoofScoop = true, Skirts = true, Intakes = false } },
		starfall = { Grille = "slot", Lights = "slit", Stripe = "racing", Paint = "Ice", Accent = "#24317A", Body = { Size = { 25, 13.5, 6.4, 4.8 }, Hood = 0.24, Fin = "twin", Intakes = false } },
		zenith = { Grille = "mesh", Lights = "twin", Stripe = "racing", Paint = "Cloud", Accent = "#E8B43A", Body = { Size = { 24, 13.5, 6.2, 4.8 }, Hood = 0.14, Cabin = 0.36, Splitter = true, Wing = "small", Intakes = false } },
		skybreaker = { Grille = "split", Lights = "slit", Stripe = "racing", Paint = "Royal Blue", Accent = "#F4F6F9", Body = { Size = { 21.5, 13.5, 6.8, 4.8 }, Hood = 0.36, Cabin = 0.4, Wing = "tall" } },
		supernova = { Grille = "mesh", Lights = "twin", Stripe = "none", Paint = "Sunset Coral", Accent = "#1B2238", Body = { Size = { 25.5, 13.5, 6.4, 4.8 }, Hood = 0.22, Cabin = 0.36, Teardrop = false, Fin = true, Splitter = true } },
		bay_legend = { Grille = "split", Lights = "slit", Stripe = "racing", Paint = "Plum", Accent = "#FFD23F", Body = { Size = { 24.5, 13.5, 6.4, 4.8 }, Fin = "spine", Wing = false, Splitter = true, Intakes = false } },
		patrol_cruiser = { Grille = "wide", Lights = "square", Stripe = "none", TwoTone = true, Paint = "Sky", Accent = "#F4F6F9", Body = { LightBar = true, DoorLines = true } },
		rascal_rod = { Grille = "round", Lights = "round", Bezel = true, Stripe = "none", Sign = "flag", Paint = "Lilac", Accent = "#FFD23F" },
		zipdrop_van = { Grille = "slot", Lights = "square", Stripe = "side", Sign = "parcel", Paint = "Tangerine", Accent = "#4A4C55", Body = { Size = { 24, 11.5, 14, 4.4 }, Hood = 0.2, Windshield = 0.12, Panel = 0.82, DoorLines = true } },
		baycab = { Grille = "wide", Lights = "round", Stripe = "side", Sign = "taxi", Paint = "Lemon", Accent = "#4A4C55" },
		rescue_rover = { Grille = "round", Lights = "round", Stripe = "side", Sign = "paw", Paint = "Mint", Accent = "#F4F6F9", Body = { RoofRack = false } },
		circuit_racer = { Grille = "mesh", Lights = "slit", Stripe = "racing", Sign = "roundel", Paint = "Cherry", Accent = "#F4F6F9", Body = { Wing = "big" } },
		fire_engine = { Grille = "wide", Lights = "square", Stripe = "none", SirenColors = { "Taillight", "Headlight" }, Paint = "Cherry", Accent = "#F0E4C8", Body = { Size = { 30, 12, 10, 4.8 } } },
		goldline = { Grille = "slot", Lights = "slit", Stripe = "side", Paint = "Rose Gold", Accent = "#7A4F2E", Body = { Size = { 22.5, 12, 7.2, 4.4 }, Hood = 0.38, Cabin = 0.42, RoofShare = 0.45, Wing = false, Fin = true, Fenders = true } },
		prism = { Grille = "slot", Lights = "twin", Stripe = "racing", TwoTone = true, Paint = "Peach", Accent = "#39D5E6", Body = { Cabin = 0.52, RoofShare = 0.2, Windshield = 0.5, RearGlass = 0.95, Fin = "twin", Splitter = true, Intakes = false } },
		umbra = { Grille = "mesh", Lights = "slit", Stripe = "none", Hubs = "Accent", Paint = "Graphite", Accent = "#E63946", Body = { Wing = "tall", Fin = true } },
		halcyon = { Grille = "split", Lights = "slit", Stripe = "racing", Paint = "Bubblegum", Accent = "#F4F6F9", Body = { Size = { 22, 13.5, 6.4, 4.8 }, Hood = 0.22, Wing = false, Fin = true, Splitter = true, Skirts = true } },
		keymaster = { Grille = "wide", Lights = "twin", Stripe = "racing", Hubs = "Accent", Paint = "Plum", Accent = "#FFD23F", Body = { Size = { 24.5, 12, 6.6, 4.4 }, Hood = 0.46, Cabin = 0.34, RoofShare = 0.3, RearGlass = 0.7, Wing = false } },
		festival_cruiser = { Grille = "wide", Lights = "round", Bezel = true, Bumper = "Accent", Stripe = "side", Paint = "Sunset Coral", Accent = "#F0E4C8", Body = { Size = { 24, 11.5, 6.2, 4.2 }, Fin = "twin" } },
	},
	-- At Reflectance 0.12 gloss looked like matte and at 0.38 the sky washed every paint to pastel, chrome as SmoothPlastic lightened 0.45 read as cream paint, lightened 0.7 as beige and 0.88 as flat grey (a darker base lets the sky show), a hue gradient across a few parts read as one paler color, and neon showed nothing on a car without stripes. Metal at full reflectance stayed paint green; SmoothPlastic at full reflectance over a darkened base mirrors the sky. Matte only darkened read as gloss, so it also loses saturation.
	-- Pearl tones the ToneParts; Chrome and Neon restyle the Accent group (bumpers on cars whose Bumper is Accent, and stripes).
	Finishes = {
		gloss = { Material = "SmoothPlastic", Reflectance = 0.2 },
		matte = { Material = "Plastic", Reflectance = 0, Darken = 0.18, Desaturate = 0.45 },
		metallic = { Material = "Metal", Reflectance = 0.3, Darken = 0.12 },
		pearl = { Material = "SmoothPlastic", Reflectance = 0.35, Lighten = 0.2, ShiftHue = 0.32, ShiftValue = 0.14, ToneParts = { "Roof", "PillarA", "PillarB", "PillarC", "Mirror" } },
		chrome = { Material = "SmoothPlastic", Reflectance = 1, Darken = 0.75, ChromeAccent = true },
		neon = { Material = "SmoothPlastic", Reflectance = 0.05, Darken = 0.78, NeonAccent = true },
	},
	-- Rims from VehicleCosmetics.Rims. Spokes are light bars over a dark rim face, since light spokes on the light stock disc did not show.
	-- Widths and radii are shares of the wheel diameter; Bars run across the whole face, so 4 bars draw 8 spokes.
	RimStyles = {
		stock = {},
		five_spoke = { Face = "#3E4556", Spokes = 5, Width = 0.09 },
		mesh = { Face = "#3E4556", Bars = 4, Width = 0.035 },
		turbine = { Face = "#3E4556", Spokes = 6, Width = 0.07, OffsetShare = 0.6, TiltDegrees = 28 },
		deep_dish = { Reflectance = 0.5, HubRing = "#3E4556" },
		star = { Face = "#3E4556", Spokes = 5, Width = 0.15 },
		aero = { FacePaint = true },
		gold = { Face = "#3E4556", Spokes = 5, Width = 0.09, Color = "#E2B33C", Material = "Metal", Reflectance = 0.3, HubColor = "#E2B33C" },
	},
	-- Spokes lie on the rim face under the hub. The hub ring hides behind spoked styles: the face between it and the rim edge was too thin to show a spoke.
	RimBuild = { SpokeThickStuds = 0.04, SpokeLiftStuds = 0.045, FolderName = "RimStyle", HubRingName = "HubRing" },
	-- Underglow from VehicleCosmetics.Underglow: a light under the body and a Neon strip along each sill.
	Underglow = {
		Colors = { teal = "#1FB5AC", coral = "#FF6B5B", violet = "#9B6BFF", lime = "#B6F03B", white = "#F4F6F9", gold = "#FFC83D" },
		Rainbow = "rainbow",
		RainbowSeconds = 4,
		RainbowSaturation = 0.7,
		RainbowTag = "RainbowGlow",
		LightRange = 14,
		LightBrightness = 3,
		StripStuds = { 0.2, 0.12 },
		StripLengthShare = 0.8,
		StripWidthShare = 0.9,
		StripDropStuds = 0.1,
		-- A see-through pool on the ground under the car: a light alone does not show by day or in a viewport.
		Pool = { Transparency = 0.55, Studs = 0.06, LengthShare = 0.95, WidthShare = 1.15, LiftStuds = 0.08 },
		FolderName = "UnderglowStrips",
		LightName = "UnderglowLight",
	},
	-- The client reads these to pick the horn sound and the nitro trail.
	TuneAttributes = { Horn = "Horn", Trail = "Trail" },
	-- The server marks a spawned car with these so every client shows its nitro and plays its horn; the driver's own client draws its own.
	CarSignals = { Tag = "Vehicle", Boosting = "Boosting", HornAt = "HornAt", RainbowSteps = 6 },
	-- The tune slots of a car in the Tune screen's order. Each names its VehicleCosmetics list and the owned list in Cosmetics; Paint colors are free.
	TuneOrder = { "Paint", "Finish", "Rims", "Underglow", "Horn", "Trail" },
	TuneSlots = {
		Finish = { Rows = "PaintFinishes", Owned = "PaintFinishes" },
		Rims = { Rows = "Rims", Owned = "Rims" },
		Underglow = { Rows = "Underglow", Owned = "Underglow" },
		Horn = { Rows = "Horns", Owned = "Horns" },
		Trail = { Rows = "NitroTrails", Owned = "Trails" },
	},
	-- Nitro trails from VehicleCosmetics.NitroTrails. The stock flame of VehiclePhysics.Visual always fires: a Fire trail recolors it,
	-- any other trail adds its bits on top of it. Rotation spins a flat bit so petals and confetti tumble.
	-- Bits ride with the car: it is moved by CFrame, so bits left in the world get no speed and pass under the chase camera at once.
	-- Bit speeds stay at 20 or more so locked bits spread into a tail instead of piling into one glow at the exhaust.
	Trails = {
		flame = {},
		-- A ring, lit: the soft smoke puff read as grey dust behind the car.
		bubbles = { Texture = "Ring", Colors = { "#5BB8FF", "#B79CFF" }, SizeStuds = { 1.2, 1.8 }, LifeSeconds = { 0.4, 0.55 }, Speed = { 20, 26 }, SpreadDeg = 16, Emission = 0.9, Transparency = { 0, 0.35 }, Rate = 60 },
		sparks = { Texture = "Sparkles", Colors = { "#FFD23F", "#FF9A2E" }, SizeStuds = { 1.4, 0.2 }, LifeSeconds = { 0.3, 0.5 }, Speed = { 30, 44 }, SpreadDeg = 18, Emission = 1, Rate = 90 },
		stars = { Texture = "Sparkles", Colors = { "#FFF2A8", "#FFD23F" }, SizeStuds = { 1.6, 0.6 }, LifeSeconds = { 0.45, 0.6 }, Speed = { 26, 34 }, SpreadDeg = 22, Emission = 0.6, Rotation = 180, Transparency = { 0, 0.3 }, Rate = 70 },
		petals = { Texture = "Smoke", Colors = { "#FF8FC7", "#FFC6A8" }, SizeStuds = { 1, 0.6 }, LifeSeconds = { 0.5, 0.75 }, Speed = { 22, 30 }, SpreadDeg = 30, Emission = 0.15, Rotation = 240, Transparency = { 0, 0.4 }, Rate = 60 },
		neon = { Texture = "Fire", Colors = { "#39D5E6", "#9B6BFF" }, CoreColor = "#F4F6F9" },
		-- A narrow ribbon that is gone before the lens, lit so no bit turns dark in the car's shadow.
		confetti = { Texture = "Sparkles", Colors = { "#FF6B5B", "#FFD23F", "#1FB5AC", "#B79CFF" }, SizeStuds = { 1.1, 0.9 }, LifeSeconds = { 0.35, 0.5 }, Speed = { 24, 32 }, SpreadDeg = 14, Emission = 0.6, Rotation = 300, Transparency = { 0, 0.3 }, Rate = 70 },
		rainbow = { Texture = "Fire", Rainbow = true },
	},
	TrailTextures = {
		Fire = "rbxasset://textures/particles/fire_main.dds",
		Smoke = "rbxasset://textures/particles/smoke_main.dds",
		Sparkles = "rbxasset://textures/particles/sparkles_main.dds",
		Ring = "rbxasset://textures/particles/explosion01_shockwave_main.dds",
	},
}
