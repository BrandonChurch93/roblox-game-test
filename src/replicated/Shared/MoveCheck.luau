--!strict
local MoveCheck = {}

export type Settings = {
	WindowSeconds: number,
	TeleportStuds: number,
	SpeedFactor: number,
	SpeedSlackStuds: number,
}

export type Sample = { At: number, Position: Vector3, WalkSpeed: number }

local function flat(offset: Vector3): Vector3
	return Vector3.new(offset.X, 0, offset.Z)
end

-- A fall is free: only ground covered and height gained count, so a long drop is never a teleport.
function MoveCheck.jump(from: Vector3, to: Vector3): number
	return math.max(flat(to - from).Magnitude, math.max(to.Y - from.Y, 0))
end

function MoveCheck.isTeleport(from: Vector3, to: Vector3, settings: Settings): boolean
	return MoveCheck.jump(from, to) > settings.TeleportStuds
end

function MoveCheck.prune(samples: { Sample }, settings: Settings)
	local newest = samples[#samples]
	if not newest then
		return
	end
	while #samples > 2 and newest.At - samples[2].At >= settings.WindowSeconds do
		table.remove(samples, 1)
	end
end

-- Straight ground covered from the oldest sample a full window back, against the fastest walk speed the server set in that time.
function MoveCheck.speed(samples: { Sample }, settings: Settings): (boolean, number, number)
	local newest = samples[#samples]
	local oldest = samples[1]
	if not newest or not oldest or newest.At - oldest.At < settings.WindowSeconds then
		return false, 0, 0
	end
	local fastest = 0
	for _, sample in samples do
		fastest = math.max(fastest, sample.WalkSpeed)
	end
	local span = newest.At - oldest.At
	local moved = flat(newest.Position - oldest.Position).Magnitude
	local allowed = fastest * span * settings.SpeedFactor + settings.SpeedSlackStuds
	return moved > allowed, moved, allowed
end

return MoveCheck
