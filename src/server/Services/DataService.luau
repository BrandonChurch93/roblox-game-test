--!strict
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local Config = Shared.Config
local Log = require(Shared.Log)
local Types = require(Shared.Types)
local Balance = require(Config.Balance) :: any
local Districts = require(Config.Districts) :: any
local Game = require(Config.Game) :: any
local Homes = require(Config.Homes) :: any
local Outfits = require(Config.Outfits) :: any
local Roles = require(Config.Roles) :: any
local Season = require(Config.Season) :: any
local Settings = require(Config.Settings) :: any
local Titles = require(Config.Titles) :: any
local VehicleCosmetics = require(Config.VehicleCosmetics) :: any
local VehicleLooks = require(Config.VehicleLooks) :: any
local Vehicles = require(Config.Vehicles) :: any
local ProfileStore = require(script.Parent.Parent.Packages.ProfileStore) :: any
local ActorService = require(script.Parent.ActorService)
local ClockService = require(script.Parent.ClockService)

local DataService = {}

type Actor = Types.Actor
export type Migration = (data: any) -> ()
export type RoundTripResult = { Equal: boolean, Fields: number, Differences: { string } }
export type LoadFailureResult = { Kicked: boolean, Message: string, Admitted: boolean, Saved: boolean }
export type MigrationResult = { From: number, Loaded: number, Field: any, Stored: number, StoredField: any, Differences: { string } }

local TAG = "DataService"
local KEY_PREFIX = "p_"
local SIMULATED_KEY_PREFIX = "sim_"
local TEST_KEY_PREFIX = "test_"
local MIGRATION_PROBE = "added by the test schema"
local MAX_DIFFERENCES = 20

type Target = {
	UserId: number,
	isPresent: () -> boolean,
	kick: (message: string) -> (),
	admit: (profile: any) -> (),
	sessionEnded: (profile: any) -> (),
}

local MIGRATIONS: { [number]: Migration } = {}

local store: any = nil
local mockStore: any = nil
local released: { [any]: boolean } = setmetatable({}, { __mode = "k" }) :: any
local previousSeen: { [any]: number } = setmetatable({}, { __mode = "k" }) :: any
local saveHooks: { (data: any) -> () } = {}
local saveRecords: { [any]: { Count: number, Times: { number } } } = setmetatable({}, { __mode = "k" }) :: any
local SAVE_TIMES_KEPT = 20

local function deepCopy(value: any): any
	if type(value) ~= "table" then
		return value
	end
	local copy = {}
	for key, child in value do
		copy[key] = deepCopy(child)
	end
	return copy
end

local function freeIds(list: { any }): { [string]: boolean }
	local owned = {}
	for _, row in list do
		if row.GemPrice == 0 then
			owned[row.Id] = true
		end
	end
	return owned
end

local function firstFree(list: { any }): string
	for _, row in list do
		if row.GemPrice == 0 then
			return row.Id
		end
	end
	error("DataService: no free row", 2)
end

function DataService.defaultLook(id: string?): Types.VehicleLook
	local stock = if id then VehicleLooks.Cars[id] else nil
	return {
		Paint = if stock then stock.Paint else VehicleCosmetics.PaintColors[1].Name,
		Finish = firstFree(VehicleCosmetics.PaintFinishes),
		Rims = firstFree(VehicleCosmetics.Rims),
		Underglow = firstFree(VehicleCosmetics.Underglow),
		Horn = firstFree(VehicleCosmetics.Horns),
		Trail = firstFree(VehicleCosmetics.NitroTrails),
	}
end

function DataService.newSeasonEntry(): Types.SeasonEntry
	return {
		Xp = 0,
		BoughtTiers = 0,
		Premium = false,
		ClaimedFree = {},
		ClaimedPremium = {},
		Tokens = 0,
		XpDayKey = "",
		XpToday = 0,
	}
end

function DataService.template(): Types.PlayerData
	local unlocked: { [string]: boolean } = {}
	for _, districtId in Districts.Order do
		local district = Districts.ById[districtId]
		if district.MinCarSpeed == 0 and district.MinRank == 0 then
			unlocked[districtId] = true
		end
	end
	local firstHome = Homes.Tiers[1]
	local decor = firstFree(Homes.DecorThemes)
	local starter: string = Vehicles.StarterVehicle
	return {
		SchemaVersion = Game.SchemaVersion,
		CreatedAt = 0,
		LastSeenAt = 0,
		Cash = Balance.StartingCash,
		Gems = Balance.StartingGems,
		LifetimeCash = 0,
		Rank = 0,
		Reach = 1,
		UnlockedDistricts = unlocked,
		Home = {
			Tier = firstHome.Tier,
			Style = "",
			Wall = "",
			Trim = "",
			Decor = decor,
			OwnedDecor = { [decor] = true },
			ExtraStands = 0,
		},
		Sprint = { Level = 0, Xp = 0, Treadmill = 1 },
		Upgrades = {},
		Pets = {},
		PetStorageExtra = 0,
		Followers = {},
		Eggs = {},
		Incubators = table.create(firstHome.Incubators, false),
		Trunk = {},
		Vehicles = { Active = starter, Owned = { [starter] = DataService.defaultLook(starter) } },
		Cosmetics = {
			PaintFinishes = freeIds(VehicleCosmetics.PaintFinishes),
			Rims = freeIds(VehicleCosmetics.Rims),
			Underglow = freeIds(VehicleCosmetics.Underglow),
			Horns = freeIds(VehicleCosmetics.Horns),
			Trails = freeIds(VehicleCosmetics.NitroTrails),
			Titles = {},
			ActiveTitle = Titles.DefaultTitle,
		},
		Role = Roles.Order[1],
		RoleStats = {},
		RoleMasteryClaimed = {},
		Wardrobe = { Wearing = {}, Saved = table.create(Outfits.Slots, false) },
		Index = {},
		IndexClaimed = {},
		Stats = {},
		Quests = { DailyKey = "", Daily = {}, WeeklyKey = "", Weekly = {} },
		Seasons = {},
		Daily = { Streak = 0, LastClaimAt = 0, VipLastClaimAt = 0 },
		MemberChestDayKey = "",
		PlaytimeSeconds = 0,
		DaysPlayed = 0,
		LastDayKey = "",
		Visits = { DayKey = "", Ids = {} },
		Races = {},
		Boosts = {},
		Potions = { luck = 0 },
		BossTokens = 0,
		Purchases = {
			ReceiptIds = {},
			ProductCounts = {},
			GiftedPasses = {},
			GiftTo = {},
			StarterPack = false,
			StarterTagSeen = false,
			MemberGranted = false,
		},
		BadgesAwarded = {},
		Codes = {},
		Trades = {},
		Settings = deepCopy(Settings.Defaults),
		Tutorial = { Step = 0, Done = false, Count = 0 },
		NewsSeen = "",
		SavedIncome = 0,
	}
end

function DataService.migrate(data: any, migrations: { [number]: Migration }, targetVersion: number)
	local version = data.SchemaVersion
	if type(version) ~= "number" then
		error("data has no SchemaVersion", 0)
	end
	if version > targetVersion then
		error("data is from a newer version: " .. version, 0)
	end
	while version < targetVersion do
		local step = migrations[version]
		if not step then
			error("no migration from version " .. version, 0)
		end
		step(data)
		version += 1
		data.SchemaVersion = version
	end
end

local function replaceContents(target: any, source: any)
	table.clear(target)
	for key, value in source do
		target[key] = value
	end
end

local function never(): boolean
	return false
end

local function shortId(): string
	return (string.gsub(HttpService:GenerateGUID(false), "-", ""))
end

local function openSession(fromStore: any, key: string, cancel: () -> boolean, migrations: { [number]: Migration }?, target: number?): any?
	local started, profile = pcall(fromStore.StartSessionAsync, fromStore, key, { Cancel = cancel })
	if not started then
		Log.error(TAG, "The session for %s could not start: %s", key, tostring(profile))
		return nil
	end
	if not profile then
		return nil
	end
	profile:Reconcile()
	local migrated = deepCopy(profile.Data)
	local ok, why = pcall(DataService.migrate, migrated, migrations or MIGRATIONS, target or Game.SchemaVersion)
	if not ok then
		Log.error(TAG, "Migration failed for %s: %s", key, tostring(why))
		profile:EndSession()
		return nil
	end
	replaceContents(profile.Data, migrated)
	return profile
end

local function stamp(profile: any)
	local data = profile.Data
	local now = ClockService.now()
	if data.CreatedAt == 0 then
		data.CreatedAt = now
	end
	data.LastSeenAt = now
	for _, hook in saveHooks do
		local ok, why = pcall(hook, data)
		if not ok then
			Log.warn(TAG, "A save hook failed: %s", tostring(why))
		end
	end
end

-- Runs just before every save, on the data table being saved.
function DataService.onSave(hook: (data: any) -> ())
	table.insert(saveHooks, hook)
end

-- The time the last session ended: stamping a new session overwrites LastSeenAt at once.
function DataService.previousSeenAt(actor: Actor): number
	return previousSeen[actor.Profile] or 0
end

local function hookSaves(profile: any)
	previousSeen[profile] = profile.Data.LastSeenAt
	stamp(profile)
	profile.OnSave:Connect(function()
		stamp(profile)
	end)
	local record = { Count = 0, Times = {} :: { number } }
	saveRecords[profile] = record
	profile.OnAfterSave:Connect(function()
		record.Count += 1
		table.insert(record.Times, os.clock())
		if #record.Times > SAVE_TIMES_KEPT then
			table.remove(record.Times, 1)
		end
	end)
end

-- Saves that reached the store for this player since joining, and the gaps between the last few (the autosave check).
function DataService.saveStats(actor: Actor): { Count: number, Gaps: { number } }
	local record = saveRecords[actor.Profile]
	if not record then
		return { Count = 0, Gaps = {} }
	end
	local gaps = {}
	for index = 2, #record.Times do
		table.insert(gaps, math.floor(record.Times[index] - record.Times[index - 1] + 0.5))
	end
	return { Count = record.Count, Gaps = gaps }
end

local function load(fromStore: any, key: string, target: Target, cancel: () -> boolean): boolean
	local profile = openSession(fromStore, key, cancel)
	if not profile then
		if target.isPresent() then
			Log.info(TAG, "No session for %s. The player is asked to join again", key)
			target.kick(Game.Messages.DataLoadFailed)
		end
		return false
	end
	if target.UserId > 0 then
		profile:AddUserId(target.UserId)
	end
	profile.OnSessionEnd:Connect(function()
		if released[profile] then
			return
		end
		target.sessionEnded(profile)
		if target.isPresent() then
			target.kick(Game.Messages.SessionEnded)
		end
	end)
	if not target.isPresent() then
		released[profile] = true
		profile:EndSession()
		return false
	end
	hookSaves(profile)
	target.admit(profile)
	return true
end

local function loadPlayer(player: Player)
	local function isPresent(): boolean
		return player.Parent == Players
	end
	load(store, KEY_PREFIX .. player.UserId, {
		UserId = player.UserId,
		isPresent = isPresent,
		kick = function(message: string)
			player:Kick(message)
		end,
		admit = function(profile: any)
			ActorService.addPlayer(player, profile)
		end,
		sessionEnded = function(profile: any)
			local actor = ActorService.get(player)
			if actor and actor.Profile == profile then
				ActorService.remove(actor)
			end
		end,
	}, function()
		return not isPresent()
	end)
end

-- Asks the store to save now (a trade, a purchase): ProfileStore's Save does not wait, OnAfterSave reports it.
function DataService.save(actor: Actor): boolean
	local profile = actor.Profile
	if not profile or not profile:IsActive() then
		return false
	end
	profile:Save()
	return true
end

function DataService.release(actor: Actor)
	local profile = actor.Profile
	ActorService.remove(actor)
	if profile and profile:IsActive() then
		released[profile] = true
		stamp(profile)
		profile:EndSession()
	end
end

function DataService.openSimulated(name: string, position: Vector3): Actor?
	local key = SIMULATED_KEY_PREFIX .. math.abs(ActorService.nextSimulatedId()) .. "_" .. shortId()
	local profile = openSession(mockStore, key, never)
	if not profile then
		return nil
	end
	hookSaves(profile)
	return ActorService.addSimulated(name, profile, position)
end

local function compare(expected: any, actual: any, path: string, differences: { string }): number
	if type(expected) ~= "table" then
		if expected ~= actual and #differences < MAX_DIFFERENCES then
			table.insert(differences, path .. ": wrote " .. tostring(expected) .. ", read " .. tostring(actual))
		end
		return 1
	end
	if type(actual) ~= "table" then
		if #differences < MAX_DIFFERENCES then
			table.insert(differences, path .. ": wrote a table, read " .. tostring(actual))
		end
		return 1
	end
	local fields = 0
	for key, value in expected do
		fields += compare(value, actual[key], path .. "." .. tostring(key), differences)
	end
	for key in actual do
		if expected[key] == nil and #differences < MAX_DIFFERENCES then
			table.insert(differences, path .. "." .. tostring(key) .. ": read a value that was never written")
		end
	end
	return fields
end

function DataService.sampleData(): Types.PlayerData
	local data = DataService.template()
	local look = DataService.defaultLook()
	look.Finish = "matte"
	look.Rims = "mesh"
	data.CreatedAt = 1796500000
	data.LastSeenAt = 1796512345.5
	data.Cash = 12345.5
	data.Gems = 77
	data.LifetimeCash = 1e20
	data.Rank = 3
	data.Reach = 5
	data.UnlockedDistricts.hills = true
	data.Home = {
		Tier = 4,
		Style = "designer_a",
		Wall = "wall_sample",
		Trim = "trim_sample",
		Decor = "cozy",
		OwnedDecor = { coastal = true, cozy = true },
		ExtraStands = 1,
	}
	data.Sprint = { Level = 7, Xp = 33.5, Treadmill = 3 }
	data.Upgrades = { backpack = 2, lucky_charm = 4 }
	data.Pets = {
		p1 = {
			Id = "green_duckling",
			Finish = "Gold",
			Size = "Big",
			Auras = { "misty", "aurora" },
			Favorite = true,
			Bonded = false,
			Paid = "luck",
			Origin = "green_egg",
			HatchedAt = 1796500100,
			Slot = { Kind = "showcase", Index = 2 },
		},
		p2 = {
			Id = "green_koi",
			Finish = "Normal",
			Size = "Regular",
			Auras = {},
			Favorite = false,
			Bonded = true,
			Paid = "none",
			Origin = "green_egg_night",
			HatchedAt = 1796500200,
		},
	}
	data.PetStorageExtra = 5
	data.Followers = { "p2" }
	data.Eggs = { green_egg = { Free = 3, Paid = 1 }, royal_egg = { Free = 0, Paid = 2 } }
	data.Incubators = { { EggId = "green_egg", Paid = false, StartedAt = 1796500300, Duration = 8 }, false, false }
	data.Trunk = { green_egg = 2 }
	data.Vehicles.Active = "scoot"
	data.Vehicles.Owned.scoot = look
	data.Cosmetics.PaintFinishes.matte = true
	data.Cosmetics.Rims.mesh = true
	data.Cosmetics.Titles = { opening_day = true }
	data.Cosmetics.ActiveTitle = "opening_day"
	data.Role = "courier"
	data.RoleStats = { deliveries = 4 }
	data.RoleMasteryClaimed = { courier = true }
	data.Index = { green_duckling = true, green_koi = true }
	data.IndexClaimed = { ["10"] = true }
	data.Stats = { eggs_hatched = 9, studs_driven = 1234.25 }
	data.Quests = {
		DailyKey = "2026-12-06",
		Daily = { { Id = "d_grab", Tier = 1, Progress = 4, Claimed = false } },
		WeeklyKey = "2026-W49",
		Weekly = { { Id = "w_hatch", Tier = 2, Progress = 30, Claimed = true } },
	}
	local season = DataService.newSeasonEntry()
	season.Xp = 950
	season.BoughtTiers = 10
	season.Premium = true
	season.ClaimedFree = { ["1"] = true, ["2"] = true }
	season.ClaimedPremium = { ["1"] = true }
	season.Tokens = 20
	season.XpDayKey = "2026-12-06"
	season.XpToday = 60
	data.Seasons = { [Season.Id] = season }
	data.Daily = { Streak = 3, LastClaimAt = 1796400000, VipLastClaimAt = 1796400500 }
	data.MemberChestDayKey = "2026-12-05"
	data.PlaytimeSeconds = 321.5
	data.DaysPlayed = 2
	data.LastDayKey = "2026-12-06"
	data.Visits = { DayKey = "2026-12-06", Ids = { green = true } }
	data.Races = { loop_sprint = { BestTime = 41.25, Medal = "Gold" } }
	data.Boosts = { personal_cash = 120.5 }
	data.Potions = { luck = 2 }
	data.BossTokens = 6
	data.Purchases = {
		ReceiptIds = { "receipt_a", "receipt_b" },
		ProductCounts = { showcase_slot = 1 },
		GiftedPasses = { vip = true },
		GiftTo = { gift_entourage = 12345 },
		StarterPack = true,
		StarterTagSeen = true,
		MemberGranted = true,
	}
	data.BadgesAwarded = { welcome = true }
	data.Codes = { WELCOME = true }
	data.Trades = { { With = 12345, At = 1796500400, Gave = { "green_koi" }, Got = { "green_duckling" } } }
	data.Settings.Music = 0.25
	data.Settings.ReduceMotion = true
	data.Settings.TradeRequests = "friends"
	data.Tutorial = { Step = 3, Done = false, Count = 1 }
	data.NewsSeen = "sample"
	data.SavedIncome = 55.5
	return data
end

function DataService.roundTrip(source: Types.PlayerData?): RoundTripResult
	local key = TEST_KEY_PREFIX .. "roundtrip_" .. shortId()
	local written = if source then deepCopy(source) else DataService.sampleData()
	local first = openSession(mockStore, key, never)
	if not first then
		return { Equal = false, Fields = 0, Differences = { "the first session did not start" } }
	end
	replaceContents(first.Data, deepCopy(written))
	first:EndSession()
	local second = openSession(mockStore, key, never)
	if not second then
		return { Equal = false, Fields = 0, Differences = { "the second session did not start" } }
	end
	local differences: { string } = {}
	local fields = compare(written, second.Data, "Data", differences)
	second:EndSession()
	mockStore:RemoveAsync(key)
	return { Equal = #differences == 0, Fields = fields, Differences = differences }
end

-- A profile saved at the shipped schema opens under a made-up next schema whose one step adds a field. Everything else
-- must read back as written, and the store must hold the new version after the session ends.
function DataService.migrationTest(): MigrationResult
	local key = TEST_KEY_PREFIX .. "migration_" .. shortId()
	local written = DataService.sampleData()
	local from = written.SchemaVersion
	local failed = function(why: string): MigrationResult
		mockStore:RemoveAsync(key)
		return { From = from, Loaded = 0, Field = nil, Stored = 0, StoredField = nil, Differences = { why } }
	end
	local first = openSession(mockStore, key, never)
	if not first then
		return failed("the first session did not start")
	end
	replaceContents(first.Data, deepCopy(written))
	first:EndSession()
	local steps = table.clone(MIGRATIONS)
	steps[from] = function(data: any)
		data.MigrationProbe = MIGRATION_PROBE
	end
	local second = openSession(mockStore, key, never, steps, from + 1)
	if not second then
		return failed("the session under the next schema did not start")
	end
	local expected = deepCopy(written)
	expected.SchemaVersion = from + 1;
	(expected :: any).MigrationProbe = MIGRATION_PROBE
	local differences: { string } = {}
	compare(expected, second.Data, "Data", differences)
	local loaded, field = second.Data.SchemaVersion, second.Data.MigrationProbe
	second:EndSession()
	local stored = mockStore:GetAsync(key)
	mockStore:RemoveAsync(key)
	return {
		From = from,
		Loaded = loaded,
		Field = field,
		Stored = if stored then stored.Data.SchemaVersion else 0,
		StoredField = if stored then stored.Data.MigrationProbe else nil,
		Differences = differences,
	}
end

-- The mock store drops the Cancel option, so a failure is forced one level up:
-- a store whose session never starts, in the two ways ProfileStore can fail.
function DataService.loadFailureTest(throws: boolean?): LoadFailureResult
	local key = TEST_KEY_PREFIX .. "failure_" .. shortId()
	local written = DataService.sampleData()
	local seed = openSession(mockStore, key, never)
	if not seed then
		return { Kicked = false, Message = "the seed session did not start", Admitted = false, Saved = true }
	end
	replaceContents(seed.Data, deepCopy(written))
	seed:EndSession()
	local failingStore = {
		StartSessionAsync = function(): any?
			if throws then
				error("forced load failure", 0)
			end
			return nil
		end,
	}
	local kicked = false
	local message = ""
	local admitted: any = nil
	load(failingStore, key, {
		UserId = 0,
		isPresent = function()
			return true
		end,
		kick = function(text: string)
			kicked = true
			message = text
		end,
		admit = function(profile: any)
			admitted = profile
		end,
		sessionEnded = function() end,
	}, never)
	local differences: { string } = {}
	local stored = mockStore:GetAsync(key)
	if stored then
		compare(written, stored.Data, "Data", differences)
	else
		table.insert(differences, "the stored data is gone")
	end
	mockStore:RemoveAsync(key)
	return { Kicked = kicked, Message = message, Admitted = admitted ~= nil, Saved = #differences > 0 }
end

function DataService.isMock(): boolean
	return store == mockStore
end

function DataService.init()
	ProfileStore.SetConstant("AUTO_SAVE_PERIOD", Balance.AutosaveSeconds)
	local liveStore = ProfileStore.New(Game.DataStoreName, DataService.template())
	mockStore = liveStore.Mock
	store = if RunService:IsStudio() and Game.UseMockStoreInStudio then mockStore else liveStore
end

function DataService.start()
	Players.PlayerAdded:Connect(loadPlayer)
	for _, player in Players:GetPlayers() do
		task.spawn(loadPlayer, player)
	end
	Players.PlayerRemoving:Connect(function(player: Player)
		local actor = ActorService.get(player)
		if actor then
			DataService.release(actor)
		end
	end)
	game:BindToClose(function()
		for _, actor in ActorService.all() do
			DataService.release(actor)
		end
	end)
end

return DataService
