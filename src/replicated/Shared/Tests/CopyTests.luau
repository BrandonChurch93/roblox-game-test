--!strict
local Shared = script.Parent.Parent
local Config = Shared.Config
local Copy = require(Shared.Copy)
local Runner = require(script.Parent.Runner)
local Vectors = require(script.Parent.Vectors) :: any
local Roles = require(Config.Roles) :: any
local Badges = require(Config.Badges) :: any
local Events = require(Config.Events) :: any
local Monetization = require(Config.Monetization) :: any
local Balance = require(Config.Balance) :: any

local function byId(list: { any }, id: string): any
	for _, row in list do
		if row.Id == id then
			return row
		end
	end
	return nil
end

local function findRow(moduleName: string, rowId: string): any
	if moduleName == "Roles" then
		return Roles.ById[rowId]
	elseif moduleName == "Badges" then
		return byId(Badges.List, rowId)
	elseif moduleName == "Events" then
		return byId(Events.Weather, rowId) or byId(Events.CityEvents, rowId)
	elseif moduleName == "Monetization.Passes" then
		return byId(Monetization.Passes, rowId)
	elseif moduleName == "Monetization.Products" then
		return byId(Monetization.Products, rowId)
	elseif moduleName == "Monetization.Subscription" then
		return Monetization.Subscription
	end
	error("unknown module " .. moduleName, 0)
end

return function(t: Runner.Context)
	t.describe("copyFill", function()
		for index, case in Vectors.copyFill do
			t.test(index .. " " .. case.module .. " " .. case.row .. " " .. case.field, function()
				local row = findRow(case.module, case.row)
				t.expect(row ~= nil).truthy()
				local stored = row[case.field]
				local position: number? = nil
				if case.index > 0 then
					stored = stored[case.index]
					position = case.index
				end
				t.expect(stored).equal(case.template)
				t.expect(Copy.row(row, case.field, position)).equal(case.text)
				t.expect(Copy.fill(case.template, row.Fill, row)).equal(case.text)
			end)
		end
	end)

	t.describe("fillNumber", function()
		for _, case in Vectors.fillNumber do
			t.test("value " .. tostring(case.value), function()
				t.expect(Copy.fillNumber(case.value)).equal(case.text)
			end)
		end
	end)

	t.describe("Copy", function()
		t.test("resolve reads a Config path", function()
			t.expect(Copy.resolve("Balance.VipCashBonus", nil)).equal(Balance.VipCashBonus)
		end)
		t.test("resolve reads the row through Self", function()
			t.expect(Copy.resolve("Self.Payload.Minutes", { Payload = { Minutes = 7 } })).equal(7)
		end)
		t.test("resolve throws on a path that leads nowhere", function()
			t.expect(function()
				Copy.resolve("Balance.NoSuchKeyAnywhere", nil)
			end).throws()
			t.expect(function()
				Copy.resolve("NoSuchModule.Key", nil)
			end).throws()
		end)
		t.test("convert kinds", function()
			t.expect(Copy.convert(0.25, "percent")).near(25)
			t.expect(Copy.convert(0.5, "inverse")).near(2)
			t.expect(Copy.convert(120, "div60")).near(2)
			t.expect(Copy.convert(7200, "div3600")).near(2)
			t.expect(Copy.convert(3, "number")).equal(3)
			t.expect(Copy.convert(3, nil)).equal(3)
			t.expect(function()
				Copy.convert(3, "nonsense")
			end).throws()
		end)
		t.test("quest text takes the target", function()
			t.expect(Copy.quest("Grab {n} eggs", 15)).equal("Grab 15 eggs")
			t.expect(Copy.quest("Grab {n} eggs", 1, "Grab an egg")).equal("Grab an egg")
			t.expect(Copy.quest("Grab {n} eggs", 2, "Grab an egg")).equal("Grab 2 eggs")
		end)
		t.test("named fills by name and leaves unknown names", function()
			t.expect(Copy.named("Need {amount} more {thing}", { amount = "$5" })).equal("Need $5 more {thing}")
		end)
		t.test("placeholders lists the names in order", function()
			t.expect(Copy.placeholders("{a} and {b}")).deepEqual({ "a", "b" })
		end)
		t.test("text with no fill table is returned as stored", function()
			t.expect(Copy.fill("Plain line.", nil, {})).equal("Plain line.")
		end)
	end)
end
