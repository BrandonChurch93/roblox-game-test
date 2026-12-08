--!strict
local Ground = {}

local function roundedRect(x: number, z: number, rect: { number }, radius: number): (number, string)
	local cx, cz = (rect[1] + rect[3]) / 2, (rect[2] + rect[4]) / 2
	local hx, hz = (rect[3] - rect[1]) / 2 - radius, (rect[4] - rect[2]) / 2 - radius
	local dx, dz = math.abs(x - cx) - hx, math.abs(z - cz) - hz
	local ox, oz = math.max(dx, 0), math.max(dz, 0)
	local distance = math.max(math.sqrt(ox * ox + oz * oz) - radius, 0)
	local side
	if ox >= oz then
		side = if x >= cx then "east" else "west"
	else
		side = if z >= cz then "south" else "north"
	end
	return distance, side
end

local function rectTop(entry: any, x: number, z: number): number
	if entry.SlopeToY == nil then
		return entry.Y
	end
	local rect = entry.Rect
	local px, pz = math.clamp(x, rect[1], rect[3]), math.clamp(z, rect[2], rect[4])
	local low = entry.SlopeLowSide
	local share
	if low == "east" then
		share = (px - rect[1]) / (rect[3] - rect[1])
	elseif low == "west" then
		share = (rect[3] - px) / (rect[3] - rect[1])
	elseif low == "south" then
		share = (pz - rect[2]) / (rect[4] - rect[2])
	else
		share = (rect[4] - pz) / (rect[4] - rect[2])
	end
	return entry.Y + (entry.SlopeToY - entry.Y) * share
end

-- Returns the height the entry gives, the distance outside its footprint, the height at its edge and the side.
local function measure(world: any, entry: any, x: number, z: number): (number?, number, number, string)
	if entry.Shape == "rect" then
		local distance, side = roundedRect(x, z, entry.Rect, entry.CornerRadius or 0)
		local top = rectTop(entry, x, z)
		if distance == 0 then
			return top, 0, top, side
		end
		if entry.Edge == "bank" then
			local height = top - world.BankSlope * distance
			return if height > world.SeaFloorY then height else nil, distance, top, side
		end
		return nil, distance, top, side
	end
	local circle = entry.Circle
	local dx, dz = x - circle[1], z - circle[2]
	local distance = math.sqrt(dx * dx + dz * dz)
	local radius = circle[3]
	local outside = math.max(distance - radius, 0)
	if entry.Shape == "circle" then
		return if distance <= radius then entry.Y else nil, outside, entry.Y, "round"
	elseif entry.Shape == "mound" then
		if distance <= entry.TopRadius then
			return entry.TopY, 0, entry.Y, "round"
		elseif distance <= radius then
			return entry.Y + (entry.TopY - entry.Y) * (radius - distance) / (radius - entry.TopRadius), 0, entry.Y, "round"
		end
		return nil, outside, entry.Y, "round"
	elseif entry.Shape == "cone" then
		if distance <= entry.CraterRadius then
			return entry.CraterY, 0, entry.Y, "round"
		elseif distance <= radius then
			return entry.Y + (entry.PeakY - entry.Y) * (1 - distance / radius), 0, entry.Y, "round"
		end
		return nil, outside, entry.Y, "round"
	end
	error("Ground: unknown shape " .. tostring(entry.Shape), 0)
end

function Ground.entryHeight(world: any, entry: any, x: number, z: number): number?
	if entry.Floating then
		return nil
	end
	return (measure(world, entry, x, z))
end

function Ground.heightAt(world: any, x: number, z: number): number?
	local best: number? = nil
	for _, entry in world.Land do
		if not entry.Floating then
			local height = measure(world, entry, x, z)
			if height and (best == nil or height > best) then
				best = height
			end
		end
	end
	return best
end

function Ground.floatingAt(world: any, x: number, z: number): number?
	for _, entry in world.Land do
		if entry.Floating then
			local circle = entry.Circle
			local dx, dz = x - circle[1], z - circle[2]
			if dx * dx + dz * dz <= circle[3] * circle[3] then
				return entry.Y
			end
		end
	end
	return nil
end

local padCache: { [any]: { { number } } } = setmetatable({} :: any, { __mode = "k" })

local function padsOf(world: any): { { number } }
	local cached = padCache[world]
	if cached then
		return cached
	end
	local list: { { number } } = {}
	for _, pad in world.TerrainPads or {} do
		for _, row in world.Landmarks do
			if row.Id == pad.Landmark then
				local margin = world.PadMarginStuds
				table.insert(list, { row.Position[1], row.Position[2], row.Size[1] / 2 + margin, row.Size[2] / 2 + margin, row.Y })
			end
		end
	end
	padCache[world] = list
	return list
end

-- A pad levels the ground to its Y over its footprint and meets the land around it with a bank.
local function padded(world: any, x: number, z: number, height: number): number
	for _, pad in padsOf(world) do
		local dx = math.max(math.abs(x - pad[1]) - pad[3], 0)
		local dz = math.max(math.abs(z - pad[2]) - pad[4], 0)
		local distance = math.sqrt(dx * dx + dz * dz)
		local y = pad[5]
		if height > y then
			height = math.min(height, y + distance * world.BankSlope)
		else
			height = math.max(height, y - distance * world.BankSlope)
		end
	end
	return height
end

-- The built surface: the ground of heightAt with the pads of World.TerrainPads, plus shore skirts and the sea bed, with the material of each.
function Ground.surfaceAt(world: any, x: number, z: number): (number, string, boolean)
	local height: number = world.SeaFloorY
	local material = world.Sea.BedMaterial
	local land = false
	local skirtEnd = world.WaterY - world.ShoreSkirtDepthStuds
	for _, entry in world.Land do
		if entry.Floating then
			continue
		end
		local given, distance, edgeTop, side = measure(world, entry, x, z)
		if given then
			if given > height or (given == height and not land) then
				height = given
				material = if distance > 0 then entry.BankMaterial or world.Sea.BankMaterial else entry.Material
				if entry.CraterMaterial and given == entry.CraterY then
					material = entry.CraterMaterial
				end
				land = true
			end
		elseif entry.Edge == "shore" and distance > 0 then
			if entry.SeaWallSides and table.find(entry.SeaWallSides, side) then
				continue
			end
			local skirt
			local shelfEnd = world.ShoreSkirtStuds + world.ShoreShelfStuds
			if distance <= world.ShoreSkirtStuds then
				skirt = edgeTop + (math.min(skirtEnd, edgeTop) - edgeTop) * distance / world.ShoreSkirtStuds
			elseif distance <= shelfEnd then
				skirt = math.min(skirtEnd, edgeTop)
			else
				skirt = math.min(skirtEnd, edgeTop) - (distance - shelfEnd) * world.BankSlope
			end
			if skirt > height then
				height = skirt
				material = world.Sea.SkirtMaterial[entry.Material] or world.Sea.BedMaterial
				land = false
			end
		end
	end
	if land then
		height = padded(world, x, z, height)
	else
		for _, basin in world.SeaBasins or {} do
			local r = basin.Rect
			local dx = math.max(r[1] - x, 0, x - r[3])
			local dz = math.max(r[2] - z, 0, z - r[4])
			local bed = basin.Y + math.sqrt(dx * dx + dz * dz) * world.BankSlope
			if bed < height then
				height = bed
				material = world.Sea.BedMaterial
			end
		end
	end
	return height, material, land
end

-- How far a point is outside an entry's footprint (0 inside), and on which side.
function Ground.outside(world: any, entry: any, x: number, z: number): (number, string)
	local _, distance, _, side = measure(world, entry, x, z)
	return distance, side
end

return Ground
