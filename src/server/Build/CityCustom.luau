--!strict
-- The main island lots that are more than a plain shell or a library mesh. Each builder takes BuildCity's lot and helpers.
type Lot = any
type Helpers = { shell: (Lot) -> (), signBoard: (Lot, Vector3, number, number, string) -> Part }

local Custom = {}

local function turned(lot: Lot, x: number, z: number, deg: number): CFrame
	return lot.frame * CFrame.new(x, lot.top, z) * CFrame.Angles(0, -math.rad(deg), 0)
end

-- A slab whose top runs from (za, ya) to (zb, yb) along the lot's z, between x0 and x1.
local function ramp(lot: Lot, name: string, x0: number, x1: number, za: number, ya: number, zb: number, yb: number, thickness: number, color: string): Part
	local a = Vector3.new((x0 + x1) / 2, ya, za)
	local b = Vector3.new((x0 + x1) / 2, yb, zb)
	return lot.m.Kit.part({
		Name = name,
		Size = Vector3.new(math.abs(x1 - x0), thickness, (b - a).Magnitude),
		CFrame = lot.frame * CFrame.lookAt((a + b) / 2, b) * CFrame.new(0, -thickness / 2, 0),
		Color = lot.color(color),
		Parent = lot.model,
	})
end

local function servicePoint(lot: Lot, position: Vector3, facing: Vector3)
	local service: any = nil
	for _, row in lot.m.World.ServicePoints do
		if row.Landmark == lot.id then
			service = row
		end
	end
	assert(service, `CityCustom: {lot.id} has no World.ServicePoints row`)
	lot.tagPoint("ServicePoint", "ServicePoint", position, facing, { Service = service.Service, Id = service.Id })
end

local function habitatOf(World: any, name: string): any
	for _, row in World.Habitats do
		if row.Name == name then
			return row
		end
	end
	error(`CityCustom: no World.Habitats row {name}`, 0)
end

-- A pad at padY that carries a player to its arrival point at arriveY.
local function liftPad(lot: Lot, pad: any, leg: any, padY: number, arriveY: number)
	local Kit = lot.m.Kit
	local base = lot.at(leg.At[1], padY, leg.At[2])
	Kit.column(base, 0.16, pad.DiameterStuds + pad.RingStuds * 2, { Name = "LiftRing", Color = lot.color("BuildingWhite"), CastShadow = false, Parent = lot.model })
	local disc = Kit.column(base, 0.2, pad.DiameterStuds, {
		Name = "LiftPad",
		Color = lot.color(pad.Color),
		Material = Enum.Material.Neon,
		CastShadow = false,
		Tag = "LiftPad",
		Parent = lot.model,
	})
	disc.CanTouch = true
	disc:SetAttribute("To", leg.Id)
	local size = lot.m.City.Shell.ServicePointStuds
	lot.tagPoint("LiftArrival", "LiftArrival", lot.at(leg.Arrive[1], arriveY + size / 2, leg.Arrive[2]), lot.frame.LookVector, { Id = leg.Id })
end

local function minus(rect: { number }, hole: { number }): { { number } }
	return {
		{ rect[1], rect[2], hole[1], rect[4] },
		{ hole[3], rect[2], rect[3], rect[4] },
		{ hole[1], rect[2], hole[3], hole[2] },
		{ hole[1], hole[4], hole[3], rect[4] },
	}
end

-- Skyline Garden Tower: the shell, a roof deck at the habitat's Y, switchback ramps up the east face, a lift pad at the door.
function Custom.skyline(lot: Lot, helpers: Helpers)
	helpers.shell(lot)
	local m, spec = lot.m, lot.spec
	local roof, r = spec.Roof, spec.Ramps
	local deckTop = habitatOf(m.World, spec.Habitat).Y + m.Layout.levels(m.World).WalkTop - m.World.GroundY
	local base = lot.top
	local rise = (deckTop - base) / r.Flights
	local rail, railHeight = r.RailStuds[1], r.RailStuds[2]
	local function railBox(x0: number, z0: number, x1: number, z1: number, y: number)
		lot.box(x0, z0, x1, z1, y, y + railHeight, { Name = "RampRail", Color = lot.color(r.RailColor) })
	end

	local column = r.Columns
	local outerX = r.LaneA[1] + rail / 2
	local gapX = (r.LaneA[2] + r.LaneB[1]) / 2
	local underDeck = deckTop - roof.DeckStuds
	local function post(x: number, z: number)
		m.Kit.column(lot.at(x, base, z), underDeck - base, column.DiameterStuds, { Name = "RampColumn", Color = lot.color(column.Color), Parent = lot.model })
	end
	for _, z in column.Z do
		post(outerX, z)
		post(gapX, z)
	end
	post(outerX, r.Run[1] - r.LandingStuds + rail / 2)
	post(outerX, r.Run[2] + r.LandingStuds - rail / 2)
	for flight = 1, r.Flights do
		local outer = flight % 2 == 1
		local lane = if outer then r.LaneA else r.LaneB
		local y0, y1 = base + (flight - 1) * rise, base + flight * rise
		local za, zb = r.Run[1], r.Run[2]
		if not outer then
			za, zb = r.Run[2], r.Run[1]
		end
		ramp(lot, "Ramp", lane[1], lane[2], za, y0, zb, y1, r.ThicknessStuds, r.Color)
		if outer then
			ramp(lot, "RampRail", r.LaneA[1], r.LaneA[1] + rail, za, y0 + railHeight, zb, y1 + railHeight, railHeight, r.RailColor)
		end
		local inner = if outer then lane[2] - rail else lane[1]
		ramp(lot, "RampRail", inner, inner + rail, za, y0 + railHeight, zb, y1 + railHeight, railHeight, r.RailColor)
		if flight < r.Flights then
			local z0, z1 = r.Run[1] - r.LandingStuds, r.Run[1]
			if outer then
				z0, z1 = r.Run[2], r.Run[2] + r.LandingStuds
			end
			lot.box(r.LaneA[1], z0, r.LaneB[2], z1, y1 - r.ThicknessStuds, y1, { Name = "Landing", Color = lot.color(r.Color) })
			railBox(r.LaneA[1], z0, r.LaneA[1] + rail, z1, y1)
			if outer then
				railBox(r.LaneA[1], z1 - rail, r.LaneB[2], z1, y1)
			else
				railBox(r.LaneA[1], z0, r.LaneB[2], z0 + rail, y1)
			end
		end
	end

	for _, piece in minus(roof.Rect, roof.Opening) do
		if piece[3] - piece[1] > 0.05 and piece[4] - piece[2] > 0.05 then
			lot.box(piece[1], piece[2], piece[3], piece[4], deckTop - roof.DeckStuds, deckTop, { Name = "RoofDeck", Color = lot.color(roof.Color) })
		end
	end
	local hole = roof.Opening
	railBox(hole[1] - rail, hole[2], hole[1], hole[4] + rail, deckTop)
	railBox(hole[3], hole[2], hole[3] + rail, hole[4] + rail, deckTop)
	railBox(hole[1], hole[4], hole[3], hole[4] + rail, deckTop)

	local rect, wall, capStuds = roof.Rect, roof.Parapet, roof.CapStuds
	local edges = {
		{ rect[1], rect[2], rect[3], rect[2] + wall[1] },
		{ rect[1], rect[4] - wall[1], rect[3], rect[4] },
		{ rect[1], rect[2], rect[1] + wall[1], rect[4] },
		{ rect[3] - wall[1], rect[2], rect[3], rect[4] },
	}
	for _, edge in edges do
		lot.box(edge[1], edge[2], edge[3], edge[4], deckTop - roof.DeckStuds, deckTop + wall[2], { Name = "Parapet", Color = lot.color(roof.ParapetColor) })
		local grow = (capStuds[1] - wall[1]) / 2
		lot.box(edge[1] - grow, edge[2] - grow, edge[3] + grow, edge[4] + grow, deckTop + wall[2], deckTop + wall[2] + capStuds[2], { Name = "ParapetCap", Color = lot.color(roof.CapColor), CastShadow = false })
	end
	local seed = 0
	for _, edge in edges do
		local alongX = edge[3] - edge[1] > edge[4] - edge[2]
		local from, to = if alongX then edge[1] else edge[2], if alongX then edge[3] else edge[4]
		local at = from + roof.HedgeEveryStuds / 2
		while at < to do
			seed += 1
			local x = if alongX then at else (edge[1] + edge[3]) / 2
			local z = if alongX then (edge[2] + edge[4]) / 2 else at
			m.Props.bush(m, lot.model, lot.at(x, deckTop + wall[2] - 0.6, z), #lot.id * 13 + seed)
			at += roof.HedgeEveryStuds
		end
	end

	liftPad(lot, spec.LiftPad, spec.LiftPad.Up, base, deckTop)
	liftPad(lot, spec.LiftPad, spec.LiftPad.Down, deckTop, base)
end

-- Bay Tower: the lobby shell with the VIP lift, three glass tiers, the rooftop lounge.
function Custom.bay(lot: Lot, helpers: Helpers)
	helpers.shell(lot)
	local m, spec, Kit = lot.m, lot.spec, lot.m.Kit
	local tiers, lounge = spec.Tiers, spec.Lounge
	local cx, cz = tiers.Center[1], tiers.Center[2]
	local y = (spec.GroundStoryStuds or m.City.Shell.GroundStoryStuds)
	for _, size in tiers.Sizes do
		local w, h, d = size[1], size[2], size[3]
		local hx, hz = w / 2, d / 2
		lot.box(cx - hx, cz - hz, cx + hx, cz + hz, lot.top + y, lot.top + y + h, { Name = "Core", Color = lot.color(tiers.Core) })
		local floors = math.floor(h / tiers.FloorStuds)
		local p, corner = tiers.ProudStuds, tiers.CornerStuds
		for floor = 0, floors - 1 do
			local y0 = lot.top + y + floor * tiers.FloorStuds + (tiers.FloorStuds - tiers.GlassStuds) / 2
			local y1 = y0 + tiers.GlassStuds
			local glass = lot.color(tiers.Glass)
			for _, pane in {
				lot.box(cx - hx + corner, cz - hz - p, cx + hx - corner, cz - hz, y0, y1, { Name = "Window", Color = glass, CastShadow = false }),
				lot.box(cx - hx + corner, cz + hz, cx + hx - corner, cz + hz + p, y0, y1, { Name = "Window", Color = glass, CastShadow = false }),
				lot.box(cx - hx - p, cz - hz + corner, cx - hx, cz + hz - corner, y0, y1, { Name = "Window", Color = glass, CastShadow = false }),
				lot.box(cx + hx, cz - hz + corner, cx + hx + p, cz + hz - corner, y0, y1, { Name = "Window", Color = glass, CastShadow = false }),
			} do
				pane:AddTag("LitWindow")
			end
		end
		local fin = tiers.FinStuds
		lot.box(cx - fin[1] / 2, cz - hz - p - fin[2], cx + fin[1] / 2, cz + hz + p + fin[2], lot.top + y, lot.top + y + h, { Name = "Fin", Color = lot.color(tiers.Ledge) })
		lot.box(cx - hx - p - fin[2], cz - fin[1] / 2, cx + hx + p + fin[2], cz + fin[1] / 2, lot.top + y, lot.top + y + h, { Name = "Fin", Color = lot.color(tiers.Ledge) })
		y += h
		local ledge = tiers.LedgeStuds
		lot.box(cx - hx - ledge[1] / 2, cz - hz - ledge[1] / 2, cx + hx + ledge[1] / 2, cz + hz + ledge[1] / 2, lot.top + y, lot.top + y + ledge[2], { Name = "Ledge", Color = lot.color(tiers.Ledge) })
		y += ledge[2]
	end

	-- The lounge on the last ledge.
	local last = tiers.Sizes[#tiers.Sizes]
	local half = (last[1] + tiers.LedgeStuds[1]) / 2
	local deck = lot.top + y
	local railT, railH = lounge.Rail[1], lounge.Rail[2]
	local inset = lounge.RailInsetStuds
	local edge = half - inset
	for _, side in { -1, 1 } do
		lot.box(cx - edge, cz + side * edge - railT / 2, cx + edge, cz + side * edge + railT / 2, deck, deck + railH, { Name = "GlassRail", Color = lot.color("WindowDay"), Transparency = 0.5, CastShadow = false })
		lot.box(cx + side * edge - railT / 2, cz - edge, cx + side * edge + railT / 2, cz + edge, deck, deck + railH, { Name = "GlassRail", Color = lot.color("WindowDay"), Transparency = 0.5, CastShadow = false })
	end
	local pav, pavRoof, band = lounge.Pavilion, lounge.PavilionRoof, lounge.Band
	lot.box(cx - pav[1] / 2, cz - pav[3] / 2, cx + pav[1] / 2, cz + pav[3] / 2, deck, deck + pav[2], { Name = "Pavilion", Color = lot.color("BuildingWhite") })
	lot.box(cx - pav[1] / 2 - band[2], cz - pav[3] / 2 - band[2], cx + pav[1] / 2 + band[2], cz + pav[3] / 2 + band[2], deck + pav[2] - band[1] * 2, deck + pav[2] - band[1], {
		Name = "PavilionBand",
		Color = lot.color("WindowLit"),
		CastShadow = false,
		Tag = "NeonSign",
	})
	lot.box(cx - pavRoof[1] / 2, cz - pavRoof[3] / 2, cx + pavRoof[1] / 2, cz + pavRoof[3] / 2, deck + pav[2], deck + pav[2] + pavRoof[2], { Name = "PavilionRoof", Color = lot.color(spec.Trim) })
	local mastBase = lot.at(cx, deck + pav[2] + pavRoof[2], cz)
	Kit.column(mastBase, lounge.Mast[1], lounge.Mast[2], { Name = "Mast", Color = lot.color("MetalDark"), Parent = lot.model })
	Kit.ball(mastBase + Vector3.yAxis * lounge.Mast[1], lounge.BeaconStuds, { Name = "Beacon", Color = lot.color("Awning.1"), Material = Enum.Material.Neon, CastShadow = false, Parent = lot.model })
	local pool, rim = lounge.Pool, lounge.PoolRimStuds
	lot.box(cx + pool[1] - pool[3] / 2 - rim, cz + pool[2] - pool[4] / 2 - rim, cx + pool[1] + pool[3] / 2 + rim, cz + pool[2] + pool[4] / 2 + rim, deck, deck + 0.6, { Name = "PoolRim", Color = lot.color("Stone") })
	lot.box(cx + pool[1] - pool[3] / 2, cz + pool[2] - pool[4] / 2, cx + pool[1] + pool[3] / 2, cz + pool[2] + pool[4] / 2, deck, deck + 0.62, { Name = "Pool", Color = lot.color("Water"), CastShadow = false })
	local chair = lounge.LoungerStuds
	for _, spot in lounge.Loungers do
		lot.box(cx + spot[1] - chair[1] / 2, cz + spot[2] - chair[3] / 2, cx + spot[1] + chair[1] / 2, cz + spot[2] + chair[3] / 2, deck, deck + chair[2], { Name = "Lounger", Color = lot.color("BuildingWhite") })
	end
	for index, spot in lounge.Umbrellas do
		m.Props.umbrella(m, lot.model, lot.at(cx + spot[1], deck, cz + spot[2]), lot.color(if index % 2 == 1 then "Awning.2" else "Awning.4"))
	end
	local size = m.City.Shell.ServicePointStuds
	lot.tagPoint("LiftArrival", "LiftArrival", lot.at(cx + lounge.Arrive[1], deck + size / 2, cz + lounge.Arrive[2]), lot.frame.LookVector, { Id = lounge.Id })
end

local function kiosk(lot: Lot, frame: CFrame, color: string, service: boolean)
	local Kit, k = lot.m.Kit, lot.spec.Kiosk
	local function piece(name: string, size: { number }, x: number, y: number, z: number, look: string, decor: boolean?)
		Kit.part({
			Name = name,
			Size = Vector3.new(size[1], size[2], size[3]),
			CFrame = frame * CFrame.new(x, y + size[2] / 2, z),
			Color = lot.color(look),
			Decor = decor,
			Parent = lot.model,
		})
	end
	local b = k.BaseStuds
	piece("KioskBase", b, 0, 0, 0, k.Body)
	piece("KioskCounter", { b[1] + 0.4, 0.3, b[3] + 0.4 }, 0, b[2], 0, color)
	local post = k.PostStuds
	for _, sx in { -1, 1 } do
		for _, sz in { -1, 1 } do
			piece("KioskPost", { post[1], post[2] - b[2], post[1] }, sx * (b[1] / 2 - post[1] / 2), b[2], sz * (b[3] / 2 - post[1] / 2), "MetalDark", true)
		end
	end
	piece("KioskBack", { b[1], post[2] - b[2], k.BackStuds }, 0, b[2], b[3] / 2 - k.BackStuds / 2, k.Body)
	piece("KioskRoof", k.RoofStuds, 0, post[2], 0, k.Body)
	piece("KioskCanopy", k.CanopyStuds, 0, post[2] - k.CanopyStuds[2], -(k.RoofStuds[3] / 2 + k.CanopyStuds[3] / 2), color)
	if service then
		local size = lot.m.City.Shell.ServicePointStuds
		servicePoint(lot, (frame * CFrame.new(0, b[2] + size / 2, -(b[3] / 2 + size / 2))).Position, frame.LookVector)
	end
end

-- Trading Plaza: paving, the fountain, four kiosks, the stage with its emblem. The middle stays open for Guardian Rampage.
function Custom.plaza(lot: Lot, helpers: Helpers)
	local m, spec = lot.m, lot.spec
	local grid = spec.PavingGrid
	local hx, hz = grid.Half[1], grid.Half[2]
	local y0, y1 = lot.top + grid.LiftStuds[1], lot.top + grid.LiftStuds[2]
	local x = -hx + grid.EveryStuds
	while x < hx do
		lot.box(x - grid.LineStuds / 2, -hz, x + grid.LineStuds / 2, hz, y0, y1, { Name = "PavingLine", Color = lot.color(grid.Color), Decor = true, CastShadow = false })
		x += grid.EveryStuds
	end
	local z = -hz + grid.EveryStuds
	while z < hz do
		lot.box(-hx, z - grid.LineStuds / 2, hx, z + grid.LineStuds / 2, y0, y1, { Name = "PavingLine", Color = lot.color(grid.Color), Decor = true, CastShadow = false })
		z += grid.EveryStuds
	end
	for index, row in spec.Kiosks do
		kiosk(lot, turned(lot, row[1], row[2], row[3]), row[4], index == spec.ServiceKiosk)
	end
	local sign = spec.StageSign
	helpers.signBoard(lot, lot.at(sign.At[1], lot.top + sign.At[2], sign.At[3]), sign.SizeStuds[1], sign.SizeStuds[2], lot.row.Name)
	for _, spot in spec.Lanterns do
		m.Props.lantern(m, lot.model, lot.at(spot[1], lot.top, spot[2]))
	end
end

-- Foothill Woods: oaks on a jittered grid, a clearing with picnic tables, a gravel footpath from West Avenue.
function Custom.woods(lot: Lot, _helpers: Helpers)
	local m, spec = lot.m, lot.spec
	local grid, clearing, path = spec.Grid, spec.Clearing, spec.Path
	local ground = (lot.row.Y or 0) + m.World.GroundY
	local random = Random.new(grid.Seed)
	local points = path.Points
	local function nearPath(x: number, z: number): boolean
		for index = 1, #points - 1 do
			local a, b = points[index], points[index + 1]
			local dx, dz = b[1] - a[1], b[2] - a[2]
			local t = math.clamp(((x - a[1]) * dx + (z - a[2]) * dz) / (dx * dx + dz * dz), 0, 1)
			local px, pz = a[1] + dx * t, a[2] + dz * t
			if (x - px) ^ 2 + (z - pz) ^ 2 < path.ClearStuds ^ 2 then
				return true
			end
		end
		return false
	end
	local count = 0
	local edge = grid.EdgeStuds
	local z = -lot.hd + edge
	while z <= lot.hd - edge do
		local x = -lot.hw + edge
		while x <= lot.hw - edge do
			local tx = math.clamp(x + random:NextNumber(-grid.JitterStuds, grid.JitterStuds), -lot.hw + edge, lot.hw - edge)
			local tz = math.clamp(z + random:NextNumber(-grid.JitterStuds, grid.JitterStuds), -lot.hd + edge, lot.hd - edge)
			local inClearing = (tx - clearing.Center[1]) ^ 2 + (tz - clearing.Center[2]) ^ 2 < clearing.RadiusStuds ^ 2
			if not inClearing and not nearPath(tx, tz) then
				count += 1
				m.Props.tree(m, lot.model, lot.at(tx, ground - path.SinkStuds, tz), grid.Seed + count * 7)
			end
			x += grid.SpacingStuds
		end
		z += grid.SpacingStuds
	end
	for index = 1, #points - 1 do
		local a = lot.at(points[index][1], ground + path.LiftStuds - path.SinkStuds / 2, points[index][2])
		local b = lot.at(points[index + 1][1], ground + path.LiftStuds - path.SinkStuds / 2, points[index + 1][2])
		local length = (b - a).Magnitude + path.WidthStuds
		lot.m.Kit.part({
			Name = "Footpath",
			Size = Vector3.new(path.WidthStuds, path.SinkStuds, length),
			CFrame = CFrame.lookAt((a + b) / 2, b),
			Color = lot.color(path.Color),
			Material = Enum.Material.Pebble,
			CastShadow = false,
			Parent = lot.model,
		})
	end
	for _, row in spec.PicnicTables do
		m.Props.picnicTable(m, lot.model, lot.frame * CFrame.new(row[1], ground, row[2]) * CFrame.Angles(0, -math.rad(row[3]), 0))
	end
	lot.model:SetAttribute("Trees", count)
end

return Custom
