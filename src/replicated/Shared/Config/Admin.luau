--!nonstrict
-- The admin panel (10-LIVE-OPS.md section 4). Groups are the panel's tabs in order; each action runs the server command panel_<Id> for the admin who pressed it.
-- An action sends: Id, picked from its List; Finish and Size, picked when Pet is set; Amount, one of its Amounts; Flag, its toggle.
-- Lists are built on the client from Config (see Lists), except bots, which only the server knows (panel_lists).
-- Client actions run on the admin's own screen and send nothing. StudioOnly actions are refused outside Studio. Danger actions ask first.
-- Listing shots join the panel in Phase 18, when marketing/SHOTS.md names them.
return {
	Groups = {
		{
			Id = "time",
			Glyph = "clock",
			Actions = {
				{ Id = "set_clock", Amounts = { 6, 9, 12, 15, 18, 21, 0, 3 } },
				{ Id = "pause_clock", Flag = true },
				{ Id = "skip_clock", List = "clock_marks" },
			},
		},
		{
			Id = "weather",
			Glyph = "rain",
			Actions = {
				{ Id = "start_weather", List = "weathers" },
				{ Id = "clear_weather" },
			},
		},
		{
			Id = "events",
			Glyph = "flag",
			Actions = {
				{ Id = "start_event", List = "events" },
				{ Id = "end_event" },
			},
		},
		{
			Id = "eggs",
			Glyph = "egg",
			Actions = {
				{ Id = "golden_nest", List = "districts" },
				{ Id = "drop_crate" },
				{ Id = "drop_meteor" },
			},
		},
		{
			Id = "boosts",
			Glyph = "bolt",
			Actions = {
				{ Id = "server_boost", List = "server_boosts", Amounts = { 5, 15, 30, 60 } },
			},
		},
		{
			Id = "players",
			Glyph = "people",
			Actions = {
				{ Id = "give_cash", Amounts = { 1000, 100000, 10000000, 1000000000 } },
				{ Id = "give_gems", Amounts = { 100, 1000, 10000 } },
				{ Id = "give_tokens", List = "token_kinds", Amounts = { 10, 60, 200 } },
				{ Id = "give_egg", List = "eggs", Amounts = { 1, 5 } },
				{ Id = "give_pet", List = "pets", Pet = true },
				{ Id = "give_car", List = "cars" },
				{ Id = "give_sprint", Amounts = { 1, 5, 25 } },
				{ Id = "set_rank", List = "ranks" },
				{ Id = "set_reach", List = "districts" },
				{ Id = "set_home", List = "home_tiers" },
				{ Id = "unlock_district", List = "districts" },
				{ Id = "reset_tutorial" },
				{ Id = "wipe_data", StudioOnly = true, Danger = true },
			},
		},
		{
			Id = "city",
			Glyph = "bell",
			Actions = {
				{ Id = "announce", List = "announcements" },
				{ Id = "fireworks" },
				{ Id = "summon_residents" },
				{ Id = "force_raccoon" },
				{ Id = "start_call", List = "call_kinds" },
				{ Id = "end_calls" },
			},
		},
		{
			Id = "debug",
			Glyph = "wrench",
			Actions = {
				{ Id = "economy_overlay", Client = true, Flag = true },
				{ Id = "show_zones", Client = true, Flag = true },
				{ Id = "streaming_stats", Client = true, Flag = true },
				{ Id = "run_tests" },
				{ Id = "run_bot", List = "bots" },
			},
		},
	},

	ClockMarks = { "dawn", "dusk" },
	TokenKinds = { "boss", "festival" },
	Announcements = { "fresh_eggs", "golden_hunt", "event_soon", "thanks", "restart_soon" },
	-- Panel events start after a short warning, so the warning chip and the markers are seen.
	EventWarningSeconds = 10,
	ResidentSummonSeconds = 30,
	-- Fireworks burst this high over the admin who sets them off.
	FireworksLiftStuds = 40,
	-- The debug overlays refresh this often.
	OverlayRefreshSeconds = 0.5,
	-- A Danger action runs only after a hold this long.
	DangerHoldSeconds = 2,
}
