--!strict
local Shared = script.Parent.Parent
local Copy = require(Shared.Copy)
local Formulas = require(Shared.Formulas)
local Runner = require(script.Parent.Runner)
local Vectors = require(script.Parent.VectorsAddendum01) :: any
local Roles = require(Shared.Config.Roles) :: any

return function(t: Runner.Context)
	t.describe("Addendum 01 formulas", function()
		for index, case in Vectors.callPay do
			t.test(string.format("callPay %d %s reach %d%s", index, case.kind, case.reach, if case.helper then " helper" else ""), function()
				local cash = if case.helper
					then Formulas.callHelperPay(case.kind, case.reach, case.playerMult)
					else Formulas.callPay(case.kind, case.reach, case.speedBonus, case.streakBonus, case.playerMult)
				t.expect(cash).near(case.cash)
			end)
		end

		for index, case in Vectors.callSpeedBonus do
			t.test(string.format("callSpeedBonus %d %s at %s", index, case.kind, tostring(case.seconds)), function()
				t.expect(Formulas.callSpeedBonus(case.kind, case.seconds)).near(case.bonus)
			end)
		end

		for _, case in Vectors.callStreakBonus do
			t.test("callStreakBonus streak " .. case.streak, function()
				t.expect(Formulas.callStreakBonus(case.streak)).near(case.bonus)
			end)
		end

		for index, case in Vectors.calloutGap do
			t.test(string.format("calloutGap %d players %d holder %s", index, case.players, tostring(case.holder)), function()
				local range = Formulas.calloutGapRange(case.players, case.holder)
				t.expect(range[1]).near(case.min)
				t.expect(range[2]).near(case.max)
			end)
		end

		for _, case in Vectors.pedestrianPets do
			t.test("pedestrianPets " .. case.pedestrians, function()
				t.expect(Formulas.pedestriansWithPets(case.pedestrians)).equal(case.withPets)
			end)
		end

		for index, case in Vectors.copyFill do
			t.test(index .. " copyFill " .. case.module .. " " .. case.row .. " " .. case.field, function()
				t.expect(case.module).equal("Roles")
				local row = Roles.ById[case.row]
				t.expect(row ~= nil).truthy()
				t.expect(row[case.field]).equal(case.template)
				t.expect(Copy.row(row, case.field, nil)).equal(case.text)
				t.expect(Copy.fill(case.template, row.Fill, row)).equal(case.text)
			end)
		end
	end)
end
