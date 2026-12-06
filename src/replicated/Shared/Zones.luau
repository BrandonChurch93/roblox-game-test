--!strict
local Zones = {}

export type Zone = {
	Id: string,
	Name: string,
	Shape: string,
	Circle: { number }?,
	Rect: { number }?,
	MinY: number,
	MaxY: number,
}

function Zones.contains(zone: Zone, x: number, y: number, z: number): boolean
	if y < zone.MinY or y > zone.MaxY then
		return false
	end
	if zone.Shape == "circle" then
		local circle = zone.Circle :: { number }
		local dx = x - circle[1]
		local dz = z - circle[2]
		return dx * dx + dz * dz <= circle[3] * circle[3]
	end
	local rect = zone.Rect :: { number }
	return x >= rect[1] and x <= rect[3] and z >= rect[2] and z <= rect[4]
end

function Zones.at(zones: { Zone }, x: number, y: number, z: number): string?
	for _, zone in zones do
		if Zones.contains(zone, x, y, z) then
			return zone.Id
		end
	end
	return nil
end

function Zones.resolve(zones: { Zone }, x: number, y: number, z: number, lastZone: string?): string?
	return Zones.at(zones, x, y, z) or lastZone
end

function Zones.find(zones: { Zone }, id: string): Zone?
	for _, zone in zones do
		if zone.Id == id then
			return zone
		end
	end
	return nil
end

function Zones.center(zone: Zone): (number, number)
	if zone.Shape == "circle" then
		local circle = zone.Circle :: { number }
		return circle[1], circle[2]
	end
	local rect = zone.Rect :: { number }
	return (rect[1] + rect[3]) / 2, (rect[2] + rect[4]) / 2
end

return Zones
