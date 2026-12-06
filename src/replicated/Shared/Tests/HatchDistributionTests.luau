--!strict
local Shared = script.Parent.Parent
local Config = Shared.Config
local Formulas = require(Shared.Formulas)
local Runner = require(script.Parent.Runner)
local Districts = require(Config.Districts) :: any
local Finishes = require(Config.Finishes) :: any
local Pets = require(Config.Pets) :: any
local Rarities = require(Config.Rarities) :: any

local ROLLS = 200000
local SEED = 20261206
local STANDARD_ERRORS = 4
local PERCENT_TOTAL = 100
local LUCKS = { 1, 3 }

local function withinErrors(hits: number, percent: number): (boolean, string)
	local p = percent / PERCENT_TOTAL
	local share = hits / ROLLS
	local standardError = math.sqrt(p * (1 - p) / ROLLS)
	local ok = math.abs(share - p) <= STANDARD_ERRORS * standardError
	return ok, string.format("share %.5f, computed %.5f, standard error %.6f", share, p, standardError)
end

return function(t: Runner.Context)
	local eggId = Districts.ById[Districts.Order[1]].Eggs.Day

	t.describe("Hatch distribution", function()
		for _, luck in LUCKS do
			t.test(eggId .. " rarity shares at luck " .. luck, function()
				local _, percents = Formulas.adjustedOdds(eggId, luck)
				local expected: { [string]: number } = {}
				for _, entry in percents do
					local rarity = Pets.ById[entry.pet].Rarity
					expected[rarity] = (expected[rarity] or 0) + entry.percent
				end
				local rng = Random.new(SEED)
				local hits: { [string]: number } = {}
				for _ = 1, ROLLS do
					local rarity = Pets.ById[Formulas.rollPet(eggId, luck, rng)].Rarity
					hits[rarity] = (hits[rarity] or 0) + 1
				end
				local seen = 0
				for _, rarity in Rarities.Order do
					if expected[rarity] then
						seen += 1
						local ok, detail = withinErrors(hits[rarity] or 0, expected[rarity])
						if not ok then
							error(rarity .. ": " .. detail, 0)
						end
					elseif hits[rarity] then
						error(rarity .. " was rolled and is not in the egg", 0)
					end
				end
				t.expect(seen > 1).truthy()
			end)

			t.test("finish and size shares at luck " .. luck, function()
				local effective = Formulas.effectiveLuck(eggId, luck)
				local rng = Random.new(SEED + 1)
				for _, variant in
					{
						{ rows = Finishes.Finishes, chances = Formulas.finishChances(effective), roll = Formulas.rollFinish },
						{ rows = Finishes.Sizes, chances = Formulas.sizeChances(effective), roll = Formulas.rollSize },
					}
				do
					local hits: { [string]: number } = {}
					for _ = 1, ROLLS do
						local id = variant.roll(effective, rng)
						hits[id] = (hits[id] or 0) + 1
					end
					for _, row in variant.rows do
						local ok, detail = withinErrors(hits[row.Id] or 0, variant.chances[row.Id])
						if not ok then
							error(row.Id .. ": " .. detail, 0)
						end
					end
				end
			end)
		end

		t.test("the same seed gives the same pets", function()
			local first = Random.new(SEED)
			local second = Random.new(SEED)
			for _ = 1, 50 do
				t.expect(Formulas.rollPet(eggId, 1, first)).equal(Formulas.rollPet(eggId, 1, second))
			end
		end)
	end)
end
