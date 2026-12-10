--!strict
local Config = script.Parent:WaitForChild("Config")
local Copy = require(script.Parent.Copy)
local Format = require(script.Parent.Format)
local Formulas = require(script.Parent.Formulas)
local Homes = require(Config.Homes) :: any
local Pets = require(Config.Pets) :: any
local Rewards = require(Config.Rewards) :: any
local Season = require(Config.Season) :: any
local Text = require(Config.Text) :: any
local Titles = require(Config.Titles) :: any
local VehicleCosmetics = require(Config.VehicleCosmetics) :: any
local Vehicles = require(Config.Vehicles) :: any

local RewardText = {}

local LISTS: { [string]: any } = {
	paint_finish = VehicleCosmetics.PaintFinishes,
	rims = VehicleCosmetics.Rims,
	underglow = VehicleCosmetics.Underglow,
	horn = VehicleCosmetics.Horns,
	nitro_trail = VehicleCosmetics.NitroTrails,
	decor_theme = Homes.DecorThemes,
	title = Titles.List,
}

local function nameIn(list: any, id: string): string
	for _, row in list do
		if row.Id == id then
			return row.Name
		end
	end
	return id
end

export type View = {
	Income: number,
	Reach: number,
	Restricted: boolean,
	Index: { [string]: boolean },
}

-- What a reward pays this player now; the server pays by it and the screens show it, so both read the same.
function RewardText.describe(reward: { [string]: any }, view: View): { [string]: any }
	local kind = reward.Kind
	if kind == "potion_luck" and view.Restricted then
		return { Kind = "gems", Value = reward.Value * Rewards.PotionLuck.GemPrice }
	elseif kind == "pet_or_gems" then
		return if view.Index[reward.Pet] == true then { Kind = "gems", Value = reward.Gems } else { Kind = "pet", Value = reward.Pet }
	elseif kind == "cash_minutes" then
		return { Kind = "cash", Value = math.floor(Formulas.cashMinutes(reward.Value, view.Income, view.Reach) + 0.5) }
	end
	return { Kind = kind, Value = reward.Value }
end

-- A reward as one short line, from a reward already described for this player: pet_or_gems and cash_minutes are resolved first.
function RewardText.label(reward: { [string]: any }): string
	local kind = reward.Kind
	local value = reward.Value
	local lines = Text.Reward
	if kind == "gems" then
		return Copy.named(lines.Gems, { value = Format.number(value) })
	elseif kind == "cash" then
		return Format.cash(value)
	elseif kind == "pet" then
		local row = Pets.ById[value]
		return Copy.named(lines.Pet, { pet = if row then row.Name else value })
	elseif kind == "tokens" then
		return Copy.named(lines.Tokens, { value = Format.number(value), tokens = Season.TokenName })
	elseif kind == "potion_luck" then
		return if value == 1 then lines.PotionOne else Copy.named(lines.Potion, { value = Format.number(value) })
	elseif kind == "egg_best_district" then
		return if value == 1 then lines.EggOne else Copy.named(lines.Egg, { value = Format.number(value) })
	elseif kind == "gems_and_egg" then
		return Copy.named(lines.GemsAndEgg, { value = Format.number(value) })
	elseif kind == "cash_bonus_percent" then
		return Copy.named(lines.CashBonus, { value = Format.number(value) })
	elseif kind == "luck_bonus_percent" then
		return Copy.named(lines.LuckBonus, { value = Format.number(value) })
	elseif kind == "vehicle" then
		local row = Vehicles.ById[value]
		return Copy.named(lines.Vehicle, { vehicle = if row then row.Name else value })
	elseif LISTS[kind] then
		return Copy.named(lines.Named[kind], { name = nameIn(LISTS[kind], value) })
	end
	return tostring(value)
end

local GLYPHS: { [string]: string } = {
	gems = "gem",
	cash = "coin",
	cash_minutes = "coin",
	pet = "paw",
	pet_or_gems = "paw",
	tokens = "token",
	potion_luck = "potion",
	egg_best_district = "egg",
	gems_and_egg = "egg",
	cash_bonus_percent = "coin",
	luck_bonus_percent = "sparkle",
	vehicle = "car",
	title = "badge",
	decor_theme = "home",
	-- One glyph per part of the car: five car glyphs in a row on the Bay Pass said nothing (UI, loop pass 2).
	paint_finish = "sparkle",
	rims = "gear",
	underglow = "sun",
	horn = "speaker",
	nitro_trail = "bolt",
}

function RewardText.glyph(reward: { [string]: any }): string
	return GLYPHS[reward.Kind] or "gift"
end

return RewardText
