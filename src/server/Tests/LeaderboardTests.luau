--!strict
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local Services = script.Parent.Parent:WaitForChild("Services")
local Runner = require(Shared.Tests.Runner)
local Format = require(Shared.Format)
local Text = require(Shared.Config.Text) :: any
local Balance = require(Shared.Config.Balance) :: any
local Races = require(Shared.Config.Races) :: any
local DataService = require(Services.DataService)
local Stats = require(Shared.Config.Stats) :: any
local World = require(Shared.Config.World) :: any
local LeaderboardService = require(Services.LeaderboardService)
local RaceService = require(Services.RaceService)

return function(t: Runner.Context)
	t.describe("Leaderboards", function()
		local boards = LeaderboardService.boards()
		t.test("one board per plain row and one per route for the racers", function()
			local plain = 0
			for _, row in Stats.Leaderboards do
				if row.PerRoute then
					for _, route in Races.Routes do
						t.expect(boards[route.Id] ~= nil).equal(true)
						t.expect(boards[route.Id].Ascending).equal(true)
					end
				else
					plain += 1
					t.expect(boards[row.Id] ~= nil).equal(true)
					t.expect(boards[row.Id].Ascending).equal(false)
				end
			end
			local count = 0
			for _ in boards do
				count += 1
			end
			t.expect(count).equal(plain + #Races.Routes)
		end)
		t.test("stored values are whole numbers that come back to what was stored", function()
			local time = { Key = "t", Source = "RaceBestTime", Kind = "time", Ascending = true }
			local cash = { Key = "c", Source = "LifetimeCash", Kind = "cash", Ascending = false }
			local count = { Key = "n", Source = "IndexCount", Kind = "count", Ascending = false }
			for _, case in { { time, 41.237 }, { cash, 1234567 }, { cash, 4.2e18 }, { count, 17 } } do
				local stored = LeaderboardService.encode(case[1], case[2])
				t.expect(stored % 1).equal(0)
				t.expect(LeaderboardService.decode(case[1], stored)).near(case[2], 1e-4)
			end
		end)
		t.test("a larger value stores larger, so the order holds", function()
			local cash = { Key = "c", Source = "LifetimeCash", Kind = "cash", Ascending = false }
			t.expect(LeaderboardService.encode(cash, 1001) > LeaderboardService.encode(cash, 1000)).equal(true)
			t.expect(LeaderboardService.encode(cash, 0)).equal(0)
		end)
		t.test("a player's board values are written at most once per refresh interval", function()
			local userId = -997001
			local data = DataService.template() :: any
			data.LifetimeCash = 500
			t.expect(LeaderboardService.writeNow(userId, data)).equal(true)
			data.LifetimeCash = 900
			data.Stats.pets_saved = 3
			t.expect(LeaderboardService.writeNow(userId, data)).equal(false)
			t.expect(LeaderboardService.writeNow(userId, data)).equal(false)
			t.expect(LeaderboardService.writeCount(userId)).equal(1)
			t.expect(Balance.LeaderboardRefreshSeconds > 0).truthy()
			LeaderboardService.forgetForTest(userId)
		end)
		t.test("the lawn boards are built, rank everyone, and show the board's top rows", function()
			local lawn = World.LawnBoards
			local parts = CollectionService:GetTagged(lawn.Tag)
			t.expect(#parts).equal(#lawn.Boards)
			t.expect(LeaderboardService.fillLawn()).equal(2 * #lawn.Boards)
			local seen = {}
			for _, part in parts do
				for _, side in { "Front", "Back" } do
					local id = part:GetAttribute(side) :: string
					t.expect(boards[id] ~= nil).equal(true)
					t.expect(boards[id].Ascending).equal(false)
					seen[id] = true
					local result = LeaderboardService.rows(nil, id, true) :: any
					local first = result.Rows[1]
					local gui = (part :: any)[side]
					t.expect(gui.Row1.Player.Text).equal(if first then first.Name else Text.Leaderboards.Empty)
					t.expect(gui.Row1.Rank.Text).equal(if first then Format.number(first.Rank) else "")
					t.expect(#gui:GetChildren()).equal(lawn.Rows + 1)
				end
			end
			for _, row in Stats.Leaderboards do
				t.expect(seen[row.Id] == true).equal(not row.PerRoute)
			end
		end)
	end)

	t.describe("Race courses", function()
		t.test("every route whose roads are built has its start and checkpoints in the world", function()
			local courses = RaceService.courses()
			for routeId in World.RaceBuild.Routes do
				local course = courses[routeId]
				t.expect(course ~= nil).equal(true)
				if course then
					t.expect(course.Count >= 2).equal(true)
					for index, gate in course.Gates do
						t.expect(gate.Index).equal(index)
						t.expect(gate.Finish).equal(index == course.Count)
					end
				end
			end
		end)
	end)
end
