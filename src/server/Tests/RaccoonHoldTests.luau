--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local Services = script.Parent.Parent:WaitForChild("Services")
local Runner = require(Shared.Tests.Runner)
local Types = require(Shared.Types)
local DataService = require(Services.DataService)
local PetService = require(Services.PetService)

local FAKE_USER_ID = -970000
local nextFake = FAKE_USER_ID

local function fakeActor(): Types.Actor
	nextFake -= 1
	local actor: Types.Actor = {
		UserId = nextFake,
		Name = "RaccoonFake" .. math.abs(nextFake),
		Player = nil,
		Simulated = true,
		Data = DataService.template(),
		Profile = nil,
		getPosition = function()
			return nil
		end,
	}
	return actor
end

return function(t: Runner.Context)
	t.describe("Raccoon hold", function()
		t.test("a pet held at the hideout earns nothing, and earns again when it is back", function()
			local actor = fakeActor()
			local uid = PetService.add(actor, {
				Id = "green_duckling",
				Finish = "Normal",
				Size = "Regular",
				Auras = {},
				Favorite = false,
				Bonded = false,
				Paid = "none",
				Origin = "test",
				HatchedAt = 0,
				Slot = nil,
			}) :: string
			t.expect(PetService.place(actor, uid, "showcase", 1)).truthy()
			local earning = PetService.incomePerSecond(actor)
			t.expect(earning > 0).truthy()
			PetService.setAway(actor, uid, true)
			t.expect(PetService.incomePerSecond(actor)).equal(0)
			PetService.setAway(actor, uid, false)
			t.expect(PetService.incomePerSecond(actor)).near(earning)
		end)
	end)
end
