--!strict
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local Net = require(Shared.Net)
local Runner = require(Shared.Tests.Runner)
local Types = require(Shared.Types)
local Game = require(Shared.Config.Game) :: any
local Services = script.Parent.Parent.Services
local ActorService = require(Services.ActorService)
local AdminService = require(Services.AdminService)
local AntiExploit = require(Services.AntiExploit)
local DataService = require(Services.DataService)
local EggService = require(Services.EggService)
local SprintService = require(Services.SprintService)

local FAKE_USER_ID = -930000
local nextFake = FAKE_USER_ID
-- Admin arguments carry amounts on purpose: the server runs them only for ids in Game.AdminUserIds.
local AMOUNT_ALLOWED = { AdminAction = true }
-- Large integers that are ids, not amounts: catalog asset ids (capped at Outfits.AssetIdMax) and other players' UserIds (the server finds the player in the server).
local ID_ARGUMENTS: { [string]: { [number]: boolean } } = {
	WearItem = { [2] = true },
	BuyItem = { [1] = true },
	Buy = { [2] = true },
	RideCar = { [1] = true },
	TradeAsk = { [1] = true },
	TradeAnswer = { [1] = true },
}

local function fakeActor(at: Vector3): Types.Actor
	nextFake -= 1
	return {
		UserId = nextFake,
		Name = "SecurityFake" .. math.abs(nextFake),
		Player = nil,
		Simulated = true,
		Data = DataService.template(),
		Profile = nil,
		getPosition = function()
			return at
		end,
	}
end

local function livePlayer(): (Types.Actor?, Model?)
	local actor = ActorService.firstPlayer()
	local character = actor and actor.Player and actor.Player.Character
	if not actor or not character or not character:FindFirstChild("HumanoidRootPart") then
		return nil, nil
	end
	return actor, character
end

local function greenNest(): any
	for _, row in EggService.nests() do
		if row.District == "green" then
			return row
		end
	end
	error("no green nest", 0)
end

local function readable(read: () -> any): any
	local ok, value = pcall(read)
	return if ok then value else nil
end

return function(t: Runner.Context)
	t.describe("Security checklist", function()
		t.test("no remote to the server takes an amount, a position or a field its schema does not name", function()
			local checked = 0
			local problems = {}
			for name, remote in Net.Remotes do
				if remote.To ~= "Server" or AMOUNT_ALLOWED[name] then
					continue
				end
				for index, validator in remote.Args or {} do
					checked += 1
					local isId = ID_ARGUMENTS[name] ~= nil and ID_ARGUMENTS[name][index] == true
					if not isId and (validator(1e12)) then
						table.insert(problems, `{name} argument {index} takes an amount`)
					end
					if (validator(Vector3.new(10, 20, 30))) then
						table.insert(problems, `{name} argument {index} takes a position`)
					end
					local ok, clean = validator({ Cash = 1e9, Gems = 1e9 })
					if ok and type(clean) == "table" and (clean.Cash ~= nil or clean.Gems ~= nil) then
						table.insert(problems, `{name} argument {index} passes on fields it does not name`)
					end
				end
			end
			table.sort(problems)
			if #problems > 0 then
				error(table.concat(problems, "; "), 0)
			end
			t.expect(checked > 0).equal(true)
		end)

		t.test("a call with more arguments than the schema is refused whole", function()
			local nest = greenNest()
			t.expect((Net.accepts("NestGrab", nest.Key))).equal(true)
			t.expect((Net.accepts("NestGrab", nest.Key, "extra"))).equal(false)
			t.expect((Net.accepts("NestGrab", { Key = nest.Key }))).equal(false)
		end)

		t.test("two players cannot both take the egg of one nest", function()
			local row = greenNest()
			local point = Vector3.new(row.Point[1], row.Point[2], row.Point[3]) + Vector3.new(0, 2, 2)
			EggService.setNest(row.Key, "green_egg")
			local first, second = fakeActor(point), fakeActor(point)
			local okFirst = EggService.grab(first, row.Key, true)
			local okSecond, reason = EggService.grab(second, row.Key, true)
			t.expect(okFirst).equal(true)
			t.expect(okSecond).equal(false)
			t.expect(reason).equal(Net.Reason.Empty)
			EggService.dropCarried(first)
			EggService.setNest(row.Key, "green_egg")
		end)

		t.test("the server reads a player's position from its own view of the character", function()
			local actor, character = livePlayer()
			if not actor or not character then
				return
			end
			local root = character:FindFirstChild("HumanoidRootPart") :: BasePart
			local spot = root.Position + Vector3.new(6, 0, 0)
			AntiExploit.pivot(character, CFrame.new(spot))
			local seen = actor.getPosition(actor)
			t.expect(seen ~= nil and (seen - spot).Magnitude < 1).equal(true)
		end)

		t.test("the walk speed is the one the server set", function()
			local actor, character = livePlayer()
			if not actor or not character then
				return
			end
			local humanoid = character:FindFirstChildOfClass("Humanoid") :: Humanoid
			t.expect(humanoid.WalkSpeed).equal(SprintService.walkSpeed(actor))
		end)

		t.test("a move the server did not make is flagged as a teleport, one it made is not", function()
			local actor, character = livePlayer()
			if not actor or not character or not actor.Player then
				return
			end
			local player = actor.Player :: Player
			local root = character:FindFirstChild("HumanoidRootPart") :: BasePart
			local home = root.CFrame
			AntiExploit.reset(player)
			AntiExploit.pivot(character, home + Vector3.new(Game.AntiExploit.TeleportStuds * 2, 0, 0))
			task.wait(Game.AntiExploit.GraceSeconds + Game.AntiExploit.SampleSeconds * 3)
			t.expect(AntiExploit.counts(player).Teleport).equal(0)
			character:PivotTo(home)
			task.wait(Game.AntiExploit.SampleSeconds * 3)
			local counts = AntiExploit.counts(player)
			AntiExploit.pivot(character, home)
			AntiExploit.reset(player)
			t.expect(counts.Teleport).equal(1)
		end)

		t.test("admin actions need the id list on a live server, and the test bus exists only in Studio", function()
			t.expect(AdminService.isAdmin({ UserId = 1 }, false)).equal(table.find(Game.AdminUserIds, 1) ~= nil)
			t.expect(AdminService.isAdmin({ UserId = 1 }, true)).equal(true)
			t.expect(ServerStorage:FindFirstChild("TestBus") ~= nil).equal(RunService:IsStudio())
			t.expect(Game.DebugToolsInStudioOnly).equal(true)
		end)

		t.test("no loadstring and no HTTP from the game", function()
			local loadString = readable(function()
				return (ServerScriptService :: any).LoadStringEnabled
			end)
			if loadString ~= nil then
				t.expect(loadString).equal(false)
			end
			local http = readable(function()
				return HttpService.HttpEnabled
			end)
			if http ~= nil then
				t.expect(http).equal(false)
			end
		end)
	end)
end
