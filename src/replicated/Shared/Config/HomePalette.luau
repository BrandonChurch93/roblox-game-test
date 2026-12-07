--!nonstrict
-- Constants for HomePalette. Each value lives here once; read it from this module, never retype it.
-- Nonstrict on purpose: rows differ in shape, so strict inference would flag valid data.
return {
	Walls = {
		{ Id = "seashell", Name = "Seashell", Hex = "#F5F1E8" },
		{ Id = "butter", Name = "Butter", Hex = "#FBE7A1" },
		{ Id = "peach", Name = "Peach", Hex = "#FFC9A3" },
		{ Id = "coral", Name = "Coral", Hex = "#FF9E8A" },
		{ Id = "rose", Name = "Rose", Hex = "#F7B6C8" },
		{ Id = "lilac", Name = "Lilac", Hex = "#CDB8F0" },
		-- At #A9D8F5 a sky home washed to white under the night ambient and faded into the day sky.
		{ Id = "sky", Name = "Sky", Hex = "#8CC4EC" },
		{ Id = "aqua", Name = "Aqua", Hex = "#9EE3DC" },
		{ Id = "mint", Name = "Mint", Hex = "#B4E6B8" },
		{ Id = "sage", Name = "Sage", Hex = "#BBD1A6" },
		{ Id = "dune", Name = "Dune", Hex = "#EAD7B0" },
		{ Id = "dove", Name = "Dove", Hex = "#D5DAE3" },
	},
	Trims = {
		{ Id = "cream", Name = "Cream", Hex = "#FFF9EF", Roof = "#5B6577" },
		{ Id = "driftwood", Name = "Driftwood", Hex = "#B98557", Roof = "#8A5A3C" },
		{ Id = "navy", Name = "Navy", Hex = "#34507A", Roof = "#2F4A6B" },
		{ Id = "teal", Name = "Teal", Hex = "#1FA89F", Roof = "#12857E" },
		{ Id = "charcoal", Name = "Charcoal", Hex = "#4A5160", Roof = "#3D4452" },
		{ Id = "terracotta", Name = "Terracotta", Hex = "#C8553D", Roof = "#B4492F" },
	},
	Shared = {
		Foundation = "#C9CCD3",
		Porch = "#B98557",
		Door = "#FF8A5B",
		DoorPanel = "#E06A3E",
		GarageDoor = "#F5F1E8",
		-- A dune floor under butter and dune walls washed the room into one tone.
		Floor = "#B08056",
		FloorSeam = "#966A45",
		Curtain = "#FF9E8A",
		Armchair = "#FF9E8A",
		-- A cool rug against the oak floor and warm walls: in the wall paint it sank into the butter wainscot.
		Rug = "#D9EDE6",
		Mailbox = "#F5F1E8",
		ArtSun = "#FF8A5B",
		ArtSea = "#1FA89F",
		-- In butter the board sank into the cream wall.
		Surfboard = "#FF8A5B",
		SurfStripe = "#FFF9EF",
		Porthole = "#2A9FB2",
		Brass = "#D9A441",
		StandRing = "#FF8A5B",
		-- The lamp yellow cast the ceiling tan: rooms take a softer warm white.
		RoomLight = "#FFF1D6",
		Ceiling = "#FFF9EF",
		InteriorWall = "#FFF9EF",
		PetPad = "#F7B6C8",
		-- Near white, the stand top blew out under its own light at night.
		Plinth = "#F2E4CC",
		-- A cyan rim read cold against the warm lamps: the band under the top glows amber.
		StandGlow = "#D9822B",
		StandSpot = "#FFE2B0",
		-- Pale cream aqua glass vanished against the butter wall.
		IncubatorGlass = "#8FD8D2",
		IncubatorLamp = "#FFE2A0",
		GateBeam = "#1FB5AC",
	},
	TierDefaults = {
		{ Wall = "butter", Trim = "teal" },
		{ Wall = "aqua", Trim = "driftwood" },
		{ Wall = "peach", Trim = "navy" },
		{ Wall = "seashell", Trim = "teal" },
		{ Wall = "dove", Trim = "charcoal" },
		{ Wall = "seashell", Trim = "driftwood" },
		{ Wall = "dune", Trim = "terracotta" },
		{ Wall = "seashell", Trim = "navy" },
		{ Wall = "dove", Trim = "teal" },
		{ Wall = "seashell", Trim = "charcoal" },
	},
	Residents = {
		Nia = { Wall = "mint", Trim = "cream" },
		Otis = { Wall = "sky", Trim = "navy" },
		Pilar = { Wall = "coral", Trim = "cream" },
		Jun = { Wall = "lilac", Trim = "charcoal" },
		Mabel = { Wall = "rose", Trim = "driftwood" },
		Dev = { Wall = "sage", Trim = "terracotta" },
		Sol = { Wall = "butter", Trim = "teal" },
		Greta = { Wall = "dune", Trim = "navy" },
		Amari = { Wall = "aqua", Trim = "cream" },
		Hugo = { Wall = "peach", Trim = "charcoal" },
		Yuki = { Wall = "dove", Trim = "terracotta" },
		Bea = { Wall = "seashell", Trim = "teal" },
	},
}
