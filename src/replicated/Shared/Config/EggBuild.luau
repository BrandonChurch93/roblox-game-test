--!nonstrict
-- Constants for the code built eggs. Each value lives here once; read it from this module, never retype it.
-- Nonstrict on purpose: kinds differ in shape, so strict inference would flag valid data.
-- Egg frame: ground at y 0 (the nest's EggPoint), the shell sunk SinkStuds into the straw. A point on the shell is a yaw (0 toward +z, 90 toward +x) and a pitch (up from level).
-- Each look's Body and Speckle name a district palette color; BodyHex and SpeckleHex are fixed colors. SpeckleCount and SpeckleScale change the shared speckle set for one look.
-- Bands are rings of balls round the shell at a pitch, Count to a ring, turned by YawOffset. A Belt is a flat ring round the middle, OverhangStuds proud of the shell, tipped by TiltDeg.
-- Crown pieces are ellipsoids placed from the top of the shell. Lumps are balls of the shell's own color and material at a yaw and pitch, sunk LumpSinkShare of their size, so each kind has its own outline.
-- A Skin is a faint Neon shell just outside the body: it keeps a warm body warm on its shaded side, where the cool world ambient would turn it olive.
-- A light sits inside the shell and lights what is around the egg; with LiftStuds it sits that far above the top and lights the egg itself.
return {
	Folder = "Eggs",
	Districts = { "green" },
	Kinds = { "Day", "Night", "Golden", "Meteor" },

	Shell = { Width = 2.0, Height = 3.0, SinkStuds = 0.25 },
	Carry = { Scale = 0.5, Joint = "UpperTorso", ForwardStuds = 1.3, UpStuds = -0.25, StackStuds = 1.35, LeanDeg = 8, Pose = { ShoulderDeg = 38, InwardDeg = 36, ElbowDeg = 50 } },
	Incubator = {
		Scale = 0.5,
		DropStuds = 0.4,
		WobbleDeg = { 2, 16 },
		WobbleHz = { 0.8, 3 },
		ReadyHopStuds = 0.3,
		ReadyHopHz = 1.4,
		Ring = { SizePx = 62, PadPx = 6, LiftStuds = 2.1, MaxDistanceStuds = 70, Color = "Teal", ReadyColor = "Mint", Fill = "Paper", Track = "Sand" },
	},
	Shine = { Yaw = 200, Pitch = 38, Size = { 0.42, 0.66, 0.08 }, Transparency = 0.3, Role = "Paper" },
	Speckles = { Count = 11, YawStep = 137.5, PitchMin = -4, PitchMax = 64, Size = { 0.46, 0.4, 0.1 }, Shrink = 0.45, SinkStuds = 0.02 },

	Looks = {
		Day = {
			Body = "Primary",
			Speckle = "Secondary",
			Material = "SmoothPlastic",
			Reflectance = 0,
			Shine = true,
			Crown = {
				{ At = { 0, 0.1, 0 }, Size = { 0.13, 0.42, 0.13 }, ColorHex = "#3E8E4F" },
				{ At = { -0.24, 0.3, 0 }, Size = { 0.5, 0.15, 0.28 }, Turn = { 0, 0, 28 }, ColorHex = "#A6E35A" },
				{ At = { 0.24, 0.3, 0 }, Size = { 0.5, 0.15, 0.28 }, Turn = { 0, 0, -28 }, ColorHex = "#A6E35A" },
			},
		},
		Night = {
			BodyHex = "#3A3F9E",
			SpeckleHex = "#CFF3FF",
			Belt = { Studs = 0.06, OverhangStuds = 0.55, ColorHex = "#9FD8FF", TiltDeg = 18, Glow = true, Transparency = 0.25 },
			SpeckleGlow = true,
			SpeckleCount = 16,
			SpeckleScale = 0.45,
			Material = "SmoothPlastic",
			Reflectance = 0,
			Shine = true,
			Light = { Range = 10, Brightness = 1.4 },
			Sparkle = { Rate = 1.5, Lifetime = { 1.6, 2.4 }, Speed = { 0.2, 0.5 }, Size = { 0.35, 0 } },
		},
		Golden = {
			BodyHex = "#F7C548",
			Material = "SmoothPlastic",
			Reflectance = 0,
			Skin = { ColorHex = "#F0A020", Transparency = 0.84, GrowStuds = 0.04 },
			Belt = { Studs = 0.36, OverhangStuds = 0.04, ColorHex = "#E0960A" },
			Bands = {
				{ Pitch = 0, Count = 14, Studs = 0.24, ColorHex = "#FFF1B0", Glow = true },
			},
			Light = { Range = 9, Brightness = 2, LiftStuds = 1.1 },
			Sparkle = { Rate = 6, Lifetime = { 0.8, 1.4 }, Speed = { 0.6, 1.4 }, Size = { 0.3, 0 } },
			Shaft = { Count = 3, HeightStuds = 70, LeanDeg = 14, Width = { 1.4, 2.8 }, Transparency = { 0.25, 0.7, 1 }, ColorHex = "#FFC21A", SpinSeconds = 6 },
		},
		Meteor = {
			BodyHex = "#3B3F4A",
			Material = "Basalt",
			Reflectance = 0,
			Cracks = "Accent",
			Lumps = {
				{ Yaw = 30, Pitch = 8, Studs = 0.55 },
				{ Yaw = 230, Pitch = 22, Studs = 0.45 },
				{ Yaw = 130, Pitch = -4, Studs = 0.6 },
			},
			Light = { Range = 9, Brightness = 1.6 },
			Sparkle = { Rate = 3, Lifetime = { 1, 1.8 }, Speed = { 0.4, 0.9 }, Size = { 0.22, 0 } },
			Smoke = { Rate = 30, Lifetime = { 1.2, 2 }, Speed = { 1, 2 }, Size = { 1.2, 2.6 }, ColorHex = "#5A5E68", Transparency = 0.3 },
		},
	},

	-- Glowing cracks walk the shell in short straight steps from a start point, turning by Zig each step (sign alternating) around a Heading (0 up the shell, 90 toward rising yaw), and thin out by CrackTaper along the way.
	Cracks = {
		{ Yaw = 180, Pitch = 66, Heading = 170, Steps = 6, Zig = 28 },
		{ Yaw = 300, Pitch = 66, Heading = 190, Steps = 6, Zig = 30 },
		{ Yaw = 60, Pitch = 66, Heading = 165, Steps = 6, Zig = 28 },
		{ Yaw = 200, Pitch = 18, Heading = 120, Steps = 3, Zig = 30 },
		{ Yaw = 330, Pitch = 12, Heading = 225, Steps = 3, Zig = 30 },
		{ Yaw = 95, Pitch = 20, Heading = 140, Steps = 3, Zig = 30 },
	},
	LumpSinkShare = 0.3,
	CrackStepDeg = 13,
	CrackTaper = 0.55,
	CrackStuds = { 0.17, 0.06 },
	CrackSinkStuds = 0.01,

	Texture = "rbxasset://textures/particles/sparkles_main.dds",
	SmokeTexture = "rbxasset://textures/particles/smoke_main.dds",
	ParticleLightEmission = 0.6,
	VfxHeightShare = 0.5,
}
