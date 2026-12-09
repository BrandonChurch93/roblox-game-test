--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local Services = script.Parent.Parent:WaitForChild("Services")
local Runner = require(Shared.Tests.Runner)
local Net = require(Shared.Net)
local Monetization = require(Shared.Config.Monetization) :: any
local Text = require(Shared.Config.Text) :: any
local World = require(Shared.Config.World) :: any
local LiftService = require(Services.LiftService)

return function(t: Runner.Context)
	t.describe("Lifts", function()
		t.test("every ride has a prompt line and a known pass", function()
			for rideId, ride in World.Lifts.Rides do
				if type(Text.Prompt.Lift[ride.Direction]) ~= "string" then
					error(rideId .. " has no prompt line for " .. tostring(ride.Direction), 0)
				end
				if ride.Pass then
					local found = false
					for _, pass in Monetization.Passes do
						found = found or pass.Id == ride.Pass
					end
					t.expect(found).equal(true)
				end
			end
		end)

		t.test("every ride starts at a built call point and ends at a built arrival", function()
			for rideId, ride in World.Lifts.Rides do
				if not LiftService.callPoint(ride.From) then
					error(rideId .. " has no call point " .. ride.From, 0)
				end
				if not LiftService.arrival(ride.To) then
					error(rideId .. " has no arrival " .. ride.To, 0)
				end
			end
		end)

		t.test("an unknown ride or an actor with no player is refused", function()
			local ok, reason = LiftService.ride({ UserId = -940001, Name = "Fake", Player = nil, Simulated = true } :: any, "bay_up")
			t.expect(ok).equal(false)
			t.expect(reason).equal(Net.Reason.NotFound)
			t.expect(World.Lifts.Rides.nowhere).equal(nil)
		end)
	end)
end
