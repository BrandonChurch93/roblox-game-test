--!strict
local Shared = script.Parent.Parent
local Format = require(Shared.Format)
local Runner = require(script.Parent.Runner)
local Vectors = require(script.Parent.Vectors) :: any

return function(t: Runner.Context)
	t.describe("formatNumber", function()
		for _, case in Vectors.formatNumber do
			t.test("n = " .. tostring(case.n), function()
				t.expect(Format.number(case.n)).equal(case.text)
			end)
		end
		t.test("a negative number shows as zero", function()
			t.expect(Format.number(-5)).equal("0")
		end)
		t.test("never shows more than the player has", function()
			t.expect(Format.number(1999)).equal("1.99K")
			t.expect(Format.number(999999999)).equal("999M")
		end)
	end)

	t.describe("formatRate", function()
		for _, case in Vectors.formatRate do
			t.test("n = " .. tostring(case.n), function()
				t.expect(Format.rate(case.n)).equal(case.text)
			end)
		end
		t.test("a negative rate shows as zero", function()
			t.expect(Format.rate(-0.5)).equal("0")
		end)
	end)

	t.describe("Format", function()
		t.test("cash has a leading dollar sign", function()
			t.expect(Format.cash(1234)).equal("$" .. Format.number(1234))
		end)
		t.test("cash rate ends in per second", function()
			t.expect(Format.cashRate(1.5)).equal("$" .. Format.rate(1.5) .. "/s")
		end)
		t.test("clock shows minutes and seconds", function()
			t.expect(Format.clock(0)).equal("0:00")
			t.expect(Format.clock(59.2)).equal("1:00")
			t.expect(Format.clock(125)).equal("2:05")
		end)
		t.test("clock shows hours past an hour", function()
			t.expect(Format.clock(3725)).equal("1:02:05")
		end)
		t.test("percent keeps up to four significant digits", function()
			t.expect(Format.percent(97.78)).equal("97.78")
			t.expect(Format.percent(31)).equal("31")
			t.expect(Format.percent(0.02)).equal("0.02")
			t.expect(Format.percent(0.012346)).equal("0.01235")
			t.expect(Format.percent(0)).equal("0")
		end)
	end)
end
