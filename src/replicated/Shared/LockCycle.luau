--!strict
local LockCycle = {}

export type Cycle = {
	Open: boolean,
	Until: number,
	OpenSeconds: number,
	ClosedSeconds: number,
	Holds: { [string]: boolean },
}

function LockCycle.new(now: number, openSeconds: number, closedSeconds: number, startOpen: boolean?): Cycle
	local open = startOpen ~= false
	return {
		Open = open,
		Until = now + (if open then openSeconds else closedSeconds),
		OpenSeconds = openSeconds,
		ClosedSeconds = closedSeconds,
		Holds = {},
	}
end

function LockCycle.held(cycle: Cycle): boolean
	return next(cycle.Holds) ~= nil
end

-- Returns true when the gate changed. A held gate stays open whatever the clock says.
function LockCycle.step(cycle: Cycle, now: number): boolean
	if LockCycle.held(cycle) then
		local changed = not cycle.Open
		cycle.Open = true
		return changed
	end
	local was = cycle.Open
	local period = cycle.OpenSeconds + cycle.ClosedSeconds
	if period > 0 and now - cycle.Until > period then
		cycle.Until += math.floor((now - cycle.Until) / period) * period
	end
	while now >= cycle.Until do
		cycle.Open = not cycle.Open
		cycle.Until += if cycle.Open then cycle.OpenSeconds else cycle.ClosedSeconds
	end
	return cycle.Open ~= was
end

-- A gate opened by a hold has spent its open time: when the last hold lets go it locks and the cycle runs on from there.
function LockCycle.hold(cycle: Cycle, key: string, now: number): boolean
	local was = cycle.Open
	cycle.Holds[key] = true
	if not was then
		cycle.Until = now
	end
	cycle.Open = true
	return not was
end

function LockCycle.release(cycle: Cycle, key: string, now: number): boolean
	if not cycle.Holds[key] then
		return false
	end
	cycle.Holds[key] = nil
	if not LockCycle.held(cycle) and now >= cycle.Until then
		cycle.Until = now
	end
	return LockCycle.step(cycle, now)
end

function LockCycle.secondsLeft(cycle: Cycle, now: number): number?
	if LockCycle.held(cycle) then
		return nil
	end
	return math.max(cycle.Until - now, 0)
end

return LockCycle
