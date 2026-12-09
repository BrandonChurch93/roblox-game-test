--!strict
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local Formulas = require(Shared.Formulas)
local Log = require(Shared.Log)
local Net = require(Shared.Net)
local PlotFrame = require(Shared.PlotFrame)
local Signal = require(Shared.Signal)
local Types = require(Shared.Types)
local Balance = require(Shared.Config.Balance) :: any
local Districts = require(Shared.Config.Districts) :: any
local Eggs = require(Shared.Config.Eggs) :: any
local EggBuild = require(Shared.Config.EggBuild) :: any
local Events = require(Shared.Config.Events) :: any
local World = require(Shared.Config.World) :: any
local ActorService = require(script.Parent.ActorService)
local AdminService = require(script.Parent.AdminService)
local ClockService = require(script.Parent.ClockService)
local EconomyService = require(script.Parent.EconomyService)
local PlotService = require(script.Parent.PlotService)
local StateService = require(script.Parent.StateService)
local StatsService = require(script.Parent.StatsService)

local EggService = {}

type Actor = Types.Actor
type Nest = {
	Key: string,
	District: string,
	Index: number,
	Point: Vector3,
	Yaw: number,
	EggId: string?,
	Model: Model?,
	EmptyAt: number,
	Timer: thread?,
	Drop: Drop?,
	Crate: Crate?,
}
-- A hot egg knocked out of a carrier's arms lies where they fell until someone takes it or it goes back.
type Drop = { By: number, LockUntil: number, Origin: string?, Marked: boolean? }
-- An Egg Rush crate: its egg is rolled when it is first opened, so what it holds is never seen before.
type Crate = { District: string, Hold: number, Model: Model, Rolled: string? }
type Hold = { Key: string, At: number }
export type Result = { Delivered: number, Sold: number, Cash: number }

local TAG = "EggService"
local NEST_TAG = "Nest"
local WORLD_NESTS = "Nests"
local WORLD_GOLDEN = "GoldenNests"
local GOLDEN_KIND = "golden"
local CARRY_PATH = { "Session", "Carry" }
local HOT_PATH = { "Session", "HotUntil" }
local STUN_PATH = { "Session", "StunnedUntil" }
local CHECK_SECONDS: number = 1 / Balance.ZoneCheckHz
local GRAB_REACH: number = Balance.NestGrabRangeStuds + Balance.NestGrabRangeSlackStuds
local HOLD_NEEDED: number = Balance.NestGrabHoldSeconds - Balance.NestGrabHoldSlackSeconds

local nests: { [string]: Nest } = {}
local nestKeys: { string } = {}
local holds: { [number]: Hold } = {}
local inside: { [number]: { [string]: boolean } } = {}
local hotTimers: { [number]: thread } = {}
local hotOrigins: { [number]: string } = {}
local radarWarned: { [number]: number } = {}
local dropCount = 0
local characterHooks: { [number]: RBXScriptConnection } = {}
local connections: { RBXScriptConnection } = {}
local rng = Random.new()
local elapsed = 0

EggService.Grabbed = Signal.new() :: Signal.Signal<Actor, string, string>
EggService.Delivered = Signal.new() :: Signal.Signal<Actor, { string }>
EggService.CarryChanged = Signal.new() :: Signal.Signal<Actor, number>
EggService.Getaway = Signal.new() :: Signal.Signal<Actor, string>
EggService.InventoryChanged = Signal.new() :: Signal.Signal<Actor>
EggService.Stashed = Signal.new() :: Signal.Signal<Actor, number>

local function nestKey(district: string, index: number): string
	return district .. "_" .. index
end

local function kindOf(eggId: string): string
	local row = Eggs.ById[eggId]
	return if row then row.Kind else ""
end

function EggService.isContested(eggId: string): boolean
	return table.find(Balance.ContestedEggKinds, kindOf(eggId)) ~= nil
end

-- A day or night egg from an Egg Rush crate is contested by where it came from, not by its kind.
local marked: { [number]: string } = {}

function EggService.isContestedFor(actor: Actor, eggId: string): boolean
	return EggService.isContested(eggId) or marked[actor.UserId] == eggId
end

local function clockEgg(district: string): string
	local set = Districts.ById[district].Eggs
	return if ClockService.isNight() then set.Night else set.Day
end

local function rollCrate(district: string): string
	local set = Districts.ById[district].Eggs
	if set.Golden and rng:NextNumber() < Balance.GoldenEggCrateChance then
		return set.Golden
	end
	return clockEgg(district)
end

local function eggFolder(): Instance
	local root = workspace:FindFirstChild(World.Runtime.Root)
	if not root then
		root = Instance.new("Folder")
		root.Name = World.Runtime.Root
		root.Parent = workspace
	end
	local folder = (root :: Instance):FindFirstChild("Eggs")
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = "Eggs"
		folder.Parent = root
	end
	return folder :: Instance
end

local function template(eggId: string): Model?
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local library = assets and assets:FindFirstChild(EggBuild.Folder)
	local found = library and library:FindFirstChild(eggId)
	return if found and found:IsA("Model") then found else nil
end

local function schedule(nest: Nest)
	if nest.Timer then
		task.cancel(nest.Timer)
		nest.Timer = nil
	end
	if nest.EggId then
		return
	end
	local wait = math.max(nest.EmptyAt + Balance.NestRespawnSeconds - ClockService.now(), 0)
	nest.Timer = task.delay(wait, function()
		nest.Timer = nil
		EggService.refill(nest.Key)
	end)
end

local function setEgg(nest: Nest, eggId: string?)
	local golden = eggId ~= nil and kindOf(eggId) == GOLDEN_KIND
	StateService.setWorld({ WORLD_GOLDEN, nest.Key }, if golden then { X = nest.Point.X, Z = nest.Point.Z, District = nest.District } else nil)
	if nest.Model then
		nest.Model:Destroy()
		nest.Model = nil
	end
	nest.EggId = eggId
	if eggId then
		if nest.Timer then
			task.cancel(nest.Timer)
			nest.Timer = nil
		end
		local source: Model? = if nest.Crate then nest.Crate.Model else template(eggId)
		if source then
			local model = if nest.Crate then source else source:Clone()
			model.Name = nest.Key
			model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
			model:SetAttribute("Nest", nest.Key)
			model:PivotTo(CFrame.new(nest.Point) * CFrame.Angles(0, math.rad(nest.Yaw), 0))
			model.Parent = eggFolder()
			nest.Model = model
		else
			Log.warn(TAG, "No egg model named %s for nest %s", eggId, nest.Key)
		end
	elseif nest.Drop then
		if nest.Timer then
			task.cancel(nest.Timer)
			nest.Timer = nil
		end
		nests[nest.Key] = nil
		StateService.setWorld({ WORLD_NESTS, nest.Key }, nil)
		return
	else
		nest.EmptyAt = ClockService.now()
		schedule(nest)
	end
	StateService.setWorld({ WORLD_NESTS, nest.Key }, eggId or false)
end

function EggService.refill(key: string)
	local nest = nests[key]
	if not nest or nest.EggId then
		return
	end
	if ClockService.now() >= nest.EmptyAt + Balance.NestRespawnSeconds then
		setEgg(nest, clockEgg(nest.District))
	else
		schedule(nest)
	end
end

local function reroll()
	for _, key in nestKeys do
		local nest = nests[key]
		local current = nest.EggId
		if current and not EggService.isContested(current) then
			local wanted = clockEgg(nest.District)
			if wanted ~= current then
				setEgg(nest, wanted)
			end
		end
	end
end

local function placeGolden(district: string, list: { Nest }): boolean
	local row = Districts.ById[district]
	local golden = row and row.Eggs.Golden
	if not golden or #list == 0 then
		return false
	end
	setEgg(list[rng:NextInteger(1, #list)], golden)
	for _, actor in ActorService.all() do
		local data = actor.Data :: Types.PlayerData?
		if actor.Player and data and data.UnlockedDistricts[district] then
			Net.fire("Feed", actor.Player, "Eggs.GoldenNest", { habitat = row.Habitat })
		end
	end
	return true
end

function EggService.goldenAtDawn()
	if not Events.GoldenNestAtDawn then
		return
	end
	-- One Golden nest per habitat: an untaken one from the last dawn would otherwise stay, and they would pile up day after day.
	for _, key in nestKeys do
		local nest = nests[key]
		if nest and not nest.Drop and nest.EggId and kindOf(nest.EggId) == GOLDEN_KIND then
			setEgg(nest, clockEgg(nest.District))
		end
	end
	local byDistrict: { [string]: { Nest } } = {}
	for _, key in nestKeys do
		local nest = nests[key]
		if not (nest.EggId and EggService.isContested(nest.EggId)) then
			local list = byDistrict[nest.District] or {}
			table.insert(list, nest)
			byDistrict[nest.District] = list
		end
	end
	for district, list in byDistrict do
		placeGolden(district, list)
	end
end

-- An admin's Golden nest: one free nest of the district turns Golden now, with the same feed line as dawn's.
function EggService.goldenIn(district: string): boolean
	local list: { Nest } = {}
	for _, key in nestKeys do
		local nest = nests[key]
		if nest.District == district and not nest.Drop and not (nest.EggId and EggService.isContested(nest.EggId)) then
			table.insert(list, nest)
		end
	end
	return placeGolden(district, list)
end

function EggService.nests(): { { Key: string, District: string, Index: number, EggId: string?, Point: { number } } }
	local rows = {}
	for _, key in nestKeys do
		local nest = nests[key]
		table.insert(rows, {
			Key = key,
			District = nest.District,
			Index = nest.Index,
			EggId = nest.EggId,
			Point = { nest.Point.X, nest.Point.Y, nest.Point.Z },
		})
	end
	return rows
end

function EggService.setNest(key: string, eggId: string?)
	local nest = nests[key]
	if not nest then
		error("no nest named " .. tostring(key), 0)
	end
	if eggId and not Eggs.ById[eggId] then
		error("no egg named " .. tostring(eggId), 0)
	end
	setEgg(nest, eggId)
end

function EggService.carried(actor: Actor): { string }
	return StateService.get(actor, CARRY_PATH) or {}
end

local function setCarry(actor: Actor, list: { string })
	StateService.set(actor, CARRY_PATH, table.clone(list))
	if ActorService.isActive(actor) then
		StateService.setPublic(actor, "Carry", table.clone(list))
	end
	EggService.CarryChanged:Fire(actor, #list)
end

local function setHot(actor: Actor, untilTime: number?)
	local timer = hotTimers[actor.UserId]
	if timer then
		task.cancel(timer)
		hotTimers[actor.UserId] = nil
	end
	StateService.set(actor, HOT_PATH, untilTime)
	if not untilTime then
		marked[actor.UserId] = nil
	end
	if ActorService.isActive(actor) then
		StateService.setPublic(actor, "HotUntil", untilTime)
	end
	if untilTime then
		hotTimers[actor.UserId] = task.delay(math.max(untilTime - ClockService.now(), 0), function()
			hotTimers[actor.UserId] = nil
			if ActorService.isActive(actor) then
				setHot(actor, nil)
			end
		end)
	end
end

function EggService.isHot(actor: Actor): boolean
	local untilTime = StateService.get(actor, HOT_PATH)
	return type(untilTime) == "number" and untilTime > ClockService.now()
end

function EggService.capacity(actor: Actor): number
	return Formulas.carryCapacity((actor.Data :: Types.PlayerData).Upgrades.backpack or 0)
end

function EggService.inventoryCount(actor: Actor): number
	local total = 0
	for _, count in (actor.Data :: Types.PlayerData).Eggs do
		total += count.Free + count.Paid
	end
	return total
end

function EggService.sellPrice(actor: Actor, eggId: string): number
	local district = Districts.ById[Eggs.ById[eggId].District]
	local order = if district then district.Order else (actor.Data :: Types.PlayerData).Reach
	return Formulas.eggSellPrice(order, EconomyService.multiplier(actor))
end

local function notify(actor: Actor, key: string, values: { [string]: any }?)
	if actor.Player then
		Net.fire("Notice", actor.Player, key, values)
	end
end

function EggService.addToInventory(actor: Actor, eggId: string, paid: boolean): (boolean, number)
	if EggService.inventoryCount(actor) >= Balance.EggInventoryMax then
		local price = EggService.sellPrice(actor, eggId)
		EconomyService.add(actor, "Cash", price, EconomyService.Kind.Gameplay, eggId)
		return false, price
	end
	local count = StateService.get(actor, { "Eggs", eggId }) or { Free = 0, Paid = 0 }
	local nextCount = { Free = count.Free, Paid = count.Paid }
	if paid then
		nextCount.Paid += 1
	else
		nextCount.Free += 1
	end
	StateService.set(actor, { "Eggs", eggId }, nextCount)
	EggService.InventoryChanged:Fire(actor)
	return true, 0
end

function EggService.take(actor: Actor, eggId: string, allowPaid: boolean): (boolean, boolean)
	local owned = StateService.get(actor, { "Eggs", eggId })
	if not owned then
		return false, false
	end
	if owned.Free > 0 then
		StateService.set(actor, { "Eggs", eggId }, { Free = owned.Free - 1, Paid = owned.Paid })
		return true, false
	end
	if allowPaid and owned.Paid > 0 then
		StateService.set(actor, { "Eggs", eggId }, { Free = owned.Free, Paid = owned.Paid - 1 })
		return true, true
	end
	return false, false
end

function EggService.beginHold(actor: Actor, key: string): (boolean, string)
	local nest = nests[key]
	if not nest then
		return false, Net.Reason.NotFound
	end
	if not nest.EggId then
		return false, Net.Reason.Empty
	end
	local position = actor:getPosition()
	if not position then
		return false, Net.Reason.NotReady
	end
	if (position - nest.Point).Magnitude > GRAB_REACH then
		return false, Net.Reason.TooFar
	end
	holds[actor.UserId] = { Key = key, At = os.clock() }
	return true, Net.Reason.Ok
end

function EggService.grab(actor: Actor, key: string, skipHold: boolean?): (boolean, string)
	local nest = nests[key]
	if not nest then
		return false, Net.Reason.NotFound
	end
	if not nest.EggId then
		return false, Net.Reason.Empty
	end
	local eggId = nest.EggId :: string
	if nest.Crate then
		nest.Crate.Rolled = nest.Crate.Rolled or rollCrate(nest.Crate.District)
		eggId = nest.Crate.Rolled :: string
	end
	local stunned = StateService.get(actor, STUN_PATH)
	if type(stunned) == "number" and stunned > ClockService.now() then
		return false, Net.Reason.Busy
	end
	local carry = EggService.carried(actor)
	if #carry >= EggService.capacity(actor) then
		return false, Net.Reason.Full
	end
	local contested = EggService.isContested(eggId) or nest.Crate ~= nil or (nest.Drop ~= nil and nest.Drop.Marked == true)
	if contested then
		for _, held in carry do
			if EggService.isContestedFor(actor, held) then
				return false, Net.Reason.NotAllowed
			end
		end
	end
	local position = actor:getPosition()
	if not position then
		return false, Net.Reason.NotReady
	end
	if (position - nest.Point).Magnitude > GRAB_REACH then
		return false, Net.Reason.TooFar
	end
	local drop = nest.Drop
	if drop and drop.By == actor.UserId and ClockService.now() < drop.LockUntil then
		notify(actor, "Eggs.DropLocked")
		return false, Net.Reason.Busy
	end
	local crate = nest.Crate
	if not skipHold then
		local hold = holds[actor.UserId]
		local needed = if crate then crate.Hold - Events.Play.EggRush.CrateHoldSecondsSlack else HOLD_NEEDED
		if not hold or hold.Key ~= key or os.clock() - hold.At < needed then
			return false, Net.Reason.NotReady
		end
	end
	holds[actor.UserId] = nil
	setEgg(nest, nil)
	table.insert(carry, eggId)
	setCarry(actor, carry)
	-- An egg knocked out of someone's arms left no nest; an event's loose egg (By 0) did arrive as a crate or Meteor egg.
	if not drop or drop.By == 0 then
		StatsService.add(actor, "eggs_grabbed")
	end
	if contested then
		hotOrigins[actor.UserId] = if drop then drop.Origin else key
		setHot(actor, ClockService.now() + Balance.ContestedEggHotSeconds)
		if not EggService.isContested(eggId) then
			marked[actor.UserId] = eggId
		end
	end
	EggService.Grabbed:Fire(actor, eggId, key)
	return true, Net.Reason.Ok
end

-- A carried egg goes back to an empty nest of its district, or is lost when none is empty.
function EggService.returnCarried(actor: Actor): number
	local carry = EggService.carried(actor)
	if #carry == 0 then
		return 0
	end
	local returned = 0
	for _, eggId in carry do
		local district = Eggs.ById[eggId].District
		local empty: { Nest } = {}
		for _, key in nestKeys do
			local nest = nests[key]
			if nest.District == district and not nest.EggId then
				table.insert(empty, nest)
			end
		end
		if #empty > 0 then
			setEgg(empty[rng:NextInteger(1, #empty)], eggId)
			returned += 1
		end
	end
	setCarry(actor, {})
	setHot(actor, nil)
	return returned
end

function EggService.dropCarried(actor: Actor)
	if #EggService.carried(actor) > 0 then
		setCarry(actor, {})
		setHot(actor, nil)
	end
end

function EggService.isHotCarrier(actor: Actor): boolean
	if not EggService.isHot(actor) then
		return false
	end
	for _, eggId in EggService.carried(actor) do
		if EggService.isContestedFor(actor, eggId) then
			return true
		end
	end
	return false
end

-- The egg goes back to the nest it was grabbed from, over the plain egg that refilled it meanwhile; a crate or meteor egg has no nest and is gone.
function EggService.returnDrop(key: string)
	local nest = nests[key]
	if not nest or not nest.Drop or not nest.EggId then
		return
	end
	local eggId = nest.EggId
	local origin = nest.Drop.Origin and nests[nest.Drop.Origin]
	setEgg(nest, nil)
	if origin and not origin.Drop and not (origin.EggId and EggService.isContested(origin.EggId)) then
		setEgg(origin, eggId)
	end
end

-- A bonk knocks the hot egg out of the carrier's arms; their other eggs stay with them.
function EggService.dropHot(actor: Actor): string?
	local carry = EggService.carried(actor)
	local at: number? = nil
	for index, eggId in carry do
		if EggService.isContestedFor(actor, eggId) then
			at = index
			break
		end
	end
	local position = actor:getPosition()
	if not at or not position then
		return nil
	end
	local eggId = table.remove(carry, at) :: string
	local wasMarked = not EggService.isContested(eggId)
	setCarry(actor, carry)
	setHot(actor, nil)
	local origin = hotOrigins[actor.UserId]
	hotOrigins[actor.UserId] = nil
	dropCount += 1
	local key = `drop_{dropCount}`
	local now = ClockService.now()
	local exclude: { Instance } = { eggFolder() }
	for _, player in Players:GetPlayers() do
		if player.Character then
			table.insert(exclude, player.Character)
		end
	end
	local dropFilter = RaycastParams.new()
	dropFilter.FilterType = Enum.RaycastFilterType.Exclude
	dropFilter.FilterDescendantsInstances = exclude
	local ground = workspace:Raycast(position, Vector3.new(0, -Balance.DroppedEggProbeStuds, 0), dropFilter)
	local point = if ground then ground.Position + Vector3.new(0, Balance.DroppedEggLiftStuds, 0) else position
	local nest: Nest = {
		Key = key,
		District = Eggs.ById[eggId].District,
		Index = 0,
		Point = point,
		Yaw = 0,
		EggId = nil,
		Model = nil,
		EmptyAt = now,
		Timer = nil,
		Drop = {
			By = actor.UserId,
			LockUntil = now + Balance.DroppedEggBonkedLockSeconds,
			Origin = if Eggs.ById[eggId].Kind == "golden" then origin else nil,
			Marked = wasMarked,
		},
	}
	nests[key] = nest
	setEgg(nest, eggId)
	nest.Timer = task.delay(Balance.DroppedEggReturnSeconds, function()
		nest.Timer = nil
		EggService.returnDrop(key)
	end)
	return key
end

-- An event's egg or crate on the ground: a drop nest of no one, gone once taken or removed.
function EggService.addLoose(eggId: string, point: Vector3, crate: { District: string, Hold: number, Model: Model }?): string
	dropCount += 1
	local key = `event_{dropCount}`
	local nest: Nest = {
		Key = key,
		District = if crate then crate.District else Eggs.ById[eggId].District,
		Index = 0,
		Point = point,
		Yaw = rng:NextNumber(0, 360),
		EggId = nil,
		Model = nil,
		EmptyAt = ClockService.now(),
		Timer = nil,
		Drop = { By = 0, LockUntil = 0, Origin = nil },
		Crate = if crate then { District = crate.District, Hold = crate.Hold, Model = crate.Model, Rolled = nil } else nil,
	}
	if crate then
		crate.Model:SetAttribute("Crate", true)
		crate.Model:SetAttribute("HoldSeconds", crate.Hold)
	end
	nests[key] = nest
	setEgg(nest, eggId)
	return key
end

function EggService.removeLoose(key: string)
	local nest = nests[key]
	if nest and nest.Drop and nest.EggId then
		setEgg(nest, nil)
	end
end

function EggService.hasLoose(key: string): boolean
	local nest = nests[key]
	return nest ~= nil and nest.EggId ~= nil
end

function EggService.drops(): { { [string]: any } }
	local rows = {}
	for key, nest in nests do
		local drop = nest.Drop
		if drop then
			table.insert(rows, {
				Key = key,
				EggId = nest.EggId,
				By = drop.By,
				LockUntil = drop.LockUntil,
				Origin = drop.Origin,
				Point = { nest.Point.X, nest.Point.Y, nest.Point.Z },
			})
		end
	end
	return rows
end

function EggService.trunkCount(actor: Actor): number
	local total = 0
	for _, count in (actor.Data :: Types.PlayerData).Trunk do
		total += count
	end
	return total
end

-- Moves carried eggs into the trunk until it is full. A hot contested egg stays in hand, so the trunk is no escape.
function EggService.stash(actor: Actor, capacity: number): number
	local carry = EggService.carried(actor)
	local room = capacity - EggService.trunkCount(actor)
	if #carry == 0 or room <= 0 then
		return 0
	end
	local hot = EggService.isHot(actor)
	local kept: { string } = {}
	local moved = 0
	local trunk = table.clone((actor.Data :: Types.PlayerData).Trunk)
	for _, eggId in carry do
		if moved < room and not (hot and EggService.isContestedFor(actor, eggId)) then
			trunk[eggId] = (trunk[eggId] or 0) + 1
			moved += 1
		else
			table.insert(kept, eggId)
		end
	end
	if moved > 0 then
		StateService.set(actor, { "Trunk" }, trunk)
		setCarry(actor, kept)
		EggService.Stashed:Fire(actor, moved)
	end
	return moved
end

-- After a switch to a car with a smaller trunk the overflow is sold, the cheapest eggs first, so the best ones ride on.
function EggService.trimTrunk(actor: Actor, capacity: number): (number, number)
	local over = EggService.trunkCount(actor) - capacity
	if over <= 0 then
		return 0, 0
	end
	local trunk = table.clone((actor.Data :: Types.PlayerData).Trunk)
	local kinds: { string } = {}
	for eggId in trunk do
		table.insert(kinds, eggId)
	end
	table.sort(kinds, function(a: string, b: string): boolean
		local priceA, priceB = EggService.sellPrice(actor, a), EggService.sellPrice(actor, b)
		if priceA ~= priceB then
			return priceA < priceB
		end
		return a < b
	end)
	local sold, cash = 0, 0
	for _, eggId in kinds do
		while over > 0 and (trunk[eggId] or 0) > 0 do
			trunk[eggId] -= 1
			if trunk[eggId] == 0 then
				trunk[eggId] = nil
			end
			over -= 1
			sold += 1
			cash += EggService.sellPrice(actor, eggId)
		end
	end
	StateService.set(actor, { "Trunk" }, trunk)
	EconomyService.add(actor, "Cash", cash, EconomyService.Kind.Gameplay, "trunk_overflow")
	notify(actor, "Eggs.TrunkSold", { count = sold, price = cash })
	return sold, cash
end

function EggService.deliver(actor: Actor): Result
	local data = actor.Data :: Types.PlayerData
	local list = table.clone(EggService.carried(actor))
	for eggId, count in data.Trunk do
		for _ = 1, count do
			table.insert(list, eggId)
		end
	end
	local result: Result = { Delivered = 0, Sold = 0, Cash = 0 }
	if #list == 0 then
		return result
	end
	for _, eggId in list do
		local added, price = EggService.addToInventory(actor, eggId, false)
		if added then
			result.Delivered += 1
		else
			result.Sold += 1
			result.Cash += price
		end
	end
	setCarry(actor, {})
	setHot(actor, nil)
	StateService.set(actor, { "Trunk" }, {})
	if result.Delivered == 1 then
		notify(actor, "Eggs.Delivered")
	elseif result.Delivered > 1 then
		notify(actor, "Eggs.DeliveredMany", { count = result.Delivered })
	end
	if result.Sold > 0 then
		notify(actor, "Eggs.OverflowSold", { count = result.Sold, price = result.Cash })
	end
	EggService.Delivered:Fire(actor, list)
	return result
end

function EggService.sell(actor: Actor, eggId: string, count: number): (boolean, any)
	if not Eggs.ById[eggId] then
		return false, Net.Reason.NotFound
	end
	local owned = StateService.get(actor, { "Eggs", eggId })
	if not owned or owned.Free < count then
		return false, Net.Reason.NotFound
	end
	local price = EggService.sellPrice(actor, eggId) * count
	StateService.set(actor, { "Eggs", eggId }, { Free = owned.Free - count, Paid = owned.Paid })
	EconomyService.add(actor, "Cash", price, EconomyService.Kind.Gameplay, eggId)
	notify(actor, "Eggs.Sold", { count = count, price = price })
	return true, { Sold = count, Cash = price }
end

local function tokenRow(eggId: string): any
	for _, row in Events.Play.TokenShop.Eggs do
		if row.Egg == eggId then
			return row
		end
	end
	return nil
end

local function nearTokenDesk(actor: Actor): boolean
	local position = actor:getPosition()
	if not position then
		return false
	end
	local shop = Events.Play.TokenShop
	for _, point in CollectionService:GetTagged("ServicePoint") do
		if point:IsA("BasePart") and point:GetAttribute("Id") == shop.Point then
			return (point.Position - position).Magnitude <= shop.RangeStuds
		end
	end
	return false
end

-- Token eggs go to the inventory as free eggs: tokens are earned, never bought.
function EggService.buyTokenEgg(actor: Actor, eggId: string, skipRange: boolean?): (boolean, string)
	local row = tokenRow(eggId)
	if not row or not Eggs.ById[eggId] then
		return false, Net.Reason.NotFound
	end
	if not skipRange and not nearTokenDesk(actor) then
		return false, Net.Reason.TooFar
	end
	if EggService.inventoryCount(actor) >= Balance.EggInventoryMax then
		return false, Net.Reason.Full
	end
	local price: number = Events.Rewards[row.Price]
	if not EconomyService.spend(actor, row.Currency, price, EconomyService.Kind.Shop, eggId) then
		return false, Net.Reason.CannotAfford
	end
	EggService.addToInventory(actor, eggId, false)
	notify(actor, "Eggs.TokenBought", { egg = Eggs.ById[eggId].Name })
	return true, Net.Reason.Ok
end

function EggService.onOwnPlot(actor: Actor, position: Vector3): boolean
	local index = PlotService.plotOf(actor)
	local plot = index and World.Plots[index]
	if not plot then
		return false
	end
	local x, z = PlotFrame.toLocal(plot, position.X, position.Z)
	return math.abs(x) <= plot.Width / 2 and z >= 0 and z <= plot.Depth
end

local function hasTrunkEggs(actor: Actor): boolean
	return next((actor.Data :: Types.PlayerData).Trunk) ~= nil
end

local function checkActor(actor: Actor)
	local position = actor:getPosition()
	if not position then
		return
	end
	local carry = EggService.carried(actor)
	local was = inside[actor.UserId] or {}
	local now: { [string]: boolean } = {}
	for _, habitat in World.Habitats do
		local dx, dz = position.X - habitat.Center[1], position.Z - habitat.Center[2]
		if dx * dx + dz * dz <= habitat.Radius * habitat.Radius then
			now[habitat.District] = true
		elseif was[habitat.District] then
			for _, eggId in carry do
				if Eggs.ById[eggId].District == habitat.District then
					StatsService.add(actor, "getaways")
					EggService.Getaway:Fire(actor, habitat.District)
					break
				end
			end
		end
	end
	inside[actor.UserId] = now
	if (#carry > 0 or hasTrunkEggs(actor)) and EggService.onOwnPlot(actor, position) then
		EggService.deliver(actor)
	end
end

-- Nest Radar warns its owner the given seconds before dawn, once a night.
local function checkRadar(actor: Actor, left: number, night: number)
	local level = (actor.Data :: Types.PlayerData).Upgrades.nest_radar or 0
	if level <= 0 or radarWarned[actor.UserId] == night then
		return
	end
	if left <= Formulas.upgradeValue("nest_radar", level) then
		radarWarned[actor.UserId] = night
		notify(actor, "Eggs.GoldenSoon", { seconds = math.ceil(left) })
	end
end

local function step(dt: number)
	elapsed += dt
	if elapsed < CHECK_SECONDS then
		return
	end
	elapsed = 0
	local radar = Events.GoldenNestAtDawn and ClockService.isNight()
	local left = if radar then ClockService.secondsUntilChange() else 0
	local night = ClockService.phase()
	for _, actor in ActorService.all() do
		if actor.Data then
			checkActor(actor)
			if radar then
				checkRadar(actor, left, night)
			end
		end
	end
end

local function findNests()
	for _, base in CollectionService:GetTagged(NEST_TAG) do
		local district = base:GetAttribute("District")
		local index = base:GetAttribute("Index")
		local point = base:FindFirstChild("EggPoint")
		if type(district) == "string" and type(index) == "number" and point and point:IsA("Attachment") and Districts.ById[district] then
			local key = nestKey(district, index)
			nests[key] = {
				Key = key,
				District = district,
				Index = index,
				Point = point.WorldPosition,
				Yaw = index * World.HabitatBuild.Nest.EggYawStepDeg,
				EggId = nil,
				Model = nil,
				EmptyAt = 0,
				Timer = nil,
			}
			table.insert(nestKeys, key)
		end
	end
	table.sort(nestKeys)
	for _, child in eggFolder():GetChildren() do
		if nests[child.Name] then
			child:Destroy()
		end
	end
end

local function hookCharacter(actor: Actor)
	local player = actor.Player
	if not player then
		return
	end
	characterHooks[actor.UserId] = player.CharacterRemoving:Connect(function()
		if EggService.returnCarried(actor) > 0 then
			notify(actor, "Eggs.Returned")
		end
	end)
end

local function registerCommands()
	AdminService.register("nests", function()
		return EggService.nests()
	end)
	AdminService.register("setNest", function(arguments)
		EggService.setNest(arguments.Nest, arguments.Egg)
		return EggService.nests()
	end)
	AdminService.register("grabEgg", function(arguments, caller)
		local actor = AdminService.target(arguments, caller)
		if arguments.Hold then
			local ok, reason = EggService.beginHold(actor, arguments.Nest)
			if not ok then
				return { Ok = false, Reason = reason }
			end
			task.wait(Balance.NestGrabHoldSeconds)
		end
		local ok, reason = EggService.grab(actor, arguments.Nest, not arguments.Hold)
		return { Ok = ok, Reason = reason, Carry = EggService.carried(actor) }
	end)
	AdminService.register("giveEgg", function(arguments, caller)
		local actor = AdminService.target(arguments, caller)
		local eggId = arguments.Id
		if not Eggs.ById[eggId] then
			error("no egg named " .. tostring(eggId), 0)
		end
		local added = 0
		for _ = 1, math.max(arguments.Amount or 1, 1) do
			if EggService.addToInventory(actor, eggId, arguments.Flag == true) then
				added += 1
			end
		end
		return { Added = added, Count = EggService.inventoryCount(actor) }
	end, true)
	AdminService.register("sellEggs", function(arguments, caller)
		local actor = AdminService.target(arguments, caller)
		local ok, result = EggService.sell(actor, arguments.Id, arguments.Amount or 1)
		return { Ok = ok, Result = result }
	end)
	AdminService.register("drops", function()
		return EggService.drops()
	end)
	AdminService.register("radarCheck", function(arguments, caller)
		local actor = AdminService.target(arguments, caller)
		radarWarned[actor.UserId] = nil
		return { Night = ClockService.isNight(), Left = ClockService.secondsUntilChange(), Level = (actor.Data :: Types.PlayerData).Upgrades.nest_radar or 0 }
	end)
	AdminService.register("returnEggs", function(arguments, caller)
		return EggService.returnCarried(AdminService.target(arguments, caller))
	end)
	AdminService.register("deliverEggs", function(arguments, caller)
		return EggService.deliver(AdminService.target(arguments, caller))
	end)
end

function EggService.init()
	registerCommands()
end

function EggService.start()
	findNests()
	for _, key in nestKeys do
		local nest = nests[key]
		setEgg(nest, clockEgg(nest.District))
	end
	Log.info(TAG, "%d nests filled", #nestKeys)

	table.insert(connections, ClockService.Dawn:Connect(function()
		reroll()
		EggService.goldenAtDawn()
	end))
	table.insert(connections, ClockService.Dusk:Connect(reroll))
	table.insert(connections, ClockService.Advanced:Connect(function()
		for _, key in nestKeys do
			EggService.refill(key)
		end
	end))

	table.insert(connections, ActorService.Added:Connect(hookCharacter))
	for _, actor in ActorService.all() do
		hookCharacter(actor)
	end
	table.insert(connections, ActorService.Removing:Connect(function(actor: Actor)
		holds[actor.UserId] = nil
		inside[actor.UserId] = nil
		hotOrigins[actor.UserId] = nil
		radarWarned[actor.UserId] = nil
		local timer = hotTimers[actor.UserId]
		if timer then
			task.cancel(timer)
			hotTimers[actor.UserId] = nil
		end
		local hook = characterHooks[actor.UserId]
		if hook then
			hook:Disconnect()
			characterHooks[actor.UserId] = nil
		end
	end))

	Net.on("NestHold", function(player: Player, key: string)
		local actor = ActorService.get(player)
		if actor then
			EggService.beginHold(actor, key)
		end
	end)
	Net.on("NestGrab", function(player: Player, key: string)
		local actor = ActorService.get(player)
		if not actor then
			return false, Net.Reason.NotReady
		end
		return EggService.grab(actor, key)
	end)
	Net.on("SellEggs", function(player: Player, eggId: string, count: number)
		local actor = ActorService.get(player)
		if not actor then
			return false, Net.Reason.NotReady
		end
		return EggService.sell(actor, eggId, count)
	end)
	Net.on("BuyTokenEgg", function(player: Player, eggId: string)
		local actor = ActorService.get(player)
		if not actor then
			return false, Net.Reason.NotReady
		end
		return EggService.buyTokenEgg(actor, eggId)
	end)

	table.insert(connections, RunService.Heartbeat:Connect(step))
end

function EggService.stop()
	for _, connection in connections do
		connection:Disconnect()
	end
	table.clear(connections)
	for _, hook in characterHooks do
		hook:Disconnect()
	end
	table.clear(characterHooks)
	for _, nest in nests do
		if nest.Timer then
			task.cancel(nest.Timer)
			nest.Timer = nil
		end
	end
end

return EggService
