--!strict
local Districts = require(script.Parent.Config.Districts) :: any
local Pets = require(script.Parent.Config.Pets) :: any
local Rarities = require(script.Parent.Config.Rarities) :: any
local Rewards = require(script.Parent.Config.Rewards) :: any

local IndexBook = {}

export type Seen = { [string]: boolean }
export type Page = { Id: string, Pets: { string } }

IndexBook.SPECIALS = "specials"

local WILD = "wild"
local BONUS_KINDS = { cash = "cash_bonus_percent", luck = "luck_bonus_percent" }

local specials: { string }? = nil

local function specialList(): { string }
	if specials then
		return specials
	end
	local list: { string } = {}
	for id, row in Pets.ById do
		if row.Source ~= WILD then
			table.insert(list, id)
		end
	end
	table.sort(list, function(a: string, b: string): boolean
		local rankA, rankB = Rarities.ById[Pets.ById[a].Rarity].Order, Rarities.ById[Pets.ById[b].Rarity].Order
		if rankA ~= rankB then
			return rankA < rankB
		end
		return Pets.ById[a].Name < Pets.ById[b].Name
	end)
	specials = list
	return list
end

function IndexBook.pages(): { Page }
	local pages: { Page } = {}
	for _, district in Districts.Order do
		table.insert(pages, { Id = district, Pets = Pets.ByDistrict[district] or {} })
	end
	table.insert(pages, { Id = IndexBook.SPECIALS, Pets = specialList() })
	return pages
end

function IndexBook.page(id: string): Page?
	for _, page in IndexBook.pages() do
		if page.Id == id then
			return page
		end
	end
	return nil
end

function IndexBook.found(seen: Seen, pets: { string }): number
	local count = 0
	for _, id in pets do
		if seen[id] then
			count += 1
		end
	end
	return count
end

-- Milestones count district pets only: Specials come from rewards and passes, not from the hunt.
function IndexBook.districtFound(seen: Seen): number
	local count = 0
	for _, district in Districts.Order do
		count += IndexBook.found(seen, Pets.ByDistrict[district] or {})
	end
	return count
end

function IndexBook.milestone(count: number): any?
	for _, row in Rewards.IndexMilestones do
		if row.Count == count then
			return row
		end
	end
	return nil
end

function IndexBook.key(count: number): string
	return tostring(count)
end

function IndexBook.claimable(seen: Seen, claimed: Seen): { number }
	local found = IndexBook.districtFound(seen)
	local list: { number } = {}
	for _, row in Rewards.IndexMilestones do
		if found >= row.Count and not claimed[IndexBook.key(row.Count)] then
			table.insert(list, row.Count)
		end
	end
	return list
end

function IndexBook.bonusPercent(claimed: Seen, which: "cash" | "luck"): number
	local kind = BONUS_KINDS[which]
	local total = 0
	for _, row in Rewards.IndexMilestones do
		if row.Reward.Kind == kind and claimed[IndexBook.key(row.Count)] then
			total += row.Reward.Value
		end
	end
	return total
end

return IndexBook
