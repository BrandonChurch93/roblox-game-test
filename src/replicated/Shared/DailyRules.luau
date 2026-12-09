--!strict
-- The daily ladder from the saved streak and the server clock: which day is next, whether it can be claimed, and VIP's second gift.
local Config = script.Parent:WaitForChild("Config")
local Rewards = require(Config.Rewards) :: any

local DailyRules = {}

local DAY_SECONDS = 86400
local HOUR_SECONDS = 3600

export type Daily = { Streak: number, LastClaimAt: number, VipLastClaimAt: number }
export type State = {
	Day: number,
	Streak: number,
	CanClaim: boolean,
	ClaimedToday: boolean,
	Restarts: boolean,
	CanVip: boolean,
	NextAt: number,
}

local function utcDay(seconds: number): number
	return math.floor(seconds / DAY_SECONDS)
end

function DailyRules.length(): number
	return #Rewards.Daily
end

function DailyRules.dayOf(streak: number): number
	return (streak - 1) % DailyRules.length() + 1
end

-- Missing more than the grace since the last claim restarts the ladder at day one; after the last day it loops.
function DailyRules.state(daily: Daily, now: number, vip: boolean): State
	local claimedToday = daily.LastClaimAt > 0 and utcDay(daily.LastClaimAt) == utcDay(now)
	local restarts = daily.LastClaimAt <= 0 or now - daily.LastClaimAt > Rewards.DailyStreakGraceHours * HOUR_SECONDS
	local streak = if claimedToday then daily.Streak elseif restarts then 0 else daily.Streak
	local day = if claimedToday then DailyRules.dayOf(streak) else DailyRules.dayOf(streak + 1)
	local vipToday = daily.VipLastClaimAt > 0 and utcDay(daily.VipLastClaimAt) == utcDay(now)
	return {
		Day = day,
		Streak = streak,
		CanClaim = not claimedToday,
		ClaimedToday = claimedToday,
		Restarts = restarts and not claimedToday and daily.LastClaimAt > 0,
		CanVip = vip and claimedToday and not vipToday,
		NextAt = (utcDay(now) + 1) * DAY_SECONDS,
	}
end

function DailyRules.reward(day: number): any
	return Rewards.Daily[day].Reward
end

-- VIP's second gift pays the same day's reward again, but never a luck potion: gems at the potion's gem price instead.
function DailyRules.vipReward(day: number): any
	local reward = DailyRules.reward(day)
	if reward.Kind == "potion_luck" then
		return { Kind = "gems", Value = reward.Value * Rewards.PotionLuck.GemPrice }
	end
	return reward
end

return DailyRules
