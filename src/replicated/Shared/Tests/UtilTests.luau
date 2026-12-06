--!strict
local Shared = script.Parent.Parent
local Signal = require(Shared.Signal)
local Trove = require(Shared.Trove)
local Spring = require(Shared.Spring)
local Runner = require(script.Parent.Runner)

return function(t: Runner.Context)
	t.describe("Signal", function()
		t.test("fires every handler with the arguments", function()
			local signal = Signal.new()
			local got = {}
			signal:Connect(function(a: number, b: number)
				table.insert(got, a + b)
			end)
			signal:Connect(function(a: number)
				table.insert(got, a)
			end)
			signal:Fire(2, 3)
			t.expect(got).deepEqual({ 5, 2 })
		end)

		t.test("a disconnected handler does not run", function()
			local signal = Signal.new()
			local runs = 0
			local connection = signal:Connect(function()
				runs += 1
			end)
			signal:Fire()
			connection:Disconnect()
			signal:Fire()
			t.expect(runs).equal(1)
			t.expect(connection.Connected).falsy()
		end)

		t.test("Once runs one time", function()
			local signal = Signal.new()
			local runs = 0
			signal:Once(function()
				runs += 1
			end)
			signal:Fire()
			signal:Fire()
			t.expect(runs).equal(1)
		end)

		t.test("a handler that yields does not hold up the others", function()
			local signal = Signal.new()
			local reached = false
			signal:Connect(function()
				local thread = coroutine.running()
				task.defer(task.cancel, thread)
				coroutine.yield()
			end)
			signal:Connect(function()
				reached = true
			end)
			signal:Fire()
			t.expect(reached).truthy()
		end)

		t.test("Wait resumes with the fired values", function()
			local signal = Signal.new()
			local got: number? = nil
			task.spawn(function()
				got = signal:Wait()
			end)
			signal:Fire(41)
			t.expect(got).equal(41)
		end)

		t.test("Destroy drops every handler", function()
			local signal = Signal.new()
			local runs = 0
			local connection = signal:Connect(function()
				runs += 1
			end)
			signal:Destroy()
			signal:Fire()
			t.expect(runs).equal(0)
			t.expect(connection.Connected).falsy()
		end)
	end)

	t.describe("Trove", function()
		t.test("clean releases functions, instances, connections and nested troves, newest first", function()
			local trove = Trove.new()
			local order = {}
			trove:add(function()
				table.insert(order, "first")
			end)
			local folder = trove:add(Instance.new("Folder"))
			local signal = Signal.new()
			local fired = 0
			trove:connect(signal, function()
				fired += 1
			end)
			local child = trove:extend()
			child:add(function()
				table.insert(order, "child")
			end)
			trove:add(function()
				table.insert(order, "last")
			end)
			trove:clean()
			signal:Fire()
			t.expect(order).deepEqual({ "last", "child", "first" })
			t.expect(fired).equal(0)
			t.expect(pcall(function()
				folder.Parent = workspace
			end)).falsy()
		end)

		t.test("clean twice is safe and the trove can be used again", function()
			local trove = Trove.new()
			local runs = 0
			trove:add(function()
				runs += 1
			end)
			trove:clean()
			trove:clean()
			trove:add(function()
				runs += 1
			end)
			trove:Destroy()
			t.expect(runs).equal(2)
		end)
	end)

	t.describe("Spring", function()
		t.test("settles on its target", function()
			local spring = Spring.new(0, 4, 0.6)
			spring.Target = 10
			for _ = 1, 240 do
				spring:step(1 / 60)
			end
			t.expect(spring.Value).near(10, 1e-4)
			t.expect(spring:isResting()).truthy()
		end)

		t.test("an underdamped spring overshoots and a critically damped one does not", function()
			local bouncy = Spring.new(0, 4, 0.3)
			local firm = Spring.new(0, 4, 1)
			bouncy.Target = 1
			firm.Target = 1
			local bouncyPeak = 0
			local firmPeak = 0
			for _ = 1, 240 do
				bouncyPeak = math.max(bouncyPeak, bouncy:step(1 / 60))
				firmPeak = math.max(firmPeak, firm:step(1 / 60))
			end
			t.expect(bouncyPeak > 1.05).truthy()
			t.expect(firmPeak <= 1 + 1e-9).truthy()
		end)

		t.test("the step size does not change where it ends up", function()
			local coarse = Spring.new(0, 3, 0.5)
			local fine = Spring.new(0, 3, 0.5)
			coarse.Target = 5
			fine.Target = 5
			for _ = 1, 10 do
				coarse:step(0.05)
			end
			for _ = 1, 100 do
				fine:step(0.005)
			end
			t.expect(coarse.Value).near(fine.Value, 1e-6)
		end)

		t.test("snap and impulse", function()
			local spring = Spring.new(0, 4, 0.6)
			spring:impulse(5)
			t.expect(spring:isResting()).falsy()
			spring:snap(3)
			t.expect(spring.Value).equal(3)
			t.expect(spring.Target).equal(3)
			t.expect(spring:isResting()).truthy()
		end)
	end)
end
