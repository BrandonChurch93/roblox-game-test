--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local Runner = require(Shared.Tests.Runner)
local Types = require(Shared.Types)
local Balance = require(Shared.Config.Balance) :: any
local Pets = require(Shared.Config.Pets) :: any
local Services = script.Parent.Parent:WaitForChild("Services")
local DataService = require(Services.DataService)
local PetService = require(Services.PetService)
local PolicyFlags = require(Services.PolicyFlags)
local SocialService = require(Services.SocialService)
local StateService = require(Services.StateService)
local TradeService = require(Services.TradeService)

local SECONDS_PER_MINUTE = 60
local WAIT_STEP = 0.1
local SETTLE_SECONDS = 1

local function waitFor(seconds: number, done: () -> boolean): boolean
	local start = os.clock()
	while os.clock() - start < seconds do
		if done() then
			return true
		end
		task.wait(WAIT_STEP)
	end
	return done()
end

local function data(actor: Types.Actor): any
	return actor.Data :: any
end

local function pet(petId: string, fields: { [string]: any }?): Types.PetRecord
	local made: any = {
		Id = petId,
		Finish = "Normal",
		Size = "Regular",
		Auras = {},
		Favorite = false,
		Bonded = false,
		Paid = "none",
		Origin = "test",
		HatchedAt = 0,
		Slot = nil,
	}
	for key, value in fields or {} do
		made[key] = value
	end
	return made
end

local function somePets(count: number): { string }
	local list = {}
	for id, row in Pets.ById do
		if row.District then
			table.insert(list, id)
			if #list >= count then
				break
			end
		end
	end
	table.sort(list)
	return list
end

local function trader(name: string): Types.Actor
	local actor = DataService.openSimulated(name, Vector3.new(0, 10, 0)) :: Types.Actor
	StateService.set(actor, { "PlaytimeSeconds" }, Balance.TradeMinPlaytimeMinutes * SECONDS_PER_MINUTE)
	StateService.set(actor, { "Settings", "TradeRequests" }, "everyone")
	PolicyFlags.setForTest(actor, { TradingAllowed = true, PaidRandomRestricted = false })
	return actor
end

local function give(actor: Types.Actor, record: Types.PetRecord): string
	return PetService.receive(actor, record) :: string
end

local function pair(): (Types.Actor, Types.Actor)
	local a = trader("TradeA")
	local b = trader("TradeB")
	return a, b
end

local function opened(a: Types.Actor, b: Types.Actor): boolean
	local asked = TradeService.ask(a, b.UserId)
	local answered = TradeService.answer(b, a.UserId, true)
	return asked and answered and TradeService.current(a) ~= nil and TradeService.current(a) == TradeService.current(b)
end

local function cleanup(...: Types.Actor)
	for _, actor in { ... } do
		if TradeService.current(actor) then
			TradeService.cancel(actor)
		end
		DataService.release(actor)
	end
end

local function run(t: Runner.Context, body: (Types.Actor, Types.Actor) -> ())
	local a, b = pair()
	local ok, failure = pcall(body, a, b)
	cleanup(a, b)
	if not ok then
		error(failure, 0)
	end
end

return function(t: Runner.Context)
	t.describe("Trading", function()
		t.test("a request needs the playtime and the other player's setting; friends only needs a friend", function()
			run(t, function(a, b)
				StateService.set(a, { "PlaytimeSeconds" }, Balance.TradeMinPlaytimeMinutes * SECONDS_PER_MINUTE - 1)
				t.expect(TradeService.askBlocker(a, b)).equal("Playtime")
				t.expect(TradeService.askBlocker(b, a)).equal("TheyPlaytime")
				StateService.set(a, { "PlaytimeSeconds" }, Balance.TradeMinPlaytimeMinutes * SECONDS_PER_MINUTE)
				StateService.set(b, { "Settings", "TradeRequests" }, "off")
				t.expect(TradeService.askBlocker(a, b)).equal("Off")
				StateService.set(b, { "Settings", "TradeRequests" }, "friends")
				t.expect(TradeService.askBlocker(a, b)).equal("FriendsOnly")
				SocialService.setFriends(a, b, true)
				t.expect(TradeService.askBlocker(a, b)).equal(nil)
				SocialService.setFriends(a, b, false)
				t.expect(TradeService.askBlocker(a, a)).equal("Self")
				t.expect(select(2, TradeService.answer(b, a.UserId, true))).equal("not_found")
			end)
		end)

		t.test("Bonded, favorite, slotted and following pets are refused; a paid pet needs both players allowed", function()
			run(t, function(a, b)
				local ids = somePets(1)
				local bonded = give(a, pet(ids[1], { Bonded = true }))
				local favorite = give(a, pet(ids[1], { Favorite = true }))
				local paid = give(a, pet(ids[1], { Paid = "egg" }))
				local plain = give(a, pet(ids[1]))
				local slotted = give(a, pet(ids[1]))
				t.expect((PetService.place(a, slotted, "interior", 1))).equal(true)
				t.expect(TradeService.petBlocker(a, bonded, b)).equal("Bonded")
				t.expect(TradeService.petBlocker(a, favorite, b)).equal("Favorite")
				t.expect(TradeService.petBlocker(a, slotted, b)).equal("Slotted")
				t.expect(TradeService.petBlocker(a, plain, b)).equal(nil)
				t.expect(TradeService.petBlocker(a, paid, b)).equal(nil)
				PolicyFlags.setForTest(b, { TradingAllowed = false })
				t.expect(TradeService.petBlocker(a, paid, b)).equal("Paid")
				t.expect(TradeService.petBlocker(a, plain, b)).equal(nil)
				PolicyFlags.setForTest(b, { TradingAllowed = true })
				PolicyFlags.setForTest(a, { TradingAllowed = false })
				t.expect(TradeService.petBlocker(a, paid, b)).equal("Paid")
				PolicyFlags.setForTest(a, { TradingAllowed = true })
				t.expect(opened(a, b)).equal(true)
				t.expect(select(2, TradeService.offer(a, { bonded }))).equal("not_allowed")
				t.expect(select(2, TradeService.offer(a, { plain, favorite }))).equal("not_allowed")
				t.expect((TradeService.offer(a, { plain, paid }))).equal(true)
			end)
		end)

		t.test("any change clears both Ready marks and stops the countdown; cancel ends it with nothing moved", function()
			run(t, function(a, b)
				local ids = somePets(2)
				local mine = give(a, pet(ids[1]))
				local theirs = give(b, pet(ids[2]))
				t.expect(opened(a, b)).equal(true)
				t.expect((TradeService.offer(a, { mine }))).equal(true)
				t.expect((TradeService.offer(b, { theirs }))).equal(true)
				t.expect((TradeService.ready(a, true))).equal(true)
				t.expect((TradeService.ready(b, true))).equal(true)
				local trade = TradeService.current(a) :: TradeService.Trade
				t.expect(trade.EndsAt ~= nil).truthy()
				t.expect((TradeService.offer(b, {}))).equal(true)
				t.expect({ trade.Ready[a] == true, trade.Ready[b] == true, trade.EndsAt == nil }).deepEqual({ false, false, true })
				t.expect((TradeService.offer(b, { theirs }))).equal(true)
				TradeService.ready(a, true)
				TradeService.ready(b, true)
				t.expect(trade.EndsAt ~= nil).truthy()
				t.expect((TradeService.cancel(b))).equal(true)
				task.wait(Balance.TradeCountdownSeconds + SETTLE_SECONDS)
				t.expect(PetService.get(a, mine) ~= nil and PetService.get(b, theirs) ~= nil).truthy()
				t.expect(StateService.get(a, { "Session", "Trade" })).equal(nil)
				t.expect(#data(a).Trades).equal(0)
			end)
		end)

		t.test("after the countdown the pets swap at once, both logs record it and both profiles save", function()
			run(t, function(a, b)
				local ids = somePets(3)
				local mine = { give(a, pet(ids[1])), give(a, pet(ids[2])) }
				local theirs = give(b, pet(ids[3]))
				local aBefore, bBefore = PetService.storageCount(a), PetService.storageCount(b)
				t.expect(opened(a, b)).equal(true)
				TradeService.offer(a, mine)
				TradeService.offer(b, { theirs })
				TradeService.ready(a, true)
				TradeService.ready(b, true)
				task.wait(Balance.TradeCountdownSeconds - SETTLE_SECONDS)
				t.expect(PetService.get(a, mine[1]) ~= nil).truthy()
				t.expect(waitFor(Balance.TradeCountdownSeconds, function()
					return TradeService.current(a) == nil
				end)).equal(true)
				t.expect(PetService.get(a, mine[1])).equal(nil)
				t.expect(PetService.get(b, theirs)).equal(nil)
				t.expect({ PetService.storageCount(a), PetService.storageCount(b) }).deepEqual({ aBefore - 1, bBefore + 1 })
				local gotA, gotB = {}, {}
				for _, record in data(a).Pets do
					table.insert(gotA, record.Id)
				end
				for _, record in data(b).Pets do
					table.insert(gotB, record.Id)
				end
				t.expect(table.find(gotA, ids[3]) ~= nil).truthy()
				t.expect(table.find(gotB, ids[1]) ~= nil and table.find(gotB, ids[2]) ~= nil).truthy()
				local logA = data(a).Trades[#data(a).Trades]
				local logB = data(b).Trades[#data(b).Trades]
				t.expect({ logA.With, logA.Gave, logA.Got }).deepEqual({ b.UserId, { ids[1], ids[2] }, { ids[3] } })
				t.expect({ logB.With, logB.Gave, logB.Got }).deepEqual({ a.UserId, { ids[3] }, { ids[1], ids[2] } })
				t.expect(waitFor(5, function()
					local savedA = (a :: any).Profile.LastSavedData
					local savedB = (b :: any).Profile.LastSavedData
					return savedA ~= nil and savedB ~= nil and #savedA.Trades == #data(a).Trades and #savedB.Trades == #data(b).Trades
				end)).equal(true)
			end)
		end)

		t.test("a swap that would overfill storage is refused and both sides stay as they were", function()
			run(t, function(a, b)
				local ids = somePets(1)
				local mine = {}
				for _ = 1, 2 do
					table.insert(mine, give(a, pet(ids[1])))
				end
				StateService.set(b, { "PetStorageExtra" }, PetService.storageCount(b) + 1 - Balance.PetStorageBase)
				t.expect(opened(a, b)).equal(true)
				TradeService.offer(a, mine)
				local trade = TradeService.current(a) :: TradeService.Trade
				t.expect(select(2, TradeService.complete(trade))).equal("full")
				t.expect(PetService.get(a, mine[1]) ~= nil and PetService.get(a, mine[2]) ~= nil).truthy()
				t.expect(trade.Open).equal(true)
			end)
		end)
	end)
end
