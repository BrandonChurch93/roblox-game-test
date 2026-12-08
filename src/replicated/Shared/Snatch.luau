--!strict
local Config = script.Parent:WaitForChild("Config")
local Roles = require(Config.Roles) :: any
local Showcase = require(Config.Showcase) :: any

local Snatch = {}

local RULES = Showcase.Rules
local SECONDS_PER_MINUTE = 60

export type Pet = { Bonded: boolean, Paid: string, SafeUntil: number? }
-- A resident has no UserId and no policy: residents are not players, so the paid trading rule does not reach them.
export type Party = {
	Resident: boolean,
	UserId: number?,
	Role: string?,
	TradingAllowed: boolean?,
	PlaytimeSeconds: number?,
}
export type Refusal = "own" | "patrol" | "bonded" | "paid" | "safe" | "locked" | "protected"

local function perks(role: string?): { [string]: any }
	local row = role and Roles.ById[role]
	return if row and row.Perks then row.Perks else {}
end

function Snatch.canSnatch(role: string?): boolean
	return perks(role).CanSnatch ~= false
end

function Snatch.protected(owner: Party): boolean
	if owner.Resident then
		return false
	end
	return (owner.PlaytimeSeconds or 0) < RULES.NewPlayerProtectionMinutes * SECONDS_PER_MINUTE
end

-- The order matters only for the reason shown: your own pet first, then who you are, then the pet, then the home.
function Snatch.refusal(pet: Pet, owner: Party, snatcher: Party, now: number, locked: boolean): Refusal?
	if not owner.Resident and owner.UserId == snatcher.UserId then
		return "own"
	end
	if not Snatch.canSnatch(snatcher.Role) then
		return "patrol"
	end
	if pet.Bonded or pet.Paid == "egg" then
		return "bonded"
	end
	if pet.Paid == "luck" and not owner.Resident and not (owner.TradingAllowed == true and snatcher.TradingAllowed == true) then
		return "paid"
	end
	if pet.SafeUntil and pet.SafeUntil > now then
		return "safe"
	end
	if locked then
		return "locked"
	end
	if Snatch.protected(owner) then
		return "protected"
	end
	return nil
end

function Snatch.channelSeconds(role: string?, revenge: boolean): number
	local base = if revenge then RULES.RevengeChannelSeconds else RULES.SnatchChannelSeconds
	return base * (1 - (perks(role).SnatchSpeedBonus or 0))
end

function Snatch.shownOnMap(role: string?): boolean
	return perks(role).ShownOnMapWhenCarrying == true
end

function Snatch.bountyBonus(role: string?): number
	return perks(role).BountyBonus or 0
end

function Snatch.announced(rarity: string, rarities: any): boolean
	local row = rarities.ById[rarity]
	local floor = rarities.ById[RULES.SnatchAnnounceMinRarity]
	return row ~= nil and floor ~= nil and row.Order >= floor.Order
end

return Snatch
