--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local Formulas = require(Shared.Formulas)
local IndexBook = require(Shared.IndexBook)
local LiveConfig = require(Shared.LiveConfig)
local Log = require(Shared.Log)
local Net = require(Shared.Net)
local Signal = require(Shared.Signal)
local Types = require(Shared.Types)
local Balance = require(Shared.Config.Balance) :: any
local Districts = require(Shared.Config.Districts) :: any
local Eggs = require(Shared.Config.Eggs) :: any
local Events = require(Shared.Config.Events) :: any
local Finishes = require(Shared.Config.Finishes) :: any
local Homes = require(Shared.Config.Homes) :: any
local Monetization = require(Shared.Config.Monetization) :: any
local Pets = require(Shared.Config.Pets) :: any
local Rarities = require(Shared.Config.Rarities) :: any
local Vfx = require(Shared.Config.Vfx) :: any
local ActorService = require(script.Parent.ActorService)
local AdminService = require(script.Parent.AdminService)
local ClockService = require(script.Parent.ClockService)
local EconomyService = require(script.Parent.EconomyService)
local EggService = require(script.Parent.EggService)
local PetService = require(script.Parent.PetService)
local PolicyFlags = require(script.Parent.PolicyFlags)
local SettingsService = require(script.Parent.SettingsService)
local StateService = require(script.Parent.StateService)
local StatsService = require(script.Parent.StatsService)
local UpgradeService = require(script.Parent.UpgradeService)

local IncubatorService = {}

type Actor = Types.Actor
type Entry = Types.IncubatorEntry
export type Roll = { Pet: string, Finish: string, Size: string, Paid: Types.PaidMark, Luck: number, Bought: number }
export type Hatch = {
	Uid: string,
	Pet: string,
	Finish: string,
	Size: string,
	Paid: Types.PaidMark,
	New: boolean,
	Egg: string,
	Slot: string?,
	Income: number,
	Incubator: number,
}

local TAG = "IncubatorService"
local PERCENT = 100
local CHECK_SECONDS: number = 1 / Balance.HatchCheckHz
local PLAIN_KINDS = { day = true, night = true }
local RARE_ORDER: number = Rarities.ById.Rare.Order
local LEGENDARY_ORDER: number = Rarities.ById.Legendary.Order
local LONG_REVEAL_ORDER: number = Rarities.ById[Balance.HatchRevealLongFromRarity].Order
local ANNOUNCE_ORDER: number = Rarities.ById[Balance.HatchAnnounceFromRarity].Order
local BEAM_ORDER: number = Rarities.ById[Vfx.SkyBeam.FromRarity].Order

local nextRevealAt: { [number]: number } = {}
local connections: { any } = {}
local rng = Random.new()
local elapsed = 0

IncubatorService.Hatched = Signal.new() :: Signal.Signal<Actor, Hatch>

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

local function boostActive(actor: Actor, kind: string): boolean
	return (data(actor).Boosts[kind] or 0) > 0
end

function IncubatorService.slotCount(actor: Actor): number
	return tierRow(actor).Incubators
		+ (if EconomyService.hasPass(actor, "incubators") then Balance.PassExtraIncubators else 0)
		+ (if EconomyService.isMember(actor) then Monetization.Subscription.ExtraIncubators else 0)
end

function IncubatorService.ensureSlots(actor: Actor)
	local list = data(actor).Incubators
	local wanted = IncubatorService.slotCount(actor)
	if #list >= wanted then
		return
	end
	local grown = table.clone(list)
	for _ = #grown + 1, wanted do
		table.insert(grown, false)
	end
	StateService.set(actor, { "Incubators" }, grown)
end

function IncubatorService.luck(actor: Actor): (number, number, number)
	return Formulas.luck({
		charmPercent = UpgradeService.value(actor, "lucky_charm"),
		indexPercent = IndexBook.bonusPercent(data(actor).IndexClaimed, "luck"),
		rank = data(actor).Rank,
		luckyHatcher = EconomyService.hasPass(actor, "lucky_hatcher"),
		potion = boostActive(actor, "potion_luck"),
		luckBoost = boostActive(actor, "luck_boost"),
		luckyHour = StateService.getWorld({ "Boosts", "lucky_hour" }) == true,
		globalBonus = LiveConfig.get("GlobalLuckBonus"),
		restricted = PolicyFlags.isRestricted(actor),
	})
end

function IncubatorService.duration(actor: Actor, eggId: string): number
	local seconds = Eggs.ById[eggId].HatchSeconds * (1 - UpgradeService.value(actor, "hatch_speed") / PERCENT)
	if EconomyService.hasPass(actor, "fast_hatch") then
		seconds *= Balance.FastHatchFactor
	end
	if StateService.getWorld({ "Weather" }) == "rain" then
		seconds *= 1 - Events.RainHatchSpeedBonus
	end
	return seconds
end

local function isFirstHatch(actor: Actor): boolean
	if (data(actor).Stats.eggs_hatched or 0) > 0 then
		return false
	end
	for _, entry in data(actor).Incubators do
		if entry then
			return false
		end
	end
	return true
end

function IncubatorService.isReady(entry: Entry | boolean, now: number?): boolean
	if type(entry) ~= "table" then
		return false
	end
	return (now or ClockService.now()) >= entry.StartedAt + entry.Duration
end

local function freeIndex(actor: Actor): number?
	local count = IncubatorService.slotCount(actor)
	for index, entry in data(actor).Incubators do
		if entry == false and index <= count then
			return index
		end
	end
	return nil
end

local function publish(actor: Actor)
	if not ActorService.isActive(actor) then
		return
	end
	local list = {}
	for index, entry in data(actor).Incubators do
		list[index] = if type(entry) == "table"
			then { EggId = entry.EggId, StartedAt = entry.StartedAt, Duration = entry.Duration }
			else false
	end
	StateService.setPublic(actor, { "Incubators" }, list)
end

local function setEntry(actor: Actor, index: number, entry: Entry | boolean)
	StateService.set(actor, { "Incubators", index }, entry)
	publish(actor)
end

-- After a pass or the membership ends, empty incubators past the new count go; one still hatching stays until it is done.
function IncubatorService.fitSlots(actor: Actor): boolean
	local list = data(actor).Incubators
	local wanted = IncubatorService.slotCount(actor)
	if #list < wanted then
		IncubatorService.ensureSlots(actor)
		publish(actor)
		IncubatorService.autoFill(actor)
		return true
	end
	local trimmed = table.clone(list)
	while #trimmed > wanted and trimmed[#trimmed] == false do
		table.remove(trimmed)
	end
	if #trimmed == #list then
		return false
	end
	StateService.set(actor, { "Incubators" }, trimmed)
	publish(actor)
	return true
end

-- Seconds left on the incubating egg that needs longest, or nil when none is running.
function IncubatorService.longestLeft(actor: Actor): number?
	local now = ClockService.now()
	local longest: number? = nil
	for _, entry in data(actor).Incubators do
		if type(entry) == "table" then
			local left = entry.StartedAt + entry.Duration - now
			if left > 0 and (longest == nil or left > longest) then
				longest = left
			end
		end
	end
	return longest
end

-- Hatch Now: every running egg with at most `maxSeconds` left (zero means any) is made ready. Returns how many.
function IncubatorService.finishWithin(actor: Actor, maxSeconds: number): number
	local now = ClockService.now()
	local count = 0
	for index, entry in data(actor).Incubators do
		if type(entry) == "table" then
			local left = entry.StartedAt + entry.Duration - now
			if left > 0 and (maxSeconds == 0 or left <= maxSeconds) then
				local done = table.clone(entry)
				done.Duration = math.max(0, now - entry.StartedAt)
				setEntry(actor, index, done)
				count += 1
			end
		end
	end
	return count
end

function IncubatorService.incubate(actor: Actor, eggId: string, index: number?): (boolean, string)
	if not Eggs.ById[eggId] then
		return false, Net.Reason.NotFound
	end
	local slot = index or freeIndex(actor)
	if not slot then
		return false, Net.Reason.Full
	end
	if slot > IncubatorService.slotCount(actor) then
		return false, Net.Reason.NotAllowed
	end
	if data(actor).Incubators[slot] ~= false then
		return false, Net.Reason.Busy
	end
	local first = isFirstHatch(actor)
	local taken, paid = EggService.take(actor, eggId, not PolicyFlags.isRestricted(actor))
	if not taken then
		return false, Net.Reason.NotFound
	end
	setEntry(actor, slot, {
		EggId = eggId,
		Paid = paid,
		StartedAt = ClockService.now(),
		Duration = if first then 0 else IncubatorService.duration(actor, eggId),
	})
	return true, Net.Reason.Ok
end

local function priority(eggId: string): (number, number)
	local egg = Eggs.ById[eggId]
	local special = if PLAIN_KINDS[egg.Kind] then 0 else 1
	local district = Districts.ById[egg.District]
	return special, if district then district.Order else 0
end

function IncubatorService.autoOrder(actor: Actor): { string }
	local restricted = PolicyFlags.isRestricted(actor)
	local list = {}
	for eggId, count in data(actor).Eggs do
		if Eggs.ById[eggId] and (count.Free > 0 or (count.Paid > 0 and not restricted)) then
			table.insert(list, eggId)
		end
	end
	table.sort(list, function(a, b)
		local specialA, orderA = priority(a)
		local specialB, orderB = priority(b)
		if specialA ~= specialB then
			return specialA > specialB
		end
		if orderA ~= orderB then
			return orderA > orderB
		end
		return a < b
	end)
	return list
end

function IncubatorService.autoFill(actor: Actor)
	if not actor.Data or SettingsService.get(actor, "AutoIncubate") == false then
		return
	end
	IncubatorService.ensureSlots(actor)
	while freeIndex(actor) do
		local order = IncubatorService.autoOrder(actor)
		if #order == 0 or not IncubatorService.incubate(actor, order[1]) then
			return
		end
	end
end

function IncubatorService.roll(actor: Actor, eggId: string, paidEgg: boolean): Roll
	local total, bought = IncubatorService.luck(actor)
	local effective = Formulas.effectiveLuck(eggId, total)
	local paid: Types.PaidMark = if paidEgg then "egg" elseif bought > 0 then "luck" else "none"
	return {
		Pet = Formulas.rollPet(eggId, total, rng),
		Finish = Formulas.rollFinish(effective, rng),
		Size = Formulas.rollSize(effective, rng),
		Paid = paid,
		Luck = total,
		Bought = bought,
	}
end

export type Details = {
	Egg: string,
	Luck: number,
	Rows: { { Pet: string, Percent: number } },
	Finish: { { Id: string, Percent: number } },
	Size: { { Id: string, Percent: number } },
	PetOddsFixed: boolean,
	Locked: boolean,
}

local function variantList(rows: { any }, chances: { [string]: number }): { { Id: string, Percent: number } }
	local list = {}
	for index = 2, #rows do
		table.insert(list, { Id = rows[index].Id, Percent = chances[rows[index].Id] })
	end
	return list
end

-- The odds a player sees are worked out here with that player's own luck, so the table never promises more than the roll gives.
function IncubatorService.details(actor: Actor, eggId: string): Details?
	local egg = Eggs.ById[eggId]
	if not egg then
		return nil
	end
	local total = IncubatorService.luck(actor)
	local effective, percents = Formulas.adjustedOdds(eggId, total)
	local rows = {}
	for _, entry in percents do
		table.insert(rows, { Pet = entry.pet, Percent = entry.percent })
	end
	return {
		Egg = eggId,
		Luck = total,
		Rows = rows,
		Finish = variantList(Finishes.Finishes, Formulas.finishChances(effective)),
		Size = variantList(Finishes.Sizes, Formulas.sizeChances(effective)),
		PetOddsFixed = not Formulas.luckChangesPetOdds(eggId),
		Locked = egg.Paid == true and PolicyFlags.isRestricted(actor),
	}
end

local function revealSeconds(petId: string): number
	local order = Rarities.ById[Pets.ById[petId].Rarity].Order
	return if order >= LONG_REVEAL_ORDER then Balance.HatchRevealLongSeconds else Balance.HatchRevealSeconds
end

local function notify(actor: Actor, key: string, values: { [string]: any }?)
	if actor.Player then
		Net.fire("Notice", actor.Player, key, values)
	end
end

function IncubatorService.reveal(actor: Actor, index: number, forced: Roll?): (boolean, any)
	local entry = data(actor).Incubators[index]
	if type(entry) ~= "table" then
		return false, Net.Reason.Empty
	end
	if not IncubatorService.isReady(entry) then
		return false, Net.Reason.NotReady
	end
	if entry.Paid and PolicyFlags.isRestricted(actor) then
		return false, Net.Reason.NotAllowed
	end
	if not PetService.hasRoom(actor) then
		notify(actor, "Hatch.StorageFull")
		return false, Net.Reason.Full
	end
	local egg = Eggs.ById[entry.EggId]
	local roll = forced or IncubatorService.roll(actor, entry.EggId, entry.Paid)
	local uid = PetService.add(actor, {
		Id = roll.Pet,
		Finish = roll.Finish,
		Size = roll.Size,
		Auras = {},
		Favorite = false,
		Bonded = false,
		Paid = roll.Paid,
		Origin = "hatched",
		HatchedAt = ClockService.now(),
		Slot = nil,
	}) :: string
	setEntry(actor, index, false)
	local isNew = PetService.addToIndex(actor, roll.Pet)
	if not entry.Paid then
		PetService.raiseReach(actor, egg.District)
	end
	local rarityOrder = Rarities.ById[Pets.ById[roll.Pet].Rarity].Order
	StatsService.add(actor, "eggs_hatched")
	if egg.Kind == "night" then
		StatsService.add(actor, "night_eggs_hatched")
	end
	if rarityOrder >= RARE_ORDER then
		StatsService.add(actor, "rare_plus_hatched")
	end
	if rarityOrder >= LEGENDARY_ORDER then
		StatsService.add(actor, "legendary_plus_hatched")
	end
	local record = PetService.get(actor, uid) :: Types.PetRecord
	local hatch: Hatch = {
		Uid = uid,
		Pet = roll.Pet,
		Finish = roll.Finish,
		Size = roll.Size,
		Paid = roll.Paid,
		New = isNew,
		Egg = entry.EggId,
		Slot = if record.Slot then `{record.Slot.Kind}_{record.Slot.Index}` else nil,
		Income = PetService.income(actor, record) * EconomyService.multiplier(actor),
		Incubator = index,
	}
	nextRevealAt[actor.UserId] = os.clock() + revealSeconds(roll.Pet)
	if actor.Player then
		Net.fire("Hatched", actor.Player, hatch)
	end
	if rarityOrder >= ANNOUNCE_ORDER then
		-- The strip's feed carries server notices; the hatcher has the reveal card and is skipped.
		local pet = Pets.ById[roll.Pet]
		for _, player in Players:GetPlayers() do
			if player ~= actor.Player then
				Net.fire("Feed", player, "Hatch.Announce", { player = actor.Name, rarity = pet.Rarity, pet = pet.Name })
			end
		end
	end
	if rarityOrder >= BEAM_ORDER then
		Net.fireAll("SkyBeam", actor.UserId, index, Pets.ById[roll.Pet].Rarity)
	end
	IncubatorService.Hatched:Fire(actor, hatch)
	Log.info(TAG, "%s hatched %s (%s, %s, %s)", actor.Name, roll.Pet, roll.Finish, roll.Size, roll.Paid)
	IncubatorService.autoFill(actor)
	return true, hatch
end

local function onPlot(actor: Actor): boolean
	local position = actor:getPosition()
	return position ~= nil and EggService.onOwnPlot(actor, position)
end

function IncubatorService.hatch(actor: Actor, index: number): (boolean, any)
	if not onPlot(actor) then
		notify(actor, "Hatch.GoHome")
		return false, Net.Reason.TooFar
	end
	return IncubatorService.reveal(actor, index)
end

local function firstReady(actor: Actor): number?
	local now = ClockService.now()
	local best: number? = nil
	local bestAt = math.huge
	local restricted = PolicyFlags.isRestricted(actor)
	for index, entry in data(actor).Incubators do
		if type(entry) == "table" and IncubatorService.isReady(entry, now) and not (entry.Paid and restricted) then
			local at = entry.StartedAt + entry.Duration
			if at < bestAt then
				best, bestAt = index, at
			end
		end
	end
	return best
end

local function step(dt: number)
	elapsed += dt
	if elapsed < CHECK_SECONDS then
		return
	end
	elapsed = 0
	local now = os.clock()
	for _, actor in ActorService.all() do
		if
			actor.Data
			and now >= (nextRevealAt[actor.UserId] or 0)
			and SettingsService.get(actor, "AutoHatch") ~= false
			and onPlot(actor)
			and PetService.hasRoom(actor)
		then
			local index = firstReady(actor)
			if index then
				IncubatorService.reveal(actor, index)
			end
		end
	end
end

local function registerCommands()
	AdminService.register("incubators", function(arguments, caller)
		local actor = AdminService.target(arguments, caller)
		local now = ClockService.now()
		local list = {}
		for index, entry in data(actor).Incubators do
			if type(entry) == "table" then
				list[index] = {
					EggId = entry.EggId,
					Paid = entry.Paid,
					Left = math.max(0, entry.StartedAt + entry.Duration - now),
					Duration = entry.Duration,
				}
			else
				list[index] = false
			end
		end
		local total, bought, free = IncubatorService.luck(actor)
		return { Slots = list, Count = IncubatorService.slotCount(actor), Luck = total, Bought = bought, Free = free }
	end)
	AdminService.register("incubate", function(arguments, caller)
		local actor = AdminService.target(arguments, caller)
		local ok, reason = IncubatorService.incubate(actor, arguments.Id, arguments.Index)
		return { Ok = ok, Reason = reason }
	end)
	AdminService.register("finishIncubators", function(arguments, caller)
		local actor = AdminService.target(arguments, caller)
		for index, entry in data(actor).Incubators do
			if type(entry) == "table" then
				local copy = table.clone(entry)
				copy.Duration = 0
				setEntry(actor, index, copy)
			end
		end
		return true
	end)
	AdminService.register("forceHatch", function(arguments, caller)
		local actor = AdminService.target(arguments, caller)
		local index = arguments.Index or firstReady(actor)
		if not index then
			return { Ok = false, Reason = Net.Reason.Empty }
		end
		local entry = data(actor).Incubators[index]
		local forced: Roll? = nil
		if arguments.Pet and type(entry) == "table" then
			if not Pets.ById[arguments.Pet] then
				error("no pet named " .. tostring(arguments.Pet), 0)
			end
			forced = {
				Pet = arguments.Pet,
				Finish = arguments.Finish or "Normal",
				Size = arguments.Size or "Regular",
				Paid = if entry.Paid then "egg" else "none",
				Luck = 1,
				Bought = 0,
			}
		end
		local ok, result = IncubatorService.reveal(actor, index, forced)
		return { Ok = ok, Result = result }
	end, true)
	AdminService.register("eggDetails", function(arguments, caller)
		return IncubatorService.details(AdminService.target(arguments, caller), arguments.Id)
	end)
	AdminService.register("rollEgg", function(arguments, caller)
		local actor = AdminService.target(arguments, caller)
		return IncubatorService.roll(actor, arguments.Id, false)
	end)
end

function IncubatorService.init()
	registerCommands()
end

function IncubatorService.start()
	local function join(actor: Actor)
		if actor.Data then
			IncubatorService.ensureSlots(actor)
			publish(actor)
			IncubatorService.autoFill(actor)
		end
	end
	table.insert(connections, ActorService.Added:Connect(join))
	for _, actor in ActorService.all() do
		join(actor)
	end
	table.insert(connections, ActorService.Removing:Connect(function(actor: Actor)
		nextRevealAt[actor.UserId] = nil
	end))
	table.insert(connections, EggService.InventoryChanged:Connect(IncubatorService.autoFill))
	table.insert(connections, SettingsService.Changed:Connect(function(actor: Actor, name: string)
		if name == "AutoIncubate" then
			IncubatorService.autoFill(actor)
		end
	end))

	Net.on("IncubateEgg", function(player: Player, eggId: string, index: number?)
		local actor = ActorService.get(player)
		if not actor or not actor.Data then
			return false, Net.Reason.NotReady
		end
		return IncubatorService.incubate(actor, eggId, index)
	end)
	Net.on("HatchEgg", function(player: Player, index: number)
		local actor = ActorService.get(player)
		if not actor or not actor.Data then
			return false, Net.Reason.NotReady
		end
		return IncubatorService.hatch(actor, index)
	end)
	Net.on("EggDetails", function(player: Player, eggId: string)
		local actor = ActorService.get(player)
		if not actor or not actor.Data then
			return false, Net.Reason.NotReady
		end
		local details = IncubatorService.details(actor, eggId)
		if not details then
			return false, Net.Reason.NotFound
		end
		return true, details
	end)

	table.insert(connections, RunService.Heartbeat:Connect(step))
end

function IncubatorService.stop()
	for _, connection in connections do
		connection:Disconnect()
	end
	table.clear(connections)
end

return IncubatorService
