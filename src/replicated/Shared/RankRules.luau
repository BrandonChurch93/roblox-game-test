--!strict
-- What a Rank up costs, keeps and releases, worked out from player data alone: the server acts on it, the Rank screen shows it.
local Config = script.Parent:WaitForChild("Config")
local Pets = require(Config.Pets) :: any
local Rank = require(Config.Rank) :: any

local RankRules = {}

export type Plan = {
	Rank: number,
	Next: number?,
	Cost: number?,
	Cash: number,
	Release: { string },
	Keep: { string },
	KeptFavorites: { string },
	Gems: number,
	FreeEggs: { [string]: number },
	FreeEggCount: number,
	PaidEggCount: number,
	Incubators: { number },
	KeptIncubators: number,
	TrunkCount: number,
}

function RankRules.favoriteSlots(rank: number): number
	return math.min(Rank.FavoriteSlotsBase + Rank.FavoriteSlotsPerRank * rank, Rank.FavoriteSlotsMax)
end

function RankRules.cost(rank: number): number?
	if rank >= Rank.MaxRank then
		return nil
	end
	return Rank.Costs[rank + 1]
end

function RankRules.releaseGems(petId: string): number
	local row = Pets.ById[petId]
	return if row then Rank.ReleaseGemsByRarity[row.Rarity] or 0 else 0
end

-- A pet from a paid egg and a Bonded pet are never released; favorites are kept up to the slots, newest hatch last.
local function protected(record: any): boolean
	return record.Bonded == true or record.Paid == "egg"
end

function RankRules.favoritesKept(data: any): { [string]: boolean }
	local favorites: { { Uid: string, At: number } } = {}
	for uid, record in data.Pets do
		if record.Favorite and not protected(record) then
			table.insert(favorites, { Uid = uid, At = record.HatchedAt or 0 })
		end
	end
	table.sort(favorites, function(a, b)
		if a.At == b.At then
			return a.Uid < b.Uid
		end
		return a.At < b.At
	end)
	local kept: { [string]: boolean } = {}
	for index = 1, math.min(#favorites, RankRules.favoriteSlots(data.Rank)) do
		kept[favorites[index].Uid] = true
	end
	return kept
end

function RankRules.plan(data: any): Plan
	local nextRank = if data.Rank < Rank.MaxRank then data.Rank + 1 else nil
	local plan: Plan = {
		Rank = data.Rank,
		Next = nextRank,
		Cost = RankRules.cost(data.Rank),
		Cash = data.Cash,
		Release = {},
		Keep = {},
		KeptFavorites = {},
		Gems = 0,
		FreeEggs = {},
		FreeEggCount = 0,
		PaidEggCount = 0,
		Incubators = {},
		KeptIncubators = 0,
		TrunkCount = 0,
	}
	local kept = RankRules.favoritesKept(data)
	for uid, record in data.Pets do
		if protected(record) or kept[uid] then
			table.insert(plan.Keep, uid)
			if kept[uid] then
				table.insert(plan.KeptFavorites, uid)
			end
		else
			table.insert(plan.Release, uid)
			plan.Gems += RankRules.releaseGems(record.Id)
		end
	end
	table.sort(plan.Release)
	table.sort(plan.Keep)
	table.sort(plan.KeptFavorites)
	for eggId, count in data.Eggs do
		if count.Free > 0 then
			plan.FreeEggs[eggId] = count.Free
			plan.FreeEggCount += count.Free
		end
		plan.PaidEggCount += count.Paid
	end
	for index, entry in data.Incubators do
		if type(entry) == "table" then
			if entry.Paid then
				plan.KeptIncubators += 1
			else
				table.insert(plan.Incubators, index)
			end
		end
	end
	for _, count in data.Trunk do
		plan.TrunkCount += count
	end
	return plan
end

function RankRules.canAfford(plan: Plan): boolean
	return plan.Cost ~= nil and plan.Cash >= plan.Cost
end

return RankRules
