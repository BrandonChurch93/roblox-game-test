--!nonstrict
-- Role outfits: a hat and a vest, sash or jacket built from parts and welded over the player's own avatar.
-- Nonstrict on purpose: rows differ in shape, so strict inference would flag valid data.
-- A piece: Shape (Ball, Block, Cylinder), On (the attachment it hangs from), At and Size in studs for the reference
-- body below, Turn in degrees, Color ("Role" for the role's tag color, else a Theme color).
return {
	Folder = "RoleOutfit",
	-- How long a new character may take to grow the head and torso the outfit hangs on.
	PartWaitSeconds = 5,
	-- Pieces scale with the part they hang on, against these sizes of a standard R15 body.
	RefHeadStuds = 1.2,
	RefTorsoStuds = 2,
	-- Crowns reach about half a stud above the hat point and run deep front to back, so they sit over common hair.
	Hats = {
		cap = {
			{ Shape = "Ball", On = "HatAttachment", At = { 0, 0.04, 0.06 }, Size = { 1.5, 0.96, 1.76 }, Color = "Role" },
			{ Shape = "Ball", On = "HatAttachment", At = { 0, -0.16, -0.78 }, Size = { 1.2, 0.12, 0.9 }, Color = "Role" },
			{ Shape = "Ball", On = "HatAttachment", At = { 0, 0.5, 0.06 }, Size = { 0.22, 0.14, 0.22 }, Color = "Paper" },
		},
		patrol_cap = {
			{ Shape = "Cylinder", On = "HatAttachment", At = { 0, 0.02, 0.04 }, Size = { 0.46, 1.6, 1.6 }, Turn = { 0, 0, 90 }, Color = "Role" },
			{ Shape = "Ball", On = "HatAttachment", At = { 0, 0.3, 0.04 }, Size = { 1.86, 0.4, 1.96 }, Color = "Role" },
			{ Shape = "Ball", On = "HatAttachment", At = { 0, -0.18, -0.74 }, Size = { 1.1, 0.1, 0.8 }, Color = "InkSoft" },
			{ Shape = "Block", On = "HatAttachment", At = { 0, 0.06, -0.82 }, Size = { 0.32, 0.32, 0.06 }, Turn = { 0, 0, 45 }, Color = "Sun" },
		},
		helmet = {
			{ Shape = "Ball", On = "HatAttachment", At = { 0, 0.0, 0.04 }, Size = { 1.62, 1.12, 1.84 }, Color = "Role" },
			{ Shape = "Ball", On = "HatAttachment", At = { 0, 0.03, 0.04 }, Size = { 0.3, 1.12, 1.86 }, Color = "Paper" },
			{ Shape = "Ball", On = "HatAttachment", At = { 0, -0.2, -0.76 }, Size = { 1.2, 0.32, 0.34 }, Color = "InkSoft" },
		},
		fire_helmet = {
			{ Shape = "Ball", On = "HatAttachment", At = { 0, 0.02, 0.06 }, Size = { 1.58, 1.04, 1.82 }, Color = "Role" },
			{ Shape = "Ball", On = "HatAttachment", At = { 0, -0.28, 0.3 }, Size = { 2.0, 0.1, 2.3 }, Color = "Role" },
			{ Shape = "Ball", On = "HatAttachment", At = { 0, 0.06, 0.06 }, Size = { 0.22, 1.04, 1.86 }, Color = "Paper" },
			{ Shape = "Block", On = "HatAttachment", At = { 0, 0.02, -0.9 }, Size = { 0.46, 0.5, 0.08 }, Turn = { -12, 0, 0 }, Color = "Sun" },
		},
		beanie = {
			{ Shape = "Ball", On = "HatAttachment", At = { 0, 0.02, 0.06 }, Size = { 1.54, 1.04, 1.8 }, Color = "Role" },
			{ Shape = "Cylinder", On = "HatAttachment", At = { 0, -0.3, 0.06 }, Size = { 0.24, 1.6, 1.6 }, Turn = { 0, 0, 90 }, Color = "InkSoft" },
			{ Shape = "Ball", On = "HatAttachment", At = { 0, 0.56, 0.06 }, Size = { 0.42, 0.42, 0.42 }, Color = "Paper" },
		},
		sun_hat = {
			{ Shape = "Ball", On = "HatAttachment", At = { 0, 0.04, 0.06 }, Size = { 1.5, 0.94, 1.76 }, Color = "Role" },
			{ Shape = "Cylinder", On = "HatAttachment", At = { 0, -0.18, 0.06 }, Size = { 0.07, 2.5, 2.5 }, Turn = { 0, 0, 90 }, Color = "Role" },
			{ Shape = "Cylinder", On = "HatAttachment", At = { 0, -0.08, 0.06 }, Size = { 0.16, 1.56, 1.56 }, Turn = { 0, 0, 90 }, Color = "Paper" },
		},
	},
	Bodies = {
		vest = {
			{ Shape = "Block", On = "BodyFrontAttachment", At = { 0, -0.05, -0.04 }, Size = { 1.86, 1.5, 0.12 }, Color = "Role" },
			{ Shape = "Block", On = "BodyBackAttachment", At = { 0, -0.05, 0.04 }, Size = { 1.86, 1.5, 0.12 }, Color = "Role" },
			{ Shape = "Block", On = "BodyFrontAttachment", At = { 0, -0.36, -0.06 }, Size = { 1.88, 0.22, 0.13 }, Color = "Band" },
			{ Shape = "Block", On = "BodyBackAttachment", At = { 0, -0.36, 0.06 }, Size = { 1.88, 0.22, 0.13 }, Color = "Band" },
		},
		sash = {
			{ Shape = "Block", On = "BodyFrontAttachment", At = { 0, -0.05, -0.05 }, Size = { 0.42, 2.3, 0.12 }, Turn = { 0, 0, 38 }, Color = "Role" },
			{ Shape = "Block", On = "BodyBackAttachment", At = { 0, -0.05, 0.05 }, Size = { 0.42, 2.3, 0.12 }, Turn = { 0, 0, -38 }, Color = "Role" },
			{ Shape = "Ball", On = "BodyFrontAttachment", At = { 0.42, -0.5, -0.1 }, Size = { 0.3, 0.3, 0.14 }, Color = "Band" },
		},
		jacket = {
			{ Shape = "Block", On = "BodyFrontAttachment", At = { 0, -0.05, -0.04 }, Size = { 1.9, 1.56, 0.12 }, Color = "Role" },
			{ Shape = "Block", On = "BodyBackAttachment", At = { 0, -0.05, 0.04 }, Size = { 1.9, 1.56, 0.12 }, Color = "Role" },
			{ Shape = "Block", On = "BodyFrontAttachment", At = { 0, -0.2, -0.06 }, Size = { 1.92, 0.18, 0.13 }, Color = "Sun" },
			{ Shape = "Block", On = "BodyFrontAttachment", At = { 0, -0.48, -0.06 }, Size = { 1.92, 0.18, 0.13 }, Color = "Paper" },
			{ Shape = "Block", On = "BodyBackAttachment", At = { 0, -0.2, 0.06 }, Size = { 1.92, 0.18, 0.13 }, Color = "Sun" },
			{ Shape = "Block", On = "BodyBackAttachment", At = { 0, -0.48, 0.06 }, Size = { 1.92, 0.18, 0.13 }, Color = "Paper" },
			-- The hose tank on the back with the nozzle clipped to it (addendum 01 section 9).
			{ Shape = "Cylinder", On = "BodyBackAttachment", At = { 0, 0, 0.42 }, Size = { 1.2, 0.62, 0.62 }, Turn = { 0, 0, 90 }, Color = "Paper" },
			{ Shape = "Ball", On = "BodyBackAttachment", At = { 0, 0.6, 0.42 }, Size = { 0.62, 0.3, 0.62 }, Color = "Paper" },
			{ Shape = "Cylinder", On = "BodyBackAttachment", At = { 0.36, 0.1, 0.42 }, Size = { 0.7, 0.14, 0.14 }, Turn = { 0, 0, 90 }, Color = "InkSoft", Name = "Nozzle" },
		},
	},
	ById = {
		citizen = {},
		courier = { Hat = "cap", Body = "vest", Band = "Paper" },
		cabbie = { Hat = "cap", Body = "sash", Band = "Ink" },
		rescuer = { Hat = "sun_hat", Body = "vest", Band = "Paper" },
		racer = { Hat = "helmet", Body = "sash", Band = "Paper" },
		patrol = { Hat = "patrol_cap", Body = "vest", Band = "Sun" },
		rascal = { Hat = "beanie", Body = "sash", Band = "Paper" },
		firefighter = { Hat = "fire_helmet", Body = "jacket", Band = "Sun" },
	},
}
