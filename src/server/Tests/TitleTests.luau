--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local IndexBook = require(Shared.IndexBook)
local Runner = require(Shared.Tests.Runner)
local TitleRules = require(Shared.TitleRules)
local Types = require(Shared.Types)
local Badges = require(Shared.Config.Badges) :: any
local Pets = require(Shared.Config.Pets) :: any
local Races = require(Shared.Config.Races) :: any
local Sprint = require(Shared.Config.Sprint) :: any
local Titles = require(Shared.Config.Titles) :: any
local Services = script.Parent.Parent:WaitForChild("Services")
local DataService = require(Services.DataService)
local IncubatorService = require(Services.IncubatorService)
local PolicyFlags = require(Services.PolicyFlags)
local StateService = require(Services.StateService)
local StatsService = require(Services.StatsService)
local TitleService = require(Services.TitleService)

local FAKE_USER_ID = -996000
local nextFake = FAKE_USER_ID

local function fakeActor(): Types.Actor
	nextFake -= 1
	local actor = {
		UserId = nextFake,
		Name = "TitleFake" .. math.abs(nextFake),
		Player = nil,
		Simulated = true,
		Data = DataService.template(),
		Profile = nil,
		getPosition = function()
			return Vector3.new(0, 10, 0)
		end,
	}
	PolicyFlags.setForTest(actor :: any, { PaidRandomRestricted = false })
	return actor :: any
end

local function data(actor: Types.Actor): any
	return actor.Data :: any
end

local function titleOf(kind: string): any
	for _, row in Titles.List do
		if row.Unlock.Kind == kind and (kind ~= "rank" or row.Unlock.Value > 0) then
			return row
		end
	end
	error("no title of kind " .. kind)
end

local function badgeOf(kind: string): any
	for _, row in Badges.List do
		if row.Trigger.Kind == kind then
			return row
		end
	end
	error("no badge of kind " .. kind)
end

local function fillIndex(actor: Types.Actor, count: number)
	local seen: { [string]: boolean } = {}
	local placed = 0
	for _, page in IndexBook.pages() do
		if page.Id ~= IndexBook.SPECIALS then
			for _, id in page.Pets do
				if placed < count then
					seen[id] = true
					placed += 1
				end
			end
		end
	end
	assert(IndexBook.districtFound(seen) == count, "fillIndex")
	data(actor).Index = seen
end

local function goldEverywhere(actor: Types.Actor, except: string?)
	for _, route in Races.Routes do
		data(actor).Races[route.Id] = { BestTime = 1, Medal = if route.Id == except then "Silver" else "Gold" }
	end
end

local function petOfRarity(rarity: string): string
	for id, row in Pets.ById do
		if row.Rarity == rarity then
			return id
		end
	end
	error("no pet of rarity " .. rarity)
end

-- Each case sets data just below the line, checks, then at the line: a title is held at its value and not before.
local function heldAtLine(t: Runner.Context, row: any, below: (Types.Actor) -> (), at: (Types.Actor) -> ())
	local actor = fakeActor()
	below(actor)
	t.expect({ row.Id, TitleService.holds(actor, row.Id) }).deepEqual({ row.Id, false })
	at(actor)
	t.expect({ row.Id, TitleService.holds(actor, row.Id) }).deepEqual({ row.Id, true })
end

return function(t: Runner.Context)
	t.describe("Titles", function()
		t.test("rank: held from its Rank", function()
			local row = titleOf("rank")
			heldAtLine(t, row, function(actor)
				data(actor).Rank = row.Unlock.Value - 1
			end, function(actor)
				data(actor).Rank = row.Unlock.Value
			end)
		end)

		t.test("index_count: held from that many district pets discovered", function()
			local row = titleOf("index_count")
			heldAtLine(t, row, function(actor)
				fillIndex(actor, row.Unlock.Value - 1)
			end, function(actor)
				fillIndex(actor, row.Unlock.Value)
			end)
		end)

		t.test("sprint_max: held at the top Sprint level", function()
			heldAtLine(t, titleOf("sprint_max"), function(actor)
				data(actor).Sprint.Level = Sprint.MaxLevel - 1
			end, function(actor)
				data(actor).Sprint.Level = Sprint.MaxLevel
			end)
		end)

		t.test("vehicles_owned: held from that many cars bought with cash", function()
			local row = titleOf("vehicles_owned")
			heldAtLine(t, row, function(actor)
				data(actor).Stats.vehicles_bought = row.Unlock.Value - 1
			end, function(actor)
				data(actor).Stats.vehicles_bought = row.Unlock.Value
			end)
		end)

		t.test("gold_all_routes: held with Gold on every route, not with one Silver", function()
			heldAtLine(t, titleOf("gold_all_routes"), function(actor)
				goldEverywhere(actor, Races.Routes[#Races.Routes].Id)
			end, function(actor)
				goldEverywhere(actor)
			end)
		end)

		t.test("stat: every stat title is held at its value and not before, the call titles included", function()
			local callTitles = { fire_chief = false, sneak_catcher = false, pet_finder = false }
			for _, row in Titles.List do
				if row.Unlock.Kind == "stat" then
					heldAtLine(t, row, function(actor)
						StatsService.add(actor, row.Unlock.Stat, row.Unlock.Value - 1)
					end, function(actor)
						StatsService.add(actor, row.Unlock.Stat, 1)
					end)
					if callTitles[row.Id] ~= nil then
						callTitles[row.Id] = true
					end
				end
			end
			t.expect(callTitles).deepEqual({ fire_chief = true, sneak_catcher = true, pet_finder = true })
		end)

		t.test("pass: held only while the pass is owned, and the active title falls back when it goes", function()
			local row = titleOf("pass")
			local actor = fakeActor()
			t.expect(TitleService.holds(actor, row.Id)).equal(false)
			t.expect(select(2, TitleService.setTitle(actor, row.Id))).equal("not_allowed")
			StateService.set(actor, { "Session", "Passes", row.Unlock.Pass }, true)
			t.expect((TitleService.setTitle(actor, row.Id))).equal(true)
			t.expect(data(actor).Cosmetics.ActiveTitle).equal(row.Id)
			StateService.set(actor, { "Session", "Passes", row.Unlock.Pass }, nil)
			TitleService.check(actor)
			t.expect(data(actor).Cosmetics.ActiveTitle).equal(Titles.DefaultTitle)
		end)

		t.test("season_reward and membership_once: held once granted and stored", function()
			for _, kind in { "season_reward", "membership_once" } do
				heldAtLine(t, titleOf(kind), function() end, function(actor)
					data(actor).Cosmetics.Titles[titleOf(kind).Id] = true
				end)
			end
		end)

		t.test("every title row has an unlock kind the rules know", function()
			local known = { rank = true, index_count = true, sprint_max = true, vehicles_owned = true, gold_all_routes = true, stat = true, pass = true, season_reward = true, membership_once = true }
			for _, row in Titles.List do
				t.expect({ row.Id, known[row.Unlock.Kind] }).deepEqual({ row.Id, true })
			end
			t.expect(TitleRules.holds(DataService.template(), Titles.DefaultTitle)).equal(true)
		end)
	end)

	t.describe("Badges", function()
		local function earnedAfter(actor: Types.Actor, id: string, act: () -> ()): boolean
			local before = TitleService.hasBadge(actor, id)
			act()
			return not before and TitleService.hasBadge(actor, id)
		end

		local function dataBadge(kind: string, below: (Types.Actor) -> (), at: (Types.Actor) -> ())
			local row = badgeOf(kind)
			local actor = fakeActor()
			below(actor)
			TitleService.check(actor)
			t.expect({ row.Id, TitleService.hasBadge(actor, row.Id) }).deepEqual({ row.Id, false })
			at(actor)
			TitleService.check(actor)
			t.expect({ row.Id, TitleService.hasBadge(actor, row.Id) }).deepEqual({ row.Id, true })
		end

		t.test("join: earned on the first check", function()
			local actor = fakeActor()
			t.expect(earnedAfter(actor, badgeOf("join").Id, function()
				TitleService.check(actor)
			end)).equal(true)
		end)

		t.test("stat: earned when the stat reaches its value", function()
			for _, row in Badges.List do
				if row.Trigger.Kind == "stat" then
					local actor = fakeActor()
					TitleService.check(actor)
					if row.Trigger.Value > 1 then
						StatsService.add(actor, row.Trigger.Stat, row.Trigger.Value - 1)
					end
					t.expect({ row.Id, TitleService.hasBadge(actor, row.Id) }).deepEqual({ row.Id, false })
					t.expect({ row.Id, earnedAfter(actor, row.Id, function()
						StatsService.add(actor, row.Trigger.Stat, 1)
					end) }).deepEqual({ row.Id, true })
				end
			end
		end)

		t.test("home_tier, reach, rank, index_count and gold_all_routes: earned at the line", function()
			local home = badgeOf("home_tier")
			dataBadge("home_tier", function(actor)
				data(actor).Home.Tier = home.Trigger.Value - 1
			end, function(actor)
				data(actor).Home.Tier = home.Trigger.Value
			end)
			local reach = badgeOf("reach")
			dataBadge("reach", function(actor)
				data(actor).Reach = reach.Trigger.Value - 1
			end, function(actor)
				data(actor).Reach = reach.Trigger.Value
			end)
			local rank = badgeOf("rank")
			dataBadge("rank", function(actor)
				data(actor).Rank = rank.Trigger.Value - 1
			end, function(actor)
				data(actor).Rank = rank.Trigger.Value
			end)
			local index = badgeOf("index_count")
			dataBadge("index_count", function(actor)
				fillIndex(actor, index.Trigger.Value - 1)
			end, function(actor)
				fillIndex(actor, index.Trigger.Value)
			end)
			dataBadge("gold_all_routes", function(actor)
				goldEverywhere(actor, Races.Routes[1].Id)
			end, function(actor)
				goldEverywhere(actor)
			end)
		end)

		t.test("hatch_rarity: a hatch of exactly that rarity, not a rarer one", function()
			local row = badgeOf("hatch_rarity")
			local actor = fakeActor()
			local other = nil
			for _, candidate in Badges.List do
				if candidate.Trigger.Kind == "hatch_rarity" and candidate.Trigger.Value ~= row.Trigger.Value then
					other = candidate.Trigger.Value
					break
				end
			end
			IncubatorService.Hatched:Fire(actor, { Pet = petOfRarity(other), Finish = "Normal", Size = "Regular" })
			t.expect(TitleService.hasBadge(actor, row.Id)).equal(false)
			IncubatorService.Hatched:Fire(actor, { Pet = petOfRarity(row.Trigger.Value), Finish = "Normal", Size = "Regular" })
			t.expect(TitleService.hasBadge(actor, row.Id)).equal(true)
		end)

		t.test("hatch_size: a hatch of that size", function()
			local row = badgeOf("hatch_size")
			local actor = fakeActor()
			IncubatorService.Hatched:Fire(actor, { Pet = petOfRarity("Common"), Finish = "Normal", Size = "Regular" })
			t.expect(TitleService.hasBadge(actor, row.Id)).equal(false)
			IncubatorService.Hatched:Fire(actor, { Pet = petOfRarity("Common"), Finish = "Normal", Size = row.Trigger.Value })
			t.expect(TitleService.hasBadge(actor, row.Id)).equal(true)
		end)

		t.test("own_finish: by hatch, and by owning one from a fuse", function()
			local row = badgeOf("own_finish")
			local hatched = fakeActor()
			IncubatorService.Hatched:Fire(hatched, { Pet = petOfRarity("Common"), Finish = row.Trigger.Value, Size = "Regular" })
			t.expect(TitleService.hasBadge(hatched, row.Id)).equal(true)
			dataBadge("own_finish", function() end, function(actor)
				data(actor).Pets.fused = {
					Id = petOfRarity("Common"),
					Finish = row.Trigger.Value,
					Size = "Regular",
					Auras = {},
					Favorite = false,
					Bonded = false,
					Paid = "none",
					Origin = "fuse",
					HatchedAt = 0,
					Slot = nil,
				}
			end)
		end)

		t.test("a badge with id zero is earned for the session without calling the platform, and only once", function()
			local actor = fakeActor()
			local count = 0
			local connection = TitleService.BadgeEarned:Connect(function(who)
				if who == actor then
					count += 1
				end
			end)
			TitleService.check(actor)
			TitleService.check(actor)
			connection:Disconnect()
			t.expect(count > 0).truthy()
			local again = 0
			local second = TitleService.BadgeEarned:Connect(function(who)
				if who == actor then
					again += 1
				end
			end)
			TitleService.check(actor)
			second:Disconnect()
			t.expect(again).equal(0)
			t.expect(next(data(actor).BadgesAwarded)).equal(nil)
		end)
	end)
end
