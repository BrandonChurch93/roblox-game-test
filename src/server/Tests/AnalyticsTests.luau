--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local Runner = require(Shared.Tests.Runner)
local Game = require(Shared.Config.Game) :: any
local Services = script.Parent.Parent.Services
local ActorService = require(Services.ActorService)
local AnalyticsEvents = require(Services.AnalyticsEvents)
local AnalyticsHub = require(Services.AnalyticsHub)
local DataService = require(Services.DataService)
local GuardianService = require(Services.GuardianService)
local JobService = require(Services.JobService)

local ANALYTICS = Game.Analytics
-- AnalyticsService's own limit on custom event names per experience.
local CUSTOM_NAME_LIMIT = 100

local function newEntries(mark: { [any]: boolean }, name: string): { any }
	local list = {}
	for _, entry in AnalyticsHub.recent() do
		if not mark[entry] and entry.Name == name then
			table.insert(list, entry)
		end
	end
	return list
end

local function mark(): { [any]: boolean }
	local seen = {}
	for _, entry in AnalyticsHub.recent() do
		seen[entry] = true
	end
	return seen
end

return function(t: Runner.Context)
	t.describe("Analytics events", function()
		t.test("session length falls in the bucket between its edges", function()
			local edges = ANALYTICS.SessionBucketsMinutes
			t.expect(AnalyticsEvents.sessionBucket(0)).equal(`0-{edges[1]}`)
			t.expect(AnalyticsEvents.sessionBucket(edges[1])).equal(`{edges[1]}-{edges[2]}`)
			t.expect(AnalyticsEvents.sessionBucket(edges[#edges] - 0.01)).equal(`{edges[#edges - 1]}-{edges[#edges]}`)
			t.expect(AnalyticsEvents.sessionBucket(edges[#edges] * 10)).equal(`{edges[#edges]}+`)
		end)

		t.test("event names are unique snake case and stay inside the name limit", function()
			local seen = {}
			local count = 0
			for _, name in ANALYTICS.Events do
				t.expect(string.match(name, "^[a-z][a-z_]*$") ~= nil).equal(true)
				t.expect(seen[name]).equal(nil)
				seen[name] = true
				count += 1
			end
			t.expect(count <= CUSTOM_NAME_LIMIT).equal(true)
			t.expect(#ANALYTICS.Progression.Steps >= 1).equal(true)
		end)

		t.test("a guardian bonk and a job paid each log their event with the district or job", function()
			local actor = ActorService.addSimulated("AnalyticsProbe", { Data = DataService.template() }, Vector3.zero)
			local before = mark()
			GuardianService.Bonked:Fire(actor, "green")
			JobService.Paid:Fire(actor, "zipdrop", 10)
			task.wait()
			local bonks = newEntries(before, ANALYTICS.Events.GuardianBonk)
			local jobs = newEntries(before, ANALYTICS.Events.JobDone)
			ActorService.remove(actor)
			t.expect(#bonks).equal(1)
			t.expect(bonks[1].Detail.Fields[1]).equal("green")
			t.expect(#jobs).equal(1)
			t.expect(jobs[1].Detail.Fields[1]).equal("zipdrop")
		end)
	end)
end
