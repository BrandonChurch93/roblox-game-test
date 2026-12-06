--!nonstrict
-- Constants for the code built eggs. Each value lives here once; read it from this module, never retype it.
-- Nonstrict on purpose: kinds differ in shape, so strict inference would flag valid data.
-- Egg frame: ground at y 0 (the nest's EggPoint), the shell sunk SinkStuds into the straw. A point on the shell is a yaw (0 toward +z, 90 toward +x) and a pitch (up from level).
-- Each look's Body and Speckle name a district palette color; BodyHex and SpeckleHex are fixed colors. Darken scales the body color's brightness.
return {
	Folder = "Eggs",
	Districts = { "green" },
	Kinds = { "Day", "Night", "Golden", "Meteor" },

	Shell = { Width = 2.1, Height = 3.0, SinkStuds = 0.25 },
	-- A wider, flatter ellipsoid low in the shell swells the bottom so the top reads narrower, like an egg and not a ball. Its radii and drop are shares of the shell's.
	Base = { WidthShare = 1.08, HeightShare = 0.62, DropShare = 0.4 },
	Shine = { Yaw = 200, Pitch = 38, Size = { 0.42, 0.66, 0.08 }, Transparency = 0.3, Role = "Paper" },
	Speckles = { Count = 11, YawStep = 137.5, PitchMin = -4, PitchMax = 64, Size = { 0.46, 0.4, 0.1 }, Shrink = 0.45, SinkStuds = 0.02 },

	Looks = {
		Day = { Body = "Primary", Speckle = "Secondary", Material = "SmoothPlastic", Reflectance = 0.05, Shine = true, Taper = true },
		Night = {
			Taper = true,
			Body = "Primary",
			Darken = 0.5,
			Speckle = "Secondary",
			SpeckleGlow = true,
			Material = "SmoothPlastic",
			Reflectance = 0.1,
			Shine = true,
			Light = { Range = 10, Brightness = 1.4 },
			Sparkle = { Rate = 1.5, Lifetime = { 1.6, 2.4 }, Speed = { 0.2, 0.5 }, Size = { 0.35, 0 } },
		},
		Golden = {
			Taper = true,
			BodyHex = "#FFC21A",
			SpeckleHex = "#FFF1B0",
			Material = "Foil",
			Reflectance = 0.2,
			Shine = true,
			Light = { Range = 16, Brightness = 2 },
			Sparkle = { Rate = 6, Lifetime = { 0.8, 1.4 }, Speed = { 0.6, 1.4 }, Size = { 0.3, 0 } },
			Shaft = { Count = 3, HeightStuds = 70, LeanDeg = 14, Width = { 1.6, 3.2 }, Transparency = { 0.25, 1 }, ColorHex = "#FFE48A", SpinSeconds = 6 },
		},
		Meteor = {
			BodyHex = "#3B3F4A",
			Material = "Basalt",
			Reflectance = 0,
			Cracks = "Accent",
			Light = { Range = 9, Brightness = 1.6 },
			Smoke = { Rate = 30, Lifetime = { 1.2, 2 }, Speed = { 1, 2 }, Size = { 1.2, 2.6 }, ColorHex = "#5A5E68", Transparency = 0.3 },
		},
	},

	-- Glowing cracks walk the shell in short straight steps from a start point, turning by Zig each step (sign alternating) around a Heading (0 up the shell, 90 toward rising yaw).
	Cracks = {
		{ Yaw = 0, Pitch = 30, Heading = 160, Steps = 3, Zig = 35 },
		{ Yaw = 40, Pitch = -10, Heading = 20, Steps = 2, Zig = 40 },
		{ Yaw = 95, Pitch = 45, Heading = 200, Steps = 3, Zig = 30 },
		{ Yaw = 150, Pitch = 0, Heading = 70, Steps = 2, Zig = 45 },
		{ Yaw = 200, Pitch = 35, Heading = 150, Steps = 3, Zig = 35 },
		{ Yaw = 260, Pitch = -5, Heading = 30, Steps = 2, Zig = 40 },
		{ Yaw = 310, Pitch = 40, Heading = 190, Steps = 3, Zig = 30 },
	},
	CrackStepDeg = 20,
	CrackStuds = { 0.17, 0.06 },
	CrackSinkStuds = 0.01,

	Texture = "rbxasset://textures/particles/sparkles_main.dds",
	SmokeTexture = "rbxasset://textures/particles/smoke_main.dds",
	ParticleLightEmission = 0.6,
	VfxHeightShare = 0.5,
}
