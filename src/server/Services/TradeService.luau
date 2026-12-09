--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local Net = require(Shared.Net)
local Signal = require(Shared.Signal)
local Types = require(Shared.Types)
local Balance = require(Shared.Config.Balance) :: any
local ActorService = require(script.Parent.ActorService)
local AdminService = require(script.Parent.AdminService)
local AnalyticsHub = require(script.Parent.AnalyticsHub)
local ClockService = require(script.Parent.ClockService)
local DataService = require(script.Parent.DataService)
local PetService = require(script.Parent.PetService)
local PolicyFlags = require(script.Parent.PolicyFlags)
local SocialService = require(script.Parent.SocialService)
local StateService = require(script.Parent.StateService)

local TradeService = {}

type Actor = Types.Actor
export type Trade = {
	Id: number,
	Sides: { Actor },
	Offers: { [Actor]: { string } },
	Ready: { [Actor]: boolean },
	EndsAt: number?,
	Timer: thread?,
	Open: boolean,
}

local SECONDS_PER_MINUTE = 60
local TRADE_PATH = { "Session", "Trade" }
local ASKS_PATH = { "Session", "TradeAsks" }
local NOT_PAID = "none"
local MODE_OFF = "off"
local MODE_FRIENDS = "friends"

TradeService.Completed = Signal.new() :: Signal.Signal<Actor, Actor, { [string]: any }>

local trades: { [Actor]: Trade } = {}
local asks: { [number]: { [number]: number } } = {}
local nextId = 0

local function data(actor: Actor): Types.PlayerData
	return actor.Data :: Types.PlayerData
end

local function notify(actor: Actor, key: string, values: { [string]: any }?)
	if actor.Player then
		Net.fire("Notice", actor.Player, key, values)
	end
end

local function otherSide(trade: Trade, actor: Actor): Actor
	return if trade.Sides[1] == actor then trade.Sides[2] else trade.Sides[1]
end

function TradeService.current(actor: Actor): Trade?
	return trades[actor]
end

-- Why this actor may not trade at all, as a Trade notice key, or nil.
function TradeService.blocker(actor: Actor): string?
	if not actor.Data then
		return "NotReady"
	end
	if data(actor).PlaytimeSeconds < Balance.TradeMinPlaytimeMinutes * SECONDS_PER_MINUTE then
		return "Playtime"
	end
	if trades[actor] then
		return "Busy"
	end
	return nil
end

-- Why from may not send a request to to, or nil.
function TradeService.askBlocker(from: Actor, to: Actor): string?
	if from == to then
		return "Self"
	end
	local own = TradeService.blocker(from)
	if own then
		return own
	end
	local theirs = TradeService.blocker(to)
	if theirs then
		return "They" .. theirs
	end
	local mode = data(to).Settings.TradeRequests
	if mode == MODE_OFF then
		return "Off"
	end
	if mode == MODE_FRIENDS and not SocialService.areFriends(from, to) then
		return "FriendsOnly"
	end
	return nil
end

-- Why a pet may not go on the table in a trade with other, or nil. Paid pets move only between players allowed paid items.
function TradeService.petBlocker(actor: Actor, uid: string, other: Actor?): string?
	local record = PetService.get(actor, uid)
	if not record then
		return "Gone"
	end
	if record.Bonded then
		return "Bonded"
	end
	if record.Favorite then
		return "Favorite"
	end
	if record.Slot ~= nil then
		return "Slotted"
	end
	if table.find(data(actor).Followers, uid) then
		return "Following"
	end
	if PetService.isAway(actor, uid) then
		return "Away"
	end
	if record.Paid ~= NOT_PAID and not (PolicyFlags.canTrade(actor) and (other == nil or PolicyFlags.canTrade(other))) then
		return "Paid"
	end
	return nil
end

local function petView(actor: Actor, uid: string): { [string]: any }
	local record = PetService.get(actor, uid) :: any
	return { Uid = uid, Id = record.Id, Finish = record.Finish, Size = record.Size, Paid = record.Paid, Auras = record.Auras }
end

local function publish(trade: Trade)
	for _, actor in trade.Sides do
		local other = otherSide(trade, actor)
		local theirs = {}
		for _, uid in trade.Offers[other] do
			if PetService.get(other, uid) then
				table.insert(theirs, petView(other, uid))
			end
		end
		StateService.set(actor, TRADE_PATH, if trade.Open
			then {
				Id = trade.Id,
				With = other.UserId,
				WithName = other.Name,
				Mine = table.clone(trade.Offers[actor]),
				Theirs = theirs,
				MineReady = trade.Ready[actor] == true,
				TheirsReady = trade.Ready[other] == true,
				EndsAt = trade.EndsAt,
			}
			else nil)
	end
end

local function stopCountdown(trade: Trade)
	if trade.Timer then
		task.cancel(trade.Timer)
		trade.Timer = nil
	end
	trade.EndsAt = nil
end

local function close(trade: Trade, noticeKey: string?, by: Actor?)
	if not trade.Open then
		return
	end
	stopCountdown(trade)
	trade.Open = false
	for _, actor in trade.Sides do
		if trades[actor] == trade then
			trades[actor] = nil
		end
		if noticeKey and actor ~= by then
			notify(actor, noticeKey, { name = (by or otherSide(trade, actor)).Name })
		end
	end
	publish(trade)
end

local function setAsks(actor: Actor)
	local list: { [string]: any } = {}
	for fromId, expires in asks[actor.UserId] or {} do
		local from = ActorService.byUserId(fromId)
		if from then
			list[tostring(fromId)] = { Name = from.Name, ExpiresAt = expires }
		end
	end
	StateService.set(actor, ASKS_PATH, list)
end

function TradeService.ask(from: Actor, toUserId: number): (boolean, string)
	local to = ActorService.byUserId(toUserId)
	if not to then
		return false, Net.Reason.NotFound
	end
	local blocked = TradeService.askBlocker(from, to)
	if blocked then
		notify(from, "Trade.Refused." .. blocked, { name = to.Name, minutes = Balance.TradeMinPlaytimeMinutes })
		return false, Net.Reason.NotAllowed
	end
	local set = asks[to.UserId] or {}
	asks[to.UserId] = set
	set[from.UserId] = ClockService.now() + Balance.TradeAskSeconds
	setAsks(to)
	notify(to, "Trade.Asked", { name = from.Name })
	task.delay(Balance.TradeAskSeconds, function()
		local still = asks[to.UserId]
		if still and still[from.UserId] and still[from.UserId] <= ClockService.now() then
			still[from.UserId] = nil
			if ActorService.isActive(to) then
				setAsks(to)
			end
		end
	end)
	return true, Net.Reason.Ok
end

local function open(a: Actor, b: Actor): Trade
	nextId += 1
	local trade: Trade = {
		Id = nextId,
		Sides = { a, b },
		Offers = { [a] = {}, [b] = {} },
		Ready = {},
		EndsAt = nil,
		Timer = nil,
		Open = true,
	}
	trades[a] = trade
	trades[b] = trade
	publish(trade)
	return trade
end

function TradeService.answer(to: Actor, fromUserId: number, accept: boolean): (boolean, string)
	local set = asks[to.UserId]
	local expires = set and set[fromUserId]
	if set then
		set[fromUserId] = nil
	end
	setAsks(to)
	local from = ActorService.byUserId(fromUserId)
	if not expires or expires < ClockService.now() or not from then
		return false, Net.Reason.NotFound
	end
	if not accept then
		notify(from, "Trade.Declined", { name = to.Name })
		return true, Net.Reason.Ok
	end
	local blocked = TradeService.askBlocker(from, to)
	if blocked then
		notify(to, "Trade.Refused." .. blocked, { name = from.Name, minutes = Balance.TradeMinPlaytimeMinutes })
		return false, Net.Reason.NotAllowed
	end
	open(from, to)
	notify(from, "Trade.Opened", { name = to.Name })
	return true, Net.Reason.Ok
end

-- Any change to either offer clears both Ready marks and stops the countdown.
local function changed(trade: Trade)
	stopCountdown(trade)
	trade.Ready = {}
	publish(trade)
end

function TradeService.offer(actor: Actor, uids: { string }): (boolean, string)
	local trade = trades[actor]
	if not trade then
		return false, Net.Reason.NotFound
	end
	if #uids > Balance.TradeMaxPetsPerSide then
		return false, Net.Reason.Full
	end
	local other = otherSide(trade, actor)
	local seen: { [string]: boolean } = {}
	for _, uid in uids do
		if seen[uid] then
			return false, Net.Reason.BadArguments
		end
		seen[uid] = true
		local blocked = TradeService.petBlocker(actor, uid, other)
		if blocked then
			notify(actor, "Trade.Pet." .. blocked, { name = other.Name })
			return false, Net.Reason.NotAllowed
		end
	end
	trade.Offers[actor] = table.clone(uids)
	changed(trade)
	return true, Net.Reason.Ok
end

local function room(actor: Actor, giving: number, getting: number): boolean
	return PetService.storageCount(actor) - giving + getting <= PetService.storageCap(actor)
end

local function logEntry(actor: Actor, other: Actor, gave: { string }, got: { string })
	local list = table.clone(data(actor).Trades)
	table.insert(list, { With = other.UserId, WithName = other.Name, At = ClockService.now(), Gave = gave, Got = got })
	while #list > Balance.TradeLogMax do
		table.remove(list, 1)
	end
	StateService.set(actor, { "Trades" }, list)
end

-- Everything is checked again, then both sides move with no yield in between, so a pet is never on both sides or neither.
function TradeService.complete(trade: Trade): (boolean, string)
	if not trade.Open then
		return false, Net.Reason.NotFound
	end
	local a, b = trade.Sides[1], trade.Sides[2]
	for _, side in trade.Sides do
		local other = otherSide(trade, side)
		if not ActorService.isActive(side) then
			close(trade, "Trade.Left", side)
			return false, Net.Reason.NotFound
		end
		for _, uid in trade.Offers[side] do
			if TradeService.petBlocker(side, uid, other) then
				changed(trade)
				notify(a, "Trade.Changed")
				notify(b, "Trade.Changed")
				return false, Net.Reason.NotAllowed
			end
		end
	end
	if not room(a, #trade.Offers[a], #trade.Offers[b]) or not room(b, #trade.Offers[b], #trade.Offers[a]) then
		changed(trade)
		notify(a, "Trade.NoRoom")
		notify(b, "Trade.NoRoom")
		return false, Net.Reason.Full
	end
	local moving: { [Actor]: { Types.PetRecord } } = { [a] = {}, [b] = {} }
	for _, side in trade.Sides do
		for _, uid in trade.Offers[side] do
			table.insert(moving[side], PetService.take(side, uid) :: Types.PetRecord)
		end
	end
	local ids: { [Actor]: { string } } = { [a] = {}, [b] = {} }
	for _, side in trade.Sides do
		local other = otherSide(trade, side)
		for _, record in moving[side] do
			local copy = table.clone(record)
			copy.Favorite = false
			PetService.receive(other, copy)
			PetService.addToIndex(other, record.Id)
			table.insert(ids[side], record.Id)
		end
	end
	logEntry(a, b, ids[a], ids[b])
	logEntry(b, a, ids[b], ids[a])
	close(trade)
	for _, side in trade.Sides do
		local other = otherSide(trade, side)
		DataService.save(side)
		PetService.refresh(side)
		if side.Player then
			Net.fire("TradeDone", side.Player, { With = other.Name, Gave = ids[side], Got = ids[other] })
		end
		AnalyticsHub.custom(side, "trade_done", #ids[side] + #ids[other])
	end
	TradeService.Completed:Fire(a, b, { Gave = ids[a], Got = ids[b] })
	return true, Net.Reason.Ok
end

function TradeService.ready(actor: Actor, on: boolean): (boolean, string)
	local trade = trades[actor]
	if not trade then
		return false, Net.Reason.NotFound
	end
	if on and #trade.Offers[trade.Sides[1]] + #trade.Offers[trade.Sides[2]] == 0 then
		return false, Net.Reason.Empty
	end
	if not on then
		changed(trade)
		return true, Net.Reason.Ok
	end
	trade.Ready[actor] = true
	local other = otherSide(trade, actor)
	if trade.Ready[other] and not trade.Timer then
		trade.EndsAt = ClockService.now() + Balance.TradeCountdownSeconds
		trade.Timer = task.delay(Balance.TradeCountdownSeconds, function()
			trade.Timer = nil
			if trade.Open and trade.Ready[actor] and trade.Ready[other] then
				TradeService.complete(trade)
			end
		end)
	end
	publish(trade)
	return true, Net.Reason.Ok
end

function TradeService.cancel(actor: Actor): (boolean, string)
	local trade = trades[actor]
	if not trade then
		return false, Net.Reason.NotFound
	end
	close(trade, "Trade.Cancelled", actor)
	return true, Net.Reason.Ok
end

local function withActor(handler: (Actor, ...any) -> (boolean, string))
	return function(player: Player, ...: any)
		local actor = ActorService.get(player)
		if not actor or not actor.Data then
			return false, Net.Reason.NotReady
		end
		return handler(actor, ...)
	end
end

function TradeService.init()
	AdminService.register("tradeAsk", function(arguments, caller)
		local actor = AdminService.target(arguments, caller)
		local ok, reason = TradeService.ask(actor, tonumber(arguments.Other) or 0)
		return { Ok = ok, Reason = reason }
	end)
	AdminService.register("tradeAnswer", function(arguments, caller)
		local actor = AdminService.target(arguments, caller)
		local ok, reason = TradeService.answer(actor, tonumber(arguments.Other) or 0, arguments.Flag ~= false)
		return { Ok = ok, Reason = reason }
	end)
	AdminService.register("tradeOffer", function(arguments, caller)
		local actor = AdminService.target(arguments, caller)
		local ok, reason = TradeService.offer(actor, arguments.Uids or {})
		return { Ok = ok, Reason = reason }
	end)
	AdminService.register("tradeReady", function(arguments, caller)
		local actor = AdminService.target(arguments, caller)
		local ok, reason = TradeService.ready(actor, arguments.Flag ~= false)
		return { Ok = ok, Reason = reason }
	end)
	AdminService.register("tradeCancel", function(arguments, caller)
		local actor = AdminService.target(arguments, caller)
		local ok, reason = TradeService.cancel(actor)
		return { Ok = ok, Reason = reason }
	end)
end

function TradeService.start()
	Net.on("TradeAsk", withActor(TradeService.ask))
	Net.on("TradeAnswer", withActor(TradeService.answer))
	Net.on("TradeOffer", withActor(TradeService.offer))
	Net.on("TradeReady", withActor(TradeService.ready))
	Net.on("TradeCancel", withActor(TradeService.cancel))
	ActorService.Removing:Connect(function(actor: Actor)
		local trade = trades[actor]
		if trade then
			close(trade, "Trade.Left", actor)
		end
		asks[actor.UserId] = nil
		for _, set in asks do
			set[actor.UserId] = nil
		end
	end)
end

return TradeService
