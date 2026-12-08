--!nonstrict
-- What the build has reached. The terrain cut, BuildRoads, the tests and the client's traffic read the same lists,
-- so a road is added here once when its phase builds it. Each road names the zone folder its models live in.
return {
	Roads = {
		{ Id = "sunset_loop", Zone = "loop" },
		{ Id = "loop_ave_n", Zone = "loop" },
		{ Id = "loop_ave_e", Zone = "loop" },
		{ Id = "loop_ave_s", Zone = "loop" },
		{ Id = "loop_ave_w", Zone = "loop" },
		{ Id = "north_blvd", Zone = "loop" },
		{ Id = "ocean_drive", Zone = "loop" },
		{ Id = "west_ave", Zone = "loop" },
		{ Id = "east_ave", Zone = "loop" },
		{ Id = "market_st", Zone = "downtown" },
		{ Id = "civic_st", Zone = "downtown" },
		{ Id = "shoreline_dr", Zone = "downtown" },
		{ Id = "second_ave", Zone = "downtown" },
		{ Id = "main_st", Zone = "downtown" },
		{ Id = "fourth_ave", Zone = "downtown" },
		{ Id = "hill_rd", Zone = "downtown" },
		{ Id = "dock_rd", Zone = "harbor" },
		{ Id = "pier_rd", Zone = "harbor" },
		{ Id = "quay_rd", Zone = "harbor" },
		{ Id = "marina_rd", Zone = "westside" },
		{ Id = "market_row", Zone = "westside" },
		{ Id = "coast_rd", Zone = "westside" },
		{ Id = "pier", Zone = "boardwalk" },
	},
	-- Roads built only in part: how many of their points are built. Phase 7 builds the flat piece of Redwood Road up to the Hills gate.
	PointLimits = { hill_rd = 2 },
}
