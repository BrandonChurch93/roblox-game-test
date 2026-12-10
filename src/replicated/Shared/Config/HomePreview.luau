--!nonstrict
-- Constants for the street previews of each home tier on the Home screen. Each value lives here once.
return {
	-- Under ReplicatedStorage.Assets: the full homes stay on the server, so the client gets the outside only.
	Folder = "HomePreviews",
	-- Children of a home template left out of its preview: the inside of the house and the yard's game pieces, which a street view never shows.
	Skip = {
		"Root",
		"Floor",
		"FloorSeam",
		"Ceiling",
		"CeilingBeam",
		"CeilingLight",
		"LightCord",
		"Lining",
		"Wainscot",
		"Rail",
		"Shelf",
		"Pad",
		"Cushion",
		"Pot",
		"Leaves",
		"Bookshelf",
		"Books",
		"Bench",
		"BenchCushion",
		"HomeSign",
		"Stand",
		"Incubator",
		-- The yard's far edge: the camera fits all it holds, and the mailbox and beds out front left the house small.
		"Mailbox",
		"Bush",
	},
	SkipPrefixes = { "Rug", "Curtain", "Sofa", "Art", "Table", "Chair", "Lamp", "Trophy", "Bed" },
}
