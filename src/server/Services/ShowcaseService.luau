--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local Formulas = require(Shared.Formulas)
local Log = require(Shared.Log)
local Net = require(Shared.Net)
local Signal = require(Shared.Signal)
local Snatch = require(Shared.Snatch)
local Types = require(Shared.Types)
local Pets = require(Shared.Config.Pets) :: any
local Rarities = require(Shared.Config.Rarities) :: any
local Showcase = require(Shared.Config.Showcase) :: any
local ActorService = require(script.Parent.ActorService)
local AdminService = require(script.Parent.AdminService)
local ClockService = require(script.Parent.ClockService)
local EconomyService = require(script.Parent.EconomyService)
local EggService = require(script.Parent.EggService)
local PetService = require(script.Parent.PetService)
local PlotService = require(script.Parent.PlotService)
local PolicyFlags = require(script.Parent.PolicyFlags)
local ResidentService = require(script.Parent.ResidentService)
local SprintService = require(script.Parent.SprintService)
local StateService = require(script.Parent.StateService)
local StatsService = require(script.Parent.StatsService)
local VehicleService = require(script.Parent.VehicleService)

local ShowcaseService = {}

type Actor = Types.Actor
type PetLook = { Id: string, Finish: string, Size: string, Auras: { string } }
type StandPet = { Uid: string, Id: string, Finish: string, Size: string, Auras: { string }, Bonded: boolean, Paid: string }
type Channel = { Plot: number, Slot: number, StartedAt: number, Seconds: number, Revenge: boolean }
type Carry = {
	Plot: number,
	Slot: number,
	OwnerId: number,
	Uid: string,
	Pet: PetLook,
	Resident: string?,
	StartedAt: number,
}
type Lock = { Until: number, ReadyAt: number }
export type Target = { Kind: string, Key: string, Position: Vector3, hit: (bonker: Actor) -> () }
export type BonkKind = { Name: string, find: (bonker: Actor, at: Vector3, range: number) -> { Target } }

local TAG = "ShowcaseService"
local RULES = Showcase.Rules
local PLAY = Showcase.Play
local WORLD_PATH = "Showcase"
local CARRYING_PATH = { "Session", "Carrying" }
local SNATCH_PATH = { "Session", "Snatch" }
local REVENGE_PATH = { "Session", "Revenge" }
local LOCK_READY_PATH = { "Session", "GateLockReady" }
local SHOWCASE = "showcase"
local SECONDS_PER_MINUTE = 60
local TICK_SECONDS: number = 1 / PLAY.TickHz
local STAND_REACH: number = PLAY.StandRangeStuds + PLAY.RangeSlackStuds
local BONK_REACH: number = RULES.BonkRangeStuds + PLAY.BonkRangeSlackStuds

local channels: { [number]: Channel } = {}
local carries: { [number]: Carry } = {}
local safe: { [number]: { [number]: number } } = {}
local locks: { [number]: Lock } = {}
local snatchReady: { [number]: number } = {}
local bonkReady: { [number]: number } = {}
local revenge: { [number]: { Snatcher: number, Until: number } } = {}
local bonkKinds: { BonkKind } = {}
local connections: { RBXScriptConnection } = {}
local elapsed = 0

ShowcaseService.Snatched = Signal.new() :: Signal.Signal<Actor, string>
ShowcaseService.Scored = Signal.new() :: Signal.Signal<Actor, string>
ShowcaseService.Saved = Signal.new() :: Signal.Signal<Actor, string>

local function data(actor: Actor): Types.PlayerData
	return actor.Data :: Types.PlayerData
end

local function notify(actor: Actor?, key: string, values: { [string]: any }?)
	if actor and actor.Player then
		Net.fire("Notice", actor.Player, key, values)
	end
end

local function nameOf(actor: Actor): string
	return if actor.Player then actor.Player.DisplayName else actor.Name
end

local function petName(id: string): string
	local row = Pets.ById[id]
	return if row then row.Name else id
end

local function plotKey(plot: number): string
	return tostring(plot)
end

local function standOf(plot: number, slot: number): Model?
	local home = PlotService.homeOf(plot)
	if not home then
		return nil
	end
	for _, item in home:GetDescendants() do
		if item.Name == "Stand" and item:IsA("Model") and item:GetAttribute("Slot") == slot then
			return item
		end
	end
	return nil
end

local function standPosition(plot: number, slot: number): Vector3?
	local stand = standOf(plot, slot)
	return if stand then stand:GetPivot().Position else nil
end

local function within(actor: Actor, point: Vector3, reach: number): boolean
	local position = actor:getPosition()
	if not position then
		return false
	end
	local offset = position - point
	return Vector3.new(offset.X, 0, offset.Z).Magnitude <= reach
end

local function seated(actor: Actor): boolean
	local player = actor.Player
	local humanoid = player and player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	return humanoid ~= nil and humanoid.SeatPart ~= nil
end

function ShowcaseService.petAt(plot: number, slot: number): StandPet?
	local owner = PlotService.ownerOf(plot)
	if owner then
		local uid = PetService.occupant(owner, SHOWCASE, slot)
		local record = uid and PetService.get(owner, uid)
		if not uid or not record or PetService.isAway(owner, uid) then
			return nil
		end
		return { Uid = uid, Id = record.Id, Finish = record.Finish, Size = record.Size, Auras = table.clone(record.Auras), Bonded = record.Bonded, Paid = record.Paid }
	end
	local pet = ResidentService.pet(plot, slot)
	if not pet then
		return nil
	end
	return { Uid = pet.Uid, Id = pet.Id, Finish = pet.Finish, Size = pet.Size, Auras = table.clone(pet.Auras), Bonded = false, Paid = "none" }
end

function ShowcaseService.isLocked(plot: number): boolean
	local owner = PlotService.ownerOf(plot)
	if owner then
		local lock = locks[owner.UserId]
		return lock ~= nil and lock.Until > ClockService.now()
	end
	return ResidentService.at(plot) ~= nil and not ResidentService.isOpen(plot)
end

local function party(actor: Actor): Snatch.Party
	return {
		Resident = false,
		UserId = actor.UserId,
		Role = data(actor).Role,
		TradingAllowed = PolicyFlags.canTrade(actor),
		PlaytimeSeconds = data(actor).PlaytimeSeconds,
	}
end

local function safeUntil(plot: number, slot: number): number?
	local map = safe[plot]
	return map and map[slot]
end

local function publishSafe(plot: number)
	local shown: { [string]: number } = {}
	for slot, untilTime in safe[plot] or {} do
		shown[tostring(slot)] = untilTime
	end
	StateService.setWorld({ WORLD_PATH, plotKey(plot), "Safe" }, shown)
end

local function setSafe(plot: number, slot: number, untilTime: number)
	local map = safe[plot] or {}
	map[slot] = untilTime
	safe[plot] = map
	publishSafe(plot)
end

local function publishLock(actor: Actor)
	local plot = PlotService.plotOf(actor)
	local lock = locks[actor.UserId]
	if plot then
		StateService.setWorld({ WORLD_PATH, plotKey(plot), "Lock" }, if lock then { Until = lock.Until, ReadyAt = lock.ReadyAt } else nil)
	end
	if actor.Data then
		StateService.set(actor, LOCK_READY_PATH, if lock then lock.ReadyAt else nil)
	end
end

local function clearPlot(plot: number)
	safe[plot] = nil
	StateService.setWorld({ WORLD_PATH, plotKey(plot) }, nil)
end

local function setCarrierState(actor: Actor, info: { [string]: any }?)
	StateService.set(actor, CARRYING_PATH, info)
	if ActorService.isActive(actor) then
		StateService.setPublic(actor, "Carrying", info)
		SprintService.refresh(actor)
	end
end

local function setChannelState(actor: Actor, channel: Channel?)
	if ActorService.isActive(actor) then
		StateService.set(actor, SNATCH_PATH, if channel then { Plot = channel.Plot, Slot = channel.Slot, StartedAt = channel.StartedAt, Seconds = channel.Seconds } else nil)
	end
end

function ShowcaseService.standPosition(plot: number, slot: number): Vector3?
	return standPosition(plot, slot)
end

-- A Sneak's grab sounds the plot alarm like any snatch; By 0 names no player.
function ShowcaseService.raiseAlarm(plot: number, slot: number)
	StateService.setWorld({ WORLD_PATH, plotKey(plot), "Alarm" }, { Slot = slot, By = 0, Until = ClockService.now() + PLAY.AlarmSeconds })
end

function ShowcaseService.markSafe(plot: number, slot: number)
	setSafe(plot, slot, ClockService.now() + RULES.ReturnedPetSafeSeconds)
end

function ShowcaseService.isCarrier(actor: Actor): boolean
	return carries[actor.UserId] ~= nil
end

function ShowcaseService.carryOf(actor: Actor): Carry?
	return carries[actor.UserId]
end

local function cancel(actor: Actor, key: string?)
	local channel = channels[actor.UserId]
	if not channel then
		return
	end
	channels[actor.UserId] = nil
	setChannelState(actor, nil)
	if key then
		notify(actor, key)
	end
end

local function sound(plot: number, slot: number, snatcher: Actor, pet: StandPet)
	local now = ClockService.now()
	StateService.setWorld({ WORLD_PATH, plotKey(plot), "Alarm" }, { Slot = slot, By = snatcher.UserId, Until = now + PLAY.AlarmSeconds })
	local owner = PlotService.ownerOf(plot)
	if owner and owner.Player then
		Net.fire("SnatchAlarm", owner.Player, plot, slot, snatcher.UserId, pet.Id)
	end
	local row = Pets.ById[pet.Id]
	if row and Snatch.announced(row.Rarity, Rarities) then
		local resident = ResidentService.at(plot)
		local values = {
			player = nameOf(snatcher),
			rarity = row.Rarity,
			pet = row.Name,
			owner = if owner then nameOf(owner) elseif resident then resident.Name else "",
		}
		-- The owner already has the alarm banner; the feed line under it said the same thing a second way (G10.9 round 1).
		for _, player in Players:GetPlayers() do
			if not (owner and owner.Player == player) then
				Net.fire("Feed", player, "Showcase.Feed", values)
			end
		end
	end
end

local function revengeOn(actor: Actor, owner: Actor?): boolean
	local mark = revenge[actor.UserId]
	return owner ~= nil and mark ~= nil and mark.Snatcher == owner.UserId and mark.Until > ClockService.now()
end

-- Every rule a snatch must pass, in the order the player would want to hear why not.
function ShowcaseService.check(actor: Actor, plot: number, slot: number): (string?, string?)
	if not actor.Data then
		return Net.Reason.NotReady, nil
	end
	if carries[actor.UserId] or channels[actor.UserId] then
		return Net.Reason.Busy, nil
	end
	if SprintService.isStunned(actor) then
		return Net.Reason.Busy, nil
	end
	if seated(actor) or (actor.Player and VehicleService.isDriving(actor)) then
		return Net.Reason.NotAllowed, "Showcase.OnFoot"
	end
	if EggService.isHotCarrier(actor) then
		return Net.Reason.NotAllowed, "Showcase.HandsFull"
	end
	local now = ClockService.now()
	if (snatchReady[actor.UserId] or 0) > now then
		return Net.Reason.Busy, "Showcase.Cooldown"
	end
	local point = standPosition(plot, slot)
	if not point then
		return Net.Reason.NotFound, nil
	end
	if not within(actor, point, STAND_REACH) then
		return Net.Reason.TooFar, "Showcase.TooFar"
	end
	local pet = ShowcaseService.petAt(plot, slot)
	if not pet then
		return Net.Reason.Empty, nil
	end
	local owner = PlotService.ownerOf(plot)
	local resident = if owner then nil else ResidentService.at(plot)
	if not owner and not resident then
		return Net.Reason.NotFound, nil
	end
	local ownerParty: Snatch.Party = if owner then party(owner) else { Resident = true }
	local refusal = Snatch.refusal({ Bonded = pet.Bonded, Paid = pet.Paid, SafeUntil = safeUntil(plot, slot) }, ownerParty, party(actor), now, ShowcaseService.isLocked(plot))
	if refusal then
		return Net.Reason.NotAllowed, "Showcase.Refused." .. refusal
	end
	if resident and ResidentService.revisitLeft(plot, actor.UserId) > 0 then
		return Net.Reason.NotAllowed, "Showcase.Revisit"
	end
	if PetService.storageCount(actor) >= PetService.storageCap(actor) then
		return Net.Reason.Full, "Hatch.StorageFull"
	end
	return nil, nil
end

-- A raccoon takes only what a snatcher who is no player could: never a paid, bonded, safe, locked or protected pet.
function ShowcaseService.raccoonMay(plot: number, slot: number): boolean
	local pet = ShowcaseService.petAt(plot, slot)
	if not pet then
		return false
	end
	local owner = PlotService.ownerOf(plot)
	local resident = if owner then nil else ResidentService.at(plot)
	if not owner and not resident then
		return false
	end
	local ownerParty: Snatch.Party = if owner then party(owner) else { Resident = true }
	local raccoon: Snatch.Party = { Resident = false, UserId = 0, Role = nil, TradingAllowed = false }
	return Snatch.refusal({ Bonded = pet.Bonded, Paid = pet.Paid, SafeUntil = safeUntil(plot, slot) }, ownerParty, raccoon, ClockService.now(), ShowcaseService.isLocked(plot)) == nil
end

function ShowcaseService.standCount(plot: number): number
	local owner = PlotService.ownerOf(plot)
	if owner then
		return PetService.slotCount(owner, SHOWCASE)
	end
	local resident = ResidentService.at(plot)
	return if resident then resident.Stands else 0
end

local function refusalValues(actor: Actor, plot: number, key: string): { [string]: any }?
	local now = ClockService.now()
	if key == "Showcase.Cooldown" then
		return { seconds = math.ceil((snatchReady[actor.UserId] or now) - now) }
	elseif key == "Showcase.Revisit" then
		local resident = ResidentService.at(plot)
		return { resident = if resident then resident.Name else "", seconds = math.ceil(ResidentService.revisitLeft(plot, actor.UserId)) }
	end
	return nil
end

function ShowcaseService.beginSnatch(actor: Actor, plot: number, slot: number): (boolean, any)
	local reason, key = ShowcaseService.check(actor, plot, slot)
	if reason then
		if key then
			notify(actor, key, refusalValues(actor, plot, key))
		end
		return false, reason
	end
	local pet = ShowcaseService.petAt(plot, slot) :: StandPet
	local owner = PlotService.ownerOf(plot)
	local channel: Channel = {
		Plot = plot,
		Slot = slot,
		StartedAt = ClockService.now(),
		Seconds = Snatch.channelSeconds(data(actor).Role, revengeOn(actor, owner)),
		Revenge = revengeOn(actor, owner),
	}
	channels[actor.UserId] = channel
	setChannelState(actor, channel)
	sound(plot, slot, actor, pet)
	return true, channel.Seconds
end

local function beginCarry(actor: Actor, channel: Channel)
	local pet = ShowcaseService.petAt(channel.Plot, channel.Slot)
	if not pet then
		return
	end
	local owner = PlotService.ownerOf(channel.Plot)
	local resident = if owner then nil else ResidentService.at(channel.Plot)
	local now = ClockService.now()
	local carry: Carry = {
		Plot = channel.Plot,
		Slot = channel.Slot,
		OwnerId = if owner then owner.UserId else 0,
		Uid = pet.Uid,
		Pet = { Id = pet.Id, Finish = pet.Finish, Size = pet.Size, Auras = pet.Auras },
		Resident = if resident then resident.Name else nil,
		StartedAt = now,
	}
	carries[actor.UserId] = carry
	-- Once the pet leaves its stand the carrier's marker and the alert lead: a beam still on the empty stand read as a second alarm (loop pass 1, 5).
	StateService.setWorld({ WORLD_PATH, plotKey(channel.Plot), "Alarm" }, nil)
	if owner then
		PetService.setAway(owner, pet.Uid, true)
	else
		ResidentService.setAway(channel.Plot, channel.Slot, true)
		ResidentService.markVisit(channel.Plot, actor.UserId)
		ResidentService.chase(channel.Plot, actor)
	end
	snatchReady[actor.UserId] = now + RULES.SnatchCooldownSeconds
	StateService.set(actor, { "Session", "SnatchReady" }, snatchReady[actor.UserId])
	setCarrierState(actor, {
		Id = pet.Id,
		Finish = pet.Finish,
		Size = pet.Size,
		Plot = channel.Plot,
		Slot = channel.Slot,
		Owner = carry.OwnerId,
		Resident = carry.Resident,
		Shown = Snatch.shownOnMap(data(actor).Role),
		Since = now,
	})
	notify(actor, "Showcase.Carrying", { pet = petName(pet.Id) })
	Log.info(TAG, "%s carries %s from plot %d", actor.Name, pet.Id, channel.Plot)
	ShowcaseService.Snatched:Fire(actor, pet.Id)
end

-- The pet goes back to its stand, safe for a while, whatever ended the carry.
local function sendBack(actor: Actor, key: string?, values: { [string]: any }?)
	local carry = carries[actor.UserId]
	if not carry then
		return
	end
	carries[actor.UserId] = nil
	setCarrierState(actor, nil)
	local owner = if carry.OwnerId ~= 0 then ActorService.byUserId(carry.OwnerId) else nil
	if owner then
		PetService.setAway(owner, carry.Uid, false)
		notify(owner, "Showcase.Returned", { pet = petName(carry.Pet.Id) })
	else
		local resident = ResidentService.at(carry.Plot)
		if resident and resident.Name == carry.Resident then
			ResidentService.setAway(carry.Plot, carry.Slot, false)
			ResidentService.stopChase(carry.Plot)
		end
	end
	if owner or carry.Resident then
		setSafe(carry.Plot, carry.Slot, ClockService.now() + RULES.ReturnedPetSafeSeconds)
	end
	if key then
		notify(actor, key, values)
	end
end

local function score(actor: Actor)
	local carry = carries[actor.UserId]
	if not carry then
		return
	end
	local name = petName(carry.Pet.Id)
	if PetService.storageCount(actor) >= PetService.storageCap(actor) then
		sendBack(actor, "Showcase.StorageFullHome", { pet = name })
		return
	end
	local now = ClockService.now()
	local record: Types.PetRecord
	local owner = if carry.OwnerId ~= 0 then ActorService.byUserId(carry.OwnerId) else nil
	if owner then
		local taken = PetService.take(owner, carry.Uid)
		if not taken then
			carries[actor.UserId] = nil
			setCarrierState(actor, nil)
			return
		end
		record = taken
		record.Origin = "snatched"
		record.Favorite = false
		local revengeUntil = now + RULES.RevengeMinutes * SECONDS_PER_MINUTE
		revenge[owner.UserId] = { Snatcher = actor.UserId, Until = revengeUntil }
		StateService.set(owner, REVENGE_PATH, { UserId = actor.UserId, Plot = PlotService.plotOf(actor), Until = revengeUntil })
		notify(owner, "Showcase.Lost", { player = nameOf(actor), pet = name, minutes = RULES.RevengeMinutes })
	else
		record = {
			Id = carry.Pet.Id,
			Finish = carry.Pet.Finish,
			Size = carry.Pet.Size,
			Auras = {},
			Favorite = false,
			Bonded = false,
			Paid = "none",
			Origin = "snatched",
			HatchedAt = now,
			Slot = nil,
		}
		local resident = ResidentService.at(carry.Plot)
		if resident and resident.Name == carry.Resident then
			ResidentService.lose(carry.Plot, carry.Slot)
			ResidentService.stopChase(carry.Plot)
		end
	end
	carries[actor.UserId] = nil
	setCarrierState(actor, nil)
	PetService.receive(actor, record)
	PetService.addToIndex(actor, record.Id)
	StatsService.add(actor, "snatches")
	notify(actor, "Showcase.Scored", { pet = name })
	ShowcaseService.Scored:Fire(actor, record.Id)
	Log.info(TAG, "%s scored %s", actor.Name, record.Id)
end

local function stunSeconds(bonker: Actor): number
	return Formulas.upgradeValue("bonker", data(bonker).Upgrades.bonker or 0)
end

local function knockDown(target: Actor, bonker: Actor, seconds: number)
	SprintService.stun(target, seconds)
	if target.Player then
		Net.fire("Bonked", target.Player, bonker:getPosition() or Vector3.zero, seconds)
	end
end

local function carryIncome(carry: Carry): number
	local owner = if carry.OwnerId ~= 0 then ActorService.byUserId(carry.OwnerId) else nil
	local pet = carry.Pet
	if owner then
		return Formulas.petIncome(pet.Id, data(owner).Reach, pet.Finish, pet.Size, pet.Auras, true)
	end
	local resident = ResidentService.at(carry.Plot)
	local order = if resident then resident.Order else 1
	return Formulas.petIncome(pet.Id, order, pet.Finish, pet.Size, pet.Auras, true)
end

local function bonkCarrier(bonker: Actor, carrier: Actor)
	local carry = carries[carrier.UserId]
	if not carry then
		return
	end
	local name = petName(carry.Pet.Id)
	local income = carryIncome(carry)
	knockDown(carrier, bonker, stunSeconds(bonker))
	sendBack(carrier, "Showcase.BonkedCarrier", { player = nameOf(bonker), pet = name })
	notify(bonker, "Showcase.Saved", { player = nameOf(carrier), pet = name })
	if bonker.UserId ~= carry.OwnerId then
		local bounty = Formulas.rescueBounty(income, Snatch.bountyBonus(data(bonker).Role))
		EconomyService.add(bonker, "Cash", bounty, EconomyService.Kind.Gameplay, "rescue_bounty")
		notify(bonker, "Showcase.Bounty", { price = bounty, pet = name })
	end
	StatsService.add(bonker, "pets_saved")
	ShowcaseService.Saved:Fire(bonker, carry.Pet.Id)
end

local function bonkEggCarrier(bonker: Actor, carrier: Actor)
	if not EggService.isHotCarrier(carrier) then
		return
	end
	knockDown(carrier, bonker, stunSeconds(bonker))
	if EggService.dropHot(carrier) then
		notify(carrier, "Showcase.EggKnocked", { player = nameOf(bonker) })
	end
end

-- Another system adds what it may be bonked for (raccoons, the rampaging guardian, Sneaks): the Bonker never hits anything else.
function ShowcaseService.addBonkKind(kind: BonkKind)
	for _, existing in bonkKinds do
		if existing.Name == kind.Name then
			error("ShowcaseService: bonk kind " .. kind.Name .. " is added twice", 2)
		end
	end
	table.insert(bonkKinds, kind)
end

function ShowcaseService.bonkKinds(): { string }
	local names = {}
	for _, kind in bonkKinds do
		table.insert(names, kind.Name)
	end
	return names
end

-- What the Bonker may hit from here: only targets some kind offers, nearest first. A player who carries nothing is never one.
function ShowcaseService.bonkTargets(bonker: Actor, at: Vector3, range: number): { Target }
	local list: { Target } = {}
	for _, kind in bonkKinds do
		for _, target in kind.find(bonker, at, range) do
			local offset = target.Position - at
			if Vector3.new(offset.X, 0, offset.Z).Magnitude <= range then
				table.insert(list, target)
			end
		end
	end
	table.sort(list, function(a, b)
		return (a.Position - at).Magnitude < (b.Position - at).Magnitude
	end)
	return list
end

function ShowcaseService.bonk(actor: Actor): (boolean, any)
	if not actor.Data then
		return false, Net.Reason.NotReady
	end
	local now = ClockService.now()
	local ready = bonkReady[actor.UserId] or 0
	if ready > now then
		return false, { Reason = Net.Reason.Busy, ReadyAt = ready }
	end
	if SprintService.isStunned(actor) or seated(actor) then
		return false, { Reason = Net.Reason.NotAllowed }
	end
	local position = actor:getPosition()
	if not position then
		return false, { Reason = Net.Reason.NotReady }
	end
	local readyAt = now + RULES.BonkCooldownSeconds
	bonkReady[actor.UserId] = readyAt
	local target = ShowcaseService.bonkTargets(actor, position, BONK_REACH)[1]
	Net.fireAll("BonkSwing", actor.UserId, if target then target.Position else nil)
	if target then
		target.hit(actor)
	end
	return true, { Hit = if target then target.Kind else nil, ReadyAt = readyAt }
end

function ShowcaseService.lockFor(actor: Actor, seconds: number, cooldown: number)
	local plot = PlotService.plotOf(actor)
	local now = ClockService.now()
	locks[actor.UserId] = { Until = now + seconds, ReadyAt = now + seconds + cooldown }
	publishLock(actor)
	if plot then
		for userId, channel in channels do
			local snatcher = ActorService.byUserId(userId)
			if channel.Plot == plot and snatcher then
				cancel(snatcher, "Showcase.LockedOut")
			end
		end
	end
end

-- Gate Lockdown: the bought minutes run on from any lock already up, and leave the normal recharge as it was.
function ShowcaseService.lockdown(actor: Actor, seconds: number): number
	local now = ClockService.now()
	local lock = locks[actor.UserId]
	local from = if lock and lock.Until > now then lock.Until else now
	local ready = if lock then math.max(lock.ReadyAt - now, 0) else 0
	local total = from - now + seconds
	ShowcaseService.lockFor(actor, total, math.max(0, ready - total))
	return locks[actor.UserId].Until
end

function ShowcaseService.gateLock(actor: Actor): (boolean, any)
	local position = actor:getPosition()
	if not actor.Data or not PlotService.plotOf(actor) or not position then
		return false, Net.Reason.NotReady
	end
	if not EggService.onOwnPlot(actor, position) then
		notify(actor, "Showcase.LockOffPlot")
		return false, Net.Reason.TooFar
	end
	local now = ClockService.now()
	local lock = locks[actor.UserId]
	if lock and lock.Until > now then
		return false, Net.Reason.Busy
	end
	if lock and lock.ReadyAt > now then
		notify(actor, "Showcase.LockRecharge", { seconds = math.ceil(lock.ReadyAt - now) })
		return false, Net.Reason.Busy
	end
	local upgrades = data(actor).Upgrades
	local seconds = Formulas.upgradeValue("gate_lock_time", upgrades.gate_lock_time or 0)
	local cooldown = Formulas.upgradeValue("gate_lock_cooldown", upgrades.gate_lock_cooldown or 0)
	ShowcaseService.lockFor(actor, seconds, cooldown)
	notify(actor, "Showcase.LockOn", { seconds = seconds })
	local result = locks[actor.UserId]
	return true, { Until = result.Until, ReadyAt = result.ReadyAt }
end

local function stepChannels(now: number)
	for userId, channel in channels do
		local actor = ActorService.byUserId(userId)
		if not actor then
			channels[userId] = nil
			continue
		end
		local point = standPosition(channel.Plot, channel.Slot)
		if SprintService.isStunned(actor) then
			cancel(actor, nil)
		elseif not point or not ShowcaseService.petAt(channel.Plot, channel.Slot) then
			cancel(actor, nil)
		elseif not within(actor, point, STAND_REACH) then
			cancel(actor, "Showcase.MovedAway")
		elseif ShowcaseService.isLocked(channel.Plot) then
			cancel(actor, "Showcase.LockedOut")
		elseif now >= channel.StartedAt + channel.Seconds then
			channels[userId] = nil
			setChannelState(actor, nil)
			beginCarry(actor, channel)
		end
	end
end

local function stepCarries()
	for userId, carry in carries do
		local actor = ActorService.byUserId(userId)
		if not actor then
			carries[userId] = nil
			continue
		end
		local position = actor:getPosition()
		if carry.OwnerId ~= 0 and not ActorService.byUserId(carry.OwnerId) then
			carries[userId] = nil
			setCarrierState(actor, nil)
			notify(actor, "Showcase.OwnerLeft", { pet = petName(carry.Pet.Id) })
		elseif position and not ResidentService.inCarryZone(position) then
			sendBack(actor, "Showcase.LeftLoop", { pet = petName(carry.Pet.Id) })
		elseif position and EggService.onOwnPlot(actor, position) then
			score(actor)
		end
	end
end

local function tick(dt: number)
	elapsed += dt
	if elapsed < TICK_SECONDS then
		return
	end
	elapsed = 0
	local now = ClockService.now()
	stepChannels(now)
	stepCarries()
end

local function addFirstBonkKinds()
	ShowcaseService.addBonkKind({
		Name = "pet_carrier",
		find = function(bonker: Actor, _at: Vector3, _range: number): { Target }
			local list: { Target } = {}
			for userId in carries do
				local carrier = ActorService.byUserId(userId)
				local position = carrier and carrier:getPosition()
				if carrier and position and userId ~= bonker.UserId then
					table.insert(list, {
						Kind = "pet_carrier",
						Key = tostring(userId),
						Position = position,
						hit = function(by: Actor)
							bonkCarrier(by, carrier)
						end,
					})
				end
			end
			return list
		end,
	})
	ShowcaseService.addBonkKind({
		Name = "egg_carrier",
		find = function(bonker: Actor, _at: Vector3, _range: number): { Target }
			local list: { Target } = {}
			for _, carrier in ActorService.all() do
				local position = carrier:getPosition()
				if carrier ~= bonker and position and carrier.Data and EggService.isHotCarrier(carrier) then
					table.insert(list, {
						Kind = "egg_carrier",
						Key = tostring(carrier.UserId),
						Position = position,
						hit = function(by: Actor)
							bonkEggCarrier(by, carrier)
						end,
					})
				end
			end
			return list
		end,
	})
end

local function forget(actor: Actor)
	if carries[actor.UserId] then
		sendBack(actor, nil)
	end
	channels[actor.UserId] = nil
	for userId, carry in carries do
		if carry.OwnerId == actor.UserId then
			local carrier = ActorService.byUserId(userId)
			carries[userId] = nil
			if carrier then
				setCarrierState(carrier, nil)
				notify(carrier, "Showcase.OwnerLeft", { pet = petName(carry.Pet.Id) })
			end
		end
	end
	locks[actor.UserId] = nil
	snatchReady[actor.UserId] = nil
	bonkReady[actor.UserId] = nil
	revenge[actor.UserId] = nil
	for userId, mark in revenge do
		if mark.Snatcher == actor.UserId then
			revenge[userId] = nil
		end
	end
end

local function registerCommands()
	AdminService.register("snatch", function(arguments, caller)
		local actor = AdminService.target(arguments, caller)
		local ok, result = ShowcaseService.beginSnatch(actor, tonumber(arguments.Plot) or 0, tonumber(arguments.Slot) or 0)
		if ok and arguments.Instant then
			local channel = channels[actor.UserId]
			if channel then
				channel.StartedAt -= channel.Seconds
				stepChannels(ClockService.now())
			end
		end
		return { Ok = ok, Result = result, Carrying = StateService.get(actor, CARRYING_PATH) }
	end)
	AdminService.register("snatchCheck", function(arguments, caller)
		local actor = AdminService.target(arguments, caller)
		local reason, key = ShowcaseService.check(actor, tonumber(arguments.Plot) or 0, tonumber(arguments.Slot) or 0)
		return { Reason = reason, Key = key }
	end)
	AdminService.register("carriers", function()
		local rows = {}
		for userId, carry in carries do
			table.insert(rows, { UserId = userId, Plot = carry.Plot, Slot = carry.Slot, Owner = carry.OwnerId, Resident = carry.Resident, Pet = carry.Pet.Id })
		end
		local open = {}
		for userId, channel in channels do
			table.insert(open, { UserId = userId, Plot = channel.Plot, Slot = channel.Slot, Seconds = channel.Seconds, Revenge = channel.Revenge, Left = channel.StartedAt + channel.Seconds - ClockService.now() })
		end
		return { Carries = rows, Channels = open }
	end)
	AdminService.register("bonk", function(arguments, caller)
		local actor = AdminService.target(arguments, caller)
		if arguments.Ready then
			bonkReady[actor.UserId] = nil
		end
		local ok, result = ShowcaseService.bonk(actor)
		return { Ok = ok, Result = result }
	end)
	AdminService.register("bonkKinds", function()
		return ShowcaseService.bonkKinds()
	end)
	AdminService.register("gateLock", function(arguments, caller)
		local actor = AdminService.target(arguments, caller)
		if arguments.Reset then
			locks[actor.UserId] = nil
			publishLock(actor)
		end
		local ok, result = ShowcaseService.gateLock(actor)
		return { Ok = ok, Result = result }
	end)
	AdminService.register("showcase", function(arguments)
		local plot = tonumber(arguments.Plot) or 0
		local stands = {}
		local home = PlotService.homeOf(plot)
		for _, item in if home then home:GetDescendants() else {} do
			local slot = item:GetAttribute("Slot")
			if item.Name == "Stand" and type(slot) == "number" then
				local pet = ShowcaseService.petAt(plot, slot)
				table.insert(stands, { Slot = slot, Pet = if pet then pet.Id else nil, Uid = if pet then pet.Uid else nil, SafeUntil = safeUntil(plot, slot) })
			end
		end
		table.sort(stands, function(a, b)
			return a.Slot < b.Slot
		end)
		return { Locked = ShowcaseService.isLocked(plot), Stands = stands, World = StateService.getWorld({ WORLD_PATH, plotKey(plot) }), Now = ClockService.now() }
	end)
	AdminService.register("setPlaytime", function(arguments, caller)
		local actor = AdminService.target(arguments, caller)
		StateService.set(actor, { "PlaytimeSeconds" }, tonumber(arguments.Amount) or 0)
		return data(actor).PlaytimeSeconds
	end)
	AdminService.register("snatchReset", function(arguments, caller)
		local actor = AdminService.target(arguments, caller)
		snatchReady[actor.UserId] = nil
		bonkReady[actor.UserId] = nil
		return true
	end)
end

function ShowcaseService.init()
	registerCommands()
	addFirstBonkKinds()
end

function ShowcaseService.start()
	local function on(name: string, handler: (actor: Actor, ...any) -> (boolean, any))
		Net.on(name, function(player: Player, ...: any)
			local actor = ActorService.get(player)
			if not actor or not actor.Data then
				return false, Net.Reason.NotReady
			end
			return handler(actor, ...)
		end)
	end
	on("SnatchStart", ShowcaseService.beginSnatch)
	on("Bonk", ShowcaseService.bonk)
	on("GateLock", ShowcaseService.gateLock)
	Net.on("SnatchCancel", function(player: Player)
		local actor = ActorService.get(player)
		if actor then
			cancel(actor, nil)
		end
	end)
	table.insert(connections, ActorService.Removing:Connect(forget))
	table.insert(connections, PlotService.Claimed:Connect(clearPlot))
	table.insert(connections, PlotService.Freed:Connect(clearPlot))
	table.insert(connections, ResidentService.GateChanged:Connect(function(plot: number, open: boolean)
		if open then
			return
		end
		for userId, channel in channels do
			local snatcher = ActorService.byUserId(userId)
			if channel.Plot == plot and snatcher then
				cancel(snatcher, "Showcase.LockedOut")
			end
		end
	end))
	table.insert(connections, ResidentService.Caught:Connect(function(actor: Actor, plot: number)
		local carry = carries[actor.UserId]
		if not carry or carry.Plot ~= plot then
			return
		end
		SprintService.stun(actor, RULES.BonkStunSeconds)
		if actor.Player then
			Net.fire("Bonked", actor.Player, actor:getPosition() or Vector3.zero, RULES.BonkStunSeconds)
		end
		sendBack(actor, "Showcase.ResidentCaught", { resident = carry.Resident or "", pet = petName(carry.Pet.Id) })
	end))
	table.insert(connections, RunService.Heartbeat:Connect(tick))
end

function ShowcaseService.stop()
	for _, connection in connections do
		connection:Disconnect()
	end
	table.clear(connections)
end

return ShowcaseService
