--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local Net = require(Shared.Net)
local Runner = require(Shared.Tests.Runner)
local Game = require(Shared.Config.Game) :: any

local t_ = Net.t

local function accepts(validator: Net.Validator, value: any): boolean
	return (validator(value))
end

return function(t: Runner.Context)
	t.describe("Net validators", function()
		t.test("number takes only real numbers in range", function()
			local validator = t_.number(0, 1)
			t.expect(accepts(validator, 0)).truthy()
			t.expect(accepts(validator, 1)).truthy()
			t.expect(accepts(validator, 0.5)).truthy()
			t.expect(accepts(validator, -0.01)).falsy()
			t.expect(accepts(validator, 1.01)).falsy()
			t.expect(accepts(validator, 0 / 0)).falsy()
			t.expect(accepts(validator, math.huge)).falsy()
			t.expect(accepts(validator, "0.5")).falsy()
			t.expect(accepts(validator, nil)).falsy()
		end)

		t.test("integer refuses fractions", function()
			local validator = t_.integer(1, 10)
			t.expect(accepts(validator, 3)).truthy()
			t.expect(accepts(validator, 3.5)).falsy()
			t.expect(accepts(validator, 11)).falsy()
			t.expect(accepts(validator, 0)).falsy()
		end)

		t.test("string has a length limit", function()
			local validator = t_.string(4)
			t.expect(accepts(validator, "abcd")).truthy()
			t.expect(accepts(validator, "abcde")).falsy()
			t.expect(accepts(validator, 5)).falsy()
		end)

		t.test("id takes only letters, digits and underscores", function()
			local validator = t_.id()
			t.expect(accepts(validator, "green_egg_2")).truthy()
			t.expect(accepts(validator, "")).falsy()
			t.expect(accepts(validator, "a b")).falsy()
			t.expect(accepts(validator, "a.b")).falsy()
			t.expect(accepts(validator, string.rep("a", 65))).falsy()
			t.expect(accepts(validator, {})).falsy()
		end)

		t.test("enum, optional and union", function()
			local mode = t_.enum({ "everyone", "friends", "off" })
			t.expect(accepts(mode, "friends")).truthy()
			t.expect(accepts(mode, "nobody")).falsy()
			local maybe = t_.optional(t_.boolean())
			t.expect(accepts(maybe, nil)).truthy()
			t.expect(accepts(maybe, true)).truthy()
			t.expect(accepts(maybe, 1)).falsy()
			local either = t_.union(t_.boolean(), t_.number(0, 1))
			t.expect(accepts(either, false)).truthy()
			t.expect(accepts(either, 0.3)).truthy()
			t.expect(accepts(either, "x")).falsy()
		end)

		t.test("shape keeps only the named fields", function()
			local validator = t_.shape({ Slot = t_.integer(1, 8), Kind = t_.enum({ "interior", "showcase" }) })
			local ok, clean = validator({ Slot = 2, Kind = "showcase", Cash = 1e9, Extra = {} })
			t.expect(ok).truthy()
			t.expect(clean).deepEqual({ Slot = 2, Kind = "showcase" })
			t.expect(accepts(validator, { Slot = 9, Kind = "showcase" })).falsy()
			t.expect(accepts(validator, "showcase")).falsy()
		end)

		t.test("array checks every item and the length", function()
			local validator = t_.array(t_.id(), 3)
			local ok, clean = validator({ "a", "b" })
			t.expect(ok).truthy()
			t.expect(clean).deepEqual({ "a", "b" })
			t.expect(accepts(validator, { "a", "b", "c", "d" })).falsy()
			t.expect(accepts(validator, { "a", 5 })).falsy()
		end)

		t.test("vector3 has a size limit", function()
			local validator = t_.vector3(100)
			t.expect(accepts(validator, Vector3.new(1, 2, 3))).truthy()
			t.expect(accepts(validator, Vector3.new(1000, 0, 0))).falsy()
			t.expect(accepts(validator, Vector3.new(0 / 0, 0, 0))).falsy()
			t.expect(accepts(validator, { 1, 2, 3 })).falsy()
		end)
	end)

	t.describe("Net remotes", function()
		t.test("every remote has a kind, a direction and a sane rate", function()
			local total = 0
			for name, remote in Net.Remotes do
				total += 1
				t.expect(table.find({ "Event", "Function", "Unreliable" }, remote.Kind) ~= nil).truthy()
				t.expect(remote.To == "Server" or remote.To == "Client").truthy()
				if remote.To == "Server" then
					if remote.Args == nil then
						error(name .. " goes to the server with no schema", 0)
					end
					local rate = remote.Rate or Game.Net.DefaultRatePerSecond
					t.expect(rate >= 1 and rate <= Game.Net.DefaultRatePerSecond).truthy()
				end
				if remote.Kind == "Function" then
					t.expect(remote.To).equal("Server")
				end
			end
			t.expect(total > 0).truthy()
		end)

		t.test("every remote exists under ReplicatedStorage.Remotes and nothing else does", function()
			local folder = ReplicatedStorage:FindFirstChild("Remotes")
			t.expect(folder ~= nil).truthy()
			local found = 0
			for _, child in (folder :: Instance):GetChildren() do
				found += 1
				if Net.Remotes[child.Name] == nil then
					error(child.Name .. " is not declared in Net", 0)
				end
			end
			local declared = 0
			for _ in Net.Remotes do
				declared += 1
			end
			t.expect(found).equal(declared)
		end)

		t.test("reason codes are unique strings", function()
			local seen = {}
			for name, code in Net.Reason do
				t.expect(type(code)).equal("string")
				if seen[code] then
					error(name .. " repeats the code " .. code, 0)
				end
				seen[code] = true
			end
		end)
	end)
end
