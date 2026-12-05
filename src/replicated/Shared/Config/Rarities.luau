--!nonstrict
-- Constants for Rarities. Each value lives here once; read it from this module, never retype it.
-- Nonstrict on purpose: rows differ in shape, so strict inference would flag valid data.
return {
	Order = { "Common", "Uncommon", "Rare", "Epic", "Legendary", "Mythic", "Secret" },
	ById = {
		Common = { Order = 1, IncomeMult = 1, Color = "#AEB8C4", TextOn = "Ink", NameOnDark = "#AEB8C4" },
		Uncommon = { Order = 2, IncomeMult = 2, Color = "#4FD67B", TextOn = "Ink", NameOnDark = "#4FD67B" },
		Rare = { Order = 3, IncomeMult = 4, Color = "#3FA0FF", TextOn = "Ink", NameOnDark = "#3FA0FF" },
		Epic = { Order = 4, IncomeMult = 10, Color = "#A866FF", TextOn = "Ink", NameOnDark = "#A866FF" },
		Legendary = { Order = 5, IncomeMult = 30, Color = "#FFAE1A", TextOn = "Ink", NameOnDark = "#FFAE1A" },
		Mythic = { Order = 6, IncomeMult = 100, Color = "#FF4470", TextOn = "Ink", NameOnDark = "#FF4470" },
		Secret = { Order = 7, IncomeMult = 400, Color = "#20232E", TextOn = "TextOnDark", NameOnDark = "#FFF9EF" },
	},
}
