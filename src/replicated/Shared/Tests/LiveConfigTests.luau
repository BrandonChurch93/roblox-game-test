--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local CityEventRules = require(Shared.CityEventRules)
local LiveConfig = require(Shared.LiveConfig)
local Runner = require(Shared.Tests.Runner)
local ShopRules = require(Shared.ShopRules)
local Balance = require(Shared.Config.Balance) :: any
local Events = require(Shared.Config.Events) :: any
local Game = require(Shared.Config.Game) :: any
local Rewards = require(Shared.Config.Rewards) :: any

-- Runs `body` with these live values in place of the real source, then puts the real source back.
local function withLive(values: { [string]: any }, body: () -> ())
	local real = LiveConfig.source()
	LiveConfig.setSource(function(key: string): any
		return values[key]
	end)
	local ok, why = pcall(body)
	LiveConfig.setSource(real)
	if not ok then
		error(why, 0)
	end
end

return function(t: Runner.Context)
	t.describe("LiveConfig", function()
		t.test("every live key has a default in Config and nothing else reads as live", function()
			t.expect(#LiveConfig.keys()).equal(#Game.LiveKeys)
			withLive({}, function()
				for _, key in LiveConfig.keys() do
					t.expect(LiveConfig.default(key) ~= nil).equal(true)
				end
				t.expect(LiveConfig.get("GlobalCashMultiplier")).equal(Balance.GlobalCashMultiplier)
				t.expect(#LiveConfig.get("Codes")).equal(#Rewards.Codes)
			end)
			t.expect(pcall(LiveConfig.get, "NotAKey")).equal(false)
		end)

		t.test("a live value of the wrong shape leaves the Config value", function()
			withLive({ GlobalCashMultiplier = "2", WeatherChance = { 1 }, Codes = { { Code = 5 } }, CityEventWeights = { not_an_event = 5 } }, function()
				t.expect(LiveConfig.get("GlobalCashMultiplier")).equal(Balance.GlobalCashMultiplier)
				t.expect(LiveConfig.get("WeatherChance")).equal(Events.WeatherChance)
				t.expect(#LiveConfig.get("Codes")).equal(#Rewards.Codes)
				t.expect(LiveConfig.get("CityEventWeights")[Events.CityEvents[1].Id]).equal(Events.CityEvents[1].Weight)
			end)
		end)

		t.test("a live code adds to the list and a live weight of zero takes an event out of the draw", function()
			local first = Events.CityEvents[1]
			local second = Events.CityEvents[2]
			local code = { Code = "LIVETEST", Reward = { Kind = "gems", Value = 1 } }
			withLive({ Codes = { code }, CityEventWeights = { [first.Id] = 0 } }, function()
				local codes = LiveConfig.get("Codes")
				t.expect(#codes).equal(#Rewards.Codes + 1)
				t.expect(codes[#codes].Code).equal("LIVETEST")
				t.expect(CityEventRules.choose({ [first.Id] = true, [second.Id] = true }, 0)).equal(second.Id)
				t.expect(CityEventRules.choose({ [first.Id] = true }, 0)).equal(nil)
			end)
			t.expect(#Rewards.Codes).equal(#LiveConfig.default("Codes"))
		end)

		t.test("the featured item follows a live id only when it names a catalog item", function()
			local other: string? = nil
			for _, id in ShopRules.list("Passes") do
				if id ~= LiveConfig.default("FeaturedItem") then
					other = id
					break
				end
			end
			t.expect(other ~= nil).equal(true)
			withLive({ FeaturedItem = other }, function()
				t.expect(ShopRules.featured()).equal(other)
				t.expect(ShopRules.list("Featured")[1]).equal(other)
			end)
			withLive({ FeaturedItem = "no_such_item" }, function()
				t.expect(ShopRules.featured()).equal(LiveConfig.default("FeaturedItem"))
			end)
		end)
	end)
end
