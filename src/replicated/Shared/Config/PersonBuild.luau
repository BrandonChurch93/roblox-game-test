--!nonstrict
-- Constants for the code built people: residents now, pedestrians and Sneaks later. Each value lives here once; read it from this module, never retype it.
-- Nonstrict on purpose: pieces differ in shape, so strict inference would flag valid data.
-- Person frame: ground at y 0, front toward -z. Pieces, joints and mirroring follow GuardianBuild: a Mirror piece is
-- defined on the L side at -x and built again at +x on the R joint. Colors name a key of the look's Colors, then of
-- Colors here, then of the theme. A piece with Prop is shown only while the renderer asks for that prop.
-- A look picks one Hair, one Hat or none, and any Extras.
return {
	Folder = "People",
	Joints = {
		Hips = { Pivot = { 0, 2.1, 0 } },
		Torso = { Pivot = { 0, 2.35, 0 }, Parent = "Hips" },
		Head = { Pivot = { 0, 4.15, 0 }, Parent = "Torso" },
		Arm = { Pivot = { -1.3, 3.95, 0 }, Parent = "Torso", Mirror = true },
		Leg = { Pivot = { -0.5, 2.1, 0 }, Parent = "Hips", Mirror = true },
		Base = { Pivot = { 0, 0, 0 } },
	},
	Body = {
		{ Shape = "box", Joint = "Leg", Color = "Pants", At = { -0.5, 1.2, 0 }, Size = { 0.92, 1.75, 0.92 }, Mirror = true },
		{ Shape = "box", Joint = "Leg", Color = "Shoes", At = { -0.5, 0.21, -0.14 }, Size = { 0.98, 0.42, 1.25 }, Mirror = true },
		{ Shape = "box", Joint = "Hips", Color = "Pants", At = { 0, 2.15, 0 }, Size = { 1.95, 0.55, 1 } },
		{ Shape = "box", Joint = "Torso", Color = "Shirt", At = { 0, 3.25, 0 }, Size = { 2, 1.75, 1 } },
		{ Shape = "box", Joint = "Arm", Color = "Shirt", At = { -1.42, 3.55, 0 }, Size = { 0.8, 1, 0.8 }, Mirror = true },
		{ Shape = "box", Joint = "Arm", Color = "Sleeve", At = { -1.42, 2.6, 0 }, Size = { 0.72, 0.95, 0.72 }, Mirror = true },
		{ Shape = "ball", Joint = "Arm", Color = "Skin", At = { -1.42, 2.02, 0 }, Size = { 0.72 }, Mirror = true },
		{ Shape = "ell", Joint = "Head", Color = "Skin", At = { 0, 4.95, 0 }, Size = { 1.5, 1.6, 1.45 } },
		{ Shape = "ell", Joint = "Head", Color = "Eye", At = { -0.3, 5.05, -0.63 }, Size = { 0.23, 0.36, 0.12 }, Mirror = true },
		{ Shape = "ball", Joint = "Head", Color = "Shine", At = { -0.27, 5.13, -0.69 }, Size = { 0.08 }, Mirror = true },
		-- A plain bar read as a flat mouth; the lower half of a small oval under a skin cap reads as a smile.
		{ Shape = "ell", Joint = "Head", Color = "Mouth", At = { 0, 4.62, -0.64 }, Size = { 0.44, 0.22, 0.08 } },
		{ Shape = "ell", Joint = "Head", Color = "Skin", At = { 0, 4.68, -0.655 }, Size = { 0.5, 0.16, 0.08 } },
		{ Shape = "ell", Joint = "Head", Color = "Blush", At = { -0.46, 4.76, -0.55 }, Size = { 0.3, 0.17, 0.06 }, Transparency = 0.35, Mirror = true },
	},
	Hair = {
		short = {
			{ Shape = "ell", Joint = "Head", Color = "Hair", At = { 0, 5.45, 0.06 }, Size = { 1.62, 0.95, 1.58 } },
		},
		bob = {
			{ Shape = "ell", Joint = "Head", Color = "Hair", At = { 0, 5.45, 0.06 }, Size = { 1.62, 0.95, 1.58 } },
			{ Shape = "box", Joint = "Head", Color = "Hair", At = { 0, 4.95, 0.32 }, Size = { 1.64, 0.95, 1 } },
		},
		bun = {
			{ Shape = "ell", Joint = "Head", Color = "Hair", At = { 0, 5.45, 0.06 }, Size = { 1.62, 0.95, 1.58 } },
			{ Shape = "ball", Joint = "Head", Color = "Hair", At = { 0, 5.95, 0.42 }, Size = { 0.78 } },
		},
		long = {
			{ Shape = "ell", Joint = "Head", Color = "Hair", At = { 0, 5.45, 0.06 }, Size = { 1.62, 0.95, 1.58 } },
			{ Shape = "box", Joint = "Head", Color = "Hair", At = { 0, 4.7, 0.55 }, Size = { 1.56, 1.6, 0.5 } },
		},
		curly = {
			{ Shape = "ring", Joint = "Head", Color = "Hair", At = { 0, 5.5, 0.05 }, Radius = 0.62, Count = 8, Size = { 0.66, 0.62, 0.66 } },
			{ Shape = "ball", Joint = "Head", Color = "Hair", At = { 0, 5.72, 0.05 }, Size = { 1.1 } },
		},
		beard = {
			{ Shape = "ell", Joint = "Head", Color = "Hair", At = { 0, 4.5, -0.42 }, Size = { 1.2, 0.8, 0.7 } },
			{ Shape = "ell", Joint = "Head", Color = "Hair", At = { 0, 5.18, 0.42 }, Size = { 1.5, 0.6, 0.7 } },
		},
	},
	Hats = {
		cap = {
			{ Shape = "ell", Joint = "Head", Color = "Accent", At = { 0, 5.52, 0.04 }, Size = { 1.64, 0.82, 1.6 } },
			{ Shape = "box", Joint = "Head", Color = "Accent", At = { 0, 5.44, -0.86 }, Size = { 1.2, 0.12, 0.75 } },
		},
		sunhat = {
			{ Shape = "cyl", Joint = "Head", Color = "Hat", At = { 0, 5.62, 0 }, Size = { 0.14, 2.7, 2.7 }, Turn = { 0, 0, 90 } },
			{ Shape = "ell", Joint = "Head", Color = "Hat", At = { 0, 5.86, 0 }, Size = { 1.45, 0.75, 1.45 } },
			{ Shape = "cyl", Joint = "Head", Color = "Accent", At = { 0, 5.74, 0 }, Size = { 0.2, 1.5, 1.5 }, Turn = { 0, 0, 90 } },
		},
		flatcap = {
			{ Shape = "ell", Joint = "Head", Color = "Hat", At = { 0, 5.5, -0.1 }, Size = { 1.74, 0.62, 1.78 }, Turn = { -8, 0, 0 } },
			{ Shape = "box", Joint = "Head", Color = "Hat", At = { 0, 5.34, -0.86 }, Size = { 1.36, 0.1, 0.56 }, Turn = { -6, 0, 0 } },
		},
	},
	Extras = {
		apron = {
			{ Shape = "box", Joint = "Torso", Color = "Accent", At = { 0, 2.95, -0.53 }, Size = { 1.72, 1.95, 0.1 } },
			{ Shape = "box", Joint = "Torso", Color = "Accent", At = { 0, 3.9, -0.53 }, Size = { 0.9, 0.2, 0.1 } },
		},
		glasses = {
			{ Shape = "box", Joint = "Head", Color = "Frame", At = { -0.32, 5.05, -0.7 }, Size = { 0.46, 0.4, 0.06 }, Transparency = 0.55, Mirror = true },
			{ Shape = "box", Joint = "Head", Color = "Frame", At = { 0, 5.12, -0.71 }, Size = { 0.22, 0.08, 0.06 } },
		},
		scarf = {
			{ Shape = "box", Joint = "Torso", Color = "Accent", At = { 0, 4.12, 0 }, Size = { 1.78, 0.42, 1.18 } },
			{ Shape = "box", Joint = "Torso", Color = "Accent", At = { 0.45, 3.62, -0.59 }, Size = { 0.42, 0.85, 0.12 } },
		},
		vest = {
			{ Shape = "box", Joint = "Torso", Color = "Accent", At = { -0.66, 3.3, 0 }, Size = { 0.72, 1.6, 1.06 }, Mirror = true },
			{ Shape = "box", Joint = "Torso", Color = "Accent", At = { 0, 3.3, 0.3 }, Size = { 0.62, 1.6, 0.46 } },
		},
		overalls = {
			{ Shape = "box", Joint = "Torso", Color = "Accent", At = { 0, 2.85, -0.03 }, Size = { 2.04, 0.95, 1.06 } },
			{ Shape = "box", Joint = "Torso", Color = "Accent", At = { -0.55, 3.65, 0 }, Size = { 0.3, 0.95, 1.06 }, Mirror = true },
			{ Shape = "box", Joint = "Hips", Color = "Accent", At = { 0, 2.15, 0 }, Size = { 2, 0.6, 1.04 } },
		},
		belt = {
			{ Shape = "box", Joint = "Hips", Color = "Trim", At = { 0, 2.36, 0 }, Size = { 2.02, 0.24, 1.04 } },
			{ Shape = "box", Joint = "Hips", Color = "Accent", At = { 0, 2.36, -0.53 }, Size = { 0.34, 0.26, 0.06 } },
		},
		stripes = {
			{ Shape = "box", Joint = "Torso", Color = "Stripe", At = { 0, 2.75, 0 }, Size = { 2.04, 0.26, 1.04 } },
			{ Shape = "box", Joint = "Torso", Color = "Stripe", At = { 0, 3.25, 0 }, Size = { 2.04, 0.26, 1.04 } },
			{ Shape = "box", Joint = "Torso", Color = "Stripe", At = { 0, 3.75, 0 }, Size = { 2.04, 0.26, 1.04 } },
			{ Shape = "box", Joint = "Arm", Color = "Stripe", At = { -1.42, 3.45, 0 }, Size = { 0.84, 0.24, 0.84 }, Mirror = true },
		},
		-- The band hides the face's own eyes, so the mask carries big eyes of its own in front of it: they read as wide eyed.
		mask = {
			{ Shape = "cyl", Joint = "Head", Color = "Mask", At = { 0, 5.07, 0 }, Size = { 0.46, 1.62, 1.62 }, Turn = { 0, 0, 90 } },
			{ Shape = "ball", Joint = "Head", Color = "Mask", At = { 0, 5.07, 0.86 }, Size = { 0.3 } },
			{ Shape = "ell", Joint = "Head", Color = "MaskEye", At = { -0.31, 5.08, -0.8 }, Size = { 0.42, 0.44, 0.1 }, Mirror = true },
			{ Shape = "ell", Joint = "Head", Color = "Eye", At = { -0.29, 5.06, -0.85 }, Size = { 0.19, 0.25, 0.06 }, Mirror = true },
		},
	},
	Props = {
		can = {
			{ Shape = "cyl", Joint = "Arm", Side = "R", Color = "Can", At = { -1.42, 1.5, -0.25 }, Size = { 0.8, 0.85, 0.85 }, Turn = { 0, 0, 90 } },
			{ Shape = "rod", Joint = "Arm", Side = "R", Color = "Can", From = { -1.42, 1.4, -0.6 }, To = { -1.42, 1.9, -1.3 }, Size = { 0.18 } },
			{ Shape = "box", Joint = "Arm", Side = "R", Color = "CanDeep", At = { -1.42, 2.02, -0.2 }, Size = { 0.12, 0.42, 0.55 } },
		},
		chair = {
			{ Shape = "box", Joint = "Base", Color = "Wood", At = { 0, 1.5, 0.35 }, Size = { 2.1, 0.22, 1.9 } },
			{ Shape = "box", Joint = "Base", Color = "WoodDeep", At = { -0.9, 0.7, -0.4 }, Size = { 0.22, 1.4, 0.22 }, Mirror = true },
			{ Shape = "box", Joint = "Base", Color = "WoodDeep", At = { -0.9, 0.7, 1.1 }, Size = { 0.22, 1.4, 0.22 }, Mirror = true },
			{ Shape = "box", Joint = "Base", Color = "Wood", At = { 0, 2.65, 1.22 }, Size = { 2.1, 2.1, 0.2 } },
		},
	},
	Colors = {
		Eye = "#2A2633",
		Mouth = "#B5493F",
		Shine = "#FFF9EF",
		Blush = "#F08A7E",
		Frame = "#3A4158",
		Can = "#1FB5AC",
		CanDeep = "#12857E",
		Wood = "#B07A4E",
		WoodDeep = "#8A5A36",
		Hat = "#EAD7A6",
		Stripe = "#EDE3CF",
		Mask = "#2F3142",
		MaskEye = "#FFF9EF",
	},
	Looks = {
		nia = { Hair = "curly", Extras = {}, Colors = { Skin = "#8D5A3B", Hair = "#2B1D17", Shirt = "#F4C542", Sleeve = "#8D5A3B", Pants = "#3E6A9E", Shoes = "#E8E2D6", Accent = "#F07C6B", Trim = "#3A2A22" } },
		otis = { Hair = "beard", Extras = { "glasses", "vest" }, Colors = { Skin = "#C68A5E", Hair = "#B3ADA4", Shirt = "#E9E3D5", Sleeve = "#E9E3D5", Pants = "#B59B6E", Shoes = "#5A3D2B", Accent = "#5C8A4E", Trim = "#4A3324" } },
		pilar = { Hair = "long", Hat = "sunhat", Extras = { "apron" }, Colors = { Skin = "#E0AC85", Hair = "#3B2418", Shirt = "#E86F5A", Sleeve = "#E0AC85", Pants = "#4B4E6D", Shoes = "#7A4B32", Accent = "#7FB8A4", Trim = "#3B2418" } },
		jun = { Hair = "short", Hat = "cap", Extras = {}, Colors = { Skin = "#F1C9A5", Hair = "#2A2328", Shirt = "#F2EFE8", Sleeve = "#F1C9A5", Pants = "#5A5F66", Shoes = "#D94F3D", Accent = "#2F7FB5", Trim = "#2A2328" } },
		mabel = { Hair = "bun", Extras = { "glasses" }, Colors = { Skin = "#F6D8C0", Hair = "#CFC9C0", Shirt = "#B5739D", Sleeve = "#B5739D", Pants = "#6E5A7E", Shoes = "#4A3B52", Accent = "#B5739D", Trim = "#4A3B52" } },
		dev = { Hair = "short", Extras = { "vest" }, Colors = { Skin = "#9C6644", Hair = "#2A1F1A", Shirt = "#8FC1E3", Sleeve = "#8FC1E3", Pants = "#2E3A59", Shoes = "#3B3030", Accent = "#3E4A52", Trim = "#2A1F1A" } },
		sol = { Hair = "bob", Extras = { "belt" }, Colors = { Skin = "#E0AC85", Hair = "#D9A441", Shirt = "#FF9F68", Sleeve = "#E0AC85", Pants = "#F0E0C2", Shoes = "#4AA3A2", Accent = "#C9873A", Trim = "#6B4A2E" } },
		greta = { Hair = "bun", Extras = { "overalls" }, Colors = { Skin = "#F1C9A5", Hair = "#8C4A2F", Shirt = "#F3D46A", Sleeve = "#F3D46A", Pants = "#4F78A8", Shoes = "#6B4530", Accent = "#4F78A8", Trim = "#2F3E56" } },
		amari = { Hair = "curly", Extras = { "scarf" }, Colors = { Skin = "#5E3A26", Hair = "#221A17", Shirt = "#7E57C2", Sleeve = "#7E57C2", Pants = "#2F2F38", Shoes = "#E8E2D6", Accent = "#F2B134", Trim = "#221A17" } },
		hugo = { Hair = "short", Extras = { "apron" }, Colors = { Skin = "#F1C9A5", Hair = "#4A3A2E", Shirt = "#C0392B", Sleeve = "#F1C9A5", Pants = "#3C3F4A", Shoes = "#2E2A2A", Accent = "#EDE6DA", Trim = "#4A3A2E" } },
		yuki = { Hair = "bob", Extras = { "scarf" }, Colors = { Skin = "#F6D8C0", Hair = "#231C24", Shirt = "#F7A1C4", Sleeve = "#F7A1C4", Pants = "#3D4B63", Shoes = "#F2EFE8", Accent = "#6FC3DF", Trim = "#231C24" } },
		bea = { Hair = "long", Hat = "cap", Extras = { "belt" }, Colors = { Skin = "#C68A5E", Hair = "#B0693E", Shirt = "#5BB5A2", Sleeve = "#C68A5E", Pants = "#8B5E3C", Shoes = "#3A2A22", Accent = "#E86F5A", Trim = "#3A2A22" } },
		-- Props lists the props a look carries; left out, it carries them all. The Sneak carries none, to stay inside Budgets.Calls.SneakPartsMax.
		sneak = { Hair = "short", Hat = "flatcap", Extras = { "stripes", "mask" }, Props = {}, Colors = { Skin = "#E3B48F", Hair = "#4A3A30", Shirt = "#5E6E92", Sleeve = "#5E6E92", Pants = "#4B4F66", Shoes = "#3E3848", Accent = "#5E6E92", Trim = "#3E3848", Hat = "#77728A" } },
	},
	SneakLook = "sneak",
	-- Pedestrians (Config/Life.Pedestrians.Looks): the same kit in less variety, no props, at most one extra.
	PedestrianLooks = {
		walker_a = { Hair = "short", Extras = {}, Props = {}, Colors = { Skin = "#E0AC85", Hair = "#3B2A22", Shirt = "#5C8FBF", Sleeve = "#5C8FBF", Pants = "#3E4452", Shoes = "#2E2A2A", Accent = "#5C8FBF", Trim = "#3B2A22" } },
		walker_b = { Hair = "long", Extras = {}, Props = {}, Colors = { Skin = "#8D5A3B", Hair = "#221A17", Shirt = "#E9B44C", Sleeve = "#8D5A3B", Pants = "#4B4E6D", Shoes = "#E8E2D6", Accent = "#E9B44C", Trim = "#221A17" } },
		walker_c = { Hair = "bob", Hat = "cap", Extras = {}, Props = {}, Colors = { Skin = "#F1C9A5", Hair = "#8C4A2F", Shirt = "#7FB069", Sleeve = "#F1C9A5", Pants = "#5A5F66", Shoes = "#3A2A22", Accent = "#3E6A9E", Trim = "#2A2328", Hat = "#3E6A9E" } },
		walker_d = { Hair = "beard", Extras = { "glasses" }, Props = {}, Colors = { Skin = "#C68A5E", Hair = "#4A3A2E", Shirt = "#D9D4C8", Sleeve = "#D9D4C8", Pants = "#6B5A47", Shoes = "#4A3324", Accent = "#5C8A4E", Trim = "#4A3324" } },
		walker_e = { Hair = "curly", Extras = {}, Props = {}, Colors = { Skin = "#5E3A26", Hair = "#221A17", Shirt = "#E86F5A", Sleeve = "#E86F5A", Pants = "#2F3E56", Shoes = "#F2EFE8", Accent = "#E86F5A", Trim = "#221A17" } },
		walker_f = { Hair = "bun", Extras = { "scarf" }, Props = {}, Colors = { Skin = "#F6D8C0", Hair = "#B3ADA4", Shirt = "#8E7CC3", Sleeve = "#8E7CC3", Pants = "#3D4B63", Shoes = "#4A3B52", Accent = "#F2B134", Trim = "#4A3B52" } },
		walker_g = { Hair = "short", Hat = "flatcap", Extras = {}, Props = {}, Colors = { Skin = "#9C6644", Hair = "#2A1F1A", Shirt = "#4AA3A2", Sleeve = "#4AA3A2", Pants = "#3C3F4A", Shoes = "#5A3D2B", Accent = "#4AA3A2", Trim = "#2A1F1A", Hat = "#6B5A47" } },
		walker_h = { Hair = "long", Hat = "sunhat", Extras = {}, Props = {}, Colors = { Skin = "#E0AC85", Hair = "#D9A441", Shirt = "#F7A1C4", Sleeve = "#E0AC85", Pants = "#F0E0C2", Shoes = "#C9873A", Accent = "#F7A1C4", Trim = "#6B4A2E", Hat = "#F3D46A" } },
	},
	-- A resident's look, by the name in Config/Showcase.Residents.
	ResidentLooks = {
		Nia = "nia",
		Otis = "otis",
		Pilar = "pilar",
		Jun = "jun",
		Mabel = "mabel",
		Dev = "dev",
		Sol = "sol",
		Greta = "greta",
		Amari = "amari",
		Hugo = "hugo",
		Yuki = "yuki",
		Bea = "bea",
	},
	Motion = {
		RunFromSpeed = 9,
		Walk = { StepHz = 1.7, PerSpeed = 6, LegSwingDeg = 30, ArmSwingDeg = 24, BobStuds = 0.12 },
		Run = { StepHz = 2.8, PerSpeed = 14, LegSwingDeg = 52, ArmSwingDeg = 48, ElbowDeg = 30, BobStuds = 0.24, LeanDeg = 12 },
		Idle = { BreatheHz = 0.3, BreatheStuds = 0.04, HeadSwayDeg = 5, HeadSwayHz = 0.15, ArmOutDeg = 4 },
		Sit = { DropStuds = 0.05, BackStuds = 0.35, LegDeg = 75, ArmDeg = 38, RockDeg = 3, RockHz = 0.35 },
		Wave = { ArmUpDeg = 155, WaveDeg = 22, WaveHz = 2.2, HeadTiltDeg = 8 },
		Water = { ArmForwardDeg = 50, PourDeg = 28, PourHz = 0.45, HeadDownDeg = 16, LeanDeg = 6 },
		Honk = { ArmsUpDeg = 120, HopStuds = 0.45, HeadBackDeg = 14, ShakeHz = 6, ShakeDeg = 12 },
		Catch = { ArmsUpDeg = 150, HopStuds = 0.5, HopHz = 2.5 },
		Chase = { ReachDeg = 70 },
		Sneak = {
			FollowSharpness = 12,
			-- The server's root rides on the path's waypoints, which float a little over the ground; the feet are put on the ground found under it.
			GroundProbeStuds = 4,
			Tiptoe = { StepHz = 1.4, LegLiftDeg = 38, LeanDeg = 16, ArmsForwardDeg = 62, ArmsInDeg = 22, BobStuds = 0.4, HeadLookDeg = 26, HeadLookHz = 0.45 },
			Peek = { SideStepStuds = 1.1, LeanDeg = 32, HeadTurnDeg = 40, HeadTiltDeg = 10, Hz = 0.3, PostArmDeg = 70, PostArmForwardDeg = 40, BackLegDeg = 14 },
			Grab = { ReachDeg = 86, LeanDeg = 22, TugDeg = 12, TugHz = 3.5 },
			Leave = { StepHz = 1.7, LegSwingDeg = 26, ArmSwingDeg = 14, HeadDownDeg = 14 },
			Flee = { StepHz = 3.4, LegSwingDeg = 58, ArmsUpDeg = 162, ArmFlapDeg = 16, ArmFlapHz = 6, BobStuds = 0.55, LeanDeg = 8, HeadBackDeg = 10 },
			-- It tips back about its feet, so the mask knot and the hair behind the head would sink into the ground without the lift.
			Flop = { TiltDeg = 82, LiftStuds = 0.45, FallSeconds = 0.3, ArmsOutDeg = 75, LegsSplayDeg = 18, BounceStuds = 0.25 },
			-- SeatTopStuds is the porch chair's seat top in the person frame, so a bench seat is met the way a chair is.
			Slump = { SeatTopStuds = 1.61, HeadDownDeg = 30, TorsoDeg = 16, ArmDeg = 24, ArmsInDeg = 10, LegDeg = 78, SighHz = 0.25, SighStuds = 0.05 },
			FadeSeconds = 0.6,
			PuffCount = 14,
			-- The left hand's center in the person frame (the Skin ball of Body); the right one mirrors it.
			HandAt = { -1.42, 2.02, 0 },
			PetOverHandsStuds = 0.4,
			CarryTagLiftStuds = 4.4,
		},
	},
	InterpSeconds = 0.15,
	PoseSharpness = 12,
	SpeedSharpness = 8,
	-- At 70 the plate was gone when seen from the street across a tier 4 or 5 yard, and at 1.1 studs, then 3, it still met the stand labels seen from the street (G10.9 rounds 3 and 4).
	-- Drawn in the world the plate was cut by a gate post or a porch roof from the street at every tier (G10.9 round 5, loop pass 1): it draws on top, like a player's name.
	Nameplate = { LiftStuds = 4.5, NamePx = 26, TagPx = 18, PadPx = 10, GapPx = 2, WidthPx = 170, Fill = "Shade", FillTransparency = 0.15, Name = "TextOnDark", Tag = "Sun", Glyph = "home", GlyphPx = 16, MaxDistanceStuds = 130, AlwaysOnTop = true },
	Van = {
		Body = { Size = { 7, 6.5, 11 }, Color = "#F3E7D3" },
		Cab = { Size = { 7, 4.6, 4 }, Color = "#1FB5AC" },
		Window = { Size = { 6.2, 1.8, 0.2 }, Color = "#3A4158" },
		Stripe = { Size = { 7.1, 0.8, 11.1 }, Color = "#FF6B5B" },
		Wheel = { DiameterStuds = 2.6, WidthStuds = 1, Color = "#2A2633", InsetStuds = 1.6 },
		RideStuds = 1.3,
		RoadOffsetStuds = 14,
		DriveStuds = 90,
		ParkShare = 0.45,
	},
}
