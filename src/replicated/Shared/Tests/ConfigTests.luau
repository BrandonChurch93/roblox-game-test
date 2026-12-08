--!strict
local Shared = script.Parent.Parent
local Config = Shared.Config
local Copy = require(Shared.Copy)
local Runner = require(script.Parent.Runner)
local Audio = require(Config.Audio) :: any
local Balance = require(Config.Balance) :: any
local Badges = require(Config.Badges) :: any
local Districts = require(Config.Districts) :: any
local Eggs = require(Config.Eggs) :: any
local Events = require(Config.Events) :: any
local Finishes = require(Config.Finishes) :: any
local Game = require(Config.Game) :: any
local Homes = require(Config.Homes) :: any
local Monetization = require(Config.Monetization) :: any
local Pets = require(Config.Pets) :: any
local Quests = require(Config.Quests) :: any
local Rank = require(Config.Rank) :: any
local Rarities = require(Config.Rarities) :: any
local Rewards = require(Config.Rewards) :: any
local Roles = require(Config.Roles) :: any
local Season = require(Config.Season) :: any
local Showcase = require(Config.Showcase) :: any
local Sprint = require(Config.Sprint) :: any
local Stats = require(Config.Stats) :: any
local Titles = require(Config.Titles) :: any
local Upgrades = require(Config.Upgrades) :: any
local VehicleCosmetics = require(Config.VehicleCosmetics) :: any
local VehicleLooks = require(Config.VehicleLooks) :: any
local Vehicles = require(Config.Vehicles) :: any

local PERCENT_TOTAL = 100
local SUM_TOLERANCE = 1e-9
local STAT_SOURCE_PREFIX = "Stat:"

local COSMETIC_LISTS: { [string]: { any } } = {
	paint_finish = VehicleCosmetics.PaintFinishes,
	rims = VehicleCosmetics.Rims,
	underglow = VehicleCosmetics.Underglow,
	horn = VehicleCosmetics.Horns,
	nitro_trail = VehicleCosmetics.NitroTrails,
	decor_theme = Homes.DecorThemes,
}

local function idSet(list: { any }): { [string]: boolean }
	local set = {}
	for _, row in list do
		set[row.Id] = true
	end
	return set
end

local function count(map: { [any]: any }): number
	local total = 0
	for _ in map do
		total += 1
	end
	return total
end

local function rising(values: { number }): (boolean, string)
	for index = 2, #values do
		if not (values[index] > values[index - 1]) then
			return false, string.format("position %d (%s) is not above position %d (%s)", index, tostring(values[index]), index - 1, tostring(values[index - 1]))
		end
	end
	return true, ""
end

local function column(list: { any }, field: string): { number }
	local values = {}
	for index, row in list do
		values[index] = row[field]
	end
	return values
end

return function(t: Runner.Context)
	local statIds = idSet(Stats.List)
	local titleIds = idSet(Titles.List)
	local passIds = idSet(Monetization.Passes)
	local productIds = idSet(Monetization.Products)
	local auraIds = idSet(Finishes.Auras)

	local function expectPet(id: any, where: string)
		if type(id) ~= "string" or Pets.ById[id] == nil then
			error(where .. ": no pet " .. tostring(id), 0)
		end
	end

	local function expectVehicle(id: any, where: string)
		if type(id) ~= "string" or Vehicles.ById[id] == nil then
			error(where .. ": no vehicle " .. tostring(id), 0)
		end
	end

	local function expectStat(id: any, where: string)
		if type(id) ~= "string" or not statIds[id] then
			error(where .. ": no stat " .. tostring(id), 0)
		end
	end

	local function expectReward(reward: any, where: string)
		local kind = reward.Kind
		if kind == "pet" then
			expectPet(reward.Value, where)
		elseif kind == "pet_or_gems" then
			expectPet(reward.Pet, where)
		elseif kind == "vehicle" then
			expectVehicle(reward.Value, where)
		elseif kind == "title" then
			if not titleIds[reward.Value] then
				error(where .. ": no title " .. tostring(reward.Value), 0)
			end
		elseif COSMETIC_LISTS[kind] then
			if not idSet(COSMETIC_LISTS[kind])[reward.Value] then
				error(where .. ": no " .. kind .. " " .. tostring(reward.Value), 0)
			end
		elseif type(reward.Value) ~= "number" then
			error(where .. ": reward of kind " .. tostring(kind) .. " has no number", 0)
		end
	end

	t.describe("Config integrity", function()
		t.test("every Config module loads and returns a table", function()
			local loaded = 0
			for _, module in Config:GetChildren() do
				if module:IsA("ModuleScript") then
					t.expect(type(require(module) :: any)).equal("table")
					loaded += 1
				end
			end
			t.expect(loaded >= 29).truthy()
		end)

		t.test("every egg's odds sum to 100", function()
			for eggId, egg in Eggs.ById do
				local sum = 0
				for _, entry in egg.Odds do
					sum += entry.Percent
				end
				if math.abs(sum - PERCENT_TOTAL) > SUM_TOLERANCE then
					error(eggId .. " sums to " .. sum, 0)
				end
			end
		end)

		t.test("every pet in an egg exists", function()
			for eggId, egg in Eggs.ById do
				t.expect(#egg.Odds > 0).truthy()
				for _, entry in egg.Odds do
					expectPet(entry.Pet, "Eggs." .. eggId)
				end
			end
		end)

		t.test("every egg a district names exists and belongs to it", function()
			for districtId, district in Districts.ById do
				for kind, eggId in district.Eggs do
					local egg = Eggs.ById[eggId]
					if not egg then
						error(districtId .. "." .. kind .. ": no egg " .. tostring(eggId), 0)
					end
					t.expect(egg.District).equal(districtId)
				end
			end
		end)

		t.test("district order and ids agree", function()
			t.expect(count(Districts.ById)).equal(#Districts.Order)
			for order, districtId in Districts.Order do
				t.expect(Districts.ById[districtId].Order).equal(order)
				t.expect(Districts.ById[districtId].Id).equal(districtId)
			end
			t.expect(#Quests.TierByReach).equal(#Districts.Order)
		end)

		t.test("rarity order and ids agree", function()
			t.expect(count(Rarities.ById)).equal(#Rarities.Order)
			for order, rarity in Rarities.Order do
				t.expect(Rarities.ById[rarity].Order).equal(order)
			end
			t.expect(Rarities.Order[Balance.LuckAppliesFromRarityOrder] ~= nil).truthy()
		end)

		t.test("every pet has a rarity and either a district or Scales, never both", function()
			local total = 0
			local districtPets = 0
			for petId, pet in Pets.ById do
				total += 1
				if Rarities.ById[pet.Rarity] == nil then
					error(petId .. ": no rarity " .. tostring(pet.Rarity), 0)
				end
				local hasDistrict = pet.District ~= nil
				local scales = pet.Scales == true
				if hasDistrict == scales then
					error(petId .. ": needs a district or Scales, not both and not neither", 0)
				end
				if hasDistrict then
					districtPets += 1
					if Districts.ById[pet.District] == nil then
						error(petId .. ": no district " .. tostring(pet.District), 0)
					end
				end
			end
			t.expect(total).equal(Pets.TotalCount)
			t.expect(districtPets).equal(Pets.DistrictPetCount)
		end)

		t.test("the pet lists by district hold exactly the district pets", function()
			local listed = 0
			for districtId, list in Pets.ByDistrict do
				t.expect(Districts.ById[districtId] ~= nil).truthy()
				for _, petId in list do
					expectPet(petId, "Pets.ByDistrict." .. districtId)
					t.expect(Pets.ById[petId].District).equal(districtId)
					listed += 1
				end
			end
			t.expect(listed).equal(Pets.DistrictPetCount)
		end)

		t.test("every pet a reward, a role or a paid item names exists", function()
			expectPet(Rewards.GroupJoin.Pet, "Rewards.GroupJoin")
			for _, roleId in Roles.Order do
				local role = Roles.ById[roleId]
				if role.MasteryPet ~= "" then
					expectPet(role.MasteryPet, "Roles." .. roleId)
				end
			end
			expectPet(Monetization.Subscription.GrantsOnce.Pet, "Subscription.GrantsOnce")
			for _, product in Monetization.Products do
				if type(product.Payload) == "table" and product.Payload.Pet then
					expectPet(product.Payload.Pet, "Products." .. product.Id)
				end
			end
		end)

		t.test("every reward id resolves", function()
			for _, row in Rewards.Daily do
				expectReward(row.Reward, "Rewards.Daily." .. row.Day)
			end
			for _, row in Rewards.Playtime do
				expectReward(row.Reward, "Rewards.Playtime." .. row.Minutes)
			end
			for _, row in Rewards.IndexMilestones do
				expectReward(row.Reward, "Rewards.IndexMilestones." .. row.Count)
			end
			for _, row in Rewards.Codes do
				expectReward(row.Reward, "Rewards.Codes." .. row.Code)
			end
			for _, row in Season.Rewards do
				expectReward(row.Free, "Season.Rewards." .. row.Tier .. ".Free")
				expectReward(row.Premium, "Season.Rewards." .. row.Tier .. ".Premium")
			end
		end)

		t.test("the season has one reward row per tier", function()
			t.expect(#Season.Rewards).equal(Season.Tiers)
			for index, row in Season.Rewards do
				t.expect(row.Tier).equal(index)
			end
		end)

		t.test("every vehicle id resolves", function()
			local listed = 0
			for _, order in { Vehicles.CashOrder, Vehicles.RoleOrder, Vehicles.PremiumOrder } do
				for _, vehicleId in order do
					expectVehicle(vehicleId, "Vehicles order")
					listed += 1
				end
			end
			t.expect(listed).equal(Vehicles.TotalCount)
			t.expect(count(Vehicles.ById)).equal(Vehicles.TotalCount)
			expectVehicle(Vehicles.StarterVehicle, "Vehicles.StarterVehicle")
			for _, roleId in Roles.Order do
				local role = Roles.ById[roleId]
				if role.Vehicle ~= "" then
					expectVehicle(role.Vehicle, "Roles." .. roleId)
					t.expect(table.find(Vehicles.RoleOrder, role.Vehicle) ~= nil).truthy()
				end
			end
			expectVehicle(Monetization.Subscription.GrantsOnce.Vehicle, "Subscription.GrantsOnce")
		end)

		t.test("every siren horn belongs to a real car with a light bar and names a real track", function()
			local count = 0
			for id, track in VehicleLooks.SirenHorns do
				count += 1
				local row = Vehicles.ById[id]
				assert(row, `{id} is not a car`)
				local look = VehicleLooks.Cars[id]
				local body = VehicleLooks.Bodies[row.Body]
				local override = look and look.Body
				local bar = if override and override.LightBar ~= nil then override.LightBar else body and body.LightBar
				assert(bar, `{id} has no light bar to flash`)
				assert(Audio.Tracks[track], `{id} siren {track} has no track`)
			end
			t.expect(count > 0).equal(true)
			t.expect((pcall(function()
				return (Enum.Material :: any)[VehicleLooks.SirenFlash.OffMaterial]
			end))).equal(true)
		end)

		t.test("every vehicle has a look with a real paint, shapes and a role for its sign", function()
			local paints: { [string]: boolean } = {}
			for _, row in VehicleCosmetics.PaintColors do
				paints[row.Name] = true
			end
			for vehicleId, vehicle in Vehicles.ById do
				local look = VehicleLooks.Cars[vehicleId]
				if not look then
					error("no VehicleLooks.Cars row for " .. vehicleId, 0)
				end
				t.expect(VehicleLooks.Bodies[vehicle.Body] ~= nil).truthy()
				if not paints[look.Paint] then
					error(vehicleId .. " paints " .. tostring(look.Paint) .. ", which is not a paint color", 0)
				end
				t.expect(table.find(VehicleLooks.Shapes.Grille, look.Grille) ~= nil).truthy()
				t.expect(table.find(VehicleLooks.Shapes.Lights, look.Lights) ~= nil).truthy()
				t.expect(table.find(VehicleLooks.Shapes.Stripe, look.Stripe) ~= nil).truthy()
				if look.Sign then
					t.expect(VehicleLooks.Common.Signs[look.Sign] ~= nil).truthy()
					t.expect(vehicle.Role ~= nil).truthy()
				end
			end
			t.expect(count(VehicleLooks.Cars)).equal(Vehicles.TotalCount)
		end)

		t.test("every title id resolves", function()
			t.expect(titleIds[Titles.DefaultTitle]).truthy()
			t.expect(titleIds[Monetization.Subscription.GrantsOnce.Title]).truthy()
			for _, title in Titles.List do
				if title.Unlock.Kind == "pass" then
					t.expect(passIds[title.Unlock.Pass]).truthy()
				end
			end
		end)

		t.test("every cosmetic and pass id a paid item names resolves", function()
			for _, product in Monetization.Products do
				local payload = product.Payload
				if product.Kind == "egg" then
					t.expect(Eggs.ById[payload.Egg] ~= nil).truthy()
				elseif product.Kind == "gift_pass" then
					t.expect(passIds[payload]).truthy()
				elseif product.Kind == "season_premium" then
					t.expect(payload).equal(Season.Id)
				elseif product.Kind == "starter_pack" then
					t.expect(idSet(VehicleCosmetics.PaintFinishes)[payload.PaintFinish]).truthy()
				end
			end
			for _, theme in Homes.DecorThemes do
				if theme.FreeWithPass then
					t.expect(passIds[theme.FreeWithPass]).truthy()
				end
			end
			t.expect(productIds[Monetization.FeaturedItem]).truthy()
			for productId in Monetization.ProductLimits do
				t.expect(productIds[productId]).truthy()
			end
		end)

		t.test("ids are unique inside each list", function()
			local lists = {
				Stats = Stats.List,
				Titles = Titles.List,
				Badges = Badges.List,
				Passes = Monetization.Passes,
				Products = Monetization.Products,
				Auras = Finishes.Auras,
				Finishes = Finishes.Finishes,
				Sizes = Finishes.Sizes,
				DailyQuests = Quests.Daily,
				WeeklyQuests = Quests.Weekly,
				Weather = Events.Weather,
				CityEvents = Events.CityEvents,
			}
			for name, list in lists do
				if count(idSet(list)) ~= #list then
					error(name .. " has a repeated Id", 0)
				end
			end
		end)

		t.test("every stat id a quest, a role, a title, a badge or a leaderboard uses is in Stats", function()
			for _, list in { Quests.Daily, Quests.Weekly } do
				for _, quest in list do
					expectStat(quest.Metric, "Quests." .. quest.Id)
				end
			end
			for _, roleId in Roles.Order do
				local role = Roles.ById[roleId]
				if role.MasteryMetric ~= "" then
					expectStat(role.MasteryMetric, "Roles." .. roleId)
				end
			end
			for _, title in Titles.List do
				if title.Unlock.Kind == "stat" then
					expectStat(title.Unlock.Stat, "Titles." .. title.Id)
				end
			end
			for _, badge in Badges.List do
				if badge.Trigger.Kind == "stat" then
					expectStat(badge.Trigger.Stat, "Badges." .. badge.Id)
				end
			end
			for _, board in Stats.Leaderboards do
				if string.sub(board.Source, 1, #STAT_SOURCE_PREFIX) == STAT_SOURCE_PREFIX then
					expectStat(string.sub(board.Source, #STAT_SOURCE_PREFIX + 1), "Leaderboards." .. board.Id)
				end
			end
		end)

		t.test("every quest has a target for every tier", function()
			local tiers = 0
			for _, tier in Quests.TierByReach do
				tiers = math.max(tiers, tier)
			end
			for _, list in { Quests.Daily, Quests.Weekly } do
				for _, quest in list do
					t.expect(#quest.Targets).equal(tiers)
				end
			end
			t.expect(#Quests.Daily >= Quests.DailyCount).truthy()
			t.expect(#Quests.Weekly >= Quests.WeeklyCount).truthy()
		end)

		t.test("every aura is named by exactly one weather or city event", function()
			local named: { [string]: number } = {}
			for _, list in { Events.Weather, Events.CityEvents } do
				for _, row in list do
					if row.Aura ~= "" then
						if not auraIds[row.Aura] then
							error(row.Id .. ": no aura " .. tostring(row.Aura), 0)
						end
						named[row.Aura] = (named[row.Aura] or 0) + 1
					end
				end
			end
			for auraId in auraIds do
				if named[auraId] ~= 1 then
					error(auraId .. " is named " .. tostring(named[auraId] or 0) .. " times", 0)
				end
			end
		end)

		t.test("every live key path resolves", function()
			for _, key in Game.LiveKeys do
				local value = Copy.resolve(key.From, nil)
				if key.Field then
					for _, row in value do
						t.expect(row[key.Field] ~= nil).truthy()
					end
				end
			end
		end)

		t.test("badge triggers name real rarities, finishes and sizes", function()
			for _, badge in Badges.List do
				local trigger = badge.Trigger
				if trigger.Kind == "hatch_rarity" then
					t.expect(Rarities.ById[trigger.Value] ~= nil).truthy()
				elseif trigger.Kind == "own_finish" then
					t.expect(idSet(Finishes.Finishes)[trigger.Value]).truthy()
				elseif trigger.Kind == "hatch_size" then
					t.expect(idSet(Finishes.Sizes)[trigger.Value]).truthy()
				end
			end
		end)

		t.test("residents name real home tiers and districts", function()
			for _, resident in Showcase.Residents do
				t.expect(Homes.Tiers[resident.HomeTier] ~= nil).truthy()
				t.expect(Districts.Order[resident.PetDistrictOrder] ~= nil).truthy()
			end
		end)
	end)

	t.describe("Config prices", function()
		t.test("home tiers rise in price", function()
			local ok, why = rising(column(Homes.Tiers, "Price"))
			if not ok then
				error(why, 0)
			end
			for index, tier in Homes.Tiers do
				t.expect(tier.Tier).equal(index)
			end
		end)

		t.test("treadmills rise in price", function()
			local ok, why = rising(column(Sprint.Treadmills, "Price"))
			if not ok then
				error(why, 0)
			end
		end)

		t.test("every upgrade rises in price and has a price per level", function()
			t.expect(count(Upgrades.ById)).equal(#Upgrades.Order)
			for _, upgradeId in Upgrades.Order do
				local upgrade = Upgrades.ById[upgradeId]
				t.expect(#upgrade.Prices).equal(#upgrade.Values)
				local ok, why = rising(upgrade.Prices)
				if not ok then
					error(upgradeId .. ": " .. why, 0)
				end
			end
		end)

		t.test("Rank costs rise", function()
			t.expect(#Rank.Costs).equal(Rank.MaxRank)
			local ok, why = rising(Rank.Costs)
			if not ok then
				error(why, 0)
			end
		end)

		t.test("cash cars rise in price", function()
			local prices = {}
			for index, vehicleId in Vehicles.CashOrder do
				prices[index] = Vehicles.ById[vehicleId].Price
			end
			local ok, why = rising(prices)
			if not ok then
				error(why, 0)
			end
		end)

		t.test("the cheapest car for each Speed Gate costs more than the one before", function()
			local previous: number? = nil
			for _, districtId in Districts.Order do
				local district = Districts.ById[districtId]
				if district.MinCarSpeed > 0 then
					local cheapest: number? = nil
					for _, vehicleId in Vehicles.CashOrder do
						local vehicle = Vehicles.ById[vehicleId]
						if vehicle.TopSpeed >= district.MinCarSpeed and (cheapest == nil or vehicle.Price < cheapest) then
							cheapest = vehicle.Price
						end
					end
					if cheapest == nil then
						error(districtId .. ": no cash car reaches " .. district.MinCarSpeed, 0)
					end
					if previous ~= nil and not (cheapest > previous) then
						error(districtId .. ": " .. tostring(cheapest) .. " is not above " .. tostring(previous), 0)
					end
					previous = cheapest
				end
			end
			t.expect(previous ~= nil).truthy()
		end)
	end)
end
