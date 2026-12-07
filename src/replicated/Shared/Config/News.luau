--!nonstrict
-- Constants for News. Each value lives here once; read it from this module, never retype it.
-- Nonstrict on purpose: rows differ in shape, so strict inference would flag valid data.
return {
	Entries = {
		{
			Version = "v1",
			Title = "Grand Opening",
			Lines = {
				"The city is open. Grab eggs, hatch pets and build your home.",
				"Nine districts to reach, each with its own eggs and guardian.",
				"Cars, races, jobs and roles across the bay.",
				"Show off your best pets. Keep an eye on them.",
				"Answer calls as Bay Patrol, a Firefighter or a Rescuer.",
			},
		},
	},
}
