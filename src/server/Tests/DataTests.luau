--!strict
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local Runner = require(Shared.Tests.Runner)
local Balance = require(Shared.Config.Balance) :: any
local Districts = require(Shared.Config.Districts) :: any
local Game = require(Shared.Config.Game) :: any
local Homes = require(Shared.Config.Homes) :: any
local Vehicles = require(Shared.Config.Vehicles) :: any
local DataService = require(script.Parent.Parent.Services.DataService)

local TEMPLATE_KEYS = {
	"SchemaVersion", "CreatedAt", "LastSeenAt", "Cash", "Gems", "LifetimeCash", "Rank", "Reach",
	"UnlockedDistricts", "Home", "Sprint", "Upgrades", "Pets", "PetStorageExtra", "Followers", "Eggs",
	"Incubators", "Trunk", "Vehicles", "Cosmetics", "Role", "RoleStats", "RoleMasteryClaimed", "Wardrobe", "Index",
	"IndexClaimed", "Stats", "Quests", "Seasons", "Daily", "MemberChestDayKey", "PlaytimeSeconds",
	"DaysPlayed", "LastDayKey", "Visits", "Races", "Boosts", "Potions", "BossTokens", "Purchases", "BadgesAwarded",
	"Codes", "Trades", "Settings", "Tutorial", "NewsSeen", "SavedIncome",
}

local function plainProblem(value: any, path: string): string?
	local kind = type(value)
	if kind == "string" or kind == "boolean" then
		return nil
	end
	if kind == "number" then
		return if value ~= value or math.abs(value) == math.huge then path .. " is not a finite number" else nil
	end
	if kind ~= "table" then
		return path .. " is a " .. typeof(value)
	end
	local length = #value
	local keys = 0
	for key, child in value do
		keys += 1
		if length > 0 then
			if type(key) ~= "number" then
				return path .. " mixes list and named keys"
			end
		elseif type(key) ~= "string" then
			return path .. " has a key that is not a string"
		end
		local problem = plainProblem(child, path .. "." .. tostring(key))
		if problem then
			return problem
		end
	end
	if length > 0 and keys ~= length then
		return path .. " is a list with holes"
	end
	return nil
end

return function(t: Runner.Context)
	t.describe("Data template", function()
		t.test("has every field of the data design and no other", function()
			local template = DataService.template() :: any
			for _, key in TEMPLATE_KEYS do
				if template[key] == nil then
					error("missing " .. key, 0)
				end
			end
			local count = 0
			for _ in template do
				count += 1
			end
			t.expect(count).equal(#TEMPLATE_KEYS)
		end)

		t.test("holds only plain values that a data store can save", function()
			t.expect(plainProblem(DataService.template(), "Data")).equal(nil)
			t.expect(plainProblem(DataService.sampleData(), "Sample")).equal(nil)
		end)

		t.test("survives a JSON round trip unchanged", function()
			local sample = DataService.sampleData()
			local decoded = HttpService:JSONDecode(HttpService:JSONEncode(sample))
			t.expect(decoded).deepEqual(sample)
		end)

		t.test("starts a new player from Config", function()
			local template = DataService.template()
			t.expect(template.SchemaVersion).equal(Game.SchemaVersion)
			t.expect(template.Cash).equal(Balance.StartingCash)
			t.expect(template.Gems).equal(Balance.StartingGems)
			t.expect(template.Reach).equal(1)
			t.expect(template.Rank).equal(0)
			t.expect(template.Home.Tier).equal(1)
			t.expect(#template.Incubators).equal(Homes.Tiers[1].Incubators)
			t.expect(template.Vehicles.Active).equal(Vehicles.StarterVehicle)
			t.expect(template.Vehicles.Owned[Vehicles.StarterVehicle] ~= nil).truthy()
		end)

		t.test("unlocks exactly the districts with no Speed Gate", function()
			local template = DataService.template()
			local unlocked = 0
			for _, districtId in Districts.Order do
				local district = Districts.ById[districtId]
				local open = district.MinCarSpeed == 0 and district.MinRank == 0
				t.expect(template.UnlockedDistricts[districtId] == true).equal(open)
				if open then
					unlocked += 1
				end
			end
			t.expect(unlocked).equal(4)
		end)

		t.test("two templates share no tables", function()
			local first = DataService.template()
			local second = DataService.template()
			first.Home.Tier = 9
			first.Settings.Music = 0
			t.expect(second.Home.Tier).equal(1)
			t.expect(second.Settings.Music ~= 0).truthy()
		end)
	end)

	t.describe("Data sessions", function()
		t.test("a full save comes back field for field from the mock store", function()
			local result = DataService.roundTrip()
			t.expect(result.Differences).deepEqual({})
			t.expect(result.Equal).truthy()
			t.expect(result.Fields > 100).truthy()
		end)

		t.test("a load that fails kicks with the message, admits nobody and leaves the save alone", function()
			local result = DataService.loadFailureTest()
			t.expect(result.Kicked).truthy()
			t.expect(result.Message).equal(Game.Messages.DataLoadFailed)
			t.expect(result.Admitted).falsy()
			t.expect(result.Saved).falsy()
		end)
	end)

	t.describe("Data migrations", function()
		t.test("runs every step in order up to the target", function()
			local data = { SchemaVersion = 1, Trail = "" }
			DataService.migrate(data, {
				[1] = function(old: any)
					old.Trail ..= "a"
				end,
				[2] = function(old: any)
					old.Trail ..= "b"
				end,
			}, 3)
			t.expect(data.SchemaVersion).equal(3)
			t.expect(data.Trail).equal("ab")
		end)

		t.test("leaves current data alone", function()
			local data = { SchemaVersion = 2, Cash = 5 }
			DataService.migrate(data, {}, 2)
			t.expect(data).deepEqual({ SchemaVersion = 2, Cash = 5 })
		end)

		t.test("throws when a step is missing, when data is newer and when the version is missing", function()
			t.expect(function()
				DataService.migrate({ SchemaVersion = 1 }, {}, 2)
			end).throws()
			t.expect(function()
				DataService.migrate({ SchemaVersion = 5 }, {}, 2)
			end).throws()
			t.expect(function()
				DataService.migrate({}, {}, 2)
			end).throws()
		end)

		t.test("a profile saved at the shipped schema loads under a test next schema with its new field, and saves at it", function()
			local result = DataService.migrationTest()
			t.expect(result.Differences).deepEqual({})
			t.expect(result.From).equal(Game.SchemaVersion)
			t.expect(result.Loaded).equal(Game.SchemaVersion + 1)
			t.expect(result.Stored).equal(Game.SchemaVersion + 1)
			t.expect(result.Field ~= nil).equal(true)
			t.expect(result.StoredField).equal(result.Field)
		end)

		t.test("the shipped data needs no migration yet", function()
			local template = DataService.template()
			DataService.migrate(template, {}, Game.SchemaVersion)
			t.expect(template.SchemaVersion).equal(Game.SchemaVersion)
		end)
	end)
end
