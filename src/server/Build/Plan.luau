--!nonstrict
-- What the build has reached. The terrain cut, BuildRoads and BuildAll read the same lists, so a road
-- is added here once when its phase builds it. Each road names the zone folder its models live in.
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
	},
}
