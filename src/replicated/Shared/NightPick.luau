--!strict
local NightPick = {}

local PRIME = 2147483647
local BASE = 131
local NIGHT_STEP = 7919

local function seedOf(text: string, night: number): number
	local h = 0
	for index = 1, #text do
		h = (h * BASE + string.byte(text, index)) % PRIME
	end
	return (h + night * NIGHT_STEP) % PRIME
end

function NightPick.value(key: string, night: number): number
	return Random.new(seedOf(key, night)):NextNumber()
end

function NightPick.share(buildingKey: string, night: number, min: number, max: number): number
	return min + (max - min) * NightPick.value(buildingKey, night)
end

function NightPick.isLit(buildingKey: string, windowKey: string, night: number, share: number): boolean
	return NightPick.value(buildingKey .. "|" .. windowKey, night) < share
end

function NightPick.positionKey(position: Vector3): string
	return string.format("%.1f,%.1f,%.1f", position.X, position.Y, position.Z)
end

return NightPick
