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

	Mark = { Glyph = "alert", SizeStuds = 3.2, LiftStuds = 3, ChaseColor = "Coral", AlertColor = "Sun" },
	FlashColor = "#FF7A59",
	FlashTransparency = { 0.35, 0.85 },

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
				Head = { Pivot = { 0, 13.6, -4.9 }, Parent = "Neck" },
				Jaw = { Pivot = { 0, 14.0, -6.4 }, Parent = "Head" },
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
				{ Joint = "Leg", Shape = "rod", From = { -1.9, 3.2, 0.6 }, To = { -1.95, 0.6, 0.2 }, Size = { 0.75 }, Color = "Leg", Mirror = true },
				{ Joint = "Leg", Shape = "ell", At = { -1.95, 0.28, -0.9 }, Size = { 2.6, 0.55, 3.0 }, Color = "Leg", Mirror = true },
				{ Joint = "Leg", Shape = "ell", At = { -2.85, 0.28, -2.0 }, Size = { 0.8, 0.5, 1.0 }, Color = "LegDark", Mirror = true },
				{ Joint = "Leg", Shape = "ell", At = { -1.95, 0.28, -2.35 }, Size = { 0.8, 0.5, 1.0 }, Color = "LegDark", Mirror = true },
				{ Joint = "Leg", Shape = "ell", At = { -1.05, 0.28, -2.0 }, Size = { 0.8, 0.5, 1.0 }, Color = "LegDark", Mirror = true },

				{ Joint = "Neck", Shape = "ell", At = { 0, 9.6, -3.9 }, Size = { 3.0, 3.4, 3.0 }, Color = "Body" },
				{ Joint = "Neck", Shape = "ell", At = { 0, 11.6, -4.5 }, Size = { 2.5, 3.4, 2.5 }, Turn = { -10, 0, 0 }, Color = "Body" },
				{ Joint = "Neck", Shape = "ell", At = { 0, 13.0, -4.8 }, Size = { 2.3, 2.4, 2.3 }, Color = "Body" },
				{ Joint = "Neck", Shape = "ring", At = { 0, 11.0, -4.4 }, Radius = 1.3, Count = 10, Size = { 0.9, 0.7, 0.5 }, Color = "Ribbon" },
				{ Joint = "Neck", Shape = "ball", At = { 0, 11.0, -5.85 }, Size = { 0.85 }, Color = "RibbonDark" },
				{ Joint = "Neck", Shape = "ell", At = { -0.95, 11.25, -5.9 }, Size = { 1.7, 1.1, 0.55 }, Turn = { 0, 0, -22 }, Color = "Ribbon", Mirror = true },
				{ Joint = "Neck", Shape = "ell", At = { -0.45, 10.1, -5.8 }, Size = { 0.5, 1.4, 0.3 }, Turn = { 0, 0, 14 }, Color = "RibbonDark", Mirror = true },

				{ Joint = "Head", Shape = "ell", At = { 0, 14.6, -5.2 }, Size = { 3.8, 3.4, 4.4 }, Color = "Body" },
				{ Joint = "Head", Shape = "ell", At = { 0, 16.3, -4.6 }, Size = { 0.5, 1.0, 0.5 }, Color = "Feather" },
				{ Joint = "Head", Shape = "ell", At = { -0.4, 16.1, -4.2 }, Size = { 0.5, 0.9, 0.5 }, Turn = { 0, 0, 25 }, Color = "Feather", Mirror = true },
				{ Joint = "Head", Shape = "ell", At = { 0, 14.25, -7.7 }, Size = { 1.9, 0.95, 3.0 }, Turn = { 6, 0, 0 }, Color = "Beak" },
				{ Joint = "Head", Shape = "ball", At = { 0, 14.15, -9.05 }, Size = { 0.6 }, Color = "BeakDark" },
				{ Joint = "Head", Shape = "ell", At = { -1.4, 15.05, -6.35 }, Size = { 0.72, 1.0, 0.45 }, Turn = { 0, 22, 0 }, Color = "Shade", Mirror = true },
				{ Joint = "Head", Shape = "ball", At = { -1.32, 15.3, -6.62 }, Size = { 0.28 }, Color = "Paper", Mirror = true },
				{ Joint = "Head", Shape = "box", At = { -1.3, 15.85, -6.4 }, Size = { 1.15, 0.3, 0.35 }, Turn = { 0, 22, -22 }, Color = "Shade", Mirror = true },

				{ Joint = "Jaw", Shape = "ell", At = { 0, 13.65, -7.4 }, Size = { 1.6, 0.55, 2.5 }, Turn = { -4, 0, 0 }, Color = "Beak" },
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
