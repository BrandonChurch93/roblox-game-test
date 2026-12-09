--!strict
local Config = script.Parent:WaitForChild("Config")
local Events = require(Config.Events) :: any
local LiveConfig = require(script.Parent.LiveConfig)

local CityEventRules = {}

local SECONDS_PER_MINUTE = 60
local PLAY = Events.Play

export type Finish = { UserId: number, Seconds: number }
export type Place = { UserId: number, Seconds: number, Place: number }

function CityEventRules.rowOf(id: string): any
	for _, row in Events.CityEvents do
		if row.Id == id then
			return row
		end
	end
	return nil
end

-- The first event starts after the quiet first minutes and a full warning, so not even a warning falls inside them.
function CityEventRules.firstStart(startedAt: number): number
	return startedAt + Events.FirstEventDelayMinutes * SECONDS_PER_MINUTE + Events.CityEventWarningSeconds
end

function CityEventRules.nextStart(startedAt: number, lastStart: number?): number
	if not lastStart then
		return CityEventRules.firstStart(startedAt)
	end
	return math.max(lastStart + Events.CityEventEveryMinutes * SECONDS_PER_MINUTE, CityEventRules.firstStart(startedAt))
end

function CityEventRules.choose(allowed: { [string]: boolean }, roll: number): string?
	local weights: { [string]: number } = LiveConfig.get("CityEventWeights")
	local total = 0
	for _, row in Events.CityEvents do
		if allowed[row.Id] then
			total += math.max(weights[row.Id] or 0, 0)
		end
	end
	if total <= 0 then
		return nil
	end
	local pick = math.clamp(roll, 0, 1 - 1e-9) * total
	for _, row in Events.CityEvents do
		if allowed[row.Id] then
			pick -= math.max(weights[row.Id] or 0, 0)
			if pick < 0 then
				return row.Id
			end
		end
	end
	return nil
end

function CityEventRules.half(players: number): number
	return math.max(1, math.ceil(players * PLAY.HalfServerShare))
end

-- The furthest district at least half the server has, else the furthest anyone has.
function CityEventRules.furthest(order: { string }, counts: { [string]: number }, players: number): string?
	local need = CityEventRules.half(players)
	for index = #order, 1, -1 do
		if (counts[order[index]] or 0) >= need then
			return order[index]
		end
	end
	for index = #order, 1, -1 do
		if (counts[order[index]] or 0) >= 1 then
			return order[index]
		end
	end
	return nil
end

-- The furthest district at least half the server has reached; the first district when none qualifies.
function CityEventRules.reached(order: { string }, reaches: { number }): string
	local need = CityEventRules.half(#reaches)
	for index = #order, 1, -1 do
		local count = 0
		for _, reach in reaches do
			if reach >= index then
				count += 1
			end
		end
		if count >= need then
			return order[index]
		end
	end
	return order[1]
end

function CityEventRules.places(finishes: { Finish }): { Place }
	local list = table.clone(finishes)
	table.sort(list, function(a, b)
		if a.Seconds ~= b.Seconds then
			return a.Seconds < b.Seconds
		end
		return a.UserId < b.UserId
	end)
	local placed: { Place } = {}
	for index, finish in list do
		table.insert(placed, { UserId = finish.UserId, Seconds = finish.Seconds, Place = index })
	end
	return placed
end

function CityEventRules.placeGems(place: number, gems: { number }): number
	return gems[place] or 0
end

function CityEventRules.bonksNeeded(players: number): number
	return Events.Rewards.RampageBonksNeededPerPlayer * math.max(1, players)
end

-- Tokens for each bonker; the top bonker's bonus goes to the one who got to the top count first.
function CityEventRules.rampageTokens(bonks: { [number]: { Count: number, At: number } }): ({ [number]: number }, number?)
	local tokens: { [number]: number } = {}
	local top: number? = nil
	local topCount, topAt = 0, math.huge
	for userId, entry in bonks do
		if entry.Count > 0 then
			tokens[userId] = Events.Rewards.RampageBossTokens
			if entry.Count > topCount or (entry.Count == topCount and entry.At < topAt) then
				top, topCount, topAt = userId, entry.Count, entry.At
			end
		end
	end
	if top then
		tokens[top] += Events.Rewards.RampageTopBonkerBonusTokens
	end
	return tokens, top
end

function CityEventRules.gridSlot(ground: Vector3, facing: Vector3, index: number): Vector3
	local grid = PLAY.GrandPrix
	local right = facing:Cross(Vector3.yAxis).Unit
	local row = (index - 1) // grid.GridColumns
	local column = (index - 1) % grid.GridColumns
	return ground - facing * (grid.GridBackStuds + row * grid.GridRowStuds) + right * ((column - (grid.GridColumns - 1) / 2) * grid.GridAcrossStuds)
end

function CityEventRules.raccoonCount(homes: number): number
	return math.min(homes, Events.Rewards.RaccoonMax)
end

-- Where the Stork Express is along its run: a straight line through the target, entered and left at the run-in distance.
function CityEventRules.storkAt(center: Vector3, heading: Vector3, startedAt: number, now: number): (Vector3, number)
	local rush = PLAY.EggRush
	local along = -rush.StorkRunInStuds + (now - startedAt) * rush.StorkSpeed
	return center + heading * along + Vector3.new(0, rush.StorkHeightStuds, 0), along
end

function CityEventRules.storkSeconds(): number
	local rush = PLAY.EggRush
	return 2 * rush.StorkRunInStuds / rush.StorkSpeed
end

-- When the stork passes over a landing point: the time its run reaches the point's projection on its line.
function CityEventRules.dropAt(center: Vector3, heading: Vector3, startedAt: number, point: Vector3): number
	local rush = PLAY.EggRush
	local along = (point - center):Dot(heading)
	return startedAt + (along + rush.StorkRunInStuds) / rush.StorkSpeed
end

return CityEventRules
