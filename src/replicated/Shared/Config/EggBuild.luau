--!nonstrict
-- Constants for the code built eggs. Each value lives here once; read it from this module, never retype it.
-- Nonstrict on purpose: kinds differ in shape, so strict inference would flag valid data.
-- Egg frame: ground at y 0 (the nest's EggPoint), the shell sunk SinkStuds into the straw. A point on the shell is a yaw (0 toward +z, 90 toward +x) and a pitch (up from level).
-- Each look's Body, Speckle and Cracks name a district palette color; BodyHex, SpeckleHex and CrackHex are fixed colors. SpeckleCount and SpeckleScale change the shared speckle set for one look.
-- Bands are rings of balls round the shell at a pitch, Count to a ring, turned by YawOffset. A Belt is a flat ring round the middle, OverhangStuds proud of the shell, tipped by TiltDeg.
-- Crown pieces are ellipsoids placed from the top of the shell. Lumps are balls of the shell's material, in LumpHex or the shell's color, at a yaw and pitch, sunk LumpSinkShare of their size, so each kind has its own outline.
-- Belts lists several belts; a belt with Fit is sized to the shell's width at its LiftStuds, so it can sit away from the middle. A Crown piece with Block is a box, not an ellipsoid.
-- DistrictLooks[district][kind] replaces those keys of Looks[kind] for that district's egg; false clears a key.
-- A Skin is a faint Neon shell just outside the body: it keeps a warm body warm on its shaded side, where the cool world ambient would turn it olive.
-- A light sits inside the shell and lights what is around the egg; with LiftStuds it sits that far above the top and lights the egg itself.
return {
	Folder = "Eggs",
	Districts = { "green", "boardwalk", "harbor", "downtown", "hills", "neon", "skyport", "ember", "cloud" },
	Kinds = { "Day", "Night", "Golden", "Meteor" },

	-- Nest eggs are the slice's payoff and read small from the path; carried and incubator eggs keep their old size through their scales.
	Shell = { Width = 2.4, Height = 3.6, SinkStuds = 0.25 },
	-- At 0.42 the egg in the arms was a speck beside the same egg in its nest, so the grab had no payoff (G6.1 grab round 1).
	-- At UpStuds 0.45 the egg rode at head height over the hair, clear of the hands (grab round 4).
	-- At 0.68 it covered the arms and torso and read as pasted on, not held (grab round 5).
	-- At UpStuds -0.8 the sprout on top sat across the mouth like a moustache, and at -1.15 still on the chin (grab round 6).
	Carry = { Scale = 0.58, Joint = "UpperTorso", ForwardStuds = 1.7, UpStuds = -1.5, StackStuds = 1.85, LeanDeg = 8, Pose = { ShoulderDeg = 40, InwardDeg = 28, ElbowDeg = 46 } },
	Incubator = {
		-- At the carry size the egg was lost in the dome from the yard.
		Scale = 0.62,
		DropStuds = 0.4,
		WobbleDeg = { 2, 16 },
		WobbleHz = { 0.8, 3 },
		ReadyHopStuds = 0.3,
		ReadyHopHz = 1.4,
		-- Sparks over the dome when a delivered egg lands in it: the return home showed nothing arriving (G6.1 five minutes round 6).
		ArriveFreshSeconds = 2,
		Ring = { SizePx = 52, PadPx = 6, LiftStuds = 3.6, MaxDistanceStuds = 70, Color = "Teal", ReadyColor = "Mint", Fill = "Paper", Track = "Sand" },
	},
	Shine = { Yaw = 200, Pitch = 38, Size = { 0.42, 0.66, 0.08 }, Transparency = 0.3, Role = "Paper" },
	Speckles = { Count = 11, YawStep = 137.5, PitchMin = -4, PitchMax = 64, Size = { 0.46, 0.4, 0.1 }, Shrink = 0.45, SinkStuds = 0.02 },

	Looks = {
		Day = {
			-- A sunflower egg: a peach shell, a collar of petals round an orange heart with the sprout rising from it.
			-- Any shell with spots read as a famous game's green spotted egg, grass green read as a pickle on the lawn, apricot shaded to potato brown, and a two tone cap read as a hat.
			-- At #FFC79A and #FFBE8C the shell read cream by day and grey white at night: a saturated peach.
			BodyHex = "#FFA872",
			Skin = { ColorHex = "#FFB07C", Transparency = 0.84, GrowStuds = 0.04 },
			Material = "SmoothPlastic",
			Reflectance = 0,
			-- The shine oval read as a pale stain on a cream shell.
			Shine = false,
			-- Small pastel dots in two rings, mint above and pink below: a plain shell read as a stage prop.
			Bands = {
				{ Pitch = 35, Count = 6, Studs = 0.24, ColorHex = "#8EE3C0" },
				{ Pitch = 8, Count = 6, Studs = 0.24, ColorHex = "#FFB3C8", YawOffset = 30 },
			},
			-- Six wide yellow petals, a larger heart, a taller sprout. Petals 1.5 long read as a propeller, an inner tier of cream petals showed grey undersides, dots 0.34 wide read as gumdrops, leaves at mid shell as arms, petals tilted 25 degrees up as mustard (the eye sees their shaded undersides): they droop 10 degrees, sunlit side up.
			Crown = {
				{ At = { 0, 0.1, 0.8 }, Size = { 0.6, 0.1, 1.2 }, Turn = { 10, 0, 0 }, ColorHex = "#FFDC2E", Ring = 6 },
				{ At = { 0, 0.3, 0 }, Size = { 0.55, 0.55, 0.55 }, ColorHex = "#FFAA1E" },
				{ At = { 0, 0.45, 0 }, Size = { 0.2, 0.9, 0.2 }, ColorHex = "#3E8E4F" },
				{ At = { -0.36, 0.85, 0 }, Size = { 0.75, 0.22, 0.42 }, Turn = { 0, 0, 28 }, ColorHex = "#A6E35A" },
				{ At = { 0.36, 0.85, 0 }, Size = { 0.75, 0.22, 0.42 }, Turn = { 0, 0, -28 }, ColorHex = "#A6E35A" },
				{ At = { 0, -3.23, 1 }, Size = { 1, 0.12, 1.6 }, Turn = { -15, 0, 0 }, ColorHex = "#4CAF50", Ring = 2, Yaw = 90 },
			},
			-- Unlit, the cream shell went grey at night.
			Light = { Range = 6, Brightness = 1.2, ColorHex = "#FFE6B4", LiftStuds = 1.2 },
		},
		Night = {
			-- At #3A3F9E and #3A3FB8 the shell sank into the night sky.
			BodyHex = "#4650D2",
			SpeckleHex = "#CFF3FF",
			-- A ring round the middle read as a planet, not the night: a crescent moon stands on top, eleven glowing pieces round a circle of radius 0.72 centered 0.85 up, each piece's outer edge on that circle so the outline is one clean arc, thickest at its back, opening up and to the right by 20 degrees.
			-- Nine pieces centered on one radius over 270 degrees read as a lumpy C.
			Crown = {
				{ At = { 0.118, 1.52, 0 }, Size = { 0.08, 0.42, 0.3 }, Turn = { 0, 0, 80 }, ColorHex = "#F4E9B8", Glow = true },
				{ At = { -0.149, 1.447, 0 }, Size = { 0.21, 0.52, 0.3 }, Turn = { 0, 0, 104 }, ColorHex = "#F4E9B8", Glow = true },
				{ At = { -0.348, 1.295, 0 }, Size = { 0.31, 0.6, 0.3 }, Turn = { 0, 0, 128 }, ColorHex = "#F4E9B8", Glow = true },
				{ At = { -0.468, 1.099, 0 }, Size = { 0.38, 0.66, 0.3 }, Turn = { 0, 0, 152 }, ColorHex = "#F4E9B8", Glow = true },
				{ At = { -0.504, 0.885, 0 }, Size = { 0.43, 0.69, 0.3 }, Turn = { 0, 0, 176 }, ColorHex = "#F4E9B8", Glow = true },
				{ At = { -0.47, 0.679, 0 }, Size = { 0.44, 0.7, 0.3 }, Turn = { 0, 0, 200 }, ColorHex = "#F4E9B8", Glow = true },
				{ At = { -0.363, 0.499, 0 }, Size = { 0.43, 0.69, 0.3 }, Turn = { 0, 0, 224 }, ColorHex = "#F4E9B8", Glow = true },
				{ At = { -0.199, 0.359, 0 }, Size = { 0.38, 0.66, 0.3 }, Turn = { 0, 0, 248 }, ColorHex = "#F4E9B8", Glow = true },
				{ At = { 0.02, 0.285, 0 }, Size = { 0.31, 0.6, 0.3 }, Turn = { 0, 0, 272 }, ColorHex = "#F4E9B8", Glow = true },
				{ At = { 0.27, 0.297, 0 }, Size = { 0.21, 0.52, 0.3 }, Turn = { 0, 0, 296 }, ColorHex = "#F4E9B8", Glow = true },
				{ At = { 0.521, 0.413, 0 }, Size = { 0.08, 0.42, 0.3 }, Turn = { 0, 0, 320 }, ColorHex = "#F4E9B8", Glow = true },
			},
			SpeckleGlow = true,
			-- Round dots read as polka dots: each star is two thin crossed ellipsoids.
			Star = { Long = 0.55, Thin = 0.12, TurnDeg = 0 },
			SpeckleCount = 10,
			SpeckleScale = 0.8,
			Material = "SmoothPlastic",
			Reflectance = 0,
			-- The shine oval read as a pale stain.
			Shine = false,
			Light = { Range = 10, Brightness = 1.4, ColorHex = "#8CAAFF" },
			Sparkle = { Rate = 1.5, Lifetime = { 1.6, 2.4 }, Speed = { 0.2, 0.5 }, Size = { 0.35, 0 } },
		},
		Golden = {
			-- #F7C548, #F5B923 and #E8A21A plastic read as a lemon: warm gold foil under a glowing pale gold cap, and a softer light.
			BodyHex = "#E6A532",
			-- Under a cap alone every kind shared one outline: five stout gold points with glowing ball tips fan 35 degrees out round the top like a crown. Two short points read as bunny ears, stacked balls as grapes, tall thin points at 22 degrees as birthday candles.
			Crown = {
				{ At = { 0, -0.3, 0 }, Size = { 1.3, 0.85, 1.3 }, ColorHex = "#FFE27A", Glow = true },
				{ At = { 0, 0.2, 0.45 }, Size = { 0.32, 0.7, 0.32 }, Turn = { 35, 0, 0 }, ColorHex = "#F2B53A", Ring = 5 },
				{ At = { 0, 0.5, 0.66 }, Size = { 0.36, 0.36, 0.36 }, ColorHex = "#FFF0A0", Glow = true, Ring = 5 },
			},
			Material = "Foil",
			-- Without reflectance the foil went flat mustard at night.
			Reflectance = 0.25,
			Skin = { ColorHex = "#F0A020", Transparency = 0.84, GrowStuds = 0.04 },
			-- At the middle the nest's straw covered the belt: it sits 0.4 above, and its studs at the pitch whose ray meets the shell at that height (atan(0.4 / 1.17), 18.9 degrees).
			Belt = { Studs = 0.5, OverhangStuds = 0.04, ColorHex = "#BE8214", LiftStuds = 0.4 },
			Bands = {
				{ Pitch = 18.9, Count = 12, Studs = 0.24, ColorHex = "#FFC864", Glow = true },
			},
			Light = { Range = 10, Brightness = 1.3, LiftStuds = 1.1, ColorHex = "#FFD45A" },
			Sparkle = { Rate = 6, Lifetime = { 0.8, 1.4 }, Speed = { 0.6, 1.4 }, Size = { 0.3, 0 } },
			-- Wider, brighter shafts outshone the egg up close; at widths 1 to 2 and 70 studs tall they washed out every egg beside a Golden one (loop pass 1).
			-- At 40 studs, 0.9 wide and fully lit the shafts still greyed the eggs behind them (attempt 1): inside the egg's width and softer; at 22 studs they still hazed the back rows (attempt 3): two and a half egg heights.
			Shaft = { Count = 3, HeightStuds = 9, LeanDeg = 10, Width = { 0.3, 0.7 }, Transparency = { 0.75, 0.9, 1 }, LightEmission = 0.6, ColorHex = "#FFC21A", SpinSeconds = 6 },
		},
		Meteor = {
			-- Basalt read as a real rock among toy eggs, warm charcoal as chocolate, plum brown as black at night, #74485E as mud, and #7E3A8E as plain purple by day and the Night egg's blue at night: a true magenta under slate rock lumps.
			BodyHex = "#A8327E",
			LumpHex = "#6A7A96",
			-- A comet tail of four shrinking glowing balls swept back from the top, yellow to red. Three long pieces read as a banana or a lit fuse.
			Crown = {
				{ At = { -0.1, 0.25, 0 }, Size = { 0.6, 0.6, 0.6 }, ColorHex = "#FFE070", Glow = true },
				{ At = { -0.42, 0.62, 0 }, Size = { 0.48, 0.48, 0.48 }, ColorHex = "#FFA040", Glow = true },
				{ At = { -0.7, 0.96, 0 }, Size = { 0.36, 0.36, 0.36 }, ColorHex = "#FF6A3A", Glow = true },
				{ At = { -0.92, 1.25, 0 }, Size = { 0.26, 0.26, 0.26 }, ColorHex = "#E84A3A", Glow = true },
			},
			Material = "SmoothPlastic",
			Reflectance = 0,
			Cracks = "Accent",
			-- The accent yellow read as flat lightning bolts, and Neon lifts #FF8A2E to yellow: a deep ember orange.
			CrackHex = "#FF5A1A",
			-- Lumps in three sizes round the upper shell, so the outline reads as rock. One size read as balls stuck on.
			Lumps = {
				{ Yaw = 20, Pitch = 15, Studs = 1.05 },
				{ Yaw = 75, Pitch = 45, Studs = 0.55 },
				{ Yaw = 140, Pitch = 25, Studs = 0.8 },
				{ Yaw = 200, Pitch = 50, Studs = 0.55 },
				{ Yaw = 250, Pitch = 10, Studs = 1.05 },
				{ Yaw = 310, Pitch = 35, Studs = 0.8 },
			},
			-- Inside the shell the light lit only the floor and the egg went black at night.
			Light = { Range = 9, Brightness = 1.6, ColorHex = "#FF9A50", LiftStuds = 1 },
			Sparkle = { Rate = 5, Lifetime = { 1, 1.8 }, Speed = { 0.4, 0.9 }, Size = { 0.22, 0 } },
			Smoke = { Rate = 30, Lifetime = { 1.2, 2 }, Speed = { 1, 2 }, Size = { 1.2, 2.6 }, ColorHex = "#5A5E68", Transparency = 0.3 },
		},
	},

	-- A district's Golden, Moonlit and Meteor eggs wear its Day egg's topper in place of the kind's own crown: with one crown per kind the 39 eggs read as about fifteen (loop pass 1 egg sheet, 5).
	-- The shell, belt, bands, lumps, cracks and effects still say the kind. Dim scales the topper's brightness; ColorHex would paint it one color. Pieces lower than ScaleAboveStuds under the top (leaves at the nest) keep their place and color.
	Toppers = {
		ScaleAboveStuds = -1,
		-- With the topper alone the Golden and Meteor eggs were one egg in every district (attempt 1, 6): the Golden belt takes the Day shell's color,
		-- and the Meteor shell is the Day shell darkened toward night slate.
		-- With only the belt the nine Golden eggs still read as one (attempt 2): the foil leans toward the Day shell's color and wears the Day egg's first ring of dots in gold.
		Golden = { Scale = 1, BeltFromDay = true, Tint = { Share = 0.3 }, DayBand = { ColorHex = "#FFD45A", Glow = false } },
		-- A Neon topper bloomed into a white blob; one cream lost the skyline, the tree and the flame: the topper keeps its colors, dimmed for the night.
		Night = { Scale = 1, Dim = 0.7 },
		-- Cracks in the Moonlit star colors read as chalk marks: they stay ember orange, the Meteor's own sign. A district's own Meteor BodyHex wins over Shell.
		-- Slate lumps read as pastel dots and every Meteor had its cracks in one place (attempt 2): lumps a darker shade of the shell, and the cracks and lumps turned TurnStep degrees more in each district.
		Meteor = { Scale = 1, Shell = { MixHex = "#2A2638", Share = 0.5 }, LumpShare = 0.35, TurnStep = 40 },
	},

	-- Every Moonlit egg's shell, stars and light take the district's night tone.
	DistrictLooks = {
		green = {
			-- The peach Day shell darkened read as chocolate: a deep park green.
			Meteor = { BodyHex = "#2F6B47" },
		},
		boardwalk = {
			-- A sea glass shell with a sandy belt low down, a ring of foam dots and a coral starfish lying on top.
			Day = {
				BodyHex = "#33C4C9",
				Skin = false,
				Light = { Range = 6, Brightness = 1, ColorHex = "#D8FFF8", LiftStuds = 1.2 },
				Bands = {
					{ Pitch = 44, Count = 7, Studs = 0.26, ColorHex = "#F4FFFC" },
					{ Pitch = 30, Count = 7, Studs = 0.2, ColorHex = "#F4FFFC", YawOffset = 25 },
				},
				Belts = {
					{ Studs = 0.42, OverhangStuds = 0.03, ColorHex = "#FFE6A8", LiftStuds = 0.5, Fit = true },
				},
				-- A coral starfish read as a pink blossom beside the green district's flower (loop pass 1 attempt 3): a striped beach umbrella.
				Crown = {
					{ At = { 0, 0.55, 0 }, Size = { 0.12, 1.3, 0.12 }, ColorHex = "#F4F1EA", Block = true },
					{ At = { 0, 1.2, 0 }, Size = { 1.8, 0.6, 1.8 }, ColorHex = "#FF6F91" },
					{ At = { 0, 1.24, 0.5 }, Size = { 0.42, 0.5, 0.95 }, Turn = { -24, 0, 0 }, ColorHex = "#F4F1EA", Ring = 4, Yaw = 45 },
					{ At = { 0, 1.55, 0 }, Size = { 0.2, 0.2, 0.2 }, ColorHex = "#FFD23F" },
				},
			},
			Night = {
				-- #1E8C9A sat too close to the teal Day shell (attempt 2): deep sea blue.
				BodyHex = "#1F4F8F",
				SpeckleHex = "#B4FFF2",
				Light = { Range = 10, Brightness = 1.4, ColorHex = "#7FF5E6" },
			},
		},
		harbor = {
			-- A lighthouse red shell with two white stripes and a life ring slipped over the top.
			-- Sailor blue #2F6FA8 sat beside the teal boardwalk egg on the sheet and the two districts were confused (attempt 2).
			Day = {
				BodyHex = "#D9534F",
				Skin = false,
				Light = { Range = 6, Brightness = 1, ColorHex = "#E6F0FF", LiftStuds = 1.2 },
				Bands = false,
				Belts = {
					{ Studs = 0.3, OverhangStuds = 0.03, ColorHex = "#E9EEF2", LiftStuds = 0.5, Fit = true },
					{ Studs = 0.26, OverhangStuds = 0.03, ColorHex = "#E9EEF2", LiftStuds = 1.0, Fit = true },
				},
				-- The life ring read as a cream cluster (loop pass 1 attempt 3): the striped shell is a lighthouse, so a lamp room stands on top.
				Crown = {
					{ At = { 0, 0.35, 0 }, Size = { 0.62, 0.8, 0.62 }, ColorHex = "#F4F1EA" },
					{ At = { 0, 0.85, 0 }, Size = { 0.5, 0.5, 0.5 }, ColorHex = "#FFE27A", Glow = true },
					{ At = { 0, 1.15, 0 }, Size = { 0.78, 0.36, 0.78 }, ColorHex = "#C8323A" },
					{ At = { 0, 1.38, 0 }, Size = { 0.16, 0.16, 0.16 }, ColorHex = "#2E3A5C" },
				},
			},
			Night = {
				BodyHex = "#2C5FA0",
				SpeckleHex = "#FFE9A8",
				Light = { Range = 10, Brightness = 1.4, ColorHex = "#FFD98A" },
			},
		},
		downtown = {
			-- A sky blue shell with a ring of white cloud puffs and three little towers on top, the tallest with a red light.
			Day = {
				BodyHex = "#3D8BFD",
				Skin = false,
				Light = { Range = 6, Brightness = 1, ColorHex = "#E6F0FF", LiftStuds = 1.6 },
				-- An even ring of puffs read as a pearl necklace: four clumps of three, and taller towers.
				Bands = {
					{ Pitch = 22, Count = 4, Studs = 0.62, ColorHex = "#F2F5FA" },
					{ Pitch = 20, Count = 4, Studs = 0.44, ColorHex = "#F2F5FA", YawOffset = 17 },
					{ Pitch = 30, Count = 4, Studs = 0.42, ColorHex = "#F2F5FA", YawOffset = 8 },
				},
				Crown = {
					{ At = { -0.36, 0.2, 0.05 }, Size = { 0.42, 0.95, 0.42 }, ColorHex = "#F2F5FA", Block = true },
					{ At = { 0.05, 0.45, -0.05 }, Size = { 0.48, 1.45, 0.48 }, ColorHex = "#FF5A5F", Block = true },
					{ At = { 0.42, 0.08, 0.08 }, Size = { 0.38, 0.7, 0.38 }, ColorHex = "#FFD23F", Block = true },
					{ At = { 0.05, 1.25, -0.05 }, Size = { 0.2, 0.2, 0.2 }, ColorHex = "#FF3B3B", Glow = true },
				},
			},
			Night = {
				BodyHex = "#6A3FC8",
				SpeckleHex = "#FFE08A",
				Light = { Range = 10, Brightness = 1.4, ColorHex = "#FFC870" },
			},
		},
		hills = {
			-- A forest green shell with two rings of cream dots and a little pine tree on top.
			Day = {
				BodyHex = "#2E9E6B",
				Skin = false,
				Light = { Range = 6, Brightness = 1, ColorHex = "#E8FFE0", LiftStuds = 1.6 },
				Bands = {
					{ Pitch = 34, Count = 6, Studs = 0.24, ColorHex = "#F4E3C1" },
					{ Pitch = 10, Count = 6, Studs = 0.24, ColorHex = "#F4E3C1", YawOffset = 30 },
				},
				Crown = {
					{ At = { 0, 0.1, 0 }, Size = { 0.24, 0.5, 0.24 }, ColorHex = "#7A4E30", Block = true },
					{ At = { 0, 0.45, 0 }, Size = { 1.0, 0.5, 1.0 }, ColorHex = "#4FA84A" },
					{ At = { 0, 0.8, 0 }, Size = { 0.75, 0.45, 0.75 }, ColorHex = "#62BD55" },
					{ At = { 0, 1.12, 0 }, Size = { 0.48, 0.42, 0.48 }, ColorHex = "#7FD36B" },
				},
			},
			Night = {
				-- #1F6E5A read olive and teal #1F7F94 did not read as night (loop pass 1 attempts 1 and 3): a deep forest blue.
				BodyHex = "#1E3A66",
				SpeckleHex = "#E8FFD8",
				Light = { Range = 10, Brightness = 1.4, ColorHex = "#B8FFC8" },
			},
		},
		neon = {
			-- A violet shell ringed with glowing cyan and pink dots under an arcade joystick.
			Day = {
				BodyHex = "#7A3CFF",
				Skin = false,
				Light = { Range = 6, Brightness = 1.1, ColorHex = "#D8C8FF", LiftStuds = 1.6 },
				Bands = {
					{ Pitch = 18, Count = 8, Studs = 0.22, ColorHex = "#00E5FF", Glow = true },
					{ Pitch = 40, Count = 8, Studs = 0.2, ColorHex = "#FF4FD8", Glow = true, YawOffset = 22 },
				},
				Crown = {
					{ At = { 0, 0.0, 0 }, Size = { 0.9, 0.3, 0.9 }, ColorHex = "#2A2440", Block = true },
					{ At = { 0, 0.45, 0 }, Size = { 0.16, 0.8, 0.16 }, ColorHex = "#3A3550" },
					{ At = { 0, 0.9, 0 }, Size = { 0.52, 0.52, 0.52 }, ColorHex = "#FF3B5C" },
					{ At = { 0.24, 0.18, -0.24 }, Size = { 0.24, 0.1, 0.24 }, ColorHex = "#00E5FF", Glow = true },
				},
			},
			Night = {
				-- #4B1FA8 sat too close to the violet Day shell (loop pass 1 attempt 3): a deep night violet.
				BodyHex = "#26145E",
				SpeckleHex = "#7DF9FF",
				Light = { Range = 10, Brightness = 1.4, ColorHex = "#B07CFF" },
			},
		},
		skyport = {
			-- An airliner: a sky blue shell with a row of slate windows, an orange stripe and a tail fin on top.
			-- White #EEF2F7 washed out on the cream sheet floor and the topper read as nothing (attempt 1).
			Day = {
				BodyHex = "#6FB2F2",
				Skin = false,
				Light = { Range = 6, Brightness = 1, ColorHex = "#FFF2E0", LiftStuds = 1.4 },
				Bands = {
					{ Pitch = 30, Count = 8, Studs = 0.24, ColorHex = "#3B4B63" },
				},
				Belts = {
					{ Studs = 0.3, OverhangStuds = 0.03, ColorHex = "#FF7A1A", LiftStuds = 0.5, Fit = true },
				},
				-- A tail fin alone read as nothing (loop pass 1 attempt 3): a whole little airliner parked on top.
				Crown = {
					{ At = { 0, 0.4, 0 }, Size = { 0.48, 0.48, 2.0 }, ColorHex = "#F4F6F9" },
					{ At = { 0, 0.38, -0.05 }, Size = { 2.3, 0.1, 0.5 }, ColorHex = "#FF7A1A", Block = true },
					{ At = { 0, 0.72, 0.78 }, Size = { 0.08, 0.55, 0.42 }, Turn = { -20, 0, 0 }, ColorHex = "#FF7A1A", Block = true },
					{ At = { 0, 0.45, 0.85 }, Size = { 0.95, 0.08, 0.3 }, ColorHex = "#FF7A1A", Block = true },
					{ At = { 0, 0.5, -0.78 }, Size = { 0.3, 0.16, 0.12 }, ColorHex = "#3B4B63", Block = true },
				},
			},
			Night = {
				-- #4A5A78 read khaki under the warm sheet light.
				BodyHex = "#3D64B8",
				SpeckleHex = "#FFD8A8",
				Light = { Range = 10, Brightness = 1.4, ColorHex = "#FFC48A" },
			},
		},
		ember = {
			-- A lava orange shell with glowing ember dots and a flame on top. Warm basalt #5A4A55 read as chocolate, and slate #3E4458 as a night or Meteor egg, not the common one (loop pass 1 attempt 3).
			Day = {
				BodyHex = "#E85A2C",
				Skin = false,
				Light = { Range = 7, Brightness = 1.3, ColorHex = "#FFB070", LiftStuds = 1.2 },
				Bands = {
					{ Pitch = 26, Count = 7, Studs = 0.22, ColorHex = "#FF6A2B", Glow = true },
					{ Pitch = 6, Count = 7, Studs = 0.2, ColorHex = "#FFD23F", Glow = true, YawOffset = 25 },
				},
				-- A volcano of round pieces read as a bun, and as stacked tiers as a swirl. One tall glowing piece read as a corn kernel: a flame tapering from a red base to a yellow tip, with two red flicks.
				Crown = {
					{ At = { 0, 0.22, 0 }, Size = { 0.62, 0.48, 0.62 }, ColorHex = "#FF4A14", Glow = true },
					{ At = { 0.02, 0.48, 0 }, Size = { 0.54, 0.74, 0.54 }, ColorHex = "#FF6E1A", Glow = true },
					{ At = { 0.06, 0.84, 0 }, Size = { 0.3, 0.62, 0.3 }, Turn = { 0, 0, -12 }, ColorHex = "#FFB43A", Glow = true },
					{ At = { 0.34, 0.42, 0 }, Size = { 0.2, 0.46, 0.2 }, Turn = { 0, 0, -32 }, ColorHex = "#FF4A1A", Glow = true },
					{ At = { -0.32, 0.38, 0.04 }, Size = { 0.18, 0.4, 0.18 }, Turn = { 0, 0, 34 }, ColorHex = "#FF4A1A", Glow = true },
				},
			},
			Night = {
				-- #3A3352 read brown, and wine #7A2A55 was brighter than the slate Day egg (attempt 2): a deep plum.
				BodyHex = "#4A2048",
				SpeckleHex = "#FFB070",
				Light = { Range = 10, Brightness = 1.5, ColorHex = "#FF8A4A" },
			},
		},
		cloud = {
			-- A periwinkle shell resting in a ring of cloud puffs, a glowing gold star standing on top.
			Day = {
				-- #AFC6FF and #86A6FF read as a pale fogged lavender (attempts 1 and 3).
				BodyHex = "#5C8CF5",
				Skin = false,
				Light = { Range = 6, Brightness = 1.1, ColorHex = "#FFF4D0", LiftStuds = 1.6 },
				-- Two rings of even puffs read as pearls: three overlapping rings low on the shell make one cloud collar.
				Bands = {
					{ Pitch = -6, Count = 6, Studs = 0.8, ColorHex = "#FDFBF6" },
					{ Pitch = 4, Count = 6, Studs = 0.66, ColorHex = "#FDFBF6", YawOffset = 30 },
					{ Pitch = -14, Count = 6, Studs = 0.6, ColorHex = "#F2F4FB", YawOffset = 15 },
				},
				-- Five points turned in the face plane so the star stands up and reads from the side. On a stem, with wide points, it read as a flower: thin points, the lower two resting on the shell.
				Crown = {
					{ At = { 0, 0.5, 0 }, Size = { 0.3, 0.3, 0.18 }, ColorHex = "#FFD86B", Glow = true },
					{ At = { 0, 0.82, 0 }, Size = { 0.15, 0.5, 0.12 }, ColorHex = "#FFD86B", Glow = true },
					{ At = { 0.304, 0.599, 0 }, Size = { 0.15, 0.5, 0.12 }, Turn = { 0, 0, -72 }, ColorHex = "#FFD86B", Glow = true },
					{ At = { 0.188, 0.241, 0 }, Size = { 0.15, 0.5, 0.12 }, Turn = { 0, 0, -144 }, ColorHex = "#FFD86B", Glow = true },
					{ At = { -0.188, 0.241, 0 }, Size = { 0.15, 0.5, 0.12 }, Turn = { 0, 0, 144 }, ColorHex = "#FFD86B", Glow = true },
					{ At = { -0.304, 0.599, 0 }, Size = { 0.15, 0.5, 0.12 }, Turn = { 0, 0, 72 }, ColorHex = "#FFD86B", Glow = true },
				},
			},
			Night = {
				-- #7C8FD8 read a washed lavender, and #6E7CF0 sat too close to the Day shell (attempt 2): a deep indigo.
				BodyHex = "#3E46A8",
				SpeckleHex = "#FFF2B8",
				Light = { Range = 10, Brightness = 1.4, ColorHex = "#FFE9A0" },
			},
		},
	},

	-- The eggs that come from no district (the Royal Egg, and the token eggs at City Hall's desk): each is a whole look of its own, in fixed colors.
	-- Crown pieces with Ring copy round the top, so a piece placed at z faces outward on every copy.
	Premium = {
		royal_egg = {
			-- A violet shell under a gold crown with a velvet cushion, and a gold belt set with ruby gems.
			BodyHex = "#7A4FD8",
			Material = "SmoothPlastic",
			Reflectance = 0.05,
			Shine = false,
			Belt = { Studs = 0.42, OverhangStuds = 0.04, ColorHex = "#E8B53A" },
			Bands = {
				{ Pitch = 0, Count = 6, Studs = 0.3, ColorHex = "#FF4F7E", Glow = true },
			},
			Crown = {
				{ At = { 0, -0.1, 0 }, Size = { 0.95, 0.5, 0.95 }, ColorHex = "#C0305A" },
				{ At = { 0, -0.2, 0.53 }, Size = { 0.64, 0.24, 0.1 }, ColorHex = "#F2C14E", Block = true, Ring = 6 },
				{ At = { 0, 0.08, 0.53 }, Size = { 0.34, 0.34, 0.1 }, Turn = { 0, 0, 45 }, ColorHex = "#F2C14E", Block = true, Ring = 6 },
				{ At = { 0, 0.2, 0 }, Size = { 0.3, 0.3, 0.3 }, ColorHex = "#FF4F7E", Glow = true },
			},
			Light = { Range = 8, Brightness = 1.2, ColorHex = "#D2B4FF", LiftStuds = 1 },
			Sparkle = { Rate = 3, Lifetime = { 1, 1.8 }, Speed = { 0.3, 0.8 }, Size = { 0.28, 0 } },
		},
		festival_egg = {
			-- A party pink shell with sprinkles in four colors, a yellow belt and a bow on top.
			BodyHex = "#FF7AA8",
			Material = "SmoothPlastic",
			Reflectance = 0,
			Shine = false,
			Belt = { Studs = 0.36, OverhangStuds = 0.04, ColorHex = "#FFD23F" },
			Bands = {
				{ Pitch = 52, Count = 4, Studs = 0.26, ColorHex = "#4DA8FF" },
				{ Pitch = 30, Count = 5, Studs = 0.26, ColorHex = "#FFD23F", YawOffset = 36 },
				{ Pitch = 12, Count = 5, Studs = 0.26, ColorHex = "#5FD6C0", YawOffset = 10 },
				{ Pitch = -20, Count = 5, Studs = 0.26, ColorHex = "#9A5CFF", YawOffset = 50 },
			},
			Crown = {
				{ At = { -0.4, 0.1, 0 }, Size = { 0.75, 0.46, 0.32 }, Turn = { 0, 0, -25 }, ColorHex = "#FFD23F" },
				{ At = { 0.4, 0.1, 0 }, Size = { 0.75, 0.46, 0.32 }, Turn = { 0, 0, 25 }, ColorHex = "#FFD23F" },
				{ At = { 0, 0.05, 0 }, Size = { 0.32, 0.32, 0.32 }, ColorHex = "#F0B020" },
			},
			Light = { Range = 8, Brightness = 1.1, ColorHex = "#FFD6E6", LiftStuds = 1 },
			Sparkle = { Rate = 4, Lifetime = { 0.8, 1.4 }, Speed = { 0.4, 1 }, Size = { 0.26, 0 } },
		},
		guardian_egg = {
			-- A steel blue shell under a gold helm cap and red crest, a riveted gold belt and a shield on front and back.
			-- Metal darkens its color: #5E7FA8 read navy.
			BodyHex = "#8EAAD0",
			Material = "Metal",
			Reflectance = 0.15,
			Shine = false,
			Belt = { Studs = 0.4, OverhangStuds = 0.04, ColorHex = "#D9A441" },
			Bands = {
				{ Pitch = 0, Count = 8, Studs = 0.2, ColorHex = "#E6EBF2" },
			},
			Crown = {
				{ At = { 0, -0.2, 0 }, Size = { 1.1, 0.35, 1.1 }, ColorHex = "#D9A441" },
				-- Two crest pieces side by side in height read as a heart from the front: one tall crest, its tail lower behind it.
				{ At = { 0, 0.35, 0 }, Size = { 0.28, 0.95, 1.1 }, ColorHex = "#E5484D" },
				{ At = { 0, 0.1, -0.6 }, Size = { 0.22, 0.45, 0.7 }, Turn = { -40, 0, 0 }, ColorHex = "#E5484D" },
				{ At = { 0, -1.15, 1.13 }, Size = { 0.85, 1, 0.16 }, Turn = { -12, 0, 0 }, ColorHex = "#D9A441", Ring = 2 },
				{ At = { 0, -1.15, 1.18 }, Size = { 0.6, 0.75, 0.16 }, Turn = { -12, 0, 0 }, ColorHex = "#E5484D", Ring = 2 },
			},
			Light = { Range = 8, Brightness = 1.2, ColorHex = "#BFD8FF", LiftStuds = 1 },
			Sparkle = { Rate = 2, Lifetime = { 1, 1.8 }, Speed = { 0.3, 0.7 }, Size = { 0.24, 0 } },
		},
	},

	-- Glowing cracks walk the shell in short straight steps from a start point, turning by Zig each step (sign alternating) around a Heading (0 up the shell, 90 toward rising yaw), and thin out by CrackTaper along the way.
	Cracks = {
		{ Yaw = 180, Pitch = 66, Heading = 170, Steps = 5, Zig = 28 },
		{ Yaw = 300, Pitch = 66, Heading = 190, Steps = 5, Zig = 30 },
		{ Yaw = 60, Pitch = 66, Heading = 165, Steps = 5, Zig = 28 },
		{ Yaw = 200, Pitch = 18, Heading = 120, Steps = 2, Zig = 30 },
		{ Yaw = 330, Pitch = 12, Heading = 225, Steps = 2, Zig = 30 },
		{ Yaw = 95, Pitch = 20, Heading = 140, Steps = 2, Zig = 30 },
	},
	-- At 0.42 a body colored lump stood only a tenth of its size proud of the shell and did not show; at 0.22 it read as a ball stuck on. Slate lumps show by color, so they sink deeper.
	LumpSinkShare = 0.4,
	CrackStepDeg = 13,
	CrackTaper = 0.55,
	-- Cracks 0.34 wide read as flat bolts.
	-- At 0.24 the cracks were barely seen on the darker district shells (loop pass 1 attempt 2).
	CrackStuds = { 0.3, 0.1 },
	CrackSinkStuds = 0.01,

	Texture = "rbxasset://textures/particles/sparkles_main.dds",
	SmokeTexture = "rbxasset://textures/particles/smoke_main.dds",
	ParticleLightEmission = 0.6,
	VfxHeightShare = 0.5,
}
