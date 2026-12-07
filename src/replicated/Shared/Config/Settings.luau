--!nonstrict
-- Constants for Settings. Each value lives here once; read it from this module, never retype it.
-- Nonstrict on purpose: rows differ in shape, so strict inference would flag valid data.
return {
	Defaults = {
		Master = 1,
		Music = 1,
		Effects = 1,
		ReduceMotion = false,
		CameraShake = true,
		AutoIncubate = true,
		AutoHatch = true,
		TradeRequests = "everyone",
		SnatchAlerts = true,
		ShowFollowers = true,
		LeftHanded = false,
		TutorialGuide = true,
	},
	TradeRequestModes = { "everyone", "friends", "off" },
	VolumeMin = 0,
	VolumeMax = 1,
	VolumeStep = 0.05,
}
