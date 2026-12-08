--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local Services = script.Parent.Parent:WaitForChild("Services")
local Runner = require(Shared.Tests.Runner)
local Types = require(Shared.Types)
local Formulas = require(Shared.Formulas)
local Net = require(Shared.Net)
local Balance = require(Shared.Config.Balance) :: any
local Pets = require(Shared.Config.Pets) :: any
local Roles = require(Shared.Config.Roles) :: any
local Vehicles = require(Shared.Config.Vehicles) :: any
local ClockService = require(Services.ClockService)
local DataService = require(Services.DataService)
local PetService = require(Services.PetService)
local RoleService = require(Services.RoleService)
local StateService = require(Services.StateService)
local VehicleService = require(Services.VehicleService)

local FAKE_USER_ID = -910000
local nextFake = FAKE_USER_ID
local DEFAULT_ROLE: string = Roles.Order[1]

local function fakeActor(): Types.Actor
	nextFake -= 1
	local position = Vector3.new(0, 10, 0)
	return {
		UserId = nextFake,
		Name = "Fake" .. math.abs(nextFake),
		Player = nil,
		Simulated = true,
		Data = DataService.template(),
		Profile = nil,
		getPosition = function()
			return position
		end,
	}
end

local fillerPet: Types.PetRecord = {
	Id = Pets.ByDistrict.green[1],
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

local function data(actor: Types.Actor): any
	return actor.Data :: any
end

local function masteredRole(): string
	for _, roleId in Roles.Order do
		if Roles.ById[roleId].MasteryGoal > 0 then
			return roleId
		end
	end
	error("no role has a mastery goal", 0)
end

local function countPets(actor: Types.Actor, petId: string): number
	local found = 0
	for _, record in data(actor).Pets do
		if record.Id == petId then
			found += 1
		end
	end
	return found
end

return function(t: Runner.Context)
	t.describe("Role perks", function()
		t.test("every role's perk numbers feed the formulas, and Citizen has none", function()
			for _, roleId in Roles.Order do
				local perks = Roles.ById[roleId].Perks
				t.expect(Formulas.nitroRechargeSeconds(roleId)).near(Vehicles.NitroRechargeSeconds / (1 + (perks.NitroRechargeBonus or 0)))
				t.expect(Formulas.racePrize(1000, roleId)).near(1000 * (1 + (perks.RacePayBonus or 0)))
				t.expect(Formulas.roleJobBonus(roleId, "delivery")).equal(perks.DeliveryPayBonus or 0)
				t.expect(Formulas.roleJobBonus(roleId, "taxi")).equal(perks.TaxiPayBonus or 0)
				t.expect(Formulas.roleJobBonus(roleId, "rescue")).equal(perks.RescuePayBonus or 0)
			end
			t.expect(Formulas.rolePerk(DEFAULT_ROLE, "DeliveryPayBonus")).equal(0)
			t.expect(Formulas.rolePerk(nil, "RacePayBonus")).equal(0)
			t.expect(Formulas.rolePerk("no_such_role", "RacePayBonus")).equal(0)
		end)

		t.test("each role car belongs to its role, and no other car names a role", function()
			local named: { [string]: string } = {}
			for _, roleId in Roles.Order do
				local car = Roles.ById[roleId].Vehicle
				if car ~= "" then
					t.expect(Formulas.carRole(car)).equal(roleId)
					named[car] = roleId
				end
			end
			for id in Vehicles.ById do
				if not named[id] then
					t.expect(Formulas.carRole(id)).equal(nil)
				end
			end
		end)
	end)

	t.describe("RoleService switching", function()
		t.test("a switch sets the role and starts the cooldown; a second switch inside it is refused", function()
			local actor = fakeActor()
			local roles = Roles.Order
			local before = ClockService.now()
			local ok, reason = RoleService.switch(actor, roles[2])
			t.expect(ok).equal(true)
			t.expect(reason).equal(Net.Reason.Ok)
			t.expect(RoleService.get(actor)).equal(roles[2])
			t.expect(RoleService.readyAt(actor) - before >= Roles.SwitchCooldownSeconds).truthy()
			t.expect(StateService.get(actor, { "Session", "RoleReadyAt" })).equal(RoleService.readyAt(actor))
			ok, reason = RoleService.switch(actor, roles[3])
			t.expect(ok).equal(false)
			t.expect(reason).equal(Net.Reason.Busy)
			t.expect(RoleService.get(actor)).equal(roles[2])
			ok = RoleService.switch(actor, roles[3], true)
			t.expect(ok).equal(true)
			t.expect(RoleService.get(actor)).equal(roles[3])
		end)

		t.test("an unknown role is refused and taking the held role is a no-op", function()
			local actor = fakeActor()
			local ok, reason = RoleService.switch(actor, "no_such_role")
			t.expect(ok).equal(false)
			t.expect(reason).equal(Net.Reason.NotFound)
			ok, reason = RoleService.switch(actor, DEFAULT_ROLE)
			t.expect(ok).equal(true)
			t.expect(RoleService.readyAt(actor)).equal(0)
		end)

		t.test("a registered blocker refuses the switch with its reason", function()
			local actor = fakeActor()
			local blocked: { [number]: boolean } = { [actor.UserId] = true }
			RoleService.addBlocker(function(who: Types.Actor): string?
				return if blocked[who.UserId] then Net.Reason.NotAllowed else nil
			end)
			local ok, reason = RoleService.switch(actor, Roles.Order[2])
			t.expect(ok).equal(false)
			t.expect(reason).equal(Net.Reason.NotAllowed)
			blocked[actor.UserId] = nil
			ok = RoleService.switch(actor, Roles.Order[2])
			t.expect(ok).equal(true)
		end)
	end)

	t.describe("RoleService cars", function()
		t.test("taking a role grants its car and makes it active; leaving restores the car from before", function()
			for _, roleId in Roles.Order do
				local car = Roles.ById[roleId].Vehicle
				if car ~= "" then
					local actor = fakeActor()
					local starter = data(actor).Vehicles.Active
					RoleService.switch(actor, roleId, true)
					t.expect(VehicleService.owns(actor, car)).truthy()
					t.expect(data(actor).Vehicles.Active).equal(car)
					t.expect(RoleService.mayDrive(actor, car)).truthy()
					RoleService.switch(actor, DEFAULT_ROLE, true)
					t.expect(VehicleService.owns(actor, car)).truthy()
					t.expect(data(actor).Vehicles.Active).equal(starter)
					t.expect(RoleService.mayDrive(actor, car)).falsy()
				end
			end
		end)

		t.test("a role car cannot be made active outside its role", function()
			local actor = fakeActor()
			local roleId = Roles.Order[2]
			local car = Roles.ById[roleId].Vehicle
			RoleService.switch(actor, roleId, true)
			RoleService.switch(actor, DEFAULT_ROLE, true)
			local ok, reason = VehicleService.setActive(actor, car)
			t.expect(ok).equal(false)
			t.expect(reason).equal(Net.Reason.NotAllowed)
		end)
	end)

	t.describe("RoleService mastery", function()
		t.test("stats count only in the role that owns them", function()
			local actor = fakeActor()
			local roleId = masteredRole()
			local metric = Roles.ById[roleId].MasteryMetric
			RoleService.count(actor, metric, 3)
			t.expect(data(actor).RoleStats[metric] or 0).equal(0)
			RoleService.switch(actor, roleId, true)
			RoleService.count(actor, metric, 3)
			t.expect(data(actor).RoleStats[metric]).equal(3)
		end)

		t.test("reaching the goal grants the mastery pet once, Bonded", function()
			local actor = fakeActor()
			local roleId = masteredRole()
			local row = Roles.ById[roleId]
			RoleService.switch(actor, roleId, true)
			RoleService.count(actor, row.MasteryMetric, row.MasteryGoal - 1)
			t.expect(countPets(actor, row.MasteryPet)).equal(0)
			RoleService.count(actor, row.MasteryMetric, 1)
			t.expect(countPets(actor, row.MasteryPet)).equal(1)
			t.expect(data(actor).RoleMasteryClaimed[roleId]).equal(true)
			for _, record in data(actor).Pets do
				if record.Id == row.MasteryPet then
					t.expect(record.Bonded).equal(true)
				end
			end
			RoleService.count(actor, row.MasteryMetric, row.MasteryGoal)
			RoleService.switch(actor, DEFAULT_ROLE, true)
			RoleService.switch(actor, roleId, true)
			t.expect(countPets(actor, row.MasteryPet)).equal(1)
		end)

		t.test("with storage full the pet waits, and comes at the next count once there is room", function()
			local actor = fakeActor()
			local roleId = masteredRole()
			local row = Roles.ById[roleId]
			data(actor).PetStorageExtra = -(Balance.PetStorageBase + PetService.storageCount(actor))
			-- A free home slot takes a new pet before storage is counted, so the slots are filled first.
			local filler = table.clone(fillerPet)
			local guard = 0
			while PetService.add(actor, filler) do
				guard += 1
				assert(guard < 100, "the home slots never filled")
			end
			RoleService.switch(actor, roleId, true)
			RoleService.count(actor, row.MasteryMetric, row.MasteryGoal)
			t.expect(countPets(actor, row.MasteryPet)).equal(0)
			t.expect(data(actor).RoleMasteryClaimed[roleId]).equal(nil)
			data(actor).PetStorageExtra = 0
			RoleService.count(actor, row.MasteryMetric, 1)
			t.expect(countPets(actor, row.MasteryPet)).equal(1)
		end)
	end)
end
