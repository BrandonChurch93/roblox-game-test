--!strict
export type PaidMark = "none" | "luck" | "egg"

export type PetSlot = { Kind: "interior" | "showcase", Index: number }

export type PetRecord = {
	Id: string,
	Finish: string,
	Size: string,
	Auras: { string },
	Favorite: boolean,
	Bonded: boolean,
	Paid: PaidMark,
	Origin: string,
	HatchedAt: number,
	Slot: PetSlot?,
}

export type EggCount = { Free: number, Paid: number }

export type IncubatorEntry = { EggId: string, Paid: boolean, StartedAt: number, Duration: number }

export type VehicleLook = {
	Paint: string,
	Finish: string,
	Rims: string,
	Underglow: string,
	Horn: string,
	Trail: string,
}

export type QuestEntry = { Id: string, Tier: number, Progress: number, Claimed: boolean }

export type SeasonEntry = {
	Xp: number,
	BoughtTiers: number,
	Premium: boolean,
	ClaimedFree: { [string]: boolean },
	ClaimedPremium: { [string]: boolean },
	Tokens: number,
	XpDayKey: string,
	XpToday: number,
}

export type Settings = {
	Master: number,
	Music: number,
	Effects: number,
	ReduceMotion: boolean,
	CameraShake: boolean,
	AutoIncubate: boolean,
	AutoHatch: boolean,
	TradeRequests: string,
	SnatchAlerts: boolean,
	ShowFollowers: boolean,
	LeftHanded: boolean,
	TutorialGuide: boolean,
}

export type PlayerData = {
	SchemaVersion: number,
	CreatedAt: number,
	LastSeenAt: number,
	Cash: number,
	Gems: number,
	LifetimeCash: number,
	Rank: number,
	Reach: number,
	UnlockedDistricts: { [string]: boolean },
	Home: {
		Tier: number,
		Style: string,
		Wall: string,
		Trim: string,
		Decor: string,
		OwnedDecor: { [string]: boolean },
		ExtraStands: number,
	},
	Sprint: { Level: number, Xp: number, Treadmill: number },
	Upgrades: { [string]: number },
	Pets: { [string]: PetRecord },
	PetStorageExtra: number,
	Followers: { string },
	Eggs: { [string]: EggCount },
	Incubators: { IncubatorEntry | boolean },
	Trunk: { [string]: number },
	Vehicles: { Active: string, Owned: { [string]: VehicleLook } },
	Cosmetics: {
		PaintFinishes: { [string]: boolean },
		Rims: { [string]: boolean },
		Underglow: { [string]: boolean },
		Horns: { [string]: boolean },
		Trails: { [string]: boolean },
		Titles: { [string]: boolean },
		ActiveTitle: string,
	},
	Role: string,
	RoleStats: { [string]: number },
	RoleMasteryClaimed: { [string]: boolean },
	Wardrobe: {
		Wearing: { [string]: { Id: number, Type: string } },
		Saved: { { [string]: { Id: number, Type: string } } | boolean },
	},
	Index: { [string]: boolean },
	IndexClaimed: { [string]: boolean },
	Stats: { [string]: number },
	Quests: { DailyKey: string, Daily: { QuestEntry }, WeeklyKey: string, Weekly: { QuestEntry } },
	Seasons: { [string]: SeasonEntry },
	Daily: { Streak: number, LastClaimAt: number, VipLastClaimAt: number },
	MemberChestDayKey: string,
	PlaytimeSeconds: number,
	DaysPlayed: number,
	LastDayKey: string,
	Visits: { DayKey: string, Ids: { [string]: boolean } },
	Races: { [string]: { BestTime: number, Medal: string } },
	Boosts: { [string]: number },
	Potions: { luck: number },
	BossTokens: number,
	Purchases: {
		ReceiptIds: { string },
		ProductCounts: { [string]: number },
		GiftedPasses: { [string]: boolean },
		-- The player a pending gift goes to, by gift product id, kept until its receipt is granted.
		GiftTo: { [string]: number },
		StarterPack: boolean,
		StarterTagSeen: boolean,
		MemberGranted: boolean,
	},
	BadgesAwarded: { [string]: boolean },
	Codes: { [string]: boolean },
	Trades: { any },
	Settings: Settings,
	Tutorial: { Step: number, Done: boolean, Count: number },
	NewsSeen: string,
	SavedIncome: number,
}

export type Actor = {
	UserId: number,
	Name: string,
	Player: Player?,
	Simulated: boolean,
	Data: PlayerData?,
	Profile: any,
	getPosition: (self: Actor) -> Vector3?,
}

export type Path = { string | number }

export type Service = {
	init: (() -> ())?,
	start: (() -> ())?,
}

return {}
