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
				Body = "#F0EADF",
				Belly = "#F9E3B4",
				Wing = "#BDB8B0",
				Feather = "#8C867D",
				Beak = "#FF8A1A",
				BeakDark = "#D9621A",
				Mouth = "#8E3540",
				Tongue = "#FF7F96",
				Blush = "#FF9DB0",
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
				Head = { Pivot = { 0, 12.8, -7.1 }, Parent = "Neck" },
				Jaw = { Pivot = { 0, 12.55, -11.6 }, Parent = "Head" },
			},
			Pieces = {
				{ Joint = "Body", Shape = "ell", At = { 0, 6.6, 0.8 }, Size = { 7.6, 6.2, 9.8 }, Color = "Body" },
				{ Joint = "Body", Shape = "ell", At = { 0, 5.3, -0.2 }, Size = { 6.8, 4.6, 7.6 }, Color = "Belly" },
				{ Joint = "Body", Shape = "ell", At = { 0, 7.3, -3.2 }, Size = { 6.4, 6.2, 5.0 }, Color = "Belly" },
				{ Joint = "Body", Shape = "ell", At = { 0, 9.2, 1.6 }, Size = { 5.2, 2.2, 6.4 }, Color = "Body" },
				{ Joint = "Body", Shape = "ell", At = { -1.6, 9.5, 3.6 }, Size = { 1.8, 1.0, 2.2 }, Turn = { -10, 0, 0 }, Color = "Feather", Mirror = true },
				{ Joint = "Body", Shape = "ell", At = { 0, 9.9, 2.4 }, Size = { 2.0, 1.0, 2.4 }, Turn = { -10, 0, 0 }, Color = "Feather" },

				{ Joint = "Tail", Shape = "ell", At = { 0, 8.4, 5.6 }, Size = { 3.6, 2.4, 3.4 }, Turn = { -28, 0, 0 }, Color = "Body" },
				{ Joint = "Tail", Shape = "ell", At = { 0, 9.6, 7.1 }, Size = { 1.5, 0.5, 3.0 }, Turn = { -35, 0, 0 }, Color = "Feather" },
				{ Joint = "Tail", Shape = "ell", At = { -1.0, 9.4, 6.9 }, Size = { 1.4, 0.5, 2.8 }, Turn = { -35, 22, 0 }, Color = "Feather", Mirror = true },

				{ Joint = "Wing", Shape = "ell", At = { -4.6, 7.4, 1.0 }, Size = { 1.3, 4.4, 7.4 }, Turn = { -8, 0, 32 }, Color = "Wing", Mirror = true },
				{ Joint = "Wing", Shape = "ell", At = { -4.1, 8.6, -0.6 }, Size = { 1.4, 2.4, 4.0 }, Turn = { -8, 0, 32 }, Color = "Wing", Mirror = true },
				{ Joint = "Wing", Shape = "ell", At = { -5.0, 7.6, 4.8 }, Size = { 0.9, 1.4, 3.6 }, Turn = { -8, 0, 32 }, Color = "Feather", Mirror = true },
				{ Joint = "Wing", Shape = "ell", At = { -4.9, 6.7, 4.5 }, Size = { 0.9, 1.4, 3.6 }, Turn = { -18, 0, 32 }, Color = "Feather", Mirror = true },
				{ Joint = "Wing", Shape = "ell", At = { -4.8, 5.8, 4.0 }, Size = { 0.9, 1.4, 3.4 }, Turn = { -28, 0, 32 }, Color = "Feather", Mirror = true },

				{ Joint = "Leg", Shape = "ell", At = { -1.9, 3.9, 0.8 }, Size = { 2.4, 2.4, 2.6 }, Color = "Body", Mirror = true },
				{ Joint = "Leg", Shape = "rod", From = { -1.9, 3.2, 0.6 }, To = { -1.95, 0.6, 0.2 }, Size = { 1.3 }, Color = "Leg", Mirror = true },
				{ Joint = "Leg", Shape = "ell", At = { -1.95, 0.28, -1.2 }, Size = { 3.0, 0.5, 3.4 }, Color = "Leg", Mirror = true },
				{ Joint = "Leg", Shape = "ell", At = { -2.95, 0.28, -2.6 }, Size = { 0.85, 0.45, 2.0 }, Turn = { 0, 24, 0 }, Color = "LegDark", Mirror = true },
				{ Joint = "Leg", Shape = "ell", At = { -1.95, 0.28, -3.0 }, Size = { 0.85, 0.45, 2.0 }, Color = "LegDark", Mirror = true },
				{ Joint = "Leg", Shape = "ell", At = { -0.95, 0.28, -2.6 }, Size = { 0.85, 0.45, 2.0 }, Turn = { 0, -24, 0 }, Color = "LegDark", Mirror = true },

				{ Joint = "Neck", Shape = "ball", At = { 0, 9.2, -3.6 }, Size = { 3.6 }, Color = "Body" },
				{ Joint = "Neck", Shape = "rod", From = { 0, 9.2, -3.6 }, To = { 0, 10.6, -4.2 }, Size = { 3.3 }, Color = "Body" },
				{ Joint = "Neck", Shape = "ball", At = { 0, 10.6, -4.2 }, Size = { 3.3 }, Color = "Body" },
				{ Joint = "Neck", Shape = "rod", From = { 0, 10.6, -4.2 }, To = { 0, 11.7, -4.9 }, Size = { 3.05 }, Color = "Body" },
				{ Joint = "Neck", Shape = "ball", At = { 0, 11.7, -4.9 }, Size = { 3.05 }, Color = "Body" },
				{ Joint = "Neck", Shape = "rod", From = { 0, 11.7, -4.9 }, To = { 0, 12.4, -5.9 }, Size = { 2.9 }, Color = "Body" },
				{ Joint = "Neck", Shape = "ball", At = { 0, 12.4, -5.9 }, Size = { 2.9 }, Color = "Body" },
				{ Joint = "Neck", Shape = "rod", From = { 0, 12.4, -5.9 }, To = { 0, 12.8, -7.1 }, Size = { 2.8 }, Color = "Body" },
				{ Joint = "Neck", Shape = "ball", At = { 0, 12.8, -7.1 }, Size = { 2.8 }, Color = "Body" },
				{ Joint = "Neck", Shape = "ring", At = { 0, 10.6, -4.2 }, Radius = 1.75, Count = 10, Size = { 1.35, 1.05, 0.8 }, Color = "Ribbon" },
				{ Joint = "Neck", Shape = "ball", At = { 0, 10.5, -6.0 }, Size = { 1.35 }, Color = "RibbonDark" },
				{ Joint = "Neck", Shape = "ell", At = { -1.25, 10.8, -6.05 }, Size = { 2.3, 1.5, 1.2 }, Turn = { 0, 0, -22 }, Color = "Ribbon", Mirror = true },
				{ Joint = "Neck", Shape = "ell", At = { -0.5, 9.45, -5.95 }, Size = { 0.65, 1.7, 0.6 }, Turn = { 0, 0, 14 }, Color = "RibbonDark", Mirror = true },

				{ Joint = "Head", Shape = "ell", At = { 0, 13.4, -9.4 }, Size = { 5.0, 4.5, 6.4 }, Color = "Body" },
				{ Joint = "Head", Shape = "ell", At = { 0, 13.05, -12.4 }, Size = { 2.8, 1.3, 2.2 }, Color = "Beak" },
				{ Joint = "Head", Shape = "ell", At = { 0, 13.0, -13.6 }, Size = { 2.3, 0.95, 4.4 }, Turn = { 6, 0, 0 }, Color = "Beak" },
				{ Joint = "Head", Shape = "ball", At = { 0, 13.75, -12.45 }, Size = { 0.95 }, Color = "BeakDark" },
				{ Joint = "Head", Shape = "ell", At = { 0, 12.85, -13.0 }, Size = { 1.7, 0.45, 3.0 }, Color = "Mouth" },
				{ Joint = "Head", Shape = "ell", At = { 0, 12.72, -12.8 }, Size = { 1.1, 0.3, 1.8 }, Color = "Tongue" },
				{ Joint = "Head", Shape = "ell", At = { -1.45, 13.7, -11.95 }, Size = { 1.25, 1.5, 0.7 }, Turn = { 0, 30, 0 }, Color = "Shade", Mirror = true },
				{ Joint = "Head", Shape = "ball", At = { -1.25, 14.05, -12.4 }, Size = { 0.5 }, Color = "Paper", Mirror = true },
				{ Joint = "Head", Shape = "ell", At = { -1.15, 14.55, -11.75 }, Size = { 1.8, 0.6, 1.3 }, Turn = { 0, 28, -24 }, Color = "Shade", Mirror = true },
				{ Joint = "Head", Shape = "ell", At = { -1.85, 12.9, -11.5 }, Size = { 0.95, 0.55, 0.3 }, Turn = { 0, 40, 0 }, Color = "Blush", Mirror = true },

				{ Joint = "Jaw", Shape = "ell", At = { 0, 12.1, -13.1 }, Size = { 2.0, 0.6, 3.8 }, Turn = { -14, 0, 0 }, Color = "Beak" },
			},
			Motion = {
				Idle = { StepHz = 0.9, BobStuds = 0.12, NeckSwayDeg = 6, HeadTiltDeg = 8 },
				Walk = { StepHz = 1.7, LegSwingDeg = 22, WaddleDeg = 7, BobStuds = 0.25 },
				Run = { StepHz = 3.2, LegSwingDeg = 38, WaddleDeg = 10, BobStuds = 0.5, NeckForwardDeg = -32, HeadUpDeg = 28, WingOutDeg = 55, WingFlapDeg = 22, LeanDeg = -8 },
				Alert = { NeckUpDeg = -14, HeadUpDeg = 12, WingOutDeg = 30 },
				Windup = { CrouchStuds = 1.2, NeckBackDeg = 25, WingOutDeg = 40 },
				Celebrate = { HopStuds = 1.2, HopHz = 2.2, WingOutDeg = 70, WingFlapDeg = 40, FlapHz = 5, NeckUpDeg = 10, HeadUpDeg = 12 },
				JawOpenDeg = 28,
				HonkSeconds = 0.6,
				RunSpeedShare = 0.5,
				TurnPerSecondDeg = 360,
			},
		},
	},
}
