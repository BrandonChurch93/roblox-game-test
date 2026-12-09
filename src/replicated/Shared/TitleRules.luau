--!strict
-- Titles and badge triggers worked out from player data: the server awards from it, the picker shows from it.
local Config = script.Parent:WaitForChild("Config")
local IndexBook = require(script.Parent.IndexBook)
local Badges = require(Config.Badges) :: any
local Races = require(Config.Races) :: any
local Sprint = require(Config.Sprint) :: any
local Titles = require(Config.Titles) :: any

local TitleRules = {}

local GOLD = "Gold"
local VEHICLES_STAT = "vehicles_bought"
local STORED: { [string]: boolean } = { season_reward = true, membership_once = true }

export type Context = { Passes: { [string]: boolean }? }

local byId: { [string]: any } = {}
for _, row in Titles.List do
	byId[row.Id] = row
end

function TitleRules.row(id: string): any?
	return byId[id]
end

function TitleRules.isStored(kind: string): boolean
	return STORED[kind] == true
end

function TitleRules.goldAllRoutes(data: any): boolean
	for _, route in Races.Routes do
		local row = data.Races[route.Id]
		if not row or row.Medal ~= GOLD then
			return false
		end
	end
	return #Races.Routes > 0
end

-- The rule kinds titles and badges share.
function TitleRules.meets(data: any, rule: any, context: Context?): boolean
	local kind = rule.Kind
	if kind == "rank" then
		return data.Rank >= rule.Value
	elseif kind == "index_count" then
		return IndexBook.districtFound(data.Index) >= rule.Value
	elseif kind == "sprint_max" then
		return data.Sprint.Level >= Sprint.MaxLevel
	elseif kind == "vehicles_owned" then
		return (data.Stats[VEHICLES_STAT] or 0) >= rule.Value
	elseif kind == "gold_all_routes" then
		return TitleRules.goldAllRoutes(data)
	elseif kind == "stat" then
		return (data.Stats[rule.Stat] or 0) >= rule.Value
	elseif kind == "pass" then
		local passes = context and context.Passes
		return passes ~= nil and passes[rule.Pass] == true
	elseif kind == "join" then
		return true
	elseif kind == "home_tier" then
		return data.Home.Tier >= rule.Value
	elseif kind == "reach" then
		return data.Reach >= rule.Value
	elseif kind == "own_finish" then
		for _, pet in data.Pets do
			if pet.Finish == rule.Value then
				return true
			end
		end
		return false
	end
	return false
end

function TitleRules.holds(data: any, id: string, context: Context?): boolean
	if id == Titles.DefaultTitle then
		return true
	end
	local row = byId[id]
	if not row then
		return false
	end
	if STORED[row.Unlock.Kind] then
		return data.Cosmetics.Titles[id] == true
	end
	return TitleRules.meets(data, row.Unlock, context)
end

function TitleRules.held(data: any, context: Context?): { string }
	local list = {}
	for _, row in Titles.List do
		if TitleRules.holds(data, row.Id, context) then
			table.insert(list, row.Id)
		end
	end
	return list
end

-- A hatch badge fires on the moment, not on data: a hatch of exactly the rarity, or of the size.
function TitleRules.hatchMeets(trigger: any, hatch: { Rarity: string, Size: string, Finish: string }): boolean
	if trigger.Kind == "hatch_rarity" then
		return hatch.Rarity == trigger.Value
	elseif trigger.Kind == "hatch_size" then
		return hatch.Size == trigger.Value
	elseif trigger.Kind == "own_finish" then
		return hatch.Finish == trigger.Value
	end
	return false
end

function TitleRules.badges(): { any }
	return Badges.List
end

return TitleRules
