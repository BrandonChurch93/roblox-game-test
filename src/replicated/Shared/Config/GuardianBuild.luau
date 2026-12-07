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

	-- Over the head, not the body: the head sits far forward of the root, and over the root the mark floated in open sky.
	-- A solid disc in the state's color under a Paper glyph: a Paper disc was lost against her white feathers.
	-- While she chases the mark grows and beats: at range a 68 px disc behind the tree was all the threat the getaway showed (G6.1 grab round 6).
	Mark = { Glyph = "alert", SizePx = 44, PadPx = 12, HeadLiftStuds = 2.5, MaxDistanceStuds = 220, ChaseColor = "Coral", AlertColor = "SunDeep", GlyphColor = "Paper", ChaseScale = 1.5, PulseHz = 2.4, PulseShare = 0.14 },
	Flash = { ColorHex = "#FF7A59", DiameterStuds = 7, AheadStuds = 6, Transparency = { 0.3, 0.8 }, PulseHz = 6 },
	-- A Coral outline while she chases, seen through trees: at night only her alert disc read (G6.1 grab round 5).
	ChaseOutline = { Color = "Coral", Transparency = 0.1 },
	InterpSeconds = 0.15,
	PoseSharpness = 10,
	SpeedSharpness = 6,
	CallMaxDistanceStuds = 140,
	-- Played flat for the player she chased when the chase ends without a bonk: the getaway had no payoff (G6.1 sound round 3).
	EscapeSound = "sparkle",
	-- Spin alone overshot: the slide rocked the body over onto its face toward the guardian. The hold keeps it on its back.
	-- KickStuds: the camera jolts down and springs back at the hit, so the bonk lands on the screen too (G6.1 grab round 6).
	Flop = { AwaySpeed = 28, UpSpeed = 26, SpinSpeed = 6, HoldResponsiveness = 18, HoldTorque = 10000000, KickStuds = 0.7, KickSeconds = 0.35 },

	Guardians = {
		mama_goose = {
			Name = "Mama Goose",
			-- The server measures a touch along her neck to this far ahead of her root: from the root alone the bonk came with her head already past the player.
			ReachStuds = 9,
			Call = "goose_honk",
			-- The honk starts the chase and the bonk ends it; the lunge between them was silent (G6.1 sound round 2).
			Lunge = "guardian_lunge",
			Colors = {
				Body = "#F2F0EB",
				Belly = "#F5C594",
				EyeWhite = "#FFF6E8",
				Wing = "#DAD5CC",
				Feather = "#8796B0",
				Beak = "#FF8A1A",
				BeakDark = "#D9621A",
				Mouth = "#8E3540",
				Tongue = "#FF7F96",
				Leg = "#FF8F2A",
				LegDark = "#E8741A",
				Ribbon = "#FF5C82",
				RibbonDark = "#E2406A",
			},
			Joints = {
				Body = { Pivot = { 0, 4.6, 0.6 } },
				Tail = { Pivot = { 0, 8.0, 4.4 }, Parent = "Body" },
				Wing = { Pivot = { -3.3, 8.6, -1.2 }, Parent = "Body", Mirror = true },
				Leg = { Pivot = { -2.2, 4.2, 0.7 }, Mirror = true },
				Neck = { Pivot = { 0, 8.8, -3.6 }, Parent = "Body" },
				Head = { Pivot = { 0, 14.4, -7.5 }, Parent = "Neck" },
				Jaw = { Pivot = { 0, 14.1, -12.81 }, Parent = "Head" },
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

				{ Joint = "Wing", Shape = "ell", At = { -4.6, 7.4, 1.2 }, Size = { 2.1, 5.2, 8.4 }, Turn = { -8, 0, 32 }, Color = "Wing", Mirror = true },
				{ Joint = "Wing", Shape = "ell", At = { -4.85, 8.4, 0.2 }, Size = { 1.7, 3.2, 6.0 }, Turn = { -8, 0, 40 }, Color = "Body", Mirror = true },
				{ Joint = "Wing", Shape = "ell", At = { -5.0, 7.6, 4.8 }, Size = { 0.9, 1.4, 3.6 }, Turn = { -8, 0, 32 }, Color = "Feather", Mirror = true },
				{ Joint = "Wing", Shape = "ell", At = { -4.9, 6.7, 4.5 }, Size = { 0.9, 1.4, 3.6 }, Turn = { -18, 0, 32 }, Color = "Feather", Mirror = true },
				{ Joint = "Wing", Shape = "ell", At = { -4.8, 5.8, 4.0 }, Size = { 0.9, 1.4, 3.4 }, Turn = { -28, 0, 32 }, Color = "Feather", Mirror = true },

				{ Joint = "Leg", Shape = "ell", At = { -2.23, 2.05, 0.4 }, Size = { 1.5, 3.9, 1.5 }, Turn = { -8, 0, 0 }, Color = "Leg", Mirror = true },
				{ Joint = "Leg", Shape = "ell", At = { -2.25, 0.28, -1.2 }, Size = { 3.0, 0.5, 3.4 }, Color = "Leg", Mirror = true },
				{ Joint = "Leg", Shape = "ell", At = { -3.25, 0.28, -2.6 }, Size = { 0.85, 0.45, 2.0 }, Turn = { 0, 24, 0 }, Color = "LegDark", Mirror = true },
				{ Joint = "Leg", Shape = "ell", At = { -2.25, 0.28, -3.0 }, Size = { 0.85, 0.45, 2.0 }, Color = "LegDark", Mirror = true },
				{ Joint = "Leg", Shape = "ell", At = { -1.25, 0.28, -2.6 }, Size = { 0.85, 0.45, 2.0 }, Turn = { 0, -24, 0 }, Color = "LegDark", Mirror = true },

				{ Joint = "Neck", Shape = "ell", At = { 0, 9.2, -3.4 }, Size = { 4.0, 3.6, 3.8 }, Color = "Body" },
				{ Joint = "Neck", Shape = "ell", At = { 0, 10.4, -3.75 }, Size = { 3.15, 6.0, 3.2 }, Turn = { -11, 0, 0 }, Color = "Body" },
				{ Joint = "Neck", Shape = "ell", At = { 0, 11.65, -4.2 }, Size = { 3.1, 5.6, 3.1 }, Turn = { -22, 0, 0 }, Color = "Body" },
				{ Joint = "Neck", Shape = "ell", At = { 0, 12.9, -4.75 }, Size = { 3.05, 5.4, 2.95 }, Turn = { -34, 0, 0 }, Color = "Body" },
				{ Joint = "Neck", Shape = "ell", At = { 0, 13.7, -5.55 }, Size = { 3.0, 4.8, 2.85 }, Turn = { -52, 0, 0 }, Color = "Body" },
				{ Joint = "Neck", Shape = "ell", At = { 0, 14.25, -6.5 }, Size = { 3.0, 4.4, 2.8 }, Turn = { -70, 0, 0 }, Color = "Body" },
				{ Joint = "Neck", Shape = "ell", At = { 0, 11.0, -3.95 }, Size = { 3.12, 5.0, 3.15 }, Turn = { -16, 0, 0 }, Color = "Body" },
				{ Joint = "Neck", Shape = "ell", At = { 0, 12.28, -4.45 }, Size = { 3.08, 5.0, 3.0 }, Turn = { -28, 0, 0 }, Color = "Body" },
				{ Joint = "Neck", Shape = "ell", At = { 0, 13.3, -5.1 }, Size = { 3.02, 4.6, 2.9 }, Turn = { -43, 0, 0 }, Color = "Body" },
				{ Joint = "Neck", Shape = "ell", At = { 0, 14.0, -6.0 }, Size = { 3.0, 4.4, 2.82 }, Turn = { -61, 0, 0 }, Color = "Body" },
				{ Joint = "Neck", Shape = "ring", At = { 0, 10.9, -3.85 }, Radius = 1.75, Count = 16, Size = { 1.6, 0.85, 0.6 }, Turn = { -14, 0, 0 }, Color = "Ribbon" },
				{ Joint = "Neck", Shape = "ball", At = { 0, 10.75, -5.7 }, Size = { 1.7 }, Color = "RibbonDark" },
				{ Joint = "Neck", Shape = "ell", At = { -1.65, 11.05, -5.8 }, Size = { 3.0, 2.0, 1.0 }, Turn = { 0, -18, -22 }, Color = "Ribbon", Mirror = true },
				{ Joint = "Neck", Shape = "ell", At = { -0.65, 9.4, -5.65 }, Size = { 0.9, 2.3, 0.8 }, Turn = { 0, 0, 14 }, Color = "RibbonDark", Mirror = true },

				{ Joint = "Head", Shape = "ell", At = { 0, 15.11, -10.21 }, Size = { 5.19, 4.72, 6.84 }, Color = "Body" },
				{ Joint = "Head", Shape = "ell", At = { 0, 14.66, -13.4 }, Size = { 2.5, 1.8, 2.7 }, Color = "Beak" },
				{ Joint = "Head", Shape = "ell", At = { 0, 14.6, -14.85 }, Size = { 1.55, 1.0, 4.7 }, Turn = { 5, 0, 0 }, Color = "Beak" },
				{ Joint = "Head", Shape = "ell", At = { 0, 14.7, -16.95 }, Size = { 0.78, 0.38, 0.8 }, Turn = { 6, 0, 0 }, Color = "BeakDark" },
				{ Joint = "Head", Shape = "ell", At = { 0, 14.28, -14.58 }, Size = { 1.24, 0.41, 2.83 }, Color = "Mouth" },
				{ Joint = "Head", Shape = "ell", At = { 0, 14.16, -14.34 }, Size = { 0.89, 0.33, 1.89 }, Color = "Tongue" },
				{ Joint = "Head", Shape = "ell", At = { -2.1, 15.4, -11.69 }, Size = { 1.36, 1.3, 0.73 }, Turn = { 0, 28, 0 }, Color = "EyeWhite", Mirror = true },
				{ Joint = "Head", Shape = "ell", At = { -2.31, 15.32, -12.03 }, Size = { 0.73, 0.85, 0.47 }, Turn = { 0, 28, 0 }, Color = "Shade", Mirror = true },
				{ Joint = "Head", Shape = "ball", At = { -2.36, 15.52, -12.2 }, Size = { 0.26 }, Color = "Paper", Mirror = true },
				{ Joint = "Head", Shape = "ell", At = { -1.6, 15.82, -11.95 }, Size = { 1.65, 0.66, 1.1 }, Turn = { -25, 26, -28 }, Color = "Shade", Mirror = true },

				{ Joint = "Jaw", Shape = "ell", At = { 0, 13.75, -14.6 }, Size = { 1.4, 0.62, 3.8 }, Turn = { -6, 0, 0 }, Color = "Beak" },
			},
			Motion = {
				Idle = { StepHz = 0.9, BobStuds = 0.12, NeckSwayDeg = 6, HeadTiltDeg = 6, NeckForwardDeg = -26, HeadUpDeg = 18, WingOutDeg = 28, JawOpenDeg = 6, StanceDeg = 9 },
				Walk = { StepHz = 1.7, LegSwingDeg = 22, WaddleDeg = 7, BobStuds = 0.25 },
				Run = { StepHz = 3.2, LegSwingDeg = 38, WaddleDeg = 10, BobStuds = 0.5, NeckForwardDeg = -46, HeadUpDeg = 34, WingOutDeg = 62, WingFlapDeg = 26, LeanDeg = -16 },
				Alert = { NeckUpDeg = -24, HeadUpDeg = 18, WingOutDeg = 42 },
				Windup = { CrouchStuds = 1.2, NeckBackDeg = 25, WingOutDeg = 40 },
				Celebrate = { HopStuds = 1.2, HopHz = 2.2, WingOutDeg = 70, WingFlapDeg = 40, FlapHz = 5, NeckUpDeg = 10, HeadUpDeg = 12 },
				-- The bonk itself: a hard peck down at the player before the celebrate hop, so the hit has a swing.
				Peck = { Seconds = 0.35, NeckDownDeg = -72, HeadDownDeg = -30, WingOutDeg = 75, LeanDeg = -14 },
				JawOpenDeg = 28,
				HonkSeconds = 0.6,
				RunSpeedShare = 0.5,
				TurnPerSecondDeg = 360,
			},
		},
	},
}
