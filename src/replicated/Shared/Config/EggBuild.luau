--!nonstrict
-- Constants for the code built eggs. Each value lives here once; read it from this module, never retype it.
-- Nonstrict on purpose: kinds differ in shape, so strict inference would flag valid data.
return {
	Folder = "Eggs",
	Districts = { "green" },
	Kinds = { "Day", "Night", "Golden", "Meteor" },

	Shell = { Width = 2.2, Height = 2.9, SinkStuds = 0.25 },
	ShineRole = "Paper",
	Shine = { Yaw = -35, Pitch = 38, Size = { 0.42, 0.62, 0.08 }, Transparency = 0.35 },
	Speckles = { Count = 10, YawStep = 137.5, PitchMin = -25, PitchMax = 62, Size = { 0.46, 0.4, 0.1 }, Shrink = 0.45 },

	Looks = {
		Day = { Body = "Primary", Speckle = "Secondary", Material = "SmoothPlastic", Reflectance = 0.05 },
		Night = {
			Body = "Primary",
			Darken = 0.5,
			Speckle = "Secondary",
			SpeckleGlow = true,
			Material = "SmoothPlastic",
			Reflectance = 0.1,
			Light = { Range = 10, Brightness = 1.4, Role = "Speckle" },
			Sparkle = { Rate = 1.5, Lifetime = { 1.6, 2.4 }, Speed = { 0.2, 0.5 }, Size = { 0.35, 0 }, Spread = 180, Role = "Speckle" },
		},
		Golden = {
			BodyHex = "#FFC21A",
			SpeckleHex = "#FFF1B0",
			Material = "Foil",
			Reflectance = 0.2,
			Light = { Range = 16, Brightness = 2, Role = "Speckle" },
			Sparkle = { Rate = 6, Lifetime = { 0.8, 1.4 }, Speed = { 0.6, 1.4 }, Size = { 0.3, 0 }, Spread = 180, Role = "Speckle" },
			Beam = { HeightStuds = 60, WidthStuds = 1.1, ThickStuds = 0.15, Blades = 2, Transparency = 0.35, ColorHex = "#FFE48A", SpinSeconds = 6 },
		},
		Meteor = {
			BodyHex = "#3B3F4A",
			Material = "Basalt",
			Reflectance = 0,
			Cracks = "Accent",
			Light = { Range = 9, Brightness = 1.6, Role = "Crack" },
			Smoke = { Rate = 30, Lifetime = { 1.2, 2 }, Speed = { 1, 2 }, Size = { 1.2, 2.6 }, Spread = 25, ColorHex = "#5A5E68", Transparency = 0.3 },
		},
	},

	-- Glowing cracks laid on the shell: where each sits (yaw, pitch), how long and thick it is, and its tilt about the normal.
	Cracks = {
		{ Yaw = 0, Pitch = 20, Length = 1.3, Roll = 25 },
		{ Yaw = 18, Pitch = -5, Length = 0.9, Roll = -40 },
		{ Yaw = -30, Pitch = 45, Length = 1, Roll = 70 },
		{ Yaw = 70, Pitch = 10, Length = 1.2, Roll = 10 },
		{ Yaw = 120, Pitch = 35, Length = 1, Roll = -30 },
		{ Yaw = 180, Pitch = 5, Length = 1.3, Roll = 45 },
		{ Yaw = 200, Pitch = 40, Length = 0.8, Roll = -60 },
		{ Yaw = 250, Pitch = -10, Length = 1.1, Roll = 15 },
		{ Yaw = 300, Pitch = 25, Length = 1.2, Roll = -20 },
	},
	CrackStuds = { 0.16, 0.06 },

	Texture = "rbxasset://textures/particles/sparkles_main.dds",
	SmokeTexture = "rbxasset://textures/particles/smoke_main.dds",
}
