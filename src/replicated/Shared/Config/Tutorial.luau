--!nonstrict
-- Constants for the onboarding guide (`03-GAME-DESIGN.md` section 23). Each value lives here once; read it from this module.
-- Step ids are logged as funnel step names and never change.
-- Event: what finishes a step; a step with only a Fact finishes when its fact turns true.
-- Fact: a state that already counts as done when the step comes up.
-- Count: a Balance key for how many events the step needs. Target: where the world marker points.
-- District: the district whose nests a Nest target means (the tutorial district when absent).
-- CarryTarget: the marker while eggs are carried or in the trunk. Fallback: the step shown instead while nothing is
-- carried, so a bonk that sends the egg back never leaves "Run home" on screen with empty hands.
-- Skip: a Balance key of seconds after which the step finishes by itself, so the guide never waits on a big price.
return {
	Steps = {
		{ Id = "grab_egg", Event = "grab", Target = "Nest" },
		{ Id = "run_home", Event = "deliver", Target = "Gate", Fallback = 1 },
		{ Id = "hatch", Event = "hatch", Fact = "Hatched", Target = "Incubator" },
		{ Id = "more_eggs", Event = "deliver", Count = "TutorialExtraEggs", Target = "Nest", CarryTarget = "Gate" },
		{ Id = "first_car", Event = "seat", Fact = "Driving", Target = "Car" },
		{ Id = "sprint", Fact = "SprintReady", Target = "Gym" },
		{ Id = "tide_egg", Event = "deliver:boardwalk", Target = "Nest", District = "boardwalk", CarryTarget = "Gate" },
		{ Id = "home_upgrade", Fact = "HomeUpgraded", Skip = "TutorialHomeStepSkipSeconds", Target = "HomeSign" },
	},
	SkipEvent = "skip",
	GymLandmark = "gym",
	HomeUpgradedTier = 2,
	District = "green",
	ChecklistSize = 3,
	Marker = {
		Fill = "Sun",
		-- An Ink outline on the arrow: a plain Sun arrow by the pond read as a yellow plant (G6.1 five minutes round 3).
		Outline = "Ink",
		ArrowLiftStuds = 7,
		ArrowBobStuds = 0.8,
		ArrowBobHz = 0.7,
		HeadStuds = { 5.4, 3.8 },
		ShaftStuds = { 1.9, 3.4 },
		RingStuds = { 7, 0.2 },
		RingTransparency = 0.45,
		DotSpacingStuds = 5,
		DotCount = 14,
		-- Paper dots vanished on the pale paths and the sandy lawn (G6.1 five minutes round 2); Sun reads on both.
		DotColor = "Sun",
		DotStuds = { 1.7, 0.2 },
		DotTransparency = 0.1,
		DotFadeShare = 0.45,
		DotMarchStudsPerSecond = 5,
		DotLiftStuds = 0.12,
		PathHideStuds = 16,
		ProbeUpStuds = 40,
		TargetProbeUpStuds = 4,
		ProbeDownStuds = 80,
		RefreshSeconds = 0.2,
		-- The dots follow a walkable route: a straight line ran into the plot hedge and the pond rim.
		RouteRefreshStuds = 6,
		RouteAgentRadius = 2,
		RouteAgentHeight = 5,
		-- A goal inside a nest or a car finds no path, so the route tries points short of it.
		RouteGoalBackStuds = { 0, 4, 8 },
		-- Inside the prompt's range the prompt and the outline lead; the arrow filled the top of the screen.
		ArrowHideStuds = 10,
	},
}
