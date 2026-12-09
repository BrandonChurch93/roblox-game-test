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
		-- Neon draws brighter than its color: in the room light's white the shades and bulbs blew out (round 4).
		FixtureGlow = "#F2C27E",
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
		-- The top of a tall pane catches the sky: in shade a whole pane of tower glass read as a flat navy panel.
		GlassSky = "#C4E8F5",
		IncubatorLamp = "#FFE2A0",
		GateBeam = "#1FB5AC",
	},
	-- One cream room at every tier read as the bungalow lounge made wider, and its near white walls blew out under the pendants (G8.3 tiers round 2):
	-- each band of tiers has its own walls, ceiling and floor. A band replaces these `Shared` keys from its tier up.
	Interiors = {
		{ FromTier = 1, Colors = { InteriorWall = "#FBEBC8", Ceiling = "#FFF4DE" } },
		{ FromTier = 4, Colors = { InteriorWall = "#DCE8D0", Ceiling = "#F5F1E8", Floor = "#8A5A3C", FloorSeam = "#6E4630" } },
		{ FromTier = 7, Colors = { InteriorWall = "#D6E0EC", Ceiling = "#EEF1F5", Floor = "#E2DACB", FloorSeam = "#BFB4A0" }, FloorMaterial = "Marble" },
		-- At #525B6E the marble read near black around the bright rug (round 4).
		{ FromTier = 9, Colors = { InteriorWall = "#E8D6BC", Ceiling = "#F3E8D6", Floor = "#8A93A6", FloorSeam = "#D9A441" }, FloorMaterial = "Marble" },
	},
	-- Index trophy cups by page: glass until a pet of the page is found, silver while the page fills, gold when it is complete.
	-- On the dark trim boards of tiers 5, 9 and 10 the glass cups vanished (round 4): one mid blue board, a frosted empty cup, a cooler silver.
	Trophy = {
		Board = "#4F7FA6",
		Empty = { Color = "#CFE6F0", Material = "Glass", Transparency = 0.2 },
		Started = { Color = "#DDE3EC", Material = "Metal", Transparency = 0 },
		Complete = { Color = "#E8B43A", Material = "Metal", Transparency = 0 },
	},
	-- Furniture colors per decor theme, by the `Theme` role a builder part carries. "Trim" and "Wall" follow the owner's paint.
	Decor = {
		coastal = { Sofa = "Trim", Armchair = "#FF9E8A", Curtain = "#FF9E8A", Rug = "#D9EDE6", Cushion = "#F7B6C8", Shade = "#FFE2A0", Strip = "#FFF1D6" },
		cozy = { Sofa = "#8A5A3C", Armchair = "#D9A441", Curtain = "#C8553D", Rug = "#F2E4CC", Cushion = "#FBE7A1", Shade = "#FFD08A", Strip = "#FFE2B0" },
		modern = { Sofa = "#4A5160", Armchair = "#1FA89F", Curtain = "#D5DAE3", Rug = "#F5F1E8", Cushion = "#D5DAE3", Shade = "#FFF9EF", Strip = "#FFF9EF" },
		tropical = { Sofa = "#2E9E6B", Armchair = "#FF8A5B", Curtain = "#FBE7A1", Rug = "#B4E6B8", Cushion = "#FF9E8A", Shade = "#FFE2A0", Strip = "#FFE2A0" },
		neon = { Sofa = "#3A3FB8", Armchair = "#7B4FD6", Curtain = "#CDB8F0", Rug = "#CDB8F0", Cushion = "#5BE3F0", Shade = "#FF5FD2", Strip = "#5BE3F0" },
		royal = { Sofa = "#7A2A44", Armchair = "#34507A", Curtain = "#7A2A44", Rug = "#F2E4CC", Cushion = "#D9A441", Shade = "#FFE2A0", Strip = "#D9A441" },
	},
	TierDefaults = {
		{ Wall = "butter", Trim = "teal" },
		{ Wall = "aqua", Trim = "driftwood" },
		{ Wall = "coral", Trim = "cream" },
		{ Wall = "seashell", Trim = "teal" },
		{ Wall = "dove", Trim = "charcoal" },
		{ Wall = "dune", Trim = "terracotta" },
		{ Wall = "seashell", Trim = "teal" },
		{ Wall = "seashell", Trim = "navy" },
		{ Wall = "dove", Trim = "navy" },
		{ Wall = "seashell", Trim = "charcoal" },
	},
	-- The Designer Homes styles (`Homes.PremiumStyles`): each sets the paint slots' colors and the house body's materials.
	-- Stands, incubators, pads, the mailbox and the sign keep their plastic.
	Styles = {
		designer_a = {
			Wall = { Hex = "#EFEBE3", Material = "Plaster" },
			Trim = { Hex = "#2F3B4C", Material = "Metal" },
			Roof = { Hex = "#3A4656", Material = "Metal" },
		},
		designer_b = {
			Wall = { Hex = "#5A4436", Material = "WoodPlanks" },
			Trim = { Hex = "#E3BF78", Material = "Metal" },
			Roof = { Hex = "#2E323D", Material = "Slate" },
		},
		designer_c = {
			Wall = { Hex = "#F28C7B", Material = "Plaster" },
			Trim = { Hex = "#E2B654", Material = "Metal" },
			Roof = { Hex = "#2E7C7A", Material = "Slate" },
		},
	},
	StyleKeep = { "Stand", "Incubator", "Pad", "Mailbox", "HomeSign" },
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
