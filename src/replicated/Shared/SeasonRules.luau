--!strict
-- The Bay Pass from a season record alone: where the player stands, and which rewards are paid, waiting or claimable.
local Config = script.Parent:WaitForChild("Config")
local Formulas = require(script.Parent.Formulas)
local LiveConfig = require(script.Parent.LiveConfig)
local Season = require(Config.Season) :: any

local SeasonRules = {}

export type Track = "Free" | "Premium"
export type RewardState = "locked" | "claimable" | "claimed" | "waiting"

function SeasonRules.row(tier: number): any?
	for _, row in Season.Rewards do
		if row.Tier == tier then
			return row
		end
	end
	return nil
end

function SeasonRules.position(entry: any): (number, number)
	return Formulas.seasonTier(entry.Xp, entry.BoughtTiers)
end

local function claimedSet(entry: any, track: Track): { [string]: boolean }
	return if track == "Free" then entry.ClaimedFree else entry.ClaimedPremium
end

function SeasonRules.isClaimed(entry: any, track: Track, tier: number): boolean
	return claimedSet(entry, track)[tostring(tier)] == true
end

-- Waiting: on a tier the player stands on, but an earned-only kind whose tier XP alone has not reached yet.
function SeasonRules.state(entry: any, track: Track, tier: number): RewardState
	if SeasonRules.isClaimed(entry, track, tier) then
		return "claimed"
	end
	local row = SeasonRules.row(tier)
	local earnedTier, current = SeasonRules.position(entry)
	if not row or tier > current or (track == "Premium" and not entry.Premium) then
		return "locked"
	end
	if not Formulas.seasonRewardPaid(row[track].Kind, tier, earnedTier, current) then
		return "waiting"
	end
	return "claimable"
end

function SeasonRules.xpToReach(entry: any, tier: number): number
	return math.max(0, tier * Season.XpPerTier - entry.Xp)
end

function SeasonRules.canSkip(entry: any, tiers: number): boolean
	local _, current = SeasonRules.position(entry)
	return Season.Tiers - current >= tiers
end

function SeasonRules.endUtc(): number
	return LiveConfig.get("SeasonEndUtc")
end

function SeasonRules.isActive(now: number): boolean
	local ends = SeasonRules.endUtc()
	return (Season.StartUtc == 0 or now >= Season.StartUtc) and (ends == 0 or now < ends)
end

return SeasonRules
