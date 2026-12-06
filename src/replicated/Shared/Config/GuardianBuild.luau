--!nonstrict
-- Constants for the code built guardians. Each value lives here once; read it from this module, never retype it.
-- Nonstrict on purpose: pieces differ in shape, so strict inference would flag valid data.
-- Guardian frame: ground at y 0, front toward -z. A piece belongs to a joint; a joint turns around its Pivot and
-- follows its Parent (none means the root). A piece with Mirror is built again at -x; its joint gets "L" at -x and "R" at +x.
-- Shapes: ell (ellipsoid, Size), ball (Size[1]), box (Size), rod (From, To, Size[1]), ring (Count pieces on a
-- Radius around the y axis at At). Colors name a key of Colors, or Shade and Paper from the theme.
return {
	Folder = "Guardians",
	ByDistrict = { green = "mama_goose" },

	Mark = { Glyph = "alert", SizePx = 44, PadPx = 10, LiftStuds = 3, MaxDistanceStuds = 220, ChaseColor = "Coral", AlertColor = "SunDeep", Backing = "Paper" },
	Flash = { ColorHex = "#FF7A59", DiameterStuds = 7, AheadStuds = 6, Transparency = { 0.3, 0.8 }, PulseHz = 6 },
	InterpSeconds = 0.15,
	PoseSharpness = 10,
	SpeedSharpness = 6,
	CallMaxDistanceStuds = 140,
	Flop = { AwaySpeed = 28, UpSpeed = 26, SpinSpeed = 6 },

	Guardians = {
		mama_goose = {
			Name = "Mama Goose",
			Call = "goose_honk",
			Colors = {
				Body = "#F2EFE6",
				Belly = "#FBF8EF",
				Feather = "#E2DCCD",
				Beak = "#FF9A2E",
				BeakDark = "#E37A1E",
				Leg = "#FF8F2A",
				LegDark = "#E8741A",
				Ribbon = "#FF5C82",
				RibbonDark = "#E2406A",
			},
			Joints = {
				Body = { Pivot = { 0, 4.6, 0.6 } },
				Tail = { Pivot = { 0, 8.0, 4.4 }, Parent = "Body" },
				Wing = { Pivot = { -3.3, 8.6, -1.2 }, Parent = "Body", Mirror = true },
				Leg = { Pivot = { -1.9, 4.2, 0.7 }, Mirror = true },
				Neck = { Pivot = { 0, 8.8, -3.6 }, Parent = "Body" },
				Head = { Pivot = { 0, 13.8, -5.0 }, Parent = "Neck" },
				Jaw = { Pivot = { 0, 14.1, -6.9 }, Parent = "Head" },
			},
			Pieces = {
				{ Joint = "Body", Shape = "ell", At = { 0, 6.6, 0.8 }, Size = { 7.6, 6.2, 9.8 }, Color = "Body" },
				{ Joint = "Body", Shape = "ell", At = { 0, 5.3, -0.2 }, Size = { 6.8, 4.6, 7.6 }, Color = "Belly" },
				{ Joint = "Body", Shape = "ell", At = { 0, 7.6, -3.0 }, Size = { 5.6, 5.6, 4.2 }, Color = "Belly" },
				{ Joint = "Body", Shape = "ell", At = { 0, 9.2, 1.6 }, Size = { 5.2, 2.2, 6.4 }, Color = "Body" },
				{ Joint = "Body", Shape = "ell", At = { -1.6, 9.5, 3.6 }, Size = { 1.8, 1.0, 2.2 }, Turn = { -10, 0, 0 }, Color = "Feather", Mirror = true },
				{ Joint = "Body", Shape = "ell", At = { 0, 9.9, 2.4 }, Size = { 2.0, 1.0, 2.4 }, Turn = { -10, 0, 0 }, Color = "Feather" },

				{ Joint = "Tail", Shape = "ell", At = { 0, 8.4, 5.6 }, Size = { 3.6, 2.4, 3.4 }, Turn = { -28, 0, 0 }, Color = "Body" },
				{ Joint = "Tail", Shape = "ell", At = { 0, 9.4, 6.9 }, Size = { 2.4, 1.6, 2.2 }, Turn = { -40, 0, 0 }, Color = "Feather" },
				{ Joint = "Tail", Shape = "ell", At = { -1.0, 8.9, 6.4 }, Size = { 1.4, 1.2, 2.2 }, Turn = { -35, 0, -15 }, Color = "Feather", Mirror = true },

				{ Joint = "Wing", Shape = "ell", At = { -3.7, 7.2, 1.0 }, Size = { 1.3, 4.4, 7.4 }, Turn = { -8, 0, 6 }, Color = "Body", Mirror = true },
				{ Joint = "Wing", Shape = "ell", At = { -3.5, 8.4, -0.6 }, Size = { 1.4, 2.4, 4.0 }, Turn = { -8, 0, 6 }, Color = "Body", Mirror = true },
				{ Joint = "Wing", Shape = "ell", At = { -3.8, 7.4, 4.8 }, Size = { 0.9, 1.3, 3.4 }, Turn = { -8, 0, 6 }, Color = "Feather", Mirror = true },
				{ Joint = "Wing", Shape = "ell", At = { -3.8, 6.6, 4.5 }, Size = { 0.9, 1.3, 3.4 }, Turn = { -18, 0, 6 }, Color = "Feather", Mirror = true },
				{ Joint = "Wing", Shape = "ell", At = { -3.8, 5.8, 4.0 }, Size = { 0.9, 1.3, 3.2 }, Turn = { -28, 0, 6 }, Color = "Feather", Mirror = true },

				{ Joint = "Leg", Shape = "ell", At = { -1.9, 3.9, 0.8 }, Size = { 2.2, 2.2, 2.4 }, Color = "Body", Mirror = true },
				{ Joint = "Leg", Shape = "rod", From = { -1.9, 3.2, 0.6 }, To = { -1.95, 0.6, 0.2 }, Size = { 0.95 }, Color = "Leg", Mirror = true },
				{ Joint = "Leg", Shape = "ell", At = { -1.95, 0.28, -0.9 }, Size = { 2.6, 0.55, 3.0 }, Color = "Leg", Mirror = true },
				{ Joint = "Leg", Shape = "ell", At = { -2.85, 0.28, -2.0 }, Size = { 0.8, 0.5, 1.0 }, Color = "LegDark", Mirror = true },
				{ Joint = "Leg", Shape = "ell", At = { -1.95, 0.28, -2.35 }, Size = { 0.8, 0.5, 1.0 }, Color = "LegDark", Mirror = true },
				{ Joint = "Leg", Shape = "ell", At = { -1.05, 0.28, -2.0 }, Size = { 0.8, 0.5, 1.0 }, Color = "LegDark", Mirror = true },

				{ Joint = "Neck", Shape = "ell", At = { 0, 9.8, -3.9 }, Size = { 3.3, 3.9, 3.3 }, Color = "Body" },
				{ Joint = "Neck", Shape = "ell", At = { 0, 11.7, -4.5 }, Size = { 2.9, 3.7, 2.9 }, Turn = { -10, 0, 0 }, Color = "Body" },
				{ Joint = "Neck", Shape = "ell", At = { 0, 13.3, -4.9 }, Size = { 2.7, 2.9, 2.7 }, Color = "Body" },
				{ Joint = "Neck", Shape = "ring", At = { 0, 11.0, -4.4 }, Radius = 1.45, Count = 12, Size = { 1.0, 0.75, 0.6 }, Color = "Ribbon" },
				{ Joint = "Neck", Shape = "ball", At = { 0, 11.0, -6.0 }, Size = { 0.9 }, Color = "RibbonDark" },
				{ Joint = "Neck", Shape = "ell", At = { -1.0, 11.25, -6.05 }, Size = { 1.8, 1.15, 0.55 }, Turn = { 0, 0, -22 }, Color = "Ribbon", Mirror = true },
				{ Joint = "Neck", Shape = "ell", At = { -0.45, 10.1, -5.95 }, Size = { 0.5, 1.4, 0.3 }, Turn = { 0, 0, 14 }, Color = "RibbonDark", Mirror = true },

				{ Joint = "Head", Shape = "ell", At = { 0, 14.8, -5.4 }, Size = { 4.4, 3.9, 4.8 }, Color = "Body" },
				{ Joint = "Head", Shape = "ell", At = { 0, 16.9, -4.8 }, Size = { 0.55, 1.1, 0.55 }, Color = "Feather" },
				{ Joint = "Head", Shape = "ell", At = { -0.45, 16.7, -4.4 }, Size = { 0.55, 1.0, 0.55 }, Turn = { 0, 0, 25 }, Color = "Feather", Mirror = true },
				{ Joint = "Head", Shape = "ell", At = { 0, 14.4, -8.3 }, Size = { 2.1, 1.0, 3.0 }, Turn = { 6, 0, 0 }, Color = "Beak" },
				{ Joint = "Head", Shape = "ball", At = { 0, 14.3, -9.7 }, Size = { 0.65 }, Color = "BeakDark" },
				{ Joint = "Head", Shape = "ell", At = { -1.3, 15.2, -7.05 }, Size = { 0.95, 1.25, 0.5 }, Turn = { 0, 28, 0 }, Color = "Shade", Mirror = true },
				{ Joint = "Head", Shape = "ball", At = { -1.18, 15.55, -7.32 }, Size = { 0.34 }, Color = "Paper", Mirror = true },
				{ Joint = "Head", Shape = "box", At = { -1.25, 16.15, -7.0 }, Size = { 1.3, 0.32, 0.38 }, Turn = { 0, 28, -20 }, Color = "Shade", Mirror = true },

				{ Joint = "Jaw", Shape = "ell", At = { 0, 13.85, -8.0 }, Size = { 1.8, 0.6, 2.6 }, Turn = { -4, 0, 0 }, Color = "Beak" },
			},
			Motion = {
				Idle = { StepHz = 0.9, BobStuds = 0.12, NeckSwayDeg = 6, HeadTiltDeg = 8 },
				Walk = { StepHz = 1.7, LegSwingDeg = 22, WaddleDeg = 7, BobStuds = 0.25 },
				Run = { StepHz = 3.2, LegSwingDeg = 38, WaddleDeg = 10, BobStuds = 0.5, NeckForwardDeg = -42, HeadUpDeg = 34, WingOutDeg = 55, WingFlapDeg = 22, LeanDeg = -8 },
				Alert = { NeckUpDeg = 10, HeadUpDeg = -6, WingOutDeg = 18 },
				Windup = { CrouchStuds = 1.2, NeckBackDeg = 25, WingOutDeg = 40 },
				Celebrate = { HopStuds = 1.2, HopHz = 2.2, WingOutDeg = 70, WingFlapDeg = 40, FlapHz = 5 },
				JawOpenDeg = 28,
				HonkSeconds = 0.6,
				RunSpeedShare = 0.5,
				TurnPerSecondDeg = 360,
			},
		},
	},
}
