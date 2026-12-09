--!strict
local WeatherRules = {}

export type Row = { Id: string, Weight: number, NightOnly: boolean?, Minutes: number, Aura: string? }
export type AuraRow = { Id: string, IncomeBonus: number }

function WeatherRules.allowed(rows: { Row }, isNight: boolean): { Row }
	local list = {}
	for _, row in rows do
		if row.Weight > 0 and (isNight or not row.NightOnly) then
			table.insert(list, row)
		end
	end
	return list
end

-- roll and pick are uniform draws in [0, 1): roll decides whether any weather starts, pick chooses among the allowed by weight.
function WeatherRules.choose(rows: { Row }, isNight: boolean, chance: number, roll: number, pick: number): Row?
	if roll >= chance then
		return nil
	end
	local allowed = WeatherRules.allowed(rows, isNight)
	local total = 0
	for _, row in allowed do
		total += row.Weight
	end
	if total <= 0 then
		return nil
	end
	local target = pick * total
	for _, row in allowed do
		target -= row.Weight
		if target < 0 then
			return row
		end
	end
	return allowed[#allowed]
end

function WeatherRules.find(rows: { Row }, id: string): Row?
	for _, row in rows do
		if row.Id == id then
			return row
		end
	end
	return nil
end

local function bonusOf(auras: { AuraRow }, id: string): number
	for _, row in auras do
		if row.Id == id then
			return row.IncomeBonus
		end
	end
	return 0
end

-- A pet that already holds the aura keeps its list. Full, the new aura takes the place of the weakest; among equals, the one held longest.
function WeatherRules.addAura(current: { string }, id: string, auras: { AuraRow }, max: number): ({ string }?, string?)
	if table.find(current, id) then
		return nil, nil
	end
	local list = table.clone(current)
	if #list < max then
		table.insert(list, id)
		return list, nil
	end
	local weakest = 1
	for index = 2, #list do
		if bonusOf(auras, list[index]) < bonusOf(auras, list[weakest]) then
			weakest = index
		end
	end
	local replaced = list[weakest]
	table.remove(list, weakest)
	table.insert(list, id)
	return list, replaced
end

-- The roll times due in (from, to]: every period from the first due time, so a jump of the clock runs each one it passed.
function WeatherRules.dueTimes(firstDue: number, period: number, from: number, to: number): { number }
	local list = {}
	if period <= 0 or to < firstDue then
		return list
	end
	local index = math.max(0, math.ceil((from - firstDue) / period))
	local at = firstDue + index * period
	if at <= from then
		at += period
	end
	while at <= to do
		table.insert(list, at)
		at += period
	end
	return list
end

return WeatherRules
