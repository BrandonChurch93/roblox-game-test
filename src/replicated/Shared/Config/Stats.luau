--!nonstrict
-- Constants for Stats. Each value lives here once; read it from this module, never retype it.
-- Nonstrict on purpose: rows differ in shape, so strict inference would flag valid data.
return {
	List = {
		{
			Id = "eggs_grabbed",
			CountsWhen = "An egg leaves a nest in the player's hands, or the player picks up a crate egg or a Meteor egg",
		},
		{ Id = "eggs_hatched", CountsWhen = "A hatch reveal finishes" },
		{ Id = "night_eggs_hatched", CountsWhen = "A hatch reveal of an egg of kind night finishes" },
		{ Id = "rare_plus_hatched", CountsWhen = "A hatch reveals a pet of rarity Rare or better" },
		{ Id = "legendary_plus_hatched", CountsWhen = "A hatch reveals a pet of rarity Legendary or better" },
		{ Id = "pets_fused", CountsWhen = "A fuse completes" },
		{ Id = "index_new", CountsWhen = "A pet id is added to the player's Index" },
		{ Id = "deliveries", CountsWhen = "A ZipDrop delivery is completed" },
		{ Id = "taxi_fares", CountsWhen = "A BayCab fare is completed" },
		{ Id = "rescues", CountsWhen = "A stray is handed in at Paws Shelter" },
		{ Id = "patrol_loops", CountsWhen = "A full Bay Patrol Beat loop is completed" },
		{ Id = "jobs_done", CountsWhen = "A delivery, a fare, a rescue or a patrol loop is completed" },
		{
			Id = "race_medals",
			CountsWhen = "A time trial or Grand Prix run finishes at Bronze pace or better. Repeat runs count",
		},
		{
			Id = "gold_medals",
			CountsWhen = "A time trial or Grand Prix run finishes at Gold pace. Repeat runs count",
		},
		{
			Id = "sprint_levels",
			CountsWhen = "A Sprint level is gained by training or getaways. Levels from a Sprint Shake do not count",
		},
		{ Id = "getaways", CountsWhen = "The player leaves a habitat carrying at least one egg from it" },
		{ Id = "snatches", CountsWhen = "A snatched pet is scored at the snatcher's own gate" },
		{
			Id = "pets_saved",
			CountsWhen = "The player bonks a carrier or a raccoon that holds a pet, frees a pet from the raccoon stash, or bonks a Sneak on a call. Saving your own pet counts",
		},
		{ Id = "auras_gained", CountsWhen = "One of the player's showcased pets gains an aura" },
		{
			Id = "showcase_minutes",
			CountsWhen = "Each full minute in game with at least one pet on a showcase stand",
		},
		{ Id = "minutes_played", CountsWhen = "Each full minute in game" },
		{
			Id = "friend_minutes",
			CountsWhen = "Each full minute in game with at least one friend in the same server",
		},
		{ Id = "days_played", CountsWhen = "The first join on a new UTC day" },
		{ Id = "studs_driven", CountsWhen = "Distance covered while driving, measured by the server, in studs" },
		{ Id = "districts_visited", CountsWhen = "A district zone is entered for the first time that UTC day" },
		{
			Id = "events_joined",
			CountsWhen = "The player takes part in a city event: opens a crate, picks up a Meteor egg, starts the Grand Prix, bonks a raccoon or bonks the rampaging guardian. Once per event",
		},
		{ Id = "vehicles_bought", CountsWhen = "A car is bought with cash" },
		{ Id = "sneaks_caught", CountsWhen = "The player bonks a Sneak on a call, as Bay Patrol or as a helper" },
		{ Id = "fires_out", CountsWhen = "A fire call ends with every flame out and the player is paid for it" },
		{ Id = "lost_pets_found", CountsWhen = "The player brings a lost pet to its resident's gate on a call" },
		{
			Id = "calls_done",
			CountsWhen = "The player is paid as the role holder of a call: a Sneak caught as Bay Patrol, a fire put out as a Firefighter, a lost pet brought home as a Rescuer. Helper pay does not count",
		},
	},
	Leaderboards = {
		{ Id = "richest", Name = "Richest", Source = "LifetimeCash", PerRoute = false },
		{ Id = "collectors", Name = "Collectors", Source = "IndexCount", PerRoute = false },
		{ Id = "good_neighbors", Name = "Good Neighbors", Source = "Stat:pets_saved", PerRoute = false },
		{ Id = "rascals", Name = "Rascals", Source = "Stat:snatches", PerRoute = false },
		{ Id = "racers", Name = "Racers", Source = "RaceBestTime", PerRoute = true },
	},
}
