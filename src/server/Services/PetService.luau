--!strict
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local Formulas = require(Shared.Formulas)
local Fuse = require(Shared.Fuse)
local Net = require(Shared.Net)
local RankRules = require(Shared.RankRules)
local Signal = require(Shared.Signal)
local Types = require(Shared.Types)
local WeatherRules = require(Shared.WeatherRules)
local Balance = require(Shared.Config.Balance) :: any
local Districts = require(Shared.Config.Districts) :: any
local Finishes = require(Shared.Config.Finishes) :: any
local Homes = require(Shared.Config.Homes) :: any
local Monetization = require(Shared.Config.Monetization) :: any
local Pets = require(Shared.Config.Pets) :: any
local ActorService = require(script.Parent.ActorService)
local AdminService = require(script.Parent.AdminService)
local ClockService = require(script.Parent.ClockService)
local EconomyService = require(script.Parent.EconomyService)
local PolicyFlags = require(script.Parent.PolicyFlags)
local StateService = require(script.Parent.StateService)
local StatsService = require(script.Parent.StatsService)

local PetService = {}

type Actor = Types.Actor
type PetRecord = Types.PetRecord
export type SlotKind = "interior" | "showcase"

local UID_LENGTH = 12
local INCOME_PATH = { "Session", "Income" }
local MULTIPLIER_PATH = { "Session", "Multiplier" }
local SLOTS_PUBLIC = { "Slots" }
local FOLLOWERS_PUBLIC = { "Followers" }
local FOLLOWERS_PATH = { "Followers" }
local FOLLOWER_CAP_PATH = { "Session", "FollowerCap" }
local ENTOURAGE_PASS = "entourage"
local FUSE_NOTICES: { [string]: string } = {
	favorite = "Pets.Favorite",
	bonded = "Pets.Bonded",
	mismatch = "Pets.FuseMismatch",
	top = "Pets.FuseTop",
}

local connections: { any } = {}
local away: { [number]: { [string]: boolean } } = {}
local elapsed = 0

PetService.Added = Signal.new() :: Signal.Signal<Actor, string>
PetService.Changed = Signal.new() :: Signal.Signal<Actor>
PetService.IndexChanged = Signal.new() :: Signal.Signal<Actor>

local function data(actor: Actor): Types.PlayerData
	return actor.Data :: Types.PlayerData
end

local function tierRow(actor: Actor): any
	local tier = data(actor).Home.Tier
	for _, row in Homes.Tiers do
		if row.Tier == tier then
			return row
		end
	end
	return Homes.Tiers[1]
end

local function slotKey(kind: string, index: number): string
	return `{kind}_{index}`
end

function PetService.newUid(): string
	local guid = string.gsub(HttpService:GenerateGUID(false), "-", "")
	return string.lower(string.sub(guid, 1, UID_LENGTH))
end

function PetService.get(actor: Actor, uid: string): PetRecord?
	return data(actor).Pets[uid]
end

-- A pet being carried by a snatcher is still the owner's until it reaches the snatcher's gate, so a crash or a leave never loses it.
function PetService.isAway(actor: Actor, uid: string): boolean
	local set = away[actor.UserId]
	return set ~= nil and set[uid] == true
end

function PetService.slotCount(actor: Actor, kind: SlotKind): number
	local row = tierRow(actor)
	if kind == "interior" then
		return row.InteriorSlots
	end
	return row.ShowcaseSlots + (data(actor).Home.ExtraStands or 0)
end

function PetService.storageCap(actor: Actor): number
	return Balance.PetStorageBase + data(actor).PetStorageExtra
end

function PetService.storageCount(actor: Actor): number
	local count = 0
	for _, record in data(actor).Pets do
		if record.Slot == nil then
			count += 1
		end
	end
	return count
end

function PetService.occupant(actor: Actor, kind: SlotKind, index: number): string?
	for uid, record in data(actor).Pets do
		local slot = record.Slot
		if slot and slot.Kind == kind and slot.Index == index then
			return uid
		end
	end
	return nil
end

function PetService.freeSlot(actor: Actor, kind: SlotKind): number?
	local taken: { [number]: boolean } = {}
	for _, record in data(actor).Pets do
		local slot = record.Slot
		if slot and slot.Kind == kind then
			taken[slot.Index] = true
		end
	end
	for index = 1, PetService.slotCount(actor, kind) do
		if not taken[index] then
			return index
		end
	end
	return nil
end

function PetService.hasRoom(actor: Actor): boolean
	return PetService.freeSlot(actor, "interior") ~= nil or PetService.storageCount(actor) < PetService.storageCap(actor)
end

function PetService.income(actor: Actor, record: PetRecord): number
	local onShowcase = record.Slot ~= nil and record.Slot.Kind == "showcase"
	return Formulas.petIncome(record.Id, data(actor).Reach, record.Finish, record.Size, record.Auras, onShowcase)
end

function PetService.incomePerSecond(actor: Actor, lasting: boolean?): number
	local sum = 0
	for uid, record in data(actor).Pets do
		if record.Slot and not PetService.isAway(actor, uid) then
			sum += PetService.income(actor, record)
		end
	end
	return sum * EconomyService.multiplier(actor, lasting)
end

function PetService.sellPrice(actor: Actor, record: PetRecord): number
	local income = Formulas.petIncome(record.Id, data(actor).Reach, record.Finish, record.Size, record.Auras, false)
	return Formulas.petSellPrice(income, EconomyService.multiplier(actor))
end

function PetService.followerCap(actor: Actor): number
	return Balance.FollowerSlotsBase
		+ (if EconomyService.hasPass(actor, ENTOURAGE_PASS) then Balance.PassExtraFollowers else 0)
		+ (if EconomyService.isMember(actor) then Monetization.Subscription.ExtraFollowers else 0)
end

-- A lapsed pass or a pet that left keeps no follower past the cap or without a record.
local function validFollowers(actor: Actor): { string }
	local list: { string } = {}
	local seen: { [string]: boolean } = {}
	local cap = PetService.followerCap(actor)
	for _, uid in data(actor).Followers do
		if #list < cap and not seen[uid] and data(actor).Pets[uid] and not PetService.isAway(actor, uid) then
			seen[uid] = true
			table.insert(list, uid)
		end
	end
	return list
end

local function sameList(a: { string }, b: { string }): boolean
	if #a ~= #b then
		return false
	end
	for index, value in a do
		if b[index] ~= value then
			return false
		end
	end
	return true
end

local function publishFollowers(actor: Actor)
	local list = validFollowers(actor)
	if not sameList(list, data(actor).Followers) then
		StateService.set(actor, FOLLOWERS_PATH, list)
	end
	local cap = PetService.followerCap(actor)
	if StateService.get(actor, FOLLOWER_CAP_PATH) ~= cap then
		StateService.set(actor, FOLLOWER_CAP_PATH, cap)
	end
	if not ActorService.isActive(actor) then
		return
	end
	local shown = {}
	for _, uid in list do
		local record = data(actor).Pets[uid]
		table.insert(shown, { Uid = uid, Id = record.Id, Finish = record.Finish, Size = record.Size, Auras = table.clone(record.Auras) })
	end
	StateService.setPublic(actor, FOLLOWERS_PUBLIC, shown)
end

-- What a visitor's stand label shows: "bonded" is never snatchable; "luck" is, when the visitor may trade paid items too.
local function noSnatch(actor: Actor, record: PetRecord): string?
	if record.Bonded or record.Paid == "egg" then
		return "bonded"
	elseif record.Paid == "luck" then
		return if PolicyFlags.canTrade(actor) then "luck" else "bonded"
	end
	return nil
end

local function publish(actor: Actor)
	publishFollowers(actor)
	local slots: { [string]: any } = {}
	for uid, record in data(actor).Pets do
		local slot = record.Slot
		if slot and not PetService.isAway(actor, uid) then
			slots[slotKey(slot.Kind, slot.Index)] = {
				Uid = uid,
				Id = record.Id,
				Finish = record.Finish,
				Size = record.Size,
				Auras = table.clone(record.Auras),
				Income = PetService.income(actor, record) * EconomyService.multiplier(actor),
				NoSnatch = noSnatch(actor, record),
			}
		end
	end
	if ActorService.isActive(actor) then
		StateService.setPublic(actor, SLOTS_PUBLIC, slots)
	end
	StateService.set(actor, INCOME_PATH, PetService.incomePerSecond(actor))
	StateService.set(actor, MULTIPLIER_PATH, EconomyService.multiplier(actor))
	PetService.Changed:Fire(actor)
end

function PetService.refresh(actor: Actor)
	publish(actor)
end

local function write(actor: Actor, uid: string, record: PetRecord?)
	StateService.set(actor, { "Pets", uid }, record)
end

local function withSlot(record: PetRecord, slot: Types.PetSlot?): PetRecord
	local copy = table.clone(record)
	copy.Auras = table.clone(record.Auras)
	copy.Slot = if slot then { Kind = slot.Kind, Index = slot.Index } else nil
	return copy
end

-- Returns whether the pet gained it, and the aura it replaced when it already held the most.
function PetService.addAura(actor: Actor, uid: string, auraId: string): (boolean, string?)
	local record = PetService.get(actor, uid)
	if not record then
		return false, nil
	end
	local list, replaced = WeatherRules.addAura(record.Auras, auraId, Finishes.Auras, Finishes.MaxAurasPerPet)
	if not list then
		return false, nil
	end
	local copy = withSlot(record, record.Slot)
	copy.Auras = list
	write(actor, uid, copy)
	publish(actor)
	if record.Slot and record.Slot.Kind == "showcase" then
		StatsService.add(actor, "auras_gained")
	end
	return true, replaced
end

function PetService.addToIndex(actor: Actor, petId: string): boolean
	if data(actor).Index[petId] then
		return false
	end
	StateService.set(actor, { "Index", petId }, true)
	StatsService.add(actor, "index_new")
	PetService.IndexChanged:Fire(actor)
	return true
end

function PetService.raiseReach(actor: Actor, districtId: string?)
	local district = districtId and Districts.ById[districtId]
	if district and district.Order > data(actor).Reach then
		StateService.set(actor, { "Reach" }, district.Order)
	end
end

-- `paid`: a pet that was bought arrives even past a full storage, because a purchase is never lost.
function PetService.add(actor: Actor, record: PetRecord, paid: boolean?): string?
	local interior = PetService.freeSlot(actor, "interior")
	local slot: Types.PetSlot? = nil
	if interior then
		slot = { Kind = "interior", Index = interior }
	elseif not paid and PetService.storageCount(actor) >= PetService.storageCap(actor) then
		return nil
	end
	local uid = PetService.newUid()
	while data(actor).Pets[uid] do
		uid = PetService.newUid()
	end
	write(actor, uid, withSlot(record, slot))
	publish(actor)
	PetService.Added:Fire(actor, uid)
	return uid
end

function PetService.setAway(actor: Actor, uid: string, on: boolean)
	local set = away[actor.UserId] or {}
	set[uid] = if on then true else nil
	away[actor.UserId] = if next(set) then set else nil
	if ActorService.isActive(actor) and actor.Data then
		publish(actor)
	end
end

-- Takes a record out of the owner's data for good; the caller hands it to someone else.
function PetService.take(actor: Actor, uid: string): PetRecord?
	local record = PetService.get(actor, uid)
	if not record then
		return nil
	end
	local set = away[actor.UserId]
	if set then
		set[uid] = nil
		away[actor.UserId] = if next(set) then set else nil
	end
	local followers = table.clone(data(actor).Followers)
	local at = table.find(followers, uid)
	if at then
		table.remove(followers, at)
		StateService.set(actor, FOLLOWERS_PATH, followers)
	end
	write(actor, uid, nil)
	publish(actor)
	return withSlot(record, nil)
end

-- Into storage, never a slot: a snatched pet waits for its new owner to place it.
function PetService.receive(actor: Actor, record: PetRecord): string?
	if PetService.storageCount(actor) >= PetService.storageCap(actor) then
		return nil
	end
	local uid = PetService.newUid()
	while data(actor).Pets[uid] do
		uid = PetService.newUid()
	end
	write(actor, uid, withSlot(record, nil))
	publish(actor)
	PetService.Added:Fire(actor, uid)
	return uid
end

function PetService.place(actor: Actor, uid: string, kind: SlotKind, index: number): (boolean, string)
	local record = PetService.get(actor, uid)
	if not record then
		return false, Net.Reason.NotFound
	end
	if kind ~= "interior" and kind ~= "showcase" then
		return false, Net.Reason.NotAllowed
	end
	if index < 1 or index > PetService.slotCount(actor, kind) then
		return false, Net.Reason.NotAllowed
	end
	local from = record.Slot
	if from and from.Kind == kind and from.Index == index then
		return true, Net.Reason.Ok
	end
	local other = PetService.occupant(actor, kind, index)
	if PetService.isAway(actor, uid) or (other and PetService.isAway(actor, other)) then
		return false, Net.Reason.Busy
	end
	if other then
		local otherRecord = PetService.get(actor, other) :: PetRecord
		write(actor, other, withSlot(otherRecord, from))
	end
	write(actor, uid, withSlot(record, { Kind = kind, Index = index }))
	publish(actor)
	return true, Net.Reason.Ok
end

function PetService.store(actor: Actor, uid: string): (boolean, string)
	local record = PetService.get(actor, uid)
	if not record then
		return false, Net.Reason.NotFound
	end
	if record.Slot == nil then
		return true, Net.Reason.Ok
	end
	if PetService.isAway(actor, uid) then
		return false, Net.Reason.Busy
	end
	if PetService.storageCount(actor) >= PetService.storageCap(actor) then
		return false, Net.Reason.Full
	end
	write(actor, uid, withSlot(record, nil))
	publish(actor)
	return true, Net.Reason.Ok
end

function PetService.favoriteCount(actor: Actor): number
	local count = 0
	for _, record in data(actor).Pets do
		if record.Favorite then
			count += 1
		end
	end
	return count
end

function PetService.favorite(actor: Actor, uid: string, on: boolean): (boolean, string)
	local record = PetService.get(actor, uid)
	if not record then
		return false, Net.Reason.NotFound
	end
	if on and not record.Favorite and PetService.favoriteCount(actor) >= RankRules.favoriteSlots(data(actor).Rank) then
		if actor.Player then
			Net.fire("Notice", actor.Player, "Pets.FavoritesFull", { count = RankRules.favoriteSlots(data(actor).Rank) })
		end
		return false, Net.Reason.Full
	end
	local copy = withSlot(record, record.Slot)
	copy.Favorite = on
	write(actor, uid, copy)
	return true, Net.Reason.Ok
end

local function notify(actor: Actor, key: string, values: { [string]: any }?)
	if actor.Player then
		Net.fire("Notice", actor.Player, key, values)
	end
end

function PetService.sell(actor: Actor, uids: { string }): (boolean, any)
	local seen: { [string]: boolean } = {}
	local total = 0
	for _, uid in uids do
		local record = PetService.get(actor, uid)
		if not record or seen[uid] then
			return false, Net.Reason.NotFound
		end
		if PetService.isAway(actor, uid) then
			return false, Net.Reason.Busy
		end
		if record.Bonded or record.Favorite then
			notify(actor, if record.Bonded then "Pets.Bonded" else "Pets.Favorite")
			return false, Net.Reason.NotAllowed
		end
		seen[uid] = true
		total += PetService.sellPrice(actor, record)
	end
	if #uids == 0 then
		return false, Net.Reason.BadArguments
	end
	local firstName = Pets.ById[(PetService.get(actor, uids[1]) :: PetRecord).Id].Name
	local followers = table.clone(data(actor).Followers)
	for index = #followers, 1, -1 do
		if seen[followers[index]] then
			table.remove(followers, index)
		end
	end
	StateService.set(actor, { "Followers" }, followers)
	for _, uid in uids do
		write(actor, uid, nil)
	end
	EconomyService.add(actor, "Cash", total, EconomyService.Kind.Gameplay, "pet_sale")
	publish(actor)
	if #uids == 1 then
		notify(actor, "Pets.SoldOne", { pet = firstName, price = total })
	else
		notify(actor, "Pets.Sold", { count = #uids, price = total })
	end
	return true, { Sold = #uids, Cash = total }
end

function PetService.setFollowers(actor: Actor, uids: { string }): (boolean, string)
	local seen: { [string]: boolean } = {}
	for _, uid in uids do
		if seen[uid] or not PetService.get(actor, uid) then
			return false, Net.Reason.NotFound
		end
		seen[uid] = true
	end
	if #uids > PetService.followerCap(actor) then
		return false, Net.Reason.Full
	end
	StateService.set(actor, FOLLOWERS_PATH, table.clone(uids))
	publishFollowers(actor)
	return true, Net.Reason.Ok
end

function PetService.fuse(actor: Actor, uids: { string }): (boolean, any)
	local records: { PetRecord } = {}
	local seen: { [string]: boolean } = {}
	for _, uid in uids do
		local record = PetService.get(actor, uid)
		if not record or seen[uid] then
			return false, Net.Reason.NotFound
		end
		if PetService.isAway(actor, uid) then
			return false, Net.Reason.Busy
		end
		seen[uid] = true
		table.insert(records, record)
	end
	local refusal = Fuse.check(records)
	if refusal then
		local key = FUSE_NOTICES[refusal]
		if key then
			notify(actor, key)
		end
		return false, Net.Reason.NotAllowed
	end
	local fused = Fuse.result(records, ClockService.now())
	-- The fused pet takes the first slot one of its sources held, so fusing placed pets never empties a stand.
	for _, record in records do
		if record.Slot then
			fused = withSlot(fused, record.Slot)
			break
		end
	end
	local uid = PetService.newUid()
	while data(actor).Pets[uid] do
		uid = PetService.newUid()
	end
	local followers = table.clone(data(actor).Followers)
	local followedAt: number? = nil
	for index = #followers, 1, -1 do
		if seen[followers[index]] then
			followedAt = index
			table.remove(followers, index)
		end
	end
	if followedAt then
		table.insert(followers, math.min(followedAt, #followers + 1), uid)
	end
	for _, source in uids do
		write(actor, source, nil)
	end
	write(actor, uid, fused)
	StateService.set(actor, FOLLOWERS_PATH, followers)
	StatsService.add(actor, "pets_fused")
	publish(actor)
	return true, {
		Uid = uid,
		Pet = fused.Id,
		Finish = fused.Finish,
		Size = fused.Size,
		From = records[1].Finish,
		Income = PetService.income(actor, fused) * EconomyService.multiplier(actor),
	}
end

local function tick(dt: number)
	elapsed += dt
	if elapsed < Balance.IncomeTickSeconds then
		return
	end
	local seconds = elapsed
	elapsed = 0
	for _, actor in ActorService.all() do
		if actor.Data then
			local rate = PetService.incomePerSecond(actor)
			if rate > 0 then
				EconomyService.addIncome(actor, rate * seconds)
			end
			if StateService.get(actor, INCOME_PATH) ~= rate then
				StateService.set(actor, INCOME_PATH, rate)
			end
			local multiplier = EconomyService.multiplier(actor)
			if StateService.get(actor, MULTIPLIER_PATH) ~= multiplier then
				StateService.set(actor, MULTIPLIER_PATH, multiplier)
			end
		end
	end
end

local function registerCommands()
	AdminService.register("pets", function(arguments, caller)
		local actor = AdminService.target(arguments, caller)
		local list = {}
		for uid, record in data(actor).Pets do
			table.insert(list, {
				Uid = uid,
				Id = record.Id,
				Finish = record.Finish,
				Size = record.Size,
				Paid = record.Paid,
				Slot = record.Slot and slotKey(record.Slot.Kind, record.Slot.Index) or nil,
				Income = PetService.income(actor, record),
			})
		end
		return {
			Pets = list,
			Storage = PetService.storageCount(actor),
			Cap = PetService.storageCap(actor),
			Income = PetService.incomePerSecond(actor),
			Reach = data(actor).Reach,
		}
	end)
	AdminService.register("givePet", function(arguments, caller)
		local actor = AdminService.target(arguments, caller)
		local petId = arguments.Id
		if not Pets.ById[petId] then
			error("no pet named " .. tostring(petId), 0)
		end
		local finish = arguments.Finish or Finishes.Finishes[1].Id
		local size = arguments.Size or Finishes.Sizes[1].Id
		-- An unknown finish or size is stored and then breaks every income publish for that player.
		for _, check in { { finish, Finishes.Finishes, "finish" }, { size, Finishes.Sizes, "size" } } do
			local known = false
			for _, row in check[2] do
				known = known or row.Id == check[1]
			end
			if not known then
				error(`no {check[3]} named {tostring(check[1])}`, 0)
			end
		end
		local uid = PetService.add(actor, {
			Id = petId,
			Finish = finish,
			Size = size,
			Auras = {},
			Favorite = false,
			Bonded = arguments.Bonded == true,
			Paid = if arguments.Paid == "egg" or arguments.Paid == "luck" then arguments.Paid else "none",
			Origin = "admin",
			HatchedAt = ClockService.now(),
			Slot = nil,
		})
		if uid then
			PetService.addToIndex(actor, petId)
		end
		return { Uid = uid }
	end, true)
	AdminService.register("setFollowers", function(arguments, caller)
		local actor = AdminService.target(arguments, caller)
		local ok, reason = PetService.setFollowers(actor, arguments.Uids or {})
		return { Ok = ok, Reason = reason }
	end)
	AdminService.register("fusePets", function(arguments, caller)
		local actor = AdminService.target(arguments, caller)
		local ok, result = PetService.fuse(actor, arguments.Uids or {})
		return { Ok = ok, Result = result }
	end)
	AdminService.register("placePet", function(arguments, caller)
		local actor = AdminService.target(arguments, caller)
		local ok, reason = PetService.place(actor, arguments.Uid, arguments.Kind, arguments.Index)
		return { Ok = ok, Reason = reason }
	end)
	AdminService.register("storePet", function(arguments, caller)
		local actor = AdminService.target(arguments, caller)
		local ok, reason = PetService.store(actor, arguments.Uid)
		return { Ok = ok, Reason = reason }
	end)
end

function PetService.init()
	registerCommands()
end

function PetService.start()
	table.insert(connections, ActorService.Added:Connect(function(actor: Actor)
		if actor.Data then
			publish(actor)
		end
	end))
	table.insert(connections, ActorService.Removing:Connect(function(actor: Actor)
		away[actor.UserId] = nil
	end))
	table.insert(connections, PolicyFlags.Changed:Connect(function(actor: Actor)
		if actor.Data and ActorService.isActive(actor) then
			publish(actor)
		end
	end))
	for _, actor in ActorService.all() do
		if actor.Data then
			publish(actor)
		end
	end

	local function on(name: string, handler: (actor: Actor, ...any) -> (boolean, any))
		Net.on(name, function(player: Player, ...: any)
			local actor = ActorService.get(player)
			if not actor or not actor.Data then
				return false, Net.Reason.NotReady
			end
			return handler(actor, ...)
		end)
	end
	on("PlacePet", PetService.place)
	on("StorePet", PetService.store)
	on("SellPets", PetService.sell)
	on("FavoritePet", PetService.favorite)
	on("FusePets", PetService.fuse)
	on("SetFollowers", PetService.setFollowers)

	table.insert(connections, RunService.Heartbeat:Connect(tick))
end

function PetService.stop()
	for _, connection in connections do
		connection:Disconnect()
	end
	table.clear(connections)
end

return PetService
