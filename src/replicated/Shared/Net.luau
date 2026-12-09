--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = script.Parent:WaitForChild("Config")
local Balance = require(Config.Balance) :: any
local Finishes = require(Config.Finishes) :: any
local Game = require(Config.Game) :: any
local Homes = require(Config.Homes) :: any
local Monetization = require(Config.Monetization) :: any
local Outfits = require(Config.Outfits) :: any
local Pets = require(Config.Pets) :: any
local Settings = require(Config.Settings) :: any
local Sprint = require(Config.Sprint) :: any
local Theme = require(Config.Theme) :: any
local Upgrades = require(Config.Upgrades) :: any
local World = require(Config.World) :: any
local Log = require(script.Parent.Log)

local Net = {}

export type Validator = (value: any) -> (boolean, any)
export type RemoteSpec = {
	Kind: "Event" | "Function" | "Unreliable",
	To: "Server" | "Client",
	Args: { Validator }?,
	Rate: number?,
}
export type Counters = { Dropped: { [string]: number }, Rejected: { [string]: number } }

local TAG = "Net"
local FOLDER_NAME = "Remotes"
local DEFAULT_RATE: number = Game.Net.DefaultRatePerSecond
local SENSITIVE_RATE: number = Game.Net.SensitiveRatePerSecond
local WINDOW_SECONDS: number = Game.Net.RateWindowSeconds
local ID_MAX_LENGTH = Game.Net.IdMaxLength

Net.Reason = {
	Ok = "ok",
	RateLimited = "rate_limited",
	BadArguments = "bad_arguments",
	NotReady = "not_ready",
	NotAllowed = "not_allowed",
	NotFound = "not_found",
	TooFar = "too_far",
	Busy = "busy",
	CannotAfford = "cannot_afford",
	Full = "full",
	Empty = "empty",
	Failed = "failed",
	Timeout = "timeout",
}

local t = {}
Net.t = t

function t.boolean(): Validator
	return function(value: any)
		return type(value) == "boolean", value
	end
end

function t.number(min: number, max: number): Validator
	return function(value: any)
		return type(value) == "number" and value == value and value >= min and value <= max, value
	end
end

function t.integer(min: number, max: number): Validator
	return function(value: any)
		return type(value) == "number" and value == value and value % 1 == 0 and value >= min and value <= max, value
	end
end

function t.string(maxLength: number): Validator
	return function(value: any)
		return type(value) == "string" and #value <= maxLength, value
	end
end

function t.id(): Validator
	return function(value: any)
		return type(value) == "string"
			and #value > 0
			and #value <= ID_MAX_LENGTH
			and string.find(value, "^[%w_]+$") ~= nil,
			value
	end
end

function t.enum(values: { any }): Validator
	return function(value: any)
		return table.find(values, value) ~= nil, value
	end
end

function t.optional(inner: Validator): Validator
	return function(value: any)
		if value == nil then
			return true, nil
		end
		return inner(value)
	end
end

function t.union(...: Validator): Validator
	local options = { ... }
	return function(value: any)
		for _, option in options do
			local ok, clean = option(value)
			if ok then
				return true, clean
			end
		end
		return false, nil
	end
end

function t.shape(fields: { [string]: Validator }): Validator
	return function(value: any)
		if type(value) ~= "table" then
			return false, nil
		end
		local clean = {}
		for name, validator in fields do
			local ok, field = validator(value[name])
			if not ok then
				return false, nil
			end
			clean[name] = field
		end
		return true, clean
	end
end

function t.array(inner: Validator, maxLength: number): Validator
	return function(value: any)
		if type(value) ~= "table" then
			return false, nil
		end
		local length = #value
		if length > maxLength then
			return false, nil
		end
		local clean = table.create(length)
		for index = 1, length do
			local ok, item = inner(value[index])
			if not ok then
				return false, nil
			end
			clean[index] = item
		end
		return true, clean
	end
end

function t.vector3(maxMagnitude: number): Validator
	return function(value: any)
		if typeof(value) ~= "Vector3" then
			return false, nil
		end
		local magnitude = value.Magnitude
		return magnitude == magnitude and magnitude <= maxMagnitude, value
	end
end

local settingNames = {}
for name in Settings.Defaults do
	table.insert(settingNames, name)
end
table.sort(settingNames)

local TOKEN_EGGS = {}
for _, row in (require(Config.Events) :: any).Play.TokenShop.Eggs do
	table.insert(TOKEN_EGGS, row.Egg)
end
local PET_SLOT_KINDS = { "interior", "showcase" }
local TUNE_SLOTS = (require(Config.VehicleLooks) :: any).TuneOrder
local INCUBATOR_SLOT_MAX = 0
local PET_SLOT_MAX = 0
for _, tier in Homes.Tiers do
	INCUBATOR_SLOT_MAX = math.max(INCUBATOR_SLOT_MAX, tier.Incubators)
	PET_SLOT_MAX = math.max(PET_SLOT_MAX, tier.InteriorSlots, tier.ShowcaseSlots)
end
INCUBATOR_SLOT_MAX += Balance.PassExtraIncubators + Monetization.Subscription.ExtraIncubators
PET_SLOT_MAX += Monetization.ProductLimits.showcase_slot
local FOLLOWER_MAX = Balance.FollowerSlotsBase + Balance.PassExtraFollowers + Monetization.Subscription.ExtraFollowers
local UPGRADE_LEVEL_MAX = 0
for _, row in Upgrades.ById do
	UPGRADE_LEVEL_MAX = math.max(UPGRADE_LEVEL_MAX, #row.Values)
end

local Quests = require(Config.Quests) :: any
local Rewards = require(Config.Rewards) :: any
local Season = require(Config.Season) :: any
local QUEST_LISTS = { "Daily", "Weekly" }
local SHOP_STEPS = { "view", "tab", "tap", "details" }
local QUEST_SLOT_MAX = math.max(Quests.DailyCount, Quests.WeeklyCount)

local ADMIN_ARGUMENT_FIELDS = {
	Target = t.optional(t.integer(Game.Net.AdminTargetMin, Game.Net.AdminTargetMax)),
	Amount = t.optional(t.number(-Game.Net.AdminAmountMax, Game.Net.AdminAmountMax)),
	Id = t.optional(t.id()),
	Flag = t.optional(t.boolean()),
	Finish = t.optional(t.id()),
	Size = t.optional(t.id()),
}

Net.Remotes = {
	StateReady = { Kind = "Event", To = "Server", Args = {}, Rate = SENSITIVE_RATE },
	ClientBooted = { Kind = "Event", To = "Server", Args = {}, Rate = SENSITIVE_RATE },
	StateSnapshot = { Kind = "Event", To = "Client" },
	StatePatch = { Kind = "Event", To = "Client" },
	PublicPatch = { Kind = "Event", To = "Client" },
	WorldPatch = { Kind = "Event", To = "Client" },
	SetSetting = {
		Kind = "Event",
		To = "Server",
		Args = {
			t.enum(settingNames),
			t.union(t.boolean(), t.number(Settings.VolumeMin, Settings.VolumeMax), t.enum(Settings.TradeRequestModes)),
		},
	},
	AdminAction = {
		Kind = "Function",
		To = "Server",
		Args = { t.id(), t.optional(t.shape(ADMIN_ARGUMENT_FIELDS)) },
		Rate = SENSITIVE_RATE,
	},
	Notice = { Kind = "Event", To = "Client" },
	Fireworks = { Kind = "Event", To = "Client" },
	GateOpened = { Kind = "Event", To = "Client" },
	GuardianSync = { Kind = "Unreliable", To = "Client" },
	Bonked = { Kind = "Event", To = "Client" },
	NestHold = { Kind = "Event", To = "Server", Args = { t.id() } },
	NestGrab = { Kind = "Function", To = "Server", Args = { t.id() } },
	SellEggs = {
		Kind = "Function",
		To = "Server",
		Args = { t.id(), t.integer(1, Balance.EggInventoryMax) },
		Rate = SENSITIVE_RATE,
	},
	BuyTokenEgg = { Kind = "Function", To = "Server", Args = { t.enum(TOKEN_EGGS) }, Rate = SENSITIVE_RATE },
	IncubateEgg = { Kind = "Function", To = "Server", Args = { t.id(), t.optional(t.integer(1, INCUBATOR_SLOT_MAX)) } },
	HatchEgg = { Kind = "Function", To = "Server", Args = { t.integer(1, INCUBATOR_SLOT_MAX) } },
	EggDetails = { Kind = "Function", To = "Server", Args = { t.id() } },
	Hatched = { Kind = "Event", To = "Client" },
	SkyBeam = { Kind = "Event", To = "Client" },
	PlacePet = { Kind = "Function", To = "Server", Args = { t.id(), t.enum(PET_SLOT_KINDS), t.integer(1, PET_SLOT_MAX) } },
	StorePet = { Kind = "Function", To = "Server", Args = { t.id() } },
	SellPets = { Kind = "Function", To = "Server", Args = { t.array(t.id(), Balance.PetSellBatchMax) }, Rate = SENSITIVE_RATE },
	FavoritePet = { Kind = "Function", To = "Server", Args = { t.id(), t.boolean() } },
	FusePets = { Kind = "Function", To = "Server", Args = { t.array(t.id(), Finishes.FuseCount) }, Rate = SENSITIVE_RATE },
	SetFollowers = { Kind = "Function", To = "Server", Args = { t.array(t.id(), FOLLOWER_MAX) } },
	EnterCar = { Kind = "Function", To = "Server", Args = {} },
	ExitCar = { Kind = "Function", To = "Server", Args = {} },
	RideCar = { Kind = "Function", To = "Server", Args = { t.integer(Game.Net.AdminTargetMin, Game.Net.AdminTargetMax) }, Rate = SENSITIVE_RATE },
	Valet = { Kind = "Function", To = "Server", Args = {}, Rate = SENSITIVE_RATE },
	ResetCar = { Kind = "Function", To = "Server", Args = {}, Rate = SENSITIVE_RATE },
	BuyCar = { Kind = "Function", To = "Server", Args = { t.id() }, Rate = SENSITIVE_RATE },
	SetActiveCar = { Kind = "Function", To = "Server", Args = { t.id() }, Rate = SENSITIVE_RATE },
	-- A paint value is a color name with spaces, so it is a short string the service checks against Config.
	TuneCar = { Kind = "Function", To = "Server", Args = { t.id(), t.enum(TUNE_SLOTS), t.string(ID_MAX_LENGTH) } },
	BuyCosmetic = { Kind = "Function", To = "Server", Args = { t.id(), t.enum(TUNE_SLOTS), t.id() }, Rate = SENSITIVE_RATE },
	CarBoost = { Kind = "Event", To = "Server", Args = { t.boolean() } },
	CarHorn = { Kind = "Event", To = "Server", Args = {}, Rate = SENSITIVE_RATE },
	Treadmill = { Kind = "Function", To = "Server", Args = { t.optional(t.integer(1, Sprint.GymBays)) } },
	BuyTreadmill = { Kind = "Function", To = "Server", Args = { t.integer(1, #Sprint.Treadmills) }, Rate = SENSITIVE_RATE },
	BuyUpgrade = { Kind = "Function", To = "Server", Args = { t.id(), t.integer(1, UPGRADE_LEVEL_MAX) }, Rate = SENSITIVE_RATE },
	UpgradeHome = { Kind = "Function", To = "Server", Args = { t.integer(1, #Homes.Tiers) }, Rate = SENSITIVE_RATE },
	SetHomePaint = { Kind = "Function", To = "Server", Args = { t.id(), t.id() } },
	SetDecor = { Kind = "Function", To = "Server", Args = { t.id() } },
	SetHomeStyle = { Kind = "Function", To = "Server", Args = { t.id() } },
	BuyDecor = { Kind = "Function", To = "Server", Args = { t.id() }, Rate = SENSITIVE_RATE },
	ClaimIndex = { Kind = "Function", To = "Server", Args = { t.integer(1, Pets.DistrictPetCount) }, Rate = SENSITIVE_RATE },
	ClaimWelcome = { Kind = "Function", To = "Server", Args = {}, Rate = SENSITIVE_RATE },
	GoHome = { Kind = "Function", To = "Server", Args = {}, Rate = SENSITIVE_RATE },
	FastTravel = { Kind = "Function", To = "Server", Args = { t.id() }, Rate = SENSITIVE_RATE },
	SnatchStart = { Kind = "Function", To = "Server", Args = { t.integer(1, #World.Plots), t.integer(1, PET_SLOT_MAX) } },
	SnatchCancel = { Kind = "Event", To = "Server", Args = {} },
	Bonk = { Kind = "Function", To = "Server", Args = {} },
	GateLock = { Kind = "Function", To = "Server", Args = {}, Rate = SENSITIVE_RATE },
	SetRole = { Kind = "Function", To = "Server", Args = { t.id() }, Rate = SENSITIVE_RATE },
	StartJob = { Kind = "Function", To = "Server", Args = { t.id() }, Rate = SENSITIVE_RATE },
	QuitJob = { Kind = "Function", To = "Server", Args = {}, Rate = SENSITIVE_RATE },
	PickStray = { Kind = "Function", To = "Server", Args = { t.id() }, Rate = SENSITIVE_RATE },
	CalloutSpray = { Kind = "Function", To = "Server", Args = { t.boolean() }, Rate = SENSITIVE_RATE },
	LeaveRace = { Kind = "Function", To = "Server", Args = {}, Rate = SENSITIVE_RATE },
	RaceResult = { Kind = "Event", To = "Client" },
	Leaderboard = { Kind = "Function", To = "Server", Args = { t.id(), t.boolean() }, Rate = SENSITIVE_RATE },
	CallSync = { Kind = "Unreliable", To = "Client" },
	EventSync = { Kind = "Unreliable", To = "Client" },
	SnatchAlarm = { Kind = "Event", To = "Client" },
	Feed = { Kind = "Event", To = "Client" },
	BonkSwing = { Kind = "Event", To = "Client" },
	ResidentSync = { Kind = "Unreliable", To = "Client" },
	React = { Kind = "Event", To = "Server", Args = { t.enum(Theme.Reactions) }, Rate = SENSITIVE_RATE },
	Reacted = { Kind = "Event", To = "Client" },
	MovingVan = { Kind = "Event", To = "Client" },
	CatalogPage = { Kind = "Function", To = "Server", Args = { t.id(), t.integer(1, Outfits.MaxPages) } },
	WearItem = { Kind = "Function", To = "Server", Args = { t.id(), t.integer(0, Outfits.AssetIdMax) } },
	ClearOutfit = { Kind = "Function", To = "Server", Args = {}, Rate = SENSITIVE_RATE },
	SaveOutfit = { Kind = "Function", To = "Server", Args = { t.integer(1, Outfits.Slots) }, Rate = SENSITIVE_RATE },
	WearOutfit = { Kind = "Function", To = "Server", Args = { t.integer(1, Outfits.Slots) }, Rate = SENSITIVE_RATE },
	BuyItem = { Kind = "Function", To = "Server", Args = { t.integer(1, Outfits.AssetIdMax) }, Rate = SENSITIVE_RATE },
	ItemOwned = { Kind = "Event", To = "Client" },
	RideLift = { Kind = "Function", To = "Server", Args = { t.id() }, Rate = SENSITIVE_RATE },
	RankUp = { Kind = "Function", To = "Server", Args = {}, Rate = SENSITIVE_RATE },
	ClaimQuest = { Kind = "Function", To = "Server", Args = { t.enum(QUEST_LISTS), t.integer(1, QUEST_SLOT_MAX) }, Rate = SENSITIVE_RATE },
	ClaimSeason = { Kind = "Function", To = "Server", Args = { t.integer(1, Season.Tiers), t.boolean() }, Rate = SENSITIVE_RATE },
	ClaimDaily = { Kind = "Function", To = "Server", Args = { t.boolean() }, Rate = SENSITIVE_RATE },
	ClaimPlaytime = { Kind = "Function", To = "Server", Args = { t.integer(1, #Rewards.Playtime) }, Rate = SENSITIVE_RATE },
	RedeemCode = { Kind = "Function", To = "Server", Args = { t.string(Game.Net.CodeMaxLength) }, Rate = SENSITIVE_RATE },
	UsePotion = { Kind = "Function", To = "Server", Args = {}, Rate = SENSITIVE_RATE },
	BuyPotion = { Kind = "Function", To = "Server", Args = {}, Rate = SENSITIVE_RATE },
	SetTitle = { Kind = "Function", To = "Server", Args = { t.id() }, Rate = SENSITIVE_RATE },
	SeenNews = { Kind = "Event", To = "Server", Args = {}, Rate = SENSITIVE_RATE },
	TradeAsk = { Kind = "Function", To = "Server", Args = { t.integer(Game.Net.AdminTargetMin, Game.Net.AdminTargetMax) }, Rate = SENSITIVE_RATE },
	TradeAnswer = { Kind = "Function", To = "Server", Args = { t.integer(Game.Net.AdminTargetMin, Game.Net.AdminTargetMax), t.boolean() }, Rate = SENSITIVE_RATE },
	TradeOffer = { Kind = "Function", To = "Server", Args = { t.array(t.id(), Balance.TradeMaxPetsPerSide) } },
	TradeReady = { Kind = "Function", To = "Server", Args = { t.boolean() } },
	TradeCancel = { Kind = "Function", To = "Server", Args = {} },
	TradeDone = { Kind = "Event", To = "Client" },
	Buy = {
		Kind = "Function",
		To = "Server",
		Args = { t.id(), t.optional(t.integer(Game.Net.AdminTargetMin, Game.Net.AdminTargetMax)) },
		Rate = SENSITIVE_RATE,
	},
	ShopStep = { Kind = "Event", To = "Server", Args = { t.enum(SHOP_STEPS), t.optional(t.id()) }, Rate = DEFAULT_RATE },
	GiftTargets = { Kind = "Function", To = "Server", Args = {}, Rate = SENSITIVE_RATE },
	ClaimKeyChest = { Kind = "Function", To = "Server", Args = {}, Rate = SENSITIVE_RATE },
	WatchAd = { Kind = "Function", To = "Server", Args = {}, Rate = SENSITIVE_RATE },
	ThankBoost = { Kind = "Event", To = "Server", Args = { t.id() }, Rate = SENSITIVE_RATE },
	ServerBoost = { Kind = "Event", To = "Client" },
} :: { [string]: RemoteSpec }

local instances: { [string]: Instance } = {}
local limiter: { [Player]: { [string]: { times: { number }, index: number } } } = {}
local counters: { [Player]: Counters } = {}
local leaveHandlers: { (Player) -> () } = {}

local function spec(name: string, to: string): RemoteSpec
	local found = Net.Remotes[name]
	if not found then
		error("Net: no remote named " .. name, 3)
	end
	if found.To ~= to then
		error("Net: remote " .. name .. " does not go to the " .. to, 3)
	end
	return found
end

local function instance(name: string): Instance
	local found = instances[name]
	if not found then
		found = ReplicatedStorage:WaitForChild(FOLDER_NAME):WaitForChild(name)
		instances[name] = found
	end
	return found
end

local function allow(player: Player, name: string, rate: number): boolean
	local perPlayer = limiter[player]
	if not perPlayer then
		perPlayer = {}
		limiter[player] = perPlayer
	end
	local bucket = perPlayer[name]
	if not bucket then
		bucket = { times = table.create(rate, -math.huge), index = 1 }
		perPlayer[name] = bucket
	end
	local now = os.clock()
	if now - bucket.times[bucket.index] < WINDOW_SECONDS then
		return false
	end
	bucket.times[bucket.index] = now
	bucket.index = bucket.index % rate + 1
	return true
end

local function count(player: Player, kind: "Dropped" | "Rejected", name: string)
	local entry = counters[player]
	if not entry then
		entry = { Dropped = {}, Rejected = {} }
		counters[player] = entry
	end
	local bucket = entry[kind]
	bucket[name] = (bucket[name] or 0) + 1
end

local function validate(remote: RemoteSpec, packed: { [number]: any, n: number }): (boolean, { any }, number)
	local schema = remote.Args or {}
	if packed.n > #schema then
		return false, {}, 0
	end
	local clean = table.create(#schema)
	for index, validator in schema do
		local ok, value = validator(packed[index])
		if not ok then
			return false, {}, 0
		end
		clean[index] = value
	end
	return true, clean, #schema
end

-- What the server's handler would receive for these arguments, by the same check it runs: for tests and audits.
function Net.accepts(name: string, ...: any): (boolean, { any })
	local remote = Net.Remotes[name]
	if not remote or remote.To ~= "Server" then
		return false, {}
	end
	local ok, clean = validate(remote, table.pack(...))
	return ok, clean
end

function Net.serverInit()
	assert(RunService:IsServer(), "Net.serverInit runs on the server")
	local folder = Instance.new("Folder")
	folder.Name = FOLDER_NAME
	for name, remote in Net.Remotes do
		local created: Instance
		if remote.Kind == "Function" then
			local remoteFunction = Instance.new("RemoteFunction")
			remoteFunction.OnServerInvoke = function()
				return false, Net.Reason.NotReady
			end
			created = remoteFunction
		elseif remote.Kind == "Unreliable" then
			created = Instance.new("UnreliableRemoteEvent")
		else
			created = Instance.new("RemoteEvent")
		end
		created.Name = name
		created.Parent = folder
		instances[name] = created
	end
	folder.Parent = ReplicatedStorage
	Players.PlayerRemoving:Connect(function(player)
		for _, handler in leaveHandlers do
			handler(player)
		end
		limiter[player] = nil
		counters[player] = nil
	end)
end

-- Runs before a leaving player's counters are cleared, so their totals can still be read.
function Net.beforeLeave(handler: (Player) -> ())
	table.insert(leaveHandlers, handler)
end

function Net.on(name: string, handler: (player: Player, ...any) -> ...any)
	local remote = spec(name, "Server")
	local rate = remote.Rate or DEFAULT_RATE
	local target = instance(name)

	if remote.Kind == "Function" then
		(target :: RemoteFunction).OnServerInvoke = function(player: Player, ...: any)
			if not allow(player, name, rate) then
				count(player, "Dropped", name)
				return false, Net.Reason.RateLimited
			end
			local ok, clean, length = validate(remote, table.pack(...))
			if not ok then
				count(player, "Rejected", name)
				return false, Net.Reason.BadArguments
			end
			local results = table.pack(xpcall(handler, debug.traceback, player, table.unpack(clean, 1, length)))
			if not results[1] then
				Log.error(TAG, "%s handler failed: %s", name, tostring(results[2]))
				return false, Net.Reason.Failed
			end
			return table.unpack(results, 2, results.n)
		end
		return
	end

	(target :: RemoteEvent).OnServerEvent:Connect(function(player: Player, ...: any)
		if not allow(player, name, rate) then
			count(player, "Dropped", name)
			return
		end
		local ok, clean, length = validate(remote, table.pack(...))
		if not ok then
			count(player, "Rejected", name)
			return
		end
		handler(player, table.unpack(clean, 1, length))
	end)
end

function Net.fire(name: string, player: Player, ...: any)
	local remote = spec(name, "Client")
	local target = instance(name)
	if remote.Kind == "Unreliable" then
		(target :: UnreliableRemoteEvent):FireClient(player, ...)
	else
		(target :: RemoteEvent):FireClient(player, ...)
	end
end

function Net.fireAll(name: string, ...: any)
	local remote = spec(name, "Client")
	local target = instance(name)
	if remote.Kind == "Unreliable" then
		(target :: UnreliableRemoteEvent):FireAllClients(...)
	else
		(target :: RemoteEvent):FireAllClients(...)
	end
end

function Net.reject(player: Player, name: string)
	count(player, "Rejected", name)
end

function Net.counters(player: Player): Counters
	local entry = counters[player]
	if not entry then
		return { Dropped = {}, Rejected = {} }
	end
	return { Dropped = table.clone(entry.Dropped), Rejected = table.clone(entry.Rejected) }
end

function Net.send(name: string, ...: any)
	local remote = spec(name, "Server")
	local target = instance(name)
	if remote.Kind == "Unreliable" then
		(target :: UnreliableRemoteEvent):FireServer(...)
	else
		(target :: RemoteEvent):FireServer(...)
	end
end

function Net.request(name: string, ...: any): (boolean, any)
	local remote = spec(name, "Server")
	if remote.Kind ~= "Function" then
		error("Net: remote " .. name .. " is not a function", 2)
	end
	local target = instance(name) :: RemoteFunction
	local thread = coroutine.running()
	local arguments = table.pack(...)
	local settled = false
	task.spawn(function()
		local results = table.pack(pcall(function()
			return target:InvokeServer(table.unpack(arguments, 1, arguments.n))
		end))
		if settled then
			return
		end
		settled = true
		if results[1] then
			task.defer(thread, results[2], results[3])
		else
			task.defer(thread, false, Net.Reason.Failed)
		end
	end)
	task.delay(Theme.RequestTimeoutSeconds, function()
		if not settled then
			settled = true
			task.defer(thread, false, Net.Reason.Timeout)
		end
	end)
	return coroutine.yield()
end

function Net.listen(name: string, handler: (...any) -> ()): RBXScriptConnection
	local remote = spec(name, "Client")
	local target = instance(name)
	if remote.Kind == "Unreliable" then
		return (target :: UnreliableRemoteEvent).OnClientEvent:Connect(handler)
	end
	return (target :: RemoteEvent).OnClientEvent:Connect(handler)
end

return Net
