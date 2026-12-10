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
	Districts = { "green", "boardwalk", "harbor", "downtown", "hills", "neon", "skyport", "ember", "cloud" },
	HeightStuds = 3,
	-- From the ring road a pet on a stand stood about 15 pixels tall (G8.3 tiers round 3): a stand pet draws larger than a pet in the room.
	-- At 1.4 a stand pet was still about 25 pixels tall from the street camera (round 4).
	SlotScale = { showcase = 1.8, interior = 1 },
	FinishLooks = {
		Gold = {
			Body = "#F2C430",
			Accent = "#B07A1E",
			Belly = "#FFF0B8",
			Glow = "#FFF3C4",
			-- Metal takes its specular from the body color, so gold reads as polished metal; plastic with reflectance mirrored the sky and went olive.
			Material = "Metal",
			Reflectance = 0,
			-- A ViewportFrame has no sky for metal to mirror, so card previews fall back to plastic or the gold turns mustard.
			Viewport = { Material = "SmoothPlastic" },
			Sparkle = "#FFF1B0",
			SparkleSpread = 180,
			SparkleRate = 10,
			SparkleStuds = 0.7,
			SparkleGlow = 1,
			Glints = { Count = 3, Studs = 0.22, Color = "#FFF6D0", Direction = { -0.35, 0.5, -0.79 }, Twinkle = { Seconds = 2.4, OnShare = 0.75 } },
			Light = { Color = "#FFD36B", Brightness = 1, Range = 6 },
			-- A fill would flatten the metal's shading into a glaze; the pale rim alone separates it from warm rooms.
			Lift = { Fill = "#FFD24A", FillTransparency = 1, Outline = "#FFF1B0", OutlineTransparency = 0.5 },
		},
		Diamond = {
			Body = "#5CCBF2",
			Accent = "#2FA6D8",
			Belly = "#E6F7FF",
			-- Every piece turns to stone, so no cream belly or yellow lure is left to say plain pet.
			TintAll = true,
			TintTone = "Belly",
			KeepRoles = { Eye = true, Shine = true },
			Glow = "#DFF6FF",
			Material = "Glass",
			Reflectance = 0.05,
			Transparency = 0,
			Sparkle = "#E6F6FF",
			SparkleSpread = 180,
			SparkleRate = 24,
			SparkleStuds = 0.8,
			SparkleGlow = 1,
			-- Glints flash in turn, so they read as light catching facets, not as spots.
			Glints = { Count = 6, Studs = 0.36, Color = "Paper", Direction = { -0.35, 0.5, -0.79 }, Twinkle = { Seconds = 1.8, OnShare = 0.75 } },
			Light = { Color = "#BFE6FF", Brightness = 0.9, Range = 6 },
			-- A pale rim and a small crystal cluster on the back say gem before the color does.
			Lift = { Fill = "Paper", FillTransparency = 1, Outline = "#DFF7FF", OutlineTransparency = 0.4 },
			Crystals = { Count = 5, Studs = { 0.26, 0.5 }, Stretch = 1.8, FanDeg = 22, TiltBackDeg = 15, SideShare = 0.2, TopShare = 0.82, BackShare = 0.2, LiftShare = 0.55, Color = "#4CCBF5", Material = "Neon" },
		},
		-- The hue runs in order head to tail and up the body, so neighbouring parts show neighbouring hues and the whole pet shows most of the wheel.
		-- Parts other than the body keep a paler cut (PatternLift toward Paper), so the pet's own pattern survives.
		Rainbow = {
			CycleSeconds = 5,
			Spread = 1.9,
			Axis = { Forward = 0.7, Up = 0.6 },
			-- Shade darkens every hue, so the body stays pastel to keep a lightness floor; only glowing parts run rich.
			Saturation = 0.5,
			-- Neon lifts what it draws, so glowing parts run a little less saturated and darker to stay off pure tones.
			GlowSaturation = 0.6,
			GlowValue = 0.85,
			PatternLift = 0.2,
			-- A small lift on the body too: the far side of a shaded pastel still went brown and swallowed the eyes.
			BodyLift = 0.15,
			KeepTones = { Belly = "Paper" },
			-- A pale outline separates the pet from a warm room; a fill would read as see-through.
			Lift = { Fill = "Paper", FillTransparency = 1, Outline = "Paper", OutlineTransparency = 0.6 },
			Light = { Color = "Paper", Brightness = 1, Range = 6, FollowHue = true },
			Value = 1,
			Material = "SmoothPlastic",
			-- Shaded warm hues go brown; glowing fins and tail keep every hue bright while the shaded body keeps the shape.
			GlowTones = { Accent = true },
			Reflectance = 0,
			Sparkle = "Rainbow",
			SparkleSpread = 180,
			SparkleRate = 18,
			SparkleStuds = 0.7,
			SparkleGlow = 1,
			TintAll = true,
			KeepRoles = { Eye = true, Shine = true },
			Trail = { Lifetime = 0.5, WidthStuds = 0.6 },
		},
	},
	ThemeRoles = { Eye = "Shade", Shine = "Paper", Paper = "Paper" },
	-- Pets walking with their owner. Formation spots are { side, row }: side in SideStuds, rows behind from BehindStuds.
	Follow = {
		Formation = { { -1, 1 }, { 1, 1 }, { 0, 2 }, { -1, 3 }, { 1, 3 }, { 0, 4 }, { -1, 5 } },
		BehindStuds = 4.5,
		-- A little wider and a little quicker: the pets drew level or trailed off to one side as a loose group (loop pass 1, follower motion 6).
		SideStuds = 3.8,
		RowStuds = 4,
		Spring = { Hz = 2, Damping = 0.8 },
		MaxSpeed = 70,
		SnapStuds = 60,
		MoveSpeedMin = 1.2,
		StepHz = 2.6,
		StepFullSpeed = 16,
		StepStuds = 0.55,
		LeanDeg = 6,
		CurbStuds = 0.35,
		HopStuds = 1.4,
		HopSeconds = 0.32,
		FallSharpness = 14,
		-- Over a pillar or a planter the ground ray finds its top: at 2.2 a flyer sank onto a pillar's ball cap.
		HoverLiftStuds = 3.4,
		-- Fliers ride at the owner's shoulder and swimmers at the hip, so each reads as its own kind of follower (loop pass 1, follower motion 6).
		-- Above the head, not at the shoulder: at 5.2 a flier covered the owner's head from behind (attempt 2 read 5).
		HoverLiftByRig = { hover = 7.5, fish = 3.8 },
		TurnSharpness = 9,
		RayUpStuds = 4,
		RayDownStuds = 24,
		RenderStuds = 220,
		ResyncSeconds = 1,
	},
	Motion = {
		AnimateStuds = 90,
		ResyncSeconds = 2,
		-- At 0.07 and 0.11 the bob on a three stud pet was too small to see from the yard.
		BobStuds = 0.22,
		-- Squash and stretch follow the bob and the hop; the volume stays about even.
		-- A land pet that lifted on the bob floated above its own feet: on land only hops leave the ground.
		BobStretch = { Low = 0.93, High = 1.06 },
		HopStretch = { Crouch = 0.85, Takeoff = 1.12, Land = 0.88 },
		HopLandSeconds = 0.1,
		BobHz = 0.55,
		-- With only the head moving a pet read as a statue with a swivel head: the body rocks, nods and takes part of every turn.
		RockDeg = 3,
		RockHz = 0.275,
		NodDeg = 2,
		-- At 0.6 and 120 the head sat pinned on its limit while the body crept after it.
		BodyTurnShare = 0.75,
		TurnMaxDegPerSecond = 140,
		-- A damped spring turns the pet: a small overshoot then a settle reads as weight.
		TurnSpring = { Hz = 1.2, Damping = 0.7 },
		SpringStepMaxSeconds = 0.1,
		-- The head reaches a new target before the body and tilts on arrival, so a glance reads as looking.
		HeadLeadSharpness = 12,
		-- Uncapped, the lead moved the head up to 50 degrees in one frame and the fish's front snapped round.
		HeadTurnMaxDegPerSecond = 300,
		HeadMaxDeg = 35,
		HeadTiltDeg = 3,
		GlanceCrouch = { Seconds = 0.08, Stretch = 0.96 },
		SleepBreath = { Stretch = 0.06, Hz = 0.25, HeadRiseDeg = 2 },
		Beats = {
			EverySeconds = { 6, 12 },
			Land = { "spin", "hop", "peck" },
			Swim = { "dart", "roll" },
			-- At 0.8 s a spin moved 45 degrees a frame at 15 frames a second and could read as a jump.
			SpinSeconds = 1.05,
			SpinCrouchSeconds = 0.1,
			SpinCrouchStretch = 0.92,
			PeckDeg = 25,
			PeckSeconds = 0.4,
			DartStuds = 0.6,
			DartSeconds = 0.6,
			-- At 0.7 s a roll peaked near 800 degrees a second, faster than any other move; fins swinging on top of it added more.
			RollSeconds = 1.1,
			RollLimbShare = 0.5,
			-- A sleeping pet held one pose all night: now and then it settles, dipping its head and shifting a little.
			SleepEverySeconds = { 10, 15 },
			SettleSeconds = 1.2,
			SettleDeg = 6,
			SettleTurnDeg = 10,
			SettleStretch = 0.95,
		},
		GroundedNames = { Ring = true, RingFill = true },
		Limbs = {
			-- A fish swims with its whole body: the rear flexes first and the tail, riding on it, follows Lag seconds behind.
			Taper = { Hinge = "Front", Axis = "Yaw", FlickDeg = 0, SwimDeg = 5 },
			-- A rigid root left the tail sliding 0.15 studs off its end as the rear flexed: it rides on the rear too.
			TailRoot = { Hinge = "Front", Axis = "Yaw", FlickDeg = 0, SwimDeg = 0, Parent = "Taper" },
			Tail = { Hinge = "Front", Axis = "Yaw", FlickDeg = 25, SwimDeg = 15, Lag = 0.15, Parent = "Taper" },
			Wing = { Hinge = "Inner", Axis = "Roll", FlickDeg = 30, SwimDeg = 12 },
			Fin = { Hinge = "Inner", Axis = "Roll", FlickDeg = 20, SwimDeg = 12 },
			Dorsal = { Hinge = "Base", Axis = "Roll", FlickDeg = 10, SwimDeg = 8 },
		},
		Flick = { EverySeconds = { 4, 8 }, Seconds = 0.5, Hz = 3 },
		Swim = { Rigs = { fish = true }, Hz = 1.5, RollDeg = 4 },
		GlanceMinStepDeg = 25,
		GlanceMaxStepDeg = 60,
		-- Head on, a round fish reads as a ball: its glances keep it at least this far to one side.
		SwimGlanceMinDeg = 30,
		SwimGlanceMaxDeg = 50,
		-- A held glance drifts a little so a pose never freezes between beats.
		Wander = { Deg = 7, Hz = 0.1 },
		Drift = { Studs = 0.35, DepthShare = 0.57, Hz = 0.15 },
		Neighbor = { Chance = 0.2, Studs = 16 },
		HopCrouchSeconds = 0.1,
		HopCrouchStuds = 0.15,
		HoverStuds = 0.3,
		HoverHz = 0.35,
		-- At 0.6 the fish's belly grazed its rarity ring and it read as resting, not floating.
		HoverLiftStuds = 1.0,
		BlinkEverySeconds = { 3, 6 },
		BlinkSeconds = 0.12,
		BlinkSquash = 0.12,
		LookStuds = 18,
		LookMaxDeg = 35,
		LookPitchMaxDeg = 12,
		LookSharpness = 5,
		GlanceMaxDeg = 80,
		GlanceEverySeconds = { 2.5, 5 },
		HeadReachShare = 1.25,
		HeadReachPadStuds = 0.25,
		HeadBelowShare = 0.6,
		HopNearStuds = 10,
		-- A slot point further than this from a pet's base moves the pet with it (a home rising out of the ground).
		RebaseStuds = 0.05,
		-- At 1.1 a hop read as a jump out of the stand.
		HopStuds = 0.5,
		HopSeconds = 0.45,
		HopCooldownSeconds = 8,
		SleepDroopDeg = 14,
		SleepBobShare = 0.5,
		RainbowStepHz = 12,
	},
	GlowVfx = { glow = true, neon = true, ember = true },
	Colors = {
		Gold = "#FFCB3D",
		Leaf = "#4FBF6A",
		Glass = "#BFE8FF",
		Silver = "#9AA6B8",
		Legs = "#E8C547",
		-- Neon pushes a strong yellow to a pure lemon; a softer gold glows as moonlight.
		Moon = "#E6C45C",
		Navy = "#2B3A55",
		Pearl = "#F4EEFF",
		Bill = "#FFC23D",
		Pink = "#FF9FB0",
		Cardboard = "#C99A5E",
		Antler = "#C9A36B",
		Bow = "#E8475A",
		Cloud = "#F4F1FA",
		Flame = "#FF8A2A",
		Strap = "#6B4A33",
		Phones = "#34405C",
		Visor = "#3DF2FF",
		Storm = "#5B6478",
	},
	GlassTransparency = 0.2,
	Eyes = {
		Size = { 0.36, 0.46, 0.16 },
		ShineStuds = 0.13,
		ShineOffset = { 0.07, 0.12 },
		Inset = 0.02,
		-- A pale oval behind each eye on a body darker than BelowLuma (0 to 1).
		DarkRim = { BelowLuma = 0.2, Scale = Vector3.new(1.3, 1.24, 0.6), Color = "#E9E2F2" },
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
				Snout = { 0, 1.82, -1.28 },
				Core = { 0, 0.95, 0.15 },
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
				Snout = { 0, 1.98, -0.98 },
				Core = { 0, 0.92, 0.15 },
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
				Snout = { 0, 1.45, -1.15 },
				Core = { 0, 1.5, 0.1 },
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
				Snout = { 0, 1.25, -1.02 },
				Core = { 0, 1.05, 0 },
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
				Snout = { 0, 1.62, -1.92 },
				Core = { 0, 0.92, 0.15 },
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
				Snout = { 0, 2.15, -1.58 },
				Core = { 0, 1.0, 0.35 },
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
				Snout = { 0, 1.85, -1.05 },
				Core = { 0, 1.5, 0.3 },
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
				Snout = { 0, 1.0, -0.85 },
				Core = { 0, 1.0, 0 },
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
		-- A deer's ears stand out sideways and wide: upright pointed ears read as a cat or a fox.
		wide = {
			{ Shape = "ell", At = { -0.22, 0.02, 0.05 }, Size = { 0.78, 0.36, 0.2 }, Role = "Body", Turn = { 0, 0, -20 } },
			{ Shape = "ell", At = { -0.24, 0.03, -0.02 }, Size = { 0.52, 0.2, 0.1 }, Role = "Belly", Turn = { 0, 0, -20 } },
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
		-- One upright fin read as a ball with a flag at phone size: two lobes swept back in a fork say fish.
		fin = {
			{ Shape = "ell", At = { 0, 0.3, 0.42 }, Size = { 0.12, 0.95, 0.55 }, Role = "Accent", Turn = { 42, 0, 0 } },
			{ Shape = "ell", At = { 0, -0.2, 0.42 }, Size = { 0.12, 0.8, 0.5 }, Role = "Accent", Turn = { -42, 0, 0 } },
		},
		-- A whale's tail lies flat: two lobes spread left and right.
		fluke = {
			{ Shape = "ell", At = { -0.42, 0.02, 0.48 }, Size = { 0.95, 0.12, 0.55 }, Role = "Body", Turn = { 0, 28, 0 }, Mirror = true },
		},
		fan = {
			{ Shape = "ell", At = { 0, 0.35, 0.55 }, Size = { 0.14, 1.45, 1.25 }, Role = "Accent", Turn = { 15, 0, 30 } },
			{ Shape = "ell", At = { 0, 0.35, 0.55 }, Size = { 0.14, 1.45, 1.25 }, Role = "Accent", Turn = { 15, 0, -30 } },
		},
		-- Fins rolled into an X read as propeller blades: two sheets that trail back and splay apart.
		veil = {
			{ Shape = "ell", At = { 0, 0.35, 1.0 }, Size = { 0.1, 1.6, 2.1 }, Role = "Accent", Turn = { 20, 16, 0 } },
			{ Shape = "ell", At = { 0, 0.35, 1.0 }, Size = { 0.1, 1.6, 2.1 }, Role = "Accent", Turn = { 20, -16, 0 } },
		},
		flame = {
			{ Shape = "ell", At = { 0, 0.35, 0.35 }, Size = { 0.5, 0.95, 0.5 }, Role = "Accent", Turn = { 20, 0, 0 }, Glow = true },
		},
		-- A fox or wolf brush trails back and a little up with a pale tip: an upright bushy tail read as a squirrel.
		brush = {
			{ Shape = "ell", At = { 0, 0.22, 0.5 }, Size = { 0.72, 0.72, 1.35 }, Role = "Body", Turn = { -22, 0, 0 } },
			{ Shape = "ell", At = { 0, 0.5, 1.2 }, Size = { 0.56, 0.56, 0.72 }, Role = "Belly", Turn = { -28, 0, 0 } },
		},
	},
	-- Extras sit at a rig anchor (Top, Neck, Back, Ear, Snout at the front of the muzzle or beak, Core at the body's middle), on each eye (Anchor Eye:
	-- -z out of the face, x toward the face's middle, written for the eye at -x), or as a patch on a piece at a yaw and pitch.
	-- A piece with a Name moves as that limb (Fin flaps). A rod with ToMid ends at the point between the eyes.
	ExtraKinds = {
		-- Five arms in the face's plane, one pointing up, so it stands on two.
		star = {
			{ Shape = "ring", Anchor = "Core", At = { 0, 0, 0 }, Radius = 1.05, Count = 5, Turn = { 90, 36, 0 }, Size = { 0.82, 0.62, 1.5 }, Role = "Body" },
			{ Shape = "ring", Anchor = "Core", At = { 0, 0, -0.22 }, Radius = 1.2, Count = 5, Turn = { 90, 36, 0 }, Size = { 0.26, 0.3, 0.8 }, Role = "Accent" },
		},
		fins = {
			{ Name = "Fin", Shape = "patch", Yaw = -105, Pitch = -25, Out = 0.3, Size = { 0.7, 0.14, 1.15 }, Turn = { 0, 28, 0 }, Role = "Accent", Mirror = true },
		},
		beak_big = {
			{ Shape = "ell", Anchor = "Snout", At = { 0, 0.04, -0.62 }, Size = { 0.6, 0.24, 1.45 }, Turn = { 5, 0, 0 }, Role = "Accent" },
			{ Shape = "ell", Anchor = "Snout", At = { 0, -0.24, -0.5 }, Size = { 0.52, 0.46, 1.15 }, Turn = { -6, 0, 0 }, Role = "Accent" },
			{ Shape = "ball", Anchor = "Snout", At = { 0, -0.04, -1.32 }, Size = { 0.2 }, Role = "Bill" },
		},
		pearl = {
			{ Shape = "ball", Anchor = "Neck", At = { 0, -0.3, -0.58 }, Size = { 0.74 }, Role = "Pearl", Glow = true },
			{ Shape = "ball", Anchor = "Neck", At = { -0.4, -0.32, -0.5 }, Size = { 0.38 }, Role = "Body", Mirror = true },
		},
		whiskers = {
			{ Shape = "rod", Anchor = "Snout", From = { -0.22, 0.0, 0.08 }, To = { -0.85, 0.12, 0.02 }, Size = { 0.05 }, Role = "Eye", Mirror = true },
			{ Shape = "rod", Anchor = "Snout", From = { -0.22, -0.09, 0.08 }, To = { -0.85, -0.2, 0.02 }, Size = { 0.05 }, Role = "Eye", Mirror = true },
		},
		-- Arms splayed on the ground round the body, each with a curl at the tip.
		tentacles = {
			{ Shape = "ring", Anchor = "Core", At = { 0, -0.78, 0 }, Radius = 1.0, Count = 8, Turn = { 0, 22.5, 0 }, Tilt = 10, Size = { 0.4, 0.3, 1.05 }, Role = "Body" },
			{ Shape = "ring", Anchor = "Core", At = { 0, -0.62, 0 }, Radius = 1.55, Count = 8, Turn = { 0, 22.5, 0 }, Size = { 0.32, 0.32, 0.32 }, Role = "Accent" },
		},
		frills = {
			{ Shape = "ell", Anchor = "Ear", At = { -0.1, -0.05, 0.1 }, Size = { 0.12, 0.75, 0.6 }, Turn = { -20, 0, 30 }, Role = "Accent", Mirror = true },
			{ Shape = "ell", Anchor = "Back", At = { 0, 0.15, -0.35 }, Size = { 0.12, 0.62, 0.55 }, Turn = { -15, 0, 0 }, Role = "Accent" },
			{ Shape = "ell", Anchor = "Back", At = { 0, 0.12, 0.15 }, Size = { 0.12, 0.55, 0.5 }, Turn = { -20, 0, 0 }, Role = "Accent" },
			{ Shape = "ell", Anchor = "Back", At = { 0, 0.02, 0.6 }, Size = { 0.12, 0.48, 0.45 }, Turn = { -25, 0, 0 }, Role = "Accent" },
		},
		glasses = {
			{ Shape = "disc", Anchor = "Eye", At = { 0, 0.02, -0.07 }, Size = { 0.66, 0.08 }, Turn = { 90, 0, 0 }, Role = "Eye" },
			{ Shape = "rod", Anchor = "Eye", From = { 0.28, 0.06, -0.07 }, ToMid = true, Size = { 0.07 }, Role = "Eye" },
		},
		cap = {
			{ Shape = "disc", Anchor = "Top", At = { 0, 0.05, 0.02 }, Size = { 1.0, 0.3 }, Role = "Navy" },
			{ Shape = "ell", Anchor = "Top", At = { 0, 0.3, 0.05 }, Size = { 1.25, 0.34, 1.2 }, Role = "Paper" },
			{ Shape = "ell", Anchor = "Top", At = { 0, -0.04, -0.52 }, Size = { 0.85, 0.08, 0.55 }, Turn = { -8, 0, 0 }, Role = "Navy" },
			{ Shape = "ball", Anchor = "Top", At = { 0, 0.1, -0.5 }, Size = { 0.2 }, Role = "Gold" },
		},
		badge = {
			{ Shape = "box", Anchor = "Neck", At = { 0.32, -0.1, -0.55 }, Size = { 0.22, 0.3, 0.06 }, Turn = { 20, 0, 0 }, Role = "Accent" },
			{ Shape = "disc", Anchor = "Neck", At = { 0.32, -0.32, -0.6 }, Size = { 0.32, 0.07 }, Turn = { 70, 0, 0 }, Role = "Gold" },
		},
		horn = {
			{ Shape = "rod", Anchor = "Snout", From = { 0, 0.35, 0.1 }, To = { 0, 0.62, -0.75 }, Size = { 0.2 }, Role = "Accent", Glow = true },
			{ Shape = "ball", Anchor = "Snout", At = { 0, 0.62, -0.75 }, Size = { 0.2 }, Role = "Accent", Glow = true },
			{ Shape = "rod", Anchor = "Snout", From = { 0, 0.62, -0.75 }, To = { 0, 0.85, -1.5 }, Size = { 0.11 }, Role = "Accent", Glow = true },
		},
		tusks = {
			{ Shape = "ball", Anchor = "Snout", At = { -0.2, -0.08, -0.02 }, Size = { 0.46 }, Role = "Belly", Mirror = true },
			{ Shape = "ell", Anchor = "Snout", At = { -0.17, -0.5, -0.06 }, Size = { 0.14, 0.62, 0.14 }, Turn = { -12, 0, 6 }, Role = "Paper", Mirror = true },
		},
		-- An oval behind each eye, wider than it, so the eye keeps its shine on the dark patch.
		mask = {
			{ Shape = "ell", Anchor = "Eye", At = { -0.06, 0, 0.05 }, Size = { 0.72, 0.58, 0.12 }, Role = "Accent" },
		},
		spikes = {
			{ Shape = "ring", Anchor = "Neck", At = { 0, 0.05, 0 }, Radius = 0.62, Count = 8, Size = { 0.16, 0.16, 0.34 }, Role = "Gold" },
		},
		-- The diamond's top half hides behind the band, so it reads as the knot's triangle.
		bandana = {
			{ Shape = "disc", Anchor = "Neck", At = { 0, 0.04, 0 }, Size = { 1.18, 0.26 }, Role = "Accent" },
			{ Shape = "box", Anchor = "Neck", At = { 0, -0.12, -0.52 }, Size = { 0.5, 0.5, 0.08 }, Turn = { -12, 0, 45 }, Role = "Accent" },
		},
		horns = {
			{ Shape = "ell", Anchor = "Top", At = { -0.38, 0.12, 0.15 }, Size = { 0.22, 0.62, 0.22 }, Turn = { -30, 0, 22 }, Role = "Accent", Mirror = true },
			{ Shape = "ell", Anchor = "Top", At = { -0.5, 0.44, 0.32 }, Size = { 0.14, 0.4, 0.14 }, Turn = { -55, 0, 12 }, Role = "Accent", Mirror = true },
		},
		tuft = {
			{ Shape = "ell", Anchor = "Top", At = { 0, 0.16, 0.05 }, Size = { 0.17, 0.48, 0.17 }, Role = "Body", Turn = { -18, 0, 0 } },
			{ Shape = "ell", Anchor = "Top", At = { 0.13, 0.1, 0.12 }, Size = { 0.13, 0.36, 0.13 }, Role = "Body", Turn = { -24, 0, -28 } },
		},
		crown = {
			{ Shape = "disc", Anchor = "Top", At = { 0, 0.1, 0 }, Size = { 0.82, 0.3 }, Role = "Gold" },
			{ Shape = "ring", Anchor = "Top", At = { 0, 0.34, 0 }, Radius = 0.33, Count = 5, Size = { 0.16, 0.32, 0.16 }, Role = "Gold" },
		},
		-- Tied to the back and floating well over the head, so the silhouette says balloon from any side.
		balloon = {
			{ Shape = "rod", Anchor = "Back", From = { 0.25, 0.1, 0.3 }, To = { 0.6, 2.3, 0.6 }, Size = { 0.05 }, Role = "Paper" },
			{ Shape = "ball", Anchor = "Back", At = { 0.6, 2.3, 0.6 }, Size = { 0.22 }, Role = "Accent" },
			{ Shape = "ell", Anchor = "Back", At = { 0.6, 2.98, 0.6 }, Size = { 1.2, 1.4, 1.2 }, Role = "Accent" },
			{ Shape = "ball", Anchor = "Back", At = { 0.38, 3.25, 0.2 }, Size = { 0.24 }, Role = "Paper" },
		},
		-- Flecks scattered on the back alone were lost from the front: they lie on the body and head all round.
		confetti = {
			{ Shape = "patch", Yaw = 30, Pitch = 50, Size = { 0.58, 0.28, 0.1 }, Turn = { 0, 0, 30 }, Color = "#4DA8FF" },
			{ Shape = "patch", Yaw = 90, Pitch = 20, Size = { 0.58, 0.28, 0.1 }, Turn = { 0, 0, -20 }, Role = "Accent" },
			{ Shape = "patch", Yaw = -45, Pitch = 40, Size = { 0.58, 0.28, 0.1 }, Turn = { 0, 0, 60 }, Color = "Leaf" },
			{ Shape = "patch", Yaw = -100, Pitch = 15, Size = { 0.58, 0.28, 0.1 }, Turn = { 0, 0, -45 }, Color = "#9A5CFF" },
			{ Shape = "patch", Yaw = 150, Pitch = 30, Size = { 0.58, 0.28, 0.1 }, Turn = { 0, 0, 15 }, Color = "Cloud" },
			{ Shape = "patch", Yaw = -160, Pitch = 45, Size = { 0.58, 0.28, 0.1 }, Turn = { 0, 0, -30 }, Color = "#4DA8FF" },
			{ Shape = "patch", On = "Head", Yaw = 130, Pitch = 50, Size = { 0.46, 0.22, 0.1 }, Turn = { 0, 0, 40 }, Role = "Accent" },
			{ Shape = "patch", On = "Head", Yaw = -125, Pitch = 40, Size = { 0.46, 0.22, 0.1 }, Turn = { 0, 0, -25 }, Color = "Leaf" },
			{ Shape = "patch", On = "Head", Yaw = 75, Pitch = 25, Size = { 0.46, 0.22, 0.1 }, Turn = { 0, 0, 10 }, Color = "#9A5CFF" },
			{ Shape = "patch", On = "Head", Yaw = -60, Pitch = 60, Size = { 0.46, 0.22, 0.1 }, Turn = { 0, 0, 70 }, Color = "#4DA8FF" },
			{ Shape = "patch", On = "Head", Yaw = 0, Pitch = 30, Size = { 0.46, 0.22, 0.1 }, Turn = { 0, 0, -50 }, Role = "Accent" },
			{ Shape = "patch", On = "Head", Yaw = 170, Pitch = 62, Size = { 0.46, 0.22, 0.1 }, Turn = { 0, 0, -15 }, Color = "#4DA8FF" },
		},
		-- Held crosswise in the mouth: a round bow on one side, the teeth on the other.
		key = {
			{ Shape = "rod", Anchor = "Snout", From = { -0.85, -0.28, -0.35 }, To = { 0.55, -0.28, -0.35 }, Size = { 0.14 }, Role = "Gold" },
			{ Shape = "disc", Anchor = "Snout", At = { 0.78, -0.28, -0.35 }, Size = { 0.62, 0.12 }, Turn = { 0, 0, 90 }, Role = "Gold" },
			{ Shape = "disc", Anchor = "Snout", At = { 0.78, -0.28, -0.35 }, Size = { 0.28, 0.14 }, Turn = { 0, 0, 90 }, Role = "Accent" },
			{ Shape = "box", Anchor = "Snout", At = { -0.78, -0.46, -0.35 }, Size = { 0.12, 0.24, 0.12 }, Role = "Gold" },
			{ Shape = "box", Anchor = "Snout", At = { -0.56, -0.43, -0.35 }, Size = { 0.12, 0.18, 0.12 }, Role = "Gold" },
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
		-- Two tape bands a hair larger than the box cross on its lid, so it reads as a parcel and not a crate.
		parcel = {
			{ Shape = "box", Anchor = "Back", At = { 0, 0.42, 0.05 }, Size = { 0.95, 0.7, 0.85 }, Turn = { 0, 12, 0 }, Role = "Cardboard" },
			{ Shape = "box", Anchor = "Back", At = { 0, 0.42, 0.05 }, Size = { 0.2, 0.72, 0.87 }, Turn = { 0, 12, 0 }, Role = "Paper" },
			{ Shape = "box", Anchor = "Back", At = { 0, 0.42, 0.05 }, Size = { 0.97, 0.72, 0.2 }, Turn = { 0, 12, 0 }, Role = "Paper" },
		},
		meter = {
			{ Shape = "box", Anchor = "Back", At = { 0, 0.32, 0 }, Size = { 0.62, 0.42, 0.5 }, Role = "Accent" },
			{ Shape = "box", Anchor = "Back", At = { 0, 0.36, -0.26 }, Size = { 0.46, 0.2, 0.04 }, Role = "Moon", Neon = true },
		},
		helmet = {
			{ Shape = "ell", Anchor = "Top", At = { 0, 0.1, 0.05 }, Size = { 1.35, 0.95, 1.4 }, Role = "Accent" },
			{ Shape = "ell", Anchor = "Top", At = { 0, 0.12, 0.05 }, Size = { 0.28, 0.97, 1.42 }, Role = "Paper" },
			{ Shape = "ell", Anchor = "Top", At = { 0, -0.08, -0.58 }, Size = { 1.0, 0.3, 0.3 }, Role = "Glass" },
		},
		-- A beam that forks twice on each side, so it reads as antlers and not horns.
		antlers = {
			{ Shape = "rod", Anchor = "Top", From = { -0.3, -0.05, 0.05 }, To = { -0.62, 0.75, 0.15 }, Size = { 0.13 }, Role = "Antler", Mirror = true },
			{ Shape = "rod", Anchor = "Top", From = { -0.62, 0.75, 0.15 }, To = { -0.98, 1.3, 0.05 }, Size = { 0.1 }, Role = "Antler", Mirror = true },
			{ Shape = "rod", Anchor = "Top", From = { -0.52, 0.5, 0.12 }, To = { -0.4, 1.0, -0.14 }, Size = { 0.08 }, Role = "Antler", Mirror = true },
			{ Shape = "rod", Anchor = "Top", From = { -0.8, 1.02, 0.1 }, To = { -0.66, 1.42, 0.0 }, Size = { 0.08 }, Role = "Antler", Mirror = true },
		},
		bowtie = {
			{ Shape = "ell", Anchor = "Neck", At = { -0.24, 0, -0.5 }, Size = { 0.44, 0.36, 0.14 }, Turn = { 0, 0, -12 }, Role = "Bow", Mirror = true },
			{ Shape = "ball", Anchor = "Neck", At = { 0, 0, -0.54 }, Size = { 0.2 }, Role = "Bow" },
		},
		-- Puffs of cloud on the back and one on the crown.
		cloud = {
			{ Shape = "ball", Anchor = "Back", At = { 0, 0.15, 0 }, Size = { 0.95 }, Role = "Cloud" },
			{ Shape = "ball", Anchor = "Back", At = { -0.42, 0.02, 0.2 }, Size = { 0.72 }, Role = "Cloud", Mirror = true },
			{ Shape = "ball", Anchor = "Back", At = { 0, 0.08, 0.58 }, Size = { 0.74 }, Role = "Cloud" },
			{ Shape = "ball", Anchor = "Top", At = { 0, 0.05, 0.05 }, Size = { 0.62 }, Role = "Cloud" },
		},
		-- Flame tongues round the face, in the face's plane, behind the head.
		flame_mane = {
			{ Shape = "ring", Anchor = "Top", At = { 0, -0.82, 0.35 }, Radius = 0.88, Count = 10, Turn = { 90, 0, 0 }, Size = { 0.45, 0.4, 0.78 }, Role = "Flame", Neon = true },
		},
		-- Pushed up on the forehead under a strap, as a pilot wears them.
		goggles = {
			{ Shape = "disc", Anchor = "Top", At = { 0, -0.2, 0 }, Size = { 1.26, 0.14 }, Role = "Strap" },
			{ Shape = "disc", Anchor = "Top", At = { -0.3, -0.22, -0.55 }, Size = { 0.5, 0.18 }, Turn = { 70, 0, 0 }, Role = "Strap", Mirror = true },
			{ Shape = "disc", Anchor = "Top", At = { -0.3, -0.21, -0.63 }, Size = { 0.36, 0.06 }, Turn = { 70, 0, 0 }, Role = "Glass", Mirror = true },
		},
		halo = {
			{ Shape = "ring", Anchor = "Top", At = { 0, 0.55, 0 }, Radius = 0.42, Count = 8, Size = { 0.34, 0.16, 0.2 }, Turn = { 0, 22.5, 0 }, Role = "Gold", Neon = true },
		},
		headphones = {
			{ Shape = "rod", Anchor = "Top", From = { -0.935, -0.455, 0 }, To = { -0.545, 0.158, 0 }, Size = { 0.2 }, Role = "Phones", Mirror = true },
			{ Shape = "rod", Anchor = "Top", From = { -0.6, 0.12, 0 }, To = { 0.02, 0.33, 0 }, Size = { 0.2 }, Role = "Phones", Mirror = true },
			{ Shape = "disc", Anchor = "Top", At = { -0.92, -0.75, 0 }, Size = { 0.64, 0.32 }, Turn = { 0, 0, 90 }, Role = "Phones", Mirror = true },
			{ Shape = "disc", Anchor = "Top", At = { -1.0, -0.75, 0 }, Size = { 0.42, 0.06 }, Turn = { 0, 0, 90 }, Role = "Accent", Neon = true, Mirror = true },
		},
		mane = {
			{ Shape = "ell", Anchor = "Top", At = { 0, -0.1, 0.32 }, Size = { 0.32, 0.6, 0.55 }, Turn = { -20, 0, 0 }, Role = "Accent" },
			{ Shape = "ell", Anchor = "Top", At = { 0, -0.5, 0.68 }, Size = { 0.34, 0.66, 0.52 }, Turn = { -35, 0, 0 }, Role = "Accent" },
			{ Shape = "ell", Anchor = "Top", At = { 0, -0.95, 0.85 }, Size = { 0.34, 0.62, 0.5 }, Turn = { -50, 0, 0 }, Role = "Accent" },
		},
		-- Two glowing star marks on the flanks, for pets whose Config/Pets row says star but whose body is not a starfish.
		starlets = {
			{ Shape = "patch", Yaw = 75, Pitch = 30, Size = { 0.3, 0.3, 0.1 }, Role = "Moon", Neon = true, Mirror = true },
		},
		-- One glowing band across both eyes, in two halves that meet between them.
		visor = {
			{ Shape = "ell", Anchor = "Eye", At = { 0.18, 0, -0.04 }, Size = { 0.86, 0.46, 0.12 }, Role = "Eye" },
			{ Shape = "ell", Anchor = "Eye", At = { 0.18, 0, -0.09 }, Size = { 0.76, 0.34, 0.12 }, Role = "Visor", Neon = true },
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
		-- A small glow for low tiers: on an Uncommon the full glow light outshone the Legendary marks.
		ember = { Light = { Color = "Accent", Range = 3.5, Brightness = 0.9 } },
	},
	VfxHeightShare = 0.55,
	ParticleLightEmission = 0.6,
	RainbowKeys = 6,
	ShadowMinStuds = 1,
	-- Rarity marks climb by tier: a thin ring at Rare, a firmer one with rising sparkles at Epic; a thicker ring, rising sparkles and a light at Legendary; two rings, orbiting motes
	-- and a slow pulse at Mythic; at Secret the rings run the whole spectrum over a dark ground pool with a drifting aura.
	-- Secret carries no halo or motes: over the gosling's tiara they read as a dotted line and stray dots.
	RarityFx = {
		-- A fill with no ring read as a floor stain: Rare takes a thin ring.
		Rare = { Rings = 1, Bar = 0.8, FillTransparency = 0.8 },
		-- With a ring alone Epic read the same as Rare.
		Epic = { Rings = 1, Bar = 1.4, Sparkles = true },
		-- With sparkles and a pillar alone Legendary read as having no effect at phone size (G12.5 round 4).
		Legendary = { Rings = 1, Bar = 1.8, Sparkles = true, Light = true, Pillar = true, Motes = true },
		Mythic = { Rings = 2, Bar = 1.8, Sparkles = true, Light = true, Pulse = true, Motes = true, Aura = true, Pillar = true },
		Secret = { Rings = 2, Bar = 3, Sparkles = true, Light = true, Pulse = true, Rainbow = true, Aura = true, Pillar = true, FillTransparency = 0.6 },
	},
	-- Neon shifts violet toward pink and pure gold toward lemon, so these tiers use tones that stay apart once lit; the rest use the rarity color.
	RingColors = { Rare = "#2E9BE8", Epic = "#5B5BFF", Legendary = "#C0680C", Mythic = "#E8506A" },
	-- A soft column of light rising from the ring, from Legendary up.
	-- At 2.6 wide its foot showed as a colored square inside the ring.
	-- At 0.6 at its foot the column vanished against a pale wall and Legendary read as Rare (G12.5).
	-- The foot fades in over BaseFadeShare of the height: at full strength on the floor it read as a glass box between the legs.
	Pillar = { HeightStuds = 7, Width = { 1.6, 0.5 }, Transparency = { 0.35, 1 }, BaseFadeShare = 0.2, RainbowSegments = 12 },
	-- At 24 segments the ring read faceted up close.
	-- ReachSkips: parts left out of the ring's reach; a glider's span or a dragon's tail drew a ring far wider than its body.
	Ring = {
		DiameterShare = 1.05,
		Segments = 40,
		OverlapShare = 1.05,
		BarStuds = 0.14,
		BandGapStuds = 0.32,
		LiftStuds = 0.05,
		FillStuds = 0.04,
		FillTransparency = 0.68,
		ReachSkips = { "Wing", "Tail", "Spade", "Spine", "Tuft", "Comet", "Coil", "Band" },
	},
	RainbowSaturation = 0.75,
	-- At 3 motes of 0.24 the Mythic effect did not show at phone size (G12.5 round 3).
	-- At head height beside the face the motes read as round cheek spots (G12.5 round 4): they orbit above and outside the head.
	Motes = { Count = 5, RadiusShare = 0.9, HeightShare = 1.1, Studs = 0.38 },
	Halo = { LiftStuds = 0.7, Radius = 0.62, Count = 14, Studs = 0.2 },
	-- At rate 5 and size 0.3 the Legendary sparkles barely showed at phone size (G12.5 round 3).
	Sparkles = { Texture = "rbxasset://textures/particles/sparkles_main.dds", Rate = 8, Lifetime = { 1.2, 1.8 }, Speed = { 1, 1.6 }, Size = { 0.45, 0 }, Spread = 25 },
	Aura = { Texture = "rbxasset://textures/particles/smoke_main.dds", Rate = 6, Lifetime = { 1.4, 2 }, Speed = { 0.3, 0.6 }, Size = { 1, 2.2 }, Spread = 180, Transparency = 0.55 },
	Light = { Range = 9, Brightness = 1.2 },
	SecretRimRole = "Paper",
	-- Body plans shared by several pets, written for one rig. A pet lists them in Kits; its own fields then apply on top.
	-- On one rig head and muzzle every quad read as a teddy bear and every bird as a duck (G12.5 critics).
	Kits = {
		-- quad: a long tapered muzzle and pale cheek ruffs.
		canine = {
			Pieces = {
				Head = { Size = { 1.55, 1.5, 1.42 } },
				-- At 0.9 deep the wolf and the cinder fox still read as cubs from three quarters.
				Muzzle = { At = { 0, 1.74, -1.34 }, Size = { 0.58, 0.5, 1.1 } },
				Nose = { At = { 0, 1.9, -1.86 }, Size = { 0.24 } },
			},
			Add = {
				{ Name = "Ruff", Shape = "ell", At = { -0.6, 1.68, -0.62 }, Size = { 0.45, 0.6, 0.5 }, Turn = { 0, 0, 40 }, Role = "Belly", Mirror = true },
			},
			Anchors = { Snout = { 0, 1.76, -1.88 } },
		},
		-- quad: a wide head, a small flat muzzle, a pink nose and whiskers.
		feline = {
			Extras = { "whiskers" },
			Pieces = {
				Head = { Size = { 1.9, 1.6, 1.5 } },
				Muzzle = { At = { 0, 1.74, -1.12 }, Size = { 0.7, 0.42, 0.36 } },
				Nose = { At = { 0, 1.9, -1.27 }, Size = { 0.17 }, Color = "Pink" },
			},
		},
		-- quad: long thin legs, a neck, a small head held high and a long muzzle.
		deer = {
			Ears = "wide",
			Pieces = {
				Body = { At = { 0, 1.45, 0.2 }, Size = { 1.3, 1.05, 1.75 } },
				Belly = { At = { 0, 1.32, -0.42 }, Size = { 0.82, 0.72, 0.55 } },
				Head = { At = { 0, 2.6, -0.62 }, Size = { 1.4, 1.35, 1.3 } },
				Muzzle = { At = { 0, 2.3, -1.25 }, Size = { 0.6, 0.52, 0.8 } },
				Nose = { At = { 0, 2.42, -1.62 }, Size = { 0.2 } },
				-- At 0.3 wide the legs read as stilts (G12.5 round 4).
				FrontFoot = { At = { -0.36, 0.62, -0.42 }, Size = { 0.42, 1.25, 0.44 } },
				BackFoot = { At = { -0.38, 0.62, 0.72 }, Size = { 0.44, 1.25, 0.46 } },
			},
			Add = {
				{ Name = "Neck", Shape = "ell", At = { 0, 2.0, -0.42 }, Size = { 0.6, 1.0, 0.6 }, Turn = { -22, 0, 0 }, Role = "Body" },
			},
			Anchors = {
				Ear = { -0.5, 2.95, -0.55 },
				Top = { 0, 3.25, -0.62 },
				Tail = { 0, 1.6, 1.02 },
				Back = { 0, 1.95, 0.25 },
				Neck = { 0, 1.95, -0.5 },
				Snout = { 0, 2.3, -1.62 },
				Core = { 0, 1.45, 0.2 },
			},
		},
		-- quad, on top of deer: a long horse muzzle and a mane in a row down the neck; on the deer muzzle the foals read as dogs.
		horse = {
			RemoveExtras = { "mane" },
			-- Seen from the front a long muzzle foreshortens to a dot: the face is long downward, with the mane behind the head.
			Pieces = {
				Head = { Size = { 1.25, 1.5, 1.3 } },
				Muzzle = { At = { 0, 2.12, -1.22 }, Size = { 0.76, 0.9, 0.85 }, Turn = { 22, 0, 0 } },
				Nose = { At = { 0, 2.02, -1.62 }, Size = { 0.16 } },
				-- On the deer's stick legs the foals looked like they came from another game: sturdier, shorter legs.
				FrontFoot = { At = { -0.36, 0.6, -0.42 }, Size = { 0.44, 1.2, 0.46 } },
				BackFoot = { At = { -0.38, 0.6, 0.72 }, Size = { 0.46, 1.2, 0.48 } },
			},
			Add = {
				{ Name = "Mane", Shape = "ell", At = { 0, 3.05, 0.02 }, Size = { 0.34, 0.65, 0.55 }, Turn = { -15, 0, 0 }, Role = "Accent" },
				{ Name = "Mane", Shape = "ell", At = { 0, 2.55, 0.12 }, Size = { 0.32, 0.6, 0.5 }, Turn = { -25, 0, 0 }, Role = "Accent" },
				{ Name = "Mane", Shape = "ell", At = { 0, 2.1, 0.2 }, Size = { 0.3, 0.55, 0.45 }, Turn = { -35, 0, 0 }, Role = "Accent" },
			},
			Anchors = { Snout = { 0, 2.05, -1.66 } },
		},
		-- quad: a long low body on splayed feet, a wide flat head with the eyes on top and a wide mouth.
		lizard = {
			Ears = "none",
			Pieces = {
				Body = { At = { 0, 0.6, 0.35 }, Size = { 1.35, 0.85, 2.3 } },
				Belly = { At = { 0, 0.45, 0 }, Size = { 1.0, 0.4, 1.6 } },
				Head = { At = { 0, 0.95, -1.05 }, Size = { 1.65, 1.05, 1.35 } },
				Muzzle = { Remove = true },
				Nose = { Remove = true },
				FrontFoot = { At = { -0.82, 0.14, -0.55 }, Size = { 0.6, 0.24, 0.45 } },
				BackFoot = { At = { -0.82, 0.14, 0.95 }, Size = { 0.62, 0.24, 0.5 } },
			},
			Add = {
				{ Name = "Leg", Shape = "ell", At = { -0.62, 0.3, -0.5 }, Size = { 0.32, 0.42, 0.32 }, Turn = { 0, 0, -35 }, Role = "Body", Mirror = true },
				{ Name = "Leg", Shape = "ell", At = { -0.62, 0.3, 0.9 }, Size = { 0.34, 0.42, 0.34 }, Turn = { 0, 0, -35 }, Role = "Body", Mirror = true },
				-- One straight line read as a frown: two halves rising to the corners.
				{ Name = "Smile", Shape = "ell", At = { -0.19, 0.8, -1.66 }, Size = { 0.42, 0.07, 0.1 }, Turn = { 0, 12, -14 }, Role = "Eye", Mirror = true },
			},
			Eyes = { Spread = 0.42, Lift = 0.45 },
			Anchors = {
				Ear = { -0.5, 1.35, -1.0 },
				Tail = { 0, 0.55, 1.4 },
				Top = { 0, 1.47, -1.05 },
				Back = { 0, 1.02, 0.35 },
				Neck = { 0, 0.85, -0.7 },
				Snout = { 0, 0.85, -1.72 },
				Core = { 0, 0.6, 0.35 },
			},
		},
		-- bird: an upright body, folded long wings and a short hooked beak with a dark tip.
		raptor = {
			Pieces = {
				Body = { At = { 0, 1.0, 0.2 }, Size = { 1.4, 1.7, 1.55 }, Turn = { -12, 0, 0 } },
				Belly = { At = { 0, 1.0, -0.42 }, Size = { 1.0, 1.3, 0.7 } },
				Head = { At = { 0, 2.2, -0.25 }, Size = { 1.4, 1.35, 1.35 } },
				Beak = { At = { 0, 2.0, -0.95 }, Size = { 0.42, 0.42, 0.5 }, Turn = { 32, 0, 0 }, Color = "Bill" },
				Wing = { At = { -0.72, 1.2, 0.6 }, Size = { 0.24, 1.0, 1.95 }, Turn = { 30, 0, -4 } },
			},
			Add = {
				{ Name = "Hook", Shape = "ell", At = { 0, 1.78, -1.1 }, Size = { 0.2, 0.3, 0.22 }, Turn = { 20, 0, 0 }, Color = "#3B3F4A" },
				-- With the hooked beak alone the kite read as a robin: a brow sloping down to the middle gives the hunter's stare.
				-- Thick and steep on a round body it read as a famous slingshot bird (G12.5 round 5): thin and nearly level.
			{ Name = "Brow", Shape = "ell", Anchor = "Eye", At = { 0.02, 0.32, -0.03 }, Size = { 0.4, 0.08, 0.1 }, Turn = { 0, 0, -5 }, Role = "Eye" },
			},
			Anchors = { Top = { 0, 2.88, -0.25 }, Snout = { 0, 2.0, -1.12 }, Neck = { 0, 1.6, -0.35 } },
		},
		-- hover: broad wings held open to the front, the lower pair ending in long streamers; the glowing tail lump read as a bee.
		moth = {
			RemoveExtras = { "wings" },
			Pieces = {
				Glowtail = { Remove = true },
				Body = { At = { 0, 1.45, 0.35 }, Size = { 0.8, 0.95, 1.15 } },
				Belly = { At = { 0, 1.35, 0.15 }, Size = { 0.62, 0.7, 0.8 } },
			},
			Add = {
				-- At 1.55 wide the wings read as small ovals beside the head.
				{ Name = "Wing", Shape = "ell", At = { -1.15, 2.25, 0.5 }, Size = { 1.95, 1.4, 0.1 }, Turn = { 0, -12, -28 }, Role = "Body", Mirror = true },
				{ Name = "Wing", Shape = "ell", At = { -0.82, 1.3, 0.55 }, Size = { 0.95, 1.35, 0.1 }, Turn = { 0, -12, 28 }, Role = "Body", Mirror = true },
				{ Name = "Wing", Shape = "ell", At = { -1.02, 0.55, 0.65 }, Size = { 0.28, 1.1, 0.08 }, Turn = { 0, -12, 18 }, Role = "Accent", Mirror = true },
			},
		},
		-- fish: a long heavy body, a wide mouth line, no back fin, flat flukes and a spout over the head.
		whale = {
			Tail = "fluke",
			Pieces = {
				Body = { At = { 0, 1.5, 0.15 }, Size = { 1.6, 1.5, 2.5 } },
				Taper = { At = { 0, 1.55, 1.2 }, Size = { 1.0, 0.95, 1.6 }, Turn = { -8, 0, 0 } },
				-- A face narrower than the body met it in a crease and the whale read as two balls.
				Face = { At = { 0, 1.5, -0.65 }, Size = { 1.7, 1.48, 1.6 } },
				Belly = { At = { 0, 1.15, -0.45 }, Size = { 1.2, 0.7, 1.8 } },
				Lip = { At = { 0, 1.3, -1.42 }, Size = { 0.95, 0.08, 0.12 }, Role = "Eye" },
				Dorsal = { Remove = true },
				Fin = { At = { -0.75, 1.15, -0.2 }, Size = { 0.12, 0.4, 0.85 }, Turn = { 0, -10, -55 } },
			},
			Add = {
				{ Name = "Spout", Shape = "ball", At = { 0, 2.55, -0.55 }, Size = { 0.3 }, Color = "#BFF3FF", Neon = true },
				{ Name = "Spout", Shape = "ball", At = { -0.22, 2.85, -0.5 }, Size = { 0.32 }, Color = "#BFF3FF", Neon = true, Mirror = true },
			},
			Anchors = { Tail = { 0, 1.65, 1.95 }, Top = { 0, 2.22, -0.65 }, Snout = { 0, 1.4, -1.45 } },
		},
		-- hover: a bell over hanging glowing strands; arms splayed on the ground read as an octopus.
		-- Pale thin strands vanished on a light floor and the bell read as a slime: a taller bell, a scalloped rim and longer strands in the body color.
		jelly = {
			RemoveExtras = { "tentacles" },
			Pieces = {
				Head = { At = { 0, 2.15, 0 }, Size = { 2.0, 1.9, 2.0 } },
				Body = { At = { 0, 1.42, 0 }, Size = { 2.05, 0.4, 2.05 }, Role = "Accent", Glow = true },
				Belly = { Remove = true },
				Glowtail = { Remove = true },
			},
			Add = {
				{ Name = "Scallop", Shape = "ring", At = { 0, 1.3, 0 }, Radius = 0.95, Count = 8, Size = { 0.5, 0.3, 0.32 }, Role = "Body" },
				{ Name = "Strand", Shape = "ring", At = { 0, 0.62, 0 }, Radius = 0.55, Count = 5, Size = { 0.2, 1.5, 0.2 }, Role = "Body", Glow = true },
				{ Name = "Strand", Shape = "ring", At = { 0, 0.8, 0 }, Radius = 0.18, Count = 2, Size = { 0.24, 1.1, 0.24 }, Role = "Accent", Glow = true },
			},
			Eyes = { Spread = 0.3, Lift = -0.05 },
		},
		-- drake: bat wings raised from the back, a dark bone along the leading edge and a glowing membrane hanging from it.
		-- An oval frame round an oval membrane read as round mouse ears.
		membrane_wings = {
			RemoveExtras = { "wings" },
			Add = {
				{ Name = "Wing", Shape = "rod", From = { -0.45, 1.55, 0.3 }, To = { -2.0, 2.9, 0.9 }, Size = { 0.16 }, Role = "Body", Mirror = true },
				{ Name = "Wing", Shape = "ell", At = { -1.457, 1.885, 0.682 }, Size = { 2.1, 1.1, 0.08 }, Turn = { 0, 19.5, -36 }, Role = "Accent", Neon = true, Mirror = true },
				-- With the leading bone alone the membrane read as a moth's or a bug's paddle: two finger bones fan down from the tip.
				{ Name = "Wing", Shape = "rod", From = { -2.0, 2.9, 0.9 }, To = { -1.75, 1.45, 0.95 }, Size = { 0.1 }, Role = "Body", Mirror = true },
				{ Name = "Wing", Shape = "rod", From = { -2.0, 2.9, 0.9 }, To = { -1.1, 1.3, 0.75 }, Size = { 0.1 }, Role = "Body", Mirror = true },
			},
		},
	},
	-- Per pet: Kits names body plans from Kits to start from. Pieces replaces fields of a rig piece by Name (Remove = true drops it), Add adds pieces (with an Anchor, on an Eye, or as a patch), Eyes replaces eye fields
	-- (Color and Neon too), Roles maps Wing, Extras adds extra kinds to the ones in Config/Pets and RemoveExtras drops some, Ears and Tail replace those kinds, TailRole colors the tail,
	-- EarScale sizes the ears, Hover and Swim replace the rig's, Material and Reflectance go on every body colored part, Scale sizes the whole pet.
	Pets = {
		-- A dark ball ringed with fuzz and glowing eyes came too close to a famous film's soot creatures (G12.5 round 3):
		-- A charcoal ball with a lit flame on top then read as a cartoon bomb (G12.5 round 4): a coal spirit with glowing cracks,
		-- stub hands and floating sparks.
		ember_soot_sprite = {
			Pieces = {
				Body = { Remove = true },
				Belly = { Remove = true },
				Glowtail = { Remove = true },
				Head = { At = { 0, 1.6, 0 }, Size = { 1.8, 1.65, 1.7 } },
			},
			Add = {
				-- A wisp on the crown read as a gourd from the front: a lump of coal with glowing cracks and nothing on top.
				{ Name = "Crack", Shape = "patch", On = "Head", Yaw = 125, Pitch = 35, Size = { 0.12, 0.6, 0.2 }, Turn = { 0, 0, 30 }, Role = "Accent", Neon = true, Mirror = true },
				{ Name = "Crack", Shape = "patch", On = "Head", Yaw = 75, Pitch = -15, Size = { 0.12, 0.7, 0.2 }, Turn = { 0, 0, -20 }, Role = "Accent", Neon = true, Mirror = true },
				{ Name = "Crack", Shape = "patch", On = "Head", Yaw = 20, Pitch = 60, Size = { 0.12, 0.6, 0.2 }, Turn = { 0, 0, 50 }, Role = "Accent", Neon = true },
				{ Name = "Spark", Shape = "ball", At = { -0.7, 2.75, 0.3 }, Size = { 0.14 }, Role = "Accent", Neon = true },
				{ Name = "Hand", Shape = "ell", At = { -0.88, 1.25, -0.25 }, Size = { 0.32, 0.4, 0.32 }, Turn = { 0, 0, 30 }, Role = "Belly", Mirror = true },
				{ Name = "Spark", Shape = "ball", At = { -1.2, 2.3, 0.1 }, Size = { 0.2 }, Role = "Accent", Neon = true },
				{ Name = "Spark", Shape = "ball", At = { 1.1, 1.0, 0.25 }, Size = { 0.16 }, Color = "#FFD166", Neon = true },
				{ Name = "Spark", Shape = "ball", At = { 0.85, 2.75, 0.3 }, Size = { 0.13 }, Role = "Accent", Neon = true },
			},
			Eyes = { Spread = 0.3, Lift = 0.1 },
		},
		hills_red_fox = { Kits = { "canine" }, Tail = "brush" },
		hills_grey_wolf = {
			Kits = { "canine" },
			Tail = "brush",
			-- A darker saddle over the back says wolf, not a grey cat.
			Add = {
				{ Name = "Saddle", Shape = "patch", Yaw = 0, Pitch = 55, Size = { 1.0, 1.2, 0.3 }, Role = "Accent" },
			},
		},
		neon_glitch_fox = { Kits = { "canine" }, Tail = "brush" },
		-- Near black on a dark row the wolf merged with its neighbours: violet cracks glow through the coat.
		ember_obsidian_wolf = {
			Kits = { "canine" },
			Tail = "brush",
			Add = {
				{ Name = "Crack", Shape = "patch", Yaw = 0, Pitch = 60, Size = { 0.14, 0.9, 0.3 }, Role = "Accent", Neon = true },
				{ Name = "Crack", Shape = "patch", Yaw = 70, Pitch = 20, Size = { 0.12, 0.7, 0.3 }, Turn = { 0, 0, 25 }, Role = "Accent", Neon = true, Mirror = true },
			},
		},
		cloud_wind_fox = { Kits = { "canine" }, Tail = "brush" },
		-- The gold spike ring read as a bear in a collar, and spine rings round the coat read as a bumpy back: spines stand out from the back and crown only.
		hills_hedgehog = {
			RemoveExtras = { "spikes" },
			Ears = "none",
			Pieces = {
				Head = { Color = "#E8CFA8" },
				Muzzle = { At = { 0, 1.74, -1.28 }, Size = { 0.5, 0.45, 0.78 } },
				Nose = { At = { 0, 1.82, -1.68 } },
				-- The coat hides the back feet.
				BackFoot = { Remove = true },
			},
			Add = {
				{ Name = "Ear", Shape = "ball", At = { -0.55, 2.55, -0.62 }, Size = { 0.32 }, Color = "#E8CFA8", Mirror = true },
				{ Name = "Coat", Shape = "ell", At = { 0, 1.55, 0.25 }, Size = { 1.9, 1.8, 2.1 }, Color = "#5E4330" },
				{ Name = "Spine", Shape = "ell", At = { -0.35, 2.3, 0.0 }, Size = { 0.24, 0.24, 1.0 }, Turn = { -55, -15, 0 }, Color = "#4A3424", Mirror = true },
				{ Name = "Spine", Shape = "ell", At = { -0.62, 1.98, 0.45 }, Size = { 0.24, 0.24, 1.0 }, Turn = { -35, -30, 0 }, Color = "#4A3424", Mirror = true },
				{ Name = "Spine", Shape = "ell", At = { -0.82, 1.5, 0.62 }, Size = { 0.24, 0.24, 1.0 }, Turn = { -15, -45, 0 }, Color = "#4A3424", Mirror = true },
				{ Name = "Spine", Shape = "ell", At = { -0.32, 1.92, 0.88 }, Size = { 0.24, 0.24, 1.0 }, Turn = { -25, -15, 0 }, Color = "#4A3424", Mirror = true },
				{ Name = "Spine", Shape = "ell", At = { -0.78, 1.12, 0.4 }, Size = { 0.22, 0.22, 0.9 }, Turn = { 0, -60, 0 }, Color = "#4A3424", Mirror = true },
				-- With fewer spines the dome read as an otter's back (G12.5 round 4).
				{ Name = "Spine", Shape = "ell", At = { -0.62, 2.35, -0.08 }, Size = { 0.24, 0.24, 1.0 }, Turn = { -70, -25, 0 }, Color = "#4A3424", Mirror = true },
				{ Name = "Spine", Shape = "ell", At = { 0, 2.42, 0.32 }, Size = { 0.24, 0.24, 1.0 }, Turn = { -50, 0, 0 }, Color = "#4A3424" },
				{ Name = "Spine", Shape = "ell", At = { 0, 2.05, 0.98 }, Size = { 0.24, 0.24, 1.0 }, Turn = { -25, 0, 0 }, Color = "#4A3424" },
			},
		},
		-- One cream ball on a quad read as a squirrel or a teddy: dark and pale stripes down the back, cheek pouches and a small muzzle.
		-- Back stripes were hidden from the front and the bushy tail said squirrel: stripes run along each flank and through
		-- the eye, and the tail is the thin long one.
		hills_chipmunk = {
			RemoveExtras = { "stripes" },
			EarScale = 0.8,
			Tail = "long",
			Pieces = {
				Muzzle = { At = { 0, 1.74, -1.15 }, Size = { 0.62, 0.42, 0.4 } },
			},
			Add = {
				{ Name = "Pouch", Shape = "ball", At = { -0.45, 1.7, -0.95 }, Size = { 0.55 }, Role = "Belly", Mirror = true },
				{ Name = "Stripe", Shape = "patch", Yaw = -90, Pitch = 36, Size = { 1.25, 0.14, 0.3 }, Role = "Accent", Mirror = true },
				{ Name = "Stripe", Shape = "patch", Yaw = -90, Pitch = 16, Size = { 1.15, 0.14, 0.3 }, Role = "Accent", Mirror = true },
				{ Name = "Stripe", Shape = "patch", On = "Head", Yaw = -128, Pitch = 18, Size = { 0.55, 0.1, 0.3 }, Role = "Accent", Mirror = true },
			},
		},
		-- Brown spots on brown were lost and short legs read as a cat: long legs, wide ears and white spots.
		hills_fawn = {
			Kits = { "deer" },
			RemoveExtras = { "spots" },
			TailRole = "Belly",
			Add = {
				{ Name = "Spot", Shape = "patch", Yaw = 70, Pitch = 35, Size = { 0.22, 0.22, 0.1 }, Role = "Paper", Mirror = true },
				{ Name = "Spot", Shape = "patch", Yaw = 125, Pitch = 22, Size = { 0.18, 0.18, 0.1 }, Role = "Paper", Mirror = true },
			},
		},
		hills_stag = { Kits = { "deer" } },
		hills_spirit_stag = { Kits = { "deer" } },
		-- A grey quad with white stripes all round read as a bear: a low wide body, a black head with a white blaze down the face and white cheeks.
		-- Near black all over it read as a skunk and a long blaze stood off the head like a fin: a grey body under the dark head, a short blaze.
		hills_badger = {
			RemoveExtras = { "stripes" },
			EarScale = 0.7,
			Pieces = {
				Body = { At = { 0, 0.8, 0.2 }, Size = { 1.85, 1.1, 2.0 } },
				Belly = { At = { 0, 0.7, -0.55 }, Size = { 1.2, 0.8, 0.6 } },
				Head = { At = { 0, 1.85, -0.6 }, Size = { 1.65, 1.45, 1.5 }, Color = "#2F333A" },
				Muzzle = { At = { 0, 1.68, -1.28 }, Size = { 0.6, 0.45, 0.7 }, Role = "Accent" },
				Nose = { At = { 0, 1.82, -1.62 } },
				FrontFoot = { Color = "#2F333A" },
				BackFoot = { Color = "#2F333A" },
			},
			Add = {
				{ Name = "Blaze", Shape = "patch", On = "Head", Yaw = 180, Pitch = 24, Size = { 0.32, 0.8, 0.3 }, Role = "Accent" },
				{ Name = "Cheek", Shape = "patch", On = "Head", Yaw = 128, Pitch = -12, Size = { 0.5, 0.72, 0.3 }, Role = "Accent", Mirror = true },
			},
			Anchors = { Ear = { -0.52, 2.42, -0.5 }, Top = { 0, 2.58, -0.6 }, Neck = { 0, 1.25, -0.6 }, Snout = { 0, 1.7, -1.62 } },
		},
		-- Glowing green spots on a green quad read as a caterpillar: a cat's face, long dark ear tufts, wide cheek ruffs, dark spots and a gem on the collar.
		hills_emerald_lynx = {
			Kits = { "feline" },
			RemoveExtras = { "spots" },
			Add = {
				{ Name = "Ruff", Shape = "ell", At = { -0.72, 1.62, -0.6 }, Size = { 0.5, 0.75, 0.5 }, Turn = { 0, 0, 30 }, Role = "Belly", Mirror = true },
				{ Name = "Spot", Shape = "patch", Yaw = 60, Pitch = 35, Size = { 0.24, 0.24, 0.1 }, Role = "Accent", Mirror = true },
				{ Name = "Spot", Shape = "patch", Yaw = 110, Pitch = 15, Size = { 0.2, 0.2, 0.1 }, Role = "Accent", Mirror = true },
				{ Name = "Gem", Shape = "ball", Anchor = "Neck", At = { 0, -0.12, -0.6 }, Size = { 0.36 }, Color = "#3DF2A0", Neon = true },
				{ Name = "EarTuft", Shape = "ell", Anchor = "Ear", At = { 0, 0.55, 0 }, Size = { 0.09, 0.42, 0.09 }, Color = "#2F333A", Mirror = true },
			},
			-- At 1.25 the tall rounded ears read as a rabbit's: short ears with dark tufts.
			EarScale = 0.85,
		},
		-- A gold bear in a red bow tie came close to two famous bears (G12.5 round 3): an amber cub with a cream muzzle and
		-- honey dripping from the top of its head.
		hills_honey_bear = {
			Pieces = { Muzzle = { Role = "Belly" } },
			Add = {
				{ Name = "Honey", Shape = "ell", Anchor = "Top", At = { 0, -0.05, 0.05 }, Size = { 1.05, 0.34, 0.95 }, Role = "Accent", Glow = true },
				{ Name = "Drip", Shape = "ell", Anchor = "Top", At = { -0.38, -0.32, -0.2 }, Size = { 0.2, 0.46, 0.2 }, Role = "Accent", Glow = true, Mirror = true },
				{ Name = "Drip", Shape = "ell", Anchor = "Top", At = { 0.05, -0.36, -0.42 }, Size = { 0.18, 0.4, 0.18 }, Role = "Accent", Glow = true },
			},
		},
		-- Long and low on its side it read as an otter: a cub sitting up, holding a honey pot.
		hills_grizzly_cub = {
			Scale = 1.2,
			Pieces = {
				Body = { At = { 0, 1.05, 0.2 }, Size = { 1.75, 1.75, 1.55 } },
				Belly = { At = { 0, 0.95, -0.4 }, Size = { 1.3, 1.35, 0.8 } },
				Head = { At = { 0, 2.4, -0.25 }, Size = { 1.85, 1.7, 1.6 } },
				Muzzle = { At = { 0, 2.1, -0.98 }, Size = { 0.82, 0.58, 0.5 } },
				Nose = { At = { 0, 2.28, -1.22 } },
				FrontFoot = { At = { -0.55, 1.35, -0.72 }, Size = { 0.45, 0.62, 0.45 } },
				BackFoot = { At = { -0.62, 0.3, -0.5 }, Size = { 0.62, 0.45, 0.78 }, Role = "Belly" },
			},
			Add = {
				{ Name = "Pot", Shape = "ell", At = { 0, 1.15, -0.95 }, Size = { 0.8, 0.75, 0.72 }, Color = "#C98A3A" },
				{ Name = "Honey", Shape = "disc", At = { 0, 1.5, -0.95 }, Size = { 0.6, 0.14 }, Role = "Gold" },
			},
			Anchors = { Ear = { -0.55, 3.05, -0.2 }, Top = { 0, 3.25, -0.25 }, Neck = { 0, 1.72, -0.3 }, Snout = { 0, 2.12, -1.22 } },
		},
		-- A glowing ball under small wings read as a firefly: broad pale wings with long tails, held open.
		hills_luna_moth = { Kits = { "moth" } },
		-- A white heart of two lobes over the face, an eye on each: the mask extra read as a duckling.
		-- Lying long on the bird rig in one cream it read as a seal: an upright golden body, so the white heart face stands out.
		-- Sunk into the head the lobes showed only as rims round the eyes and it read as a chick: the heart is larger and stands forward.
		hills_barn_owl = {
			RemoveExtras = { "mask" },
			-- A small pale hooked beak: the rig's wide bill read as a duck.
			Pieces = {
				Body = { At = { 0, 1.05, 0.1 }, Size = { 1.6, 1.9, 1.45 }, Color = "#D9A866" },
				Belly = { At = { 0, 0.95, -0.45 }, Size = { 1.15, 1.4, 0.7 } },
				Head = { At = { 0, 2.35, -0.15 }, Size = { 1.75, 1.5, 1.5 }, Color = "#D9A866" },
				Beak = { At = { 0, 2.18, -0.98 }, Size = { 0.3, 0.42, 0.3 }, Color = "#E8C89A" },
				Wing = { At = { -0.82, 1.15, 0.2 }, Size = { 0.26, 1.3, 1.1 }, Turn = { 0, 0, -6 }, Color = "#C9944F" },
			},
			Add = {
				{ Name = "Face", Shape = "ell", At = { -0.36, 2.34, -0.86 }, Size = { 0.95, 1.3, 0.3 }, Turn = { 0, -14, 12 }, Role = "Belly", Mirror = true },
			},
			Eyes = { Each = "Face", Spread = 0.05, Lift = 0.12 },
			Anchors = { Ear = { -0.45, 2.95, -0.15 }, Top = { 0, 3.1, -0.15 }, Neck = { 0, 1.75, -0.4 }, Snout = { 0, 2.2, -0.95 }, Back = { 0, 1.75, 0.35 } },
		},
		-- Dark birds with a white belly on the bird rig read as penguins, and blades along the body were lost from the front:
		-- a swift never lands, so it hovers on long wings spread wide in a crescent, with a pale throat and a forked tail.
		-- Long thin swept wings showed only an edge and read as a stick: they are shorter and broader and rise straight out in a steep V.
		skyport_swift = {
			Hover = true,
			Pieces = {
				Body = { At = { 0, 1.3, 0.2 }, Size = { 1.2, 1.1, 1.9 } },
				Belly = { At = { 0, 1.5, -0.72 }, Size = { 0.62, 0.5, 0.3 } },
				Head = { At = { 0, 1.85, -0.55 }, Size = { 1.3, 1.2, 1.25 } },
				Beak = { At = { 0, 1.75, -1.2 }, Size = { 0.24, 0.14, 0.24 }, Color = "Strap" },
				Wing = { At = { -1.4, 2.1, 0.45 }, Size = { 1.7, 0.16, 0.95 }, Turn = { 0, 0, -38 } },
				Foot = { At = { -0.3, 0.78, -0.1 }, Size = { 0.3, 0.12, 0.35 } },
			},
			Add = {
				{ Name = "Wing", Shape = "ell", At = { -0.85, 1.52, 0.3 }, Size = { 1.05, 0.16, 0.75 }, Turn = { 0, 0, -20 }, Role = "Body", Mirror = true },
			},
			Tail = "fin",
			TailRole = "Body",
			Anchors = { Tail = { 0, 1.35, 1.1 }, Top = { 0, 2.45, -0.55 } },
		},
		-- The rig's round bill and fan read as a duckling: a raptor's hooked beak, the red kite's pale head and forked tail.
		skyport_kite_hawk = {
			Kits = { "raptor" },
			Pieces = { Head = { Color = "#D9D6CF" } },
			Tail = "fin",
			TailRole = "Body",
		},
		-- A duck in goggles: a raptor with a dark cap and tear stripes, red racing bands on the wings.
		-- Folded flat on a pale body it read as a pigeon: a slate back and the wings swept back from the shoulders.
		skyport_jet_falcon = {
			Kits = { "raptor" },
			Tail = "stub",
			TailRole = "Body",
			-- Folded at its sides over a white chest it read as a penguin: wings spread out and swept back, a small grey chest.
			Pieces = {
				Wing = { At = { -1.3, 1.55, 0.45 }, Size = { 2.0, 0.16, 0.95 }, Turn = { 0, 25, -12 } },
				Belly = { Size = { 0.8, 1.0, 0.5 } },
			},
			Add = {
				{ Name = "Cap", Shape = "ell", At = { 0, 2.55, -0.2 }, Size = { 1.3, 0.75, 1.25 }, Color = "#3E4654" },
				{ Name = "Tear", Shape = "ell", Anchor = "Eye", At = { 0, -0.38, 0.02 }, Size = { 0.15, 0.42, 0.1 }, Color = "#3E4654" },
				{ Name = "Band", Shape = "ell", At = { -1.35, 1.6, 0.5 }, Size = { 1.6, 0.2, 0.22 }, Turn = { 0, 25, -12 }, Role = "Accent", Mirror = true },
				-- A plain pale chest still read as a penguin (G12.5 round 4): a red racing stripe down the chest.
				{ Name = "Stripe", Shape = "patch", On = "Belly", Yaw = 180, Pitch = 0, Size = { 0.2, 0.75, 0.2 }, Role = "Accent" },
			},
		},
		-- A short muzzle and round head read as a bear cub (G12.5 round 4): the canine muzzle and longer floppy ears.
		skyport_pilot_pup = { Kits = { "canine" }, EarScale = 1.3 },
		-- The same bear and bushy tail as the chipmunk: a gliding membrane spread between the legs, a flat tail, big night eyes and goggles.
		-- Tucked under the body the membrane was lost and the brush read as a beaver's paddle: the membrane spreads wide past
		-- the body with a pale fringe, and the tail is the squirrel's own.
		skyport_flying_squirrel = {
			RemoveExtras = { "wings" },
			Extras = { "goggles" },
			Tail = "bushy",
			Pieces = {
				Body = { At = { 0, 0.9, 0.2 }, Size = { 1.6, 1.05, 1.85 } },
			},
			Add = {
				{ Name = "Glide", Shape = "ell", At = { -1.0, 0.95, 0.2 }, Size = { 1.2, 0.1, 1.9 }, Turn = { 0, 0, 8 }, Role = "Belly", Mirror = true },
				{ Name = "Glide", Shape = "ell", At = { -0.95, 1.0, 0.2 }, Size = { 1.05, 0.12, 1.72 }, Turn = { 0, 0, 8 }, Role = "Body", Mirror = true },
			},
			Eyes = { Size = { 0.44, 0.54, 0.18 } },
		},
		-- A drake with a dog's snout read as a goat: an eagle's white head and hooked gold beak on the lion body, feathered wings raised and a tufted tail.
		skyport_night_griffin = {
			RemoveExtras = { "wings" },
			Pieces = {
				Head = { Role = "Belly" },
				Snout = { Remove = true },
				Nostril = { Remove = true },
			},
			Add = {
				{ Name = "Beak", Shape = "ell", At = { 0, 2.2, -1.35 }, Size = { 0.5, 0.45, 0.6 }, Turn = { 30, 0, 0 }, Role = "Accent" },
				{ Name = "Hook", Shape = "ell", At = { 0, 1.95, -1.55 }, Size = { 0.25, 0.35, 0.25 }, Turn = { 20, 0, 0 }, Role = "Accent" },
				-- All navy it read as the thunderbird's twin: a tawny lion body under indigo night wings.
				{ Name = "Wing", Shape = "ell", At = { -1.18, 1.86, 0.41 }, Size = { 1.6, 0.42, 0.1 }, Turn = { 0, 20, -15 }, Role = "Accent", Mirror = true },
				{ Name = "Wing", Shape = "ell", At = { -1.03, 2.16, 0.36 }, Size = { 1.6, 0.42, 0.1 }, Turn = { 0, 20, -40 }, Color = "#2E3A6E", Mirror = true },
				{ Name = "Wing", Shape = "ell", At = { -0.77, 2.38, 0.27 }, Size = { 1.6, 0.42, 0.1 }, Turn = { 0, 20, -65 }, Color = "#2E3A6E", Mirror = true },
				{ Name = "Tuft", Shape = "ball", Anchor = "Tail", At = { 0, 0.4, 1.75 }, Size = { 0.5 }, Role = "Accent" },
			},
			Anchors = { Snout = { 0, 2.2, -1.6 } },
		},
		skyport_comet_moth = {
			Kits = { "moth" },
			Add = {
				{ Name = "Trail", Shape = "ell", At = { 0, 1.4, 1.4 }, Size = { 0.3, 0.3, 1.6 }, Turn = { -15, 0, 0 }, Role = "Accent", Neon = true },
			},
		},
		-- A white bird rig with small wings read as a duck: an albatross glides on long thin wings held straight out, dark on top,
		-- with a pale hooked bill.
		skyport_albatross = {
			Hover = true,
			RemoveExtras = { "wings" },
			Pieces = {
				Wing = { Remove = true },
				Foot = { Remove = true },
				Beak = { At = { 0, 1.92, -1.15 }, Size = { 0.34, 0.3, 0.8 }, Color = "#F2C98A" },
			},
			Add = {
				{ Name = "Wing", Shape = "ell", At = { -2.1, 1.3, 0.25 }, Size = { 2.9, 0.14, 0.62 }, Turn = { 0, 6, -8 }, Role = "Accent", Mirror = true },
				{ Name = "Hook", Shape = "ell", At = { 0, 1.82, -1.55 }, Size = { 0.2, 0.3, 0.2 }, Turn = { 30, 0, 0 }, Color = "#D9A86B" },
				{ Name = "Brow", Shape = "patch", On = "Head", Yaw = 150, Pitch = 24, Size = { 0.34, 0.14, 0.3 }, Color = "Silver", Mirror = true },
			},
		},
		-- A yellow quad with round ears and a few small spots read as a hamster: a cat's face, a long lean body, bold spots
		-- and the black tear lines.
		skyport_mach_cheetah = {
			Kits = { "feline" },
			RemoveExtras = { "spots" },
			Pieces = {
				Body = { At = { 0, 1.0, 0.3 }, Size = { 1.4, 1.2, 2.3 } },
				BackFoot = { At = { -0.48, 0.2, 1.0 } },
			},
			Add = {
				{ Name = "Spot", Shape = "patch", Yaw = -70, Pitch = 30, Size = { 0.24, 0.24, 0.1 }, Role = "Accent", Mirror = true },
				{ Name = "Spot", Shape = "patch", Yaw = -100, Pitch = 10, Size = { 0.22, 0.22, 0.1 }, Role = "Accent", Mirror = true },
				{ Name = "Spot", Shape = "patch", Yaw = -40, Pitch = 45, Size = { 0.22, 0.22, 0.1 }, Role = "Accent", Mirror = true },
				{ Name = "Spot", Shape = "patch", Yaw = -125, Pitch = 30, Size = { 0.2, 0.2, 0.1 }, Role = "Accent", Mirror = true },
				{ Name = "Tear", Shape = "patch", On = "Head", Yaw = 150, Pitch = -8, Size = { 0.09, 0.55, 0.3 }, Role = "Accent", Mirror = true },
			},
			Anchors = { Tail = { 0, 1.05, 1.4 } },
		},
		-- Raised wings with glowing yellow tips and a blue belly: with the small wings it read as a penguin.
		-- With the rig's flat bill it still read as a duck: a raptor's hooked beak and a glowing crest.
		skyport_thunderbird = {
			Kits = { "raptor" },
			RemoveExtras = { "wings" },
			Pieces = {
				Belly = { Color = "#5B86DE" },
			},
			Add = {
				{ Name = "Wing", Shape = "ell", At = { -1.15, 1.95, 0.35 }, Size = { 0.18, 1.6, 1.3 }, Turn = { -12, 0, 42 }, Role = "Body", Mirror = true },
				{ Name = "Bolt", Shape = "ell", At = { -1.72, 2.55, 0.4 }, Size = { 0.16, 0.7, 0.5 }, Turn = { -12, 0, 42 }, Role = "Accent", Neon = true, Mirror = true },
				{ Name = "Crest", Shape = "ell", Anchor = "Top", At = { 0, 0.12, 0.05 }, Size = { 0.1, 0.55, 0.32 }, Turn = { -25, 0, 0 }, Role = "Accent", Neon = true },
				{ Name = "Crest", Shape = "ell", Anchor = "Top", At = { 0, 0.02, 0.38 }, Size = { 0.1, 0.42, 0.28 }, Turn = { -40, 0, 0 }, Role = "Accent", Neon = true },
			},
		},
		-- A long dark bird read as a seal, and a navy chick still did, its scarf tail a tusk: a round yellow chick, larger than the rest, under its own storm cloud with a bolt.
		skyport_stormchick = {
			Scale = 1.2,
			RemoveExtras = { "scarf" },
			Pieces = {
				Body = { At = { 0, 1.2, 0.1 }, Size = { 2.0, 1.95, 1.85 } },
				Belly = { At = { 0, 1.05, -0.55 }, Size = { 1.4, 1.35, 0.8 } },
				Head = { At = { 0, 2.3, -0.25 }, Size = { 1.6, 1.45, 1.45 } },
				Beak = { At = { 0, 2.12, -1.0 }, Size = { 0.38, 0.26, 0.38 }, Color = "Bill" },
				Wing = { At = { -1.0, 1.3, 0.1 }, Size = { 0.28, 0.75, 0.95 }, Turn = { 0, 0, -20 } },
				Foot = { Color = "Bill" },
			},
			Add = {
				{ Name = "Cloud", Shape = "ball", At = { 0.35, 4.05, -0.1 }, Size = { 0.95 }, Color = "Storm" },
				{ Name = "Cloud", Shape = "ball", At = { -0.2, 3.95, -0.05 }, Size = { 0.75 }, Color = "Storm" },
				{ Name = "Cloud", Shape = "ball", At = { 0.9, 3.92, -0.05 }, Size = { 0.7 }, Color = "Storm" },
				{ Name = "Cloud", Shape = "ball", At = { 0.4, 3.9, 0.35 }, Size = { 0.72 }, Color = "Storm" },
				{ Name = "Bolt", Shape = "box", At = { 0.62, 3.5, -0.25 }, Size = { 0.14, 0.45, 0.1 }, Turn = { 0, 0, 20 }, Color = "#FFE45C", Neon = true },
				{ Name = "Bolt", Shape = "box", At = { 0.55, 3.15, -0.25 }, Size = { 0.13, 0.4, 0.1 }, Turn = { 0, 0, -25 }, Color = "#FFE45C", Neon = true },
			},
			Anchors = { Top = { 0, 3.02, -0.25 }, Neck = { 0, 2.02, -0.35 }, Snout = { 0, 2.12, -1.15 }, Back = { 0, 2.1, 0.4 }, Ear = { -0.45, 2.85, -0.25 } },
		},
		skyport_aurora_owl = {
			Pieces = {
				Beak = { At = { 0, 1.92, -1.02 }, Size = { 0.3, 0.42, 0.3 }, Color = "#E8C89A" },
			},
			Add = {
				{ Name = "Face", Shape = "ell", At = { -0.3, 2.18, -0.88 }, Size = { 0.72, 0.95, 0.32 }, Turn = { 0, -18, 10 }, Role = "Belly", Mirror = true },
			},
			Eyes = { Each = "Face", Spread = 0.05, Lift = 0.12 },
		},
		-- A small hooked gold beak: the rig's wide bill read as a duck.
		-- With folded wings and a short tail it read as a cardinal: raised wings of flame feathers, long glowing tail plumes and a flame crest.
		ember_phoenix = {
			RemoveExtras = { "wings", "tuft" },
			Tail = "none",
			Pieces = {
				Beak = { At = { 0, 1.95, -1.0 }, Size = { 0.36, 0.4, 0.4 }, Color = "#FFC23D" },
				Wing = { Remove = true },
				-- A round red chick with a yellow crest read too close to a famous fire starter (G12.5 round 4): a slimmer, taller crimson body.
				Body = { At = { 0, 1.0, 0.2 }, Size = { 1.35, 1.75, 1.7 } },
				Belly = { At = { 0, 0.95, -0.42 }, Size = { 0.9, 1.2, 0.6 } },
			},
			Add = {
				{ Name = "Wing", Shape = "ell", At = { -1.43, 1.71, 0.56 }, Size = { 1.6, 0.42, 0.1 }, Turn = { 0, 20, -15 }, Role = "Accent", Neon = true, Mirror = true },
				{ Name = "Wing", Shape = "ell", At = { -1.28, 2.01, 0.51 }, Size = { 1.6, 0.42, 0.1 }, Turn = { 0, 20, -40 }, Role = "Body", Mirror = true },
				{ Name = "Wing", Shape = "ell", At = { -1.02, 2.23, 0.42 }, Size = { 1.6, 0.42, 0.1 }, Turn = { 0, 20, -65 }, Color = "Flame", Neon = true, Mirror = true },
				{ Name = "Tail", Shape = "ell", Anchor = "Tail", At = { 0, 0.35, 1.25 }, Size = { 0.3, 0.25, 2.6 }, Turn = { -25, 0, 0 }, Role = "Accent", Neon = true },
				{ Name = "Tail", Shape = "ell", Anchor = "Tail", At = { -0.35, 0.1, 1.1 }, Size = { 0.26, 0.22, 2.2 }, Turn = { -15, -18, 0 }, Color = "Flame", Neon = true, Mirror = true },
				-- A short yellow tuft on a red chick came close to a famous fire chick (G12.5 round 5): long red plumes swept back.
				{ Name = "Crest", Shape = "ell", Anchor = "Top", At = { 0, 0.2, 0.35 }, Size = { 0.16, 0.95, 0.32 }, Turn = { -50, 0, 0 }, Color = "#FF5A3D", Neon = true },
				{ Name = "Crest", Shape = "ell", Anchor = "Top", At = { -0.18, 0.1, 0.4 }, Size = { 0.14, 0.8, 0.28 }, Turn = { -55, 0, 15 }, Color = "#FF5A3D", Neon = true, Mirror = true },
			},
		},
		-- Upright on the quad it read as an orange bear or a hamster.
		-- Flat on the ground the newt read as a pancake from the front (loop pass 1): its head held up on a short neck.
		ember_newt = {
			Kits = { "lizard" },
			Pieces = {
				Body = { At = { 0, 0.68, 0.35 }, Size = { 1.3, 0.95, 2.3 } },
				Head = { At = { 0, 1.3, -1.05 }, Size = { 1.5, 1.2, 1.3 } },
			},
			Add = {
				{ Name = "Neck", Shape = "ell", At = { 0, 0.95, -0.6 }, Size = { 0.9, 0.8, 0.9 }, Turn = { -30, 0, 0 }, Role = "Body" },
			},
			Eyes = { Spread = 0.42, Lift = 0.45 },
			Anchors = { Top = { 0, 1.85, -1.05 }, Ear = { -0.5, 1.7, -1.0 }, Snout = { 0, 1.2, -1.72 }, Neck = { 0, 1.2, -0.7 }, Back = { 0, 1.15, 0.35 } },
		},
		-- Grey on a dark row merged with its neighbours: a warm belly and an ember tail.
		ember_ash_rabbit = { TailRole = "Accent" },
		neon_glow_gecko = { Kits = { "lizard" } },
		-- On the blob rig it read as a pufferfish: a lizard's body with three glowing gill fronds each side.
		neon_arcade_axolotl = {
			Kits = { "lizard" },
			RemoveExtras = { "frills" },
			Tail = "long",
			Add = {
				{ Name = "Gill", Shape = "ell", At = { -0.85, 1.25, -0.85 }, Size = { 0.16, 0.7, 0.16 }, Turn = { 0, 0, 40 }, Role = "Accent", Glow = true, Mirror = true },
				{ Name = "Gill", Shape = "ell", At = { -0.98, 1.0, -0.85 }, Size = { 0.16, 0.7, 0.16 }, Turn = { 0, 0, 70 }, Role = "Accent", Glow = true, Mirror = true },
				{ Name = "Gill", Shape = "ell", At = { -0.92, 0.72, -0.85 }, Size = { 0.16, 0.62, 0.16 }, Turn = { 0, 0, 105 }, Role = "Accent", Glow = true, Mirror = true },
			},
		},
		-- A bear with a crown: a lizard king with a glowing crest down the back.
		ember_salamander_king = {
			Kits = { "lizard" },
			RemoveExtras = { "frills" },
			Add = {
				{ Name = "Crest", Shape = "ell", Anchor = "Back", At = { 0, 0.15, -0.35 }, Size = { 0.12, 0.62, 0.55 }, Turn = { -15, 0, 0 }, Role = "Accent", Neon = true },
				{ Name = "Crest", Shape = "ell", Anchor = "Back", At = { 0, 0.08, 0.35 }, Size = { 0.12, 0.55, 0.6 }, Turn = { -22, 0, 0 }, Role = "Accent", Neon = true },
			},
		},
		-- A single glowing lump for a tail read as a red cat: a fox's muzzle and brush with a flame at the tip.
		ember_cinder_fox = {
			Kits = { "canine" },
			Tail = "brush",
			Add = {
				{ Name = "Flame", Shape = "ell", Anchor = "Tail", At = { 0, 0.62, 1.55 }, Size = { 0.55, 0.6, 0.75 }, Turn = { -30, 0, 0 }, Role = "Accent", Neon = true },
			},
		},
		-- Thin stick legs and low claws read as a spider: thick legs, eyes up on stalks and big pincers raised.
		ember_lava_crab = {
			RemoveExtras = { "spikes" },
			Pieces = {
				Leg = { Size = { 0.24 } },
				LegMid = { Size = { 0.24 } },
				LegBack = { Size = { 0.24 } },
				Claw = { At = { -1.4, 1.5, -0.9 }, Size = { 0.8, 0.72, 0.9 } },
			},
			Add = {
				{ Name = "Stalk", Shape = "rod", From = { -0.3, 1.5, -0.55 }, To = { -0.38, 2.05, -0.6 }, Size = { 0.12 }, Role = "Accent", Mirror = true },
				{ Name = "EyeBump", Shape = "ball", At = { -0.38, 2.15, -0.62 }, Size = { 0.55 }, Role = "Body", Mirror = true },
				{ Name = "Pincer", Shape = "ell", At = { -1.45, 1.98, -1.18 }, Size = { 0.4, 0.3, 0.62 }, Turn = { -30, 0, 0 }, Role = "Accent", Mirror = true },
				{ Name = "Arm", Shape = "rod", From = { -0.95, 1.05, -0.45 }, To = { -1.3, 1.4, -0.85 }, Size = { 0.26 }, Role = "Accent", Mirror = true },
				{ Name = "Crack", Shape = "patch", Yaw = 0, Pitch = 70, Size = { 0.5, 0.12, 0.1 }, Role = "Accent", Neon = true },
				{ Name = "Crack", Shape = "patch", Yaw = 45, Pitch = 50, Size = { 0.4, 0.1, 0.1 }, Turn = { 0, 0, 30 }, Role = "Accent", Neon = true, Mirror = true },
			},
			Eyes = { Each = "EyeBump", Spread = 0.05, Lift = 0.1 },
		},
		-- A gold collar on a dark shell merged into the dark row: lava glows through cracks in the shell.
		ember_magma_turtle = {
			RemoveExtras = { "spikes" },
			Add = {
				{ Name = "Lava", Shape = "patch", Yaw = 0, Pitch = 80, Size = { 0.55, 0.55, 0.1 }, Role = "Accent", Neon = true },
				{ Name = "Lava", Shape = "patch", Yaw = 50, Pitch = 45, Size = { 0.42, 0.42, 0.1 }, Role = "Accent", Neon = true, Mirror = true },
				{ Name = "Lava", Shape = "patch", Yaw = 130, Pitch = 40, Size = { 0.38, 0.38, 0.1 }, Role = "Accent", Neon = true, Mirror = true },
			},
		},
		-- Tusks hanging down read as a walrus: a flat pig's snout, tusks curving up and a glowing bristle ridge.
		ember_scorch_boar = {
			RemoveExtras = { "tusks" },
			Pieces = {
				Body = { At = { 0, 1.05, 0.2 }, Size = { 1.75, 1.5, 2.1 } },
				Head = { At = { 0, 1.85, -0.6 }, Size = { 1.6, 1.45, 1.55 } },
				Muzzle = { At = { 0, 1.6, -1.3 }, Size = { 0.9, 0.72, 0.7 }, Role = "Body" },
				Nose = { Remove = true },
			},
			Add = {
				{ Name = "Snout", Shape = "disc", At = { 0, 1.62, -1.66 }, Size = { 0.62, 0.12 }, Turn = { 90, 0, 0 }, Role = "Belly" },
				{ Name = "Nostril", Shape = "ball", At = { -0.12, 1.62, -1.73 }, Size = { 0.11 }, Role = "Eye", Mirror = true },
				{ Name = "Tusk", Shape = "ell", At = { -0.42, 1.6, -1.45 }, Size = { 0.13, 0.5, 0.13 }, Turn = { -15, 0, 20 }, Role = "Paper", Mirror = true },
				{ Name = "Bristle", Shape = "ell", At = { 0, 2.0, 0.0 }, Size = { 0.18, 0.55, 0.4 }, Turn = { -20, 0, 0 }, Role = "Accent", Neon = true },
				{ Name = "Bristle", Shape = "ell", At = { 0, 1.9, 0.45 }, Size = { 0.16, 0.5, 0.38 }, Turn = { -25, 0, 0 }, Role = "Accent", Neon = true },
				{ Name = "Bristle", Shape = "ell", At = { 0, 1.72, 0.85 }, Size = { 0.14, 0.42, 0.34 }, Turn = { -30, 0, 0 }, Role = "Accent", Neon = true },
			},
			Anchors = { Ear = { -0.5, 2.48, -0.5 }, Top = { 0, 2.6, -0.6 }, Snout = { 0, 1.62, -1.66 }, Neck = { 0, 1.3, -0.6 } },
		},
		-- Tiny wings read as a dark dog: bat wings with a glowing lava membrane.
		-- Charcoal with pointed ears beside its horns it still read as a bat: a red brown drake with the horns alone.
		-- With a stub face it read as a bug: a long snout.
		-- Orange red over a pale belly came close to a famous fire lizard (G12.5 round 5): basalt with lava accents (Config/Pets).
		ember_volcano_drake = {
			Kits = { "membrane_wings" },
			Ears = "none",
			Pieces = {
				Snout = { At = { 0, 2.08, -1.5 }, Size = { 0.7, 0.5, 1.05 } },
				Nostril = { At = { -0.15, 2.22, -1.98 } },
			},
			Anchors = { Snout = { 0, 2.1, -2.0 } },
		},
		neon_synth_cat = { EarScale = 1.4 },
		neon_pixel_pup = { EarScale = 1.5 },
		-- A drake lying flat read as a seal: an upright little tyrant with a big toothy head, tiny arms, thick legs and a heavy tail.
		-- Red with a pale belly it came close to a famous fire lizard: obsidian with glowing lava plates, the Magma Rex's own child.
		ember_rexling = {
			Scale = 1.2,
			RemoveExtras = { "spikes", "bandana" },
			Tail = "none",
			Pieces = {
				Body = { At = { 0, 1.35, 0.35 }, Size = { 1.6, 1.8, 1.8 }, Turn = { -20, 0, 0 } },
				Belly = { At = { 0, 1.25, -0.3 }, Size = { 1.1, 1.35, 0.7 }, Turn = { -20, 0, 0 } },
				Neck = { At = { 0, 2.25, -0.2 }, Size = { 0.95, 0.9, 0.95 }, Turn = { 0, 0, 0 } },
				Head = { At = { 0, 2.85, -0.55 }, Size = { 1.55, 1.3, 1.75 } },
				Snout = { At = { 0, 2.55, -1.3 }, Size = { 1.25, 0.65, 1.0 } },
				Nostril = { At = { -0.2, 2.8, -1.75 } },
				FrontFoot = { At = { -0.68, 1.7, -0.55 }, Size = { 0.24, 0.5, 0.24 }, Turn = { 50, 0, 0 } },
				BackFoot = { At = { -0.58, 0.5, 0.35 }, Size = { 0.7, 0.95, 0.9 } },
			},
			Add = {
				{ Name = "Foot", Shape = "ell", At = { -0.58, 0.12, 0.05 }, Size = { 0.6, 0.24, 0.75 }, Role = "Body", Mirror = true },
				{ Name = "Tooth", Shape = "ell", At = { -0.32, 2.25, -1.62 }, Size = { 0.1, 0.2, 0.1 }, Turn = { 0, 0, 180 }, Role = "Paper", Mirror = true },
				{ Name = "Tooth", Shape = "ell", At = { 0, 2.24, -1.78 }, Size = { 0.1, 0.2, 0.1 }, Turn = { 0, 0, 180 }, Role = "Paper" },
				{ Name = "Plate", Shape = "ell", At = { 0, 2.35, 0.25 }, Size = { 0.12, 0.45, 0.42 }, Turn = { -20, 0, 0 }, Role = "Accent", Neon = true },
				{ Name = "Plate", Shape = "ell", At = { 0, 2.1, 0.75 }, Size = { 0.12, 0.42, 0.4 }, Turn = { -30, 0, 0 }, Role = "Accent", Neon = true },
				{ Name = "Plate", Shape = "ell", At = { 0, 1.65, 1.2 }, Size = { 0.12, 0.38, 0.36 }, Turn = { -40, 0, 0 }, Role = "Accent", Neon = true },
				{ Name = "Plate", Shape = "ell", At = { 0, 1.15, 1.75 }, Size = { 0.1, 0.32, 0.3 }, Turn = { -50, 0, 0 }, Role = "Accent", Neon = true },
				{ Name = "Crack", Shape = "patch", On = "Body", Yaw = -95, Pitch = 10, Size = { 0.1, 0.7, 0.3 }, Turn = { 0, 0, 25 }, Role = "Accent", Neon = true, Mirror = true },
				{ Name = "Crack", Shape = "patch", On = "Head", Yaw = 150, Pitch = 40, Size = { 0.1, 0.5, 0.3 }, Turn = { 0, 0, 20 }, Role = "Accent", Neon = true, Mirror = true },
				{ Name = "Tail", Shape = "ell", Anchor = "Tail", At = { 0, -0.05, 0.45 }, Size = { 0.9, 0.8, 1.3 }, Turn = { 20, 0, 0 }, Role = "Body" },
				{ Name = "Tail", Shape = "ell", Anchor = "Tail", At = { 0, -0.35, 1.25 }, Size = { 0.6, 0.55, 1.1 }, Turn = { 15, 0, 0 }, Role = "Body" },
				{ Name = "Tail", Shape = "ell", Anchor = "Tail", At = { 0, -0.55, 1.9 }, Size = { 0.35, 0.35, 0.8 }, Turn = { 10, 0, 0 }, Role = "Accent", Neon = true },
			},
			Eyes = { Spread = 0.4, Lift = 0.25 },
			Anchors = { Top = { 0, 3.5, -0.55 }, Neck = { 0, 2.05, -0.4 }, Snout = { 0, 2.6, -1.8 }, Back = { 0, 2.3, 0.4 }, Core = { 0, 1.35, 0.35 }, Tail = { 0, 1.0, 1.3 }, Ear = { -0.45, 3.35, -0.5 } },
		},
		-- Giant lens eyes and no body broke the shared style: a shark's snout and grin, gill slits, a tall fin and neon fins.
		-- A glowing dorsal bloomed into a pink ball and the three body pieces read as segments: one long smooth body, a raked fin
		-- in the body's color and pectoral fins out to the sides.
		neon_vapor_shark = {
			RemoveExtras = { "glasses" },
			Pieces = {
				Body = { At = { 0, 1.5, 0.15 }, Size = { 1.25, 1.3, 2.6 } },
				Taper = { At = { 0, 1.48, 1.3 }, Size = { 0.85, 0.9, 1.8 } },
				Face = { At = { 0, 1.56, -0.8 }, Size = { 1.12, 1.08, 1.6 } },
				Lip = { At = { 0, 1.27, -1.28 }, Size = { 0.7, 0.12, 0.2 }, Color = "Paper" },
				Dorsal = { At = { 0, 2.55, 0.2 }, Size = { 0.14, 1.2, 0.8 }, Turn = { -38, 0, 0 }, Role = "Body" },
				Fin = { At = { -0.68, 1.2, -0.25 }, Size = { 0.1, 0.5, 0.95 }, Turn = { 20, 0, -55 } },
			},
			Anchors = { Tail = { 0, 1.45, 2.1 } },
			Add = {
				{ Name = "Snout", Shape = "ell", At = { 0, 1.72, -1.35 }, Size = { 0.72, 0.6, 0.85 }, Role = "Body" },
				{ Name = "Gill", Shape = "patch", On = "Body", Yaw = -120, Pitch = 8, Size = { 0.08, 0.5, 0.1 }, Role = "Accent", Neon = true, Mirror = true },
				{ Name = "Gill", Shape = "patch", On = "Body", Yaw = -108, Pitch = 8, Size = { 0.08, 0.5, 0.1 }, Role = "Accent", Neon = true, Mirror = true },
			},
		},
		-- Cyan blobs on an orange bear did not say tiger: a cat's face, bold stripes on the flanks and back, and the forehead marks.
		neon_holo_tiger = {
			RemoveExtras = { "stripes" },
			Pieces = {
				Head = { Size = { 1.9, 1.6, 1.5 } },
				Muzzle = { At = { 0, 1.74, -1.12 }, Size = { 0.7, 0.42, 0.36 } },
				Nose = { At = { 0, 1.9, -1.27 }, Size = { 0.17 }, Color = "Pink" },
			},
			Add = {
				{ Name = "Stripe", Shape = "patch", Yaw = 60, Pitch = 20, Size = { 0.16, 0.8, 0.3 }, Role = "Accent", Mirror = true },
				{ Name = "Stripe", Shape = "patch", Yaw = 95, Pitch = 18, Size = { 0.16, 0.85, 0.3 }, Role = "Accent", Mirror = true },
				{ Name = "Stripe", Shape = "patch", On = "Head", Yaw = 168, Pitch = 50, Size = { 0.1, 0.42, 0.3 }, Role = "Accent", Mirror = true },
				-- Flank stripes alone hid from the front and it read as a hamster: bands across the back too.
				{ Name = "Stripe", Shape = "patch", Yaw = 0, Pitch = 72, Size = { 1.1, 0.16, 0.3 }, Role = "Accent" },
				{ Name = "Stripe", Shape = "patch", Yaw = 0, Pitch = 48, Size = { 1.0, 0.16, 0.3 }, Role = "Accent" },
			},
		},
		-- A yellow cat in a collar read as a dog: a beckoning cat with one paw raised, a red collar with a gold bell and a gold coin held to the chest.
		-- A yellow body with red ear tips read as a famous electric mouse: the kitten is a cream calico beckoning cat.
		neon_lucky_kitten = {
			Kits = { "feline" },
			Scale = 1.2,
			RemoveExtras = { "collar", "bowtie" },
			Pieces = {
				FrontFoot = { Remove = true },
			},
			Add = {
				{ Name = "Paw", Shape = "ell", At = { -0.45, 0.2, -0.42 }, Size = { 0.45, 0.42, 0.5 }, Role = "Body" },
				{ Name = "Arm", Shape = "ell", At = { 0.8, 1.95, -0.62 }, Size = { 0.42, 0.85, 0.45 }, Turn = { 0, 0, 20 }, Role = "Body" },
				{ Name = "Paw", Shape = "ball", At = { 0.92, 2.45, -0.64 }, Size = { 0.5 }, Role = "Belly" },
				{ Name = "Collar", Shape = "disc", Anchor = "Neck", At = { 0, 0.05, 0 }, Size = { 1.12, 0.2 }, Color = "Bow" },
				{ Name = "Bell", Shape = "ball", Anchor = "Neck", At = { 0, -0.12, -0.58 }, Size = { 0.32 }, Role = "Gold" },
				{ Name = "Coin", Shape = "disc", At = { -0.1, 0.92, -0.95 }, Size = { 0.7, 0.1 }, Turn = { 90, 0, 0 }, Role = "Gold" },
				{ Name = "Calico", Shape = "patch", On = "Head", Yaw = 145, Pitch = 50, Size = { 0.62, 0.62, 0.3 }, Color = "Flame" },
				{ Name = "Calico", Shape = "patch", On = "Head", Yaw = -120, Pitch = 40, Size = { 0.45, 0.45, 0.3 }, Color = "Strap" },
				{ Name = "Calico", Shape = "patch", On = "Body", Yaw = 30, Pitch = 55, Size = { 0.8, 0.9, 0.3 }, Color = "Flame" },
			},
		},
		-- A dark winged dog behind a visor: bat wings with a glowing membrane, a neon spine ridge and a spade at the tail.
		-- Near black with pointed ears it read as a pony or a bat: violet with a pale belly, no ears so the horns show, spines down the tail.
		neon_cyber_dragon = {
			Kits = { "membrane_wings" },
			RemoveExtras = { "visor" },
			Ears = "none",
			Pieces = {
				Snout = { At = { 0, 2.08, -1.5 }, Size = { 0.7, 0.5, 1.05 } },
				Nostril = { At = { -0.15, 2.22, -1.98 } },
			},
			Anchors = { Snout = { 0, 2.1, -2.0 } },
			Add = {
				{ Name = "Spine", Shape = "ell", Anchor = "Tail", At = { 0, 0.4, 0.7 }, Size = { 0.08, 0.28, 0.24 }, Turn = { -45, 0, 0 }, Role = "Accent", Neon = true },
				{ Name = "Spine", Shape = "ell", Anchor = "Tail", At = { 0, 0.42, 1.25 }, Size = { 0.08, 0.24, 0.2 }, Turn = { -45, 0, 0 }, Role = "Accent", Neon = true },
				{ Name = "Spine", Shape = "ell", At = { 0, 1.78, 0.0 }, Size = { 0.1, 0.4, 0.35 }, Turn = { -20, 0, 0 }, Role = "Accent", Neon = true },
				{ Name = "Spine", Shape = "ell", At = { 0, 1.75, 0.45 }, Size = { 0.1, 0.38, 0.34 }, Turn = { -25, 0, 0 }, Role = "Accent", Neon = true },
				{ Name = "Spine", Shape = "ell", At = { 0, 1.6, 0.9 }, Size = { 0.1, 0.34, 0.3 }, Turn = { -30, 0, 0 }, Role = "Accent", Neon = true },
				{ Name = "Spine", Shape = "ell", At = { 0, 1.35, 1.3 }, Size = { 0.1, 0.3, 0.26 }, Turn = { -40, 0, 0 }, Role = "Accent", Neon = true },
				{ Name = "Spade", Shape = "box", Anchor = "Tail", At = { 0, 0.38, 1.8 }, Size = { 0.08, 0.42, 0.42 }, Turn = { 45, 0, 0 }, Role = "Accent", Neon = true },
			},
		},
		neon_jelly = { Kits = { "jelly" } },
		-- The hover rig's tail lump read as a bee's or an ant's body: bats drop it and spread wide membrane wings, with two fangs.
		-- Raised 22 degrees the wings showed only an edge from three quarters: they rise in a steeper V.
		skyport_radar_bat = {
			RemoveExtras = { "wings" },
			Pieces = { Glowtail = { Remove = true } },
			Add = {
				{ Name = "Wing", Shape = "ell", At = { -1.15, 1.7, 0.25 }, Size = { 1.7, 0.12, 1.15 }, Turn = { 0, -10, -38 }, Role = "Body", Mirror = true },
				{ Name = "Fang", Shape = "ell", At = { -0.14, 1.55, -1.0 }, Size = { 0.1, 0.22, 0.1 }, Role = "Paper", Mirror = true },
			},
		},
		-- The edge blade off one wing read as a trailing tail and the bat as a fox: two larger wings in a steep V, each with a glowing inner panel.
		ember_inferno_bat = {
			RemoveExtras = { "wings" },
			EarScale = 1.3,
			Pieces = { Glowtail = { Remove = true } },
			Add = {
				{ Name = "Wing", Shape = "ell", At = { -1.3, 1.95, 0.25 }, Size = { 2.1, 0.12, 1.4 }, Turn = { 0, -10, -48 }, Role = "Body", Mirror = true },
				{ Name = "Edge", Shape = "ell", At = { -1.32, 1.97, 0.25 }, Size = { 1.4, 0.14, 0.85 }, Turn = { 0, -10, -48 }, Role = "Accent", Neon = true, Mirror = true },
				{ Name = "Fang", Shape = "ell", At = { -0.14, 1.55, -1.0 }, Size = { 0.1, 0.22, 0.1 }, Role = "Paper", Mirror = true },
			},
		},
		cloud_twinkle_bat = {
			RemoveExtras = { "wings", "star" },
			Extras = { "starlets" },
			Pieces = { Glowtail = { Remove = true } },
			Add = {
				{ Name = "Wing", Shape = "ell", At = { -1.15, 1.7, 0.25 }, Size = { 1.7, 0.12, 1.15 }, Turn = { 0, -10, -38 }, Role = "Body", Mirror = true },
				{ Name = "Fang", Shape = "ell", At = { -0.14, 1.55, -1.0 }, Size = { 0.1, 0.22, 0.1 }, Role = "Paper", Mirror = true },
			},
		},
		-- White on white read as a blob: a tan face and dark hooves under the cloud wool.
		-- Round ears on top still read as a bear: a lamb's ears stand out sideways under a topknot of wool.
		cloud_lamb = {
			Ears = "wide",
			Pieces = {
				Head = { Color = "#F0D9C8" },
				Muzzle = { Color = "#F7E6DA" },
				FrontFoot = { Color = "#7A665A" },
				BackFoot = { Color = "#7A665A" },
			},
			Add = {
				{ Name = "Wool", Shape = "ball", Anchor = "Top", At = { 0, 0, 0.05 }, Size = { 0.62 }, Role = "Body" },
				{ Name = "Wool", Shape = "ball", Anchor = "Top", At = { -0.3, -0.08, 0.2 }, Size = { 0.48 }, Role = "Body", Mirror = true },
			},
		},
		-- Small and dark it read as a fish or a bird: a large whale with a spout and a glowing comet tail behind.
		-- Lying on the floor it read as a seal: it swims in the air.
		cloud_comet_whale = {
			Kits = { "whale" },
			Hover = true,
			Scale = 1.25,
			RemoveExtras = { "star", "fins" },
			Extras = { "starlets" },
			Add = {
				{ Name = "Comet", Shape = "ell", At = { 0, 1.8, 3.0 }, Size = { 0.55, 0.55, 1.6 }, Turn = { -10, 0, 0 }, Role = "Accent", Neon = true },
				{ Name = "Comet", Shape = "ell", At = { 0, 1.98, 4.1 }, Size = { 0.3, 0.3, 1.0 }, Turn = { -12, 0, 0 }, Role = "Accent", Neon = true },
			},
		},
		-- A whale's calf: the whale's body, larger than the commons, under its cloud and crown worn forward of the spout.
		-- With the comet whale's long body the Secret read as the Legendary in blue: the calf is round and short and rides
		-- its own small cloud, like the Sky Whale over the garden.
		cloud_whalelet = {
			Kits = { "whale" },
			Scale = 1.3,
			RemoveExtras = { "fins" },
			Pieces = {
				Body = { At = { 0, 1.6, 0.1 }, Size = { 1.8, 1.7, 1.9 } },
				Taper = { At = { 0, 1.65, 0.95 }, Size = { 0.9, 0.85, 1.0 }, Turn = { -12, 0, 0 } },
				Face = { At = { 0, 1.6, -0.5 }, Size = { 1.8, 1.65, 1.4 } },
				Belly = { At = { 0, 1.2, -0.35 }, Size = { 1.3, 0.75, 1.5 } },
				Lip = { At = { 0, 1.38, -1.18 } },
			},
			Add = {
				{ Name = "Cloud", Shape = "ball", At = { 0, 0.55, 0.1 }, Size = { 0.9 }, Role = "Accent" },
				{ Name = "Cloud", Shape = "ball", At = { -0.6, 0.5, 0.35 }, Size = { 0.75 }, Role = "Accent", Mirror = true },
				{ Name = "Cloud", Shape = "ball", At = { -0.35, 0.55, -0.45 }, Size = { 0.7 }, Role = "Accent", Mirror = true },
			},
			Anchors = { Top = { 0, 2.32, -0.6 }, Tail = { 0, 1.75, 1.45 }, Snout = { 0, 1.5, -1.2 } },
		},
		-- Nothing said fish: a long koi body, a veil tail and bands of the rainbow down each side.
		-- Upright bands on a pink body read as a bee and the veil as a loose egg: a cream koi with coral blotches,
		-- barbels, a forked tail and the rainbow running lengthwise down each side.
		cloud_rainbow_koi = {
			Tail = "fin",
			Pieces = {
				Body = { At = { 0, 1.52, 0.2 }, Size = { 1.3, 1.4, 2.4 } },
				Taper = { At = { 0, 1.48, 1.2 }, Size = { 0.75, 0.9, 1.5 } },
				Face = { At = { 0, 1.55, -0.72 }, Size = { 1.35, 1.35, 1.3 } },
				Belly = { At = { 0, 1.2, -0.1 }, Size = { 0.95, 0.7, 1.9 } },
			},
			Add = {
				{ Name = "Band", Shape = "patch", On = "Body", Yaw = -90, Pitch = 12, Size = { 1.7, 0.26, 0.3 }, Color = "#FFE066", Mirror = true },
				{ Name = "Band", Shape = "patch", On = "Body", Yaw = -90, Pitch = -6, Size = { 1.7, 0.26, 0.3 }, Color = "#7CC8FF", Mirror = true },
				{ Name = "Blotch", Shape = "patch", On = "Body", Yaw = 15, Pitch = 62, Size = { 0.95, 0.85, 0.3 }, Role = "Accent" },
				{ Name = "Blotch", Shape = "patch", On = "Face", Yaw = 160, Pitch = 50, Size = { 0.6, 0.55, 0.3 }, Role = "Accent" },
				{ Name = "Barbel", Shape = "ell", At = { -0.32, 1.3, -1.38 }, Size = { 0.07, 0.07, 0.6 }, Turn = { -25, 25, 0 }, Role = "Accent", Mirror = true },
			},
			Anchors = { Tail = { 0, 1.42, 1.95 } },
		},
		-- Nubs of wings on a cat body read as a goat: a horse on long legs with two great feathered wings raised.
		-- Near white beside four other white pets and small at phone size: the foals are larger and tinted.
		cloud_pegasus = {
			Kits = { "deer", "horse" },
			Scale = 1.2,
			RemoveExtras = { "wings" },
			Ears = "pointy",
			Tail = "brush",
			TailRole = "Accent",
			Add = {
				{ Name = "Wing", Shape = "ell", At = { -1.25, 2.26, 0.48 }, Size = { 1.8, 0.5, 0.1 }, Turn = { 0, 20, -20 }, Role = "Accent", Mirror = true },
				{ Name = "Wing", Shape = "ell", At = { -0.98, 2.62, 0.38 }, Size = { 1.8, 0.5, 0.1 }, Turn = { 0, 20, -50 }, Role = "Body", Mirror = true },
			},
		},
		-- The horn rode the muzzle and pointed ahead like a lance: a horse with the horn on the brow, rising.
		cloud_starlight_unicorn = {
			Kits = { "deer", "horse" },
			Scale = 1.2,
			RemoveExtras = { "star", "horn" },
			Extras = { "starlets" },
			Ears = "pointy",
			Add = {
				{ Name = "Horn", Shape = "rod", From = { 0, 2.95, -0.95 }, To = { 0, 3.75, -1.35 }, Size = { 0.2 }, Role = "Accent", Glow = true },
				{ Name = "Horn", Shape = "rod", From = { 0, 3.75, -1.35 }, To = { 0, 4.2, -1.55 }, Size = { 0.1 }, Role = "Accent", Glow = true },
			},
		},
		-- With no wings or a halo it read as an angel dog: a long sky dragon with gold whiskers, a mane, gold fins down the back and a glowing pearl.
		-- On four feet it read as a goat: it floats, its body coiling back in an S.
		cloud_celestial_dragon = {
			Scale = 1.2,
			Hover = true,
			RemoveExtras = { "wings", "halo" },
			Ears = "none",
			Extras = { "mane" },
			Pieces = {
				Body = { At = { 0, 1.0, 0.5 }, Size = { 1.4, 1.15, 2.5 } },
			},
			Add = {
				{ Name = "Pearl", Shape = "ball", At = { 0, 0.55, -1.05 }, Size = { 0.6 }, Color = "Pearl", Neon = true },
				{ Name = "Coil", Shape = "ell", At = { 0.4, 0.85, 1.65 }, Size = { 0.95, 0.85, 1.3 }, Turn = { 0, 28, 0 }, Role = "Body" },
				{ Name = "Coil", Shape = "ell", At = { -0.15, 1.0, 2.55 }, Size = { 0.72, 0.65, 1.1 }, Turn = { 0, -30, 0 }, Role = "Body" },
				{ Name = "Whisker", Shape = "rod", Anchor = "Snout", From = { -0.25, -0.05, 0.05 }, To = { -0.85, -0.3, 0.25 }, Size = { 0.07 }, Role = "Accent", Mirror = true },
				{ Name = "Whisker", Shape = "rod", Anchor = "Snout", From = { -0.85, -0.3, 0.25 }, To = { -1.1, -0.75, 0.55 }, Size = { 0.07 }, Role = "Accent", Mirror = true },
				{ Name = "Fin", Shape = "ell", At = { 0, 1.62, 0.2 }, Size = { 0.1, 0.45, 0.4 }, Turn = { -20, 0, 0 }, Role = "Accent" },
				{ Name = "Fin", Shape = "ell", At = { 0, 1.6, 0.75 }, Size = { 0.1, 0.4, 0.38 }, Turn = { -25, 0, 0 }, Role = "Accent" },
				{ Name = "Fin", Shape = "ell", At = { 0, 1.45, 1.25 }, Size = { 0.1, 0.34, 0.32 }, Turn = { -35, 0, 0 }, Role = "Accent" },
				{ Name = "Tuft", Shape = "ball", Anchor = "Tail", At = { 0, 0.35, 1.75 }, Size = { 0.45 }, Role = "Accent" },
			},
		},
		-- A peacock's train as a fan of glowing eyes behind the body; the crown read as a king penguin.
		neon_prism_peacock = {
			RemoveExtras = { "crown" },
			Extras = { "tuft" },
			Tail = "none",
			-- The rig's wide bill read as a duck: a small pointed beak.
			Pieces = { Beak = { Size = { 0.3, 0.28, 0.45 }, Turn = { 18, 0, 0 } } },
			Add = {
				{ Name = "Fan", Shape = "ell", At = { 0, 2.1, 1.2 }, Size = { 3.3, 2.7, 0.16 }, Turn = { -12, 0, 0 }, Role = "Body" },
				{ Name = "Train", Shape = "arc", At = { 0, 1.4, 1.28 }, Radius = 1.72, From = 12, To = 168, Count = 9, Size = { 0.55, 0.82 }, Role = "Accent", Neon = true },
			},
		},
		-- Black ears and a black shoulder band make the panda.
		neon_robo_panda = {
			Pieces = {
				FrontFoot = { Role = "Accent" },
				BackFoot = { Role = "Accent" },
			},
			Add = {
				{ Name = "EarDark", Shape = "ball", At = { -0.5, 2.72, -0.38 }, Size = { 0.6 }, Role = "Accent", Mirror = true },
				{ Name = "Band", Shape = "ell", At = { 0, 1.25, -0.1 }, Size = { 1.56, 0.62, 0.95 }, Role = "Accent" },
			},
		},
		-- A llama stands tall on a long neck; the stripes are its neon.
		-- On short legs with the scarf's ring at its neck it read as a cat in a pool float: long legs, a taller neck,
		-- a long face and tall ears, and no scarf.
		neon_laser_llama = {
			Kits = { "deer" },
			-- On the narrow deer body the stripe patches stood off its sides like small wings: a neon saddle blanket and collar instead.
			RemoveExtras = { "scarf", "stripes" },
			Ears = "pointy",
			EarScale = 1.3,
			Pieces = {
				Head = { At = { 0, 3.35, -0.75 }, Size = { 1.15, 1.15, 1.15 } },
				Muzzle = { At = { 0, 3.05, -1.32 }, Size = { 0.62, 0.55, 0.75 } },
				Nose = { At = { 0, 3.22, -1.68 } },
			},
			Add = {
				{ Name = "Neck", Shape = "ell", At = { 0, 2.6, -0.64 }, Size = { 0.62, 1.4, 0.62 }, Turn = { -8, 0, 0 }, Role = "Body" },
				{ Name = "Blanket", Shape = "ell", At = { 0, 1.98, 0.25 }, Size = { 1.4, 0.26, 1.2 }, Role = "Accent", Neon = true },
				{ Name = "Collar", Shape = "ell", At = { 0, 2.35, -0.6 }, Size = { 0.74, 0.16, 0.74 }, Turn = { -8, 0, 0 }, Role = "Accent", Neon = true },
			},
			Anchors = { Top = { 0, 3.95, -0.75 }, Ear = { -0.36, 3.8, -0.7 }, Neck = { 0, 2.25, -0.55 }, Snout = { 0, 3.05, -1.7 } },
		},
		-- A small cone beak, orange wings and a fan tail: the bird rig in yellow read as a duckling.
		-- An orange beak still read as a bill: the finch's beak is small and dark.
		cloud_sun_finch = {
			Extras = { "tuft" },
			Tail = "fan",
			Pieces = {
				Beak = { Size = { 0.3, 0.26, 0.34 }, Color = "Strap" },
				Wing = { Role = "Accent" },
			},
		},
		-- The star extra is a starfish's five arms: on these it read as a body, so they carry star marks instead.
		cloud_nebula_cat = { Kits = { "feline" }, RemoveExtras = { "star" }, Extras = { "starlets" } },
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
			-- At 0.3 the reflections broke the neck into visible joints.
			Reflectance = 0.12,
			Pieces = {
				Body = { At = { 0, 0.95, 0.3 }, Size = { 1.75, 1.45, 2.2 } },
				-- Two short segments read as a chrome duck: three segments in an S, about one and a half body heights, and a smaller head.
				Head = { At = { 0, 3.5, -0.9 }, Size = { 0.86, 0.8, 0.95 } },
				Beak = { At = { 0, 3.4, -1.45 }, Size = { 0.32, 0.2, 0.52 }, Color = "#FF9A2E" },
				Wing = { At = { -0.78, 1.2, 0.4 }, Size = { 0.28, 0.9, 1.55 }, Turn = { 8, 0, -4 }, Role = "Accent" },
				Foot = { Color = "#FF9A2E" },
			},
			-- Ellipsoid segments read as a chain of beads and the fan tail as a fish fin: a smooth tube neck and a short tail.
			Tail = "stub",
			Add = {
				-- Three straight segments read as a jointed pipe and twelve close balls as beads: five short rods that turn a little at each joint.
				{ Name = "Neck", Shape = "rod", From = { 0, 1.35, -0.5 }, To = { 0, 1.85, -0.82 }, Size = { 0.44 }, Role = "Body" },
				{ Name = "Neck", Shape = "ball", At = { 0, 1.85, -0.82 }, Size = { 0.44 }, Role = "Body" },
				{ Name = "Neck", Shape = "rod", From = { 0, 1.85, -0.82 }, To = { 0, 2.35, -0.92 }, Size = { 0.42 }, Role = "Body" },
				{ Name = "Neck", Shape = "ball", At = { 0, 2.35, -0.92 }, Size = { 0.42 }, Role = "Body" },
				{ Name = "Neck", Shape = "rod", From = { 0, 2.35, -0.92 }, To = { 0, 2.8, -0.8 }, Size = { 0.4 }, Role = "Body" },
				{ Name = "Neck", Shape = "ball", At = { 0, 2.8, -0.8 }, Size = { 0.4 }, Role = "Body" },
				{ Name = "Neck", Shape = "rod", From = { 0, 2.8, -0.8 }, To = { 0, 3.15, -0.72 }, Size = { 0.38 }, Role = "Body" },
				{ Name = "Neck", Shape = "ball", At = { 0, 3.15, -0.72 }, Size = { 0.38 }, Role = "Body" },
				{ Name = "Neck", Shape = "rod", From = { 0, 3.15, -0.72 }, To = { 0, 3.4, -0.85 }, Size = { 0.36 }, Role = "Body" },
				{ Name = "Knob", Shape = "ball", At = { 0, 3.5, -1.25 }, Size = { 0.2 }, Color = "#2E3140" },
			},
			Anchors = { Top = { 0, 3.95, -0.9 }, Neck = { 0, 1.75, -0.6 } },
			Eyes = { Spread = 0.34, Lift = 0.08, Size = { 0.24, 0.3, 0.12 } },
		},
		green_golden_goose = {
			-- In smooth yellow it read as the duckling with a crown: a deep metal gold.
			Material = "Metal",
			Reflectance = 0.2,
			Tail = "stub",
			Pieces = {
				Body = { At = { 0, 1.05, 0.35 }, Size = { 2.15, 1.75, 2.6 } },
				Belly = { At = { 0, 0.88, -0.6 }, Size = { 1.5, 1.15, 1.0 } },
				-- With the swan's long neck the two read as one toy recolored: a goose has a short, thick neck.
				Head = { At = { 0, 2.85, -0.95 }, Size = { 1.2, 1.12, 1.2 } },
				Beak = { At = { 0, 2.65, -1.7 }, Size = { 0.55, 0.3, 0.8 } },
				-- A thin brown disc read as a flat plate: a thick tucked wing in the body's gold.
				Wing = { At = { -0.86, 1.3, 0.5 }, Size = { 0.42, 1.0, 1.8 }, Turn = { 12, 0, -3 }, Role = "Body" },
			},
			-- Two ellipsoids met at a hard elbow: one gentle curve of rods and a joint ball.
			Add = {
				{ Name = "Neck", Shape = "rod", From = { 0, 1.5, -0.5 }, To = { 0, 2.15, -0.78 }, Size = { 0.74 }, Role = "Body" },
				{ Name = "Neck", Shape = "ball", At = { 0, 2.15, -0.78 }, Size = { 0.74 }, Role = "Body" },
				{ Name = "Neck", Shape = "rod", From = { 0, 2.15, -0.78 }, To = { 0, 2.6, -0.9 }, Size = { 0.7 }, Role = "Body" },
			},
			Anchors = { Top = { 0, 3.42, -0.95 }, Neck = { 0, 1.85, -0.7 }, Tail = { 0, 1.3, 1.5 } },
			Eyes = { Spread = 0.44, Lift = 0.1, Size = { 0.28, 0.36, 0.13 } },
		},
		-- On short legs with no neck the heron read as a penguin or a kiwi: long thin legs, a neck, a smaller head and a long beak.
		green_night_heron = {
			Pieces = {
				Body = { At = { 0, 1.75, 0.2 }, Size = { 1.5, 1.25, 1.9 }, Turn = { -10, 0, 0 } },
				Belly = { At = { 0, 1.62, -0.45 }, Size = { 1.05, 0.95, 0.7 } },
				Head = { At = { 0, 3.2, -0.62 }, Size = { 1.12, 1.05, 1.12 } },
				Beak = { At = { 0, 3.08, -1.62 }, Size = { 0.2, 0.2, 1.5 }, Color = "Legs" },
				Wing = { At = { -0.76, 1.82, 0.3 } },
				Foot = { At = { -0.3, 0.08, -0.25 }, Size = { 0.44, 0.12, 0.6 }, Color = "Legs" },
			},
			Add = {
				{ Name = "Leg", Shape = "rod", From = { -0.3, 0.1, -0.2 }, To = { -0.28, 1.25, 0.1 }, Size = { 0.12 }, Role = "Legs", Mirror = true },
				{ Name = "Neck", Shape = "ell", At = { 0, 2.55, -0.45 }, Size = { 0.5, 1.0, 0.5 }, Role = "Body", Turn = { -15, 0, 0 } },
				{ Name = "Cap", Shape = "ell", At = { 0, 3.55, -0.58 }, Size = { 1.0, 0.45, 1.0 }, Role = "Accent" },
				{ Name = "Plume", Shape = "ell", At = { 0, 3.62, 0.15 }, Size = { 0.1, 0.18, 1.0 }, Role = "Paper", Turn = { 25, 0, 0 } },
			},
			Anchors = { Top = { 0, 3.75, -0.62 }, Tail = { 0, 1.8, 1.15 }, Back = { 0, 2.35, 0.35 }, Neck = { 0, 2.5, -0.45 }, Ear = { -0.35, 3.6, -0.62 } },
			Eyes = { Spread = 0.36, Lift = 0.1, Size = { 0.26, 0.34, 0.13 } },
		},
		-- With the goose's crown at the same size it read as the goose recolored: the largest pet on the sheet, a jeweled tiara of its own.
		green_gosling_supreme = {
			Scale = 1.25,
			RemoveExtras = { "crown" },
			-- In plain white it read as a large duckling: a porcelain body no other pet has, pearl wings and a taller tiara.
			Material = "Glass",
			Reflectance = 0.15,
			Pieces = {
				Body = { At = { 0, 0.95, 0.3 }, Size = { 1.85, 1.5, 2.3 }, Turn = { -8, 0, 0 } },
				Head = { At = { 0, 2.35, -0.72 }, Size = { 1.45, 1.38, 1.38 } },
				Beak = { Size = { 0.82, 0.2, 0.62 }, At = { 0, 2.12, -1.5 } },
				Wing = { Color = "#DCD6FF" },
			},
			Add = {
				{ Name = "Neck", Shape = "ell", At = { 0, 1.6, -0.52 }, Size = { 0.7, 1.05, 0.7 }, Role = "Body", Turn = { -18, 0, 0 } },
				{ Name = "Tiara", Shape = "arc", At = { 0, 2.62, -0.85 }, From = 20, To = 160, Radius = 0.68, Count = 9, Size = { 0.16, 0.2 }, Role = "Gold" },
				{ Name = "Gem", Shape = "ball", At = { 0.59, 2.96, -0.94 }, Size = { 0.26 }, Color = "#FF3D8B", Neon = true },
				{ Name = "Gem", Shape = "ball", At = { 0.34, 3.21, -0.94 }, Size = { 0.26 }, Color = "#2EA8FF", Neon = true },
				{ Name = "Gem", Shape = "ball", At = { 0, 3.32, -0.96 }, Size = { 0.38 }, Color = "#FFB21A", Neon = true },
				{ Name = "Gem", Shape = "ball", At = { -0.34, 3.21, -0.94 }, Size = { 0.26 }, Color = "#2ED67A", Neon = true },
				{ Name = "Gem", Shape = "ball", At = { -0.59, 2.96, -0.94 }, Size = { 0.26 }, Color = "#9A5CFF", Neon = true },
			},
			Anchors = { Top = { 0, 3.6, -0.72 }, Neck = { 0, 1.6, -0.52 } },
		},
		green_pond_frog = {
			Add = {
				{ Name = "EyeBump", Shape = "ell", At = { -0.5, 1.82, -0.55 }, Size = { 0.85, 0.8, 0.75 }, Role = "Body", Mirror = true },
			},
			Eyes = { Each = "EyeBump", Spread = 0.08, Lift = 0.12 },
		},
		-- On the dark body the side eyes and the dark smile read as a beetle or a whale: eyes on top and a light mouth.
		green_moon_toad = {
			Pieces = {
				Smile = { At = { 0, 1.12, -1.04 }, Size = { 0.95, 0.1, 0.12 }, Color = "Accent" },
				-- With no legs it read as a blob: haunches at the back and wide pale feet in front.
				Belly = { At = { 0, 0.82, -0.68 }, Size = { 1.75, 1.4, 1.0 } },
				Foot = { At = { -0.62, 0.12, -0.85 }, Size = { 0.72, 0.24, 0.62 }, Color = "Accent" },
				Hand = { Remove = true },
			},
			Add = {
				{ Name = "EyeBump", Shape = "ell", At = { -0.42, 2.0, -0.42 }, Size = { 0.8, 0.75, 0.72 }, Role = "Body", Mirror = true },
				{ Name = "Haunch", Shape = "ell", At = { -1.0, 0.5, 0.35 }, Size = { 0.62, 0.85, 1.15 }, Role = "Body", Turn = { 0, 0, -10 }, Mirror = true },
			},
			Eyes = { Each = "EyeBump", Spread = 0.08, Lift = 0.12 },
			Extras = { "crescent" },
		},
		green_firefly = {
			Roles = { Wing = "Glass" },
		},
		-- The white fins read grey in shade: warm fins in a pale orange.
		green_koi = {
			Pieces = {
				Fin = { Color = "#FFB07A" },
				Dorsal = { Color = "#FFB07A" },
			},
		},
		-- With the lantern before its face and a short body it read as a bee or a chick: a long fish, a veil tail, the lantern on a stalk above the head.
		green_lantern_koi = {
			Tail = "veil",
			RemoveExtras = { "lantern" },
			Extras = { "spots" },
			-- Equal spheres in a row read as a caterpillar: a large head into one body that narrows to a thin stalk before the tail.
			Pieces = {
				Face = { At = { 0, 1.55, -0.72 }, Size = { 1.45, 1.45, 1.35 } },
				Body = { At = { 0, 1.52, 0.2 }, Size = { 1.38, 1.42, 2.3 } },
				Taper = { At = { 0, 1.48, 1.2 }, Size = { 0.72, 0.88, 1.45 } },
				Belly = { At = { 0, 1.2, -0.1 }, Size = { 0.95, 0.72, 1.9 } },
				Dorsal = { At = { 0, 2.3, 0.45 }, Size = { 0.12, 0.95, 1.7 } },
			},
			Add = {
				{ Name = "TailRoot", Shape = "ell", At = { 0, 1.45, 1.9 }, Size = { 0.38, 0.52, 0.8 }, Role = "Body" },
				{ Name = "Stalk", Shape = "rod", From = { 0, 2.1, -0.4 }, To = { 0, 3.25, -0.7 }, Size = { 0.09 }, Role = "Gold" },
				{ Name = "Stalk", Shape = "rod", From = { 0, 3.25, -0.7 }, To = { 0, 3.12, -1.2 }, Size = { 0.09 }, Role = "Gold" },
				{ Name = "Lantern", Shape = "ell", At = { 0, 2.74, -1.25 }, Size = { 0.52, 0.64, 0.52 }, Role = "Accent", Glow = true },
				{ Name = "LanternCap", Shape = "disc", At = { 0, 3.08, -1.25 }, Size = { 0.32, 0.08 }, Role = "Gold" },
				{ Name = "LanternCap", Shape = "disc", At = { 0, 2.4, -1.25 }, Size = { 0.32, 0.08 }, Role = "Gold" },
			},
			-- At 2.25 the veil met the root only at its thin tip and read as a loose piece in profile.
			Anchors = { Tail = { 0, 1.42, 2.1 } },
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

		-- Boardwalk Beach
		boardwalk_seagull = {
			Pieces = { Beak = { Color = "Bill" }, Wing = { Role = "Accent" }, Foot = { Color = "Bill" } },
			-- Grey wings alone hid against the white body: a grey back says gull from the front too.
			Add = {
				{ Name = "Mantle", Shape = "ell", At = { 0, 1.5, 0.5 }, Size = { 1.5, 0.7, 1.4 }, Role = "Accent" },
				{ Name = "WingTip", Shape = "ell", At = { -0.9, 0.95, 0.85 }, Size = { 0.2, 0.5, 0.6 }, Turn = { 10, 0, -8 }, Color = "#3E4654", Mirror = true },
			},
		},
		boardwalk_starfish = {
			Pieces = {
				Body = { At = { 0, 1.75, 0 }, Size = { 1.85, 1.85, 1.05 } },
				Belly = { Remove = true },
				Smile = { At = { 0, 1.5, -0.5 }, Size = { 0.55, 0.08, 0.1 } },
				Foot = { Remove = true },
				Hand = { Remove = true },
			},
			Anchors = { Core = { 0, 1.75, 0 }, Top = { 0, 2.7, 0 } },
			Eyes = { Spread = 0.28, Lift = 0.2 },
		},
		-- A red crab carrying a pale spiral shell; on the rig's colors it read as a red tortoise.
		-- Balls round the shell read as a spiked ball: whorls that shrink up and back to a point read as a conch.
		boardwalk_hermit_crab = {
			Pieces = {
				Shell = { Role = "Accent", At = { 0, 1.2, 0.4 }, Size = { 1.95, 1.7, 2.1 } },
				Rim = { Remove = true },
				Plate = { Role = "Body", At = { 0, 0.42, 0.25 }, Size = { 1.6, 0.36, 1.9 } },
				Head = { Role = "Body", At = { 0, 1.2, -1.15 }, Size = { 1.15, 1.05, 1.0 } },
				Neck = { Role = "Body" },
				FrontFoot = { Role = "Body" },
				BackFoot = { Role = "Body" },
			},
			Add = {
				{ Name = "Whorl", Shape = "ell", At = { 0, 1.95, 0.7 }, Size = { 1.4, 1.2, 1.45 }, Turn = { 25, 0, 0 }, Color = "#E7B98A" },
				{ Name = "Whorl", Shape = "ell", At = { 0, 2.55, 0.95 }, Size = { 0.85, 0.8, 0.9 }, Turn = { 30, 0, 0 }, Role = "Accent" },
				{ Name = "Whorl", Shape = "ell", At = { 0, 2.98, 1.12 }, Size = { 0.42, 0.5, 0.45 }, Turn = { 35, 0, 0 }, Color = "#E7B98A" },
				{ Name = "Claw", Shape = "ell", At = { -0.5, 0.62, -1.6 }, Size = { 0.55, 0.45, 0.6 }, Role = "Body", Mirror = true },
			},
			Anchors = { Top = { 0, 1.72, -1.15 }, Snout = { 0, 1.15, -1.65 } },
		},
		boardwalk_sea_turtle = {
			Extras = { "spots" },
		},
		boardwalk_pelican = {
			Pieces = { Beak = { Remove = true }, Foot = { Color = "Bill" }, Wing = { Color = "#D9DEE6" } },
		},
		-- A round body with a small bump read as a blue blob: a long tapered body, a tall swept fin and a beak.
		boardwalk_dolphin = {
			Tail = "fluke",
			Pieces = {
				Body = { At = { 0, 1.5, 0.2 }, Size = { 1.2, 1.25, 2.5 } },
				Taper = { At = { 0, 1.55, 1.25 }, Size = { 0.7, 0.8, 1.7 }, Turn = { -8, 0, 0 } },
				Face = { At = { 0, 1.55, -0.75 }, Size = { 1.15, 1.1, 1.15 } },
				Belly = { At = { 0, 1.2, -0.25 }, Size = { 0.85, 0.6, 1.9 } },
				Lip = { At = { 0, 1.3, -1.45 }, Size = { 0.48, 0.36, 0.85 }, Role = "Body" },
				Dorsal = { At = { 0, 2.3, 0.45 }, Size = { 0.14, 1.05, 1.0 }, Turn = { -38, 0, 0 }, Role = "Accent" },
				Fin = { Remove = true },
			},
			Anchors = { Tail = { 0, 1.62, 2.0 } },
		},
		-- A pale pearl on a cream otter was lost: a larger lilac pearl that glows.
		boardwalk_pearl_otter = {
			EarScale = 0.75,
			Pieces = {
				Body = { At = { 0, 0.9, 0.3 }, Size = { 1.45, 1.2, 2.1 } },
				Muzzle = { Size = { 0.9, 0.5, 0.42 } },
			},
			RemoveExtras = { "pearl" },
			Add = {
				{ Name = "Pearl", Shape = "ball", Anchor = "Neck", At = { 0, -0.32, -0.62 }, Size = { 0.9 }, Color = "#D9CCFF", Neon = true },
				{ Name = "Paw", Shape = "ball", Anchor = "Neck", At = { -0.46, -0.3, -0.55 }, Size = { 0.4 }, Role = "Accent", Mirror = true },
			},
		},
		boardwalk_glow_jelly = { Kits = { "jelly" } },
		-- A yellow forked tail behind a dark ball read as bee wings: the tail and fins take the body color.
		boardwalk_angler = {
			TailRole = "Body",
			Pieces = { Lip = { Size = { 0.75, 0.3, 0.2 }, Role = "Belly" }, Fin = { Role = "Body" }, Dorsal = { Role = "Body" } },
			Add = {
				{ Name = "Tooth", Shape = "ell", Anchor = "Snout", At = { -0.22, 0.02, -0.02 }, Size = { 0.1, 0.22, 0.1 }, Turn = { 0, 0, 180 }, Role = "Paper", Mirror = true },
				{ Name = "EyeRing", Shape = "ell", Anchor = "Eye", At = { 0, 0, 0.05 }, Size = { 0.6, 0.68, 0.12 }, Role = "Belly" },
			},
		},
		-- A manta: a flat diamond of two wide wings, horns at the face, a whip tail.
		boardwalk_aurora_ray = {
			RemoveExtras = { "fins" },
			Pieces = {
				Body = { At = { 0, 1.5, 0.15 }, Size = { 1.6, 0.62, 2.0 } },
				Taper = { At = { 0, 1.5, 0.95 }, Size = { 0.8, 0.45, 1.2 } },
				Face = { At = { 0, 1.55, -0.6 }, Size = { 1.3, 0.75, 1.0 } },
				Belly = { At = { 0, 1.3, 0 }, Size = { 1.4, 0.2, 1.7 } },
				Lip = { Remove = true },
				Fin = { Remove = true },
				Dorsal = { Remove = true },
			},
			-- Side on, narrow wings read as a jet or an eel: wide wings lifted toward their tips show their top to a camera above, and a thin whip replaces the beaded tail.
			Tail = "none",
			Add = {
				-- At 2.5 across a wing the ray read as a dart on the sheet (loop pass 1).
				{ Name = "Wing", Shape = "ell", At = { -1.8, 1.8, 0.15 }, Size = { 3.3, 0.22, 2.4 }, Turn = { 0, -18, -20 }, Role = "Body", Mirror = true },
				{ Name = "Wing", Shape = "ell", At = { -3.1, 2.3, 0.5 }, Size = { 1.0, 0.2, 0.8 }, Turn = { 0, -30, -24 }, Role = "Accent", Mirror = true },
				{ Name = "Horn", Shape = "ell", At = { -0.45, 1.6, -1.1 }, Size = { 0.18, 0.2, 0.6 }, Turn = { 0, 10, 0 }, Role = "Accent", Mirror = true },
				{ Name = "Whip", Shape = "rod", From = { 0, 1.5, 1.5 }, To = { 0, 1.75, 3.0 }, Size = { 0.1 }, Role = "Accent" },
			},
			Eyes = { Spread = 0.5, Lift = 0.2 },
			Anchors = { Tail = { 0, 1.5, 1.5 } },
		},
		-- A violet dome under a moon on a stalk read as a beetle (loop pass 1): the crescent stands on the shell as its mark, and big pale pincers say crab.
		boardwalk_moon_crab = {
			RemoveExtras = { "crescent" },
			Pieces = {
				Claw = { At = { -1.3, 1.2, -0.85 }, Size = { 0.85, 0.75, 0.9 }, Role = "Belly" },
			},
			Add = {
				{ Name = "Pincer", Shape = "ell", At = { -1.4, 1.62, -1.15 }, Size = { 0.4, 0.3, 0.62 }, Turn = { -25, 0, 0 }, Role = "Belly", Mirror = true },
				{ Name = "Moon", Shape = "arc", Anchor = "Top", At = { 0, 0.32, 0 }, Radius = 0.42, From = 90, To = 270, Count = 7, Size = { 0.26, 0.46 }, Role = "Moon", Neon = true },
			},
		},
		-- Four legs under a pink body read as a dinosaur (loop pass 1): a seadragon's tube snout, a tail curled under and leafy fronds along its sides.
		boardwalk_coral_seadragon = {
			Tail = "curl",
			Pieces = {
				Snout = { At = { 0, 2.1, -1.55 }, Size = { 0.42, 0.4, 1.2 } },
			},
			Add = {
				{ Name = "Frond", Shape = "ell", At = { -0.8, 1.15, -0.1 }, Size = { 0.12, 0.7, 0.55 }, Turn = { 0, 0, 40 }, Role = "Accent", Mirror = true },
				{ Name = "Frond", Shape = "ell", At = { -0.85, 1.05, 0.55 }, Size = { 0.12, 0.65, 0.5 }, Turn = { 0, 0, 50 }, Role = "Accent", Mirror = true },
				{ Name = "Frond", Shape = "ell", At = { -0.6, 1.9, -0.45 }, Size = { 0.12, 0.55, 0.45 }, Turn = { 0, 0, 35 }, Role = "Accent", Mirror = true },
			},
		},
		boardwalk_crabby_jr = {
			Pieces = {
				Claw = { Remove = true },
				Leg = { Role = "Body" },
				LegMid = { Role = "Body" },
				LegBack = { Role = "Body" },
			},
			-- In front of the face the big claw hid the sunglasses: it is held out to the side.
			Add = {
				{ Name = "Claw", Shape = "ell", At = { 1.75, 1.15, -0.55 }, Size = { 1.0, 0.95, 1.1 }, Role = "Body" },
				{ Name = "Pincer", Shape = "ell", At = { 1.85, 1.55, -0.95 }, Size = { 0.45, 0.3, 0.65 }, Turn = { -25, 0, 0 }, Role = "Body" },
				{ Name = "Claw", Shape = "ell", At = { -1.3, 0.95, -0.8 }, Size = { 0.55, 0.5, 0.6 }, Role = "Body" },
			},
		},

		-- Harbor Docks
		-- Round ball ears read as a teddy bear: thin wide discs with pink inside, a pointed nose and a thin pink tail.
		harbor_wharf_mouse = {
			Tail = "none",
			Pieces = {
				Nose = { At = { 0, 1.84, -1.62 }, Color = "Pink" },
				Muzzle = { At = { 0, 1.8, -1.2 }, Size = { 0.62, 0.5, 0.78 } },
			},
			Add = {
				{ Name = "Ear", Shape = "ell", Anchor = "Ear", At = { -0.15, 0.2, 0.05 }, Size = { 0.95, 0.95, 0.16 }, Turn = { 0, 12, 18 }, Role = "Body", Mirror = true },
				{ Name = "Ear", Shape = "ell", Anchor = "Ear", At = { -0.15, 0.2, -0.03 }, Size = { 0.66, 0.66, 0.1 }, Turn = { 0, 12, 18 }, Color = "Pink", Mirror = true },
				{ Name = "Tail", Shape = "rod", Anchor = "Tail", From = { 0, 0, 0 }, To = { 0, 0.3, 1.3 }, Size = { 0.12 }, Color = "Pink" },
				{ Name = "Tail", Shape = "rod", Anchor = "Tail", From = { 0, 0.3, 1.3 }, To = { 0, 1.0, 1.85 }, Size = { 0.1 }, Color = "Pink" },
			},
		},
		-- Face on, the round fish rig read as a ball and a silver body read as a pale blob: a long body with a blue back, the way a sardine is seen.
		harbor_sardine = {
			Pieces = {
				Body = { At = { 0, 1.5, 0.25 }, Size = { 1.05, 1.3, 2.9 } },
				Taper = { At = { 0, 1.52, 1.45 }, Size = { 0.7, 0.95, 1.8 } },
				Face = { At = { 0, 1.55, -0.8 }, Size = { 1.05, 1.15, 1.2 } },
				Belly = { At = { 0, 1.25, -0.1 }, Size = { 0.85, 0.7, 2.2 } },
				Dorsal = { At = { 0, 2.2, 0.45 }, Size = { 0.12, 0.7, 0.95 }, Turn = { -20, 0, 0 }, Color = "Navy" },
			},
			Anchors = { Tail = { 0, 1.52, 2.25 } },
			Add = {
				{ Name = "Back", Shape = "ell", At = { 0, 1.82, 0.35 }, Size = { 0.86, 0.62, 3.0 }, Color = "#4E7FA8" },
				{ Name = "Stripe", Shape = "patch", On = "Body", Yaw = -90, Pitch = 4, Size = { 2.2, 0.14, 0.2 }, Turn = { 0, 0, 0 }, Color = "Navy", Mirror = true },
			},
		},
		-- Seals and walruses lie on the ground on flippers: on the fish rig they floated like balloons.
		harbor_seal = {
			Hover = false,
			Swim = false,
			Tail = "fluke",
			Pieces = {
				Body = { At = { 0, 0.85, 0.25 }, Size = { 1.6, 1.5, 2.4 } },
				Taper = { At = { 0, 0.6, 1.25 }, Size = { 1.0, 0.85, 1.4 } },
				Face = { At = { 0, 1.75, -0.55 }, Size = { 1.45, 1.35, 1.3 } },
				Belly = { At = { 0, 0.7, -0.35 }, Size = { 1.25, 1.1, 1.3 } },
				Lip = { At = { 0, 1.5, -1.15 }, Size = { 0.6, 0.38, 0.35 }, Role = "Belly" },
				Fin = { At = { -0.75, 0.35, -0.55 }, Size = { 0.45, 0.14, 0.9 }, Turn = { 0, -20, -10 }, Role = "Body" },
				Dorsal = { Remove = true },
			},
			Anchors = { Tail = { 0, 0.4, 1.95 }, Snout = { 0, 1.55, -1.25 }, Top = { 0, 2.42, -0.55 } },
			Eyes = { Spread = 0.4, Lift = 0.15 },
		},
		harbor_puffin = {
			RemoveExtras = { "beak_big" },
			Pieces = {
				Head = { Role = "Belly" },
				Beak = { At = { 0, 1.95, -1.08 }, Size = { 0.55, 0.75, 0.62 }, Role = "Accent" },
				Foot = { Role = "Accent" },
			},
			Add = {
				{ Name = "Cap", Shape = "ell", At = { 0, 2.45, -0.15 }, Size = { 1.6, 1.0, 1.45 }, Role = "Body" },
				{ Name = "BeakBase", Shape = "ell", At = { 0, 1.98, -0.9 }, Size = { 0.6, 0.78, 0.22 }, Color = "#7C8490" },
				{ Name = "BeakStripe", Shape = "ell", At = { 0, 1.98, -1.24 }, Size = { 0.42, 0.6, 0.2 }, Color = "Bill" },
			},
		},
		harbor_otter = {
			EarScale = 0.75,
			Pieces = {
				Body = { At = { 0, 0.9, 0.3 }, Size = { 1.45, 1.2, 2.1 } },
				Muzzle = { Size = { 0.9, 0.5, 0.42 } },
			},
		},
		harbor_penguin = {
			Pieces = {
				Body = { At = { 0, 1.0, 0.15 }, Size = { 1.6, 1.75, 1.7 } },
				Belly = { At = { 0, 1.0, -0.45 }, Size = { 1.3, 1.5, 0.9 } },
				Wing = { At = { -0.82, 1.05, 0.1 }, Size = { 0.22, 1.1, 0.75 }, Turn = { 0, 0, -12 } },
			},
			Add = {
				{ Name = "EyeRing", Shape = "ell", Anchor = "Eye", At = { 0, 0, 0.05 }, Size = { 0.6, 0.68, 0.12 }, Role = "Belly" },
			},
		},
		harbor_octopus = {
			Pieces = {
				Body = { At = { 0, 1.3, 0 }, Size = { 2.1, 2.1, 2.0 } },
				Belly = { At = { 0, 1.0, -0.6 } },
				Foot = { Remove = true },
				Hand = { Remove = true },
			},
			Anchors = { Core = { 0, 1.05, 0 } },
		},
		-- A short pale beak read as a duck in a cap: a deep hooked beak and a pale face patch say parrot.
		harbor_admiral_parrot = {
			Pieces = {
				Beak = { Color = "#3B3F4A", At = { 0, 1.95, -1.08 }, Size = { 0.6, 0.78, 0.62 }, Turn = { 38, 0, 0 } },
				Wing = { Role = "Accent" },
				Foot = { Color = "#7C8490" },
			},
			Add = {
				{ Name = "Hook", Shape = "ell", At = { 0, 1.66, -1.3 }, Size = { 0.3, 0.42, 0.3 }, Turn = { 20, 0, 0 }, Color = "#3B3F4A" },
				{ Name = "EyeRing", Shape = "ell", Anchor = "Eye", At = { -0.05, 0, 0.05 }, Size = { 0.62, 0.66, 0.12 }, Role = "Paper" },
			},
		},
		harbor_ink_squid = {
			Pieces = {
				Body = { At = { 0, 1.55, 0.05 }, Size = { 1.7, 2.6, 1.7 } },
				Belly = { At = { 0, 1.1, -0.5 }, Size = { 1.2, 1.2, 0.8 } },
				Smile = { At = { 0, 1.05, -0.76 } },
				Foot = { Remove = true },
				Hand = { Remove = true },
			},
			-- A plain tall oval read as a bean: the mantle narrows to a point with a fin each side.
			Add = {
				{ Name = "Mantle", Shape = "ell", At = { 0, 2.85, 0.1 }, Size = { 1.1, 1.3, 1.1 }, Role = "Body" },
				{ Name = "Fin", Shape = "ell", At = { -0.7, 3.05, 0.1 }, Size = { 0.95, 0.16, 0.8 }, Turn = { 0, 0, 35 }, Role = "Body", Mirror = true },
				{ Name = "EyeRing", Shape = "ell", Anchor = "Eye", At = { 0, 0, 0.05 }, Size = { 0.6, 0.68, 0.12 }, Role = "Belly" },
			},
			Eyes = { Spread = 0.32, Lift = -0.05 },
		},
		harbor_foghorn_owl = {
			Pieces = {
				Head = { At = { 0, 2.15, -0.25 }, Size = { 1.75, 1.6, 1.5 } },
				Beak = { At = { 0, 1.98, -1.0 }, Size = { 0.32, 0.4, 0.3 }, Turn = { 25, 0, 0 }, Color = "Bill" },
			},
			Add = {
				{ Name = "EyeRing", Shape = "ell", Anchor = "Eye", At = { 0, 0, 0.05 }, Size = { 0.8, 0.8, 0.12 }, Role = "Belly" },
			},
			Eyes = { Spread = 0.36, Lift = 0.12, Size = { 0.44, 0.5, 0.16 } },
		},
		-- A round face read as a baby fish: a pointed snout over a wide grin, gill marks and a tall back fin.
		harbor_phantom_shark = {
			Pieces = {
				Face = { At = { 0, 1.58, -0.75 }, Size = { 1.1, 1.05, 1.45 } },
				Lip = { At = { 0, 1.27, -1.28 }, Size = { 0.7, 0.12, 0.2 }, Color = "Paper" },
				Dorsal = { At = { 0, 2.4, 0.2 }, Size = { 0.14, 1.15, 0.95 }, Turn = { -32, 0, 0 }, Glow = true },
				Fin = { Remove = true },
			},
			Add = {
				{ Name = "Snout", Shape = "ell", At = { 0, 1.72, -1.35 }, Size = { 0.72, 0.6, 0.85 }, Role = "Body" },
				{ Name = "Gill", Shape = "patch", On = "Body", Yaw = -120, Pitch = 8, Size = { 0.08, 0.5, 0.1 }, Role = "Accent", Mirror = true },
				{ Name = "Gill", Shape = "patch", On = "Body", Yaw = -108, Pitch = 8, Size = { 0.08, 0.5, 0.1 }, Role = "Accent", Mirror = true },
			},
		},
		harbor_beacon_narwhal = {
			Tail = "fluke",
			Pieces = {
				Body = { Size = { 1.45, 1.45, 2.2 } },
				Lip = { Role = "Belly" },
				Dorsal = { Remove = true },
			},
		},
		-- A round body under a crown read as a frog prince: a tall mantle above the eyes says octopus.
		harbor_kraken_kid = {
			Pieces = {
				Body = { At = { 0, 1.75, 0.1 }, Size = { 1.95, 2.6, 1.95 } },
				Belly = { At = { 0, 1.55, -0.55 }, Size = { 1.45, 1.25, 0.95 } },
				Smile = { At = { 0, 1.3, -0.98 } },
				Foot = { Remove = true },
				Hand = { Remove = true },
			},
			Eyes = { Spread = 0.34, Lift = 0.0 },
			Anchors = { Core = { 0, 1.05, 0 }, Top = { 0, 3.03, 0.1 } },
			-- Under a tall mantle the stock tentacle ring hid: a wider skirt tilted out so the arms show from the side.
			RemoveExtras = { "tentacles" },
			Add = {
				{ Name = "Tentacle", Shape = "ring", Anchor = "Core", At = { 0, -0.62, 0 }, Radius = 1.2, Count = 8, Turn = { 0, 22.5, 0 }, Tilt = 28, Size = { 0.5, 0.36, 1.45 }, Role = "Body" },
				{ Name = "Tip", Shape = "ring", Anchor = "Core", At = { 0, -0.85, 0 }, Radius = 1.9, Count = 8, Turn = { 0, 22.5, 0 }, Size = { 0.36, 0.3, 0.36 }, Role = "Accent" },
			},
		},
		harbor_walrus_pup = {
			Hover = false,
			Swim = false,
			Tail = "fluke",
			Pieces = {
				Body = { At = { 0, 0.9, 0.25 }, Size = { 1.8, 1.6, 2.4 } },
				Taper = { At = { 0, 0.6, 1.25 }, Size = { 1.1, 0.85, 1.4 } },
				Face = { At = { 0, 1.8, -0.55 }, Size = { 1.5, 1.4, 1.3 } },
				Belly = { At = { 0, 0.72, -0.35 }, Size = { 1.35, 1.15, 1.3 } },
				Lip = { Remove = true },
				Fin = { At = { -0.8, 0.35, -0.55 }, Size = { 0.5, 0.14, 0.9 }, Turn = { 0, -20, -10 }, Role = "Body" },
				Dorsal = { Remove = true },
			},
			Anchors = { Tail = { 0, 0.4, 1.95 }, Snout = { 0, 1.55, -1.25 }, Top = { 0, 2.48, -0.55 } },
			Eyes = { Spread = 0.4, Lift = 0.18 },
		},

		-- Downtown
		downtown_pigeon = {
			Pieces = { Beak = { Color = "#5B6070", Size = { 0.5, 0.24, 0.45 } }, Foot = { Color = "Pink" } },
			Add = {
				{ Name = "Sheen", Shape = "ell", Anchor = "Neck", At = { 0, 0.05, 0 }, Size = { 1.25, 0.55, 1.15 }, Role = "Accent" },
			},
		},
		downtown_sparrow = {
			Add = {
				{ Name = "Cap", Shape = "ell", At = { 0, 2.6, -0.25 }, Size = { 1.25, 0.55, 1.15 }, Role = "Accent" },
				{ Name = "Bib", Shape = "ell", At = { 0, 1.55, -0.82 }, Size = { 0.55, 0.42, 0.2 }, Color = "#3E3328" },
			},
		},
		downtown_alley_cat = {
			RemoveExtras = { "stripes" },
			Add = {
				{ Name = "Stripe", Shape = "patch", Yaw = 0, Pitch = 55, Size = { 0.34, 0.95, 0.4 }, Role = "Accent" },
				{ Name = "Stripe", Shape = "patch", Yaw = 55, Pitch = 35, Size = { 0.3, 0.85, 0.4 }, Role = "Accent", Mirror = true },
				{ Name = "Stripe", Shape = "patch", On = "Head", Yaw = 180, Pitch = 62, Size = { 0.22, 0.5, 0.3 }, Role = "Accent" },
			},
		},
		downtown_pug = {
			EarScale = 0.9,
			Pieces = { Muzzle = { Role = "Accent", Size = { 0.95, 0.6, 0.4 } } },
		},
		downtown_raccoon = {
			RemoveExtras = { "stripes", "mask" },
			Add = {
				-- A small patch round each eye left a grey body that read as a mouse, at the Raccoon Raid most of all (loop pass 1): one wide bandit band across both eyes.
				{ Name = "Mask", Shape = "ell", Anchor = "Eye", At = { -0.08, 0.02, 0.06 }, Size = { 0.95, 0.72, 0.14 }, Role = "Accent" },
				{ Name = "Mask", Shape = "ell", Anchor = "Snout", At = { 0, 0.42, 0.2 }, Size = { 0.7, 0.36, 0.3 }, Role = "Accent" },
				{ Name = "Band", Shape = "ell", Anchor = "Tail", At = { 0, 0.6, 0.5 }, Size = { 1.15, 0.3, 1.1 }, Turn = { 22, 0, 0 }, Role = "Accent" },
				{ Name = "Band", Shape = "ell", Anchor = "Tail", At = { 0, 1.25, 0.78 }, Size = { 1.12, 0.3, 1.08 }, Turn = { 26, 0, 0 }, Role = "Accent" },
				{ Name = "Band", Shape = "ell", Anchor = "Tail", At = { 0, 2.05, 1.12 }, Size = { 0.9, 0.42, 1.0 }, Turn = { 30, 0, 0 }, Role = "Accent" },
			},
		},
		downtown_corgi = {
			EarScale = 1.35,
			Pieces = { Body = { At = { 0, 0.85, 0.3 }, Size = { 1.55, 1.1, 2.2 } } },
		},
		-- The round bird with a big dark fan read as a duck: an upright slim body, folded dark wings, a short tail, a barred pale chest and a hooked bill.
		downtown_city_falcon = {
			TailRole = "Body",
			Tail = "stub",
			Pieces = {
				Body = { At = { 0, 1.0, 0.2 }, Size = { 1.4, 1.7, 1.55 }, Turn = { -12, 0, 0 } },
				Belly = { At = { 0, 1.0, -0.42 }, Size = { 1.0, 1.3, 0.7 } },
				Head = { At = { 0, 2.2, -0.25 }, Size = { 1.4, 1.35, 1.35 } },
				Beak = { At = { 0, 2.0, -0.95 }, Color = "Bill", Size = { 0.42, 0.42, 0.5 }, Turn = { 32, 0, 0 } },
				Wing = { Role = "Accent", At = { -0.72, 1.2, 0.6 }, Size = { 0.24, 1.0, 1.95 }, Turn = { 30, 0, -4 } },
			},
			-- The dark mask merged head and body into one lump: a falcon reads by pale cheeks, a yellow eye ring and a dark tear stripe.
			RemoveExtras = { "mask" },
			Add = {
				{ Name = "Cheek", Shape = "ell", At = { -0.4, 1.95, -0.62 }, Size = { 0.55, 0.62, 0.5 }, Role = "Belly", Mirror = true },
				{ Name = "EyeRing", Shape = "ell", Anchor = "Eye", At = { 0, 0, 0.05 }, Size = { 0.5, 0.6, 0.1 }, Color = "Bill" },
				{ Name = "Tear", Shape = "ell", Anchor = "Eye", At = { 0, -0.38, 0.02 }, Size = { 0.15, 0.42, 0.1 }, Role = "Accent" },
				{ Name = "Bar", Shape = "patch", On = "Belly", Yaw = 180, Pitch = 10, Size = { 0.55, 0.08, 0.1 }, Role = "Accent" },
				{ Name = "Bar", Shape = "patch", On = "Belly", Yaw = 180, Pitch = -15, Size = { 0.6, 0.08, 0.1 }, Role = "Accent" },
			},
		},
		downtown_penthouse_poodle = {
			Tail = "none",
			Pieces = { Muzzle = { Size = { 0.7, 0.5, 0.55 } } },
			Add = {
				{ Name = "Pom", Shape = "ball", At = { 0, 2.95, -0.4 }, Size = { 0.95 }, Role = "Body" },
				{ Name = "Pom", Shape = "ball", At = { 0, 1.55, 1.2 }, Size = { 0.68 }, Role = "Body" },
				{ Name = "Pom", Shape = "ball", At = { -0.45, 0.38, -0.42 }, Size = { 0.55 }, Role = "Body", Mirror = true },
				{ Name = "Pom", Shape = "ball", At = { -0.48, 0.38, 0.7 }, Size = { 0.58 }, Role = "Body", Mirror = true },
			},
			Anchors = { Top = { 0, 3.3, -0.42 } },
		},
		-- Small folded wings hid behind the head and near black membranes read as puffs: wide body colored membranes spread to the sides on dark finger bones.
		downtown_bat = {
			RemoveExtras = { "wings" },
			Add = {
				{ Name = "Wing", Shape = "ell", At = { -1.45, 1.9, 0.3 }, Size = { 2.2, 1.35, 0.1 }, Turn = { 0, 0, -12 }, Role = "Body", Mirror = true },
				{ Name = "Wing", Shape = "ell", At = { -1.85, 1.4, 0.3 }, Size = { 1.0, 0.6, 0.09 }, Turn = { 0, 0, 20 }, Role = "Body", Mirror = true },
				{ Name = "Finger", Shape = "rod", From = { -0.55, 2.0, 0.3 }, To = { -2.3, 2.3, 0.3 }, Size = { 0.12 }, Role = "Accent", Mirror = true },
				{ Name = "Finger", Shape = "rod", From = { -0.55, 2.0, 0.3 }, To = { -2.05, 1.3, 0.3 }, Size = { 0.11 }, Role = "Accent", Mirror = true },
				{ Name = "EyeRing", Shape = "ell", Anchor = "Eye", At = { 0, 0, 0.05 }, Size = { 0.6, 0.68, 0.12 }, Role = "Belly" },
			},
		},
		-- A pale body with ball ears read as a polar bear: grey fur, a white face, dark leaf ears, a pink nose and a thin pink tail.
		downtown_subway_possum = {
			Ears = "none",
			Tail = "none",
			Pieces = {
				Muzzle = { At = { 0, 1.78, -1.2 }, Size = { 0.6, 0.5, 0.85 } },
				Nose = { At = { 0, 1.86, -1.64 }, Color = "Pink" },
				Head = { Role = "Belly" },
				Body = { Role = "Accent" },
			},
			Add = {
				{ Name = "Ear", Shape = "ell", Anchor = "Ear", At = { -0.05, 0.1, 0 }, Size = { 0.6, 0.62, 0.14 }, Turn = { 0, 10, 20 }, Color = "#3E4250", Mirror = true },
				{ Name = "Tail", Shape = "rod", Anchor = "Tail", From = { 0, 0, 0 }, To = { 0, 0.2, 1.4 }, Size = { 0.16 }, Color = "Pink" },
				{ Name = "Tail", Shape = "rod", Anchor = "Tail", From = { 0, 0.2, 1.4 }, To = { 0, 0.85, 1.85 }, Size = { 0.13 }, Color = "Pink" },
			},
		},
		-- A navy body and tail read as a skunk: a white tail tip and chest, orange ears and legs, a long snout.
		downtown_midnight_fox = {
			Pieces = {
				Muzzle = { At = { 0, 1.75, -1.2 }, Size = { 0.7, 0.48, 0.85 } },
				Nose = { At = { 0, 1.85, -1.62 } },
				Belly = { Size = { 1.05, 1.05, 0.75 } },
				FrontFoot = { Role = "Accent" },
				BackFoot = { Role = "Accent" },
			},
			Add = {
				{ Name = "Tip", Shape = "ell", Anchor = "Tail", At = { 0, 2.15, 1.2 }, Size = { 0.95, 0.75, 1.05 }, Turn = { 30, 0, 0 }, Role = "Belly" },
				{ Name = "EyeRing", Shape = "ell", Anchor = "Eye", At = { 0, 0, 0.05 }, Size = { 0.6, 0.68, 0.12 }, Role = "Belly" },
			},
		},
		downtown_skyline_gargoyle = {
			Eyes = { Color = "#7CFFCB", Neon = true },
		},
		downtown_chrome_bulldog = {
			Material = "Metal",
			Reflectance = 0.15,
			-- A plain head read as any dog: a wide body, heavy jowls either side of a black nose, a low brow.
			Pieces = {
				Body = { At = { 0, 0.95, 0.2 }, Size = { 1.85, 1.35, 1.8 } },
				Head = { Size = { 2.0, 1.55, 1.55 } },
				Muzzle = { At = { 0, 1.7, -1.12 }, Size = { 0.7, 0.55, 0.45 } },
				Nose = { At = { 0, 1.92, -1.32 }, Size = { 0.3 } },
			},
			Add = {
				{ Name = "Jowl", Shape = "ell", At = { -0.34, 1.6, -1.1 }, Size = { 0.6, 0.62, 0.5 }, Role = "Belly", Mirror = true },
				{ Name = "Brow", Shape = "ell", At = { 0, 2.45, -1.0 }, Size = { 1.3, 0.3, 0.4 }, Role = "Accent" },
			},
		},
		downtown_tiny_tom = {
			Pieces = { Head = { At = { 0, 2.1, -0.45 }, Size = { 1.9, 1.75, 1.65 } } },
			Add = {
				{ Name = "EyeRing", Shape = "ell", Anchor = "Eye", At = { 0, 0, 0.05 }, Size = { 0.6, 0.68, 0.12 }, Role = "Belly" },
			},
		},
		-- A lion's mane rings the face: the horse ridge down the neck did not. One wide disc behind the head keeps it in the part budget.
		royal_king_lion = {
			RemoveExtras = { "mane" },
			Add = {
				{ Name = "Mane", Shape = "ell", At = { 0, 2.05, -0.05 }, Size = { 2.6, 2.5, 0.75 }, Color = "#D9822B", Role = "Mane" },
				{ Name = "Cape", Shape = "ell", At = { 0, 1.58, 0.4 }, Size = { 1.62, 0.32, 1.5 }, Turn = { -8, 0, 0 }, Role = "Accent" },
			},
		},
		-- A burst of sparks at the tip of a fox brush: the star round the body read as a starfish.
		-- Six small balls behind the body read as beads: glowing rays in the face's plane, above the tail.
		festival_firework_fox = {
			Kits = { "canine" },
			Tail = "brush",
			RemoveExtras = { "star" },
			Add = {
				{ Name = "Tail", Shape = "ring", Anchor = "Tail", At = { 0, 1.2, 1.55 }, Turn = { 90, 0, 0 }, Radius = 0.7, Count = 7, Size = { 0.2, 0.2, 1.0 }, Role = "Accent", Neon = true },
			},
		},
		-- With only a crown it read as the downtown corgi: a purple cape over the back with a pale trim at the neck.
		royal_corgi = {
			EarScale = 1.35,
			Pieces = { Body = { At = { 0, 0.85, 0.3 }, Size = { 1.55, 1.1, 2.2 } } },
			Add = {
				{ Name = "Cape", Shape = "ell", At = { 0, 1.12, 0.45 }, Size = { 1.7, 0.85, 1.95 }, Role = "Accent" },
				{ Name = "Trim", Shape = "ell", At = { 0, 1.45, -0.45 }, Size = { 1.3, 0.36, 0.42 }, Role = "Paper" },
			},
		},
		-- A crowned duck: a swan's long S neck, a small head and a black knob on an orange bill.
		royal_crown_swan = {
			Tail = "stub",
			Pieces = {
				Body = { At = { 0, 0.95, 0.3 }, Size = { 1.75, 1.45, 2.2 } },
				Head = { At = { 0, 3.3, -0.88 }, Size = { 0.86, 0.8, 0.95 } },
				Beak = { At = { 0, 3.2, -1.43 }, Size = { 0.32, 0.2, 0.52 }, Color = "#FF9A2E" },
				Wing = { At = { -0.78, 1.2, 0.4 }, Size = { 0.28, 0.9, 1.55 }, Turn = { 8, 0, -4 } },
				Foot = { Color = "#FF9A2E" },
			},
			Add = {
				{ Name = "Neck", Shape = "rod", From = { 0, 1.35, -0.5 }, To = { 0, 2.0, -0.85 }, Size = { 0.44 }, Role = "Body" },
				{ Name = "Neck", Shape = "ball", At = { 0, 2.0, -0.85 }, Size = { 0.44 }, Role = "Body" },
				{ Name = "Neck", Shape = "rod", From = { 0, 2.0, -0.85 }, To = { 0, 2.6, -0.82 }, Size = { 0.41 }, Role = "Body" },
				{ Name = "Neck", Shape = "ball", At = { 0, 2.6, -0.82 }, Size = { 0.41 }, Role = "Body" },
				{ Name = "Neck", Shape = "rod", From = { 0, 2.6, -0.82 }, To = { 0, 3.15, -0.8 }, Size = { 0.38 }, Role = "Body" },
				{ Name = "Knob", Shape = "ball", At = { 0, 3.3, -1.22 }, Size = { 0.2 }, Color = "#2E3140" },
			},
			Anchors = { Top = { 0, 3.75, -0.88 }, Neck = { 0, 1.75, -0.6 } },
			Eyes = { Spread = 0.34, Lift = 0.08, Size = { 0.24, 0.3, 0.12 } },
		},
		-- A pale blue dragon read as plastic: glassy skin, clear crystal wings, cut gems down the spine and one on the chest.
		-- Glass skin at 0.2 mirrored the sky to white and with pointed ears and clear wings it read as a glass pony: horns alone, and wings of blue crystal shards.
		royal_diamond_dragon = {
			-- Glass material rendered the pale blue as white: ice keeps the blue and a crystal sheen.
			Material = "Ice",
			Ears = "none",
			RemoveExtras = { "wings" },
			Add = {
				{ Name = "Wing", Shape = "box", Anchor = "Back", At = { -0.95, 0.5, 0.15 }, Size = { 1.6, 0.46, 0.12 }, Turn = { 0, 0, -25 }, Color = "#4AA8F0", Mirror = true },
				{ Name = "Wing", Shape = "box", Anchor = "Back", At = { -0.85, 0.85, 0.4 }, Size = { 1.45, 0.42, 0.12 }, Turn = { 0, 0, -45 }, Color = "#7FC8FF", Mirror = true },
				{ Name = "Wing", Shape = "box", Anchor = "Back", At = { -0.6, 1.05, 0.6 }, Size = { 1.15, 0.38, 0.12 }, Turn = { 0, 0, -65 }, Color = "#2F8BE0", Mirror = true },
				{ Name = "Facet", Shape = "box", At = { 0, 1.68, -0.15 }, Size = { 0.45, 0.45, 0.45 }, Turn = { 0, 45, 45 }, Role = "Glass" },
				{ Name = "Facet", Shape = "box", At = { 0, 1.75, 0.35 }, Size = { 0.55, 0.55, 0.55 }, Turn = { 0, 45, 45 }, Role = "Glass" },
				{ Name = "Facet", Shape = "box", At = { 0, 1.62, 0.85 }, Size = { 0.42, 0.42, 0.42 }, Turn = { 0, 45, 45 }, Role = "Glass" },
				{ Name = "Gem", Shape = "box", Anchor = "Neck", At = { 0, -0.15, -0.42 }, Size = { 0.34, 0.34, 0.34 }, Turn = { 0, 45, 45 }, Color = "#7FD3FF", Neon = true },
			},
		},
		-- Purple on purple hid its face and it read as any cat: velvet fur, cat whiskers, pale rings round the eyes, a gold collar and bell.
		royal_velvet_cat = {
			Kits = { "feline" },
			Material = "Fabric",
			RemoveExtras = { "collar" },
			Add = {
				{ Name = "Collar", Shape = "disc", Anchor = "Neck", At = { 0, 0.05, 0 }, Size = { 1.14, 0.2 }, Role = "Gold" },
				{ Name = "Bell", Shape = "ball", Anchor = "Neck", At = { 0, -0.18, -0.56 }, Size = { 0.28 }, Role = "Gold" },
				{ Name = "EyeRing", Shape = "ell", Anchor = "Eye", At = { 0, 0, 0.05 }, Size = { 0.56, 0.66, 0.12 }, Role = "Belly" },
			},
		},
		-- A peacock's fan and train with streamers: a crowned duck did not read as a peacock.
		festival_parade_peacock = {
			RemoveExtras = { "crown" },
			Extras = { "tuft" },
			Tail = "none",
			Pieces = { Beak = { Size = { 0.3, 0.28, 0.45 }, Turn = { 18, 0, 0 } } },
			Add = {
				{ Name = "Fan", Shape = "ell", At = { 0, 2.1, 1.2 }, Size = { 3.3, 2.7, 0.16 }, Turn = { -12, 0, 0 }, Role = "Body" },
				{ Name = "Train", Shape = "arc", At = { 0, 1.4, 1.28 }, Radius = 1.72, From = 12, To = 168, Count = 9, Size = { 0.55, 0.82 }, Role = "Accent" },
				{ Name = "Ribbon", Shape = "ell", At = { -0.75, 0.8, 1.15 }, Size = { 0.26, 1.2, 0.06 }, Turn = { -12, 0, 14 }, Role = "Bow" },
				{ Name = "Ribbon", Shape = "ell", At = { 0.75, 0.8, 1.15 }, Size = { 0.26, 1.2, 0.06 }, Turn = { -12, 0, -14 }, Color = "#4DA8FF" },
			},
		},
		-- A duck in a cap: a goose's thick neck and orange bill, a red plume, a shield, and shining metal.
		guardian_honk_knight = {
			Material = "Metal",
			Reflectance = 0.2,
			RemoveExtras = { "badge" },
			Tail = "stub",
			Pieces = {
				Body = { At = { 0, 1.05, 0.35 }, Size = { 2.15, 1.75, 2.6 } },
				Belly = { At = { 0, 0.88, -0.6 }, Size = { 1.5, 1.15, 1.0 } },
				Head = { At = { 0, 2.85, -0.95 }, Size = { 1.2, 1.12, 1.2 } },
				Beak = { At = { 0, 2.65, -1.7 }, Size = { 0.55, 0.3, 0.8 }, Color = "#FF9A2E" },
				Wing = { At = { -0.86, 1.3, 0.5 }, Size = { 0.42, 1.0, 1.8 }, Turn = { 12, 0, -3 }, Role = "Accent" },
				Foot = { Color = "#FF9A2E" },
			},
			Add = {
				{ Name = "Neck", Shape = "rod", From = { 0, 1.5, -0.5 }, To = { 0, 2.15, -0.78 }, Size = { 0.74 }, Role = "Body" },
				{ Name = "Neck", Shape = "ball", At = { 0, 2.15, -0.78 }, Size = { 0.74 }, Role = "Body" },
				{ Name = "Neck", Shape = "rod", From = { 0, 2.15, -0.78 }, To = { 0, 2.6, -0.9 }, Size = { 0.7 }, Role = "Body" },
				{ Name = "Plume", Shape = "ell", Anchor = "Top", At = { 0, 0.62, 0.3 }, Size = { 0.22, 0.75, 0.9 }, Turn = { -25, 0, 0 }, Role = "Bow" },
				{ Name = "Shield", Shape = "disc", At = { -1.2, 1.15, -0.05 }, Size = { 1.05, 0.12 }, Turn = { 0, 0, 90 }, Role = "Bow" },
				{ Name = "Shield", Shape = "disc", At = { -1.27, 1.15, -0.05 }, Size = { 0.5, 0.1 }, Turn = { 0, 0, 90 }, Role = "Gold" },
			},
			Anchors = { Top = { 0, 3.42, -0.95 }, Neck = { 0, 1.85, -0.7 }, Tail = { 0, 1.3, 1.5 } },
			Eyes = { Spread = 0.44, Lift = 0.1, Size = { 0.28, 0.36, 0.13 } },
		},
		-- A grey pup in a helmet read as a plain dog: a fox length muzzle, ears out under the helmet, a red plume and a shield.
		-- The gold helmet with its pale stripe read as a ball cap, and a plain silver dome as a beret: plated metal, a helm with a nose guard and a tall plume.
		guardian_pup = {
			Kits = { "canine" },
			Ears = "floppy",
			Material = "Metal",
			Reflectance = 0.15,
			RemoveExtras = { "helmet" },
			Add = {
				{ Name = "Helm", Shape = "ell", Anchor = "Top", At = { 0, 0.0, 0.05 }, Size = { 1.5, 1.05, 1.5 }, Role = "Accent" },
				{ Name = "Guard", Shape = "ell", Anchor = "Top", At = { 0, -0.42, -0.74 }, Size = { 0.2, 0.62, 0.16 }, Role = "Accent" },
				{ Name = "Plume", Shape = "ell", Anchor = "Top", At = { 0, 0.72, 0.3 }, Size = { 0.24, 0.9, 1.05 }, Turn = { -25, 0, 0 }, Role = "Bow" },
				{ Name = "Shield", Shape = "disc", At = { -0.85, 1.0, 0.1 }, Size = { 0.9, 0.1 }, Turn = { 0, 0, 90 }, Role = "Bow" },
				{ Name = "Shield", Shape = "disc", At = { -0.91, 1.0, 0.1 }, Size = { 0.42, 0.1 }, Turn = { 0, 0, 90 }, Role = "Gold" },
			},
		},
		-- A grey drake in a pale helmet read as unarmored: metal skin, bat wings, a silver helm with a glowing gold visor and plates down the spine.
		guardian_titan_tamer = {
			Kits = { "membrane_wings" },
			Material = "Metal",
			Reflectance = 0.15,
			RemoveExtras = { "helmet" },
			Add = {
				{ Name = "Helm", Shape = "ell", Anchor = "Top", At = { 0, 0.05, 0.05 }, Size = { 1.5, 0.8, 1.5 }, Role = "Silver" },
				{ Name = "Visor", Shape = "ell", Anchor = "Top", At = { 0, -0.22, -0.62 }, Size = { 1.25, 0.26, 0.28 }, Role = "Accent", Neon = true },
				{ Name = "Plate", Shape = "box", Anchor = "Back", At = { 0, 0.05, -0.45 }, Size = { 0.16, 0.45, 0.45 }, Turn = { 45, 0, 0 }, Role = "Accent" },
				{ Name = "Plate", Shape = "box", Anchor = "Back", At = { 0, 0.12, 0.05 }, Size = { 0.16, 0.52, 0.52 }, Turn = { 45, 0, 0 }, Role = "Accent" },
				{ Name = "Plate", Shape = "box", Anchor = "Back", At = { 0, 0.05, 0.55 }, Size = { 0.16, 0.45, 0.45 }, Turn = { 45, 0, 0 }, Role = "Accent" },
			},
		},
		-- Dark glasses on a beige bear read as a raccoon: no ears, a pale face, a smile and a straw sun hat.
		daily_sunny_sloth = {
			Ears = "none",
			RemoveExtras = { "glasses" },
			Pieces = { Muzzle = { At = { 0, 1.75, -1.1 }, Size = { 0.95, 0.6, 0.45 } } },
			Add = {
				{ Name = "Face", Shape = "ell", At = { -0.32, 2.1, -1.05 }, Size = { 0.75, 0.8, 0.4 }, Turn = { 0, -14, 10 }, Role = "Belly", Mirror = true },
				{ Name = "Smile", Shape = "ell", At = { 0, 1.62, -1.27 }, Size = { 0.42, 0.07, 0.1 }, Role = "Eye" },
				-- Sunglasses over the eyes hid the sloth's face and read as any critter: pushed up on the hat, with the brown patch that slopes down from each eye.
				{ Name = "Patch", Shape = "ell", Anchor = "Eye", At = { -0.12, -0.06, 0.05 }, Size = { 0.72, 0.46, 0.1 }, Turn = { 0, 0, -22 }, Color = "#8A6440" },
				{ Name = "Shades", Shape = "disc", Anchor = "Top", At = { -0.25, 0.3, -0.5 }, Size = { 0.38, 0.07 }, Turn = { 75, 0, 0 }, Role = "Eye", Mirror = true },
				{ Name = "Claw", Shape = "ell", At = { -0.45, 0.12, -0.8 }, Size = { 0.46, 0.12, 0.42 }, Color = "#5A4636", Mirror = true },
				{ Name = "Hat", Shape = "disc", Anchor = "Top", At = { 0, 0.02, 0.02 }, Size = { 1.95, 0.08 }, Color = "#E6C27A" },
				{ Name = "Hat", Shape = "ell", Anchor = "Top", At = { 0, 0.24, 0.04 }, Size = { 1.05, 0.5, 1.05 }, Color = "#E6C27A" },
				{ Name = "Hat", Shape = "disc", Anchor = "Top", At = { 0, 0.1, 0.04 }, Size = { 1.08, 0.14 }, Role = "Bow" },
			},
			Eyes = { Each = "Face", Spread = 0.05, Lift = 0.05 },
		},
		-- A brown duck in sunglasses: the barn owl's face discs and small beak, gold rims round the eyes and a book held to the chest.
		index_archivist_owl = {
			RemoveExtras = { "glasses" },
			Pieces = {
				Body = { At = { 0, 1.05, 0.1 }, Size = { 1.6, 1.9, 1.45 } },
				Belly = { At = { 0, 0.95, -0.45 }, Size = { 1.15, 1.4, 0.7 } },
				Head = { At = { 0, 2.35, -0.15 }, Size = { 1.75, 1.5, 1.5 } },
				Beak = { At = { 0, 2.18, -0.98 }, Size = { 0.3, 0.42, 0.3 }, Color = "#E8C89A" },
				Wing = { At = { -0.82, 1.15, 0.2 }, Size = { 0.26, 1.3, 1.1 }, Turn = { 0, 0, -6 }, Color = "#6E5038" },
			},
			Add = {
				{ Name = "Face", Shape = "ell", At = { -0.36, 2.34, -0.86 }, Size = { 0.95, 1.3, 0.3 }, Turn = { 0, -14, 12 }, Role = "Belly", Mirror = true },
				{ Name = "Rim", Shape = "disc", Anchor = "Eye", At = { 0, 0, -0.025 }, Size = { 0.7, 0.04 }, Turn = { 90, 0, 0 }, Role = "Gold" },
				{ Name = "Bridge", Shape = "rod", Anchor = "Eye", From = { 0.33, 0.04, -0.03 }, ToMid = true, Size = { 0.06 }, Role = "Gold" },
				{ Name = "Book", Shape = "box", Anchor = "Neck", At = { 0, -0.5, -0.5 }, Size = { 0.85, 0.65, 0.18 }, Turn = { -12, 0, 0 }, Color = "#8E3B46" },
				{ Name = "Book", Shape = "box", Anchor = "Neck", At = { 0, -0.5, -0.5 }, Size = { 0.87, 0.1, 0.2 }, Turn = { -12, 0, 0 }, Role = "Gold" },
			},
			Eyes = { Each = "Face", Spread = 0.05, Lift = 0.12, Size = { 0.4, 0.48, 0.16 } },
			Anchors = { Ear = { -0.45, 2.95, -0.15 }, Top = { 0, 3.1, -0.15 }, Neck = { 0, 1.75, -0.4 }, Snout = { 0, 2.2, -0.95 }, Back = { 0, 1.75, 0.35 } },
		},
		-- Dark glasses on a dark face hid its eyes: a cat's wide head and small muzzle, pale rings round the eyes and a gold trophy between the paws.
		index_curator_cat = {
			RemoveExtras = { "glasses" },
			Pieces = {
				Head = { Size = { 1.9, 1.6, 1.5 } },
				Muzzle = { At = { 0, 1.74, -1.12 }, Size = { 0.7, 0.42, 0.36 } },
				Nose = { At = { 0, 1.9, -1.27 }, Size = { 0.17 }, Color = "Pink" },
			},
			Add = {
				{ Name = "EyeRing", Shape = "ell", Anchor = "Eye", At = { 0, 0, 0.05 }, Size = { 0.56, 0.66, 0.12 }, Role = "Belly" },
				{ Name = "Trophy", Shape = "ell", Anchor = "Neck", At = { 0, -0.8, -0.68 }, Size = { 0.56, 0.46, 0.56 }, Role = "Gold" },
				{ Name = "Trophy", Shape = "ell", Anchor = "Neck", At = { 0, -1.05, -0.68 }, Size = { 0.14, 0.3, 0.14 }, Role = "Gold" },
				{ Name = "Trophy", Shape = "disc", Anchor = "Neck", At = { 0, -1.2, -0.68 }, Size = { 0.42, 0.1 }, Role = "Gold" },
			},
		},
		-- A round head and ears read as a bear: a long blunt head, eyes and tiny ears set high, a barrel body.
		season_captain_capybara = {
			EarScale = 0.6,
			Pieces = {
				Body = { At = { 0, 0.95, 0.3 }, Size = { 1.6, 1.35, 2.4 } },
				Belly = { At = { 0, 0.8, -0.5 }, Size = { 1.05, 0.9, 0.8 } },
				Head = { At = { 0, 1.95, -0.85 }, Size = { 1.3, 1.2, 1.3 } },
				Muzzle = { At = { 0, 1.62, -1.5 }, Size = { 1.0, 0.85, 1.0 }, Role = "Body" },
				Nose = { At = { 0, 1.85, -1.98 }, Size = { 0.24 } },
			},
			Anchors = { Ear = { -0.45, 2.45, -0.6 }, Top = { 0, 2.55, -0.85 }, Neck = { 0, 1.35, -0.75 }, Snout = { 0, 1.65, -2.0 } },
			Eyes = { Spread = 0.55, Lift = 0.25 },
		},
		-- A mint chick read as a duck: the phoenix's long plumes, swept wings and crest in opal mint, pink and lilac, and a pearl at the throat.
		season_opal_phoenix = {
			RemoveExtras = { "wings", "tuft" },
			Tail = "none",
			Pieces = {
				Beak = { At = { 0, 1.95, -1.0 }, Size = { 0.36, 0.4, 0.4 }, Color = "Gold" },
				Wing = { Remove = true },
				Body = { At = { 0, 1.0, 0.2 }, Size = { 1.35, 1.75, 1.7 } },
				Belly = { At = { 0, 0.95, -0.42 }, Size = { 0.9, 1.2, 0.6 } },
			},
			Add = {
				-- Pale pink and lilac in neon washed out to white: deeper opal tones in plain plastic.
				{ Name = "Wing", Shape = "ell", At = { -1.43, 1.71, 0.56 }, Size = { 1.6, 0.42, 0.1 }, Turn = { 0, 20, -15 }, Color = "#FF6FA0", Mirror = true },
				{ Name = "Wing", Shape = "ell", At = { -1.28, 2.01, 0.51 }, Size = { 1.6, 0.42, 0.1 }, Turn = { 0, 20, -40 }, Color = "#5FD6C0", Mirror = true },
				{ Name = "Wing", Shape = "ell", At = { -1.02, 2.23, 0.42 }, Size = { 1.6, 0.42, 0.1 }, Turn = { 0, 20, -65 }, Color = "#9A7CFF", Mirror = true },
				{ Name = "Tail", Shape = "ell", Anchor = "Tail", At = { 0, 0.35, 1.25 }, Size = { 0.3, 0.25, 2.6 }, Turn = { -25, 0, 0 }, Color = "#FF6FA0" },
				{ Name = "Tail", Shape = "ell", Anchor = "Tail", At = { -0.35, 0.1, 1.1 }, Size = { 0.26, 0.22, 2.2 }, Turn = { -15, -18, 0 }, Color = "#9A7CFF", Mirror = true },
				{ Name = "Tail", Shape = "ell", Anchor = "Tail", At = { -0.6, -0.05, 0.9 }, Size = { 0.22, 0.2, 1.7 }, Turn = { -8, -35, 0 }, Color = "#5FD6C0", Mirror = true },
				{ Name = "Crest", Shape = "ell", Anchor = "Top", At = { 0, 0.2, 0.35 }, Size = { 0.16, 0.95, 0.32 }, Turn = { -50, 0, 0 }, Color = "#FF6FA0" },
				{ Name = "Crest", Shape = "ell", Anchor = "Top", At = { -0.18, 0.1, 0.4 }, Size = { 0.14, 0.8, 0.28 }, Turn = { -55, 0, 15 }, Role = "Body", Mirror = true },
				{ Name = "Pearl", Shape = "ball", Anchor = "Neck", At = { 0, -0.1, -0.5 }, Size = { 0.36 }, Color = "Pearl", Neon = true },
			},
		},
		-- A star round a mint chick read as a starfish: the top of its eggshell still on its head, with a jagged rim and a four leaf clover.
		-- With the rig's wide bill it still read as a duckling in a hat: a chick's small pointed beak.
		starter_lucky_hatchling = {
			RemoveExtras = { "star", "tuft" },
			Pieces = { Beak = { Size = { 0.34, 0.3, 0.42 }, Turn = { 18, 0, 0 } } },
			Add = {
				{ Name = "Shell", Shape = "ell", Anchor = "Top", At = { 0, -0.05, 0 }, Size = { 1.45, 1.0, 1.4 }, Color = "#FFF6E0" },
				{ Name = "Shell", Shape = "ring", Anchor = "Top", At = { 0, -0.3, 0 }, Turn = { 0, 25.7, 0 }, Radius = 0.7, Count = 7, Size = { 0.26, 0.32, 0.12 }, Color = "#FFF6E0" },
				{ Name = "Clover", Shape = "ring", Anchor = "Top", At = { 0.36, 0.22, -0.52 }, Turn = { 90, 0, 0 }, Radius = 0.17, Count = 4, Size = { 0.26, 0.07, 0.36 }, Color = "Leaf" },
			},
		},
	},
}
