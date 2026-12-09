--!strict
-- Quest draws and reset times, from the server clock: the server keeps the quests, the screen counts down to the next reset.
local Config = script.Parent:WaitForChild("Config")
local Quests = require(Config.Quests) :: any

local QuestRules = {}

local DAY_SECONDS = 86400
local HOUR_SECONDS = 3600
local WEEK_DAYS = 7
-- 1970-01-01 was a Thursday, which Lua's wday numbers 5.
local EPOCH_WDAY = 5

export type Kind = "Daily" | "Weekly"

local function resetDay(now: number): number
	return math.floor((now - Quests.DailyResetHourUtc * HOUR_SECONDS) / DAY_SECONDS)
end

function QuestRules.wday(day: number): number
	return (day + EPOCH_WDAY - 1) % WEEK_DAYS + 1
end

local function weekStart(now: number): number
	local day = resetDay(now)
	return day - (QuestRules.wday(day) - Quests.WeeklyResetWeekdayUtc) % WEEK_DAYS
end

function QuestRules.key(kind: Kind, now: number): string
	if kind == "Daily" then
		return "d" .. resetDay(now)
	end
	return "w" .. weekStart(now)
end

function QuestRules.nextReset(kind: Kind, now: number): number
	local offset = Quests.DailyResetHourUtc * HOUR_SECONDS
	if kind == "Daily" then
		return (resetDay(now) + 1) * DAY_SECONDS + offset
	end
	return (weekStart(now) + WEEK_DAYS) * DAY_SECONDS + offset
end

function QuestRules.pool(kind: Kind): { any }
	return if kind == "Daily" then Quests.Daily else Quests.Weekly
end

function QuestRules.count(kind: Kind): number
	return if kind == "Daily" then Quests.DailyCount else Quests.WeeklyCount
end

function QuestRules.row(kind: Kind, id: string): any?
	for _, row in QuestRules.pool(kind) do
		if row.Id == id then
			return row
		end
	end
	return nil
end

function QuestRules.tier(reach: number): number
	local list = Quests.TierByReach
	return list[math.clamp(reach, 1, #list)]
end

function QuestRules.target(kind: Kind, id: string, tier: number): number
	local row = QuestRules.row(kind, id)
	return if row then row.Targets[math.clamp(tier, 1, #row.Targets)] else 0
end

-- A row with Requires is drawn only while its condition holds; the draw never repeats a row.
function QuestRules.draw(kind: Kind, reach: number, conditions: { [string]: boolean }, rng: Random): { { Id: string, Tier: number, Progress: number, Claimed: boolean } }
	local open = {}
	for _, row in QuestRules.pool(kind) do
		if row.Requires == nil or conditions[row.Requires] == true then
			table.insert(open, row)
		end
	end
	local tier = QuestRules.tier(reach)
	local drawn = {}
	for _ = 1, math.min(QuestRules.count(kind), #open) do
		local row = table.remove(open, rng:NextInteger(1, #open))
		table.insert(drawn, { Id = row.Id, Tier = tier, Progress = 0, Claimed = false })
	end
	return drawn
end

return QuestRules
