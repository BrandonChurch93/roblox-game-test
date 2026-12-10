--!nonstrict
-- Constants for the effects library (`05-ART-DIRECTION.md` section 12). Each value lives here once; read it from this module.
-- Templates are built by `Build/BuildVfxLibrary` into `ReplicatedStorage.Assets.Vfx` and played through `UI/Vfx`.
-- Colors are Theme color names; the rarity color comes from the hatched pet.
return {
	Folder = "Vfx",
	-- A built in Roblox particle texture: a soft round spark. No uploads.
	SparkTexture = "rbxasset://textures/particles/sparkles_main.dds",
	Coin = {
		Color = "Sun",
		Rim = "SunDeep",
		-- Larger and half lit: at 0.8 studs and full light the burst at night was two faint points (G6.1 effects round 1).
		Count = 8,
		-- Gold coins tossed up from the head, spinning, that land and fade: sparkles alone read as a generic flare (G6.1 effects round 3).
		Pieces = 10,
		PieceStuds = { 0.13, 0.75 },
		FaceShare = 0.78,
		PieceUpSpeed = { 11, 15 },
		PieceOutSpeed = { 3, 6 },
		PieceGravity = 45,
		PieceFallSpeed = 40,
		PieceDrag = 0.5,
		PieceSpinDegPerSecond = { 600, 1000 },
		-- Landed coins gone fast; a "$" on both faces like the coins in the HUD: blank discs on the lawn read as cookies (G6.1 effects round 4).
		PieceLifeSeconds = { 1, 1.3 },
		PieceFadeShare = 0.45,
		PieceFloorDropStuds = 3,
		PieceMark = "coin",
		PieceMarkColor = "SunDeep",
		PieceMarkPx = 64,
		-- Over the head: at 2.5 the burst sat behind it from the follow camera (G6.1 effects round 2).
		LiftStuds = 4.2,
		SizeStuds = 1.3,
		LightEmission = 0.45,
		Speed = { 10, 16 },
		LifeSeconds = { 0.55, 0.85 },
		SpreadDeg = 40,
		Gravity = 40,
	},
	CoinStream = {
		Count = 6,
		Seconds = 0.6,
		GapSeconds = 0.06,
		ArcPx = 110,
		SizePx = 30,
	},
	StandTick = {
		Seconds = 5,
		RangeStuds = 70,
		-- Pops from the pedestal in front of the pet and fades below its label: risen through the label it covered the name and rate (G10.9 round 2).
		LiftStuds = 0.6,
		RiseStuds = 1.8,
		LifeSeconds = 1.3,
		WidthPx = 160,
		HeightPx = 44,
		Scale = 1.4,
		-- Pops in from half size: a tick that only rose read as a default billboard (G6.1 effects round 3).
		PopFromShare = 0.5,
		PopSeconds = 0.2,
		MaxPerTick = 8,
		-- Neighbouring stands popped together and their tags collided ("+$15+$120", G10.9 round 1): each starts a beat after the last.
		StaggerSeconds = 0.35,
		-- Pulled toward the camera so the tick draws in front of the stand label it rises through; an on-top billboard does not show in captures (G10.9 round 2).
		TowardCameraStuds = 4,
	},
	-- Over the dome, under a porch roof: the dome's top is 4.1 studs over the egg point and a porch roof 10.2. Inside the glass the burst read as a smudge (G6.1 effects round 2).
	-- Every reach is kept under 4.5 studs from the burst point so nothing clips the roof.
	Hatch = {
		LiftStuds = 5.4,
		-- Drawn stars, a rarity star on an Ink edge, that fly out spinning and pop away: the built in sparkle texture is a soft halo, so any pile of them read as a cloud (G6.1 effects round 3).
		StarGlyph = "star_solid",
		StarRim = "Ink",
		StarFillShare = 0.74,
		StarCount = { 4, 5, 5, 6, 7, 8, 9 },
		StarStuds = { 1.8, 2, 2.2, 2.5, 2.9, 3.2, 3.6 },
		StarSpeed = { 20, 28 },
		StarDrag = 3,
		StarGravity = 8,
		StarLifeSeconds = { 0.7, 1 },
		StarGrowSeconds = 0.12,
		StarShrinkShare = 0.35,
		StarSpinDegPerSecond = 360,
		-- Hero stars and a Paper accent, so a high tier burst has a hierarchy: all one gold, one size, it read as a sticker pile (G6.1 effects round 4).
		StarHeroCount = { 0, 0, 1, 1, 1, 2, 2 },
		StarHeroScale = 1.8,
		StarAccent = "Paper",
		StarAccentShare = 0.3,
		-- Stars fan out evenly round the burst in the camera's plane, flattened and drawn toward the viewer: a random spread rose into the porch roof (round 5) and clumped behind the post (round 6).
		StarRiseShare = 0.55,
		StarForward = { 0.1, 0.4 },
		StarJitterDeg = 14,
		-- A soft Paper halo behind each star, so the burst glows after dark and parts from a warm wall by day (a gold halo sank into a yellow wall, round 7).
		StarGlow = "Paper",
		StarGlowShare = 2,
		StarGlowTransparency = 0.35,
		-- A few soft sparks under the stars for glitter.
		SparkCount = { 4, 5, 6, 7, 8, 10, 12 },
		SparkSize = { 0.9, 1.6 },
		SparkGrowthPerTier = 0.1,
		SparkSolidShare = 0.5,
		-- At full light the night bloom turned the rarity color white; at 0.5 a midday burst washed the porch (G6.1 effects round 3).
		SparkLightEmission = 0.3,
		-- Born small and fast, full size a quarter of the way through: born full size at 9 to 14 studs a second, they overlapped into one ball by day.
		SparkSpeed = { 16, 24 },
		SparkDrag = 5,
		SparkBirthShare = 0.4,
		SparkPeakAt = 0.25,
		SparkLifeSeconds = { 0.6, 1.1 },
		-- Streaks along their own flight, out from the burst point: wide and short, thin ones read as hairs.
		-- White hot at birth, cooling to the rarity color: in one color the burst said only "bright" (G6.1 effects round 3).
		RayHotColor = "Paper",
		RayCount = { 6, 8, 8, 10, 12, 14, 16 },
		RaySize = { 3.4, 1 },
		RaySquash = 1.6,
		RaySpeed = { 18, 24 },
		RayLifeSeconds = { 0.3, 0.4 },
		RayDrag = 4,
		-- A Neon flash in the rarity color that pops and fades, lighting the porch. Larger or slower, by day it read as a solid ball hiding the stars.
		FlashStuds = { 1, 1.2, 1.4, 1.6, 2.4, 2.8, 3.2 },
		FlashSeconds = 0.3,
		-- The day haze came from the sparks, not the light; at half this a night burst lit nothing (G6.1 effects round 4).
		LightRangeStuds = { 10, 12, 14, 16, 26, 30, 34 },
		LightBrightness = { 2, 2.5, 3, 3.5, 6, 7, 8 },
		LightSeconds = 0.9,
		-- A see through Neon shell behind the flash: the ForceField shell barely showed (G6.1 effects round 2).
		RingFromStuds = 1,
		RingToStuds = { 5, 6, 6.5, 7, 8, 9, 10 },
		RingSeconds = 0.5,
		-- Faint: at 0.55 the shell filled the burst with a yellow haze once the deck ring gave it a shape (G6.1 effects round 4).
		RingFromTransparency = 0.8,
		-- A glowing ring that runs out from the incubator's collar and fades as it grows: the burst had no silhouette (G6.1 effects round 3).
		-- Raised and closed: 20 gapped segments flat on the deck read as caution tape (G6.1 effects round 4).
		WaveSegments = 36,
		WaveSegmentStuds = { 0.32, 0.22 },
		-- At one times the segment the deck ring read as a flat stripe (G6.1 effects round 7).
		WaveThickScale = 1.8,
		WaveChordShare = 1.08,
		WaveFromStuds = 3.2,
		WaveToStuds = { 6, 6.5, 7, 8, 9, 10, 11 },
		WaveSeconds = 0.6,
		WaveLiftStuds = 2.1,
		-- Flat pieces lit by the scene that tumble down and lie on the ground: as sprites they read as glitter, in Neon as chips lit from inside (G6.1 effects round 3).
		ConfettiFromRarity = "Legendary",
		-- More and wider: 48 pieces at 5 to 11 studs a second stayed by the domes (G6.1 effects round 4).
		ConfettiCount = 120,
		ConfettiColors = { "Sun", "Coral", "Teal", "Mint", "Sky", "Violet" },
		ConfettiPieceStuds = { 0.5, 0.05, 0.32 },
		ConfettiScale = { 0.7, 1.4 },
		ConfettiOutSpeed = { 9, 19 },
		ConfettiUpSpeed = { 4, 9 },
		ConfettiGravity = 24,
		ConfettiFallSpeed = 4.5,
		ConfettiDrag = 0.9,
		ConfettiSpinDegPerSecond = { 180, 540 },
		ConfettiLifeSeconds = { 2.4, 3.2 },
		ConfettiFadeShare = 0.25,
		-- The ground under the egg point: a porch deck sits a stud below it.
		ConfettiFloorDropStuds = 1,
	},
	SkyBeam = {
		FromRarity = "Mythic",
		HeightStuds = 600,
		-- A beam samples its transparency only at segment ends: with one segment the foot and mid fades never drew (G6.1 effects round 7).
		Segments = 60,
		-- Six nested beams, wide and faint to narrow and bright, for a soft edge: three made hard bands (G6.1 effects round 2), five still read as stripes (round 3), an 18 stud halo showed hard side slabs (round 6).
		-- A layer without Color takes the rarity color.
		-- A quarter wider inside the 18 stud limit, with a stronger core: from across the yard it read thin and washed out (loop pass 1, effects beam 5).
		Layers = {
			{ Name = "Outer", WidthStuds = 16, Transparency = 0.9 },
			{ Name = "Wide", WidthStuds = 13, Transparency = 0.75 },
			{ Name = "Glow", WidthStuds = 9.5, Transparency = 0.58 },
			{ Name = "Inner", WidthStuds = 6.5, Transparency = 0.38 },
			{ Name = "Hot", WidthStuds = 3.6, Transparency = 0.28 },
			{ Name = "Core", WidthStuds = 1.6, Transparency = 0.15, Color = "Paper" },
		},
		TopWidthShare = 0.45,
		-- Half way up the beam is half faded; the top is gone.
		MidFadeAt = 0.55,
		MidFadeShare = 0.5,
		-- The foot fades in over this share of the height: drawn from the incubator, its white core hid the incubators (G6.1 effects round 6).
		FootFadeShare = 0.02,
		Seconds = 7,
		FadeSeconds = 1.2,
		LightEmission = 1,
		PulseHz = 0.8,
		PulseShare = 0.08,
		-- Sparkles rising inside the beam: at 1.6 studs and 30 to 48 studs a second none showed from the street (G6.1 effects round 3).
		MoteRate = 40,
		MoteSpeed = { 14, 26 },
		MoteLifeSeconds = { 3, 4.5 },
		MoteSize = { 2.6, 1 },
		MoteSpreadDeg = 4,
		-- A light at the beam's foot and rings running out from it: a plain pillar seemed to come from nowhere (G6.1 effects round 4).
		-- The rings ride high on the beam: run out along the floor they cut through walls and roofs (round 6).
		LightRangeStuds = 30,
		LightBrightness = 4,
		RingEverySeconds = 1.2,
		RingStuds = 11,
		RingThickScale = 3,
		-- Over the roofs: at 26 studs a ring cut through a tier 5 roof and read as a stray pink bar (loop pass 1).
		RingLiftStuds = 48,
	},
	-- Glyph stars on billboards: balls, small or large, read as a glow or as orbs, never as stars (G6.1 grab rounds 1 and 2).
	-- Sized in studs and edged in Ink like the bonk pop and the hatch stars: at a fixed 56 px, 1.8 studs over the head,
	-- they read from across a yard as sparkles on the wall behind (loop pass 1, effects bonk 4).
	BonkStars = {
		Count = 4,
		RadiusStuds = 1.35,
		AboveHeadStuds = 0.75,
		StarStuds = 1.15,
		Rim = "Ink",
		FillShare = 0.78,
		TurnsPerSecond = 1.1,
		SizeStuds = 0.2,
		-- A small twinkle behind each outlined star; at 0.9 the glints read as lens flares (loop pass 1).
		GlintStuds = 0.45,
		GlintRate = 8,
		GlintLifeSeconds = 0.2,
		BobStuds = 0.25,
		Color = "Sun",
		-- Solid: outline stars over a lying player read as thin and faint (G6.1 grab round 7).
		Glyph = "star_solid",
		GlyphPx = 56,
		MaxDistanceStuds = 120,
	},
	-- A burst at the player's shoulder on the guardian's side, where her beak lands.
	-- Smaller since the shared spark template holds solid for half its life: at 30 by 1.6 studs it hid the shoulders (G6.1 effects round 2).
	BonkHit = {
		Count = 20,
		LiftStuds = 1.6,
		AheadShare = 0.12,
		Color = "Sun",
		SizeStuds = { 1, 0.25 },
	},
	-- Sparks off the egg as it comes up into the arms: the grab had no beat of its own.
	GrabSparkle = { Count = 14, Color = "Sun", SizeStuds = { 0.7, 0.15 } },
	-- A comic burst over the hit: a Paper star behind an Ink edged Sun star, turned apart for ten points, landing squashed and springing round.
	-- A half see through Coral disc read as a muddy badge at night (G6.1 effects round 2).
	BonkPop = {
		SizePx = 140,
		Glyph = "star_solid",
		-- Coral behind: Paper petals vanished against a bright sky (G6.1 effects round 4).
		Back = "Coral",
		BackShare = 1.35,
		BackTurnDeg = 36,
		Rim = "Ink",
		Fill = "Sun",
		FillShare = 0.84,
		RiseStuds = 0.5,
		FromScale = 0.3,
		GrowSeconds = 0.08,
		SquashFrom = { 1.35, 0.7 },
		SquashSeconds = 0.35,
		HoldSeconds = 0.2,
		ShrinkSeconds = 0.25,
		MaxDistanceStuds = 150,
	},
	-- The fire call (addendum 01 section 13). Colors are `Callouts.Kinds.fire.Colors` names.
	CallFire = {
		-- Built into every Studio install, so no upload. The default sparkle texture reads as hair when tinted grey.
		SoftTexture = "rbxasset://textures/particles/smoke_main.dds",
		-- A flame is three nested teardrops; each layer is this share of the outer one's width and height.
		-- The outer layers are see-through so the bright core shows from every side.
		FlameLayers = {
			{ Share = 1, Color = "Ember", Transparency = 0.35 },
			{ Share = 0.74, Color = "Flame", Transparency = 0.15 },
			{ Share = 0.46, Color = "Core", Transparency = 0 },
		},
		-- A teardrop is a round belly under a narrow tip: Lift is the blob's centre and Height its size, as shares of the layer's height.
		-- Two blobs, not three, so five flames and a prop stay inside `Budgets.Calls.FireSetPartsMax`.
		FlameBlobs = {
			{ Lift = 0.32, Width = 1, Height = 0.64 },
			{ Lift = 0.7, Width = 0.5, Height = 0.6 },
		},
		FlameWidthShare = 0.62,
		FlickerHz = 2.4,
		FlickerShare = 0.08,
		-- Reduce Motion: the flicker becomes a slow pulse and the flames stop swaying and sparking.
		ReducedFlickerHz = 0.5,
		WobbleHz = 3.1,
		WobbleShare = 0.06,
		HeatLerpPerSecond = 4,
		SinkStuds = 0.4,
		EmberRate = 5,
		EmberLifetime = { 0.8, 1.6 },
		EmberSpeed = { 4, 8 },
		EmberSize = 0.25,
		EmberSpreadDegrees = 25,
		-- The engine's Fire adds licking motion inside the core; it has a minimum size of 2.
		LickShare = 0.55,
		LickMinStuds = 2,
		LickHeat = 6,
		LightRange = 26,
		LightBrightness = 2.2,
		SmokeRate = 10,
		SmokeLifetime = { 4, 7 },
		SmokeSpeed = { 6, 9 },
		SmokeSize = { 4, 16 },
		-- A puff fades in from Start, is thickest at PeakAt of its life, then fades out.
		SmokeTransparency = { Start = 0.6, Peak = 0.2, PeakAt = 0.15 },
		SmokeSpreadDegrees = 12,
		SmokeSpinDegrees = 20,
		WaterWidthStuds = 0.7,
		WaterEndShare = 1.6,
		WaterCurveStuds = 4,
		WaterTransparency = { 0.15, 0.35 },
		WaterSegments = 16,
		HitLiftStuds = 1,
		SplashRate = 30,
		SplashLifetime = { 0.3, 0.6 },
		SplashSpeed = { 4, 8 },
		SplashSize = 0.5,
		SplashSpreadDegrees = 70,
		SplashGravity = 30,
		SteamBurst = 24,
		SteamLifetime = { 0.8, 1.4 },
		SteamSpeed = { 4, 7 },
		SteamSize = { 1.5, 4 },
		SteamTransparency = 0.2,
		SteamSpreadDegrees = 40,
		-- The last flame out: a ring of steam runs out over the ground with a sparkle in the core color.
		OutRingStuds = 9,
		OutRingThick = 2.4,
		OutRingLiftStuds = 0.6,
		OutSteamBurst = 48,
		OutSparkCount = 26,
		OutSparkSize = { 1.2, 0.2 },
		OutSparkLiftStuds = 2.5,
		-- While spraying, the nozzle leaves the tank for the right hand on a hose.
		HeldNozzleStuds = { 0.7, 0.16 },
		HeldNozzleColor = "InkSoft",
		-- The spraying arm swings up to aim the nozzle: hanging at the side the stream read as coming from the hip.
		HoldArmDeg = 75,
		HoseWidthStuds = 0.14,
		HoseCurveStuds = 1.2,
		HoseColor = "InkSoft",
		-- The station bell: its bay lights blink in the Flame color while the bell swings.
		BellFlashHz = 2.5,
		BellFlashColor = "Flame",
		BellSwingDeg = 14,
		BellSwingHz = 2.2,
	},
	-- A soft puff of Sand at a running guardian's feet.
	Dust = {
		Texture = "rbxasset://textures/particles/smoke_main.dds",
		Color = "Sand",
		Rate = 40,
		SizeStuds = { 4, 7 },
		LifeSeconds = { 0.45, 0.75 },
		Speed = { 2, 5 },
		Transparency = 0.05,
		SpreadDeg = 60,
	},
	-- A new home rises out of the plot in height bands, bottom first, with Sand dust along its footing.
	-- FreshSeconds: a home that streams in later than this after it was built appears whole.
	HomeBuild = {
		FreshSeconds = 6,
		Bands = 9,
		DropStuds = 14,
		RiseSeconds = 0.5,
		GapSeconds = 0.16,
		Overshoot = 1.4,
		PuffSpots = 8,
		PuffCount = 16,
		PuffLiftStuds = 1,
	},
	-- The Speed Gate opening, played for the player it opened for only: the scanner flashes, the beam lights turn
	-- green one after another, the barrier sinks into the road and shells burst over the beam in the district color.
	-- Opened far from the gate, the player gets the banner and sting now and the gate plays when it next streams in.
	SpeedGate = {
		OpenLight = "Mint",
		ScanFlashes = 3,
		ScanSeconds = 0.18,
		SweepSeconds = 1.1,
		DropDelaySeconds = 0.5,
		DropSeconds = 1.3,
		SinkStuds = 0.6,
		-- At 46 sparks of 1.6 studs a shell read as a speck from the road 60 studs out (G9.3 capture gate_open_t3).
		Shells = 8,
		ShellEverySeconds = 0.28,
		ShellDelaySeconds = 0.9,
		ShellRiseStuds = { 8, 20 },
		ShellSpreadShare = 0.9,
		ShellSparks = 90,
		ShellSparkStuds = { 3.2, 0.4 },
		ShellFlashStuds = 18,
		ShellFlashSeconds = 0.5,
		Sting = "stinger_levelup",
		Pop = "fireworks",
		BannerSeconds = 4,
		BannerGlyph = "unlock",
	},
	-- The admin panel's fireworks (Config/Admin): gate shells in turn round the point, each in the next party color.
	Fireworks = {
		Shells = 12,
		EverySeconds = 0.3,
		SpreadStuds = 30,
		RiseStuds = { 0, 18 },
		Colors = { "Sun", "Coral", "Teal", "Mint", "Sky", "Violet" },
		Pop = "fireworks",
	},
	-- The weather around the camera (WeatherFx). Rates are at full share and scale with the weather's ramp; Reduce Motion takes ReducedShare of every rate and drops the flash.
	-- The rig follows the camera: rain falls from a sheet RainHeightStuds above it, splashes land on the ground found below it.
	Weather = {
		Texture = "rbxasset://textures/particles/smoke_main.dds",
		ReducedShare = 0.4,
		GroundProbeStuds = 200,
		ProbeSeconds = 0.25,
		UpdateHz = 10,
		-- No weather falls inside a home or above the cloud deck; the sky look still changes.
		DryZones = { "cloud" },
		-- One emitter gives out near RateCapPerEmitter a second whatever its Rate (one at 900 read as a few streaks, four read as rain: G13.1 round 1), so a sheet splits its rate.
		RateCapPerEmitter = 400,
		-- At 110 studs and 0.09 studs wide the rain was a few faint hairs; a tighter sheet and wider drops read at night (G13.1 round 1).
		Rain = {
			AreaStuds = 60,
			HeightStuds = 45,
			Rate = { rain = 1400, thunderstorm = 2200 },
			Color = "#C9D6E4",
			Speed = { 95, 120 },
			LifeSeconds = 0.6,
			SizeStuds = 0.3,
			StretchSquash = -3,
			Transparency = 0.35,
			LightInfluence = 0.25,
			DriftStuds = { 6, 0, 3 },
		},
		Splash = {
			AreaStuds = 70,
			Rate = { rain = 160, thunderstorm = 260 },
			Color = "#DCE5EE",
			LifeSeconds = 0.28,
			SizeStuds = { 0.15, 0.9 },
			Transparency = { 0.45, 1 },
			LiftStuds = 0.15,
		},
		-- Faint warm wisps rising off the ground stand in for heat shimmer: the engine has no screen distortion.
		-- Wet roads: the asphalt under each district's Roads folder gains reflectance in steps as the rain comes in. At 0.25 it mirrored a blue sky under grey clouds (G13.1 round 1).
		Wet = {
			Folder = "Roads",
			Material = "SmoothPlastic",
			Reflectance = { rain = 0.12, thunderstorm = 0.15 },
			Steps = 4,
			ChunkParts = 2000,
			RescanSeconds = 5,
			-- Each road part keeps its dry reflectance here, so a rescan never reads a wet value as dry.
			DryAttribute = "DryReflectance",
		},
		-- The soft texture carries its own falloff: at 0.9 the wisps could not be seen at noon, fully opaque they were a sandstorm (G13.1 round 1).
		Shimmer = {
			AreaStuds = 90,
			Rate = 45,
			Color = "#FFD49A",
			LifeSeconds = { 2.5, 4 },
			SizeStuds = { 8, 16 },
			Transparency = { 1, 0.8, 1 },
			RiseStuds = { 2, 4 },
			LightEmission = 0.35,
		},
		-- Low banks of fog rolling past at street height; the Atmosphere grade carries the distance.
		FogBank = {
			AreaStuds = 160,
			Rate = 18,
			Color = "#D4DCE3",
			LifeSeconds = { 8, 12 },
			SizeStuds = { 26, 40 },
			Transparency = { 0.9, 0.82, 1 },
			DriftStuds = { 2, 4 },
			LiftStuds = 4,
		},
		-- A bolt strikes far off, never a whole screen flash: the sky brightens by FlashBrightness and the bolt shows for FlashSeconds.
		Lightning = {
			EverySeconds = { 7, 16 },
			DistanceStuds = { 350, 700 },
			TopStuds = 420,
			Segments = 9,
			JagStuds = 26,
			WidthStuds = 2.4,
			Color = "#E6EEFF",
			FlashSeconds = 0.18,
			Flickers = 2,
			FlashBrightness = 0.12,
			SoundStudsPerSecond = 340,
			RumbleMaxDelaySeconds = 2.5,
		},
		-- Curtains to the north of the camera, each a row of soft vertical stripes: green at the foot, violet fading out at the top.
		-- Long horizontal ribbons read as a searchlight fan (G13.1 round 1), so the curtain is built from upright stripes that sway and drift in hue.
		Aurora = {
			Curtains = 3,
			Stripes = 14,
			DistanceStuds = 640,
			BaseStuds = 190,
			TallStuds = 220,
			TallSwayStuds = 50,
			GapStuds = 80,
			RowStuds = 160,
			RowLiftStuds = 40,
			WaveStuds = 90,
			WaveStep = 0.7,
			TallStep = 1.3,
			WidthStuds = { 120, 150 },
			Colors = { "#6CF2B0", "#45D6C6", "#A07CF8" },
			DriftShare = 0.6,
			Transparency = { { 0, 0.5 }, { 0.15, 0 }, { 0.6, 0.25 }, { 1, 1 } },
			DriftSeconds = 30,
			SwaySeconds = 18,
			LightEmission = 1,
		},
	},
	-- An aura's loop on a pet that holds it: motes thrown out from the body's center, slowed by Drag so they hang just past its surface, one emitter per aura held.
	-- Shares are of the pet's longest side. Motes that only drifted stayed inside the body and could not be seen (G13.1 round 1).
	Auras = {
		sunkissed = { Texture = "Spark", Colors = { "Sun", "Warn" }, Rate = 12, LifeSeconds = { 1.2, 1.8 }, SizeShare = { 0.3, 0 }, Speed = { 0.9, 1.4 }, Lift = 0.3, Transparency = { 0.1, 1 }, LightEmission = 0.8 },
		misty = { Texture = "Soft", Colors = { "Mist", "Paper" }, Rate = 6, LifeSeconds = { 2.4, 3.4 }, SizeShare = { 0.5, 0.9 }, Speed = { 0.3, 0.6 }, Lift = 0.05, Transparency = { 0.35, 1 }, LightEmission = 0.2 },
		stormcharged = { Texture = "Spark", Colors = { "Sky", "Violet" }, Rate = 24, LifeSeconds = { 0.5, 0.9 }, SizeShare = { 0.55, 0.15 }, Speed = { 1, 1.5 }, Lift = 0, Transparency = { 0, 1 }, LightEmission = 0.5 },
		stardust = { Texture = "Spark", Colors = { "Violet", "Paper" }, Rate = 10, LifeSeconds = { 1.4, 2.2 }, SizeShare = { 0.28, 0 }, Speed = { 0.9, 1.3 }, Lift = 0.15, Transparency = { 0.05, 1 }, LightEmission = 1 },
		aurora = { Texture = "Soft", Colors = { "Mint", "Violet" }, Rate = 7, LifeSeconds = { 2, 3 }, SizeShare = { 0.35, 0.6 }, Speed = { 0.6, 1 }, Lift = 0.25, Transparency = { 0.4, 1 }, LightEmission = 1 },
		DragSeconds = 0.5,
		SpinDeg = 40,
		SoftTexture = "rbxasset://textures/particles/smoke_main.dds",
	},
	-- City event props and effects (Phase 13). Built from parts by Shared/EventProps; the server places landed crates, EventFx draws what moves.
	Events = {
		SmokeTexture = "rbxasset://textures/particles/smoke_main.dds",
		-- At 3.4 studs, plain brown with a pale square, the crates read as two small shipping boxes and the event as nothing (loop pass 1, Egg Rush 4):
		-- larger and warmer, an egg stamp in the district's color on each side, an egg on the lid and a soft beacon over every landed crate.
		Crate = {
			SizeStuds = 5,
			Wood = "#D08A4A",
			Band = "#7A4A26",
			BandStuds = 0.45,
			EventStamp = "#FFF4E0",
			StampStuds = 2.6,
			EggShape = { 0.72, 1 },
			-- A landed crate stands open: an egg sitting on a closed lid said nothing about opening it (loop pass 1, Egg Rush 5).
			-- The lid is propped up on its back edge, light spills from inside and the egg's top peeks over the rim.
			-- Most of the egg rides above the rim: at 0.55 it read as a blue dome sunk in the box (loop pass 2, Egg Rush 5).
			Egg = { Share = { 0.5, 0.68 }, ShowShare = 0.85 },
			Lid = { Studs = 0.45, OpenDeg = 62 },
			Glow = { Color = "#FFE9A8", InsetShare = 0.86, Brightness = 2.5, RangeStuds = 12 },
			Sparkle = { Color = "#FFD23F", Rate = 8, SizeStuds = { 0.7, 0 }, LifeSeconds = { 1, 1.6 }, Speed = { 2, 4 }, Spread = 35 },
			Beacon = { HeightStuds = 40, Studs = 1.4, Transparency = 0.55 },
			Smoke = { Rate = 5, SizeStuds = { 2.5, 7 }, LifeSeconds = { 3, 4.2 }, Speed = { 7, 10 }, Transparency = { 0.25, 1 }, Spread = 12 },
		},
		-- The ground round a landed meteor egg until it is taken: a scorched disc, rim rocks, glowing embers and a beacon to find it by.
		Crater = {
			Scorch = "#3A3340",
			ScorchStuds = { 9, 0.12 },
			Rim = "#6B5A52",
			-- Mixed sizes and tilts, half sunk: seven alike read as a ring of beads (loop pass 5, Meteor Shower 5).
			RimRocks = 11,
			RockStuds = { 1.9, 0.8, 1.3, 0.6, 1.6, 1.0 },
			RockTiltDeg = { 8, 34 },
			RockSinkShare = 0.35,
			Ember = "#FF7A2A",
			Embers = 4,
			EmberStuds = 0.6,
			-- The beacon tapers and fades upward, and an ember pool lights the egg: a flat even column read as a pole (loop pass 4, Meteor Shower 6).
			-- Unlit and not additive: added light over the night sky washed the orange to tan or white.
			Beacon = { HeightStuds = 30, Studs = 2.2, Colors = { "#FFC266", "#FF7A2A" }, Fade = { { 0, 0.05 }, { 0.55, 0.5 }, { 1, 1 } }, TopShare = 0.35, LightEmission = 0, Brightness = 1 },
			-- A wide faint beam behind the core gives the column a soft edge, and it stops short of the HUD: a 48 stud flat column ran up through the event strip (loop pass 5, Meteor Shower 5).
			BeaconHalo = { WidthShare = 3.4, Transparency = 0.35 },
			-- A soft round particle stretched along the halo takes off its hard side edges; on the core too it dimmed the beam to nothing (loop pass 5).
			BeaconTexture = "rbxasset://textures/particles/smoke_main.dds",
			Rise = { Color = "#FFB347", Rate = 12, SizeStuds = { 0.4, 0 }, LifeSeconds = { 1.2, 2.2 }, Speed = { 3, 7 }, Spread = 20 },
			Smoke = { Color = "#4A4150", Rate = 3, SizeStuds = { 2, 6.5 }, LifeSeconds = { 2.6, 3.6 }, Speed = { 2.5, 4.5 }, Transparency = { 0.5, 1 }, Spread = 12 },
			Pool = { Studs = 3.6, Transparency = 0.35 },
			-- Softer, so the road's shine under it pools round the crater and does not run toward the camera as a smear (loop pass 5).
			Glow = { Range = 14, Brightness = 1.6, LiftStuds = 2 },
		},
		Parachute = {
			Panels = 8,
			RadiusStuds = 5,
			DropStuds = 2.2,
			PanelThickStuds = 0.15,
			-- The event's violet and cream, so beam, banner, stamp and canopy share one accent (loop pass 2, Egg Rush 6).
			Colors = { "#8B5CF6", "#FFF4E0" },
			CordStuds = 6.5,
			Cord = "#E9E1D2",
			SwayDeg = 9,
			SwayHz = 0.45,
			-- The falling crate stays until the server's landed crate has surely arrived, then the canopy folds away.
			LandHoldSeconds = 1.2,
			FoldSeconds = 0.6,
			-- After landing the canopy lies spent beside its crate for the rest of the event, so a crate reads as dropped from the sky (loop pass 2, Egg Rush 6).
			Drape = { Panels = 12, RadiusStuds = 3.8, HeightStuds = 1.7, OffsetStuds = 2, LeanDeg = 8, CordHeightStuds = 3.6 },
		},
		Stork = {
			Body = { 12, 11, 34 },
			Plumage = "#F5F1EA",
			WingTip = "#3A3540",
			Beak = "#F29A3A",
			Legs = "#F29A3A",
			Basket = "#9C6B3C",
			Head = 6.5,
			NeckLift = 5,
			WingSpan = 22,
			WingFlapDeg = 10,
			WingFlapHz = 0.35,
			BobStuds = 1.2,
			BobHz = 0.25,
			Light = { Range = 30, Brightness = 2.5, Color = "#FFE7C2" },
		},
		Meteor = {
			HeadStuds = 2.4,
			Head = "#FFD49A",
			Trail = { "#FFB25B", "#FF6B5B" },
			TrailRate = 70,
			TrailLife = { 0.4, 0.7 },
			TrailSize = { 3, 0.4 },
			StreakWidthStuds = 6,
			StreakSeconds = 0.55,
			-- Full additive light washes the orange to white against a bright sky.
			StreakEmission = 0.35,
			LightRange = 40,
			LightBrightness = 3,
			Ring = "#FFD49A",
			RingStuds = { 2, 26 },
			RingTransparency = { 0.1, 1 },
			-- Streaks that burn out high over the city between drops, so the sky reads as a shower (loop pass 4, Meteor Shower 5).
			-- Several in the sky at once at mixed sizes, so it reads as a shower and not one shooting star (loop pass 5, Meteor Shower 5).
			Sky = { EverySeconds = 0.4, Scale = { 2.5, 7 }, DistanceStuds = { 320, 650 }, HeightStuds = { 200, 320 }, SpreadStuds = 280, RunStuds = { 140, 240 }, Seconds = { 1.2, 1.9 } },
			-- A sky streak is a thin hot line, pale at the head and burning out to red, with no smoke: wide smoky wedges read as tan paper (loop pass 5, Meteor Shower 5).
			-- A faint violet over the whole city while the shower runs, so the night reads as an event and not any night (loop pass 5).
			SkyGrade = { Tint = "#EFE6FF", Saturation = 0.08 },
			SkyTrail = { Colors = { "#FFE7B8", "#FF8A3D", "#B45CF6" }, Fade = { { 0, 0 }, { 0.3, 0.2 }, { 1, 1 } }, WidthShare = 0.34, Emission = 0.5 },
		},
		-- A stamina bar over the rampaging guardian that empties with each bonk: nothing in the world showed the 12 bonks it takes (loop pass 4, Rampage 6).
		-- Sun for stamina, not a damage red; the guardian's name on it and an inset fill so the track shows (loop pass 4, Rampage 5).
		Rampage = { Bar = { Px = { 280, 34 }, LiftStuds = 4, MaxDistanceStuds = 400, Fill = "Sun", Track = "Paper", Edge = "Ink", InsetPx = 4, TickPx = 2, TickTransparency = 0.55 } },
		Raccoon = {
			Pet = "downtown_raccoon",
			Scale = 2,
			Sack = "#C9A46B",
			-- At 1.1 the sack was a lump on its back that no one saw (loop pass 1).
			SackStuds = 1.6,
			GroundProbeStuds = 6,
			TiptoeHz = 2.4,
			RunHz = 5,
			BobStuds = 0.35,
			LeanDeg = 10,
			-- Tiptoeing it hunches forward and low: upright it read cute, not sneaky (loop pass 4, Raccoon Raid 6).
			SneakLeanDeg = 14,
			SneakDropStuds = 0.5,
			FollowSharpness = 12,
			Dust = { Rate = 18, SizeStuds = { 1.4, 3 }, Color = "#D8C8AE" },
			OutSeconds = 1.2,
			OutDepthStuds = 3,
			-- The stolen pet rides big enough to name at a glance: at 0.45 it hid behind the tail (loop pass 4, Raccoon Raid 6).
			PetScale = 0.95,
			-- A warm outline names the stolen pet as the prize: gray on a pale sky it read as part of the tail (loop pass 4, Raccoon Raid 5).
			PetGlow = { Color = "#FFC94D", FillTransparency = 0.8 },
			-- Where the sack rides, as shares of the raccoon's height and of its length from nose to tail.
			-- Over the middle of the back the sack showed past the head as a tan disc, like an ear (loop pass 1): low on the rump, at the very back.
			SackHeightShare = 0.45,
			SackBackShare = 0.95,
			-- Larger with a Heavy edge: at 44 with a thin edge the disc sank into a blue sky (loop pass 4, Raccoon Raid 5).
			Mark = { Px = 60, GlyphPx = 34, LiftStuds = 5.5, MaxDistanceStuds = 220, Stroke = "Heavy" },
			FlopSeconds = 0.25,
			WiggleDeg = 12,
			WiggleHz = 3,
		},
		Grid = {
			Line = "#F2EDE4",
			LineStuds = 0.45,
			Lift = 0.06,
			SlotShare = { 0.75, 0.8 },
			KeepAfterGoSeconds = 4,
			-- Theme roles, so the pads match the Grand Prix pill.
			-- The player's own slot in the event's violet and open slots faded: nothing marked whose slot was whose, and Mint sank into the grass (loop pass 4, Grand Prix 6).
			Pad = { Fill = "Sun", Mine = "Violet", Number = "Ink", Transparency = 0.2, OpenTransparency = 0.45, Font = "Display", PixelsPerStud = 20, NumberPx = 150 },
			-- Flags and bunting stand this far outside the outer slot edge.
			OutsideStuds = 3,
			-- Poles stay under the course arch's banner.
			Flag = { PoleStuds = { 0.5, 12 }, Pole = "#F2EDE4", Squares = { 5, 3 }, SquareStuds = 1.5, Dark = "#2B2D3A", Light = "#F2EDE4" },
			-- A Theme role for the arch's start lights through sign up; the countdown uses Theme.Race.Lights.
			Lights = { Ready = "Danger" },
			Bunting = { PostStuds = { 0.3, 6.5 }, Post = "#F2EDE4", LineStuds = 0.12, Pennants = 4, PennantStuds = { 0.08, 1.6, 1.3 }, Colors = { "#FFD23F", "#FF6B5B", "#5BB8FF", "#4FD67B" } },
		},
		Marker = {
			BeaconHeightStuds = 260,
			BeaconWidthStuds = 3,
			BeaconTransparency = 0.45,
			-- A light that thins and fades to nothing up high: the even opaque column read as a UI strip across the sky (loop pass 4, Rampage).
			BeaconTipShare = 0.35,
			HideWithinStuds = 60,
		},
		Shake = { Amplitude = 0.35, Hz = 9, Seconds = 0.35, RangeStuds = 90 },
	},
}
