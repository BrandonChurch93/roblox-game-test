--!nonstrict
-- Constants for PetBuild. Each value lives here once; read it from this module, never retype it.
-- Nonstrict on purpose: rows differ in shape, so strict inference would flag valid data.
-- Pet frame: ground at y 0, front toward -Z, x to the pet's left when seen from the front is -x.
-- Shapes: ell (ellipsoid, Size w h d), ball (Size {d}), rod (From, To, Size {d}), box (Size w h d), disc (upright, Size {diameter, height}),
-- ring (Count pieces round a level circle, each tilted out by Tilt), arc (Count balls on an upright arc in x and y from angle From to To, swelling from Size[1] to Size[2] at the middle).
-- Role picks the color: Body, Accent, Belly from the pet; Eye, Shine, Paper from Theme through ThemeRoles; Gold, Leaf, Glass, Legs from Colors; Wing as the pet's Roles say.
-- A patch lies on an ellipsoid: Yaw 0 points back (+z), 90 toward +x; Pitch is up from level. Eyes sit on the Head piece at Spread and Lift, as shares of its radii.
-- Mirror makes a second copy with x, the y turn and the z turn negated. Glow turns the part Neon when the pet's Vfx is glow.
return {
	Folder = "Pets",
	Districts = { "green" },
	HeightStuds = 3,
	FinishLooks = {
		Gold = { Body = "#F2A516", Accent = "#B9680A", Belly = "#FFD966", Material = "Foil", Reflectance = 0.2, Sparkle = "#FFF1B0", SparkleSpread = 180, SparkleRate = 8 },
		Diamond = {
			Body = "#7CC6FF",
			Accent = "#3FA4F0",
			Belly = "#CDEEFF",
			Material = "Glass",
			Reflectance = 0.35,
			Transparency = 0.12,
			Sparkle = "#E6F6FF",
			SparkleSpread = 180,
			SparkleRate = 14,
			Glints = { Count = 4, Studs = 0.16, Color = "Paper", Direction = { -0.35, 0.5, -0.79 } },
		},
		Rainbow = {
			CycleSeconds = 4,
			Spread = 0.8,
			Saturation = 0.8,
			BellySaturation = 0.45,
			Value = 1,
			Material = "Foil",
			Reflectance = 0.15,
			Sparkle = "Rainbow",
			SparkleSpread = 180,
			SparkleRate = 10,
			TintAll = true,
			KeepRoles = { Eye = true, Shine = true },
			Trail ={ Lifetime = 0.5, WidthStuds = 0.6 },
		},
	},
	ThemeRoles = { Eye = "Shade", Shine = "Paper", Paper = "Paper" },
	Motion = {
		AnimateStuds = 90,
		ResyncSeconds = 2,
		BobStuds = 0.07,
		BobHz = 0.55,
		HoverStuds = 0.3,
		HoverHz = 0.35,
		HoverLiftStuds = 0.6,
		BlinkEverySeconds = { 3, 6 },
		BlinkSeconds = 0.12,
		BlinkSquash = 0.12,
		LookStuds = 18,
		LookMaxDeg = 35,
		LookPitchMaxDeg = 12,
		LookSharpness = 5,
		HeadReachShare = 1.25,
		HeadReachPadStuds = 0.25,
		HeadBelowShare = 0.6,
		HopNearStuds = 10,
		HopStuds = 1.1,
		HopSeconds = 0.45,
		HopCooldownSeconds = 8,
		SleepDroopDeg = 14,
		SleepBobShare = 0.5,
		RainbowStepHz = 12,
	},
	GlowVfx = { glow = true, neon = true },
	Colors = {
		Gold = "#FFCB3D",
		Leaf = "#4FBF6A",
		Glass = "#BFE8FF",
		Silver = "#9AA6B8",
		Legs = "#E8C547",
		Moon = "#FFC21A",
	},
	GlassTransparency = 0.2,
	Eyes = {
		Size = { 0.36, 0.46, 0.16 },
		ShineStuds = 0.13,
		ShineOffset = { 0.07, 0.12 },
		Inset = 0.02,
	},
	Rigs = {
		quad = {
			Head = "Head",
			Eyes = { Spread = 0.36, Lift = 0.1 },
			Pieces = {
				{ Name = "Body", Shape = "ell", At = { 0, 0.95, 0.15 }, Size = { 1.5, 1.3, 1.8 }, Role = "Body" },
				{ Name = "Belly", Shape = "ell", At = { 0, 0.85, -0.5 }, Size = { 1.0, 0.95, 0.7 }, Role = "Belly" },
				{ Name = "Head", Shape = "ell", At = { 0, 2.1, -0.45 }, Size = { 1.75, 1.65, 1.55 }, Role = "Body" },
				{ Name = "Muzzle", Shape = "ell", At = { 0, 1.8, -1.08 }, Size = { 0.8, 0.55, 0.45 }, Role = "Belly" },
				{ Name = "Nose", Shape = "ball", At = { 0, 1.97, -1.3 }, Size = { 0.22 }, Role = "Eye" },
				{ Name = "FrontFoot", Shape = "ell", At = { -0.45, 0.2, -0.42 }, Size = { 0.45, 0.42, 0.5 }, Role = "Body", Mirror = true },
				{ Name = "BackFoot", Shape = "ell", At = { -0.48, 0.2, 0.7 }, Size = { 0.48, 0.42, 0.55 }, Role = "Body", Mirror = true },
			},
			Anchors = {
				Ear = { -0.5, 2.72, -0.38 },
				Tail = { 0, 1.0, 1.0 },
				Top = { 0, 2.92, -0.45 },
				Back = { 0, 1.55, 0.3 },
				Neck = { 0, 1.45, -0.5 },
			},
		},
		bird = {
			Head = "Head",
			Eyes = { Spread = 0.4, Lift = 0.14 },
			Pieces = {
				{ Name = "Body", Shape = "ell", At = { 0, 0.92, 0.15 }, Size = { 1.7, 1.5, 1.9 }, Role = "Body" },
				{ Name = "Belly", Shape = "ell", At = { 0, 0.82, -0.5 }, Size = { 1.2, 1.05, 0.75 }, Role = "Belly" },
				{ Name = "Head", Shape = "ell", At = { 0, 2.15, -0.3 }, Size = { 1.55, 1.5, 1.45 }, Role = "Body" },
				{ Name = "Beak", Shape = "ell", At = { 0, 1.96, -1.04 }, Size = { 0.75, 0.28, 0.62 }, Role = "Accent" },
				{ Name = "Wing", Shape = "ell", At = { -0.86, 1.0, 0.25 }, Size = { 0.26, 0.82, 1.25 }, Role = "Body", Turn = { 10, 0, -8 }, Mirror = true },
				{ Name = "Foot", Shape = "ell", At = { -0.38, 0.08, -0.36 }, Size = { 0.52, 0.16, 0.62 }, Role = "Accent", Mirror = true },
			},
			Anchors = {
				Ear = { -0.45, 2.7, -0.3 },
				Tail = { 0, 1.12, 1.05 },
				Top = { 0, 2.88, -0.3 },
				Back = { 0, 1.6, 0.35 },
				Neck = { 0, 1.5, -0.42 },
			},
		},
		fish = {
			Head = "Face",
			Hover = true,
			Eyes = { Spread = 0.48, Lift = 0.12 },
			Pieces = {
				{ Name = "Body", Shape = "ell", At = { 0, 1.5, 0.1 }, Size = { 1.3, 1.45, 2.1 }, Role = "Body" },
				{ Name = "Taper", Shape = "ell", At = { 0, 1.5, 0.95 }, Size = { 0.95, 1.1, 1.45 }, Role = "Body" },
				{ Name = "Face", Shape = "ell", At = { 0, 1.55, -0.62 }, Size = { 1.2, 1.2, 1.1 }, Role = "Body" },
				{ Name = "Belly", Shape = "ell", At = { 0, 1.22, -0.2 }, Size = { 0.9, 0.75, 1.5 }, Role = "Belly" },
				{ Name = "Lip", Shape = "ell", At = { 0, 1.38, -1.15 }, Size = { 0.42, 0.24, 0.16 }, Role = "Accent" },
				{ Name = "Fin", Shape = "ell", At = { -0.6, 1.12, -0.05 }, Size = { 0.1, 0.42, 0.7 }, Role = "Accent", Turn = { 15, 0, -28 }, Mirror = true },
				{ Name = "Dorsal", Shape = "ell", At = { 0, 2.25, 0.25 }, Size = { 0.12, 0.75, 1.15 }, Role = "Accent", Turn = { -12, 0, 0 } },
			},
			Anchors = {
				Ear = { -0.4, 2.1, -0.6 },
				Tail = { 0, 1.42, 1.6 },
				Top = { 0, 2.15, -0.62 },
				Back = { 0, 2.0, 0.2 },
				Neck = { 0, 1.5, -0.3 },
			},
		},
		blob = {
			Head = "Body",
			Eyes = { Spread = 0.3, Lift = 0.5, Size = { 0.48, 0.56, 0.2 } },
			Pieces = {
				{ Name = "Body", Shape = "ell", At = { 0, 1.05, 0 }, Size = { 2.3, 2.0, 2.1 }, Role = "Body" },
				{ Name = "Belly", Shape = "ell", At = { 0, 0.8, -0.65 }, Size = { 1.55, 1.25, 0.95 }, Role = "Belly" },
				{ Name = "Smile", Shape = "ell", At = { 0, 1.18, -1.03 }, Size = { 0.62, 0.08, 0.1 }, Role = "Eye" },
				{ Name = "Foot", Shape = "ell", At = { -0.66, 0.1, -0.55 }, Size = { 0.62, 0.2, 0.52 }, Role = "Belly", Mirror = true },
				{ Name = "Hand", Shape = "ell", At = { -1.0, 0.55, -0.4 }, Size = { 0.32, 0.4, 0.4 }, Role = "Body", Mirror = true },
			},
			Anchors = {
				Ear = { -0.6, 1.95, -0.2 },
				Tail = { 0, 0.7, 1.0 },
				Top = { 0, 2.05, 0 },
				Back = { 0, 1.7, 0.6 },
				Neck = { 0, 1.0, -0.4 },
			},
		},
		shell = {
			Head = "Head",
			Eyes = { Spread = 0.4, Lift = 0.12 },
			Pieces = {
				{ Name = "Shell", Shape = "ell", At = { 0, 0.92, 0.15 }, Size = { 2.25, 1.55, 2.45 }, Role = "Body" },
				{ Name = "Rim", Shape = "ell", At = { 0, 0.62, 0.15 }, Size = { 2.45, 0.3, 2.65 }, Role = "Accent" },
				{ Name = "Plate", Shape = "ell", At = { 0, 0.42, 0.15 }, Size = { 2.2, 0.36, 2.4 }, Role = "Belly" },
				{ Name = "Head", Shape = "ell", At = { 0, 1.78, -1.3 }, Size = { 1.4, 1.35, 1.3 }, Role = "Belly" },
				{ Name = "Neck", Shape = "ell", At = { 0, 1.15, -1.0 }, Size = { 0.7, 0.8, 0.7 }, Role = "Belly", Turn = { 25, 0, 0 } },
				{ Name = "FrontFoot", Shape = "ell", At = { -0.88, 0.22, -0.7 }, Size = { 0.55, 0.42, 0.58 }, Role = "Belly", Mirror = true },
				{ Name = "BackFoot", Shape = "ell", At = { -0.88, 0.22, 0.95 }, Size = { 0.55, 0.42, 0.58 }, Role = "Belly", Mirror = true },
			},
			Anchors = {
				Ear = { -0.45, 2.35, -1.25 },
				Tail = { 0, 0.55, 1.35 },
				Top = { 0, 2.44, -1.3 },
				Back = { 0, 1.68, 0.15 },
				Neck = { 0, 1.3, -0.95 },
			},
			Surface = "Shell",
		},
		drake = {
			Head = "Head",
			Eyes = { Spread = 0.38, Lift = 0.1 },
			Pieces = {
				{ Name = "Body", Shape = "ell", At = { 0, 1.0, 0.35 }, Size = { 1.5, 1.3, 2.0 }, Role = "Body" },
				{ Name = "Belly", Shape = "ell", At = { 0, 0.88, -0.33 }, Size = { 1.0, 0.95, 0.85 }, Role = "Belly" },
				{ Name = "Neck", Shape = "ell", At = { 0, 1.7, -0.42 }, Size = { 0.72, 1.15, 0.72 }, Role = "Body", Turn = { -20, 0, 0 } },
				{ Name = "Head", Shape = "ell", At = { 0, 2.35, -0.72 }, Size = { 1.45, 1.3, 1.4 }, Role = "Body" },
				{ Name = "Snout", Shape = "ell", At = { 0, 2.12, -1.3 }, Size = { 0.78, 0.52, 0.6 }, Role = "Body" },
				{ Name = "Nostril", Shape = "ball", At = { -0.15, 2.25, -1.58 }, Size = { 0.09 }, Role = "Eye", Mirror = true },
				{ Name = "FrontFoot", Shape = "ell", At = { -0.45, 0.3, -0.3 }, Size = { 0.48, 0.62, 0.52 }, Role = "Body", Mirror = true },
				{ Name = "BackFoot", Shape = "ell", At = { -0.5, 0.3, 0.95 }, Size = { 0.52, 0.62, 0.58 }, Role = "Body", Mirror = true },
			},
			Anchors = {
				Ear = { -0.45, 2.92, -0.62 },
				Tail = { 0, 1.0, 1.3 },
				Top = { 0, 3.0, -0.72 },
				Back = { 0, 1.62, 0.4 },
				Neck = { 0, 1.55, -0.4 },
			},
		},
		hover = {
			Head = "Head",
			Hover = true,
			Eyes = { Spread = 0.42, Lift = 0.08 },
			Pieces = {
				{ Name = "Body", Shape = "ell", At = { 0, 1.5, 0.3 }, Size = { 1.1, 1.0, 1.3 }, Role = "Body" },
				{ Name = "Belly", Shape = "ell", At = { 0, 1.3, 0.1 }, Size = { 0.85, 0.72, 0.9 }, Role = "Belly" },
				{ Name = "Glowtail", Shape = "ell", At = { 0, 0.98, 0.82 }, Size = { 1.3, 1.2, 1.45 }, Role = "Accent", Turn = { -25, 0, 0 }, Glow = true },
				{ Name = "Head", Shape = "ell", At = { 0, 2.0, -0.42 }, Size = { 1.45, 1.4, 1.3 }, Role = "Body" },
			},
			Anchors = {
				Ear = { -0.45, 2.58, -0.4 },
				Tail = { 0, 1.0, 1.4 },
				Top = { 0, 2.68, -0.42 },
				Back = { 0, 2.3, 0.35 },
				Neck = { 0, 1.45, -0.1 },
			},
		},
		crab = {
			Head = "Body",
			Eyes = { Spread = 0.32, Lift = 0.42 },
			Pieces = {
				{ Name = "Body", Shape = "ell", At = { 0, 1.0, 0 }, Size = { 2.4, 1.3, 1.7 }, Role = "Body" },
				{ Name = "Belly", Shape = "ell", At = { 0, 0.78, -0.3 }, Size = { 1.8, 0.8, 1.2 }, Role = "Belly" },
				{ Name = "Leg", Shape = "rod", From = { -0.9, 0.7, -0.3 }, To = { -1.45, 0.05, -0.45 }, Size = { 0.16 }, Role = "Accent", Mirror = true },
				{ Name = "LegMid", Shape = "rod", From = { -0.95, 0.7, 0.1 }, To = { -1.55, 0.05, 0.15 }, Size = { 0.16 }, Role = "Accent", Mirror = true },
				{ Name = "LegBack", Shape = "rod", From = { -0.85, 0.7, 0.45 }, To = { -1.4, 0.05, 0.7 }, Size = { 0.16 }, Role = "Accent", Mirror = true },
				{ Name = "Claw", Shape = "ell", At = { -1.05, 1.0, -1.0 }, Size = { 0.62, 0.55, 0.7 }, Role = "Accent", Mirror = true },
			},
			Anchors = {
				Ear = { -0.4, 1.75, -0.3 },
				Tail = { 0, 0.8, 0.85 },
				Top = { 0, 1.65, -0.1 },
				Back = { 0, 1.6, 0.3 },
				Neck = { 0, 1.0, -0.6 },
			},
		},
	},
	-- Ears sit at the rig's Ear anchor (the left one; every ear is mirrored).
	EarKinds = {
		none = {},
		round = {
			{ Shape = "ball", At = { 0, 0, 0 }, Size = { 0.55 }, Role = "Body" },
			{ Shape = "ball", At = { 0.02, -0.02, -0.14 }, Size = { 0.32 }, Role = "Belly" },
		},
		pointy = {
			{ Shape = "ell", At = { 0, 0.15, 0 }, Size = { 0.38, 0.72, 0.26 }, Role = "Body", Turn = { 0, 0, 18 } },
			{ Shape = "ell", At = { -0.08, 0.42, 0 }, Size = { 0.18, 0.28, 0.2 }, Role = "Accent", Turn = { 0, 0, 18 } },
		},
		floppy = {
			{ Shape = "ell", At = { -0.22, -0.28, 0 }, Size = { 0.32, 0.85, 0.48 }, Role = "Body", Turn = { 0, 0, -30 } },
		},
		long = {
			{ Shape = "ell", At = { 0, 0.42, 0 }, Size = { 0.32, 1.15, 0.26 }, Role = "Body", Turn = { 0, 0, 10 } },
			{ Shape = "ell", At = { 0, 0.42, -0.08 }, Size = { 0.16, 0.8, 0.14 }, Role = "Belly", Turn = { 0, 0, 10 } },
		},
		tufted = {
			{ Shape = "ell", At = { 0, 0.12, 0 }, Size = { 0.32, 0.62, 0.26 }, Role = "Body", Turn = { 0, 0, 22 } },
			{ Shape = "ell", At = { -0.12, 0.46, 0 }, Size = { 0.16, 0.36, 0.16 }, Role = "Accent", Turn = { 0, 0, 30 } },
		},
	},
	-- Tails sit at the rig's Tail anchor; +z points away behind the pet.
	TailKinds = {
		none = {},
		stub = {
			{ Shape = "ell", At = { 0, 0.12, 0.08 }, Size = { 0.5, 0.42, 0.5 }, Role = "Body", Turn = { -25, 0, 0 } },
		},
		bushy = {
			{ Shape = "ell", At = { 0, 0.85, 0.6 }, Size = { 1.1, 2.1, 1.05 }, Role = "Body", Turn = { 22, 0, 0 } },
			{ Shape = "ell", At = { 0, 1.8, 1.05 }, Size = { 1.1, 0.95, 1.45 }, Role = "Body", Turn = { 30, 0, 0 } },
		},
		long = {
			{ Shape = "ell", At = { 0, 0.02, 0.35 }, Size = { 0.52, 0.46, 1.0 }, Role = "Body", Turn = { 8, 0, 0 } },
			{ Shape = "ell", At = { 0, 0.14, 0.92 }, Size = { 0.4, 0.36, 0.9 }, Role = "Body", Turn = { -10, 0, 0 } },
			{ Shape = "ell", At = { 0, 0.3, 1.38 }, Size = { 0.3, 0.27, 0.62 }, Role = "Accent", Turn = { -18, 0, 0 } },
		},
		curl = {
			{ Shape = "ell", At = { 0, 0.3, 0.3 }, Size = { 0.42, 0.75, 0.42 }, Role = "Body", Turn = { 25, 0, 0 } },
			{ Shape = "ball", At = { 0, 0.72, 0.1 }, Size = { 0.42 }, Role = "Accent" },
		},
		fin = {
			{ Shape = "ell", At = { 0, 0.25, 0.3 }, Size = { 0.12, 0.9, 0.7 }, Role = "Accent", Turn = { 20, 0, 0 } },
		},
		fan = {
			{ Shape = "ell", At = { 0, 0.35, 0.55 }, Size = { 0.14, 1.45, 1.25 }, Role = "Accent", Turn = { 15, 0, 30 } },
			{ Shape = "ell", At = { 0, 0.35, 0.55 }, Size = { 0.14, 1.45, 1.25 }, Role = "Accent", Turn = { 15, 0, -30 } },
		},
		flame = {
			{ Shape = "ell", At = { 0, 0.35, 0.35 }, Size = { 0.5, 0.95, 0.5 }, Role = "Accent", Turn = { 20, 0, 0 }, Glow = true },
		},
	},
	-- Extras sit at a rig anchor (Top, Neck, Back, Ear) or on the rig's Surface piece (Head when it has none) at a yaw and pitch.
	ExtraKinds = {
		tuft = {
			{ Shape = "ell", Anchor = "Top", At = { 0, 0.16, 0.05 }, Size = { 0.17, 0.48, 0.17 }, Role = "Body", Turn = { -18, 0, 0 } },
			{ Shape = "ell", Anchor = "Top", At = { 0.13, 0.1, 0.12 }, Size = { 0.13, 0.36, 0.13 }, Role = "Body", Turn = { -24, 0, -28 } },
		},
		crown = {
			{ Shape = "disc", Anchor = "Top", At = { 0, 0.1, 0 }, Size = { 0.82, 0.3 }, Role = "Gold" },
			{ Shape = "ring", Anchor = "Top", At = { 0, 0.34, 0 }, Radius = 0.33, Count = 5, Size = { 0.16, 0.32, 0.16 }, Role = "Gold" },
		},
		scarf = {
			{ Shape = "disc", Anchor = "Neck", At = { 0, 0, 0 }, Size = { 1.3, 0.32 }, Role = "Accent" },
			{ Shape = "ell", Anchor = "Neck", At = { 0.32, -0.32, -0.5 }, Size = { 0.32, 0.65, 0.14 }, Role = "Accent", Turn = { -10, 0, 12 } },
		},
		collar = {
			{ Shape = "disc", Anchor = "Neck", At = { 0, 0.05, 0 }, Size = { 1.12, 0.2 }, Role = "Paper" },
		},
		antennae = {
			{ Shape = "rod", Anchor = "Top", From = { -0.2, -0.08, 0 }, To = { -0.48, 0.62, -0.28 }, Size = { 0.07 }, Role = "Eye", Mirror = true },
			{ Shape = "ball", Anchor = "Top", At = { -0.5, 0.66, -0.3 }, Size = { 0.24 }, Role = "Accent", Glow = true, Mirror = true },
		},
		wings = {
			{ Shape = "ell", Anchor = "Back", At = { -0.62, 0.42, 0.1 }, Size = { 0.1, 1.25, 1.75 }, Role = "Wing", Turn = { -10, 0, 48 }, Mirror = true },
		},
		lantern = {
			{ Shape = "rod", Anchor = "Top", From = { 0, -0.05, 0.1 }, To = { 0, 0.75, -0.35 }, Size = { 0.1 }, Role = "Gold" },
			{ Shape = "rod", Anchor = "Top", From = { 0, 0.75, -0.35 }, To = { 0, 0.62, -0.95 }, Size = { 0.1 }, Role = "Gold" },
			{ Shape = "ell", Anchor = "Top", At = { 0, 0.12, -0.95 }, Size = { 0.78, 0.9, 0.78 }, Role = "Accent", Glow = true },
			{ Shape = "disc", Anchor = "Top", At = { 0, 0.58, -0.95 }, Size = { 0.42, 0.12 }, Role = "Gold" },
			{ Shape = "disc", Anchor = "Top", At = { 0, -0.34, -0.95 }, Size = { 0.42, 0.12 }, Role = "Gold" },
		},
		leaf = {
			{ Shape = "ell", Anchor = "Top", At = { 0.22, 0.14, 0.1 }, Size = { 0.46, 0.08, 0.88 }, Role = "Leaf", Turn = { -20, 32, 0 } },
		},
		crescent = {
			{ Shape = "arc", Anchor = "Top", At = { 0, 0.78, 0 }, Radius = 0.48, From = 90, To = 270, Count = 8, Size = { 0.28, 0.52 }, Role = "Moon", Neon = true },
			{ Shape = "rod", Anchor = "Top", From = { 0, -0.1, 0 }, To = { -0.35, 0.42, 0 }, Size = { 0.1 }, Role = "Gold" },
		},
		lotus = {
			{ Shape = "ring", Anchor = "Top", At = { 0, 0.14, 0.1 }, Radius = 0.3, Count = 6, Tilt = -45, Size = { 0.42, 0.12, 0.75 }, Role = "Accent" },
			{ Shape = "ball", Anchor = "Top", At = { 0, 0.32, 0.1 }, Size = { 0.3 }, Role = "Gold" },
		},
		spots = {
			{ Shape = "patch", Yaw = 25, Pitch = 45, Size = { 0.46, 0.46, 0.1 }, Role = "Accent", Glow = true },
			{ Shape = "patch", Yaw = 70, Pitch = 18, Size = { 0.36, 0.36, 0.1 }, Role = "Accent", Glow = true },
			{ Shape = "patch", Yaw = 100, Pitch = 50, Size = { 0.42, 0.42, 0.1 }, Role = "Accent", Glow = true },
			{ Shape = "patch", Yaw = -25, Pitch = 45, Size = { 0.46, 0.46, 0.1 }, Role = "Accent", Glow = true },
			{ Shape = "patch", Yaw = -70, Pitch = 18, Size = { 0.36, 0.36, 0.1 }, Role = "Accent", Glow = true },
			{ Shape = "patch", Yaw = -100, Pitch = 50, Size = { 0.42, 0.42, 0.1 }, Role = "Accent", Glow = true },
		},
		stripes = {
			{ Shape = "patch", Yaw = 0, Pitch = 38, Size = { 0.32, 0.85, 0.4 }, Role = "Accent" },
			{ Shape = "patch", Yaw = 60, Pitch = 38, Size = { 0.32, 0.85, 0.4 }, Role = "Accent" },
			{ Shape = "patch", Yaw = 120, Pitch = 38, Size = { 0.32, 0.85, 0.4 }, Role = "Accent" },
			{ Shape = "patch", Yaw = 180, Pitch = 38, Size = { 0.32, 0.85, 0.4 }, Role = "Accent" },
			{ Shape = "patch", Yaw = -120, Pitch = 38, Size = { 0.32, 0.85, 0.4 }, Role = "Accent" },
			{ Shape = "patch", Yaw = -60, Pitch = 38, Size = { 0.32, 0.85, 0.4 }, Role = "Accent" },
			{ Shape = "patch", Yaw = 0, Pitch = 88, Size = { 0.62, 0.62, 0.4 }, Role = "Accent" },
		},
	},
	-- Spots and stripes lie on this piece of the rig when the rig names no Surface.
	SurfaceFallback = "Body",
	Vfx = {
		none = {},
		sparkle = { Texture = "rbxasset://textures/particles/sparkles_main.dds", Color = "Accent", Rate = 4, Lifetime = { 0.8, 1.4 }, Speed = { 0.4, 0.9 }, Size = { 0.35, 0 }, Spread = 180 },
		glow = { Light = { Color = "Accent", Range = 7, Brightness = 1.4 } },
		flame = { Texture = "rbxasset://textures/particles/fire_main.dds", Color = "Accent", Rate = 10, Lifetime = { 0.4, 0.7 }, Speed = { 1, 2 }, Size = { 0.6, 0 }, Spread = 15 },
		frost = { Texture = "rbxasset://textures/particles/sparkles_main.dds", Color = "#CFEFFF", Rate = 6, Lifetime = { 1, 1.6 }, Speed = { 0.2, 0.5 }, Size = { 0.3, 0 }, Spread = 180 },
		electric = { Texture = "rbxasset://textures/particles/sparkles_main.dds", Color = "#FFE45C", Rate = 12, Lifetime = { 0.15, 0.3 }, Speed = { 2, 4 }, Size = { 0.3, 0 }, Spread = 180 },
		stardust = { Texture = "rbxasset://textures/particles/sparkles_main.dds", Color = "#FFE9A8", Rate = 5, Lifetime = { 1.5, 2.2 }, Speed = { 0.1, 0.3 }, Size = { 0.25, 0 }, Spread = 180 },
		rainbow = { Texture = "rbxasset://textures/particles/sparkles_main.dds", Rainbow = true, Rate = 8, Lifetime = { 1, 1.6 }, Speed = { 0.4, 0.9 }, Size = { 0.35, 0 }, Spread = 180 },
		shadow = { Texture = "rbxasset://textures/particles/smoke_main.dds", Color = "#3A3550", Rate = 4, Lifetime = { 1, 1.6 }, Speed = { 0.2, 0.4 }, Size = { 0.6, 1.2 }, Spread = 180, Transparency = 0.6 },
		petals = { Texture = "rbxasset://textures/particles/sparkles_main.dds", Color = "Accent", Rate = 5, Lifetime = { 1.6, 2.4 }, Speed = { 0.2, 0.4 }, Size = { 0.4, 0.2 }, Spread = 180, Acceleration = { 0, -0.6, 0 } },
		bubbles = { Texture = "rbxasset://textures/particles/sparkles_main.dds", Color = "#BFF3FF", Rate = 4, Lifetime = { 1.2, 1.8 }, Speed = { 0.5, 1 }, Size = { 0.3, 0.45 }, Spread = 25 },
		neon = { Light = { Color = "Accent", Range = 6, Brightness = 2 } },
	},
	VfxHeightShare = 0.55,
	ParticleLightEmission = 0.6,
	RainbowKeys = 6,
	ShadowMinStuds = 1,
	-- Rarity marks climb by tier: one ground ring at Epic; a thicker ring, rising sparkles and a light at Legendary; two rings, orbiting motes
	-- and a slow pulse at Mythic; at Secret the rings and halo run the whole spectrum over a dark ground pool with a drifting aura.
	RarityFx = {
		Rare = { Rings = 0, Bar = 1, FillTransparency = 0.8 },
		Epic = { Rings = 1, Bar = 1.4 },
		Legendary = { Rings = 1, Bar = 1.8, Sparkles = true, Light = true, Pillar = true },
		Mythic = { Rings = 2, Bar = 1.8, Sparkles = true, Light = true, Pulse = true, Motes = true, Aura = true, Pillar = true },
		Secret = { Rings = 2, Bar = 2, Sparkles = true, Light = true, Pulse = true, Motes = true, Halo = true, Rainbow = true, Aura = true, Pillar = true, FillTransparency = 0.35 },
	},
	-- Neon shifts violet toward pink and pure gold toward lemon, so these tiers use tones that stay apart once lit; the rest use the rarity color.
	RingColors = { Rare = "#7FC4FF", Epic = "#5B5BFF", Legendary = "#E8960F", Mythic = "#E8506A" },
	-- A soft column of light rising from the ring, from Legendary up.
	Pillar = { HeightStuds = 7, Width = { 2.6, 0.5 }, Transparency = { 0.6, 1 } },
	Ring = { DiameterShare = 1.05, Segments = 24, OverlapShare = 1.05, BarStuds = 0.14, BandGapStuds = 0.32, LiftStuds = 0.05, FillStuds = 0.04, FillTransparency = 0.68 },
	RainbowSaturation = 0.75,
	Motes = { Count = 3, RadiusShare = 0.62, HeightShare = 0.6, Studs = 0.24 },
	Halo = { LiftStuds = 0.7, Radius = 0.62, Count = 14, Studs = 0.2 },
	Sparkles = { Texture = "rbxasset://textures/particles/sparkles_main.dds", Rate = 5, Lifetime = { 1.2, 1.8 }, Speed = { 1, 1.6 }, Size = { 0.3, 0 }, Spread = 25 },
	Aura = { Texture = "rbxasset://textures/particles/smoke_main.dds", Rate = 6, Lifetime = { 1.4, 2 }, Speed = { 0.3, 0.6 }, Size = { 1, 2.2 }, Spread = 180, Transparency = 0.55 },
	Light = { Range = 9, Brightness = 1.2 },
	SecretRimRole = "Paper",
	-- Per pet: Pieces replaces fields of a rig piece by Name (Remove = true drops it), Add adds pieces, Eyes replaces eye fields, Roles maps Wing,
	-- Extras adds extra kinds to the ones in Config/Pets and RemoveExtras drops some, Tail replaces the tail kind, Material and Reflectance go on every body colored part.
	Pets = {
		green_duckling = {
			Pieces = {
				Head = { Size = { 1.65, 1.55, 1.5 } },
			},
		},
		green_mallard = {
			Pieces = {
				Head = { Role = "Accent" },
				Beak = { Color = "#E8C547" },
				Wing = { Color = "#6E7F8F", At = { -0.78, 1.0, 0.28 }, Size = { 0.22, 0.8, 1.2 }, Turn = { 10, 0, -2 } },
				Foot = { Color = "#FF9A2E" },
			},
		},
		green_silver_swan = {
			Material = "Metal",
			Reflectance = 0.3,
			Pieces = {
				Body = { At = { 0, 0.95, 0.3 }, Size = { 1.75, 1.45, 2.2 } },
				Head = { At = { 0, 2.72, -1.02 }, Size = { 1.05, 1.0, 1.12 } },
				Beak = { At = { 0, 2.6, -1.66 }, Size = { 0.4, 0.24, 0.6 }, Color = "#FF9A2E" },
				Wing = { At = { -0.82, 1.22, 0.4 }, Size = { 0.3, 0.95, 1.55 }, Turn = { 18, 0, -12 }, Role = "Accent" },
				Foot = { Color = "#FF9A2E" },
			},
			Add = {
				{ Name = "Neck", Shape = "ell", At = { 0, 1.62, -0.6 }, Size = { 0.5, 1.2, 0.5 }, Role = "Body", Turn = { 22, 0, 0 } },
				{ Name = "Neck", Shape = "ell", At = { 0, 2.22, -0.88 }, Size = { 0.46, 0.95, 0.46 }, Role = "Body", Turn = { -18, 0, 0 } },
				{ Name = "WingTip", Shape = "ell", At = { -0.86, 1.42, 1.05 }, Size = { 0.28, 0.5, 0.62 }, Role = "Silver", Turn = { 30, 0, -12 }, Mirror = true },
			},
			Anchors = { Top = { 0, 3.2, -1.02 }, Neck = { 0, 1.75, -0.62 } },
			Eyes = { Spread = 0.44, Lift = 0.1, Size = { 0.28, 0.36, 0.13 } },
		},
		green_golden_goose = {
			Material = "SmoothPlastic",
			Tail = "stub",
			Pieces = {
				Body = { At = { 0, 1.05, 0.35 }, Size = { 2.15, 1.75, 2.6 } },
				Belly = { At = { 0, 0.88, -0.6 }, Size = { 1.5, 1.15, 1.0 } },
				Head = { At = { 0, 3.15, -0.95 }, Size = { 1.2, 1.12, 1.2 } },
				Beak = { At = { 0, 2.95, -1.7 }, Size = { 0.55, 0.3, 0.8 } },
				Wing = { At = { -0.98, 1.25, 0.5 }, Size = { 0.22, 0.95, 1.9 }, Turn = { 12, 0, -3 }, Role = "Accent" },
			},
			Add = {
				{ Name = "Neck", Shape = "ell", At = { 0, 1.9, -0.6 }, Size = { 0.64, 1.4, 0.64 }, Role = "Body", Turn = { 15, 0, 0 } },
				{ Name = "Neck", Shape = "ell", At = { 0, 2.7, -0.78 }, Size = { 0.58, 1.1, 0.58 }, Role = "Body", Turn = { -30, 0, 0 } },
			},
			Anchors = { Top = { 0, 3.72, -0.95 }, Neck = { 0, 2.1, -0.72 }, Tail = { 0, 1.3, 1.5 } },
			Eyes = { Spread = 0.44, Lift = 0.1, Size = { 0.28, 0.36, 0.13 } },
		},
		green_night_heron = {
			Pieces = {
				Body = { At = { 0, 1.0, 0.2 }, Size = { 1.6, 1.35, 1.9 }, Turn = { -8, 0, 0 } },
				Belly = { At = { 0, 0.92, -0.5 }, Size = { 1.1, 1.0, 0.72 } },
				Head = { At = { 0, 2.35, -0.38 }, Size = { 1.5, 1.42, 1.42 } },
				Beak = { At = { 0, 2.2, -1.65 }, Size = { 0.26, 0.24, 1.65 }, Color = "Legs" },
				Wing = { At = { -0.82, 1.1, 0.3 } },
				Foot = { Color = "Legs" },
			},
			Add = {
				{ Name = "Leg", Shape = "rod", From = { -0.32, 0.1, -0.25 }, To = { -0.3, 0.5, 0 }, Size = { 0.15 }, Role = "Legs", Mirror = true },
				{ Name = "Cap", Shape = "ell", At = { 0, 2.78, -0.3 }, Size = { 1.3, 0.62, 1.3 }, Role = "Accent" },
				{ Name = "Plume", Shape = "ell", At = { 0, 2.95, 0.4 }, Size = { 0.12, 0.2, 1.0 }, Role = "Paper", Turn = { 25, 0, 0 } },
			},
			Anchors = { Top = { 0, 3.05, -0.38 }, Tail = { 0, 1.1, 1.1 } },
			Eyes = { Spread = 0.42, Lift = 0.12 },
		},
		green_gosling_supreme = {
			Reflectance = 0.08,
			Pieces = {
				Body = { At = { 0, 0.95, 0.3 }, Size = { 1.85, 1.5, 2.3 }, Turn = { -8, 0, 0 } },
				Head = { At = { 0, 2.35, -0.72 }, Size = { 1.45, 1.38, 1.38 } },
				Beak = { Size = { 0.82, 0.2, 0.62 }, At = { 0, 2.12, -1.5 } },
			},
			Add = {
				{ Name = "Neck", Shape = "ell", At = { 0, 1.6, -0.52 }, Size = { 0.7, 1.05, 0.7 }, Role = "Body", Turn = { -18, 0, 0 } },
			},
			Anchors = { Top = { 0, 3.02, -0.72 }, Neck = { 0, 1.6, -0.52 } },
		},
		green_pond_frog = {
			Add = {
				{ Name = "EyeBump", Shape = "ell", At = { -0.5, 1.82, -0.55 }, Size = { 0.85, 0.8, 0.75 }, Role = "Body", Mirror = true },
			},
			Eyes = { Each = "EyeBump", Spread = 0.08, Lift = 0.12 },
		},
		green_moon_toad = {
			Add = {
				{ Name = "EyeBump", Shape = "ell", At = { -0.5, 1.82, -0.55 }, Size = { 0.85, 0.8, 0.75 }, Role = "Body", Mirror = true },
			},
			Eyes = { Each = "EyeBump", Spread = 0.08, Lift = 0.12 },
			Extras = { "crescent" },
		},
		green_firefly = {
			Roles = { Wing = "Glass" },
		},
		green_lotus_drake = {
			Roles = { Wing = "Accent" },
			Extras = { "lotus" },
			Add = {
				{ Name = "Horn", Shape = "ell", At = { -0.3, 2.98, -0.45 }, Size = { 0.16, 0.5, 0.16 }, Role = "Gold", Turn = { -30, 0, 12 }, Mirror = true },
				{ Name = "Spine", Shape = "ell", At = { 0, 1.72, 0.25 }, Size = { 0.12, 0.34, 0.3 }, Role = "Accent", Turn = { -20, 0, 0 } },
				{ Name = "Spine", Shape = "ell", At = { 0, 1.66, 0.7 }, Size = { 0.12, 0.3, 0.28 }, Role = "Accent", Turn = { -25, 0, 0 } },
				{ Name = "Spine", Shape = "ell", At = { 0, 1.5, 1.1 }, Size = { 0.1, 0.26, 0.24 }, Role = "Accent", Turn = { -35, 0, 0 } },
			},
			Pieces = {
				Snout = { At = { 0, 2.1, -1.38 }, Size = { 0.86, 0.56, 0.78 } },
				Nostril = { At = { -0.17, 2.24, -1.76 } },
			},
		},
	},
}
