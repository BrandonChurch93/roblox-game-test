--!nonstrict
-- Constants for the code built guardians. Each value lives here once; read it from this module, never retype it.
-- Nonstrict on purpose: pieces differ in shape, so strict inference would flag valid data.
-- Guardian frame: ground at y 0, front toward -z. A piece belongs to a joint; a joint turns around its Pivot and
-- follows its Parent (none means the root). A piece with Mirror is built again at -x; its joint gets "L" at -x and "R" at +x.
-- Shapes: ell (ellipsoid, Size), ball (Size[1]), box (Size), rod (From, To, Size[1]), ring (Count pieces on a
-- Radius around the y axis at At). Colors name a key of Colors, or Shade and Paper from the theme.
-- A piece on a mirrored joint without Mirror goes to the L joint at its own x; with Side = "R" it is flipped to the R joint only.
-- Joints the renderer poses: Body, Neck, Head, Jaw, Tail, WingL/R, LegL/R (front legs), HindL/R (back legs, opposite phase). A joint a guardian lacks is skipped.
-- Motion keys beyond the goose's: LegAxis "z" swings legs sideways; SideStepDeg turns the body off the travel line while it walks or chases;
-- Idle.NodDeg and NodHz nod the head; TailSwayDeg; Run.CrouchStuds and Windup.CrouchStuds lower the body only, legs stay planted;
-- Windup.WiggleDeg and WiggleHz sway the hips; Pounce lifts the whole body in an arc through the lunge; Peck.SwatDeg swings the right front leg,
-- or the joint Peck.SwatJoint names. Run.LiftStuds holds the body up while it chases (a glide). Alert.RearSeconds rears the body up by Alert.LeanDeg
-- and opens the jaw by Alert.JawOpenDeg, rising and settling over Alert.RiseSeconds. WaveDeg and WaveHz in Idle, Alert or Celebrate rock WingR
-- forward and back; WingFlapDeg and FlapHz in Idle or Alert flap the wings. TailAxis "x" swings the tail up and down. A piece may set Material
-- (an Enum.Material name) and Transparency. MarkLiftStuds lifts the alert mark from the head when the head carries a hat or ears.
-- Any guardian may set RaiseStuds; a variant names a Base and a Scale, and may set JointScales (GuardianSpecs); Escorts names the guardian on a district's posts after the first.
return {
	Folder = "Guardians",
	ByDistrict = {
		green = "mama_goose",
		boardwalk = "boss_crab",
		harbor = "captain_walrus",
		downtown = "big_tom",
		hills = "old_grizzly",
		neon = "lucky_cat_mech",
		skyport = "storm_eagle",
		ember = "magma_rex",
		cloud = "sky_whale",
	},
	Escorts = { cloud = "sky_whale_calf" },

	-- Over the head, not the body: the head sits far forward of the root, and over the root the mark floated in open sky.
	-- A solid disc in the state's color under a Paper glyph: a Paper disc was lost against her white feathers.
	-- While she chases the mark grows and beats: at range a 68 px disc behind the tree was all the threat the getaway showed (G6.1 grab round 6).
	Mark = { Glyph = "alert", SizePx = 44, PadPx = 12, HeadLiftStuds = 2.5, MaxDistanceStuds = 220, ChaseColor = "Coral", AlertColor = "SunDeep", GlyphColor = "Paper", ChaseScale = 1.5, PulseHz = 2.4, PulseShare = 0.14 },
	Flash = { ColorHex = "#FF7A59", DiameterStuds = 7, AheadStuds = 6, Transparency = { 0.3, 0.8 }, PulseHz = 3 },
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

		-- A wide red crab in sunglasses with one giant claw on its left. It scuttles sideways and snaps the claw when it calls.
		boss_crab = {
			Name = "Boss Crab",
			ReachStuds = 10,
			Call = "crab_click",
			Lunge = "guardian_lunge",
			Colors = {
				Shell = "#E8473A",
				ShellDark = "#C2352B",
				Spot = "#F57A64",
				Belly = "#FFC7A1",
				Leg = "#D9443A",
				LegTip = "#B8302A",
				Claw = "#EE4E3E",
				ClawInner = "#FFB59E",
				EyeWhite = "#FFF6E8",
				Lens = "#34405C",
				LensShine = "#9FE3FF",
				Mouth = "#8E3540",
			},
			Joints = {
				Body = { Pivot = { 0, 4.3, 0 } },
				Leg = { Pivot = { -5.6, 4.2, 0.4 }, Mirror = true },
				Wing = { Pivot = { -5.2, 5.2, -3.6 }, Parent = "Body", Mirror = true },
				Jaw = { Pivot = { -9.0, 9.1, -10.6 }, Parent = "Wing" },
				Head = { Pivot = { 0, 7.4, -3.4 }, Parent = "Body" },
			},
			-- Stood 1.2 higher on legs 0.85 thick, it read as a spider: a lower body on short, thick legs.
			Pieces = {
				{ Joint = "Body", Shape = "ell", At = { 0, 5.2, 0.4 }, Size = { 13, 5.6, 9.4 }, Color = "Shell" },
				{ Joint = "Body", Shape = "ell", At = { 0, 3.7, -0.6 }, Size = { 11, 3.4, 8.2 }, Color = "Belly" },
				{ Joint = "Body", Shape = "ell", At = { 0, 7.1, 0.8 }, Size = { 9.5, 2.4, 7 }, Color = "Shell" },
				{ Joint = "Body", Shape = "ball", At = { -2.6, 7.8, 1.4 }, Size = { 1.5 }, Color = "Spot", Mirror = true },
				{ Joint = "Body", Shape = "ball", At = { 0, 8.2, 2.6 }, Size = { 1.3 }, Color = "Spot" },
				{ Joint = "Body", Shape = "ball", At = { -1.3, 8.0, -0.9 }, Size = { 1.0 }, Color = "Spot", Mirror = true },
				{ Joint = "Body", Shape = "ball", At = { -5.2, 6.1, -2.9 }, Size = { 0.9 }, Color = "ShellDark", Mirror = true },
				{ Joint = "Body", Shape = "ball", At = { -3.2, 6.6, -4.0 }, Size = { 0.9 }, Color = "ShellDark", Mirror = true },
				{ Joint = "Body", Shape = "ell", At = { 0, 4.8, -4.45 }, Size = { 2.8, 0.8, 0.6 }, Turn = { -10, 0, 4 }, Color = "Mouth" },

				{ Joint = "Head", Shape = "rod", From = { -1.4, 7.1, -3.2 }, To = { -1.75, 9.4, -3.6 }, Size = { 0.75 }, Color = "Shell", Mirror = true },
				{ Joint = "Head", Shape = "ball", At = { -1.8, 9.7, -3.65 }, Size = { 1.7 }, Color = "EyeWhite", Mirror = true },
				{ Joint = "Head", Shape = "ell", At = { -1.85, 9.65, -4.35 }, Size = { 2.4, 1.8, 0.3 }, Color = "Shade", Mirror = true },
				{ Joint = "Head", Shape = "ell", At = { -1.85, 9.65, -4.45 }, Size = { 2.1, 1.5, 0.35 }, Color = "Lens", Mirror = true },
				{ Joint = "Head", Shape = "ell", At = { -2.3, 10.0, -4.66 }, Size = { 0.65, 0.3, 0.1 }, Turn = { 0, 0, 20 }, Color = "LensShine", Mirror = true },
				{ Joint = "Head", Shape = "box", At = { 0, 9.8, -4.45 }, Size = { 1.4, 0.28, 0.28 }, Color = "Shade" },
				{ Joint = "Head", Shape = "ell", At = { -1.85, 10.85, -3.95 }, Size = { 1.7, 0.38, 0.45 }, Turn = { 0, 0, -12 }, Color = "ShellDark", Mirror = true },

				{ Joint = "Leg", Shape = "rod", From = { -5.4, 4.4, -1.6 }, To = { -8.6, 6.0, -2.0 }, Size = { 1.35 }, Color = "Leg", Mirror = true },
				{ Joint = "Leg", Shape = "ball", At = { -8.6, 6.0, -2.0 }, Size = { 1.6 }, Color = "Leg", Mirror = true },
				{ Joint = "Leg", Shape = "rod", From = { -8.6, 6.0, -2.0 }, To = { -9.4, 0.6, -2.6 }, Size = { 1.15 }, Color = "Leg", Mirror = true },
				{ Joint = "Leg", Shape = "ell", At = { -9.45, 0.55, -2.65 }, Size = { 1.2, 1.0, 1.2 }, Color = "LegTip", Mirror = true },
				{ Joint = "Leg", Shape = "rod", From = { -5.8, 4.4, 0.8 }, To = { -9.0, 6.1, 0.9 }, Size = { 1.35 }, Color = "Leg", Mirror = true },
				{ Joint = "Leg", Shape = "ball", At = { -9.0, 6.1, 0.9 }, Size = { 1.6 }, Color = "Leg", Mirror = true },
				{ Joint = "Leg", Shape = "rod", From = { -9.0, 6.1, 0.9 }, To = { -9.9, 0.6, 1.0 }, Size = { 1.15 }, Color = "Leg", Mirror = true },
				{ Joint = "Leg", Shape = "ell", At = { -9.95, 0.55, 1.0 }, Size = { 1.2, 1.0, 1.2 }, Color = "LegTip", Mirror = true },
				{ Joint = "Leg", Shape = "rod", From = { -5.4, 4.4, 3.0 }, To = { -8.4, 5.9, 3.7 }, Size = { 1.35 }, Color = "Leg", Mirror = true },
				{ Joint = "Leg", Shape = "ball", At = { -8.4, 5.9, 3.7 }, Size = { 1.6 }, Color = "Leg", Mirror = true },
				{ Joint = "Leg", Shape = "rod", From = { -8.4, 5.9, 3.7 }, To = { -9.2, 0.6, 4.5 }, Size = { 1.15 }, Color = "Leg", Mirror = true },
				{ Joint = "Leg", Shape = "ell", At = { -9.25, 0.55, 4.55 }, Size = { 1.2, 1.0, 1.2 }, Color = "LegTip", Mirror = true },

				-- The small claw, on the right.
				{ Joint = "Wing", Side = "R", Shape = "rod", From = { -5.2, 5.2, -3.6 }, To = { -7.2, 6.2, -5.6 }, Size = { 1.1 }, Color = "Claw" },
				{ Joint = "Wing", Side = "R", Shape = "ball", At = { -7.2, 6.2, -5.6 }, Size = { 1.3 }, Color = "Claw" },
				{ Joint = "Wing", Side = "R", Shape = "rod", From = { -7.2, 6.2, -5.6 }, To = { -7.0, 7.4, -7.6 }, Size = { 1.0 }, Color = "Claw" },
				{ Joint = "Wing", Side = "R", Shape = "ell", At = { -6.9, 7.8, -8.4 }, Size = { 1.8, 1.6, 2.2 }, Color = "Claw" },
				{ Joint = "Wing", Side = "R", Shape = "ell", At = { -6.8, 8.5, -9.6 }, Size = { 0.8, 0.7, 1.6 }, Turn = { -15, 0, 0 }, Color = "Claw" },
				{ Joint = "Wing", Side = "R", Shape = "ell", At = { -6.95, 7.3, -9.6 }, Size = { 0.7, 0.6, 1.4 }, Turn = { 15, 0, 0 }, Color = "ClawInner" },
				-- The giant claw, on the left; its lower pincer is the Jaw and snaps open on the call.
				{ Joint = "Wing", Shape = "rod", From = { -5.2, 5.2, -3.6 }, To = { -8.4, 6.4, -5.8 }, Size = { 2.0 }, Color = "Claw" },
				{ Joint = "Wing", Shape = "ball", At = { -8.4, 6.4, -5.8 }, Size = { 2.5 }, Color = "Claw" },
				{ Joint = "Wing", Shape = "rod", From = { -8.4, 6.4, -5.8 }, To = { -8.8, 8.4, -7.8 }, Size = { 2.1 }, Color = "Claw" },
				{ Joint = "Wing", Shape = "ell", At = { -9.0, 9.4, -9.6 }, Size = { 3.6, 3.4, 4.6 }, Turn = { -15, 0, 0 }, Color = "Claw" },
				{ Joint = "Wing", Shape = "ball", At = { -10.75, 9.8, -9.4 }, Size = { 0.8 }, Color = "Spot" },
				{ Joint = "Wing", Shape = "ell", At = { -9.0, 10.7, -12.4 }, Size = { 2.1, 1.6, 4.4 }, Turn = { -12, 0, 0 }, Color = "Claw" },
				{ Joint = "Wing", Shape = "ball", At = { -9.0, 10.0, -12.0 }, Size = { 0.6 }, Color = "ClawInner" },
				{ Joint = "Wing", Shape = "ball", At = { -9.0, 10.15, -13.3 }, Size = { 0.5 }, Color = "ClawInner" },
				{ Joint = "Jaw", Shape = "ell", At = { -9.0, 8.3, -12.4 }, Size = { 1.9, 1.3, 3.8 }, Turn = { 10, 0, 0 }, Color = "Claw" },
				{ Joint = "Jaw", Shape = "ball", At = { -9.0, 8.85, -12.1 }, Size = { 0.6 }, Color = "ClawInner" },
				{ Joint = "Jaw", Shape = "ball", At = { -9.0, 8.8, -13.3 }, Size = { 0.5 }, Color = "ClawInner" },
			},
			Motion = {
				Idle = { StepHz = 0.8, BobStuds = 0.15, NeckSwayDeg = 0, HeadTiltDeg = 8, NeckForwardDeg = 0, HeadUpDeg = 0, WingOutDeg = 10, JawOpenDeg = 4, StanceDeg = 0 },
				Walk = { StepHz = 2.4, LegSwingDeg = 16, WaddleDeg = 4, BobStuds = 0.2 },
				Run = { StepHz = 4.5, LegSwingDeg = 24, WaddleDeg = 6, BobStuds = 0.35, NeckForwardDeg = 0, HeadUpDeg = 6, WingOutDeg = 35, WingFlapDeg = 14, LeanDeg = 0 },
				Alert = { NeckUpDeg = 0, HeadUpDeg = 10, WingOutDeg = 45 },
				Windup = { CrouchStuds = 1.0, NeckBackDeg = 0, WingOutDeg = 60 },
				Celebrate = { HopStuds = 0.8, HopHz = 2.6, WingOutDeg = 55, WingFlapDeg = 20, FlapHz = 4, NeckUpDeg = 0, HeadUpDeg = 10 },
				-- The bonk: both claws slam down.
				Peck = { Seconds = 0.35, NeckDownDeg = 0, HeadDownDeg = -10, WingOutDeg = -25, LeanDeg = -8 },
				JawOpenDeg = 40,
				HonkSeconds = 0.8,
				RunSpeedShare = 0.5,
				TurnPerSecondDeg = 360,
				LegAxis = "z",
				SideStepDeg = 90,
			},
		},

		-- A round walrus in a captain's cap with gold epaulettes. It bounces on its belly and nods its tusks.
		captain_walrus = {
			Name = "Captain Walrus",
			ReachStuds = 8,
			Call = "walrus_bark",
			Lunge = "guardian_lunge",
			Colors = {
				Hide = "#B97A57",
				HideDark = "#9C6244",
				Belly = "#D9A07A",
				Muzzle = "#E8C2A0",
				Whisker = "#7A4E36",
				Tusk = "#FFF4DC",
				Nose = "#5A3A2E",
				EyeWhite = "#FFF6E8",
				Flipper = "#8E5A3E",
				Cap = "#F2F4F7",
				CapBand = "#2B3A55",
				Brim = "#1F2A40",
				Gold = "#FFC23D",
				Mouth = "#8E3540",
			},
			Joints = {
				Body = { Pivot = { 0, 4.0, 0.8 } },
				Head = { Pivot = { 0, 10.2, -3.8 }, Parent = "Body" },
				Jaw = { Pivot = { 0, 8.3, -6.2 }, Parent = "Head" },
				Leg = { Pivot = { -4.6, 3.6, -3.2 }, Parent = "Body", Mirror = true },
				Tail = { Pivot = { 0, 1.5, 6.8 }, Parent = "Body" },
			},
			Pieces = {
				{ Joint = "Body", Shape = "ell", At = { 0, 5.8, 0.8 }, Size = { 11, 10, 12.5 }, Color = "Hide" },
				{ Joint = "Body", Shape = "ell", At = { 0, 1.6, 1.2 }, Size = { 9.5, 3.2, 10.5 }, Color = "Hide" },
				{ Joint = "Body", Shape = "ell", At = { 0, 5.2, -3.6 }, Size = { 8.6, 7.6, 5.2 }, Color = "Belly" },
				{ Joint = "Body", Shape = "ball", At = { 0, 7.6, -5.6 }, Size = { 0.7 }, Color = "Gold" },
				{ Joint = "Body", Shape = "ball", At = { 0, 6.2, -6.05 }, Size = { 0.7 }, Color = "Gold" },
				{ Joint = "Body", Shape = "ball", At = { 0, 4.8, -6.1 }, Size = { 0.7 }, Color = "Gold" },
				{ Joint = "Body", Shape = "ell", At = { 0, 10.7, -1.0 }, Size = { 7.6, 0.55, 2.0 }, Turn = { -20, 0, 0 }, Color = "HideDark" },
				{ Joint = "Body", Shape = "ell", At = { 0, 10.75, 1.6 }, Size = { 7.8, 0.55, 2.0 }, Color = "HideDark" },
				{ Joint = "Body", Shape = "ell", At = { -3.6, 9.2, -1.2 }, Size = { 2.4, 0.7, 2.2 }, Turn = { 0, 0, 25 }, Color = "Gold", Mirror = true },
				{ Joint = "Body", Shape = "ball", At = { -4.7, 8.55, -2.1 }, Size = { 0.5 }, Color = "Gold", Mirror = true },
				{ Joint = "Body", Shape = "ball", At = { -4.8, 8.5, -1.2 }, Size = { 0.5 }, Color = "Gold", Mirror = true },
				{ Joint = "Body", Shape = "ball", At = { -4.7, 8.55, -0.3 }, Size = { 0.5 }, Color = "Gold", Mirror = true },

				{ Joint = "Head", Shape = "ell", At = { 0, 10.6, -4.4 }, Size = { 7.2, 6.6, 6.4 }, Color = "Hide" },
				{ Joint = "Head", Shape = "ell", At = { 0, 8.6, -4.6 }, Size = { 8.0, 1.0, 4.2 }, Turn = { -15, 0, 0 }, Color = "HideDark" },
				{ Joint = "Head", Shape = "ell", At = { -1.25, 9.2, -7.3 }, Size = { 2.8, 2.4, 2.2 }, Color = "Muzzle", Mirror = true },
				{ Joint = "Head", Shape = "ell", At = { 0, 10.4, -7.6 }, Size = { 1.6, 1.0, 1.1 }, Color = "Nose" },
				{ Joint = "Head", Shape = "ell", At = { -1.1, 6.6, -7.6 }, Size = { 0.75, 3.4, 0.75 }, Turn = { -10, 0, 8 }, Color = "Tusk", Mirror = true },
				{ Joint = "Head", Shape = "ball", At = { -1.6, 9.5, -8.35 }, Size = { 0.25 }, Color = "Whisker", Mirror = true },
				{ Joint = "Head", Shape = "ball", At = { -2.2, 9.1, -8.1 }, Size = { 0.25 }, Color = "Whisker", Mirror = true },
				{ Joint = "Head", Shape = "ball", At = { -1.3, 8.8, -8.3 }, Size = { 0.25 }, Color = "Whisker", Mirror = true },
				{ Joint = "Head", Shape = "ell", At = { -2.0, 11.7, -6.9 }, Size = { 1.3, 1.5, 0.5 }, Turn = { 0, 25, 0 }, Color = "EyeWhite", Mirror = true },
				{ Joint = "Head", Shape = "ell", At = { -2.05, 11.65, -7.1 }, Size = { 0.8, 1.0, 0.4 }, Turn = { 0, 25, 0 }, Color = "Shade", Mirror = true },
				{ Joint = "Head", Shape = "ball", At = { -2.2, 11.95, -7.3 }, Size = { 0.28 }, Color = "Paper", Mirror = true },
				{ Joint = "Head", Shape = "ell", At = { -2.0, 12.65, -6.7 }, Size = { 1.8, 0.6, 0.7 }, Turn = { 0, 25, -10 }, Color = "HideDark", Mirror = true },
				{ Joint = "Head", Shape = "rod", From = { 0, 13.2, -4.3 }, To = { 0, 15.0, -4.3 }, Size = { 5.6 }, Color = "Cap" },
				{ Joint = "Head", Shape = "ell", At = { 0, 15.0, -4.2 }, Size = { 6.4, 1.0, 6.4 }, Color = "Cap" },
				{ Joint = "Head", Shape = "rod", From = { 0, 13.15, -4.3 }, To = { 0, 13.9, -4.3 }, Size = { 5.75 }, Color = "CapBand" },
				{ Joint = "Head", Shape = "ell", At = { 0, 13.3, -6.6 }, Size = { 4.6, 0.4, 2.6 }, Turn = { -12, 0, 0 }, Color = "Brim" },
				{ Joint = "Head", Shape = "rod", From = { -2.2, 13.85, -6.35 }, To = { 2.2, 13.85, -6.35 }, Size = { 0.22 }, Color = "Gold" },
				{ Joint = "Head", Shape = "rod", From = { 0, 14.6, -7.12 }, To = { 0, 13.55, -7.12 }, Size = { 0.18 }, Color = "Gold" },
				{ Joint = "Head", Shape = "rod", From = { -0.35, 14.3, -7.12 }, To = { 0.35, 14.3, -7.12 }, Size = { 0.15 }, Color = "Gold" },
				{ Joint = "Head", Shape = "ell", At = { 0, 13.65, -7.12 }, Size = { 0.9, 0.25, 0.15 }, Color = "Gold" },
				{ Joint = "Head", Shape = "ball", At = { 0, 14.7, -7.12 }, Size = { 0.3 }, Color = "Gold" },

				{ Joint = "Jaw", Shape = "ell", At = { 0, 7.7, -6.9 }, Size = { 2.4, 1.2, 1.6 }, Color = "Muzzle" },
				{ Joint = "Jaw", Shape = "ell", At = { 0, 8.1, -7.2 }, Size = { 1.6, 0.6, 0.8 }, Color = "Mouth" },

				-- Flippers out at x 5.6 lay apart from the body on the ground: an upper arm out of the side and the flipper under it.
				{ Joint = "Leg", Shape = "ell", At = { -4.7, 2.9, -3.4 }, Size = { 2.0, 3.6, 2.4 }, Turn = { 0, 0, -22 }, Color = "Hide", Mirror = true },
				{ Joint = "Leg", Shape = "ell", At = { -5.0, 0.9, -4.6 }, Size = { 2.6, 0.8, 4.0 }, Turn = { 0, -25, -10 }, Color = "Flipper", Mirror = true },
				{ Joint = "Leg", Shape = "ell", At = { -4.7, 1.25, -5.5 }, Size = { 0.4, 0.3, 1.5 }, Turn = { 0, -25, -10 }, Color = "Whisker", Mirror = true },
				{ Joint = "Leg", Shape = "ell", At = { -5.5, 1.1, -5.2 }, Size = { 0.4, 0.3, 1.5 }, Turn = { 0, -25, -10 }, Color = "Whisker", Mirror = true },
				{ Joint = "Leg", Shape = "ell", At = { -6.2, 0.95, -4.8 }, Size = { 0.4, 0.3, 1.3 }, Turn = { 0, -25, -10 }, Color = "Whisker", Mirror = true },

				{ Joint = "Tail", Shape = "ell", At = { 0, 1.6, 7.0 }, Size = { 4, 2.6, 3.2 }, Color = "Hide" },
				{ Joint = "Tail", Shape = "ell", At = { -1.8, 0.8, 8.6 }, Size = { 2.6, 0.7, 3.6 }, Turn = { 0, 30, 0 }, Color = "Flipper", Mirror = true },
				{ Joint = "Tail", Shape = "ell", At = { -2.3, 1.1, 9.4 }, Size = { 0.4, 0.4, 1.5 }, Turn = { 0, 30, 0 }, Color = "HideDark", Mirror = true },
				{ Joint = "Tail", Shape = "ell", At = { -1.3, 1.1, 9.6 }, Size = { 0.4, 0.4, 1.5 }, Turn = { 0, 30, 0 }, Color = "HideDark", Mirror = true },
			},
			Motion = {
				Idle = { StepHz = 0.7, BobStuds = 0.3, NeckSwayDeg = 0, HeadTiltDeg = 4, NeckForwardDeg = 0, HeadUpDeg = 0, WingOutDeg = 0, JawOpenDeg = 3, StanceDeg = 8, NodDeg = 8, NodHz = 0.6 },
				-- The belly bounce: each step lifts the whole walrus.
				Walk = { StepHz = 1.6, LegSwingDeg = 18, WaddleDeg = 6, BobStuds = 1.4 },
				Run = { StepHz = 2.6, LegSwingDeg = 30, WaddleDeg = 8, BobStuds = 2.4, NeckForwardDeg = 0, HeadUpDeg = -8, WingOutDeg = 0, WingFlapDeg = 0, LeanDeg = -10 },
				Alert = { NeckUpDeg = 0, HeadUpDeg = 14, WingOutDeg = 0 },
				Windup = { CrouchStuds = 1.4, NeckBackDeg = 0, WingOutDeg = 0 },
				Celebrate = { HopStuds = 1.8, HopHz = 2.0, WingOutDeg = 0, WingFlapDeg = 0, FlapHz = 4, NeckUpDeg = 0, HeadUpDeg = 16 },
				-- The bonk: a tusk jab down.
				Peck = { Seconds = 0.4, NeckDownDeg = 0, HeadDownDeg = -28, WingOutDeg = 0, LeanDeg = -14 },
				JawOpenDeg = 22,
				HonkSeconds = 0.8,
				RunSpeedShare = 0.5,
				TurnPerSecondDeg = 300,
			},
		},

		-- A scruffy orange alley cat the size of a van, a bandage on one ear and a smug half lidded look. It stalks low and pounces.
		big_tom = {
			Name = "Big Tom",
			ReachStuds = 10,
			Call = "cat_hiss",
			Lunge = "guardian_lunge",
			Colors = {
				Fur = "#F28C28",
				FurDark = "#D06A18",
				Cream = "#FFE2BF",
				Nose = "#FF8FA0",
				EarInner = "#FFB3A8",
				Iris = "#9BD84A",
				Bandage = "#F6E3C2",
				Whisker = "#FFF1DD",
				Mouth = "#8E3540",
			},
			Joints = {
				Body = { Pivot = { 0, 6.4, 0 } },
				Leg = { Pivot = { -2.2, 6.4, -4.2 }, Mirror = true },
				Hind = { Pivot = { -2.6, 6.4, 4.2 }, Mirror = true },
				Neck = { Pivot = { 0, 8.4, -4.6 }, Parent = "Body" },
				Head = { Pivot = { 0, 10.2, -7.0 }, Parent = "Neck" },
				Jaw = { Pivot = { 0, 9.8, -9.8 }, Parent = "Head" },
				Tail = { Pivot = { 0, 8.6, 6.8 }, Parent = "Body" },
			},
			Pieces = {
				{ Joint = "Body", Shape = "ell", At = { 0, 6.6, 0.6 }, Size = { 7.4, 6.4, 13.2 }, Color = "Fur" },
				{ Joint = "Body", Shape = "ell", At = { 0, 6.0, -4.6 }, Size = { 5.4, 5.4, 3.8 }, Color = "Cream" },
				{ Joint = "Body", Shape = "ell", At = { 0, 4.4, 0.4 }, Size = { 5.6, 2.6, 9.6 }, Color = "Cream" },
				{ Joint = "Body", Shape = "ell", At = { -3.3, 7.4, -2.0 }, Size = { 0.6, 3.2, 1.0 }, Turn = { 0, 0, -20 }, Color = "FurDark", Mirror = true },
				{ Joint = "Body", Shape = "ell", At = { -3.5, 7.2, 0.6 }, Size = { 0.6, 3.4, 1.0 }, Turn = { 0, 0, -20 }, Color = "FurDark", Mirror = true },
				{ Joint = "Body", Shape = "ell", At = { -3.3, 7.3, 3.2 }, Size = { 0.6, 3.2, 1.0 }, Turn = { 0, 0, -20 }, Color = "FurDark", Mirror = true },
				-- Short flat stripes on top, apart from the side ones, read as the cuts on a loaf: each stripe runs on from side to back.
				{ Joint = "Body", Shape = "ell", At = { 0, 9.55, -2.0 }, Size = { 2.8, 0.4, 0.95 }, Color = "FurDark" },
				{ Joint = "Body", Shape = "ell", At = { 0, 9.8, 0.6 }, Size = { 3.0, 0.4, 0.95 }, Color = "FurDark" },
				{ Joint = "Body", Shape = "ell", At = { 0, 9.55, 3.2 }, Size = { 2.8, 0.4, 0.95 }, Color = "FurDark" },
				{ Joint = "Body", Shape = "ell", At = { -2.4, 8.7, -2.0 }, Size = { 0.45, 2.0, 0.95 }, Turn = { 0, 0, -49 }, Color = "FurDark", Mirror = true },
				{ Joint = "Body", Shape = "ell", At = { -2.6, 8.86, 0.6 }, Size = { 0.45, 2.1, 0.95 }, Turn = { 0, 0, -49 }, Color = "FurDark", Mirror = true },
				{ Joint = "Body", Shape = "ell", At = { -2.4, 8.7, 3.2 }, Size = { 0.45, 2.0, 0.95 }, Turn = { 0, 0, -49 }, Color = "FurDark", Mirror = true },
				{ Joint = "Body", Shape = "ell", At = { -1.2, 9.9, -3.6 }, Size = { 0.6, 1.2, 0.8 }, Turn = { 20, 0, -20 }, Color = "Fur", Mirror = true },

				{ Joint = "Leg", Shape = "ell", At = { -2.2, 4.4, -4.4 }, Size = { 2.7, 6.0, 2.8 }, Color = "Fur", Mirror = true },
				{ Joint = "Leg", Shape = "ell", At = { -2.2, 3.6, -4.4 }, Size = { 2.8, 0.6, 2.9 }, Color = "FurDark", Mirror = true },
				{ Joint = "Leg", Shape = "ell", At = { -2.2, 0.7, -5.0 }, Size = { 2.5, 1.4, 3.0 }, Color = "Cream", Mirror = true },
				{ Joint = "Leg", Shape = "ball", At = { -2.8, 0.7, -6.3 }, Size = { 0.75 }, Color = "Cream", Mirror = true },
				{ Joint = "Leg", Shape = "ball", At = { -2.2, 0.75, -6.5 }, Size = { 0.75 }, Color = "Cream", Mirror = true },
				{ Joint = "Leg", Shape = "ball", At = { -1.6, 0.7, -6.3 }, Size = { 0.75 }, Color = "Cream", Mirror = true },

				{ Joint = "Hind", Shape = "ell", At = { -2.9, 5.6, 4.4 }, Size = { 2.8, 5.2, 5.0 }, Color = "Fur", Mirror = true },
				{ Joint = "Hind", Shape = "ell", At = { -4.25, 6.2, 4.4 }, Size = { 0.5, 2.8, 1.0 }, Turn = { 0, 0, -15 }, Color = "FurDark", Mirror = true },
				{ Joint = "Hind", Shape = "ell", At = { -2.6, 2.2, 5.4 }, Size = { 2.3, 4.4, 2.4 }, Turn = { 15, 0, 0 }, Color = "Fur", Mirror = true },
				{ Joint = "Hind", Shape = "ell", At = { -2.6, 0.65, 4.6 }, Size = { 2.3, 1.3, 2.8 }, Color = "Cream", Mirror = true },

				{ Joint = "Neck", Shape = "ell", At = { 0, 9.0, -5.6 }, Size = { 4.8, 4.6, 4.2 }, Color = "Fur" },
				{ Joint = "Neck", Shape = "ell", At = { 0, 8.4, -6.8 }, Size = { 4.4, 3.0, 2.0 }, Color = "Cream" },

				{ Joint = "Head", Shape = "ell", At = { 0, 11.2, -8.2 }, Size = { 7.0, 6.0, 5.8 }, Color = "Fur" },
				{ Joint = "Head", Shape = "ell", At = { -3.1, 10.2, -8.4 }, Size = { 1.8, 2.2, 2.6 }, Turn = { 0, 0, 30 }, Color = "Fur", Mirror = true },
				{ Joint = "Head", Shape = "ell", At = { -3.9, 9.8, -8.5 }, Size = { 1.4, 0.7, 1.0 }, Turn = { 0, 0, -25 }, Color = "Fur", Mirror = true },
				{ Joint = "Head", Shape = "ell", At = { -0.75, 10.0, -10.7 }, Size = { 1.9, 1.6, 1.4 }, Color = "Cream", Mirror = true },
				{ Joint = "Head", Shape = "ell", At = { 0, 10.75, -11.25 }, Size = { 1.1, 0.7, 0.6 }, Turn = { 10, 0, 0 }, Color = "Nose" },
				{ Joint = "Head", Shape = "ell", At = { -1.6, 11.7, -10.6 }, Size = { 1.7, 1.7, 0.6 }, Turn = { 0, 22, 0 }, Color = "Iris", Mirror = true },
				{ Joint = "Head", Shape = "ell", At = { -1.68, 11.7, -10.85 }, Size = { 0.42, 1.3, 0.3 }, Turn = { 0, 22, 0 }, Color = "Shade", Mirror = true },
				{ Joint = "Head", Shape = "ball", At = { -1.85, 12.0, -10.98 }, Size = { 0.3 }, Color = "Paper", Mirror = true },
				-- Half lids give him the smug look: wide open round eyes read as a kitten.
				{ Joint = "Head", Shape = "ell", At = { -1.6, 12.35, -10.55 }, Size = { 1.95, 0.9, 0.75 }, Turn = { 0, 22, -8 }, Color = "Fur", Mirror = true },
				{ Joint = "Head", Shape = "ell", At = { -0.8, 13.5, -9.4 }, Size = { 0.45, 1.3, 0.6 }, Turn = { -35, 0, 0 }, Color = "FurDark" },
				{ Joint = "Head", Shape = "ell", At = { 0, 13.65, -9.3 }, Size = { 0.45, 1.4, 0.6 }, Turn = { -35, 0, 0 }, Color = "FurDark" },
				{ Joint = "Head", Shape = "ell", At = { 0.8, 13.5, -9.4 }, Size = { 0.45, 1.3, 0.6 }, Turn = { -35, 0, 0 }, Color = "FurDark" },
				{ Joint = "Head", Shape = "ell", At = { -2.3, 14.3, -7.8 }, Size = { 2.2, 3.0, 1.0 }, Turn = { 0, -15, -20 }, Color = "Fur", Mirror = true },
				{ Joint = "Head", Shape = "ell", At = { -2.3, 14.15, -8.15 }, Size = { 1.4, 2.0, 0.5 }, Turn = { 0, -15, -20 }, Color = "EarInner", Mirror = true },
				{ Joint = "Head", Shape = "box", At = { -2.45, 14.4, -8.45 }, Size = { 1.5, 0.45, 0.2 }, Turn = { 0, -15, 25 }, Color = "Bandage" },
				{ Joint = "Head", Shape = "box", At = { -2.45, 14.4, -8.47 }, Size = { 1.5, 0.45, 0.2 }, Turn = { 0, -15, -35 }, Color = "Bandage" },
				{ Joint = "Head", Shape = "rod", From = { -1.5, 10.2, -11.0 }, To = { -4.6, 10.6, -10.4 }, Size = { 0.12 }, Color = "Whisker", Mirror = true },
				{ Joint = "Head", Shape = "rod", From = { -1.5, 10.0, -11.0 }, To = { -4.5, 9.5, -10.6 }, Size = { 0.12 }, Color = "Whisker", Mirror = true },

				{ Joint = "Jaw", Shape = "ell", At = { 0, 9.3, -10.4 }, Size = { 1.5, 0.9, 1.0 }, Color = "Cream" },
				{ Joint = "Jaw", Shape = "ell", At = { 0, 9.6, -10.9 }, Size = { 1.2, 0.5, 0.6 }, Color = "Mouth" },

				-- Ellipsoid segments left gaps at each bend and read as a scorpion's tail: rods joined by balls.
				{ Joint = "Tail", Shape = "rod", From = { 0, 8.9, 7.0 }, To = { 0, 10.6, 8.8 }, Size = { 1.6 }, Color = "Fur" },
				{ Joint = "Tail", Shape = "ball", At = { 0, 10.6, 8.8 }, Size = { 1.6 }, Color = "Fur" },
				{ Joint = "Tail", Shape = "rod", From = { 0, 10.6, 8.8 }, To = { 0, 12.6, 9.6 }, Size = { 1.6 }, Color = "Fur" },
				{ Joint = "Tail", Shape = "ball", At = { 0, 12.6, 9.6 }, Size = { 1.68 }, Color = "FurDark" },
				{ Joint = "Tail", Shape = "rod", From = { 0, 12.6, 9.6 }, To = { 0, 14.5, 9.5 }, Size = { 1.6 }, Color = "Fur" },
				{ Joint = "Tail", Shape = "ball", At = { 0, 14.5, 9.5 }, Size = { 1.6 }, Color = "Fur" },
				{ Joint = "Tail", Shape = "rod", From = { 0, 14.5, 9.5 }, To = { 0, 15.6, 8.7 }, Size = { 1.6 }, Color = "Fur" },
				{ Joint = "Tail", Shape = "ball", At = { 0, 15.6, 8.7 }, Size = { 1.8 }, Color = "FurDark" },
			},
			Motion = {
				Idle = { StepHz = 0.6, BobStuds = 0.15, NeckSwayDeg = 5, HeadTiltDeg = 6, NeckForwardDeg = 0, HeadUpDeg = 0, WingOutDeg = 0, JawOpenDeg = 0, StanceDeg = 0 },
				Walk = { StepHz = 1.4, LegSwingDeg = 18, WaddleDeg = 2, BobStuds = 0.2 },
				-- The low stalk: body down, head forward, eyes kept level.
				Run = { StepHz = 2.6, LegSwingDeg = 30, WaddleDeg = 3, BobStuds = 0.4, NeckForwardDeg = -14, HeadUpDeg = 10, WingOutDeg = 0, WingFlapDeg = 0, LeanDeg = -4, CrouchStuds = 1.6 },
				Alert = { NeckUpDeg = 8, HeadUpDeg = 0, WingOutDeg = 0 },
				Windup = { CrouchStuds = 2.0, NeckBackDeg = -10, WingOutDeg = 0, WiggleDeg = 7, WiggleHz = 3 },
				Pounce = { Seconds = 0.45, LiftStuds = 4, LeanDeg = -12 },
				Celebrate = { HopStuds = 0.6, HopHz = 1.6, WingOutDeg = 0, WingFlapDeg = 0, FlapHz = 0, NeckUpDeg = 12, HeadUpDeg = 8 },
				-- The bonk: a paw swat.
				Peck = { Seconds = 0.35, NeckDownDeg = -18, HeadDownDeg = -8, WingOutDeg = 0, LeanDeg = -10, SwatDeg = 70 },
				JawOpenDeg = 30,
				HonkSeconds = 0.7,
				RunSpeedShare = 0.5,
				TurnPerSecondDeg = 300,
				TailSwayDeg = 14,
			},
		},

		-- A big sleepy brown bear in a ranger hat and a green neckerchief. It lumbers, and its stand up roar is more of a yawn.
		old_grizzly = {
			Name = "Old Grizzly",
			ReachStuds = 10,
			Call = "bear_growl",
			Lunge = "guardian_lunge",
			Colors = {
				Fur = "#8A5A3B",
				FurDark = "#6E4630",
				Belly = "#A8764F",
				Muzzle = "#D9B48A",
				Nose = "#3A2A24",
				EarInner = "#C98E6A",
				EyeWhite = "#FFF6E8",
				Claw = "#F2E6CF",
				Hat = "#C8483A",
				HatDark = "#A23A30",
				HatBand = "#F2E6CF",
				Scarf = "#3E8E5A",
				ScarfDark = "#2F7048",
				Mouth = "#8E3540",
				Tongue = "#FF7F96",
			},
			Joints = {
				Body = { Pivot = { 0, 5.5, 4 } },
				Leg = { Pivot = { -2.8, 6.4, -4.0 }, Parent = "Body", Mirror = true },
				Hind = { Pivot = { -3.0, 6.4, 4.6 }, Mirror = true },
				Head = { Pivot = { 0, 9.4, -6.2 }, Parent = "Body" },
				Jaw = { Pivot = { 0, 8.6, -9.9 }, Parent = "Head" },
				Tail = { Pivot = { 0, 8.6, 7.4 }, Parent = "Body" },
			},
			Pieces = {
				{ Joint = "Body", Shape = "ell", At = { 0, 7.4, 0.6 }, Size = { 9.2, 8.2, 14.6 }, Color = "Fur" },
				{ Joint = "Body", Shape = "ell", At = { 0, 5.6, -0.4 }, Size = { 7.4, 5.2, 11 }, Color = "Belly" },
				{ Joint = "Body", Shape = "ell", At = { 0, 10.4, -2.4 }, Size = { 6.8, 3.6, 6.0 }, Color = "Fur" },
				{ Joint = "Body", Shape = "ell", At = { 0, 8.2, 4.6 }, Size = { 8.6, 7.6, 6.6 }, Color = "Fur" },
				{ Joint = "Body", Shape = "ell", At = { 0, 8.8, -6.0 }, Size = { 5.6, 5.4, 3.6 }, Color = "Fur" },
				{ Joint = "Body", Shape = "ell", At = { 0, 5.6, -6.0 }, Size = { 5.2, 4.2, 2.6 }, Color = "Muzzle" },
				{ Joint = "Body", Shape = "ring", At = { 0, 8.8, -6.3 }, Radius = 3.1, Count = 16, Size = { 2.0, 1.5, 0.9 }, Turn = { 78, 0, 0 }, Color = "Scarf" },
				{ Joint = "Body", Shape = "ell", At = { 0, 6.6, -7.5 }, Size = { 2.8, 2.6, 0.7 }, Turn = { -12, 0, 0 }, Color = "ScarfDark" },

				{ Joint = "Head", Shape = "ell", At = { 0, 9.8, -8.8 }, Size = { 6.4, 5.8, 5.6 }, Color = "Fur" },
				{ Joint = "Head", Shape = "ell", At = { 0, 8.7, -11.4 }, Size = { 3.4, 2.6, 3.0 }, Color = "Muzzle" },
				{ Joint = "Head", Shape = "ell", At = { 0, 9.55, -12.85 }, Size = { 1.5, 1.0, 0.8 }, Color = "Nose" },
				{ Joint = "Head", Shape = "ball", At = { -3.0, 11.7, -8.2 }, Size = { 1.9 }, Color = "Fur", Mirror = true },
				{ Joint = "Head", Shape = "ell", At = { -3.0, 11.65, -9.05 }, Size = { 1.1, 1.1, 0.4 }, Color = "EarInner", Mirror = true },
				{ Joint = "Head", Shape = "ell", At = { -1.5, 10.6, -11.3 }, Size = { 1.3, 1.2, 0.5 }, Turn = { 0, 20, 0 }, Color = "EyeWhite", Mirror = true },
				{ Joint = "Head", Shape = "ell", At = { -1.55, 10.45, -11.5 }, Size = { 0.7, 0.75, 0.35 }, Turn = { 0, 20, 0 }, Color = "Shade", Mirror = true },
				{ Joint = "Head", Shape = "ball", At = { -1.7, 10.35, -11.66 }, Size = { 0.22 }, Color = "Paper", Mirror = true },
				-- Heavy lids over the top half make him sleepy: open round eyes read as startled.
				{ Joint = "Head", Shape = "ell", At = { -1.5, 11.0, -11.35 }, Size = { 1.55, 0.85, 0.7 }, Turn = { 0, 20, -6 }, Color = "FurDark", Mirror = true },
				-- A ranger's campaign hat on a bear is a famous fire safety mascot's signature (G12.5 guardian round 1): a knit beanie with a rolled cuff and a pompom.
				{ Joint = "Head", Shape = "ell", At = { 0, 12.75, -8.7 }, Size = { 5.6, 3.8, 5.4 }, Color = "Hat" },
				{ Joint = "Head", Shape = "ring", At = { 0, 11.95, -8.7 }, Radius = 2.75, Count = 14, Size = { 1.4, 0.95, 0.6 }, Color = "HatDark" },
				{ Joint = "Head", Shape = "ell", At = { -1.0, 13.3, -11.0 }, Size = { 0.35, 1.6, 0.3 }, Turn = { -30, 0, 0 }, Color = "HatDark", Mirror = true },
				{ Joint = "Head", Shape = "ball", At = { 0, 14.85, -8.5 }, Size = { 1.9 }, Color = "HatBand" },

				{ Joint = "Jaw", Shape = "ell", At = { 0, 7.7, -10.9 }, Size = { 2.8, 1.2, 2.6 }, Color = "Muzzle" },
				{ Joint = "Jaw", Shape = "ell", At = { 0, 8.1, -11.6 }, Size = { 2.0, 0.6, 1.4 }, Color = "Mouth" },
				{ Joint = "Jaw", Shape = "ell", At = { 0, 8.0, -11.4 }, Size = { 1.2, 0.35, 1.0 }, Color = "Tongue" },

				{ Joint = "Leg", Shape = "ell", At = { -2.8, 3.6, -4.0 }, Size = { 3.2, 7.6, 3.4 }, Color = "Fur", Mirror = true },
				{ Joint = "Leg", Shape = "ell", At = { -2.8, 0.7, -4.6 }, Size = { 3.4, 1.4, 3.8 }, Color = "FurDark", Mirror = true },
				{ Joint = "Leg", Shape = "ell", At = { -3.7, 0.6, -6.4 }, Size = { 0.5, 0.4, 0.9 }, Color = "Claw", Mirror = true },
				{ Joint = "Leg", Shape = "ell", At = { -2.8, 0.6, -6.6 }, Size = { 0.5, 0.4, 0.9 }, Color = "Claw", Mirror = true },
				{ Joint = "Leg", Shape = "ell", At = { -1.9, 0.6, -6.4 }, Size = { 0.5, 0.4, 0.9 }, Color = "Claw", Mirror = true },

				{ Joint = "Hind", Shape = "ell", At = { -3.1, 6.0, 4.6 }, Size = { 3.2, 6.2, 5.4 }, Color = "Fur", Mirror = true },
				{ Joint = "Hind", Shape = "ell", At = { -3.0, 2.4, 5.2 }, Size = { 2.9, 5.0, 3.0 }, Color = "Fur", Mirror = true },
				{ Joint = "Hind", Shape = "ell", At = { -3.0, 0.7, 4.4 }, Size = { 3.2, 1.4, 4.0 }, Color = "FurDark", Mirror = true },

				{ Joint = "Tail", Shape = "ball", At = { 0, 8.8, 7.9 }, Size = { 2.0 }, Color = "Fur" },
			},
			MarkLiftStuds = 3.5,
			Motion = {
				Idle = { StepHz = 0.5, BobStuds = 0.2, NeckSwayDeg = 0, HeadTiltDeg = 5, NeckForwardDeg = 0, HeadUpDeg = -4, WingOutDeg = 0, JawOpenDeg = 2, StanceDeg = 0, NodDeg = 6, NodHz = 0.3 },
				Walk = { StepHz = 1.1, LegSwingDeg = 18, WaddleDeg = 4, BobStuds = 0.35 },
				Run = { StepHz = 2.2, LegSwingDeg = 30, WaddleDeg = 5, BobStuds = 0.8, NeckForwardDeg = 0, HeadUpDeg = 6, WingOutDeg = 0, WingFlapDeg = 0, LeanDeg = -4 },
				Alert = { NeckUpDeg = 0, HeadUpDeg = 18, WingOutDeg = 0, LeanDeg = 34, JawOpenDeg = 34, RearSeconds = 2.4, RiseSeconds = 0.6 },
				Windup = { CrouchStuds = 1.2, NeckBackDeg = 0, WingOutDeg = 0, WiggleDeg = 4, WiggleHz = 2 },
				Pounce = { Seconds = 0.5, LiftStuds = 2.5, LeanDeg = 12 },
				Celebrate = { HopStuds = 0.6, HopHz = 1.4, WingOutDeg = 0, WingFlapDeg = 0, FlapHz = 0, NeckUpDeg = 0, HeadUpDeg = 14 },
				-- The bonk: a rear and a paw swat.
				Peck = { Seconds = 0.4, NeckDownDeg = 0, HeadDownDeg = -14, WingOutDeg = 0, LeanDeg = 14, SwatDeg = 60 },
				JawOpenDeg = 30,
				HonkSeconds = 1.0,
				RunSpeedShare = 0.5,
				TurnPerSecondDeg = 240,
				TailSwayDeg = 8,
			},
		},

		-- A gold waving lucky cat robot on stubby legs, a coin in its left paw and cyan lamp eyes. It stomps, and its waving arm swats.
		lucky_cat_mech = {
			Name = "Lucky Cat Mech",
			ReachStuds = 8,
			Call = "robot_chirp",
			Lunge = "guardian_lunge",
			Colors = {
				-- Pale yellow read as a yellow robot cat, not gold (G12.5 guardian round 2).
				Gold = "#E8B030",
				GoldDark = "#C98A1E",
				Plate = "#FFF1D6",
				-- A white face plate on a yellow head came close to a famous robot cat's sister: a dark visor round the lamp eyes.
				Visor = "#2E3440",
				Steel = "#8C97AD",
				-- A red collar, a bell and a round white belly panel came close to a famous robot cat (G12.5 round 0):
				-- a steel collar with a lamp badge, a steel chest panel with a slot lamp, and calico patches.
				Collar = "#5E6B85",
				Bell = "#3DF2FF",
				Patch = "#E8873A",
				PatchDark = "#5A4038",
				Coin = "#FFE27A",
				CoinMark = "#C98A1E",
				Lamp = "#3DF2FF",
				Tip = "#FF5C82",
				Pink = "#FF8FA0",
				Whisker = "#C9D2E0",
				Mouth = "#8E3540",
			},
			Joints = {
				Body = { Pivot = { 0, 3.5, 0 } },
				Leg = { Pivot = { -2.3, 3.4, 0 }, Mirror = true },
				Head = { Pivot = { 0, 9.6, 0 }, Parent = "Body" },
				Jaw = { Pivot = { 0, 11.2, -3.6 }, Parent = "Head" },
				Wing = { Pivot = { -4.2, 8.4, -0.6 }, Parent = "Body", Mirror = true },
				Tail = { Pivot = { 0, 4.6, 3.4 }, Parent = "Body" },
			},
			Pieces = {
				{ Joint = "Body", Shape = "ell", At = { 0, 6.4, 0.2 }, Size = { 8.2, 7.6, 7.4 }, Color = "Gold" },
				{ Joint = "Body", Shape = "box", At = { 0, 6.0, -3.2 }, Size = { 4.6, 4.2, 1.2 }, Color = "Steel" },
				{ Joint = "Body", Shape = "box", At = { 0, 6.3, -3.85 }, Size = { 3.2, 0.6, 0.3 }, Color = "Lamp", Material = "Neon" },
				{ Joint = "Body", Shape = "box", At = { 0, 5.2, -3.85 }, Size = { 3.2, 0.35, 0.3 }, Color = "Lamp", Material = "Neon" },
				{ Joint = "Body", Shape = "ring", At = { 0, 9.6, -0.1 }, Radius = 3.4, Count = 14, Size = { 1.6, 0.9, 0.9 }, Color = "Collar" },
				{ Joint = "Body", Shape = "box", At = { 0, 8.9, -3.75 }, Size = { 1.3, 1.3, 0.5 }, Turn = { 0, 0, 45 }, Color = "Bell", Material = "Neon" },
				{ Joint = "Body", Shape = "ell", At = { -3.0, 8.0, 1.6 }, Size = { 2.4, 2.8, 3.0 }, Color = "Patch", Mirror = true },
				{ Joint = "Body", Shape = "ell", At = { 2.2, 5.2, 2.4 }, Size = { 2.6, 2.2, 2.6 }, Color = "PatchDark" },
				{ Joint = "Body", Shape = "ell", At = { 0, 7.0, 3.6 }, Size = { 4.4, 4.6, 0.8 }, Color = "GoldDark" },

				{ Joint = "Head", Shape = "ell", At = { 0, 12.6, -0.3 }, Size = { 9.4, 7.6, 7.6 }, Color = "Gold" },
				{ Joint = "Head", Shape = "ell", At = { 0, 12.2, -3.3 }, Size = { 7.0, 5.6, 1.8 }, Color = "Visor" },
				-- Round lamp eyes alone read friendly: brow plates slope down to the middle.
				{ Joint = "Head", Shape = "box", At = { -1.8, 14.25, -4.0 }, Size = { 2.3, 0.5, 0.5 }, Turn = { 0, 0, -14 }, Color = "GoldDark", Mirror = true },
				{ Joint = "Head", Shape = "ell", At = { -3.0, 16.0, -0.4 }, Size = { 2.6, 3.4, 1.6 }, Turn = { 0, 0, 18 }, Color = "Gold", Mirror = true },
				{ Joint = "Head", Shape = "ell", At = { 2.6, 14.6, -0.6 }, Size = { 3.4, 3.0, 3.6 }, Color = "Patch" },
				{ Joint = "Head", Shape = "ell", At = { -3.0, 15.9, -1.2 }, Size = { 1.6, 2.2, 0.4 }, Turn = { 0, 0, 18 }, Color = "Pink", Mirror = true },
				{ Joint = "Head", Shape = "ell", At = { -1.75, 12.9, -4.05 }, Size = { 2.0, 1.9, 0.4 }, Color = "Steel", Mirror = true },
				{ Joint = "Head", Shape = "ell", At = { -1.75, 12.9, -4.2 }, Size = { 1.5, 1.4, 0.35 }, Color = "Lamp", Material = "Neon", Mirror = true },
				{ Joint = "Head", Shape = "ell", At = { 0, 11.6, -4.25 }, Size = { 0.9, 0.6, 0.4 }, Color = "Pink" },
				{ Joint = "Head", Shape = "rod", From = { -1.6, 11.3, -4.2 }, To = { -4.3, 11.7, -3.6 }, Size = { 0.15 }, Color = "Whisker", Mirror = true },
				{ Joint = "Head", Shape = "rod", From = { -1.6, 11.1, -4.2 }, To = { -4.2, 10.7, -3.7 }, Size = { 0.15 }, Color = "Whisker", Mirror = true },
				{ Joint = "Head", Shape = "ell", At = { -2.8, 11.2, -3.8 }, Size = { 1.2, 0.7, 0.3 }, Color = "Pink", Mirror = true },
				{ Joint = "Head", Shape = "rod", From = { 0, 16.2, -0.3 }, To = { 0, 18.0, -0.3 }, Size = { 0.3 }, Color = "Steel" },
				{ Joint = "Head", Shape = "ball", At = { 0, 18.2, -0.3 }, Size = { 0.8 }, Color = "Tip", Material = "Neon" },

				{ Joint = "Jaw", Shape = "ell", At = { 0, 10.6, -3.9 }, Size = { 2.2, 0.8, 0.6 }, Color = "Visor" },
				{ Joint = "Jaw", Shape = "ell", At = { 0, 10.9, -4.05 }, Size = { 1.8, 0.6, 0.5 }, Color = "Mouth" },

				-- The beckoning arm, raised on the right.
				{ Joint = "Wing", Side = "R", Shape = "ball", At = { -4.2, 8.4, -0.6 }, Size = { 2.4 }, Color = "Gold" },
				{ Joint = "Wing", Side = "R", Shape = "rod", From = { -4.2, 8.4, -0.6 }, To = { -5.2, 11.8, -1.0 }, Size = { 2.2 }, Color = "Gold" },
				{ Joint = "Wing", Side = "R", Shape = "ell", At = { -5.4, 12.9, -1.2 }, Size = { 2.6, 2.8, 2.2 }, Color = "Plate" },
				{ Joint = "Wing", Side = "R", Shape = "ball", At = { -5.4, 12.7, -2.25 }, Size = { 0.9 }, Color = "Pink" },
				{ Joint = "Wing", Side = "R", Shape = "ball", At = { -6.1, 13.9, -1.95 }, Size = { 0.6 }, Color = "Pink" },
				{ Joint = "Wing", Side = "R", Shape = "ball", At = { -5.4, 14.1, -2.0 }, Size = { 0.6 }, Color = "Pink" },
				{ Joint = "Wing", Side = "R", Shape = "ball", At = { -4.7, 13.9, -1.95 }, Size = { 0.6 }, Color = "Pink" },
				-- The left paw holds the coin.
				{ Joint = "Wing", Shape = "ball", At = { -4.2, 8.4, -0.6 }, Size = { 2.4 }, Color = "Gold" },
				{ Joint = "Wing", Shape = "rod", From = { -4.2, 8.4, -0.6 }, To = { -3.8, 6.4, -3.0 }, Size = { 2.2 }, Color = "Gold" },
				{ Joint = "Wing", Shape = "ell", At = { -3.4, 6.0, -3.6 }, Size = { 2.4, 2.2, 2.4 }, Color = "Plate" },
				{ Joint = "Wing", Shape = "ell", At = { -2.4, 6.6, -4.7 }, Size = { 2.6, 3.6, 0.5 }, Turn = { 0, -20, 0 }, Color = "Coin" },
				{ Joint = "Wing", Shape = "box", At = { -2.35, 7.4, -4.98 }, Size = { 1.4, 0.22, 0.12 }, Turn = { 0, -20, 0 }, Color = "CoinMark" },
				{ Joint = "Wing", Shape = "box", At = { -2.35, 5.8, -4.98 }, Size = { 1.4, 0.22, 0.12 }, Turn = { 0, -20, 0 }, Color = "CoinMark" },

				{ Joint = "Leg", Shape = "ell", At = { -2.3, 2.0, 0 }, Size = { 2.8, 3.6, 3.0 }, Color = "Steel", Mirror = true },
				{ Joint = "Leg", Shape = "ell", At = { -2.3, 0.7, -0.8 }, Size = { 3.2, 1.4, 4.0 }, Color = "Gold", Mirror = true },
				{ Joint = "Leg", Shape = "ball", At = { -3.1, 0.6, -2.6 }, Size = { 0.9 }, Color = "Plate", Mirror = true },
				{ Joint = "Leg", Shape = "ball", At = { -2.3, 0.6, -2.8 }, Size = { 0.9 }, Color = "Plate", Mirror = true },
				{ Joint = "Leg", Shape = "ball", At = { -1.5, 0.6, -2.6 }, Size = { 0.9 }, Color = "Plate", Mirror = true },

				{ Joint = "Tail", Shape = "rod", From = { 0, 4.6, 3.6 }, To = { 0, 7.4, 5.6 }, Size = { 1.4 }, Color = "Gold" },
				{ Joint = "Tail", Shape = "ball", At = { 0, 7.4, 5.6 }, Size = { 1.5 }, Color = "GoldDark" },
				{ Joint = "Tail", Shape = "rod", From = { 0, 7.4, 5.6 }, To = { 0, 9.6, 5.2 }, Size = { 1.3 }, Color = "Gold" },
				{ Joint = "Tail", Shape = "ball", At = { 0, 9.8, 5.1 }, Size = { 1.5 }, Color = "GoldDark" },
			},
			MarkLiftStuds = 6,
			Motion = {
				Idle = { StepHz = 0.8, BobStuds = 0.12, NeckSwayDeg = 0, HeadTiltDeg = 5, NeckForwardDeg = 0, HeadUpDeg = 0, WingOutDeg = 0, JawOpenDeg = 0, StanceDeg = 0, WaveDeg = 22, WaveHz = 1.1 },
				Walk = { StepHz = 1.6, LegSwingDeg = 22, WaddleDeg = 7, BobStuds = 0.5 },
				Run = { StepHz = 2.8, LegSwingDeg = 34, WaddleDeg = 9, BobStuds = 1.0, NeckForwardDeg = 0, HeadUpDeg = 0, WingOutDeg = 10, WingFlapDeg = 10, LeanDeg = -6 },
				Alert = { NeckUpDeg = 0, HeadUpDeg = 8, WingOutDeg = 0, WaveDeg = 30, WaveHz = 2.0 },
				Windup = { CrouchStuds = 1.0, NeckBackDeg = 0, WingOutDeg = 0, WiggleDeg = 6, WiggleHz = 4 },
				Pounce = { Seconds = 0.45, LiftStuds = 2.5, LeanDeg = -8 },
				Celebrate = { HopStuds = 1.0, HopHz = 2.0, WingOutDeg = 0, WingFlapDeg = 0, FlapHz = 0, NeckUpDeg = 0, HeadUpDeg = 10, WaveDeg = 30, WaveHz = 2.4 },
				-- The bonk: the waving paw swings down onto the player.
				Peck = { Seconds = 0.4, NeckDownDeg = 0, HeadDownDeg = -8, WingOutDeg = 0, LeanDeg = -8, SwatDeg = -80, SwatJoint = "WingR" },
				JawOpenDeg = 20,
				HonkSeconds = 0.8,
				RunSpeedShare = 0.5,
				TurnPerSecondDeg = 300,
				TailSwayDeg = 10,
			},
		},

		-- A stocky eagle in brass flying goggles with storm blue wing tips. It glides low with its wings out and flaps a gust when it spots you.
		storm_eagle = {
			Name = "Storm Eagle",
			ReachStuds = 9,
			Call = "eagle_screech",
			Lunge = "guardian_lunge",
			Colors = {
				Body = "#7A4E30",
				BodyDark = "#5E3A22",
				Chest = "#8F5E3B",
				Head = "#F4F1EA",
				Beak = "#FFC23D",
				BeakDark = "#E09A1A",
				Iris = "#FFD24A",
				Wing = "#6B4428",
				Tip = "#2E3A5C",
				TipLight = "#3E5C9A",
				Leg = "#FFC23D",
				Talon = "#3A3340",
				Strap = "#6B4A33",
				Rim = "#C9A36B",
				Lens = "#3FA9E0",
				Mouth = "#8E3540",
				Bolt = "#FFE45C",
			},
			Joints = {
				Body = { Pivot = { 0, 6.5, 0.5 } },
				Leg = { Pivot = { -1.9, 5.2, 0.6 }, Mirror = true },
				Wing = { Pivot = { -3.4, 10.2, -0.8 }, Parent = "Body", Mirror = true },
				Head = { Pivot = { 0, 12.0, -2.2 }, Parent = "Body" },
				Jaw = { Pivot = { 0, 13.0, -4.9 }, Parent = "Head" },
				Tail = { Pivot = { 0, 7.4, 4.4 }, Parent = "Body" },
			},
			Pieces = {
				-- A fat round body under a white ruff read as a turkey or a vulture (G12.5 guardian round 1): a slimmer body and a smooth white neck.
				{ Joint = "Body", Shape = "ell", At = { 0, 8.6, 0.4 }, Size = { 5.6, 8.4, 6.8 }, Turn = { -24, 0, 0 }, Color = "Body" },
				{ Joint = "Body", Shape = "ell", At = { 0, 8.8, -2.0 }, Size = { 4.0, 6.0, 2.8 }, Turn = { -24, 0, 0 }, Color = "Chest" },
				{ Joint = "Body", Shape = "ell", At = { 0, 11.5, -1.9 }, Size = { 4.6, 3.6, 4.4 }, Turn = { -15, 0, 0 }, Color = "Head" },

				-- A small head and a short beak read as a turkey: a larger head, a heavier hook and brows that slope down over the goggles.
				{ Joint = "Head", Shape = "ell", At = { 0, 13.7, -2.7 }, Size = { 6.0, 5.6, 5.8 }, Color = "Head" },
				{ Joint = "Head", Shape = "ell", At = { -1.35, 15.35, -4.85 }, Size = { 2.2, 0.55, 0.7 }, Turn = { 0, 0, -18 }, Color = "BodyDark", Mirror = true },
				-- Goggles the size of its eyes were lost on the head: wide rims, tinted lenses and a strap round the head.
				{ Joint = "Head", Shape = "ring", At = { 0, 14.0, -2.6 }, Radius = 2.95, Count = 14, Size = { 1.9, 0.75, 0.4 }, Color = "Strap" },
				{ Joint = "Head", Shape = "ell", At = { -1.35, 14.0, -5.0 }, Size = { 2.4, 2.4, 0.55 }, Color = "Rim", Mirror = true },
				{ Joint = "Head", Shape = "ell", At = { -1.37, 14.0, -5.14 }, Size = { 1.85, 1.85, 0.4 }, Color = "Head", Mirror = true },
				{ Joint = "Head", Shape = "ell", At = { -1.4, 14.0, -5.3 }, Size = { 1.1, 1.1, 0.3 }, Color = "Iris", Mirror = true },
				{ Joint = "Head", Shape = "ball", At = { -1.44, 14.0, -5.42 }, Size = { 0.46 }, Color = "Shade", Mirror = true },
				{ Joint = "Head", Shape = "ell", At = { -1.38, 14.0, -5.52 }, Size = { 1.9, 1.9, 0.36 }, Color = "Lens", Material = "Glass", Transparency = 0.35, Mirror = true },
				{ Joint = "Head", Shape = "box", At = { 0, 14.05, -5.25 }, Size = { 0.6, 0.3, 0.3 }, Color = "Rim" },
				{ Joint = "Head", Shape = "ell", At = { 0, 13.9, -5.0 }, Size = { 1.9, 0.8, 1.4 }, Color = "Beak" },
				{ Joint = "Head", Shape = "ell", At = { 0, 13.3, -5.9 }, Size = { 1.8, 1.6, 2.6 }, Color = "Beak" },
				{ Joint = "Head", Shape = "ell", At = { 0, 12.45, -7.15 }, Size = { 1.2, 1.9, 1.2 }, Turn = { 35, 0, 0 }, Color = "BeakDark" },

				{ Joint = "Jaw", Shape = "ell", At = { 0, 12.6, -6.0 }, Size = { 1.3, 0.6, 2.0 }, Color = "Beak" },
				{ Joint = "Jaw", Shape = "ell", At = { 0, 12.85, -5.9 }, Size = { 1.0, 0.3, 1.6 }, Color = "Mouth" },

				-- Hung at its sides the wings closed the silhouette into a ball: they stand off the body and flare out.
				-- Folded at its sides the wings read as rounded blobs on a turkey (G12.5 guardian rounds 1 to 3): spread half open,
				-- flat and swept back, ending in stepped feather fingers, with a zigzag bolt along the top.
				-- Level out to the sides they read as arms (G12.5 guardian round 4): raised into a V, broader, with bigger bolts.
				-- Flat panels in a V showed their thin edge from the front: stick wings with a gap at the shoulder (loop pass 1, 5). Mantled now: thick coverts
				-- close the shoulder, and the wings stand with their broad face forward, swept back 25 degrees, so they frame the body in a threat display.
				-- One broad oval a side read as flexed arms: a fan of four long feathers from the shoulder, storm blue at the ends, the bolt laid over them.
				{ Joint = "Wing", Shape = "ell", At = { -4.2, 10.7, 0.5 }, Size = { 3.6, 4.0, 2.8 }, Turn = { 0, 20, -24 }, Color = "Body", Mirror = true },
				-- Feathers apart read as the fingers of a hand: a web joins their roots into one wing.
				{ Joint = "Wing", Shape = "ell", At = { -6.6, 11.8, 1.7 }, Size = { 5.6, 5.6, 0.7 }, Turn = { 0, 25, -20 }, Color = "Wing", Mirror = true },
				{ Joint = "Wing", Shape = "ell", At = { -6.2, 13.57, 1.5 }, Size = { 7.0, 2.5, 0.8 }, Turn = { 0, 25, -55 }, Color = "Wing", Mirror = true },
				{ Joint = "Wing", Shape = "ell", At = { -7.29, 12.34, 1.8 }, Size = { 7.0, 2.5, 0.8 }, Turn = { 0, 25, -28 }, Color = "BodyDark", Mirror = true },
				{ Joint = "Wing", Shape = "ell", At = { -7.7, 10.7, 1.9 }, Size = { 7.0, 2.5, 0.8 }, Turn = { 0, 25, 0 }, Color = "Wing", Mirror = true },
				{ Joint = "Wing", Shape = "ell", At = { -7.1, 9.35, 1.9 }, Size = { 6.2, 2.4, 0.8 }, Turn = { 0, 25, 25 }, Color = "BodyDark", Mirror = true },
				-- Round blue ends read as fingertips, and squares turned on a corner as floating cubes: a slim storm blue end laid along each feather.
				{ Joint = "Wing", Shape = "ell", At = { -7.99, 16.11, 1.85 }, Size = { 3.6, 1.5, 0.6 }, Turn = { 0, 25, -55 }, Color = "Tip", Mirror = true },
				{ Joint = "Wing", Shape = "ell", At = { -10.03, 13.8, 2.25 }, Size = { 3.6, 1.5, 0.6 }, Turn = { 0, 25, -28 }, Color = "TipLight", Mirror = true },
				{ Joint = "Wing", Shape = "ell", At = { -10.8, 10.7, 2.35 }, Size = { 3.6, 1.5, 0.6 }, Turn = { 0, 25, 0 }, Color = "Tip", Mirror = true },
				{ Joint = "Wing", Shape = "ell", At = { -9.64, 8.16, 2.25 }, Size = { 3.2, 1.4, 0.6 }, Turn = { 0, 25, 25 }, Color = "TipLight", Mirror = true },
				{ Joint = "Wing", Shape = "box", At = { -6.14, 11.73, 0.85 }, Size = { 2.6, 0.55, 0.3 }, Turn = { 0, 25, -70 }, Color = "Bolt", Material = "Neon", Mirror = true },
				{ Joint = "Wing", Shape = "box", At = { -7.73, 12.58, 1.0 }, Size = { 2.6, 0.55, 0.3 }, Turn = { 0, 25, 5 }, Color = "Bolt", Material = "Neon", Mirror = true },
				{ Joint = "Wing", Shape = "box", At = { -9.32, 13.42, 1.2 }, Size = { 2.4, 0.55, 0.3 }, Turn = { 0, 25, -70 }, Color = "Bolt", Material = "Neon", Mirror = true },

				{ Joint = "Tail", Shape = "ell", At = { 0, 7.2, 4.4 }, Size = { 3.2, 2.4, 3.0 }, Color = "Body" },
				{ Joint = "Tail", Shape = "ell", At = { 0, 6.6, 6.4 }, Size = { 1.6, 0.5, 5.2 }, Turn = { 18, 0, 0 }, Color = "Head" },
				{ Joint = "Tail", Shape = "ell", At = { -1.4, 6.6, 6.2 }, Size = { 1.5, 0.5, 4.8 }, Turn = { 18, -20, 0 }, Color = "Head", Mirror = true },
				{ Joint = "Tail", Shape = "ell", At = { -2.6, 6.7, 5.8 }, Size = { 1.4, 0.5, 4.2 }, Turn = { 18, -38, 0 }, Color = "Head", Mirror = true },

				-- Thighs wider than the body made a pear (G12.5 guardian round 4).
				{ Joint = "Leg", Shape = "ell", At = { -1.7, 4.5, 0.4 }, Size = { 2.5, 4.0, 2.8 }, Color = "BodyDark", Mirror = true },
				-- Thin legs under the round body read as a turkey's: a raptor's thick feathered shanks.
				{ Joint = "Leg", Shape = "rod", From = { -1.9, 3.2, 0.2 }, To = { -1.9, 0.9, -0.4 }, Size = { 1.3 }, Color = "Leg", Mirror = true },
				{ Joint = "Leg", Shape = "ell", At = { -1.9, 0.45, -1.6 }, Size = { 0.8, 0.6, 2.6 }, Color = "Leg", Mirror = true },
				{ Joint = "Leg", Shape = "ell", At = { -2.7, 0.45, -1.2 }, Size = { 0.7, 0.55, 2.2 }, Turn = { 0, 30, 0 }, Color = "Leg", Mirror = true },
				{ Joint = "Leg", Shape = "ell", At = { -1.1, 0.45, -1.2 }, Size = { 0.7, 0.55, 2.2 }, Turn = { 0, -30, 0 }, Color = "Leg", Mirror = true },
				{ Joint = "Leg", Shape = "ell", At = { -1.9, 0.45, 0.9 }, Size = { 0.6, 0.5, 1.4 }, Color = "Leg", Mirror = true },
				{ Joint = "Leg", Shape = "ell", At = { -1.9, 0.4, -2.95 }, Size = { 0.45, 0.45, 0.6 }, Color = "Talon", Mirror = true },
				{ Joint = "Leg", Shape = "ell", At = { -3.25, 0.4, -2.15 }, Size = { 0.45, 0.45, 0.6 }, Turn = { 0, 30, 0 }, Color = "Talon", Mirror = true },
				{ Joint = "Leg", Shape = "ell", At = { -0.55, 0.4, -2.15 }, Size = { 0.45, 0.45, 0.6 }, Turn = { 0, -30, 0 }, Color = "Talon", Mirror = true },
			},
			MarkLiftStuds = 3.5,
			Motion = {
				-- The wings are built half open, so every pose spreads them less than it would folded wings.
				Idle = { StepHz = 0.7, BobStuds = 0.12, NeckSwayDeg = 0, HeadTiltDeg = 8, NeckForwardDeg = 0, HeadUpDeg = 0, WingOutDeg = 0, JawOpenDeg = 0, StanceDeg = 4 },
				Walk = { StepHz = 1.6, LegSwingDeg = 18, WaddleDeg = 6, BobStuds = 0.3 },
				-- The low glide: wings out, body tipped forward and held up off the ground.
				Run = { StepHz = 1.2, LegSwingDeg = 6, WaddleDeg = 2, BobStuds = 0.6, NeckForwardDeg = 0, HeadUpDeg = 10, WingOutDeg = 30, WingFlapDeg = 14, LeanDeg = -22, LiftStuds = 2.5 },
				Alert = { NeckUpDeg = 0, HeadUpDeg = 14, WingOutDeg = 25, WingFlapDeg = 28, FlapHz = 3 },
				Windup = { CrouchStuds = 1.0, NeckBackDeg = 0, WingOutDeg = 45 },
				Pounce = { Seconds = 0.6, LiftStuds = 3.5, LeanDeg = -28 },
				Celebrate = { HopStuds = 1.0, HopHz = 2.0, WingOutDeg = 45, WingFlapDeg = 30, FlapHz = 4, NeckUpDeg = 0, HeadUpDeg = 14 },
				Peck = { Seconds = 0.35, NeckDownDeg = 0, HeadDownDeg = -40, WingOutDeg = 35, LeanDeg = -18 },
				JawOpenDeg = 26,
				HonkSeconds = 0.8,
				RunSpeedShare = 0.5,
				TurnPerSecondDeg = 360,
				TailSwayDeg = 6,
			},
		},

		-- A rock grey dinosaur with tiny arms and glowing lava cracks. It stomps and head butts.
		magma_rex = {
			Name = "Magma Rex",
			ReachStuds = 10,
			Call = "rex_roar",
			Lunge = "guardian_lunge",
			Colors = {
				-- Mid grey rock flattened the lava and lost him at night: darker rock so the glowing plates and cracks carry.
				-- Warm violet greys read as chocolate brown under the day grade (G12.5 guardian round 3), and near black
				-- charcoal with back plates leaned toward a famous film monster (round 4), and the neutral basalt grey read as default gray (loop pass 1):
				-- a cool slate read as default gray too (loop pass 2, 5), and a lighter maroon as chocolate again: a dark charcoal maroon basalt with hotter, redder cracks.
				Rock = "#3D2E31",
				RockDark = "#2A2024",
				RockLight = "#5A4246",
				Belly = "#6E5450",
				Lava = "#FF5A1F",
				Molten = "#C9461C",
				Tooth = "#FFF4DC",
				EyeWhite = "#FFF6E8",
				Iris = "#FF8A2A",
				Claw = "#E8DCC8",
				Mouth = "#8E3540",
				Tongue = "#FF7F96",
			},
			-- A matte rough rock for every rock color: glossy smooth parts read as chocolate (loop pass 2).
			Materials = { Rock = "Basalt", RockDark = "Basalt", RockLight = "Basalt", Belly = "Basalt" },
			Joints = {
				Body = { Pivot = { 0, 7.4, 1.6 } },
				Leg = { Pivot = { -2.8, 7.2, 1.6 }, Mirror = true },
				Neck = { Pivot = { 0, 10.2, -3.0 }, Parent = "Body" },
				Head = { Pivot = { 0, 12.0, -4.8 }, Parent = "Neck" },
				Jaw = { Pivot = { 0, 11.4, -6.4 }, Parent = "Head" },
				-- The arm roots sit inside the chest: at z -4 the far arm floated beside it (loop pass 2).
				Wing = { Pivot = { -2.2, 8.6, -3.2 }, Parent = "Body", Mirror = true },
				Tail = { Pivot = { 0, 8.4, 4.8 }, Parent = "Body" },
			},
			Pieces = {
				{ Joint = "Body", Shape = "ell", At = { 0, 9.0, 0.6 }, Size = { 7.4, 7.0, 10.4 }, Turn = { 12, 0, 0 }, Color = "Rock" },
				-- A molten belly glowing through: scattered crack ovals alone read as stickers on mud (loop pass 2).
				{ Joint = "Body", Shape = "ell", At = { 0, 7.8, -1.4 }, Size = { 5.4, 5.2, 6.4 }, Turn = { 20, 0, 0 }, Color = "Molten", Material = "Neon" },
				{ Joint = "Body", Shape = "ell", At = { 0, 12.5, -1.4 }, Size = { 0.9, 2.2, 1.6 }, Turn = { -20, 0, 0 }, Color = "Lava", Material = "Neon" },
				{ Joint = "Body", Shape = "ell", At = { 0, 12.7, 0.8 }, Size = { 1.0, 2.6, 1.8 }, Turn = { -20, 0, 0 }, Color = "Lava", Material = "Neon" },
				{ Joint = "Body", Shape = "ell", At = { 0, 12.2, 3.0 }, Size = { 0.9, 2.2, 1.6 }, Turn = { -20, 0, 0 }, Color = "Lava", Material = "Neon" },
				{ Joint = "Body", Shape = "ell", At = { 0, 11.2, 5.0 }, Size = { 0.8, 1.8, 1.4 }, Turn = { -20, 0, 0 }, Color = "Lava", Material = "Neon" },
				-- Glow alone down the back read as circuit lines, and a row of plates as a film monster's (G12.5 guardian round 4):
				-- uneven rock lumps off the spine line.
				{ Joint = "Body", Shape = "ball", At = { -1.7, 11.9, 0.2 }, Size = { 1.9 }, Color = "RockLight" },
				{ Joint = "Body", Shape = "ball", At = { 1.5, 12.0, 2.3 }, Size = { 1.6 }, Color = "RockDark" },
				{ Joint = "Body", Shape = "ball", At = { -1.2, 11.2, 4.1 }, Size = { 1.3 }, Color = "RockLight" },
				{ Joint = "Body", Shape = "ell", At = { -3.6, 9.2, -0.4 }, Size = { 0.3, 2.8, 0.5 }, Turn = { 30, 0, 0 }, Color = "Lava", Material = "Neon", Mirror = true },
				{ Joint = "Body", Shape = "ell", At = { -3.55, 8.4, 1.8 }, Size = { 0.3, 0.5, 2.6 }, Turn = { 20, 0, 0 }, Color = "Lava", Material = "Neon", Mirror = true },
				{ Joint = "Body", Shape = "ell", At = { -3.45, 10.4, 1.4 }, Size = { 0.3, 1.6, 0.45 }, Turn = { -25, 0, 0 }, Color = "Lava", Material = "Neon", Mirror = true },
				-- From the front only a few spikes glowed: cracks across the chest and the thighs.
				-- A mirrored V with a bar across read as a harness (G12.5 guardian round 4): one jagged crack, off center.
				{ Joint = "Body", Shape = "ell", At = { -1.1, 8.3, -4.3 }, Size = { 0.42, 2.2, 0.4 }, Turn = { 20, 0, 18 }, Color = "Lava", Material = "Neon" },
				{ Joint = "Body", Shape = "ell", At = { 0.9, 8.9, -4.2 }, Size = { 0.36, 1.4, 0.4 }, Turn = { 20, 0, -35 }, Color = "Lava", Material = "Neon" },
				-- Even dashes read as stitching (G12.5 guardian round 2): the cracks branch. The angular shoulder plates read as a stray wedge on the back (loop pass 2) and are gone.
				{ Joint = "Body", Shape = "ell", At = { -1.75, 9.1, -4.1 }, Size = { 0.25, 1.1, 0.35 }, Turn = { 20, 0, -40 }, Color = "Lava", Material = "Neon", Mirror = true },
				{ Joint = "Body", Shape = "ell", At = { -0.75, 7.3, -4.35 }, Size = { 0.25, 1.0, 0.35 }, Turn = { 20, 0, 45 }, Color = "Lava", Material = "Neon", Mirror = true },

				{ Joint = "Neck", Shape = "ell", At = { 0, 10.6, -3.4 }, Size = { 4.4, 4.6, 4.4 }, Turn = { -30, 0, 0 }, Color = "Rock" },

				-- A long low skull and a narrow snout: a round head with top bumps read as a hippo.
				{ Joint = "Head", Shape = "ell", At = { 0, 12.8, -6.4 }, Size = { 5.2, 4.2, 6.8 }, Color = "Rock" },
				-- A short snout read as a gorilla or a hippo (G12.5 guardian round 1): a long one with a row of teeth. A long thin tube read as a crocodile (loop pass 2): deeper and a little shorter.
				{ Joint = "Head", Shape = "ell", At = { 0, 12.2, -10.9 }, Size = { 3.7, 3.1, 6.4 }, Color = "Rock" },
				-- Flat brows and slit pupils: raised brows read as a hippo's ears.
				-- Angled down toward the snout, so the face reads cross, not smiling (loop pass 2).
				{ Joint = "Head", Shape = "ell", At = { -1.5, 14.0, -7.8 }, Size = { 1.7, 0.55, 2.3 }, Turn = { 22, 0, -6 }, Color = "RockDark", Mirror = true },
				{ Joint = "Head", Shape = "ell", At = { -1.9, 13.6, -8.45 }, Size = { 1.2, 1.1, 0.6 }, Turn = { 0, 25, 0 }, Color = "EyeWhite", Mirror = true },
				{ Joint = "Head", Shape = "ell", At = { -1.98, 13.55, -8.65 }, Size = { 0.85, 0.9, 0.35 }, Turn = { 0, 25, 0 }, Color = "Iris", Mirror = true },
				{ Joint = "Head", Shape = "ell", At = { -2.05, 13.55, -8.8 }, Size = { 0.22, 0.75, 0.3 }, Turn = { 0, 25, 0 }, Color = "Shade", Mirror = true },
				{ Joint = "Head", Shape = "ball", At = { -0.6, 12.95, -13.85 }, Size = { 0.38 }, Color = "RockLight", Mirror = true },
				{ Joint = "Head", Shape = "ell", At = { 0, 15.4, -4.6 }, Size = { 0.5, 1.5, 1.1 }, Turn = { -20, 0, 0 }, Color = "Lava", Material = "Neon" },
				{ Joint = "Head", Shape = "ell", At = { 0, 13.9, -3.2 }, Size = { 0.5, 1.3, 1.0 }, Turn = { -20, 0, 0 }, Color = "Lava", Material = "Neon" },
				{ Joint = "Head", Shape = "ell", At = { 0, 14.85, -6.4 }, Size = { 0.4, 0.3, 3.4 }, Color = "Lava", Material = "Neon" },
				{ Joint = "Head", Shape = "ell", At = { -0.9, 14.55, -5.0 }, Size = { 0.3, 0.25, 1.6 }, Turn = { 0, 30, 0 }, Color = "Lava", Material = "Neon", Mirror = true },
				{ Joint = "Head", Shape = "ell", At = { -2.4, 13.0, -5.0 }, Size = { 0.3, 0.3, 1.9 }, Turn = { 35, 0, 0 }, Color = "Lava", Material = "Neon", Mirror = true },
				{ Joint = "Head", Shape = "ell", At = { -1.5, 12.3, -9.4 }, Size = { 0.28, 0.28, 1.6 }, Turn = { -30, 0, 0 }, Color = "Lava", Material = "Neon", Mirror = true },
				{ Joint = "Head", Shape = "ell", At = { -1.45, 11.05, -10.8 }, Size = { 0.45, 0.75, 0.45 }, Color = "Tooth", Mirror = true },
				{ Joint = "Head", Shape = "ell", At = { -1.25, 11.0, -12.2 }, Size = { 0.5, 0.8, 0.5 }, Color = "Tooth", Mirror = true },
				{ Joint = "Head", Shape = "ell", At = { -0.95, 10.8, -13.0 }, Size = { 0.5, 0.8, 0.5 }, Color = "Tooth", Mirror = true },
				{ Joint = "Head", Shape = "ell", At = { -0.45, 10.8, -13.7 }, Size = { 0.45, 0.75, 0.45 }, Color = "Tooth", Mirror = true },

				{ Joint = "Jaw", Shape = "ell", At = { 0, 10.7, -10.4 }, Size = { 3.5, 1.7, 7.0 }, Color = "Rock" },
				{ Joint = "Jaw", Shape = "ell", At = { 0, 11.2, -10.7 }, Size = { 2.9, 0.5, 6.0 }, Color = "Lava", Material = "Neon" },
				{ Joint = "Jaw", Shape = "ell", At = { 0, 11.1, -10.4 }, Size = { 1.8, 0.4, 3.2 }, Color = "Tongue" },
				{ Joint = "Jaw", Shape = "ell", At = { -1.1, 11.4, -12.3 }, Size = { 0.45, 0.7, 0.45 }, Color = "Tooth", Mirror = true },
				{ Joint = "Jaw", Shape = "ell", At = { -0.55, 11.4, -13.2 }, Size = { 0.45, 0.7, 0.45 }, Color = "Tooth", Mirror = true },

				{ Joint = "Wing", Shape = "rod", From = { -2.3, 8.6, -3.0 }, To = { -2.8, 7.0, -5.0 }, Size = { 1.1 }, Color = "Rock", Mirror = true },
				{ Joint = "Wing", Shape = "ball", At = { -2.8, 6.9, -5.2 }, Size = { 1.05 }, Color = "RockLight", Mirror = true },
				{ Joint = "Wing", Shape = "ell", At = { -2.55, 6.5, -5.6 }, Size = { 0.3, 0.8, 0.35 }, Turn = { -25, 0, 0 }, Color = "Claw", Mirror = true },
				{ Joint = "Wing", Shape = "ell", At = { -3.05, 6.5, -5.6 }, Size = { 0.3, 0.8, 0.35 }, Turn = { -25, 0, 0 }, Color = "Claw", Mirror = true },

				{ Joint = "Leg", Shape = "ell", At = { -2.8, 6.6, 1.6 }, Size = { 3.2, 6.2, 5.6 }, Color = "Rock", Mirror = true },
				{ Joint = "Leg", Shape = "ell", At = { -4.35, 6.8, 1.6 }, Size = { 0.3, 2.4, 0.45 }, Turn = { 20, 0, 0 }, Color = "Lava", Material = "Neon", Mirror = true },
				{ Joint = "Leg", Shape = "ell", At = { -2.8, 6.2, -1.15 }, Size = { 0.3, 2.0, 0.4 }, Turn = { -10, 0, 15 }, Color = "Lava", Material = "Neon", Mirror = true },
				{ Joint = "Leg", Shape = "ell", At = { -2.7, 3.0, 2.0 }, Size = { 2.4, 4.8, 2.6 }, Turn = { -12, 0, 0 }, Color = "Rock", Mirror = true },
				{ Joint = "Leg", Shape = "ell", At = { -2.7, 0.75, 0.6 }, Size = { 3.0, 1.5, 4.6 }, Color = "RockDark", Mirror = true },
				{ Joint = "Leg", Shape = "ell", At = { -3.6, 0.6, -1.6 }, Size = { 0.6, 0.6, 0.9 }, Color = "Claw", Mirror = true },
				{ Joint = "Leg", Shape = "ell", At = { -2.7, 0.6, -1.9 }, Size = { 0.6, 0.6, 0.9 }, Color = "Claw", Mirror = true },
				{ Joint = "Leg", Shape = "ell", At = { -1.8, 0.6, -1.6 }, Size = { 0.6, 0.6, 0.9 }, Color = "Claw", Mirror = true },

				{ Joint = "Tail", Shape = "ell", At = { 0, 8.6, 6.6 }, Size = { 4.6, 4.2, 5.6 }, Turn = { -10, 0, 0 }, Color = "Rock" },
				-- Straight back the tail hid behind the body from the front: it sweeps out to one side.
				{ Joint = "Tail", Shape = "ell", At = { 1.0, 8.0, 9.8 }, Size = { 3.2, 3.0, 5.0 }, Turn = { -6, 20, 0 }, Color = "Rock" },
				{ Joint = "Tail", Shape = "ell", At = { 3.0, 7.5, 12.3 }, Size = { 2.1, 2.1, 4.2 }, Turn = { 0, 45, 0 }, Color = "Rock" },
				{ Joint = "Tail", Shape = "ell", At = { 5.0, 7.2, 13.6 }, Size = { 1.4, 1.4, 3.0 }, Turn = { 0, 70, 0 }, Color = "Rock" },
				{ Joint = "Tail", Shape = "ell", At = { 0, 10.4, 7.4 }, Size = { 0.8, 1.8, 1.4 }, Turn = { -30, 0, 0 }, Color = "Lava", Material = "Neon" },
				{ Joint = "Tail", Shape = "ell", At = { 1.1, 9.4, 10.2 }, Size = { 0.7, 1.4, 1.2 }, Turn = { -30, 20, 0 }, Color = "Lava", Material = "Neon" },
				{ Joint = "Tail", Shape = "ell", At = { 3.1, 8.5, 12.3 }, Size = { 0.6, 1.1, 1.0 }, Turn = { -30, 45, 0 }, Color = "Lava", Material = "Neon" },
				{ Joint = "Tail", Shape = "ell", At = { -2.25, 8.6, 7.0 }, Size = { 0.3, 0.45, 2.8 }, Color = "Lava", Material = "Neon", Mirror = true },
			},
			MarkLiftStuds = 3,
			Motion = {
				-- The jaw hangs a little open at rest, the lava inside showing: a closed mouth read as a smile (loop pass 2).
				Idle = { StepHz = 0.6, BobStuds = 0.15, NeckSwayDeg = 4, HeadTiltDeg = 4, NeckForwardDeg = 0, HeadUpDeg = 0, WingOutDeg = 0, JawOpenDeg = 10, StanceDeg = 0 },
				Walk = { StepHz = 1.2, LegSwingDeg = 22, WaddleDeg = 6, BobStuds = 0.5 },
				Run = { StepHz = 2.4, LegSwingDeg = 34, WaddleDeg = 7, BobStuds = 1.1, NeckForwardDeg = -8, HeadUpDeg = 6, WingOutDeg = 18, WingFlapDeg = 16, LeanDeg = -10 },
				Alert = { NeckUpDeg = 10, HeadUpDeg = 16, WingOutDeg = 20 },
				Windup = { CrouchStuds = 1.2, NeckBackDeg = 14, WingOutDeg = 10, WiggleDeg = 5, WiggleHz = 3 },
				Pounce = { Seconds = 0.5, LiftStuds = 2.0, LeanDeg = -18 },
				Celebrate = { HopStuds = 0.8, HopHz = 1.8, WingOutDeg = 30, WingFlapDeg = 20, FlapHz = 5, NeckUpDeg = 14, HeadUpDeg = 16 },
				-- The bonk: a head butt.
				Peck = { Seconds = 0.4, NeckDownDeg = -40, HeadDownDeg = -25, WingOutDeg = 0, LeanDeg = -20 },
				JawOpenDeg = 34,
				HonkSeconds = 1.0,
				RunSpeedShare = 0.5,
				TurnPerSecondDeg = 300,
				TailSwayDeg = 12,
			},
		},

		-- A gentle blue whale floating over a bed of cloud, with cloud puff fins and little glowing stars on its back. It swims slow and sweeps its tail.
		sky_whale = {
			Name = "Sky Whale",
			-- Its cloud bed sat on the ground and did not read as floating (G12.5 guardian round 4).
			RaiseStuds = 2.5,
			ReachStuds = 11,
			Call = "whale_call",
			Lunge = "guardian_lunge",
			Colors = {
				-- Pale periwinkle read as a white or lavender ghost in daylight (G12.5 guardian round 3): a saturated sky blue.
				Body = "#4F93E6",
				Belly = "#DCE8FB",
				Groove = "#B8CCF0",
				Cloud = "#F4F1FA",
				CloudShade = "#DCD8EE",
				Star = "#FFE27A",
				EyeWhite = "#FFF6E8",
				Mouth = "#2E4A80",
				Brow = "#2A4272",
			},
			Joints = {
				Body = { Pivot = { 0, 10.5, 0.5 } },
				Head = { Pivot = { 0, 10.5, -4.0 }, Parent = "Body" },
				Jaw = { Pivot = { 0, 8.8, -7.0 }, Parent = "Head" },
				Wing = { Pivot = { -4.6, 8.8, -3.0 }, Parent = "Body", Mirror = true },
				Tail = { Pivot = { 0, 10.6, 9.6 }, Parent = "Body" },
			},
			Pieces = {
				{ Joint = "Body", Shape = "ell", At = { 0, 10.2, 2.0 }, Size = { 11, 9.6, 17 }, Color = "Body" },
				{ Joint = "Body", Shape = "ell", At = { 0, 8.0, 0.6 }, Size = { 9.0, 5.4, 15 }, Color = "Belly" },
				-- Fills the crease where head and body meet, seen from the side.
				{ Joint = "Body", Shape = "ell", At = { 0, 10.2, -0.8 }, Size = { 11.2, 9.8, 7 }, Color = "Body" },
				{ Joint = "Body", Shape = "ell", At = { -2.6, 5.85, -0.6 }, Size = { 0.35, 0.3, 8.0 }, Color = "Groove", Mirror = true },
				{ Joint = "Body", Shape = "ell", At = { -1.6, 5.5, -1.0 }, Size = { 0.35, 0.3, 8.0 }, Color = "Groove", Mirror = true },
				{ Joint = "Body", Shape = "ell", At = { -0.55, 5.35, -1.0 }, Size = { 0.35, 0.3, 8.0 }, Color = "Groove", Mirror = true },
				-- At 0.35 to 0.6 the stars read as specks (G12.5 guardian round 3).
				{ Joint = "Body", Shape = "ball", At = { -1.4, 15.0, 1.0 }, Size = { 0.95 }, Color = "Star", Material = "Neon" },
				{ Joint = "Body", Shape = "ball", At = { 1.2, 14.75, 4.2 }, Size = { 0.8 }, Color = "Star", Material = "Neon" },
				{ Joint = "Body", Shape = "ball", At = { 0.2, 14.7, -1.2 }, Size = { 0.7 }, Color = "Star", Material = "Neon" },
				{ Joint = "Body", Shape = "ball", At = { -0.6, 14.3, 6.6 }, Size = { 0.8 }, Color = "Star", Material = "Neon" },
				{ Joint = "Body", Shape = "ball", At = { 2.6, 14.4, 1.4 }, Size = { 0.65 }, Color = "Star", Material = "Neon" },
				{ Joint = "Body", Shape = "ball", At = { -2.8, 14.2, 3.8 }, Size = { 0.7 }, Color = "Star", Material = "Neon" },
				{ Joint = "Body", Shape = "ball", At = { 1.0, 13.3, 8.4 }, Size = { 0.65 }, Color = "Star", Material = "Neon" },
				{ Joint = "Body", Shape = "ball", At = { -1.8, 12.5, 9.0 }, Size = { 0.55 }, Color = "Star", Material = "Neon" },
				{ Joint = "Body", Shape = "ball", At = { 0, 14.9, -1.8 }, Size = { 1.6 }, Color = "Cloud" },
				-- A low puff on its back read as a cloud, not a blow: a tall spout that bursts at the top.
				-- A stem under balls read as a bone (G12.5 guardian round 2): three water arcs fanning out, droplets at their ends.
				{ Joint = "Body", Shape = "ell", At = { 0, 16.9, -1.7 }, Size = { 0.8, 3.4, 0.8 }, Color = "Cloud" },
				{ Joint = "Body", Shape = "ell", At = { -1.3, 17.4, -1.7 }, Size = { 0.7, 2.6, 0.7 }, Turn = { 0, 0, 38 }, Color = "Cloud", Mirror = true },
				{ Joint = "Body", Shape = "ball", At = { -2.4, 17.2, -1.7 }, Size = { 0.9 }, Color = "CloudShade", Mirror = true },
				{ Joint = "Body", Shape = "ball", At = { 0, 18.8, -1.7 }, Size = { 0.9 }, Color = "Cloud" },
				-- Puffs under the belly read as wheels, then as feet or bubbles (G12.5 guardian rounds 1 to 3): a flat bed wider and longer than the whale.
				{ Joint = "Body", Shape = "ell", At = { 0, 4.6, 0.8 }, Size = { 10.5, 2.8, 14 }, Color = "Cloud" },
				{ Joint = "Body", Shape = "ell", At = { -6.2, 4.5, 0.2 }, Size = { 5.0, 2.4, 7.5 }, Color = "Cloud" },
				{ Joint = "Body", Shape = "ell", At = { 6.2, 4.5, 1.4 }, Size = { 5.0, 2.4, 7.5 }, Color = "CloudShade" },
				{ Joint = "Body", Shape = "ell", At = { -2.0, 4.7, -6.2 }, Size = { 7.0, 2.4, 4.5 }, Color = "CloudShade" },
				{ Joint = "Body", Shape = "ell", At = { 2.0, 4.7, 8.2 }, Size = { 7.0, 2.4, 4.5 }, Color = "Cloud" },
				{ Joint = "Body", Shape = "ell", At = { -3.4, 5.6, 3.6 }, Size = { 4.0, 2.6, 4.0 }, Color = "Cloud" },
				{ Joint = "Body", Shape = "ell", At = { 3.6, 5.6, -2.4 }, Size = { 4.0, 2.6, 4.0 }, Color = "Cloud" },
				{ Joint = "Body", Shape = "ell", At = { 0, 3.8, 0.8 }, Size = { 8.0, 1.6, 11 }, Color = "CloudShade" },
				-- A flat bed alone read as a puddle on the floor (G12.5 guardian round 4): round puffs along its rim.
				{ Joint = "Body", Shape = "ball", At = { -7.6, 5.4, -1.4 }, Size = { 2.6 }, Color = "Cloud" },
				{ Joint = "Body", Shape = "ball", At = { 7.4, 5.3, 3.2 }, Size = { 2.4 }, Color = "Cloud" },
				{ Joint = "Body", Shape = "ball", At = { -4.6, 5.5, -6.6 }, Size = { 2.2 }, Color = "Cloud" },
				{ Joint = "Body", Shape = "ball", At = { 4.4, 5.4, 8.6 }, Size = { 2.4 }, Color = "Cloud" },

				-- As wide and tall as the body, so the two read as one shape: smaller, it pinched a waist between them.
				{ Joint = "Head", Shape = "ell", At = { 0, 10.2, -3.2 }, Size = { 11, 9.6, 13 }, Color = "Body" },
				{ Joint = "Head", Shape = "ell", At = { 0, 8.2, -6.0 }, Size = { 8.0, 4.6, 7.0 }, Color = "Belly" },
				{ Joint = "Head", Shape = "ell", At = { -3.5, 10.8, -8.25 }, Size = { 1.3, 1.5, 0.6 }, Turn = { 0, 35, 0 }, Color = "EyeWhite", Mirror = true },
				{ Joint = "Head", Shape = "ell", At = { -3.58, 10.75, -8.45 }, Size = { 0.8, 1.0, 0.4 }, Turn = { 0, 35, 0 }, Color = "Shade", Mirror = true },
				{ Joint = "Head", Shape = "ball", At = { -3.72, 11.1, -8.6 }, Size = { 0.3 }, Color = "Paper", Mirror = true },
				-- Blush and a small smile read as gentle, not a guard: brows down over the eyes and a wider mouth.
				-- Thin pale brows read as worried, not dangerous (G12.5 guardian round 4): heavy, dark and steep.
				{ Joint = "Head", Shape = "ell", At = { -3.3, 12.1, -8.35 }, Size = { 2.4, 0.75, 0.7 }, Turn = { 0, 35, -26 }, Color = "Brow", Mirror = true },
				{ Joint = "Head", Shape = "ball", At = { -1.2, 14.3, -6.4 }, Size = { 0.4 }, Color = "Star", Material = "Neon", Mirror = true },

				{ Joint = "Jaw", Shape = "ell", At = { 0, 7.9, -8.8 }, Size = { 5.4, 1.6, 2.4 }, Color = "Belly" },
				-- A red lip read as a catfish (G12.5 guardian round 1): a wide dark grin turned up at the corners, and throat grooves under it.
				{ Joint = "Jaw", Shape = "ell", At = { 0, 8.7, -9.45 }, Size = { 6.2, 0.6, 0.6 }, Color = "Mouth" },
				{ Joint = "Jaw", Shape = "ell", At = { -3.25, 9.05, -8.55 }, Size = { 1.3, 0.5, 0.5 }, Turn = { 0, 30, 28 }, Color = "Mouth", Mirror = true },
				-- An underbite: two blunt teeth over the grin.
				{ Joint = "Jaw", Shape = "ell", At = { -1.3, 9.15, -9.55 }, Size = { 0.6, 0.85, 0.45 }, Color = "EyeWhite", Mirror = true },
				{ Joint = "Jaw", Shape = "ell", At = { 0, 7.2, -9.3 }, Size = { 0.3, 1.8, 0.3 }, Turn = { -20, 0, 0 }, Color = "Groove" },
				{ Joint = "Jaw", Shape = "ell", At = { -1.3, 7.25, -9.15 }, Size = { 0.3, 1.7, 0.3 }, Turn = { -20, 0, 0 }, Color = "Groove", Mirror = true },
				{ Joint = "Jaw", Shape = "ell", At = { -2.5, 7.4, -8.7 }, Size = { 0.3, 1.5, 0.3 }, Turn = { -20, 0, 0 }, Color = "Groove", Mirror = true },

				{ Joint = "Wing", Shape = "ell", At = { -5.8, 7.8, -3.0 }, Size = { 4.4, 0.9, 2.6 }, Turn = { 0, -20, -25 }, Color = "Body", Mirror = true },
				{ Joint = "Wing", Shape = "ball", At = { -7.6, 7.0, -3.2 }, Size = { 1.8 }, Color = "Cloud", Mirror = true },
				{ Joint = "Wing", Shape = "ball", At = { -6.4, 6.8, -2.2 }, Size = { 1.5 }, Color = "Cloud", Mirror = true },
				{ Joint = "Wing", Shape = "ball", At = { -8.4, 6.4, -2.4 }, Size = { 1.3 }, Color = "Cloud", Mirror = true },
				{ Joint = "Wing", Shape = "ball", At = { -7.0, 6.4, -4.0 }, Size = { 1.2 }, Color = "CloudShade", Mirror = true },

				-- Level behind the body the flukes were hidden from the front: the tail lifts and the flukes spread past the body's sides.
				-- A thin stalk left the flukes looking detached (G12.5 guardian round 4): a thick stock that tapers into them.
				{ Joint = "Tail", Shape = "ell", At = { 0, 11.4, 11.0 }, Size = { 6.4, 5.4, 7.4 }, Turn = { -20, 0, 0 }, Color = "Body" },
				{ Joint = "Tail", Shape = "ell", At = { 0, 12.8, 13.8 }, Size = { 3.8, 2.6, 4.4 }, Turn = { -25, 0, 0 }, Color = "Body" },
				{ Joint = "Tail", Shape = "ell", At = { -3.8, 13.6, 14.8 }, Size = { 7.6, 1.3, 4.4 }, Turn = { 0, -25, -10 }, Color = "Body", Mirror = true },
				{ Joint = "Tail", Shape = "ball", At = { -6.0, 14.0, 15.6 }, Size = { 1.6 }, Color = "Cloud", Mirror = true },
				{ Joint = "Tail", Shape = "ball", At = { -4.2, 13.9, 16.0 }, Size = { 1.3 }, Color = "Cloud", Mirror = true },
				{ Joint = "Tail", Shape = "ball", At = { -2.2, 13.7, 15.4 }, Size = { 1.1 }, Color = "CloudShade", Mirror = true },
			},
			MarkLiftStuds = 6,
			Motion = {
				Idle = { StepHz = 0.35, BobStuds = 0.8, NeckSwayDeg = 0, HeadTiltDeg = 3, NeckForwardDeg = 0, HeadUpDeg = 0, WingOutDeg = 0, JawOpenDeg = 0, StanceDeg = 0, WingFlapDeg = 14, FlapHz = 0.4 },
				Walk = { StepHz = 0.6, LegSwingDeg = 0, WaddleDeg = 3, BobStuds = 0.8 },
				Run = { StepHz = 1.0, LegSwingDeg = 0, WaddleDeg = 4, BobStuds = 1.2, NeckForwardDeg = 0, HeadUpDeg = -4, WingOutDeg = 10, WingFlapDeg = 24, LeanDeg = -6 },
				Alert = { NeckUpDeg = 0, HeadUpDeg = 6, WingOutDeg = 14 },
				-- It rises before the lunge and dives at the player through it.
				Windup = { CrouchStuds = -1.5, NeckBackDeg = 0, WingOutDeg = 20 },
				Pounce = { Seconds = 0.6, LiftStuds = -2.0, LeanDeg = -12 },
				Celebrate = { HopStuds = 1.4, HopHz = 1.0, WingOutDeg = 20, WingFlapDeg = 30, FlapHz = 2, NeckUpDeg = 0, HeadUpDeg = 10 },
				Peck = { Seconds = 0.5, NeckDownDeg = 0, HeadDownDeg = -10, WingOutDeg = 0, LeanDeg = -16 },
				JawOpenDeg = 14,
				HonkSeconds = 1.4,
				RunSpeedShare = 0.5,
				TurnPerSecondDeg = 200,
				TailSwayDeg = 16,
				TailAxis = "x",
			},
		},

		-- Half the size, on the cloud district's other posts. Raised so it floats at a player's head, not on the grass.
		-- At a head of 1.2 it still read as a half size copy (G12.5 guardian round 2): a bigger head, stubbier fins and a paler coat.
		sky_whale_calf = {
			Base = "sky_whale",
			Scale = 0.5,
			RaiseStuds = 1.25,
			-- A long tail behind a small head still read as a copy (G12.5 guardian round 4): a bigger head, a shorter tail.
			JointScales = { Head = 1.6, Wing = 0.65, Tail = 0.75 },
			Colors = { Body = "#7FB2EE", Brow = "#3A5C9C", Cheek = "#FF9DB5" },
			-- The half size bed hid under its belly, so it read as the Whale scaled down and hovering (loop pass 1, 5): a cloud of its own,
			-- wider than the calf, with puffs round the rim, and blushing cheeks under the eyes.
			AddPieces = {
				{ Joint = "Body", Shape = "ell", At = { 0, 4.6, 0.6 }, Size = { 8.5, 2.6, 10 }, Color = "Cloud" },
				{ Joint = "Body", Shape = "ell", At = { 0, 3.7, 0.6 }, Size = { 6.0, 1.4, 8.0 }, Color = "CloudShade" },
				{ Joint = "Body", Shape = "ball", At = { -4.4, 5.0, -1.0 }, Size = { 2.4 }, Color = "Cloud" },
				{ Joint = "Body", Shape = "ball", At = { 4.2, 4.9, 2.2 }, Size = { 2.2 }, Color = "Cloud" },
				{ Joint = "Body", Shape = "ball", At = { -2.6, 5.1, -4.6 }, Size = { 2.0 }, Color = "CloudShade" },
				{ Joint = "Body", Shape = "ball", At = { 2.4, 5.0, 5.4 }, Size = { 2.2 }, Color = "Cloud" },
				{ Joint = "Head", Shape = "ell", At = { -2.9, 6.9, -5.2 }, Size = { 1.0, 0.7, 0.4 }, Turn = { 0, 35, 0 }, Color = "Cheek", Mirror = true },
			},
			Name = "Sky Whale Calf",
			ReachStuds = 6,
		},
	},
}
