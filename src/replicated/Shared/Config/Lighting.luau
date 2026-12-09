--!nonstrict
-- Constants for Lighting. Each value lives here once; read it from this module, never retype it.
-- Nonstrict on purpose: rows differ in shape, so strict inference would flag valid data.
return {
	Style = "Realistic",
	PrioritizeQuality = true,
	GlobalShadows = true,
	ShadowSoftness = 0.15,
	EnvironmentDiffuseScale = 0.35,
	EnvironmentSpecularScale = 1,
	GeographicLatitude = 28,
	ExposureCompensation = 0,
	-- Ambient lights only what the sky cannot reach, so it sets every interior; a blue one turns warm pets brown on their shaded side.
	Ambient = "#756E76",
	EditLook = "Golden",
	Looks = {
		Morning = {
			ClockTime = 8,
			Brightness = 3.1,
			OutdoorAmbient = "#6C7898",
			ColorShiftTop = "#FFE6C8",
			AtmosphereColor = "#CFE6FF",
			AtmosphereDecay = "#FFE7C4",
			Density = 0.24,
			Haze = 0.7,
			Glare = 0.2,
			BloomIntensity = 0.25,
			BloomSize = 24,
			BloomThreshold = 1.6,
			Contrast = 0.1,
			Saturation = 0.1,
			Tint = "#FFF2E2",
		},
		Golden = {
			ClockTime = 17,
			Brightness = 3.4,
			OutdoorAmbient = "#5C5E86",
			ColorShiftTop = "#FFD098",
			AtmosphereColor = "#F7D2B0",
			-- Pinker decay and tint turned the asphalt and the horizon mauve in the golden hour.
			AtmosphereDecay = "#E8B47E",
			-- The cream golden air is strong: at 0.27 density and haze 1 it washed the skyline and the hills flat seen from height.
			Density = 0.2,
			Haze = 0.55,
			Glare = 0.8,
			BloomIntensity = 0.25,
			BloomSize = 24,
			BloomThreshold = 1.6,
			Contrast = 0.1,
			Saturation = 0.18,
			Tint = "#FFEACB",
		},
		Dusk = {
			ClockTime = 18.6,
			Brightness = 1.9,
			OutdoorAmbient = "#7C7FB8",
			ColorShiftTop = "#FF9E8A",
			AtmosphereColor = "#C48FB0",
			AtmosphereDecay = "#5A3F7A",
			Density = 0.34,
			Haze = 1.4,
			Glare = 0.3,
			BloomIntensity = 0.35,
			BloomSize = 26,
			BloomThreshold = 1.35,
			Contrast = 0.08,
			Saturation = 0.14,
			Tint = "#EEEDF4",
		},
		Night = {
			ClockTime = 0,
			Brightness = 1.05,
			OutdoorAmbient = "#8794C8",
			ColorShiftTop = "#AFC4FF",
			AtmosphereColor = "#4A5C9A",
			AtmosphereDecay = "#25306A",
			Density = 0.26,
			Haze = 2.1,
			Glare = 0,
			BloomIntensity = 0.45,
			BloomSize = 28,
			BloomThreshold = 1.4,
			Contrast = 0.08,
			Saturation = -0.22,
			Tint = "#DCE2F8",
		},
	},
	Frames = {
		{ Clock = 0, Look = "Night" },
		{ Clock = 5, Look = "Night" },
		{ Clock = 8, Look = "Morning" },
		{ Clock = 17, Look = "Golden" },
		{ Clock = 18.6, Look = "Dusk" },
		{ Clock = 20.5, Look = "Night" },
	},
	SunRays = { Intensity = 0.06, Spread = 0.6 },
	Sky = { SunAngularSize = 14, MoonAngularSize = 9, StarCount = 2200, DayStarCount = 0 },
	Clouds = { Cover = 0.55, Density = 0.6, Color = "#FFF9EF" },
	Water = { Color = "#2A9FB2", Transparency = 0.55, Reflectance = 0.25, WaveSize = 0.12, WaveSpeed = 8 },
	-- The night grade cools and desaturates everything: a red orange pool lands pink brown on the road, a yellow amber lands warm.
	Lamp = {
		Range = 34,
		Brightness = 1.1,
		Color = "#FFBE78",
		Spot = { Range = 40, Brightness = 2.8, AngleDeg = 120, Color = "#FFA82E" },
		-- A light with the Priority attribute ranks as if this share of its distance away: a stand lights a showcased pet, which outranks a path or porch.
		PriorityShare = 0.5,
		Pool = {
			Color = "#FFB85C",
			-- Nine even steps: six rings with steps up to 0.05 read as hard contour bands on the road at night (G7.4 round 4).
			Rings = { { 34, 0.974 }, { 30, 0.974 }, { 26, 0.974 }, { 22, 0.974 }, { 18, 0.974 }, { 14.5, 0.974 }, { 11, 0.974 }, { 8, 0.974 }, { 5, 0.974 } },
			LiftStuds = 0.06,
			StepStuds = 0.02,
			ThicknessStuds = 0.05,
			ProbeStuds = 40,
		},
	},
	LitWindowShare = { Min = 0.75, Max = 0.9 },
	NightSwitchStaggerSeconds = 1.5,
	LampRefreshSeconds = 0.5,
	-- At 0.15 a near window bloomed to a flat white block and hid its frame.
	LitWindowTransparency = 0.3,
	-- Ground floor shop glass: at 0.3 it read as a solid glowing slab and hid the shop inside (Phase 7, W06 at night).
	StorefrontLitTransparency = 0.75,
	-- A Tint here takes the place of the look's tint. At #EBDCFF white pavement and the sky read lilac at noon; multiplied over the warm noon tint, no violet could show at all.
	-- A grade's Day table applies only by day, faded in and out over RampHours at each end of the window.
	-- Neon must read darker than the city even at noon (04-WORLD mood line), and its night look already passes, so the darkening is by day only.
	ZoneDayWindow = { From = 7, To = 19.5, RampHours = 1.5 },
	ZoneGrades = {
		neon = {
			Saturation = 0.08,
			Tint = "#F2E9FF",
			-- At Brightness -1 with a #D9D0F2 tint the noon sky still read as the city's bright blue (G12.4 round 5): the air and the horizon carry the violet too.
			Day = { Brightness = -1.4, OutdoorAmbient = "#4C4A78", BloomThreshold = -0.35, Tint = "#CCC1EC", AtmosphereColor = "#9C90D0", AtmosphereDecay = "#6E5FA8", Density = 0.08, Haze = 0.6 },
		},
		ember = { Tint = "#FFE6D2" },
		cloud = { Brightness = 0.3, BloomIntensity = 0.15 },
	},
	ZoneBlendSeconds = 1,
	-- A sign's SurfaceGui brightness at night: at 1 the unlit text read as a dark panel on the terminal and hangars (G12.4 round 2).
	SignNightBrightness = 2.2,
	UpdateHz = 10,
	-- The lighthouse beams: one turn every PeriodSeconds, faded in at night and out by day.
	Beacon = { PeriodSeconds = 12, NightTransparency = 0.72, FadeSeconds = 2.5 },
}
