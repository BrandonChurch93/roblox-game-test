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
		-- Each face splits into panes of about PaneStuds with PaneGapStuds of core between them, so a lit night picks windows, not whole floors.
		local gap = tiers.PaneGapStuds
		local function span(a: number, b: number): { { number } }
			local count = math.max(1, math.floor((b - a) / tiers.PaneStuds + 0.5))
			local each = (b - a) / count
			local list = {}
			for i = 0, count - 1 do
				table.insert(list, { a + i * each + gap / 2, a + (i + 1) * each - gap / 2 })
			end
			return list
		end
		for floor = 0, floors - 1 do
			local y0 = lot.top + y + floor * tiers.FloorStuds + (tiers.FloorStuds - tiers.GlassStuds) / 2
			local y1 = y0 + tiers.GlassStuds
			local glass = lot.color(tiers.Glass)
			local panes = {}
			for _, s in span(cx - hx + corner, cx + hx - corner) do
				table.insert(panes, lot.box(s[1], cz - hz - p, s[2], cz - hz, y0, y1, { Name = "Window", Color = glass, CastShadow = false }))
				table.insert(panes, lot.box(s[1], cz + hz, s[2], cz + hz + p, y0, y1, { Name = "Window", Color = glass, CastShadow = false }))
			end
			for _, s in span(cz - hz + corner, cz + hz - corner) do
				table.insert(panes, lot.box(cx - hx - p, s[1], cx - hx, s[2], y0, y1, { Name = "Window", Color = glass, CastShadow = false }))
				table.insert(panes, lot.box(cx + hx, s[1], cx + hx + p, s[2], y0, y1, { Name = "Window", Color = glass, CastShadow = false }))
			end
			for _, pane in panes do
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
	-- The pavilion is the lift's top: doors on its front face, the way back down to the lobby.
	local lift = lounge.Lift
	local door, head = lift.DoorStuds, lift.HeadStuds
	local face = cz - pav[3] / 2
	for _, side in { -1, 1 } do
		local x = cx + side * (door[1] / 2 + 0.1)
		lot.box(x - door[1] / 2, face - door[3], x + door[1] / 2, face, deck, deck + door[2], { Name = "LiftDoor", Color = lot.color("MetalDark") })
	end
	lot.box(cx - head[1] / 2, face - head[3], cx + head[1] / 2, face, deck + door[2], deck + door[2] + head[2], { Name = "LiftHead", Color = lot.color(spec.Trim) })
	local size = m.City.Shell.ServicePointStuds
	lot.tagPoint("LiftCall", "LiftCall", lot.at(cx, deck + size / 2, face - lift.CallStuds), lot.frame.LookVector, { Id = lift.Id })
	lot.tagPoint("LiftArrival", "LiftArrival", lot.at(cx + lounge.Arrive[1], deck + size / 2, cz + lounge.Arrive[2]), lot.frame.LookVector, { Id = lounge.Id })
	lot.tagPoint("LiftArrival", "LiftArrival", lot.at(spec.LobbyArrive[1], lot.top + size / 2, spec.LobbyArrive[2]), lot.frame.LookVector, { Id = spec.LobbyId })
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
	piece("KioskRoof", k.RoofStuds, 0, post[2], 0, if k.RoofTakesColor then color else k.Body)
	local canopyZ = -(k.RoofStuds[3] / 2 + k.CanopyStuds[3] / 2)
	piece("KioskCanopy", k.CanopyStuds, 0, post[2] - k.CanopyStuds[2], canopyZ, color)
	-- Plain colored slabs read as blank boxes from the deck (G7.4 round 4): stripes, goods on the counter and a lamp make a stand.
	if k.StripeStuds then
		local width = k.RoofStuds[1]
		local count = math.floor(width / k.StripeStuds)
		for index = 1, count, 2 do
			local sx = -width / 2 + (index - 0.5) * width / count
			piece("KioskStripe", { width / count, 0.06, k.RoofStuds[3] + 0.02 }, sx, post[2] + k.RoofStuds[2], 0, "BuildingWhite", true)
			piece("KioskStripe", { width / count, 0.06, k.CanopyStuds[3] + 0.02 }, sx, post[2], canopyZ, "BuildingWhite", true)
		end
	end
	if k.Goods then
		local g = k.Goods
		for index = 1, g.Count do
			local gx = -b[1] / 2 + (index - 0.5) * b[1] / g.Count
			Kit.ball((frame * CFrame.new(gx, b[2] + 0.3 + g.Studs / 2, -b[3] / 2 + g.Studs)).Position, g.Studs, {
				Name = "Goods",
				Color = lot.color(g.Colors[index % #g.Colors + 1]),
				Decor = true,
				CastShadow = false,
				Parent = lot.model,
			})
		end
	end
	if k.Lamp then
		local lamp = k.Lamp
		local holder = Instance.new("Model")
		holder.Name = "KioskLamp"
		local bulb = Kit.ball((frame * CFrame.new(0, post[2] - lamp.DropStuds - lamp.BulbStuds / 2, -b[3] / 2 + lamp.BulbStuds)).Position, lamp.BulbStuds, { Name = "Bulb", Color = lot.color(lamp.Color), Decor = true, CastShadow = false, Parent = holder })
		local light = Instance.new("PointLight")
		light.Name = "Light"
		light.Enabled = false
		light.Shadows = false
		light:SetAttribute("Range", lamp.Range)
		light:SetAttribute("Brightness", lamp.Brightness)
		light.Parent = bulb
		holder.PrimaryPart = bulb
		holder:AddTag("Lamp")
		holder.Parent = lot.model
	end
	if service then
		local size = lot.m.City.Shell.ServicePointStuds
		servicePoint(lot, (frame * CFrame.new(0, b[2] + size / 2, -(b[3] / 2 + size / 2))).Position, frame.LookVector)
	end
end

-- Trading Plaza: paving, the fountain, four kiosks, the stage with its emblem. The middle stays open for Guardian Rampage.
-- Joint lines over a pad: Rect (x0, z0, x1, z1) or Half (centered). Every AccentEvery'th line takes Accent, so a wide pad reads as laid paving, not one flat floor.
local function pavingGrid(lot: Lot, grid: any)
	local rect = grid.Rect or { -grid.Half[1], -grid.Half[2], grid.Half[1], grid.Half[2] }
	local y0, y1 = lot.top + grid.LiftStuds[1], lot.top + grid.LiftStuds[2]
	local function tone(index: number): string
		return lot.color(if grid.Accent and index % grid.AccentEvery == 0 then grid.Accent else grid.Color)
	end
	local index = 1
	local x = rect[1] + grid.EveryStuds
	while x < rect[3] do
		lot.box(x - grid.LineStuds / 2, rect[2], x + grid.LineStuds / 2, rect[4], y0, y1, { Name = "PavingLine", Color = tone(index), Decor = true, CastShadow = false })
		x += grid.EveryStuds
		index += 1
	end
	index = 1
	local z = rect[2] + grid.EveryStuds
	while z < rect[4] do
		-- Cross lines sit a hair higher, so they never fight the long lines where the two meet.
		lot.box(rect[1], z - grid.LineStuds / 2, rect[3], z + grid.LineStuds / 2, y0 + grid.StepStuds, y1 + grid.StepStuds, { Name = "PavingLine", Color = tone(index), Decor = true, CastShadow = false })
		z += grid.EveryStuds
		index += 1
	end
end

function Custom.plaza(lot: Lot, helpers: Helpers)
	local m, spec = lot.m, lot.spec
	pavingGrid(lot, spec.PavingGrid)
	for index, row in spec.Kiosks do
		kiosk(lot, turned(lot, row[1], row[2], row[3]), row[4], index == spec.ServiceKiosk)
	end
	local sign = spec.StageSign
	helpers.signBoard(lot, lot.at(sign.At[1], lot.top + sign.At[2], sign.At[3]), sign.SizeStuds[1], sign.SizeStuds[2], lot.row.Name)
	for _, spot in spec.Lanterns do
		m.Props.lantern(m, lot.model, lot.at(spot[1], lot.top, spot[2]))
	end
	for _, row in spec.PicnicTables or {} do
		m.Props.picnicTable(m, lot.model, turned(lot, row[1], row[2], row[3]))
		m.Props.umbrella(m, lot.model, lot.at(row[1], lot.top, row[2]), lot.color(row[4]))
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

local UP = Vector3.yAxis

-- The height of the terrain under a lot point, for lots that follow the sand.
local function sand(lot: Lot, x: number, z: number): number
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { workspace.Terrain }
	params.IgnoreWater = true
	local point = lot.at(x, 0, z)
	local hit = workspace:Raycast(Vector3.new(point.X, 400, point.Z), Vector3.new(0, -800, 0), params)
	assert(hit, `CityCustom: no ground under {lot.id} at {x}, {z}`)
	return hit.Position.Y
end

local function onSand(lot: Lot, x: number, z: number, lift: number): Vector3
	return lot.at(x, sand(lot, x, z) + lift, z)
end

-- A flat piece laid on the sand from a to b (lot x, z), tilted with the slope under its ends.
local function laid(lot: Lot, name: string, ax: number, az: number, bx: number, bz: number, width: number, height: number, color: string)
	lot.m.Kit.beam(onSand(lot, ax, az, height / 2), onSand(lot, bx, bz, height / 2), width, height, {
		Name = name,
		Color = lot.color(color),
		CastShadow = false,
		Parent = lot.model,
	})
end

local function rowById(World: any, id: string): any
	for _, row in World.Landmarks do
		if row.Id == id then
			return row
		end
	end
	error(`CityCustom: no landmark {id}`, 0)
end

-- Scoops and the Surf Shack: a stand with a serving window toward the sea, a striped awning, a sign each side of the roof.
function Custom.stand(lot: Lot, helpers: Helpers)
	local m, spec, Kit = lot.m, lot.spec, lot.m.Kit
	local s = spec.Stand
	local x0, z0, x1, z1 = s.Body[1], s.Body[2], s.Body[3], s.Body[4]
	local top, h = lot.top, s.HeightStuds
	local wallT = m.City.Shell.WallStuds
	local wallColor, trim = lot.color(s.Wall), lot.color(s.Trim)
	local material = if s.Material then (Enum.Material :: any)[s.Material] else nil
	local function wall(ax0: number, az0: number, ax1: number, az1: number, y0: number, y1: number)
		local props: { [string]: any } = { Name = "Wall", Color = wallColor }
		if material then
			props.Material = material
		end
		lot.box(ax0, az0, ax1, az1, top + y0, top + y1, props)
	end
	local w = s.Window
	wall(x0, z0, w[1], z0 + wallT, 0, h)
	wall(w[2], z0, x1, z0 + wallT, 0, h)
	wall(w[1], z0, w[2], z0 + wallT, 0, w[3])
	wall(w[1], z0, w[2], z0 + wallT, w[4], h)
	wall(x0, z1 - wallT, x1, z1, 0, h)
	wall(x0, z0 + wallT, x0 + wallT, z1 - wallT, 0, h)
	wall(x1 - wallT, z0 + wallT, x1, z1 - wallT, 0, h)
	local counter = s.Counter
	lot.box(w[1] - 0.4, z0 - counter.ReachStuds, w[2] + 0.4, z0 + wallT, top + w[3] - counter.ThicknessStuds, top + w[3], { Name = "Counter", Color = trim })
	for _, edge in { w[1], w[2] } do
		lot.box(edge - 0.3, z0 - 0.15, edge + 0.3, z0 + wallT, top + w[3], top + w[4], { Name = "Frame", Color = trim, Decor = true, CastShadow = false })
	end
	local roof = s.Roof
	local o = roof.OverhangStuds
	lot.box(x0 - o, z0 - o, x1 + o, z1 + o, top + h, top + h + roof.ThicknessStuds, { Name = "Roof", Color = trim })
	lot.box(x0 - 0.15, z0 - 0.15, x1 + 0.15, z1 + 0.15, top, top + m.City.Shell.BaseStuds, { Name = "Base", Color = trim, Decor = true, CastShadow = false })
	lot.box(x0 + wallT, z0 + wallT, x1 - wallT, z1 - wallT, top, top + 0.1, { Name = "Floor", Color = lot.color("Sidewalk"), CastShadow = false })

	local a = s.Awning
	local from, to = w[1] - 1, w[2] + 1
	local count = math.max(1, math.floor((to - from) / a.StripeStuds))
	local each = (to - from) / count
	local slope = math.atan2(a.High - a.Low, a.Reach)
	local length = math.sqrt(a.Reach ^ 2 + (a.High - a.Low) ^ 2)
	for stripe = 1, count do
		Kit.part({
			Name = "Awning",
			Size = Vector3.new(each, a.ThicknessStuds, length),
			CFrame = lot.frame * CFrame.new(from + (stripe - 0.5) * each, top + (a.High + a.Low) / 2, z0 - a.Reach / 2) * CFrame.Angles(-slope, 0, 0),
			Color = if stripe % 2 == 1 then trim else lot.color("BuildingWhite"),
			Parent = lot.model,
		})
	end

	local sign = s.SignStuds
	local signY = top + h + roof.ThicknessStuds + sign[2] / 2
	local depth = m.City.Shell.Sign.DepthStuds
	local front = helpers.signBoard(lot, lot.at(0, signY, z0 - o + depth), sign[1], sign[2], lot.row.Name)
	local backAt = lot.at(0, signY, z1 + o - depth)
	local back = helpers.signBoard(lot, backAt, sign[1], sign[2], lot.row.Name)
	back.CFrame = CFrame.lookAt(backAt, backAt - lot.frame.LookVector)
	-- Each board stands clear above the roof, so its back is seen across it: a blank back read as a missing sign (G7.4 round 3).
	for _, board in { front, back } do
		m.Props.signFace(m, board, Enum.NormalId.Back, lot.row.Name, m.Palette.SignText)
	end

	local bulb = lot.box(-0.5, (z0 + z1) / 2 - 0.5, 0.5, (z0 + z1) / 2 + 0.5, top + h - 1.5, top + h - 0.5, { Name = "Lamp", Transparency = 1, Decor = true, CastShadow = false })
	local light = Instance.new("PointLight")
	light.Range = s.Light.Range
	light.Brightness = s.Light.Brightness
	light.Color = Kit.color(lot.color("WindowLit"))
	light.Shadows = false
	light.Parent = bulb

	if spec.Furniture then
		lot.shapes(spec.Furniture, top + 0.1)
	end
	for _, row in spec.Umbrellas or {} do
		m.Props.umbrella(m, lot.model, lot.at(row[1], top, row[2]), lot.color(row[3]))
	end
	local size = m.City.Shell.DoorPointStuds
	lot.tagPoint("DoorPoint", "DoorPoint", lot.at(0, top + size / 2, z0 - counter.ReachStuds - size * 2), lot.frame.LookVector, { Zone = lot.row.Zone })
end

-- The promenade: a plank deck from the sidewalk to the sand with a sea rail, lanterns, benches and palms; the beach below it; the walkway to the Tide Pools.
function Custom.promenade(lot: Lot, _helpers: Helpers)
	local m, spec, Kit = lot.m, lot.spec, lot.m.Kit
	local deck, rail, fascia = spec.Deck, spec.Rail, spec.Fascia
	local top, hw, hd = lot.top, lot.hw, lot.hd
	local function gapCuts(): { { number } }
		local cuts = {}
		for _, gap in deck.Gaps do
			table.insert(cuts, { gap[1], gap[2] })
		end
		return cuts
	end
	for _, piece in m.Layout.subtract(-hw, hw, gapCuts()) do
		lot.box(piece[1], -hd, piece[2], hd, top - deck.ThicknessStuds, top, { Name = "Deck", Color = lot.color(deck.Color), Material = (Enum.Material :: any)[deck.Material] })
		lot.box(piece[1], hd, piece[2], hd + fascia.ThicknessStuds, top - fascia.DropStuds, top, { Name = "Fascia", Color = lot.color(fascia.Color) })
	end

	local function inGap(x: number, pad: number): boolean
		for _, gap in deck.Gaps do
			if x > gap[1] - pad and x < gap[2] + pad then
				return true
			end
		end
		return false
	end
	local function inOpening(x: number, pad: number): boolean
		for _, center in rail.Openings do
			if math.abs(x - center) < rail.OpeningStuds / 2 + pad then
				return true
			end
		end
		return false
	end

	local cuts = gapCuts()
	for _, center in rail.Openings do
		table.insert(cuts, { center - rail.OpeningStuds / 2, center + rail.OpeningStuds / 2 })
	end
	local post, bar = rail.PostStuds, rail.BarStuds
	local railColor = lot.color(rail.Color)
	for _, run in m.Layout.subtract(-hw, hw, cuts) do
		local length = run[2] - run[1]
		local posts = math.max(1, math.round(length / rail.PostEveryStuds))
		for index = 0, posts do
			local x = math.clamp(run[1] + length * index / posts, run[1] + post[1] / 2, run[2] - post[1] / 2)
			lot.box(x - post[1] / 2, rail.Z - post[1] / 2, x + post[1] / 2, rail.Z + post[1] / 2, top, top + post[2], { Name = "RailPost", Color = railColor })
		end
		for _, y in rail.HeightsStuds do
			lot.box(run[1], rail.Z - bar[2] / 2, run[2], rail.Z + bar[2] / 2, top + y - bar[1] / 2, top + y + bar[1] / 2, { Name = "Rail", Color = railColor })
		end
	end

	local clear = spec.ClearStuds
	local x = -hw + spec.LanternEveryStuds / 2
	local lastLantern: number? = nil
	-- String lights from lantern to lantern: the deck read dim and flat at night between the pools (G7.4 round 4).
	local festoon = spec.Festoon
	local hangY = top + m.World.ParkProps.Lantern.HeightStuds - (festoon and festoon.DropStuds or 0)
	while x < hw do
		if not inGap(x, clear) and not inOpening(x, clear) then
			m.Props.lantern(m, lot.model, lot.at(x, top, spec.LanternZ))
			if festoon and lastLantern and x - lastLantern <= spec.LanternEveryStuds then
				m.Props.festoon(m, lot.model, lot.at(lastLantern, hangY, spec.LanternZ), lot.at(x, hangY, spec.LanternZ), festoon)
			end
			lastLantern = x
		end
		x += spec.LanternEveryStuds
	end
	x = -hw + spec.BenchEveryStuds
	while x < hw do
		if not inGap(x, clear * 2) and not inOpening(x, clear * 2) then
			m.Props.bench(m, lot.model, lot.frame * CFrame.new(x, top, spec.BenchZ) * CFrame.Angles(0, math.pi, 0))
			m.Props.bin(m, lot.model, lot.at(x + spec.BinOffsetStuds, top, spec.BenchZ))
		end
		x += spec.BenchEveryStuds
	end
	-- Flower beds down the deck's middle: the walk read as a long empty runway of planks (W12, loop pass 2).
	local beds = spec.DeckBeds
	if beds then
		x = -hw + beds.OffsetStuds
		while x < hw do
			local keep = false
			for _, range in spec.Keep do
				if x > range[1] - beds.ClearStuds and x < range[2] + beds.ClearStuds then
					keep = true
				end
			end
			if not keep and not inGap(x, beds.ClearStuds) and not inOpening(x, beds.ClearStuds) then
				m.Props.flowerBed(m, lot.model, lot.at(x, top, beds.Z), beds.Seed + math.floor(x))
			end
			x += beds.EveryStuds
		end
	end
	-- One stand on a long deck read as an empty promenade (G7.4 round 3).
	for _, row in spec.Kiosks or {} do
		kiosk(lot, turned(lot, row[1], row[2], row[3]), row[4], false)
	end
	local palm = spec.Palm
	local function kept(px: number): boolean
		for _, range in spec.Keep do
			if px > range[1] and px < range[2] then
				return true
			end
		end
		return false
	end
	local palms = 0
	x = -hw + palm.EveryStuds / 2
	while x < hw do
		if not kept(x) and not inGap(x, clear) then
			palms += 1
			local base = lot.at(x, top, palm.Z)
			Kit.column(base, palm.Planter[2], palm.Planter[1], { Name = "PalmPlanter", Color = lot.color("Sandstone"), Parent = lot.model })
			m.Props.palm(m, lot.kit, `Palm{palms}`, base + UP * palm.Planter[2], palm.Seed + palms, lot.model)
		end
		x += palm.EveryStuds
	end

	-- The land's grass ends under the deck's sea edge; smooth terrain blends it into the sand past the rail unless the seam moves under the deck.
	local under = spec.SandUnder
	local c0 = lot.at(-hw, -under.DepthStuds, under.FromZ)
	local c1 = lot.at(hw, under.DepthStuds, hd + under.PastStuds)
	workspace.Terrain:ReplaceMaterial(Region3.new(c0:Min(c1), c0:Max(c1)):ExpandToGrid(4), 4, Enum.Material.Grass, Enum.Material.Sand)

	-- The walkway lands on the Tide Pools shelf, whose top the habitat config sets.
	local walk = spec.Walkway
	local habitat: any = nil
	for _, row in m.World.Habitats do
		if row.District == lot.row.Zone then
			habitat = row
		end
	end
	assert(habitat, `CityCustom: no habitat in {lot.row.Zone}`)
	local level = m.Layout.levels(m.World)
	local shelfTop = habitat.Y + level.WalkTop - m.World.GroundY + m.World.HabitatBuild[habitat.District].Shelf.LiftStuds
	local a = lot.at(walk.X, top, walk.FromZ)
	local b = lot.at(walk.X, shelfTop, walk.ToZ)
	Kit.part({
		Name = "Walkway",
		Size = Vector3.new(walk.WidthStuds, walk.ThicknessStuds, (b - a).Magnitude),
		CFrame = CFrame.lookAt((a + b) / 2, b) * CFrame.new(0, -walk.ThicknessStuds / 2, 0),
		Color = lot.color(walk.Color),
		Material = Enum.Material.WoodPlanks,
		Parent = lot.model,
	})
	local z = walk.FromZ + walk.PostEveryStuds
	while z < walk.ToZ do
		local share = (z - walk.FromZ) / (walk.ToZ - walk.FromZ)
		local y = top + (shelfTop - top) * share - walk.ThicknessStuds
		for _, side in { -1, 1 } do
			local px = walk.X + side * (walk.WidthStuds / 2 - walk.PostStuds)
			Kit.rod(lot.at(px, sand(lot, px, z) - 0.6, z), lot.at(px, y, z), walk.PostStuds, { Name = "WalkwayPost", Color = lot.color("PalmTrunk"), Decor = true, CastShadow = false, Parent = lot.model })
		end
		z += walk.PostEveryStuds
	end

	-- Umbrellas and towels on the sand, on spots a seeded draw keeps clear of the pier, the court and the towers.
	local beach = spec.Beach
	local random = Random.new(beach.Seed)
	local spots: { Vector2 } = {}
	local tries = 0
	while #spots < beach.Count and tries < beach.Count * 80 do
		tries += 1
		local spot = Vector2.new(random:NextNumber(beach.Rect[1], beach.Rect[3]), random:NextNumber(beach.Rect[2], beach.Rect[4]))
		local open = true
		for _, rect in beach.Avoid do
			if spot.X > rect[1] and spot.X < rect[3] and spot.Y > rect[2] and spot.Y < rect[4] then
				open = false
			end
		end
		for _, other in spots do
			if (other - spot).Magnitude < beach.GapStuds then
				open = false
			end
		end
		if open then
			table.insert(spots, spot)
		end
	end
	local tones = beach.TowelColors
	local towel = beach.Towel
	for index, spot in spots do
		local sx, sz = spot.X, spot.Y
		m.Props.umbrella(m, lot.model, onSand(lot, sx, sz, -0.4), lot.color(tones[index % #tones + 1]))
		local turn = random:NextNumber(-0.35, 0.35)
		local along = Vector2.new(math.sin(turn), math.cos(turn)) * towel[3] / 2
		laid(lot, "Towel", sx + 2.6 - along.X, sz + 1 - along.Y, sx + 2.6 + along.X, sz + 1 + along.Y, towel[1], towel[2], tones[(index + 2) % #tones + 1])
		if index % 2 == 0 then
			laid(lot, "Towel", sx - 2.6 - along.X, sz + 1.4 - along.Y, sx - 2.6 + along.X, sz + 1.4 + along.Y, towel[1], towel[2], tones[(index + 4) % #tones + 1])
		end
		if index % 3 == 0 then
			local lounger = beach.Lounger
			laid(lot, "Lounger", sx - 4.4, sz - 3, sx - 4.4, sz - 3 + lounger[3], lounger[1], lounger[2], "BuildingWhite")
		end
		if index % 5 == 1 then
			local y = sand(lot, sx + 4, sz - 5)
			for _, tier in beach.Castle do
				Kit.column(lot.at(sx + 4, y, sz - 5), tier[2], tier[1], { Name = "Sandcastle", Color = lot.color("PathEdge"), Parent = lot.model })
				y += tier[2]
			end
			Kit.part({ Name = "CastleFlag", Size = Vector3.new(0.1, 0.6, 0.9), CFrame = CFrame.new(lot.at(sx + 4, y + 0.6, sz - 4.6)), Color = lot.color("Awning.1"), Decor = true, CastShadow = false, Parent = lot.model })
		end
		if index % 4 == 2 then
			Kit.ball(onSand(lot, sx - 3, sz - 4, beach.BallStuds / 2 - 0.1), beach.BallStuds, { Name = "BeachBall", Color = lot.color(if index % 8 == 2 then "Awning.4" else "Blossom.2"), Parent = lot.model })
		end
		-- A tiki torch by some umbrellas; the flame is a NeonSign, lit at night.
		local torch = beach.Torch
		if torch and index % torch.Every == 0 then
			local tx, tz = sx + torch.Offset[1], sz + torch.Offset[2]
			local foot = onSand(lot, tx, tz, -torch.SinkStuds)
			Kit.column(foot, torch.PoleStuds[2], torch.PoleStuds[1], { Name = "TorchPole", Color = lot.color(torch.Pole), Parent = lot.model })
			local cup = foot + Vector3.yAxis * torch.PoleStuds[2]
			Kit.column(cup, torch.CupStuds[2], torch.CupStuds[1], { Name = "TorchCup", Color = lot.color(torch.Cup), Decor = true, Parent = lot.model })
			Kit.ball(cup + Vector3.yAxis * (torch.CupStuds[2] + torch.FlameStuds * 0.3), torch.FlameStuds, { Name = "TorchFlame", Color = lot.color(torch.Flame), Tag = "NeonSign", Decor = true, CastShadow = false, Parent = lot.model })
		end
	end
	lot.model:SetAttribute("BeachSpots", #spots)
end

-- Beach parking: a paved lot off Ocean Drive with a row of bays facing the sand.
function Custom.parking(lot: Lot, helpers: Helpers)
	local m, spec, Kit = lot.m, lot.spec, lot.m.Kit
	local top, hw, hd = lot.top, lot.hw, lot.hd
	-- One row of bays (Bays) or several (Rows, sharing Paint); a row opens toward -z unless Open is 1.
	local paintSpec = spec.Paint or spec.Bays
	local line = paintSpec.LineStuds
	local paint = lot.color(paintSpec.Color)
	local stop = paintSpec.Stop
	local bayIndex = 0
	for _, bays in spec.Rows or { spec.Bays } do
		local z0, z1 = bays.Z[1], bays.Z[2]
		local opensBack = bays.Open == 1
		for index = 0, bays.Count do
			local x = bays.FromX + index * bays.WidthStuds
			lot.box(x - line[1] / 2, z0, x + line[1] / 2, z1, top, top + line[2], { Name = "BayLine", Color = paint, Decor = true, CastShadow = false })
		end
		local closed = if opensBack then z0 else z1 - line[1]
		lot.box(bays.FromX, closed, bays.FromX + bays.Count * bays.WidthStuds, closed + line[1], top, top + line[2], { Name = "BayLine", Color = paint, Decor = true, CastShadow = false })
		for index = 1, bays.Count do
			bayIndex += 1
			local x = bays.FromX + (index - 0.5) * bays.WidthStuds
			lot.box(x - stop[1] / 2, bays.StopZ - stop[3] / 2, x + stop[1] / 2, bays.StopZ + stop[3] / 2, top, top + stop[2], { Name = "WheelStop", Color = lot.color("Concrete") })
			local nose = if opensBack then lot.frame.LookVector else -lot.frame.LookVector
			lot.tagPoint("ParkingBay", "ParkingBay", lot.at(x, top + 1, (z0 + z1) / 2), nose, { Zone = lot.row.Zone, Index = bayIndex })
		end
	end

	local edge = spec.Edge
	local seed = 0
	local function run(ax0: number, az0: number, ax1: number, az1: number)
		lot.box(ax0, az0, ax1, az1, top, top + edge.HeightStuds, { Name = "Planter", Color = lot.color(edge.Color) })
		local alongX = ax1 - ax0 > az1 - az0
		local from, to = if alongX then ax0 else az0, if alongX then ax1 else az1
		local at = from + edge.BushEveryStuds / 2
		while at < to do
			seed += 1
			local bx = if alongX then at else (ax0 + ax1) / 2
			local bz = if alongX then (az0 + az1) / 2 else at
			m.Props.bush(m, lot.model, lot.at(bx, top + edge.HeightStuds - 0.6, bz), #lot.id * 11 + seed)
			at += edge.BushEveryStuds
		end
	end
	local t = edge.ThicknessStuds
	local backCuts = {}
	for _, gap in edge.BackGaps or {} do
		table.insert(backCuts, { gap[1] - gap[2] / 2, gap[1] + gap[2] / 2 })
	end
	for _, piece in m.Layout.subtract(-hw, hw, backCuts) do
		run(piece[1], hd - t, piece[2], hd)
	end
	run(-hw, edge.SideFromZ, -hw + t, hd - t)
	run(hw - t, edge.SideFromZ, hw, hd - t)
	run(edge.FrontX[1], -hd, edge.FrontX[2], -hd + t)

	local post = spec.SignPost
	local foot = lot.at(post.At[1], top, post.At[2])
	Kit.column(foot, post.PostStuds[2], post.PostStuds[1], { Name = "SignPost", Color = lot.color("MetalDark"), Parent = lot.model })
	helpers.signBoard(lot, foot + UP * (post.PostStuds[2] + post.SizeStuds[2] / 2), post.SizeStuds[1], post.SizeStuds[2], lot.row.Name)
	for _, spot in spec.Lanterns do
		m.Props.lantern(m, lot.model, lot.at(spot[1], top, spot[2]))
	end
end

-- The Raccoon Hideout on the sand under the pier: crates, the stash cage, a hanging lantern, a rug, a tire bed and the trinkets.
function Custom.hideout(lot: Lot, helpers: Helpers)
	local m, spec, Kit = lot.m, lot.spec, lot.m.Kit
	-- Everything stands on the levelled sand of the pad, which dressing places the trinkets on too.
	lot.top = lot.row.Y + m.World.GroundY
	local base = lot.top
	local metal = lot.color("MetalDark")

	for index, crate in spec.Crates do
		local edge = crate[3]
		for layer = 0, crate[4] - 1 do
			local frame = lot.frame * CFrame.new(crate[1], base + edge * layer + edge / 2, crate[2]) * CFrame.Angles(0, math.rad(crate[5] + layer * 17), 0)
			Kit.part({
				Name = "Crate",
				Size = Vector3.new(edge, edge, edge),
				CFrame = frame,
				Color = lot.color(spec.CrateColors[(index + layer) % #spec.CrateColors + 1]),
				Material = Enum.Material.WoodPlanks,
				Parent = lot.model,
			})
			Kit.part({
				Name = "CrateBand",
				Size = Vector3.new(edge + 0.1, spec.CrateBandStuds, edge + 0.1),
				CFrame = frame,
				Color = lot.color("PalmTrunk"),
				Decor = true,
				CastShadow = false,
				Parent = lot.model,
			})
		end
	end

	local cage = spec.Cage
	local cw, ch, cd = cage.SizeStuds[1], cage.SizeStuds[2], cage.SizeStuds[3]
	local cx, cz = cage.At[1], cage.At[2]
	local fr = cage.FrameStuds
	local floor = lot.box(cx - cw / 2, cz - cd / 2, cx + cw / 2, cz + cd / 2, base, base + 0.4, { Name = "CageFloor", Color = lot.color(cage.Floor) })
	for _, sx in { -1, 1 } do
		for _, sz in { -1, 1 } do
			local px, pz = cx + sx * cw / 2, cz + sz * cd / 2
			lot.box(px - fr / 2, pz - fr / 2, px + fr / 2, pz + fr / 2, base, base + ch, { Name = "CagePost", Color = metal })
		end
	end
	local high = base + ch
	lot.box(cx - cw / 2, cz - cd / 2 - fr / 2, cx + cw / 2, cz - cd / 2 + fr / 2, high - fr, high, { Name = "CageFrame", Color = metal })
	lot.box(cx - cw / 2, cz + cd / 2 - fr / 2, cx + cw / 2, cz + cd / 2 + fr / 2, high - fr, high, { Name = "CageFrame", Color = metal })
	lot.box(cx - cw / 2 - fr / 2, cz - cd / 2, cx - cw / 2 + fr / 2, cz + cd / 2, high - fr, high, { Name = "CageFrame", Color = metal })
	lot.box(cx + cw / 2 - fr / 2, cz - cd / 2, cx + cw / 2 + fr / 2, cz + cd / 2, high - fr, high, { Name = "CageFrame", Color = metal })
	local function bars(alongX: boolean, fixed: number, from: number, to: number)
		local at = from + cage.BarEveryStuds
		while at < to - cage.BarEveryStuds / 2 do
			local bx, bz = if alongX then at else fixed, if alongX then fixed else at
			Kit.rod(lot.at(bx, base + 0.4, bz), lot.at(bx, high - fr, bz), cage.BarStuds, { Name = "CageBar", Color = metal, Parent = lot.model })
			at += cage.BarEveryStuds
		end
	end
	bars(true, cz - cd / 2, cx - cw / 2, cx + cw / 2)
	bars(true, cz + cd / 2, cx - cw / 2, cx + cw / 2)
	bars(false, cx - cw / 2, cz - cd / 2, cz + cd / 2)
	bars(false, cx + cw / 2, cz - cd / 2, cz + cd / 2)
	local slatAt = cz - cd / 2 + cage.BarEveryStuds
	while slatAt < cz + cd / 2 do
		lot.box(cx - cw / 2, slatAt - cage.BarStuds / 2, cx + cw / 2, slatAt + cage.BarStuds / 2, high - fr, high - fr + cage.BarStuds, { Name = "CageTop", Color = metal, Decor = true, CastShadow = false })
		slatAt += cage.BarEveryStuds * 2
	end
	local lock = cage.Lock
	lot.box(cx - lock[1] / 2, cz - cd / 2 - lock[3] - 0.2, cx + lock[1] / 2, cz - cd / 2 - 0.2, base + ch * 0.45, base + ch * 0.45 + lock[2], { Name = "CageLock", Color = lot.color(cage.LockColor) })
	local stash = lot.box(cx - cw / 2, cz - cd / 2, cx + cw / 2, cz + cd / 2, base, high, { Name = "Stash", Transparency = 1, CanCollide = false, CastShadow = false, Tag = "RaccoonStash" })
	stash:SetAttribute("Holds", cage.Holds)
	for index = 1, cage.Holds do
		local hold = Instance.new("Attachment")
		hold.Name = `Hold{index}`
		hold.Parent = floor
		local col, row = (index - 1) % 2, (index - 1) // 2
		hold.WorldCFrame = lot.frame * CFrame.new(cx + (col - 0.5) * cw / 2, base + 0.4, cz + (row - 0.5) * cd / 2)
	end

	local lantern = spec.Lantern
	local head = rowById(m.World, m.World.PierBuild.HeadLandmark)
	local level = m.Layout.levels(m.World)
	local under = head.Y + level.DeckTop - m.World.GroundY - m.World.PierBuild.DeckThicknessStuds
	local hang = lot.at(lantern.At[1], under, lantern.At[2])
	local low = hang - UP * lantern.DropStuds
	Kit.rod(hang, low, lantern.RodStuds, { Name = "LanternChain", Color = metal, Decor = true, CastShadow = false, Parent = lot.model })
	local lamp = Kit.group("Lantern", lot.model)
	local body = lantern.BodyStuds
	Kit.column(low - UP * 0.3, 0.3, body[1] + 0.4, { Name = "LanternCap", Color = metal, Decor = true, CastShadow = false, Parent = lamp })
	local bulb = Kit.part({
		Name = "Bulb",
		Size = Vector3.new(body[1], body[2], body[1]),
		CFrame = CFrame.new(low - UP * (0.3 + body[2] / 2)),
		Color = lot.color("WindowLit"),
		Material = Enum.Material.Neon,
		Decor = true,
		CastShadow = false,
		Parent = lamp,
	})
	-- Lit by day as well: it is dim under the deck. The night switch adds the Light.
	local glow = Instance.new("PointLight")
	glow.Name = "Glow"
	glow.Range = lantern.Glow.Range
	glow.Brightness = lantern.Glow.Brightness
	glow.Color = Kit.color(lot.color("WindowLit"))
	glow.Shadows = false
	glow.Parent = bulb
	local light = Instance.new("PointLight")
	light.Name = "Light"
	light.Enabled = false
	light.Range = m.Lighting.Lamp.Range
	light.Brightness = m.Lighting.Lamp.Brightness
	light.Color = Kit.color(m.Lighting.Lamp.Color)
	light.Shadows = false
	light.Parent = bulb
	lamp.PrimaryPart = bulb
	lamp.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	lamp:AddTag("Lamp")

	local rug = spec.Rug
	local rx, rz, rs = rug.At[1], rug.At[2], rug.SizeStuds
	lot.box(rx - rs[1] / 2, rz - rs[3] / 2, rx + rs[1] / 2, rz + rs[3] / 2, base, base + rs[2], { Name = "Rug", Color = lot.color(rug.Color), CastShadow = false })
	for _, side in { -1, 1 } do
		local sx = rx + side * rs[1] / 4
		lot.box(sx - rug.StripeStuds / 2, rz - rs[3] / 2, sx + rug.StripeStuds / 2, rz + rs[3] / 2, base + rs[2], base + rs[2] + 0.02, { Name = "RugStripe", Color = lot.color(rug.Stripe), Decor = true, CastShadow = false })
	end

	local bed = spec.Bed
	local bedAt = lot.at(bed.At[1], base, bed.At[2])
	Kit.column(bedAt, bed.TireStuds[2], bed.TireStuds[1], { Name = "Tire", Color = metal, Parent = lot.model })
	Kit.column(bedAt, bed.TireStuds[2] + 0.02, bed.HoleStuds, { Name = "TireHole", Color = lot.color("PalmTrunk"), Decor = true, CastShadow = false, Parent = lot.model })
	for _, rag in bed.Rags do
		Kit.ball(lot.at(bed.At[1] + rag[1], base + bed.TireStuds[2], bed.At[2] + rag[2]), bed.RagStuds, { Name = "Rag", Color = lot.color(rag[3]), Decor = true, CastShadow = false, Parent = lot.model })
	end

	local sign = spec.Sign
	local reach = m.World.PierBuild.PileDiameterStuds / 2 + m.City.Shell.Sign.DepthStuds / 2 + 0.05
	for _, pile in sign.Piles do
		local out = Kit.direction(pile[3])
		local center = lot.at(pile[1], base + sign.LiftStuds, pile[2]) + out * reach
		local board = helpers.signBoard(lot, center, sign.SizeStuds[1], sign.SizeStuds[2], lot.row.Name)
		board.CFrame = CFrame.lookAt(center, center + out)
		board.Color = Kit.color(lot.color("Wood"))
		board:RemoveTag("NeonSign")
	end
end

-- A lifeguard tower: stilts into the sloping sand, a deck with a rail, a striped cabin facing the sea, a ramp up the back.
function Custom.lifeguard(lot: Lot, _helpers: Helpers)
	local m, spec, Kit = lot.m, lot.spec, lot.m.Kit
	local t = spec.Tower
	local hx, hz = t.DeckStuds[1] / 2, t.DeckStuds[3] / 2
	local deckTop = sand(lot, 0, 0) + t.DeckY
	lot.top = deckTop
	local wood = lot.color("Wood")
	local underDeck = deckTop - t.DeckStuds[2]
	local inset = t.StiltInsetStuds
	for _, sx in { -1, 1 } do
		for _, sz in { -1, 1 } do
			local x, z = sx * (hx - inset), sz * (hz - inset)
			Kit.rod(lot.at(x, sand(lot, x, z) - t.SinkStuds, z), lot.at(x, underDeck, z), t.StiltStuds, { Name = "Stilt", Color = wood, Parent = lot.model })
		end
		local x = sx * (hx - inset)
		local za, zb = -(hz - inset), hz - inset
		local low = math.max(sand(lot, x, za), sand(lot, x, zb)) + 1
		Kit.rod(lot.at(x, low, za), lot.at(x, underDeck - 0.5, zb), t.BraceStuds, { Name = "Brace", Color = wood, Decor = true, CastShadow = false, Parent = lot.model })
		Kit.rod(lot.at(x, low, zb), lot.at(x, underDeck - 0.5, za), t.BraceStuds, { Name = "Brace", Color = wood, Decor = true, CastShadow = false, Parent = lot.model })
	end
	lot.box(-hx, -hz, hx, hz, underDeck, deckTop, { Name = "Deck", Color = wood, Material = Enum.Material.WoodPlanks })

	local c = t.Cabin
	local cx, cz0, cz1 = c.HalfStuds[1], c.CenterZ - c.HalfStuds[2], c.CenterZ + c.HalfStuds[2]
	local wt, height = c.WallStuds, c.HeightStuds
	local win = c.Window
	local white = lot.color(t.Wall)
	local function wall(ax0: number, az0: number, ax1: number, az1: number, y0: number, y1: number)
		lot.box(ax0, az0, ax1, az1, deckTop + y0, deckTop + y1, { Name = "CabinWall", Color = white })
	end
	wall(-cx, cz0, -win[1], cz0 + wt, 0, height)
	wall(win[1], cz0, cx, cz0 + wt, 0, height)
	wall(-win[1], cz0, win[1], cz0 + wt, 0, win[2])
	wall(-win[1], cz0, win[1], cz0 + wt, win[3], height)
	-- Glass in the window, always lit at night: the beach had no light of its own after dark (W10 night, loop pass 2).
	local pane = lot.box(-win[1], cz0 + wt * 0.3, win[1], cz0 + wt * 0.7, deckTop + win[2], deckTop + win[3], { Name = "Window", Color = lot.color("WindowDay"), Transparency = 0.45, CastShadow = false, Tag = "LitWindow" })
	pane:SetAttribute("AlwaysLit", true)
	local door = t.Door
	wall(-cx, cz1 - wt, -door.HalfStuds, cz1, 0, height)
	wall(door.HalfStuds, cz1 - wt, cx, cz1, 0, height)
	wall(-door.HalfStuds, cz1 - wt, door.HalfStuds, cz1, door.HeightStuds, height)
	wall(-cx, cz0 + wt, -cx + wt, cz1 - wt, 0, height)
	wall(cx - wt, cz0 + wt, cx, cz1 - wt, 0, height)
	local stripe = t.StripeStuds
	local red = lot.color(t.Stripe)
	local s0, s1 = deckTop + stripe[2] - stripe[1], deckTop + stripe[2]
	if s1 > deckTop + win[2] then
		s0, s1 = deckTop + 0.4, deckTop + 0.4 + stripe[1]
	end
	lot.box(-cx - 0.06, cz0 - 0.06, cx + 0.06, cz0, s0, s1, { Name = "Stripe", Color = red, Decor = true, CastShadow = false })
	lot.box(-cx - 0.06, cz1, cx + 0.06, cz1 + 0.06, s0, s1, { Name = "Stripe", Color = red, Decor = true, CastShadow = false })
	lot.box(-cx - 0.06, cz0, -cx, cz1, s0, s1, { Name = "Stripe", Color = red, Decor = true, CastShadow = false })
	lot.box(cx, cz0, cx + 0.06, cz1, s0, s1, { Name = "Stripe", Color = red, Decor = true, CastShadow = false })

	local roof = t.Roof
	local half = (cz1 - cz0) / 2 + roof.OverhangStuds
	local slope = math.atan2(roof.RiseStuds, half)
	local length = math.sqrt(half * half + roof.RiseStuds * roof.RiseStuds)
	local eave = deckTop + height
	for _, side in { -1, 1 } do
		Kit.part({
			Name = "Roof",
			Size = Vector3.new(cx * 2 + roof.OverhangStuds * 2, roof.ThicknessStuds, length),
			CFrame = lot.frame * CFrame.new(0, eave + roof.RiseStuds / 2, c.CenterZ + side * half / 2) * CFrame.Angles(side * slope, 0, 0),
			Color = lot.color(roof.Color),
			Parent = lot.model,
		})
	end
	for _, sx in { -1, 1 } do
		local gx = sx * (cx - wt / 2)
		Kit.wedge({
			Name = "Gable",
			Size = Vector3.new(wt, roof.RiseStuds, (cz1 - cz0) / 2),
			CFrame = lot.frame * CFrame.new(gx, eave + roof.RiseStuds / 2, c.CenterZ - (cz1 - cz0) / 4),
			Color = white,
			Parent = lot.model,
		})
		Kit.wedge({
			Name = "Gable",
			Size = Vector3.new(wt, roof.RiseStuds, (cz1 - cz0) / 2),
			CFrame = lot.frame * CFrame.new(gx, eave + roof.RiseStuds / 2, c.CenterZ + (cz1 - cz0) / 4) * CFrame.Angles(0, math.pi, 0),
			Color = white,
			Parent = lot.model,
		})
	end

	local cross = t.Cross
	for _, sx in { -1, 1 } do
		local face = sx * (cx + 0.08)
		local cz = c.CenterZ + cross.At[1]
		local y = deckTop + cross.At[2]
		local board, bar = cross.BoardStuds, cross.BarStuds
		lot.box(face - 0.05, cz - board[1] / 2, face + 0.05, cz + board[1] / 2, y - board[2] / 2, y + board[2] / 2, { Name = "CrossBoard", Color = lot.color(cross.Board), Decor = true, CastShadow = false })
		lot.box(face - 0.08, cz - bar[1] / 2, face + 0.08, cz + bar[1] / 2, y - bar[2] / 2, y + bar[2] / 2, { Name = "Cross", Color = lot.color(cross.Color), Decor = true, CastShadow = false })
		lot.box(face - 0.08, cz - bar[2] / 2, face + 0.08, cz + bar[2] / 2, y - bar[1] / 2, y + bar[1] / 2, { Name = "Cross", Color = lot.color(cross.Color), Decor = true, CastShadow = false })
	end

	local rail = t.Rail
	local rx, rz = hx - rail.InsetStuds, hz - rail.InsetStuds
	local railColor = lot.color(rail.Color)
	local function railRun(ax: number, az: number, bx: number, bz: number)
		Kit.rod(lot.at(ax, deckTop + rail.HeightStuds, az), lot.at(bx, deckTop + rail.HeightStuds, bz), rail.BarStuds, { Name = "Rail", Color = railColor, Parent = lot.model })
		Kit.rod(lot.at(ax, deckTop + rail.HeightStuds / 2, az), lot.at(bx, deckTop + rail.HeightStuds / 2, bz), rail.BarStuds * 0.8, { Name = "Rail", Color = railColor, Decor = true, Parent = lot.model })
		for _, point in { { ax, az }, { bx, bz } } do
			Kit.column(lot.at(point[1], deckTop, point[2]), rail.HeightStuds, rail.PostStuds, { Name = "RailPost", Color = railColor, Parent = lot.model })
		end
	end
	local steps = t.Ramp
	local rw = steps.WidthStuds / 2
	railRun(-rx, -rz, rx, -rz)
	railRun(-rx, -rz, -rx, rz)
	railRun(rx, -rz, rx, rz)
	railRun(-rx, rz, -rw, rz)
	railRun(rw, rz, rx, rz)
	local bottom = sand(lot, 0, hz + steps.RunStuds)
	ramp(lot, "Ramp", -rw, rw, hz, deckTop, hz + steps.RunStuds, bottom + steps.ThicknessStuds / 2, steps.ThicknessStuds, steps.Color)

	local flag = t.Flag
	local pole = lot.at(flag.At[1], deckTop, flag.At[2])
	Kit.column(pole, flag.PoleStuds[2], flag.PoleStuds[1], { Name = "FlagPole", Color = railColor, Parent = lot.model })
	local f = flag.FlagStuds
	Kit.part({
		Name = "Flag",
		Size = Vector3.new(f[1], f[2], f[3]),
		CFrame = lot.frame.Rotation + pole + UP * (flag.PoleStuds[2] - f[2] / 2) + lot.frame.RightVector * (f[1] / 2),
		Color = lot.color(flag.Color),
		CastShadow = false,
		Tag = lot.m.Life.Flags.Tag,
		Parent = lot.model,
	})

	local buoy = t.Buoy
	local center = lot.at(buoy.At[1], deckTop + buoy.At[2], -rz - rail.BarStuds)
	local radius = (buoy.DiameterStuds - buoy.TubeStuds) / 2
	for index = 1, buoy.Segments do
		local angle = (index - 0.5) * 2 * math.pi / buoy.Segments
		local chordLength = 2 * (radius + buoy.TubeStuds / 2) * math.tan(math.pi / buoy.Segments)
		Kit.part({
			Name = "Buoy",
			Size = Vector3.new(chordLength, buoy.TubeStuds, buoy.TubeStuds),
			CFrame = lot.frame.Rotation + center + lot.frame:VectorToWorldSpace(Vector3.new(math.sin(angle), -math.cos(angle), 0)) * radius,
			Color = lot.color(buoy.Colors[index % #buoy.Colors + 1]),
			Decor = true,
			CastShadow = false,
			Parent = lot.model,
		}).CFrame *= CFrame.Angles(0, 0, angle)
	end
end

-- The volleyball court: rope lines laid on the sloping sand, a net between two posts.
function Custom.court(lot: Lot, _helpers: Helpers)
	local m, spec, Kit = lot.m, lot.spec, lot.m.Kit
	local court, net = spec.Court, spec.Net
	local hx, hz = court.HalfStuds[1], court.HalfStuds[2]
	local width, height = court.LineStuds[1], court.LineStuds[2]
	local function rope(ax: number, az: number, bx: number, bz: number)
		laid(lot, "Line", ax, az, bx, bz, width, height + court.LiftStuds, court.Color)
	end
	local e = width / 2
	rope(-hx - e, -hz, hx + e, -hz)
	rope(-hx - e, hz, hx + e, hz)
	rope(-hx, -hz, -hx, hz)
	rope(hx, -hz, hx, hz)
	rope(0, -hz, 0, hz)

	local topY = sand(lot, 0, 0) + net.TopStuds
	local span = hz + net.PostOutStuds
	local white = lot.color(net.Color)
	for _, side in { -1, 1 } do
		local z = side * span
		Kit.rod(lot.at(0, sand(lot, 0, z) - net.SinkStuds, z), lot.at(0, topY + 0.3, z), net.PostStuds[1], { Name = "NetPost", Color = white, Parent = lot.model })
	end
	local inner = span - net.PostStuds[1]
	local bottom = topY - net.DepthStuds
	lot.box(-0.08, -inner, 0.08, inner, topY - net.BandStuds, topY, { Name = "NetBand", Color = white })
	lot.box(-0.06, -inner, 0.06, inner, bottom, bottom + net.BandStuds * 0.6, { Name = "NetBand", Color = white, Decor = true, CastShadow = false })
	lot.box(-0.03, -inner, 0.03, inner, bottom, topY - net.BandStuds, { Name = "Net", Color = lot.color(net.Mesh), Transparency = 0.7, CastShadow = false })
	local mesh = net.MeshStuds
	local z = -inner + net.MeshEveryStuds
	while z < inner do
		lot.box(-mesh, z - mesh, mesh, z + mesh, bottom, topY - net.BandStuds, { Name = "NetString", Color = lot.color(net.Mesh), Decor = true, CastShadow = false })
		z += net.MeshEveryStuds
	end
	local y = bottom + net.MeshEveryStuds
	while y < topY - net.BandStuds do
		lot.box(-mesh, -inner, mesh, inner, y - mesh, y + mesh, { Name = "NetString", Color = lot.color(net.Mesh), Decor = true, CastShadow = false })
		y += net.MeshEveryStuds
	end

	local ball = spec.Ball
	Kit.ball(onSand(lot, ball.At[1], ball.At[2], ball.DiameterStuds / 2 - 0.1), ball.DiameterStuds, { Name = "Volleyball", Color = lot.color(ball.Color), Parent = lot.model })
	for _, row in spec.Towels do
		local turn = math.rad(row[3])
		local along = Vector2.new(math.sin(turn), math.cos(turn)) * 3.1
		laid(lot, "Towel", row[1] - along.X, row[2] - along.Y, row[1] + along.X, row[2] + along.Y, 3, 0.12, row[4])
	end
end

-- The Bay Eye: a static frame on the pier head and a rotor that WheelService sets turning at runtime.
-- Every rotor part is welded to the hub and every gondola part to its floor, so freeing them makes one wheel and twelve cabins.
function Custom.wheel(lot: Lot, helpers: Helpers)
	local m, spec, Kit = lot.m, lot.spec, lot.m.Kit
	local w = spec.Wheel
	local level = m.Layout.levels(m.World)
	local base = lot.row.Y + level.DeckTop - m.World.GroundY
	lot.top = base
	-- A rotor that moves must not draw as a frozen composite.
	lot.model.LevelOfDetail = Enum.ModelLevelOfDetail.Disabled
	local hub = w.Hub
	local hy = base + hub.HeightStuds
	local R, rz = w.RadiusStuds, w.RimZStuds
	local function point(r: number, theta: number, z: number): Vector3
		return lot.at(r * math.sin(theta), hy - r * math.cos(theta), z)
	end
	local function tangent(r: number, theta: number, z: number): CFrame
		return lot.frame * CFrame.new(r * math.sin(theta), hy - r * math.cos(theta), z) * CFrame.Angles(0, 0, theta)
	end

	local legs = w.Legs
	local legColor = lot.color(legs.Color)
	for _, sz in { -1, 1 } do
		local head = lot.at(0, hy, sz * legs.HeadZStuds)
		for _, sx in { -1, 1 } do
			local fx, fz = sx * legs.FootXStuds, sz * legs.FootZStuds
			Kit.rod(lot.at(fx, base, fz), head, legs.DiameterStuds, { Name = "Leg", Color = legColor, Parent = lot.model })
			local plinth = legs.Plinth
			lot.box(fx - plinth[1] / 2, fz - plinth[3] / 2, fx + plinth[1] / 2, fz + plinth[3] / 2, base, base + plinth[2], { Name = "Plinth", Color = lot.color(legs.PlinthColor) })
		end
		for _, y in legs.BraceY do
			local share = y / hub.HeightStuds
			local bz = sz * (legs.FootZStuds + (legs.HeadZStuds - legs.FootZStuds) * share)
			local bx = legs.FootXStuds * (1 - share)
			Kit.rod(lot.at(-bx, base + y, bz), lot.at(bx, base + y, bz), legs.BraceStuds, { Name = "Brace", Color = legColor, Parent = lot.model })
		end
	end
	local axleSpec = w.Axle
	local axle = Kit.rod(lot.at(0, hy, -axleSpec.LengthStuds / 2), lot.at(0, hy, axleSpec.LengthStuds / 2), axleSpec.DiameterStuds, { Name = "Axle", Color = lot.color(axleSpec.Color), Parent = lot.model })
	local drive = Instance.new("Attachment")
	drive.Name = "Drive"
	drive.Parent = axle
	for _, sz in { -1, 1 } do
		Kit.ball(lot.at(0, hy, sz * axleSpec.LengthStuds / 2), axleSpec.CapStuds, { Name = "AxleCap", Color = lot.color(axleSpec.Cap), Decor = true, Parent = lot.model })
	end

	local rotor = Kit.group("Rotor", lot.model)
	rotor:AddTag("WheelRotor")
	local function rotorPart(props: { [string]: any }): Part
		props.Parent = props.Parent or rotor
		props.Decor = true
		return Kit.part(props)
	end
	local barrel = Kit.rod(lot.at(0, hy, -hub.BarrelStuds[2] / 2), lot.at(0, hy, hub.BarrelStuds[2] / 2), hub.BarrelStuds[1], { Name = "Hub", Color = lot.color(hub.Color), Decor = true, Parent = rotor })
	local hubDrive = Instance.new("Attachment")
	hubDrive.Name = "Drive"
	hubDrive.Parent = barrel
	rotor.PrimaryPart = barrel
	local disc = hub.DiscStuds
	for _, sz in { -1, 1 } do
		Kit.rod(lot.at(0, hy, sz * rz - disc[2] / 2), lot.at(0, hy, sz * rz + disc[2] / 2), disc[1], { Name = "HubDisc", Color = lot.color(hub.Color), Decor = true, Parent = rotor })
	end
	-- `light` is one color or a list the lit segments cycle through.
	local function ring(radius: number, segments: number, size: { number }, color: string, light: any)
		local lights: { string }? = if type(light) == "table" then light elseif type(light) == "string" then { light } else nil
		for _, sz in { -1, 1 } do
			for index = 0, segments - 1 do
				local theta = (index + 0.5) * 2 * math.pi / segments
				local lit = lights ~= nil and index % 2 == 1
				rotorPart({
					Name = "Rim",
					Size = Vector3.new(2 * (radius + size[1] / 2) * math.tan(math.pi / segments), size[1], size[2]),
					CFrame = tangent(radius, theta, sz * rz),
					Color = lot.color(if lit and lights then lights[(index // 2) % #lights + 1] else color),
					Tag = if lit then "NeonSign" else nil,
				})
			end
		end
	end
	ring(R, w.RimSegments, w.RimStuds, w.Rim, w.RimLight)
	ring(w.InnerRadiusStuds, w.InnerSegments, w.InnerStuds, w.Inner, nil)
	local hubRadius = disc[1] / 2 - 0.5
	for _, sz in { -1, 1 } do
		for index = 0, w.Spokes - 1 do
			local theta = index * 2 * math.pi / w.Spokes
			local spokes = if type(w.Spoke) == "table" then w.Spoke else { w.Spoke }
			Kit.rod(point(hubRadius, theta, sz * rz), point(R - w.RimStuds[1] / 2, theta, sz * rz), w.SpokeStuds, {
				Name = "Spoke",
				Color = lot.color(spokes[index % #spokes + 1]),
				Decor = true,
				Tag = "NeonSign",
				Parent = rotor,
			})
		end
	end

	local g = w.Gondola
	local ghx, ghz = g.HalfStuds[1], g.HalfStuds[2]
	local axis = lot.frame:VectorToWorldSpace(Vector3.zAxis)
	local gondolas: { Model } = {}
	for index = 1, g.Count do
		local phi = (index - 1) * 2 * math.pi / g.Count
		local pin = Kit.rod(point(R, phi, -rz), point(R, phi, rz), g.PinStuds, { Name = `Pin{index}`, Color = lot.color(w.Rim), Decor = true, Parent = rotor })
		local pinPoint = Instance.new("Attachment")
		pinPoint.Name = "Pin"
		pinPoint.Parent = pin

		local gx, gy = R * math.sin(phi), hy - R * math.cos(phi)
		local cabin = Kit.group(`Gondola{index}`, rotor)
		cabin:AddTag("WheelGondola")
		cabin:SetAttribute("Pin", pin.Name)
		local floorBottom = gy - g.DropStuds
		local floorTop = floorBottom + g.FloorStuds
		local floor = lot.box(gx - ghx, -ghz, gx + ghx, ghz, floorBottom, floorTop, { Name = "Floor", Color = lot.color(g.Floor), Parent = cabin })
		local upright = Instance.new("Attachment")
		upright.Name = "Upright"
		upright.Parent = floor
		local roofTop = gy - g.HangerStuds
		local roofBottom = roofTop - g.Roof.ThicknessStuds
		local o = g.Roof.OverhangStuds
		local roof = lot.box(gx - ghx - o, -ghz - o, gx + ghx + o, ghz + o, roofBottom, roofTop, { Name = "Roof", Color = lot.color(g.Roofs[(index - 1) % #g.Roofs + 1]), Parent = cabin })
		local hang = Instance.new("Attachment")
		hang.Name = "Hang"
		hang.Parent = roof
		hang.WorldCFrame = CFrame.fromMatrix(lot.at(gx, gy, 0), axis, UP)
		Kit.rod(lot.at(gx, roofTop, 0), lot.at(gx, gy, 0), g.PostStuds, { Name = "Hanger", Color = lot.color("MetalDark"), Decor = true, Parent = cabin })
		local p = g.PostStuds
		for _, sx in { -1, 1 } do
			for _, sz in { -1, 1 } do
				local px, pz = gx + sx * (ghx - p / 2), sz * (ghz - p / 2)
				lot.box(px - p / 2, pz - p / 2, px + p / 2, pz + p / 2, floorTop, roofBottom, { Name = "Post", Color = lot.color(g.Walls), Decor = true, Parent = cabin })
			end
			local wall = g.WallStuds
			local wx = gx + sx * (ghx - wall[1] / 2)
			lot.box(wx - wall[1] / 2, -ghz, wx + wall[1] / 2, ghz, floorTop, floorTop + wall[2], { Name = "Wall", Color = lot.color(g.Walls), Parent = cabin })
			local seat = g.Seat
			local seatX = gx + sx * (ghx - wall[1] - seat.DepthStuds / 2)
			local seatY = floorTop + seat.HeightStuds - seat.ThicknessStuds / 2
			local at = lot.at(seatX, seatY, 0)
			local chair = Instance.new("Seat")
			chair.Name = "Seat"
			chair.Anchored = true
			chair.Size = Vector3.new(ghz * 2 - 0.8, seat.ThicknessStuds, seat.DepthStuds)
			chair.CFrame = CFrame.lookAt(at, at - lot.frame.RightVector * sx)
			chair.Color = Kit.color(lot.color(g.SeatColor))
			chair.Material = Enum.Material.SmoothPlastic
			chair.TopSurface = Enum.SurfaceType.Smooth
			chair.BottomSurface = Enum.SurfaceType.Smooth
			chair.CanTouch = true
			chair.Parent = cabin
		end
		cabin.PrimaryPart = floor
		table.insert(gondolas, cabin)
	end

	for _, item in rotor:GetDescendants() do
		if item:IsA("BasePart") and item ~= barrel then
			local cabin = item:FindFirstAncestorWhichIsA("Model")
			local root = if cabin and cabin ~= rotor then cabin.PrimaryPart else barrel
			if item ~= root then
				local weld = Instance.new("WeldConstraint")
				weld.Part0 = root
				weld.Part1 = item
				weld.Parent = item
			end
		end
	end
	-- Gondola parts collide so riders can stand and sit; the rotor itself passes through everything.
	for _, cabin in gondolas do
		for _, item in cabin:GetDescendants() do
			if item:IsA("BasePart") and item.Name ~= "Post" and item.Name ~= "Hanger" then
				item.CanCollide = true
				item.CanQuery = true
			end
		end
	end

	local fence = spec.Fence
	local fx, fz = fence.HalfStuds[1], fence.HalfStuds[2]
	local function fenceRun(ax: number, az: number, bx: number, bz: number)
		local length = math.max(math.abs(bx - ax), math.abs(bz - az))
		local posts = math.max(1, math.round(length / fence.PostEveryStuds))
		local previous: Vector3? = nil
		for index = 0, posts do
			local share = index / posts
			local foot = lot.at(ax + (bx - ax) * share, base, az + (bz - az) * share)
			Kit.column(foot, fence.PostStuds[2], fence.PostStuds[1], { Name = "FencePost", Color = lot.color(fence.Post), Parent = lot.model })
			local ropeAt = foot + UP * fence.RopeY
			if previous then
				Kit.rod(previous, ropeAt, fence.RopeStuds, { Name = "FenceRope", Color = lot.color(fence.Rope), Decor = true, CastShadow = false, Parent = lot.model })
			end
			previous = ropeAt
		end
	end
	local gap = fence.GapStuds / 2
	for _, sz in { -1, 1 } do
		fenceRun(-fx, sz * fz, -gap, sz * fz)
		fenceRun(gap, sz * fz, fx, sz * fz)
	end
	fenceRun(-fx, -fz, -fx, fz)
	fenceRun(fx, -fz, fx, fz)

	local arch = spec.Arch
	local archColor = lot.color(arch.Color)
	for _, sx in { -1, 1 } do
		Kit.column(lot.at(sx * arch.HalfSpanStuds, base, arch.Z), arch.HeightStuds, arch.PostStuds, { Name = "ArchPost", Color = archColor, Parent = lot.model })
	end
	local beam = arch.BeamStuds
	local span = arch.HalfSpanStuds + arch.PostStuds / 2
	lot.box(-span, arch.Z - beam[1] / 2, span, arch.Z + beam[1] / 2, base + arch.HeightStuds - beam[2], base + arch.HeightStuds, { Name = "ArchBeam", Color = archColor })
	lot.box(-arch.HalfSpanStuds, arch.Z - beam[1] / 2 - 0.05, arch.HalfSpanStuds, arch.Z + beam[1] / 2 + 0.05, base + arch.HeightStuds - beam[2] - 0.4, base + arch.HeightStuds - beam[2], { Name = "ArchBand", Color = lot.color(arch.Band), Decor = true, CastShadow = false, Tag = "NeonSign" })
	local signY = base + arch.HeightStuds + arch.SignStuds[2] / 2
	helpers.signBoard(lot, lot.at(0, signY, arch.Z - beam[1] / 2), arch.SignStuds[1], arch.SignStuds[2], lot.row.Name)
	local backAt = lot.at(0, signY, arch.Z + beam[1] / 2)
	local back = helpers.signBoard(lot, backAt, arch.SignStuds[1], arch.SignStuds[2], lot.row.Name)
	back.CFrame = CFrame.lookAt(backAt, backAt - lot.frame.LookVector)
	lot.model:SetAttribute("Gondolas", #gondolas)
end

-- A level ring of rods around center (a world point at the ring's height).
local function ringRods(lot: Lot, center: Vector3, radius: number, segments: number, diameter: number, props: { [string]: any })
	for index = 0, segments - 1 do
		local a, b = index * 2 * math.pi / segments, (index + 1) * 2 * math.pi / segments
		local copy = table.clone(props)
		copy.Parent = copy.Parent or lot.model
		lot.m.Kit.rod(center + Vector3.new(math.sin(a), 0, math.cos(a)) * radius, center + Vector3.new(math.sin(b), 0, math.cos(b)) * radius, diameter, copy)
	end
end

local function ellipsoid(lot: Lot, name: string, center: Vector3, size: Vector3, color: string, parent: Instance?): Part
	local part = lot.m.Kit.part({ Name = name, Size = size, CFrame = lot.frame.Rotation + center, Color = lot.color(color), Parent = parent or lot.model })
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = part
	return part
end

-- Fuel Depot: banded tanks with domed roofs, ladders and roof rails inside a mesh fence, the pipes between them, the sign over the gate.
function Custom.depot(lot: Lot, helpers: Helpers)
	local spec, Kit = lot.spec, lot.m.Kit
	local base = lot.top
	local t = spec.Tank
	local rail = lot.color(t.Rail)
	local ladder = t.Ladder
	for _, row in spec.Tanks do
		local x, z, d, h = row[1], row[2], row[3], row[4]
		local foot = lot.at(x, base, z)
		Kit.column(foot, t.FootStuds[2], d + t.FootStuds[1] * 2, { Name = "TankFoot", Color = lot.color("Concrete"), CastShadow = false, Parent = lot.model })
		Kit.column(foot, h, d, { Name = "Tank", Color = lot.color(t.Body), Parent = lot.model })
		Kit.column(foot + UP * (h * t.BandShare - t.BandStuds / 2), t.BandStuds, d + 0.2, { Name = "TankBand", Color = lot.color(row[5]), Decor = true, CastShadow = false, Parent = lot.model })
		ellipsoid(lot, "Dome", foot + UP * h, Vector3.new(d, d * t.DomeShare * 2, d), t.Body)
		local r = d / 2 - t.RailInsetStuds
		for index = 1, t.RailPosts do
			local a = index * 2 * math.pi / t.RailPosts
			Kit.column(foot + Vector3.new(math.sin(a), 0, math.cos(a)) * r + UP * h, t.RailHeightStuds, t.RailStuds, { Name = "TankRailPost", Color = rail, Decor = true, CastShadow = false, Parent = lot.model })
		end
		ringRods(lot, foot + UP * (h + t.RailHeightStuds), r, t.RailPosts * 2, t.RailStuds, { Name = "TankRail", Color = rail, Decor = true, CastShadow = false })
		local lz = z - d / 2 - ladder.OutStuds
		for _, side in { -1, 1 } do
			local lx = x + side * ladder.HalfWidthStuds
			Kit.rod(lot.at(lx, base, lz), lot.at(lx, base + h + t.RailHeightStuds, lz), ladder.BarStuds, { Name = "Ladder", Color = rail, Decor = true, CastShadow = false, Parent = lot.model })
		end
		local y = ladder.RungEveryStuds
		while y < h do
			Kit.rod(lot.at(x - ladder.HalfWidthStuds, base + y, lz), lot.at(x + ladder.HalfWidthStuds, base + y, lz), ladder.BarStuds, { Name = "Rung", Color = rail, Decor = true, CastShadow = false, Parent = lot.model })
			y += ladder.RungEveryStuds
		end
	end

	local f = spec.Fence
	local fenceColor, meshColor = lot.color(f.Color), lot.color(f.Mesh)
	local meshMaterial = (Enum.Material :: any)[f.Material]
	local function run(ax: number, az: number, bx: number, bz: number)
		local length = math.max(math.abs(bx - ax), math.abs(bz - az))
		local posts = math.max(1, math.round(length / f.PostEveryStuds))
		for index = 0, posts do
			local s = index / posts
			Kit.column(lot.at(ax + (bx - ax) * s, base, az + (bz - az) * s), f.HeightStuds, f.PostStuds, { Name = "FencePost", Color = fenceColor, Parent = lot.model })
		end
		local mid = base + f.HeightStuds / 2
		Kit.beam(lot.at(ax, mid, az), lot.at(bx, mid, bz), f.MeshStuds, f.HeightStuds, { Name = "FenceMesh", Color = meshColor, Material = meshMaterial, Transparency = f.MeshTransparency, CastShadow = false, Parent = lot.model })
		Kit.rod(lot.at(ax, base + f.HeightStuds, az), lot.at(bx, base + f.HeightStuds, bz), f.PostStuds, { Name = "FenceRail", Color = fenceColor, Decor = true, CastShadow = false, Parent = lot.model })
	end
	local x0, z0, x1, z1 = f.Rect[1], f.Rect[2], f.Rect[3], f.Rect[4]
	local gx, gw = f.Gate[1], f.Gate[2]
	run(x0, z0, gx - gw / 2, z0)
	run(gx + gw / 2, z0, x1, z0)
	run(x1, z0, x1, z1)
	run(x1, z1, x0, z1)
	run(x0, z1, x0, z0)

	local s = spec.Sign
	local sx, sz = s.At[1], s.At[2]
	for _, side in { -1, 1 } do
		Kit.column(lot.at(sx + side * gw / 2, base, sz), s.LiftStuds + s.SizeStuds[2], s.PostStuds, { Name = "GatePost", Color = fenceColor, Parent = lot.model })
	end
	local beam = s.BeamStuds
	lot.box(sx - gw / 2, sz - beam[1] / 2, sx + gw / 2, sz + beam[1] / 2, base + s.LiftStuds - beam[2], base + s.LiftStuds, { Name = "GateBeam", Color = fenceColor })
	helpers.signBoard(lot, lot.at(sx, base + s.LiftStuds + s.SizeStuds[2] / 2, sz - beam[1] / 2), s.SizeStuds[1], s.SizeStuds[2], lot.row.Name)

	local pipeColor = lot.color(spec.PipeColor)
	for _, pipe in spec.Pipes do
		local a, b = pipe[1], pipe[2]
		Kit.rod(lot.at(a[1], base + spec.PipeY, a[2]), lot.at(b[1], base + spec.PipeY, b[2]), spec.PipeStuds, { Name = "Pipe", Color = pipeColor, Parent = lot.model })
		Kit.column(lot.at((a[1] + b[1]) / 2, base, (a[2] + b[2]) / 2), spec.PipeY, spec.PipeSupportStuds, { Name = "PipeSupport", Color = rail, Decor = true, CastShadow = false, Parent = lot.model })
	end
end

-- North Shore Park: gravel paths on the lawn, lanterns and benches along the shore path, picnic tables, kites on their strings.
function Custom.park(lot: Lot, _helpers: Helpers)
	local m, spec, Kit = lot.m, lot.spec, lot.m.Kit
	local ground = (lot.row.Y or 0) + m.World.GroundY
	lot.top = ground
	local path = spec.Path
	local e = path.EdgeStuds
	for _, rect in spec.Paths do
		lot.box(rect[1] - e, rect[2] - e, rect[3] + e, rect[4] + e, ground - path.ThicknessStuds, ground + path.LiftStuds, { Name = "PathEdge", Color = lot.color(path.Edge), CastShadow = false })
		lot.box(rect[1], rect[2], rect[3], rect[4], ground - path.ThicknessStuds, ground + path.LiftStuds + path.StepStuds, { Name = "Path", Color = lot.color(path.Color), Material = Enum.Material.Pebble, CastShadow = false })
	end
	local function kept(x: number): boolean
		for _, range in spec.Keep do
			if x >= range[1] and x <= range[2] then
				return true
			end
		end
		return false
	end
	local x = -lot.hw + spec.LanternEveryStuds / 2
	while x < lot.hw do
		if not kept(x) then
			m.Props.lantern(m, lot.model, lot.at(x, ground, spec.LanternZ))
		end
		x += spec.LanternEveryStuds
	end
	x = -lot.hw + spec.BenchEveryStuds / 2
	while x < lot.hw do
		if not kept(x) then
			m.Props.bench(m, lot.model, lot.frame * CFrame.new(x, ground, spec.BenchZ) * CFrame.Angles(0, math.pi, 0))
		end
		x += spec.BenchEveryStuds
	end
	for _, row in spec.PicnicTables do
		m.Props.picnicTable(m, lot.model, lot.frame * CFrame.new(row[1], ground, row[2]) * CFrame.Angles(0, -math.rad(row[3]), 0))
	end

	local k = spec.Kite
	local lean = math.rad(k.LeanDeg)
	local up = lot.frame:VectorToWorldSpace(Vector3.new(0, math.cos(lean), math.sin(lean)))
	local drift = lot.frame:VectorToWorldSpace(Vector3.new(0, -1, k.TailDriftShare)).Unit
	local stringColor = lot.color(k.String)
	for _, row in spec.Kites do
		local stake = lot.at(row[1], ground, row[2])
		Kit.column(stake, k.StakeStuds[2], k.StakeStuds[1], { Name = "KiteStake", Color = lot.color("Wood"), Parent = lot.model })
		local center = lot.at(row[1] + k.DriftStuds[1], ground + row[3], row[2] + k.DriftStuds[2])
		local width, height = k.SizeStuds[1], k.SizeStuds[2]
		local tail = center - up * (height * (1 - k.TopShare))
		Kit.triangle(center + up * (height * k.TopShare), center, width / 2, k.ThicknessStuds, { Name = "Kite", Color = lot.color(row[4]), Decor = true, Parent = lot.model })
		Kit.triangle(tail, center, width / 2, k.ThicknessStuds, { Name = "Kite", Color = lot.color(row[5]), Decor = true, Parent = lot.model })
		Kit.rod(stake + UP * k.StakeStuds[2], center, k.StringStuds, { Name = "KiteString", Color = stringColor, Decor = true, CastShadow = false, Parent = lot.model })
		Kit.rod(tail, tail + drift * (k.TailEveryStuds * k.TailBows), k.StringStuds, { Name = "KiteTail", Color = stringColor, Decor = true, CastShadow = false, Parent = lot.model })
		for index = 1, k.TailBows do
			Kit.part({
				Name = "KiteBow",
				Size = Vector3.new(k.BowStuds[1], k.BowStuds[2], k.BowStuds[3]),
				CFrame = lot.frame.Rotation + tail + drift * (k.TailEveryStuds * index),
				Color = lot.color(if index % 2 == 1 then row[5] else row[4]),
				Decor = true,
				CastShadow = false,
				Parent = lot.model,
			})
		end
	end
end

-- A gantry crane: legs on rails across the quay, the portal, a boom out over the water on its stays, the machinery house, a trolley with a container on the spreader.
function Custom.crane(lot: Lot, _helpers: Helpers)
	local Kit, spec = lot.m.Kit, lot.spec
	local c = spec.Spec
	local base = lot.top
	local paint = lot.color(spec.Color)
	local dark = lot.color(c.Rails.Color)
	local rails = c.Rails
	for _, z in rails.Z do
		lot.box(-lot.hw, z - rails.Studs[1] / 2, lot.hw, z + rails.Studs[1] / 2, base, base + rails.Studs[2], { Name = "Rail", Color = dark, CastShadow = false })
	end
	local legs = c.Legs
	local s, h = legs.Studs / 2, legs.HeightStuds
	local bogie = legs.BogieStuds
	local railTop = base + rails.Studs[2]
	for _, sx in { -1, 1 } do
		local x = sx * legs.X
		for _, sz in { -1, 1 } do
			local z = sz * legs.Z
			lot.box(x - bogie[1] / 2, z - bogie[3] / 2, x + bogie[1] / 2, z + bogie[3] / 2, railTop, railTop + bogie[2], { Name = "Bogie", Color = dark })
			lot.box(x - s, z - s, x + s, z + s, railTop + bogie[2], base + h, { Name = "Leg", Color = paint })
		end
		lot.box(x - s, -legs.Z, x + s, legs.Z, base + legs.SillY - s, base + legs.SillY + s, { Name = "Sill", Color = paint })
	end
	local portal = c.PortalStuds
	for _, sz in { -1, 1 } do
		local z = sz * legs.Z
		lot.box(-legs.X - s, z - portal[1] / 2, legs.X + s, z + portal[1] / 2, base + h, base + h + portal[2], { Name = "Portal", Color = paint })
		Kit.rod(lot.at(-legs.X, base + legs.SillY, z), lot.at(legs.X, base + h, z), legs.BraceStuds, { Name = "Brace", Color = paint, Parent = lot.model })
		Kit.rod(lot.at(legs.X, base + legs.SillY, z), lot.at(-legs.X, base + h, z), legs.BraceStuds, { Name = "Brace", Color = paint, Parent = lot.model })
	end
	for _, sx in { -1, 1 } do
		lot.box(sx * legs.X - portal[1] / 2, -legs.Z, sx * legs.X + portal[1] / 2, legs.Z, base + h, base + h + portal[2], { Name = "Portal", Color = paint })
	end

	local boom = c.Boom
	local g = boom.GirderStuds
	local boomBottom, boomTop = base + boom.Y - g[2] / 2, base + boom.Y + g[2] / 2
	for _, sx in { -1, 1 } do
		local x = sx * boom.HalfWidth
		lot.box(x - g[1] / 2, boom.ToZ, x + g[1] / 2, boom.FromZ, boomBottom, boomTop, { Name = "Boom", Color = paint })
	end
	local z = boom.FromZ
	local flip = 1
	while z - boom.TieEveryStuds >= boom.ToZ do
		local tieY = boomBottom + boom.TieStuds
		Kit.rod(lot.at(-boom.HalfWidth, tieY, z), lot.at(boom.HalfWidth, tieY, z), boom.TieStuds, { Name = "Tie", Color = paint, Decor = true, Parent = lot.model })
		Kit.rod(lot.at(-flip * boom.HalfWidth, tieY, z), lot.at(flip * boom.HalfWidth, tieY, z - boom.TieEveryStuds), boom.TieStuds, { Name = "Lacing", Color = paint, Decor = true, Parent = lot.model })
		flip = -flip
		z -= boom.TieEveryStuds
	end
	Kit.rod(lot.at(-boom.HalfWidth, boomBottom + boom.TieStuds, boom.ToZ), lot.at(boom.HalfWidth, boomBottom + boom.TieStuds, boom.ToZ), boom.TieStuds, { Name = "Tie", Color = paint, Decor = true, Parent = lot.model })

	local apex = c.Apex
	local apexY = base + apex.Y
	for _, sx in { -1, 1 } do
		local x = sx * boom.HalfWidth
		local head = lot.at(x, apexY, 0)
		for _, sz in { -1, 1 } do
			Kit.rod(lot.at(x, boomTop, sz * apex.SpreadStuds), head, apex.Studs, { Name = "Apex", Color = paint, Parent = lot.model })
		end
		Kit.rod(head, lot.at(x, boomTop, boom.ToZ), apex.StayStuds, { Name = "Stay", Color = dark, Decor = true, CastShadow = false, Parent = lot.model })
		Kit.rod(head, lot.at(x, boomTop, boom.FromZ), apex.StayStuds, { Name = "Stay", Color = dark, Decor = true, CastShadow = false, Parent = lot.model })
	end
	Kit.rod(lot.at(-boom.HalfWidth, apexY, 0), lot.at(boom.HalfWidth, apexY, 0), apex.Studs, { Name = "ApexBeam", Color = paint, Parent = lot.model })

	local house = c.House
	local hs = house.Size
	lot.box(-hs[1] / 2, house.Z - hs[3] / 2, hs[1] / 2, house.Z + hs[3] / 2, boomTop, boomTop + hs[2], { Name = "MachineHouse", Color = lot.color(house.Color) })
	lot.box(-hs[1] / 2 - house.RoofStuds, house.Z - hs[3] / 2 - house.RoofStuds, hs[1] / 2 + house.RoofStuds, house.Z + hs[3] / 2 + house.RoofStuds, boomTop + hs[2], boomTop + hs[2] + house.RoofStuds, { Name = "MachineRoof", Color = lot.color(house.Roof) })

	local cab = c.Cab
	local cs = cab.Size
	lot.box(-cs[1] / 2, cab.Z - cs[3] / 2, cs[1] / 2, cab.Z + cs[3] / 2, boomBottom - cs[2], boomBottom, { Name = "Cab", Color = lot.color(cab.Color) })
	local pane = lot.box(-cs[1] / 2 + 0.4, cab.Z - cs[3] / 2 - 0.1, cs[1] / 2 - 0.4, cab.Z - cs[3] / 2 + 0.1, boomBottom - cs[2] + 1.2, boomBottom - 0.6, { Name = "CabWindow", Color = lot.color("WindowDay"), CastShadow = false })
	pane:AddTag("LitWindow")

	local trolley = c.Trolley
	local ts = trolley.Size
	local trolleyBottom = boomBottom - ts[2]
	lot.box(-ts[1] / 2, trolley.Z - ts[3] / 2, ts[1] / 2, trolley.Z + ts[3] / 2, trolleyBottom, boomBottom, { Name = "Trolley", Color = dark })
	local hook = c.Hook
	local spread = hook.Spreader
	local spreadTop = trolleyBottom - hook.DropStuds
	for _, sx in { -1, 1 } do
		for _, sz in { -1, 1 } do
			Kit.rod(lot.at(sx * (ts[1] / 2 - 0.6), trolleyBottom, trolley.Z + sz * (ts[3] / 2 - 0.6)), lot.at(sx * (spread[1] / 4), spreadTop, trolley.Z + sz * (spread[3] / 2 - 0.6)), hook.RopeStuds, { Name = "Rope", Color = dark, Decor = true, CastShadow = false, Parent = lot.model })
		end
	end
	lot.box(-spread[1] / 2, trolley.Z - spread[3] / 2, spread[1] / 2, trolley.Z + spread[3] / 2, spreadTop - spread[2], spreadTop, { Name = "Spreader", Color = lot.color(hook.Color) })
	local load = c.Load
	lot.box(-load[1] / 2, trolley.Z - load[3] / 2, load[1] / 2, trolley.Z + load[3] / 2, spreadTop - spread[2] - load[2], spreadTop - spread[2], { Name = "Container", Color = lot.color(spec.Load) })

	-- Light bars under the boom, tagged Lamp: the cranes stood dark over the quay at night (G7.4 round 4).
	local lights = c.Lights
	for _, lz in lights.Z do
		local holder = Instance.new("Model")
		holder.Name = "BoomLight"
		local bulb = Kit.part({
			Name = "Bulb",
			Size = Vector3.new(boom.HalfWidth * 2, lights.BulbStuds, lights.DepthStuds),
			CFrame = CFrame.new(lot.at(0, boomBottom - lights.BulbStuds / 2, lz)) * lot.frame.Rotation,
			Color = lot.color("LampOff"),
			Decor = true,
			CastShadow = false,
			Parent = holder,
		})
		local spot = Instance.new("SpotLight")
		spot.Name = "Light"
		spot.Enabled = false
		spot.Face = Enum.NormalId.Bottom
		spot.Angle = lights.AngleDeg
		spot.Shadows = false
		spot:SetAttribute("Range", lights.Range)
		spot:SetAttribute("Brightness", lights.Brightness)
		spot:SetAttribute("Priority", true)
		spot.Parent = bulb
		holder.PrimaryPart = bulb
		holder:AddTag("Lamp")
		holder.Parent = lot.model
	end

	local beacon = c.Beacon
	for _, at in { lot.at(0, apexY + apex.Studs / 2 + beacon.Studs / 2, 0), lot.at(0, boomTop + beacon.Studs / 2, boom.ToZ) } do
		Kit.ball(at, beacon.Studs, { Name = "Beacon", Color = lot.color(beacon.Color), Decor = true, CastShadow = false, Tag = "NeonSign", Parent = lot.model })
	end
end

-- Bay Lighthouse: a plinth, a striped tower that narrows as it rises, the gallery and its rail, the lantern room with its lamp and the beams BeaconFx turns at night, a keeper's shed.
function Custom.lighthouse(lot: Lot, _helpers: Helpers)
	local m, spec, Kit = lot.m, lot.spec, lot.m.Kit
	local base = lot.top
	local plinth = spec.Plinth
	Kit.column(lot.at(0, base - plinth.SinkStuds, 0), plinth.HeightStuds + plinth.SinkStuds, plinth.DiameterStuds, { Name = "Plinth", Color = lot.color(plinth.Color), Parent = lot.model })
	local tower = spec.Tower
	local towerBase = base + plinth.HeightStuds
	local towerTop = towerBase + tower.Bands * tower.BandStuds
	local function radiusAt(y: number): number
		local share = math.clamp((y - towerBase) / (towerTop - towerBase), 0, 1)
		return (tower.BaseStuds + (tower.TopStuds - tower.BaseStuds) * share) / 2
	end
	local pieces = tower.Bands * tower.StepsPerBand
	local each = tower.BandStuds / tower.StepsPerBand
	for index = 0, pieces - 1 do
		local bottom = towerBase + index * each
		local band = math.floor(index / tower.StepsPerBand)
		Kit.column(lot.at(0, bottom, 0), each, radiusAt(bottom + each / 2) * 2, { Name = "Tower", Color = lot.color(tower.Colors[band % #tower.Colors + 1]), Parent = lot.model })
	end

	local door = spec.Door
	local r = radiusAt(towerBase)
	local dw, fw = door.WidthStuds / 2, door.FrameStuds
	lot.box(-dw - fw, r - 1, dw + fw, r + 0.15, towerBase, towerBase + door.HeightStuds + fw, { Name = "DoorFrame", Color = lot.color(door.Frame) })
	lot.box(-dw, r - 1, dw, r + 0.25, towerBase, towerBase + door.HeightStuds, { Name = "Door", Color = lot.color(door.Color) })
	local ws = spec.WindowStuds
	for _, row in spec.Windows do
		local y = towerBase + (row[1] - 0.5) * tower.BandStuds
		local bearing = math.rad(row[2])
		local out = lot.frame:VectorToWorldSpace(Vector3.new(math.sin(bearing), 0, -math.cos(bearing)))
		local at = lot.at(0, y, 0) + out * (radiusAt(y) - ws[3] / 4)
		Kit.part({ Name = "Window", Size = Vector3.new(ws[1], ws[2], ws[3]), CFrame = CFrame.lookAt(at, at + out), Color = lot.color("WindowDay"), CastShadow = false, Tag = "LitWindow", Parent = lot.model })
	end

	local gallery = spec.Gallery
	local galleryColor = lot.color(gallery.Color)
	local corbel = gallery.CorbelStuds
	Kit.column(lot.at(0, towerTop - corbel[2], 0), corbel[2], corbel[1], { Name = "Corbel", Color = lot.color(tower.Colors[2]), Parent = lot.model })
	Kit.column(lot.at(0, towerTop, 0), gallery.ThicknessStuds, gallery.DiameterStuds, { Name = "Gallery", Color = galleryColor, Parent = lot.model })
	local deck = towerTop + gallery.ThicknessStuds
	local railRadius = gallery.DiameterStuds / 2 - gallery.PostStuds
	for index = 1, gallery.Posts do
		local a = index * 2 * math.pi / gallery.Posts
		Kit.column(lot.at(0, deck, 0) + Vector3.new(math.sin(a), 0, math.cos(a)) * railRadius, gallery.RailStuds, gallery.PostStuds, { Name = "GalleryPost", Color = galleryColor, Decor = true, CastShadow = false, Parent = lot.model })
	end
	ringRods(lot, lot.at(0, deck + gallery.RailStuds, 0), railRadius, gallery.Posts, gallery.PostStuds, { Name = "GalleryRail", Color = galleryColor, Decor = true, CastShadow = false })
	ringRods(lot, lot.at(0, deck + gallery.RailStuds / 2, 0), railRadius, gallery.Posts, gallery.PostStuds * 0.8, { Name = "GalleryRail", Color = galleryColor, Decor = true, CastShadow = false })

	local lantern = spec.Lantern
	local frame = lot.color(lantern.Frame)
	Kit.column(lot.at(0, deck, 0), lantern.BaseStuds, lantern.DiameterStuds + lantern.MullionStuds, { Name = "LanternBase", Color = frame, Parent = lot.model })
	local glassBottom = deck + lantern.BaseStuds
	local glassTop = glassBottom + lantern.HeightStuds
	local glass = Kit.column(lot.at(0, glassBottom, 0), lantern.HeightStuds, lantern.DiameterStuds, { Name = "LanternGlass", Color = lot.color(lantern.Glass), Transparency = lantern.GlassTransparency, CastShadow = false, Parent = lot.model })
	glass:AddTag("LitWindow")
	glass:SetAttribute("AlwaysLit", true)
	local mullionRadius = lantern.DiameterStuds / 2
	for index = 1, lantern.Mullions do
		local a = index * 2 * math.pi / lantern.Mullions
		Kit.column(lot.at(0, glassBottom, 0) + Vector3.new(math.sin(a), 0, math.cos(a)) * mullionRadius, lantern.HeightStuds, lantern.MullionStuds, { Name = "Mullion", Color = frame, Decor = true, CastShadow = false, Parent = lot.model })
	end

	local cap = spec.Cap
	local capColor = lot.color(cap.Color)
	Kit.column(lot.at(0, glassTop, 0), cap.RimStuds, cap.DiameterStuds, { Name = "CapRim", Color = capColor, Parent = lot.model })
	local domeBase = glassTop + cap.RimStuds
	ellipsoid(lot, "Cap", lot.at(0, domeBase, 0), Vector3.new(cap.DiameterStuds - cap.RimStuds * 2, cap.HeightStuds * 2, cap.DiameterStuds - cap.RimStuds * 2), cap.Color)
	Kit.ball(lot.at(0, domeBase + cap.HeightStuds + cap.FinialStuds * 0.3, 0), cap.FinialStuds, { Name = "Finial", Color = frame, Parent = lot.model })

	local lampSpec = spec.Lamp
	local lampAt = lot.at(0, (glassBottom + glassTop) / 2, 0)
	local lamp = Kit.group("LampHead", lot.model)
	lamp.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	local bulb = Kit.ball(lampAt, lampSpec.DiameterStuds, { Name = "Bulb", Color = lot.color("LampOff"), Decor = true, CastShadow = false, Parent = lamp })
	local light = Instance.new("PointLight")
	light.Name = "Light"
	light.Enabled = false
	light.Range = lampSpec.Range
	light.Brightness = lampSpec.Brightness
	light.Color = Kit.color(m.Lighting.Lamp.Color)
	light.Shadows = false
	light:SetAttribute("Range", lampSpec.Range)
	light:SetAttribute("Brightness", lampSpec.Brightness)
	light.Parent = bulb
	lamp.PrimaryPart = bulb
	lamp:AddTag("Lamp")

	local beamSpec = spec.Beam
	local beacon = Kit.group("Beacon", lot.model)
	beacon.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	local hub = Kit.part({ Name = "Hub", Size = Vector3.new(0.4, 0.4, 0.4), CFrame = lot.frame.Rotation + lampAt, Transparency = 1, Decor = true, CastShadow = false, Parent = beacon })
	local nearClear = m.Lighting.Beacon.NightTransparency
	local beamColor = Kit.color(lot.color(beamSpec.Color))
	for _, side in { -1, 1 } do
		local from = Instance.new("Attachment")
		from.Position = Vector3.xAxis * (side * lampSpec.DiameterStuds / 2)
		from.Parent = hub
		local to = Instance.new("Attachment")
		to.Position = Vector3.xAxis * (side * (lampSpec.DiameterStuds / 2 + beamSpec.LengthStuds))
		to.Parent = hub
		local ray = Instance.new("Beam")
		ray.Name = "Beam"
		ray.Attachment0 = from
		ray.Attachment1 = to
		ray.Width0 = beamSpec.StartStuds
		ray.Width1 = beamSpec.WidthStuds
		ray.FaceCamera = true
		ray.Segments = beamSpec.Segments
		ray.LightEmission = 1
		ray.LightInfluence = 0
		ray.Color = ColorSequence.new(beamColor)
		ray.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, nearClear),
			NumberSequenceKeypoint.new(beamSpec.FadeFrom, nearClear + (beamSpec.FadeTo - nearClear) / 2),
			NumberSequenceKeypoint.new(1, beamSpec.FadeTo),
		})
		ray.Enabled = false
		ray.Parent = hub
	end
	beacon.PrimaryPart = hub
	beacon:AddTag("Beacon")

	local shed = spec.Shed
	local sx, sz = shed.At[1], shed.At[2]
	local w, height, d = shed.Size[1], shed.Size[2], shed.Size[3]
	local wall = lot.color(shed.Wall)
	lot.box(sx - w / 2, sz - d / 2, sx + w / 2, sz + d / 2, base - plinth.SinkStuds, base + height, { Name = "Shed", Color = wall })
	local half = d / 2 + shed.OverhangStuds
	local rise = shed.RoofRiseStuds
	local slope = math.atan2(rise, half)
	local length = math.sqrt(half * half + rise * rise)
	local eave = base + height
	for _, side in { -1, 1 } do
		Kit.part({
			Name = "ShedRoof",
			Size = Vector3.new(w + shed.OverhangStuds * 2, shed.RoofStuds, length),
			CFrame = lot.frame * CFrame.new(sx, eave + rise / 2, sz + side * half / 2) * CFrame.Angles(side * slope, 0, 0),
			Color = lot.color(shed.Roof),
			Parent = lot.model,
		})
		Kit.wedge({
			Name = "Gable",
			Size = Vector3.new(w, rise, d / 2),
			CFrame = lot.frame * CFrame.new(sx, eave + rise / 2, sz + side * d / 4) * CFrame.Angles(0, if side > 0 then math.pi else 0, 0),
			Color = wall,
			Parent = lot.model,
		})
	end
	local sd = shed.Door
	lot.box(sx - sd[1] / 2, sz + d / 2, sx + sd[1] / 2, sz + d / 2 + sd[3], base, base + sd[2], { Name = "ShedDoor", Color = lot.color(shed.DoorColor) })
	local sw = shed.Window
	local pane = lot.box(sx + sw.X - sw.Size[1] / 2, sz + d / 2, sx + sw.X + sw.Size[1] / 2, sz + d / 2 + sd[3], base + sw.Sill, base + sw.Sill + sw.Size[2], { Name = "ShedWindow", Color = lot.color("WindowDay"), CastShadow = false })
	pane:AddTag("LitWindow")
	pane:SetAttribute("AlwaysLit", true)
	local lanternAt = lot.at(sx - sd[1] / 2 - shed.LanternStuds, base + sd[2] - shed.LanternStuds / 2, sz + d / 2 + shed.LanternStuds / 2)
	Kit.ball(lanternAt, shed.LanternStuds, { Name = "ShedLantern", Color = lot.color("WindowLit"), Decor = true, CastShadow = false, Tag = "NeonSign", Parent = lot.model })

	local rocks = spec.Rocks
	local rng = Random.new(rocks.Seed)
	local material = (Enum.Material :: any)[rocks.Material]
	local function clear(x: number, z: number, reach: number): boolean
		local bearing = math.deg(math.atan2(x, -z)) % 360
		for _, gap in rocks.Gaps do
			local off = math.abs((bearing - gap[1] + 180) % 360 - 180)
			if off < gap[2] then
				return false
			end
		end
		local keep = rocks.ShedKeepStuds + reach
		return math.abs(x - sx) > w / 2 + keep or math.abs(z - sz) > d / 2 + keep
	end
	local function boulder(index: number, ring: { number }, size: { number }, count: number)
		local angle = (index + rng:NextNumber(-0.35, 0.35)) / count * 2 * math.pi
		local radius = rng:NextNumber(ring[1], ring[2])
		local x, z = math.sin(angle) * radius, -math.cos(angle) * radius
		local across = rng:NextNumber(size[1], size[2])
		if not clear(x, z, across / 2) then
			return
		end
		-- Faceted and tilted, never smooth ovals: round stones on a rock read as a nest of eggs.
		local dims = Vector3.new(across * rng:NextNumber(1, 1.5), across * rocks.Squash, across * rng:NextNumber(0.8, 1.2))
		local tilt = math.rad(rocks.TiltDeg)
		Kit.part({
			Name = "Boulder",
			Size = dims,
			CFrame = lot.frame
				* CFrame.new(x, base - dims.Y * rocks.SinkShare, z)
				* CFrame.Angles(0, rng:NextNumber(0, 2 * math.pi), 0)
				* CFrame.Angles(rng:NextNumber(-tilt, tilt), 0, rng:NextNumber(-tilt, tilt)),
			Color = lot.color(rocks.Colors[index % #rocks.Colors + 1]),
			Material = material,
			Parent = lot.model,
		})
	end
	for index = 1, rocks.Count do
		boulder(index, rocks.Ring, rocks.Size, rocks.Count)
	end
	for index = 1, rocks.Inner do
		boulder(index, rocks.InnerRing, rocks.InnerSize, rocks.Inner)
	end
end

-- Ferry Terminal: the ticket hall on the quay, bollards along the edge, a gangway to the ferry moored alongside with its mooring lines.
function Custom.ferry(lot: Lot, helpers: Helpers)
	helpers.shell(lot)
	local m, spec, Kit = lot.m, lot.spec, lot.m.Kit
	local base = lot.top
	local f = spec.Ferry
	local half, beam = f.LengthStuds / 2, f.BeamStuds / 2
	local fz = f.Z
	local bowFoot = half - f.BowStuds
	local waterline = m.World.WaterY + f.WaterlineLiftStuds
	local stripeBottom = f.DeckY - f.StripeStuds
	-- The hull in three layers: the red bottom, the white sides, the stripe under the deck edge. Each layer is a box aft and a pointed bow.
	for _, layer in { { f.BottomY, waterline, f.Bottom }, { waterline, stripeBottom, f.Hull }, { stripeBottom, f.DeckY, f.Stripe } } do
		local y0, y1, color = layer[1], layer[2], layer[3]
		lot.box(-half, fz - beam, bowFoot, fz + beam, y0, y1, { Name = "Hull", Color = lot.color(color) })
		Kit.triangle(lot.at(half, (y0 + y1) / 2, fz), lot.at(bowFoot, (y0 + y1) / 2, fz), beam, y1 - y0, { Name = "Bow", Color = lot.color(color), Parent = lot.model })
	end
	lot.box(-half, fz - beam, bowFoot, fz + beam, f.DeckY, f.DeckY + 0.1, { Name = "Deck", Color = lot.color(f.Deck), Material = Enum.Material.WoodPlanks })
	Kit.triangle(lot.at(half, f.DeckY + 0.05, fz), lot.at(bowFoot, f.DeckY + 0.05, fz), beam, 0.1, { Name = "Deck", Color = lot.color(f.Deck), Material = Enum.Material.WoodPlanks, Parent = lot.model })

	local cabin = f.Cabin
	local cs = cabin.Size
	local cx0, cx1 = cabin.X - cs[1] / 2, cabin.X + cs[1] / 2
	local cz0, cz1 = fz - cs[3] / 2, fz + cs[3] / 2
	local deckTop = f.DeckY + 0.1
	local cabinTop = deckTop + cs[2]
	lot.box(cx0, cz0, cx1, cz1, deckTop, cabinTop, { Name = "Cabin", Color = lot.color(cabin.Color) })
	local o = cabin.OverhangStuds
	lot.box(cx0 - o, cz0 - o, cx1 + o, cz1 + o, cabinTop, cabinTop + cabin.RoofStuds, { Name = "CabinRoof", Color = lot.color(cabin.Roof) })
	local ww = cabin.WindowStuds
	local count = math.floor((cs[1] - cabin.WindowEveryStuds) / cabin.WindowEveryStuds) + 1
	local start = cabin.X - (count - 1) * cabin.WindowEveryStuds / 2
	for index = 0, count - 1 do
		local wx = start + index * cabin.WindowEveryStuds
		for _, side in { -1, 1 } do
			local face = if side < 0 then cz0 else cz1
			local pane = lot.box(wx - ww[1] / 2, face - 0.1, wx + ww[1] / 2, face + 0.1, deckTop + cabin.WindowSillStuds, deckTop + cabin.WindowSillStuds + ww[2], { Name = "Window", Color = lot.color("WindowDay"), CastShadow = false })
			pane:AddTag("LitWindow")
		end
	end
	local bridge = f.Bridge
	local bs = bridge.Size
	local roofTop = cabinTop + cabin.RoofStuds
	lot.box(bridge.X - bs[1] / 2, fz - bs[3] / 2, bridge.X + bs[1] / 2, fz + bs[3] / 2, roofTop, roofTop + bs[2], { Name = "Bridge", Color = lot.color(bridge.Color) })
	lot.box(bridge.X - bs[1] / 2, fz - bs[3] / 2, bridge.X + bs[1] / 2, fz + bs[3] / 2, roofTop + bs[2], roofTop + bs[2] + cabin.RoofStuds, { Name = "BridgeRoof", Color = lot.color(cabin.Roof) })
	local bridgeFront = bridge.X + bs[1] / 2
	local glass = lot.box(bridgeFront - 0.1, fz - bs[3] / 2 + 0.8, bridgeFront + 0.1, fz + bs[3] / 2 - 0.8, roofTop + bs[2] - 0.8 - bridge.WindowStuds, roofTop + bs[2] - 0.8, { Name = "BridgeWindow", Color = lot.color("WindowDay"), CastShadow = false })
	glass:AddTag("LitWindow")
	local funnel = f.Funnel
	local funnelFoot = lot.at(funnel.X, roofTop, fz)
	Kit.column(funnelFoot, funnel.HeightStuds, funnel.DiameterStuds, { Name = "Funnel", Color = lot.color(funnel.Color), Parent = lot.model })
	Kit.column(funnelFoot + UP * (funnel.HeightStuds - funnel.BandStuds * 2), funnel.BandStuds, funnel.DiameterStuds + 0.1, { Name = "FunnelBand", Color = lot.color(funnel.Band), Decor = true, CastShadow = false, Parent = lot.model })
	local bsz = f.BoatStuds
	for _, boat in f.Boats do
		for _, side in { -1, 1 } do
			local bz = fz + side * (cs[3] / 2 - bsz[3] / 2)
			ellipsoid(lot, "Lifeboat", lot.at(boat[1], roofTop + bsz[2] / 2, bz), Vector3.new(bsz[1], bsz[2], bsz[3]), boat[2])
		end
	end

	-- The deck rail, open where the gangway lands.
	local rail = f.RailStuds
	local railColor = lot.color(f.Rail)
	local inset = f.RailInsetStuds
	local railY = deckTop + rail[2]
	local gw = spec.Gangway
	local function railRun(ax: number, az: number, bx: number, bz: number)
		Kit.rod(lot.at(ax, railY, az), lot.at(bx, railY, bz), rail[1], { Name = "Rail", Color = railColor, Decor = true, Parent = lot.model })
		local length = math.sqrt((bx - ax) ^ 2 + (bz - az) ^ 2)
		local posts = math.max(1, math.round(length / f.RailPostEveryStuds))
		for index = 0, posts do
			local s = index / posts
			Kit.column(lot.at(ax + (bx - ax) * s, deckTop, az + (bz - az) * s), rail[2], rail[1], { Name = "RailPost", Color = railColor, Decor = true, CastShadow = false, Parent = lot.model })
		end
	end
	local nearZ, farZ = fz - beam + inset, fz + beam - inset
	local tipX = half - inset * 2
	railRun(-half + inset, nearZ, gw.X - gw.WidthStuds / 2, nearZ)
	railRun(gw.X + gw.WidthStuds / 2, nearZ, bowFoot, nearZ)
	railRun(-half + inset, farZ, bowFoot, farZ)
	railRun(bowFoot, nearZ, tipX, fz)
	railRun(bowFoot, farZ, tipX, fz)
	railRun(-half + inset, nearZ, -half + inset, farZ)
	local fender = f.FenderStuds
	for index = 1, f.Fenders do
		local x = -half + index * f.LengthStuds / (f.Fenders + 1)
		Kit.column(lot.at(x, f.DeckY - fender[2] - 0.6, fz - beam - fender[1] / 2), fender[2], fender[1], { Name = "Fender", Color = lot.color(f.FenderColor), Parent = lot.model })
	end

	local gwz1 = fz - beam
	local gwy0, gwy1 = base, deckTop
	local gx0, gx1 = gw.X - gw.WidthStuds / 2, gw.X + gw.WidthStuds / 2
	local a = Vector3.new(gw.X, gwy0, gw.FromZ)
	local b = Vector3.new(gw.X, gwy1, gwz1)
	Kit.part({
		Name = "Gangway",
		Size = Vector3.new(gw.WidthStuds, gw.ThicknessStuds, (b - a).Magnitude),
		CFrame = lot.frame * CFrame.lookAt((a + b) / 2, b) * CFrame.new(0, -gw.ThicknessStuds / 2, 0),
		Color = lot.color(gw.Deck),
		Material = Enum.Material.WoodPlanks,
		Parent = lot.model,
	})
	local gwColor = lot.color(gw.Color)
	for _, x in { gx0, gx1 } do
		Kit.rod(lot.at(x, gwy0 + gw.RailHeightStuds, gw.FromZ), lot.at(x, gwy1 + gw.RailHeightStuds, gwz1), gw.RailStuds, { Name = "GangwayRail", Color = gwColor, Decor = true, Parent = lot.model })
		local length = gwz1 - gw.FromZ
		local posts = math.max(1, math.round(length / gw.PostEveryStuds))
		for index = 0, posts do
			local s = index / posts
			Kit.column(lot.at(x, gwy0 + (gwy1 - gwy0) * s, gw.FromZ + length * s), gw.RailHeightStuds, gw.RailStuds, { Name = "GangwayPost", Color = gwColor, Decor = true, CastShadow = false, Parent = lot.model })
		end
	end

	local bollard = spec.Bollard
	local bz = spec.QuayZ - bollard.InsetStuds
	local ropeColor = lot.color(f.Rope)
	for index, x in spec.Bollards do
		local foot = lot.at(x, base, bz)
		Kit.column(foot, bollard.HeightStuds, bollard.DiameterStuds, { Name = "Bollard", Color = lot.color(bollard.Color), Parent = lot.model })
		Kit.ball(foot + UP * bollard.HeightStuds, bollard.DiameterStuds * 1.2, { Name = "BollardCap", Color = lot.color(bollard.Color), Decor = true, Parent = lot.model })
		if index == 1 or index == #spec.Bollards then
			local target = math.clamp(x + (if index == 1 then -1 else 1) * bollard.InsetStuds * 4, -half + inset, bowFoot)
			Kit.rod(foot + UP * (bollard.HeightStuds * 0.7), lot.at(target, railY, nearZ), f.RopeStuds, { Name = "MooringLine", Color = ropeColor, Decor = true, CastShadow = false, Parent = lot.model })
		end
	end
end

-- A harbor yard: paving over the lawn, container stacks, trailers in painted bays, light masts, and on the quay a painted edge line with bollards.
function Custom.yard(lot: Lot, _helpers: Helpers)
	local m, spec, Kit = lot.m, lot.spec, lot.m.Kit
	local props = m.World.ParkProps
	local top = (lot.row.Y or 0) + m.World.GroundY + props.PavingLiftStuds
	lot.top = top
	lot.model.PrimaryPart = lot.box(-lot.hw, -lot.hd, lot.hw, lot.hd, top - props.PavingThicknessStuds, top, { Name = "Paving", Color = lot.color(spec.Paving), CastShadow = false })
	local c = props.Container
	local random = Random.new(spec.Seed)
	local function pick(): string
		return lot.color(c.Colors[random:NextInteger(1, #c.Colors)])
	end
	local function standing(x: number, y: number, z: number, deg: number): CFrame
		return lot.frame * CFrame.new(x, y, z) * CFrame.Angles(0, -math.rad(deg), 0)
	end
	for _, row in spec.Stacks or {} do
		for tier = 0, row[4] - 1 do
			m.Props.container(m, lot.model, standing(row[1], top + tier * c.SizeStuds[2], row[2], row[3]), pick())
		end
	end
	local bays = spec.Bays
	for _, row in spec.Trailers or {} do
		local frame = standing(row[1], top, row[2], row[3])
		m.Props.trailer(m, lot.model, frame, pick())
		for _, side in { -1, 1 } do
			Kit.part({
				Name = "BayLine",
				Size = Vector3.new(bays.LengthStuds, 0.04, bays.LineStuds),
				CFrame = frame * CFrame.new(0, 0.02, side * bays.HalfWidthStuds),
				Color = lot.color(bays.Color),
				Decor = true,
				CastShadow = false,
				Parent = lot.model,
			})
		end
	end
	for index, row in spec.Masts or {} do
		m.Props.lamp(m, lot.kit, `Mast{index}`, lot.at(row[1], top, row[2]), row[3], lot.model)
	end
	local edge = spec.Edge
	if edge then
		lot.box(edge.X - edge.LineStuds / 2, -lot.hd, edge.X + edge.LineStuds / 2, lot.hd, top, top + 0.04, { Name = "EdgeLine", Color = lot.color(edge.Color), Decor = true, CastShadow = false })
		local b = edge.Bollard
		local z = -lot.hd + edge.BollardEveryStuds / 2
		while z < lot.hd do
			local kept = false
			for _, range in edge.Keep do
				kept = kept or (z >= range[1] and z <= range[2])
			end
			if not kept then
				local foot = lot.at(edge.BollardX, top, z)
				Kit.column(foot, b.HeightStuds, b.DiameterStuds, { Name = "Bollard", Color = lot.color(b.Color), Parent = lot.model })
				Kit.ball(foot + UP * b.HeightStuds, b.DiameterStuds * 1.2, { Name = "BollardCap", Color = lot.color(b.Color), Decor = true, Parent = lot.model })
			end
			z += edge.BollardEveryStuds
		end
	end
end

-- Westside helpers shared by the lots below.

-- A box placed in a prop's own frame.
local function framed(lot: Lot, parent: Instance, frame: CFrame, name: string, size: Vector3, at: Vector3, color: string, extra: { [string]: any }?): Part
	local props: { [string]: any } = { Name = name, Size = size, CFrame = frame * CFrame.new(at), Color = lot.color(color), Parent = parent }
	for key, value in extra or {} do
		props[key] = value
	end
	return lot.m.Kit.part(props)
end

-- Gravel paths with their edging, laid on the ground.
local function gravel(lot: Lot, rects: { { number } }, path: any, ground: number)
	local e = path.EdgeStuds
	for _, rect in rects do
		lot.box(rect[1] - e, rect[2] - e, rect[3] + e, rect[4] + e, ground - path.ThicknessStuds, ground + path.LiftStuds, { Name = "PathEdge", Color = lot.color(path.Edge), CastShadow = false })
		lot.box(rect[1], rect[2], rect[3], rect[4], ground - path.ThicknessStuds, ground + path.LiftStuds + path.StepStuds, { Name = "Path", Color = lot.color(path.Color), Material = Enum.Material.Pebble, CastShadow = false })
	end
end

-- Picnic tables (with an umbrella when the row names a color), flower beds and lanterns from the spec.
local function furnish(lot: Lot, base: number)
	local m, spec = lot.m, lot.spec
	for _, row in spec.PicnicTables or {} do
		m.Props.picnicTable(m, lot.model, lot.frame * CFrame.new(row[1], base, row[2]) * CFrame.Angles(0, -math.rad(row[3]), 0))
		if row[4] then
			m.Props.umbrella(m, lot.model, lot.at(row[1], base, row[2]), lot.color(row[4]))
		end
	end
	for index, spot in spec.FlowerBeds or {} do
		m.Props.flowerBed(m, lot.model, lot.at(spot[1], base, spot[2]), #lot.id * 17 + index)
	end
	for _, spot in spec.Lanterns or {} do
		m.Props.lantern(m, lot.model, lot.at(spot[1], base, spot[2]))
	end
end

-- A painted line on the ground along a circle or an arc (angles from +z toward +x), as short straight pieces.
local function ringLine(lot: Lot, cx: number, cz: number, radius: number, y: number, line: { number }, color: string, segments: number, from: number?, to: number?)
	local a0, a1 = from or 0, to or 2 * math.pi
	local step = (a1 - a0) / segments
	local chord = 2 * radius * math.tan(math.abs(step) / 2) + line[1] * 0.5
	for index = 0, segments - 1 do
		local a = a0 + (index + 0.5) * step
		lot.m.Kit.part({
			Name = "Line",
			Size = Vector3.new(chord, line[2], line[1]),
			CFrame = lot.frame * CFrame.new(cx + math.sin(a) * radius, y + line[2] / 2, cz + math.cos(a) * radius) * CFrame.Angles(0, a, 0),
			Color = color,
			Decor = true,
			CastShadow = false,
			Parent = lot.model,
		})
	end
end

-- A painted rectangle outline, its lines inside the rectangle.
local function outline(lot: Lot, x0: number, z0: number, x1: number, z1: number, y: number, line: { number }, color: string)
	local w, h = line[1], line[2]
	for _, rect in { { x0, z0, x1, z0 + w }, { x0, z1 - w, x1, z1 }, { x0, z0 + w, x0 + w, z1 - w }, { x1 - w, z0 + w, x1, z1 - w } } do
		lot.box(rect[1], rect[2], rect[3], rect[4], y, y + h, { Name = "Line", Color = color, Decor = true, CastShadow = false })
	end
end

-- A mesh fence along a rectangle, with openings: f.Front and f.Back list x, width of each gate on the -z and +z sides.
local function fence(lot: Lot, f: any, base: number)
	local Kit = lot.m.Kit
	local fenceColor, meshColor = lot.color(f.Color), lot.color(f.Mesh)
	local meshMaterial = (Enum.Material :: any)[f.Material]
	local function run(ax: number, az: number, bx: number, bz: number)
		local length = math.max(math.abs(bx - ax), math.abs(bz - az))
		if length < 0.5 then
			return
		end
		local posts = math.max(1, math.round(length / f.PostEveryStuds))
		for index = 0, posts do
			local s = index / posts
			Kit.column(lot.at(ax + (bx - ax) * s, base, az + (bz - az) * s), f.HeightStuds, f.PostStuds, { Name = "FencePost", Color = fenceColor, Parent = lot.model })
		end
		local mid = base + f.HeightStuds / 2
		Kit.beam(lot.at(ax, mid, az), lot.at(bx, mid, bz), f.MeshStuds, f.HeightStuds, { Name = "FenceMesh", Color = meshColor, Material = meshMaterial, Transparency = f.MeshTransparency, CastShadow = false, Parent = lot.model })
		Kit.rod(lot.at(ax, base + f.HeightStuds, az), lot.at(bx, base + f.HeightStuds, bz), f.PostStuds, { Name = "FenceRail", Color = fenceColor, Decor = true, CastShadow = false, Parent = lot.model })
	end
	local x0, z0, x1, z1 = f.Rect[1], f.Rect[2], f.Rect[3], f.Rect[4]
	for _, side in { { z0, f.Front }, { z1, f.Back } } do
		local cuts = {}
		for _, gate in side[2] or {} do
			table.insert(cuts, { gate[1] - gate[2] / 2, gate[1] + gate[2] / 2 })
		end
		for _, piece in lot.m.Layout.subtract(x0, x1, cuts) do
			run(piece[1], side[1], piece[2], side[1])
		end
	end
	run(x0, z0, x0, z1)
	run(x1, z0, x1, z1)
end

-- Shop rows: one small shell per shop along the front, then lanterns and benches on the forecourt, bins and trees behind.
function Custom.row(lot: Lot, helpers: Helpers)
	local m, spec = lot.m, lot.spec
	local r = m.City.Row
	local depth = spec.DepthStuds or r.DepthStuds
	local z0 = spec.FrontZ
	local z1 = z0 + depth
	local x = spec.FromX
	local centers: { number } = {}
	local gaps: { number } = {}
	for index, shop in spec.Shops do
		local width, trim = shop[1], shop[3]
		local x0, x1 = x, x + width
		local cx = (x0 + x1) / 2
		local doorLeft = index % 2 == 0
		local door = x0 + width * (if doorLeft then 1 - r.DoorShare else r.DoorShare)
		local counterX = if doorLeft then cx + width / 4 else cx - width / 4
		local shelf, counter, goods = r.Shelf, r.Counter, r.Goods
		local shelfZ = z1 - 1 - shelf[3] / 2
		local furniture: { any } = {
			{ "box", { cx, 0, shelfZ }, { width * shelf[1], shelf[2], shelf[3] }, "Wood", { Name = "Shelf" } },
			{ "box", { counterX, 0, z0 + r.CounterAtStuds }, { counter[1], counter[2], counter[3] }, "Wood", { Name = "Counter" } },
			{ "box", { counterX, counter[2], z0 + r.CounterAtStuds }, { counter[1] + 0.4, 0.3, counter[3] + 0.4 }, trim, { Name = "CounterTop" } },
		}
		for level = 1, r.ShelfLevels do
			local color = if level == 1 then trim else r.GoodsColors[(index + level) % #r.GoodsColors + 1]
			table.insert(furniture, { "box", { cx, level * shelf[2] / (r.ShelfLevels + 1) - goods[1] / 2, shelfZ - shelf[3] / 2 - goods[2] / 2 }, { width * shelf[1] - 1, goods[1], goods[2] }, color, { Name = "Goods", Decor = true, Shadow = false } })
		end
		local inset = r.AwningInsetStuds
		lot.spec = {
			Body = { x0, z0, x1, z1 },
			Floors = shop[4],
			Wall = shop[2],
			Trim = trim,
			Glass = { x0 + r.GlassInsetStuds, x1 - r.GlassInsetStuds },
			Door = { door, r.DoorStuds },
			Sign = { width * r.SignShare, r.SignStuds },
			SignX = cx,
			SignBottomStuds = r.SignBottomStuds,
			SignText = shop[5],
			Awning = if shop.Awning == false then nil else { x0 + inset, x1 - inset },
			RoofUnits = { { cx, z0 + depth * r.RoofUnitShare, r.RoofUnit[1], r.RoofUnit[2], r.RoofUnit[3] } },
			Furniture = furniture,
		}
		helpers.shell(lot)
		lot.spec = spec
		table.insert(centers, cx)
		if index < #spec.Shops then
			table.insert(gaps, x1 + r.GapStuds / 2)
		end
		x = x1 + r.GapStuds
	end
	local base = lot.top
	for index, gx in gaps do
		if index % 2 == 1 then
			m.Props.lantern(m, lot.model, lot.at(gx, base, z0 - r.LanternOutStuds))
		end
	end
	for index, cx in centers do
		if index % 2 == 0 then
			m.Props.bench(m, lot.model, lot.frame * CFrame.new(cx, base, z0 - r.BenchOutStuds))
		else
			m.Props.bin(m, lot.model, lot.at(cx + 3, base, z1 + r.BinBackStuds))
		end
	end
	local ground = (lot.row.Y or 0) + m.World.GroundY
	local yard = lot.hd - z1
	if yard >= r.TreeMinYardStuds then
		local seed = 0
		local tx = -lot.hw + r.TreeEveryStuds / 2
		while tx < lot.hw do
			seed += 1
			m.Props.tree(m, lot.model, lot.at(tx, ground, z1 + yard / 2), #lot.id * 13 + seed)
			tx += r.TreeEveryStuds
		end
	end
end

-- One market stall in its own frame (counter toward -z): counter and top, back table, posts, a striped awning with a flap, crates heaped with goods.
-- Style "slope" pitches one awning from the back down over the counter; "tent" peaks it over the middle, so neighbors differ in outline.
local function stall(lot: Lot, frame: CFrame, s: any, awning: string, goods: { string }, random: Random, style: string)
	local Kit = lot.m.Kit
	local model = Kit.group("Stall", lot.model)
	local w, d = s.WidthStuds, s.DepthStuds
	local front, back = -d / 2, d / 2
	local c = s.CounterStuds
	framed(lot, model, frame, "Counter", Vector3.new(w, c[1], c[2]), Vector3.new(0, c[1] / 2, front + c[2] / 2), "Wood")
	framed(lot, model, frame, "CounterTop", Vector3.new(w + 0.3, s.TopStuds, c[2] + 0.3), Vector3.new(0, c[1] + s.TopStuds / 2, front + c[2] / 2), "BuildingWhite")
	local band = framed(lot, model, frame, "CounterBand", Vector3.new(w + 0.1, s.BandStuds, 0.1), Vector3.new(0, c[1] - s.BandStuds, front - 0.05), "BuildingWhite", { Decor = true, CastShadow = false })
	band.Color = Kit.color(awning)
	local shelf = s.ShelfStuds
	framed(lot, model, frame, "BackTable", Vector3.new(w, shelf[1], shelf[2]), Vector3.new(0, shelf[1] / 2, back - shelf[2] / 2), "Wood")
	local white = lot.color("BuildingWhite")
	local panels: { { Vector3 } } = {}
	local b: Vector3
	local function heightAt(z: number): number
		for _, panel in panels do
			local from, to = panel[1], panel[2]
			if (z - from.Z) * (to.Z - from.Z) >= 0 then
				return from.Y + (to.Y - from.Y) * (z - from.Z) / (to.Z - from.Z)
			end
		end
		return s.Low
	end
	if style == "tent" then
		local ridge = Vector3.new(0, s.High + s.PeakStuds, 0)
		b = Vector3.new(0, s.Low, front - s.ReachStuds)
		table.insert(panels, { ridge, b })
		table.insert(panels, { ridge, Vector3.new(0, s.Low, back + s.ReachStuds) })
	else
		local a = Vector3.new(0, s.High, back)
		local drop = (s.High - s.Low) / d
		b = Vector3.new(0, s.Low - drop * s.ReachStuds, front - s.ReachStuds)
		table.insert(panels, { a, b })
	end
	for _, px in { -w / 2 + s.PostStuds / 2, w / 2 - s.PostStuds / 2 } do
		for _, pz in { front + s.PostStuds / 2, back - s.PostStuds / 2 } do
			Kit.column((frame * CFrame.new(px, 0, pz)).Position, heightAt(pz), s.PostStuds, { Name = "Post", Color = white, Parent = model })
		end
	end
	local stripes = math.max(1, math.round(w / s.StripeStuds))
	local each = w / stripes
	for _, panel in panels do
		local from, to = panel[1], panel[2]
		local tilt = CFrame.lookAt((from + to) / 2, to)
		for stripe = 1, stripes do
			Kit.part({
				Name = "Awning",
				Size = Vector3.new(each, s.AwningStuds, (to - from).Magnitude),
				CFrame = frame * CFrame.new(-w / 2 + (stripe - 0.5) * each, 0, 0) * tilt,
				Color = if stripe % 2 == 1 then awning else white,
				Parent = model,
			})
		end
	end
	local flap = framed(lot, model, frame, "Flap", Vector3.new(w, s.FlapStuds, 0.12), Vector3.new(0, b.Y - s.FlapStuds / 2, b.Z), "BuildingWhite", { Decor = true, CastShadow = false })
	flap.Color = Kit.color(awning)
	-- Unlit stalls read as a closed lot at night (Phase 7, Westside).
	local lamp = s.Lamp
	if lamp then
		local roofY = heightAt(front + 0.6)
		local hookY = roofY - lamp.DropStuds
		Kit.rod((frame * CFrame.new(0, roofY, front + 0.6)).Position, (frame * CFrame.new(0, hookY, front + 0.6)).Position, 0.1, { Name = "LampCord", Color = lot.color("MetalDark"), Decor = true, CastShadow = false, Parent = model })
		-- A Lamp, not a sign: the night market read flat with glowing bulbs alone (G7.4 round 3); WorldFx gives the nearest real light and the rest a pool.
		local holder = Instance.new("Model")
		holder.Name = "StallLamp"
		local bulb = Kit.ball((frame * CFrame.new(0, hookY - lamp.BulbStuds / 2, front + 0.6)).Position, lamp.BulbStuds, { Name = "Bulb", Color = lot.color(lamp.Color), Decor = true, CastShadow = false, Parent = holder })
		local light = Instance.new("PointLight")
		light.Name = "Light"
		light.Enabled = false
		light.Shadows = false
		light:SetAttribute("Range", lamp.Range)
		light:SetAttribute("Brightness", lamp.Brightness)
		light.Parent = bulb
		holder.PrimaryPart = bulb
		holder:AddTag("Lamp")
		holder.Parent = model
	end
	local crate, heap = s.CrateStuds, s.HeapStuds
	local function crates(count: number, y: number, z: number)
		for index = 1, count do
			local cx = -w / 2 + (index - 0.5) * w / count
			framed(lot, model, frame, "Crate", Vector3.new(crate[1], crate[2], crate[3]), Vector3.new(cx, y + crate[2] / 2, z), "Wood", { Decor = true })
			local mound = Kit.part({
				Name = "Goods",
				Size = Vector3.new(heap[1], heap[2], heap[3]),
				CFrame = frame * CFrame.new(cx, y + crate[2], z),
				Color = lot.color(goods[random:NextInteger(1, #goods)]),
				Decor = true,
				CastShadow = false,
				Parent = model,
			})
			local mesh = Instance.new("SpecialMesh")
			mesh.MeshType = Enum.MeshType.Sphere
			mesh.Parent = mound
		end
	end
	crates(s.Crates, c[1] + s.TopStuds, front + c[2] / 2)
	crates(s.BackCrates, shelf[1], back - shelf[2] / 2)
end

-- Westside Market: stall lines, festoon lights over the aisles, arches with the name, a seating plaza and the grill.
function Custom.market(lot: Lot, _helpers: Helpers)
	local spec, Kit = lot.spec, lot.m.Kit
	local base = lot.top
	local random = Random.new(spec.Seed)
	pavingGrid(lot, spec.PavingGrid)
	for _, line in spec.Lines do
		for _, z in spec.StallZ do
			local frame = lot.frame * CFrame.new(line.X, base, z) * CFrame.Angles(0, -math.rad(line.Deg), 0)
			stall(lot, frame, spec.Stall, lot.color(spec.Awnings[random:NextInteger(1, #spec.Awnings)]), spec.Goods, random, spec.Stall.Styles[random:NextInteger(1, #spec.Stall.Styles)])
		end
	end

	-- Carts and barrels on the strips outside the stall lines: bare paving there read as an empty lot (G7.4 round 2).
	local cart = spec.Cart
	for _, row in spec.Carts do
		local frame = turned(lot, row[1], row[2], row[3])
		local model = Kit.group("Cart", lot.model)
		local body = cart.BodyStuds
		framed(lot, model, frame, "CartBody", Vector3.new(body[1], body[2], body[3]), Vector3.new(0, cart.LiftStuds + body[2] / 2, 0), "Wood")
		framed(lot, model, frame, "CartBand", Vector3.new(body[1] + 0.1, cart.BandStuds, body[3] + 0.1), Vector3.new(0, cart.LiftStuds + body[2] - cart.BandStuds / 2, 0), row[4], { Decor = true, CastShadow = false })
		for _, side in { -1, 1 } do
			for _, ends in { -1, 1 } do
				local rim = frame * Vector3.new(side * body[1] * 0.3, cart.WheelStuds / 2, ends * body[3] / 2)
				Kit.rod(rim, rim - frame.LookVector * ends * 0.35, cart.WheelStuds, { Name = "CartWheel", Color = lot.color("MetalDark"), Decor = true, Parent = model })
			end
		end
		local handle = frame * Vector3.new(body[1] / 2 + cart.HandleStuds, cart.LiftStuds + body[2], 0)
		Kit.rod(frame * Vector3.new(body[1] / 2, cart.LiftStuds + body[2] * 0.6, 0), handle, 0.25, { Name = "CartHandle", Color = lot.color("MetalDark"), Decor = true, Parent = model })
		local heaps = cart.Heaps
		for index = 1, heaps do
			local mound = framed(lot, model, frame, "Goods", Vector3.new(body[1] / heaps * 0.9, cart.HeapStuds, body[3] * 0.8), Vector3.new(-body[1] / 2 + (index - 0.5) * body[1] / heaps, cart.LiftStuds + body[2], 0), spec.Goods[random:NextInteger(1, #spec.Goods)], { Decor = true, CastShadow = false })
			local mesh = Instance.new("SpecialMesh")
			mesh.MeshType = Enum.MeshType.Sphere
			mesh.Parent = mound
		end
		lot.m.Props.umbrella(lot.m, model, lot.at(row[1], base, row[2]), lot.color(row[4]))
	end
	local barrel = spec.Barrel
	for _, spot in spec.Barrels do
		for index, offset in barrel.Cluster do
			Kit.column(lot.at(spot[1] + offset[1], base, spot[2] + offset[2]), barrel.HeightStuds, barrel.DiameterStuds, {
				Name = "Barrel",
				Color = lot.color(barrel.Colors[(index + #spec.Barrels) % #barrel.Colors + 1]),
				Parent = lot.model,
			})
		end
	end

	local gate = spec.Gateway
	local gateColor = lot.color(gate.Color)
	local tower = gate.TowerStuds
	for _, side in { -1, 1 } do
		local x = side * gate.HalfStuds
		lot.box(x - tower[1] / 2, gate.Z - tower[1] / 2, x + tower[1] / 2, gate.Z + tower[1] / 2, base, base + tower[2], { Name = "GateTower", Color = gateColor })
		lot.box(x - tower[1] / 2 - 0.4, gate.Z - tower[1] / 2 - 0.4, x + tower[1] / 2 + 0.4, gate.Z + tower[1] / 2 + 0.4, base + tower[2], base + tower[2] + 1, { Name = "GateCap", Color = lot.color(gate.Cap) })
		Kit.ball(lot.at(x, base + tower[2] + 1 + gate.FinialStuds * 0.4, gate.Z), gate.FinialStuds, { Name = "GateFinial", Color = lot.color(gate.Cap), Decor = true, Parent = lot.model })
		-- Unlit towers read as plain boxes at night (G7.4 round 4).
		if gate.Uplight then
			for _, face in { -1, 1 } do
				lot.m.Props.uplight(lot.m, lot.model, lot.at(x, base, gate.Z + face * (tower[1] / 2 + gate.Uplight.OutStuds)), gate.Uplight)
			end
		end
	end
	local beamTop = gate.BeamY + gate.BeamStuds[2]
	lot.box(-gate.HalfStuds, gate.Z - gate.BeamStuds[1] / 2, gate.HalfStuds, gate.Z + gate.BeamStuds[1] / 2, base + gate.BeamY, base + beamTop, { Name = "GateBeam", Color = gateColor })
	local gs = gate.SignStuds
	lot.shapes({
		{ "box", { 0, beamTop, gate.Z }, gs, "SignBoard", { Name = "GateSign", Tag = "NeonSign", Label = "SignText" } },
		{ "box", { 0, beamTop + gs[2], gate.Z }, { gs[1], gate.LightBarStuds, gs[3] * 0.6 }, gate.LightBar, { Name = "GateLightBar", Tag = "NeonSign", Decor = true, Shadow = false } },
	}, base)

	local g = spec.Strings
	local poleColor, wireColor = lot.color(g.Pole), lot.color(g.Wire)
	for _, span in g.X do
		for _, z in g.Z do
			local a, b = lot.at(span[1], base, z), lot.at(span[2], base, z)
			for _, foot in { a, b } do
				Kit.column(foot, g.PoleStuds[2], g.PoleStuds[1], { Name = "LightPole", Color = poleColor, Decor = true, CastShadow = false, Parent = lot.model })
			end
			local function hang(t: number): Vector3
				return a:Lerp(b, t) + UP * (g.Y - g.SagStuds * (1 - math.abs(2 * t - 1)))
			end
			Kit.rod(hang(0), hang(0.5), g.WireStuds, { Name = "Wire", Color = wireColor, Decor = true, CastShadow = false, Parent = lot.model })
			Kit.rod(hang(0.5), hang(1), g.WireStuds, { Name = "Wire", Color = wireColor, Decor = true, CastShadow = false, Parent = lot.model })
			local count = math.floor((b - a).Magnitude / g.EveryStuds)
			for index = 1, count - 1 do
				Kit.ball(hang(index / count) - UP * (g.BulbStuds * 0.6), g.BulbStuds, {
					Name = "Bulb",
					Color = lot.color(g.Bulbs[index % #g.Bulbs + 1]),
					Tag = "NeonSign",
					Decor = true,
					CastShadow = false,
					Parent = lot.model,
				})
			end
		end
	end

	local arch = spec.Arches
	local archColor = lot.color(arch.Color)
	local beam, sign = arch.BeamStuds, arch.SignStuds
	for _, ax in arch.X do
		for _, az in arch.Z do
			for _, side in { -1, 1 } do
				local foot = lot.at(ax + side * arch.HalfStuds, base, az)
				Kit.column(foot, arch.HeightStuds, arch.PostStuds, { Name = "ArchPost", Color = archColor, Parent = lot.model })
				Kit.ball(foot + UP * (arch.HeightStuds + arch.PostStuds * 0.4), arch.PostStuds * 1.6, { Name = "ArchFinial", Color = lot.color(arch.Finial), Decor = true, Parent = lot.model })
			end
			local beamTop = arch.HeightStuds
			lot.box(ax - arch.HalfStuds - arch.PostStuds, az - beam[1] / 2, ax + arch.HalfStuds + arch.PostStuds, az + beam[1] / 2, base + beamTop - beam[2], base + beamTop, { Name = "ArchBeam", Color = archColor })
			local signBottom = beamTop - beam[2] - arch.DropStuds - sign[2]
			lot.shapes({ { "box", { ax, signBottom, az }, sign, "SignBoard", { Name = "ArchSign", Tag = "NeonSign", Label = "SignText" } } }, base)
			for _, side in { -1, 1 } do
				local hx = ax + side * sign[1] * 0.35
				Kit.rod(lot.at(hx, base + signBottom + sign[2], az), lot.at(hx, base + beamTop - beam[2], az), 0.15, { Name = "SignHanger", Color = lot.color("MetalDark"), Decor = true, CastShadow = false, Parent = lot.model })
			end
		end
	end
	furnish(lot, base)
end

-- Kickoff Park: the pitch and its markings, goals with nets, corner flags, the stands and canopy, floodlight masts, dugouts, paths.
function Custom.pitch(lot: Lot, _helpers: Helpers)
	local m, spec, Kit = lot.m, lot.spec, lot.m.Kit
	local ground = (lot.row.Y or 0) + m.World.GroundY
	lot.top = ground
	local p = spec.Pitch
	local cx, cz = p.Center[1], p.Center[2]
	local hx, hz = p.HalfStuds[1], p.HalfStuds[2]
	local y = ground + p.LiftStuds
	local a = p.ApronStuds
	lot.model.PrimaryPart = lot.box(cx - hx - a, cz - hz - a, cx + hx + a, cz + hz + a, ground - 0.4, y - 0.02, { Name = "Apron", Color = lot.color(p.Apron), CastShadow = false })
	local stripes = math.max(1, math.round(2 * hx / p.StripeStuds))
	local each = 2 * hx / stripes
	for index = 1, stripes do
		local x0 = cx - hx + (index - 1) * each
		lot.box(x0, cz - hz, x0 + each, cz + hz, ground - 0.4, y, { Name = "Turf", Color = lot.color(p.Stripes[(index - 1) % #p.Stripes + 1]), CastShadow = false })
	end
	local line = lot.color(p.Line)
	local lw, lh = p.LineStuds[1], p.LineStuds[2]
	outline(lot, cx - hx, cz - hz, cx + hx, cz + hz, y, p.LineStuds, line)
	lot.box(cx - lw / 2, cz - hz + lw, cx + lw / 2, cz + hz - lw, y, y + lh, { Name = "Line", Color = line, Decor = true, CastShadow = false })
	ringLine(lot, cx, cz, p.CircleStuds, y, p.LineStuds, line, p.Segments)
	Kit.column(lot.at(cx, y, cz), lh * 1.5, p.SpotStuds[2], { Name = "Spot", Color = line, Decor = true, CastShadow = false, Parent = lot.model })

	local goal, flag = spec.Goal, spec.CornerFlag
	local goalColor, netColor = lot.color(goal.Color), lot.color(goal.Net)
	for _, side in { -1, 1 } do
		local gx = cx + side * hx
		for _, area in { p.Box, p.GoalArea } do
			local inner = gx - side * area[1]
			outline(lot, math.min(gx, inner), cz - area[2] / 2, math.max(gx, inner), cz + area[2] / 2, y, p.LineStuds, line)
		end
		Kit.column(lot.at(gx - side * p.SpotStuds[1], y, cz), lh * 1.5, p.SpotStuds[2], { Name = "Spot", Color = line, Decor = true, CastShadow = false, Parent = lot.model })
		local gw, gh, gd = goal.HalfWidthStuds, goal.HeightStuds, goal.DepthStuds
		local backX = gx + side * gd
		for _, pz in { cz - gw, cz + gw } do
			Kit.column(lot.at(gx, ground, pz), gh, goal.PostStuds, { Name = "GoalPost", Color = goalColor, Parent = lot.model })
			Kit.rod(lot.at(gx, ground + gh, pz), lot.at(backX, ground, pz), goal.PostStuds * 0.6, { Name = "GoalStay", Color = goalColor, Decor = true, Parent = lot.model })
			Kit.rod(lot.at(backX, ground + 0.1, pz), lot.at(gx, ground + 0.1, pz), goal.PostStuds * 0.6, { Name = "GoalStay", Color = goalColor, Decor = true, Parent = lot.model })
		end
		Kit.rod(lot.at(gx, ground + gh, cz - gw), lot.at(gx, ground + gh, cz + gw), goal.PostStuds, { Name = "Crossbar", Color = goalColor, Parent = lot.model })
		local n = goal.NetStuds
		local function net(): { [string]: any }
			return { Name = "Net", Color = netColor, Transparency = goal.NetTransparency, Decor = true, CastShadow = false }
		end
		for _, pz in { cz - gw, cz + gw } do
			Kit.wedge({
				Name = "Net",
				Size = Vector3.new(n, gh, gd),
				CFrame = lot.frame * CFrame.lookAt(Vector3.new(gx + side * gd / 2, ground + gh / 2, pz), Vector3.new(gx + side * (gd + 1), ground + gh / 2, pz)),
				Color = netColor,
				Transparency = goal.NetTransparency,
				CastShadow = false,
				CanCollide = false,
				CanQuery = false,
				Parent = lot.model,
			})
		end
		local slope = math.atan2(gh, gd)
		Kit.part({
			Name = "Net",
			Size = Vector3.new(math.sqrt(gd * gd + gh * gh), n, 2 * gw),
			CFrame = lot.frame * CFrame.new(gx + side * gd / 2, ground + gh / 2, cz) * CFrame.Angles(0, 0, -side * slope),
			Color = netColor,
			Transparency = goal.NetTransparency,
			Decor = true,
			CastShadow = false,
			Parent = lot.model,
		})
		lot.box(math.min(gx, backX), cz - gw, math.max(gx, backX), cz + gw, ground, ground + 0.08, net())
		for _, pz in { cz - hz, cz + hz } do
			local foot = lot.at(gx, ground, pz)
			Kit.column(foot, flag.PoleStuds[2], flag.PoleStuds[1], { Name = "CornerFlagPole", Color = goalColor, Parent = lot.model })
			local f = flag.FlagStuds
			local fx0 = gx - side * 0.1
			local fx1 = fx0 - side * f[1]
			local cornerFlag = lot.box(math.min(fx0, fx1), pz - f[3] / 2, math.max(fx0, fx1), pz + f[3] / 2, ground + flag.PoleStuds[2] - f[2], ground + flag.PoleStuds[2], { Name = "CornerFlag", Color = lot.color(flag.Color), Decor = true, CastShadow = false, Tag = lot.m.Life.Flags.Tag })
			cornerFlag:SetAttribute("Hinge", Vector3.new(side * f[1] / 2, 0, 0))
		end
	end

	local b = spec.Bleachers
	local x0, x1 = b.X[1], b.X[2]
	local back = b.FrontZ + b.Tiers * b.TreadStuds
	local high = ground + b.Tiers * b.RiseStuds
	for tier = 1, b.Tiers do
		local z0 = b.FrontZ + (tier - 1) * b.TreadStuds
		local top = ground + tier * b.RiseStuds
		lot.box(x0, z0, x1, back, top - b.RiseStuds, top, { Name = "Tier", Color = lot.color(b.Body) })
		lot.box(x0 + 0.5, z0 + b.TreadStuds - b.SeatStuds[2] - 0.3, x1 - 0.5, z0 + b.TreadStuds - 0.3, top, top + b.SeatStuds[1], { Name = "Seat", Color = lot.color(b.Colors[tier % #b.Colors + 1]) })
	end
	for _, ex in { x0 - b.WallStuds, x1 } do
		lot.box(ex, b.FrontZ, ex + b.WallStuds, back, ground, high + 1, { Name = "StandEnd", Color = lot.color(b.Body) })
	end
	lot.box(x0, back, x1, back + b.WallStuds, ground, high + 1, { Name = "StandBack", Color = lot.color(b.Body) })
	local outside = back + b.WallStuds
	lot.box(x0 - b.WallStuds, outside, x1 + b.WallStuds, outside + 0.1, high + 0.6 - b.BandStuds, high + 0.6, { Name = "StandBand", Color = lot.color(b.Band), Decor = true, CastShadow = false })
	local rib = b.RibStuds
	local rx = x0 + b.RibEveryStuds / 2
	while rx < x1 do
		lot.box(rx - rib[1] / 2, outside, rx + rib[1] / 2, outside + rib[2], ground, high + 0.6 - b.BandStuds, { Name = "StandRib", Color = lot.color(b.Rib), Decor = true, CastShadow = false })
		rx += b.RibEveryStuds
	end
	Kit.rod(lot.at(x0, high + b.RailStuds[2], back), lot.at(x1, high + b.RailStuds[2], back), b.RailStuds[1], { Name = "StandRail", Color = lot.color(b.Rail), Decor = true, Parent = lot.model })
	local canopy = b.Canopy
	local postColor = lot.color(canopy.Post)
	local px = x0
	while px <= x1 + 0.1 do
		Kit.column(lot.at(px, high + 1, back + b.WallStuds / 2), canopy.HeightStuds - b.Tiers * b.RiseStuds - 1, canopy.PostStuds, { Name = "CanopyPost", Color = postColor, Parent = lot.model })
		px += canopy.PostEveryStuds
	end
	for _, ex in { x0, x1 } do
		Kit.column(lot.at(ex, ground, b.FrontZ + 0.5), canopy.HeightStuds, canopy.PostStuds, { Name = "CanopyPost", Color = postColor, Parent = lot.model })
	end
	local o = canopy.OverhangStuds
	lot.box(x0 - o, b.FrontZ - o, x1 + o, back + o, ground + canopy.HeightStuds, ground + canopy.HeightStuds + canopy.ThicknessStuds, { Name = "Canopy", Color = lot.color(canopy.Color) })

	local mast = spec.Mast
	local head = mast.HeadStuds
	for _, row in spec.Masts do
		local foot = lot.at(row[1], ground, row[2])
		Kit.column(foot, mast.HeightStuds, mast.PostStuds, { Name = "Mast", Color = lot.color(mast.Color), Parent = lot.model })
		local center = foot + UP * (mast.HeightStuds + head[2] / 2)
		local target = lot.at(cx, ground, cz)
		local flat = Vector3.new(target.X - foot.X, 0, target.Z - foot.Z).Unit
		local aim = CFrame.lookAt(center, center + flat) * CFrame.Angles(-math.rad(mast.TiltDeg), 0, 0)
		Kit.part({ Name = "FloodHead", Size = Vector3.new(head[1], head[2], head[3]), CFrame = aim, Color = lot.color(mast.Color), Parent = lot.model })
		Kit.part({ Name = "FloodLamp", Size = Vector3.new(head[1] - 0.6, head[2] - 0.6, 0.1), CFrame = aim * CFrame.new(0, 0, -head[3] / 2 - 0.05), Color = lot.color(mast.Lamp), Tag = "NeonSign", Decor = true, CastShadow = false, Parent = lot.model })
	end

	local d = spec.Dugout
	local size = d.SizeStuds
	for _, row in spec.Dugouts do
		local frame = lot.frame * CFrame.new(row[1], ground, row[2]) * CFrame.Angles(0, math.pi, 0)
		local model = Kit.group("Dugout", lot.model)
		framed(lot, model, frame, "DugoutBack", Vector3.new(size[1], size[2], d.WallStuds), Vector3.new(0, size[2] / 2, size[3] / 2 - d.WallStuds / 2), d.Color)
		for _, side in { -1, 1 } do
			framed(lot, model, frame, "DugoutSide", Vector3.new(d.WallStuds, size[2], size[3]), Vector3.new(side * (size[1] / 2 - d.WallStuds / 2), size[2] / 2, 0), d.Color)
		end
		framed(lot, model, frame, "DugoutRoof", Vector3.new(size[1] + 0.6, d.WallStuds, size[3] + 0.8), Vector3.new(0, size[2] + d.WallStuds / 2, -0.4), d.Roof)
		m.Props.bench(m, model, frame * CFrame.new(0, 0, size[3] / 2 - 1.6))
	end
	gravel(lot, spec.Paths or {}, spec.Path, ground)
	furnish(lot, ground)
end

-- Academy Courts: the court yard, basketball courts with their markings and hoops, the fence with its gates.
function Custom.courts(lot: Lot, _helpers: Helpers)
	local m, spec, Kit = lot.m, lot.spec, lot.m.Kit
	local ground = (lot.row.Y or 0) + m.World.GroundY
	local surface = spec.Surface
	local r = surface.Rect
	local y0 = ground + surface.LiftStuds
	lot.model.PrimaryPart = lot.box(r[1], r[2], r[3], r[4], ground - 0.4, y0, { Name = "Yard", Color = lot.color(surface.Color), CastShadow = false })
	local c, h = spec.Court, spec.Hoop
	local line = lot.color(c.Line)
	local lw = c.LineStuds[1]
	local top = y0 + c.LiftStuds
	for _, at in spec.Courts do
		local cx, cz = at[1], at[2]
		local hx, hz = c.HalfStuds[1], c.HalfStuds[2]
		local mg = c.MarginStuds
		lot.box(cx - hx - mg, cz - hz - mg, cx + hx + mg, cz + hz + mg, ground - 0.4, top, { Name = "Court", Color = lot.color(c.Color), CastShadow = false })
		outline(lot, cx - hx, cz - hz, cx + hx, cz + hz, top, c.LineStuds, line)
		lot.box(cx - hx + lw, cz - lw / 2, cx + hx - lw, cz + lw / 2, top, top + c.LineStuds[2], { Name = "Line", Color = line, Decor = true, CastShadow = false })
		ringLine(lot, cx, cz, c.CircleStuds, top, c.LineStuds, line, c.Segments)
		for _, side in { -1, 1 } do
			local baseline = cz + side * hz
			local keyEnd = baseline - side * c.KeyStuds[2]
			local k0, k1 = math.min(baseline, keyEnd), math.max(baseline, keyEnd)
			lot.box(cx - c.KeyStuds[1] / 2, k0, cx + c.KeyStuds[1] / 2, k1, top, top + c.LineStuds[2] * 0.5, { Name = "Key", Color = lot.color(c.Key), Decor = true, CastShadow = false })
			outline(lot, cx - c.KeyStuds[1] / 2, k0, cx + c.KeyStuds[1] / 2, k1, top, c.LineStuds, line)
			-- Both the free throw half circle and the long arc bulge toward mid court: angle pi is -z, 0 is +z.
			local inward = if side > 0 then math.pi else 0
			ringLine(lot, cx, keyEnd, c.FreeThrowStuds, top, c.LineStuds, line, math.floor(c.Segments / 2), inward - math.pi / 2, inward + math.pi / 2)
			local hoopZ = baseline - side * c.HoopInStuds
			ringLine(lot, cx, hoopZ, c.ArcStuds, top, c.LineStuds, line, c.Segments, inward - math.pi / 2, inward + math.pi / 2)
			for _, sx in { -1, 1 } do
				local ax = cx + sx * c.ArcStuds
				lot.box(ax - lw / 2, math.min(hoopZ, baseline), ax + lw / 2, math.max(hoopZ, baseline), top, top + c.LineStuds[2], { Name = "Line", Color = line, Decor = true, CastShadow = false })
			end
			local postZ = baseline + side * h.OutStuds
			local boardZ = baseline - side * h.BoardInStuds
			local board = h.BoardStuds
			local metal = lot.color(h.Color)
			Kit.column(lot.at(cx, top, postZ), h.BoardY + board[2], h.PostStuds, { Name = "HoopPost", Color = metal, Parent = lot.model })
			local armY = top + h.BoardY + board[2] * 0.6
			Kit.rod(lot.at(cx, armY, postZ), lot.at(cx, armY, boardZ), h.PostStuds * 0.7, { Name = "HoopArm", Color = metal, Parent = lot.model })
			lot.box(cx - board[1] / 2, boardZ - board[3] / 2, cx + board[1] / 2, boardZ + board[3] / 2, top + h.BoardY, top + h.BoardY + board[2], { Name = "Backboard", Color = lot.color(h.Board) })
			local faceZ = boardZ - side * (board[3] / 2 + 0.03)
			lot.box(cx - 1, faceZ - 0.03, cx + 1, faceZ + 0.03, top + h.BoardY + 0.3, top + h.BoardY + 1.7, { Name = "BoardSquare", Color = lot.color(h.Square), Decor = true, CastShadow = false })
			local rimCenter = lot.at(cx, top + h.RimY, boardZ - side * (board[3] / 2 + h.RimStuds / 2 + 0.1))
			ringRods(lot, rimCenter, h.RimStuds / 2, 10, h.RimRodStuds, { Name = "Rim", Color = lot.color(h.Rim), Decor = true, CastShadow = false })
		end
	end
	fence(lot, spec.Fence, y0)
	gravel(lot, spec.Paths or {}, spec.Path, ground)
	furnish(lot, ground)
	lot.top = y0
end

-- A gazebo: stone base, wood floor, posts, rails with an opening toward each path, a tiered roof and a finial.
local function gazebo(lot: Lot, g: any, ground: number)
	local Kit = lot.m.Kit
	local center = lot.at(g.At[1], ground, g.At[2])
	local radius = g.RadiusStuds
	local floor = ground + g.BaseStuds[1] + g.BaseStuds[2]
	Kit.column(center - UP * 0.4, g.BaseStuds[1] + 0.4, radius * 2 + 1, { Name = "GazeboBase", Color = lot.color(g.Base), Parent = lot.model })
	Kit.column(center + UP * g.BaseStuds[1], g.BaseStuds[2], radius * 2, { Name = "GazeboFloor", Color = lot.color(g.Floor), Parent = lot.model })
	local postColor = lot.color(g.Post)
	local corners: { Vector3 } = {}
	for index = 0, g.Sides - 1 do
		local a = (index + 0.5) * 2 * math.pi / g.Sides
		local offset = lot.frame:VectorToWorldSpace(Vector3.new(math.sin(a), 0, math.cos(a))) * (radius - g.PostStuds)
		local foot = Vector3.new(center.X + offset.X, floor, center.Z + offset.Z)
		table.insert(corners, foot)
		Kit.column(foot, g.HeightStuds, g.PostStuds, { Name = "GazeboPost", Color = postColor, Parent = lot.model })
	end
	local rail = g.RailStuds
	for index = 1, g.Sides do
		local mid = index * 360 / g.Sides
		if mid % 90 ~= 0 then
			local a, b = corners[index], corners[index % g.Sides + 1]
			for _, share in { 1, 0.45 } do
				Kit.rod(a + UP * (rail[2] * share), b + UP * (rail[2] * share), rail[1], { Name = "GazeboRail", Color = postColor, Decor = true, Parent = lot.model })
			end
		end
	end
	local roof = g.Roof
	local eave = floor + g.HeightStuds
	for tier = 0, roof.Tiers - 1 do
		local diameter = (radius + roof.OverhangStuds) * 2 * (1 - tier / roof.Tiers)
		Kit.column(Vector3.new(center.X, eave + tier * roof.TierStuds, center.Z), roof.TierStuds, diameter, { Name = "GazeboRoof", Color = lot.color(roof.Colors[tier % #roof.Colors + 1]), Parent = lot.model })
	end
	Kit.ball(Vector3.new(center.X, eave + roof.Tiers * roof.TierStuds + g.FinialStuds * 0.3, center.Z), g.FinialStuds, { Name = "GazeboFinial", Color = lot.color(g.Finial), Decor = true, Parent = lot.model })
end

-- Seabreeze Green: paths on the lawn, the gazebo, tables, beds and lanterns.
function Custom.green(lot: Lot, _helpers: Helpers)
	local spec = lot.spec
	local ground = (lot.row.Y or 0) + lot.m.World.GroundY
	lot.top = ground
	gravel(lot, spec.Paths, spec.Path, ground)
	if spec.Gazebo then
		gazebo(lot, spec.Gazebo, ground)
	end
	furnish(lot, ground)
end

-- A sailboat moored in its own frame, bow toward -z: hull, stripe, deck, cabin, mast and boom, and either sails set or a covered boom.
local function boat(lot: Lot, frame: CFrame, c: any, stripe: string, sails: boolean, sailColor: string)
	local Kit = lot.m.Kit
	local model = Kit.group("Sailboat", lot.model)
	local hull = c.HullStuds
	local hullY = c.WaterY + hull[2] * (0.5 - c.DraftShare)
	local hullTop = hullY + hull[2] / 2
	local function egg(name: string, size: Vector3, y: number, color: string)
		local part = framed(lot, model, frame, name, size, Vector3.new(0, y, 0), color)
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType = Enum.MeshType.Sphere
		mesh.Parent = part
	end
	egg("Hull", Vector3.new(hull[1], hull[2], hull[3]), hullY, c.Hull)
	egg("HullStripe", Vector3.new(hull[1] + 0.1, c.StripeStuds, hull[3] + 0.1), hullY + hull[2] * 0.22, stripe)
	local deck = c.DeckStuds
	local deckBottom = hullTop - deck[2] * 0.9
	local deckTop = deckBottom + deck[2]
	framed(lot, model, frame, "Deck", Vector3.new(deck[1], deck[2], deck[3]), Vector3.new(0, deckBottom + deck[2] / 2, 0.5), c.Deck)
	local cabin = c.CabinStuds
	framed(lot, model, frame, "Cabin", Vector3.new(cabin[1], cabin[2], cabin[3]), Vector3.new(0, deckTop + cabin[2] / 2, c.CabinZ), c.Cabin)
	for _, side in { -1, 1 } do
		framed(lot, model, frame, "CabinWindow", Vector3.new(0.1, cabin[2] * 0.4, cabin[3] * 0.7), Vector3.new(side * (cabin[1] / 2 + 0.05), deckTop + cabin[2] * 0.55, c.CabinZ), c.Glass, { Decor = true, CastShadow = false })
	end
	local mastColor = lot.color(c.Mast)
	Kit.rod(frame * Vector3.new(0, deckTop, c.MastZ), frame * Vector3.new(0, deckTop + c.MastStuds[2], c.MastZ), c.MastStuds[1], { Name = "Mast", Color = mastColor, Parent = model })
	local boomY = deckTop + c.BoomLiftStuds
	local boomLength = c.BoomStuds[2]
	Kit.rod(frame * Vector3.new(0, boomY, c.MastZ), frame * Vector3.new(0, boomY, c.MastZ + boomLength), c.BoomStuds[1], { Name = "Boom", Color = mastColor, Decor = true, Parent = model })
	if sails then
		-- A wedge's tall face is its back (+z): set it against the mast, its slope running down along the boom or toward the bow.
		local height = (c.MastStuds[2] - c.BoomLiftStuds) * c.SailShare
		local mainAt = Vector3.new(0, boomY + height / 2, c.MastZ + boomLength / 2)
		Kit.wedge({ Name = "Sail", Size = Vector3.new(c.SailStuds, height, boomLength), CFrame = frame * CFrame.lookAt(mainAt, mainAt + Vector3.zAxis), Color = lot.color(sailColor), CastShadow = false, Parent = model })
		local jibHeight = (c.MastStuds[2] - c.BoomLiftStuds) * c.JibShare
		local jibLength = math.abs(c.MastZ + hull[3] / 2) - 1
		local jibAt = Vector3.new(0, deckTop + 0.6 + jibHeight / 2, c.MastZ - jibLength / 2)
		Kit.wedge({ Name = "Jib", Size = Vector3.new(c.SailStuds, jibHeight, jibLength), CFrame = frame * CFrame.lookAt(jibAt, jibAt - Vector3.zAxis), Color = lot.color(sailColor), CastShadow = false, Parent = model })
	else
		Kit.rod(frame * Vector3.new(0, boomY + c.CoverStuds / 2, c.MastZ + 0.3), frame * Vector3.new(0, boomY + c.CoverStuds / 2, c.MastZ + boomLength - 0.5), c.CoverStuds, { Name = "SailCover", Color = lot.color(c.Cover), Decor = true, Parent = model })
	end
end

-- Bay Marina: the plank quay along the shore with its timber face, three jetties on piles with fingers, sailboats in the slips,
-- bollards, lanterns, benches, the boathouse with its sign, the path to Coast Road.
function Custom.marina(lot: Lot, _helpers: Helpers)
	local m, spec, Kit = lot.m, lot.spec, lot.m.Kit
	local ground = (lot.row.Y or 0) + m.World.GroundY
	local q = spec.Quay
	local deckTop = q.TopY
	local planks = (Enum.Material :: any)[q.Material]
	local x0, x1, z0, z1 = q.X[1], q.X[2], q.Z[1], q.Z[2]
	lot.model.PrimaryPart = lot.box(x0, z0, x1, z1, deckTop - q.ThicknessStuds, deckTop, { Name = "Quay", Color = lot.color(q.Color), Material = planks })
	lot.box(x0, z0 - q.FaceStuds, x1, z0, q.FaceBottomY, deckTop, { Name = "QuayFace", Color = lot.color(q.Face), Material = Enum.Material.Wood })
	lot.box(x0, z0 - q.FaceStuds - 0.1, x1, z0 - q.FaceStuds + q.CapStuds[1] - 0.1, deckTop, deckTop + q.CapStuds[2], { Name = "QuayCap", Color = lot.color(q.Cap) })
	for _, ex in { x0, x1 } do
		lot.box(ex - 0.4, z0 - q.FaceStuds, ex + 0.4, z1, q.FaceBottomY, deckTop, { Name = "QuayEnd", Color = lot.color(q.Face), Material = Enum.Material.Wood })
	end

	local j = spec.Jetty
	local pileColor = lot.color(j.Pile)
	local jettyStart = z0 - q.FaceStuds
	for _, jx in j.X do
		lot.box(jx - j.HalfWidthStuds, j.ToZ, jx + j.HalfWidthStuds, jettyStart, deckTop - j.ThicknessStuds, deckTop, { Name = "Jetty", Color = lot.color(q.Color), Material = planks })
		local pz = jettyStart - j.PileEveryStuds
		while pz >= j.ToZ - 0.1 do
			for _, side in { -1, 1 } do
				local px = jx + side * (j.HalfWidthStuds + j.PileStuds / 2)
				Kit.rod(lot.at(px, j.PileBottomY, pz), lot.at(px, deckTop + j.PileTopStuds, pz), j.PileStuds, { Name = "Pile", Color = pileColor, Parent = lot.model })
			end
			pz -= j.PileEveryStuds
		end
		for _, fz in j.Fingers do
			for _, side in { -1, 1 } do
				local inner = jx + side * j.HalfWidthStuds
				local outer = inner + side * j.FingerStuds[1]
				lot.box(math.min(inner, outer), fz - j.FingerStuds[2], math.max(inner, outer), fz + j.FingerStuds[2], deckTop - j.ThicknessStuds, deckTop - 0.05, { Name = "Finger", Color = lot.color(q.Color), Material = planks })
				Kit.rod(lot.at(outer, j.PileBottomY, fz), lot.at(outer, deckTop + j.PileTopStuds, fz), j.PileStuds, { Name = "Pile", Color = pileColor, Parent = lot.model })
			end
		end
		m.Props.lantern(m, lot.model, lot.at(jx, deckTop, j.ToZ + 1.5))
	end

	local c = spec.Boat
	local random = Random.new(c.Seed)
	local skip: { [number]: boolean } = {}
	for _, index in spec.Skip or {} do
		skip[index] = true
	end
	local slot = 0
	for _, jx in j.X do
		for _, side in { -1, 1 } do
			for _, sz in spec.Slots do
				slot += 1
				if not skip[slot] then
					local frame = lot.frame * CFrame.new(jx + side * spec.SlotOutStuds, 0, sz) * CFrame.Angles(0, math.rad(random:NextNumber(-3, 3)), 0)
					boat(lot, frame, c, c.Stripes[random:NextInteger(1, #c.Stripes)], random:NextNumber() < 0.5, c.Sails[random:NextInteger(1, #c.Sails)])
				end
			end
		end
	end

	local bollard = spec.Bollard
	local bx = x0 + bollard.EveryStuds / 2
	while bx < x1 do
		local clear = true
		for _, jx in j.X do
			clear = clear and math.abs(bx - jx) > j.HalfWidthStuds + 1
		end
		if clear then
			local foot = lot.at(bx, deckTop, z0 + bollard.InStuds)
			Kit.column(foot, bollard.HeightStuds, bollard.DiameterStuds, { Name = "Bollard", Color = lot.color(bollard.Color), Parent = lot.model })
			Kit.ball(foot + UP * bollard.HeightStuds, bollard.DiameterStuds * 1.2, { Name = "BollardCap", Color = lot.color(bollard.Color), Decor = true, Parent = lot.model })
		end
		bx += bollard.EveryStuds
	end
	local lx = x0 + 10
	while lx < x1 do
		m.Props.lantern(m, lot.model, lot.at(lx, deckTop, spec.LanternZ))
		lx += spec.LanternEveryStuds
	end
	for _, bench in spec.QuayBenches or {} do
		m.Props.bench(m, lot.model, lot.frame * CFrame.new(bench[1], deckTop, bench[2]) * CFrame.Angles(0, -math.rad(bench[3]), 0))
	end
	for _, bin in spec.QuayBins or {} do
		m.Props.bin(m, lot.model, lot.at(bin[1], deckTop, bin[2]))
	end

	local h = spec.Boathouse
	local size = h.SizeStuds
	local hx, hz = h.At[1], h.At[2]
	local frame = lot.frame * CFrame.new(hx, ground, hz)
	local model = Kit.group("Boathouse", lot.model)
	local w, wallH, d = size[1], size[2], size[3]
	local t = 0.8
	framed(lot, model, frame, "Floor", Vector3.new(w, 0.4, d), Vector3.new(0, 0.2, 0), "Concrete")
	framed(lot, model, frame, "Wall", Vector3.new(w, wallH, t), Vector3.new(0, wallH / 2, d / 2 - t / 2), h.Wall)
	for _, side in { -1, 1 } do
		framed(lot, model, frame, "Wall", Vector3.new(t, wallH, d - 2 * t), Vector3.new(side * (w / 2 - t / 2), wallH / 2, 0), h.Wall)
		local win = h.Windows
		for _, wz in { -d / 4, d / 4 } do
			framed(lot, model, frame, "Window", Vector3.new(0.1, win[2], win[1]), Vector3.new(side * (w / 2 + 0.05), wallH * 0.55, wz), "WindowDay", { Tag = "LitWindow", CastShadow = false })
		end
	end
	local door = h.DoorStuds
	local jamb = (w - door[1]) / 2
	for _, side in { -1, 1 } do
		framed(lot, model, frame, "Wall", Vector3.new(jamb, wallH, t), Vector3.new(side * (w / 2 - jamb / 2), wallH / 2, -d / 2 + t / 2), h.Wall)
	end
	framed(lot, model, frame, "Wall", Vector3.new(door[1], wallH - door[2], t), Vector3.new(0, door[2] + (wallH - door[2]) / 2, -d / 2 + t / 2), h.Wall)
	framed(lot, model, frame, "Door", Vector3.new(door[1], door[2], 0.3), Vector3.new(0, door[2] / 2, -d / 2 + t / 2), h.Door)
	framed(lot, model, frame, "Trim", Vector3.new(w + 0.2, 0.6, d + 0.2), Vector3.new(0, wallH - 0.3, 0), h.Trim, { Decor = true, CastShadow = false })
	local rise = h.RoofRiseStuds
	local slope = math.atan2(rise, w / 2)
	local slab = math.sqrt(rise * rise + (w / 2) ^ 2) + h.OverhangStuds
	for _, side in { -1, 1 } do
		Kit.part({
			Name = "Roof",
			Size = Vector3.new(slab, h.RoofStuds, d + 2 * h.OverhangStuds),
			CFrame = frame * CFrame.new(side * w / 4, wallH + rise / 2 + h.RoofStuds / 2, 0) * CFrame.Angles(0, 0, -side * slope),
			Color = lot.color(h.Roof),
			Parent = model,
		})
		for _, gz in { -d / 2 + t / 2, d / 2 - t / 2 } do
			local at = Vector3.new(side * w / 4, wallH + rise / 2, gz)
			Kit.wedge({
				Name = "Gable",
				Size = Vector3.new(t, rise, w / 2),
				CFrame = frame * CFrame.lookAt(at, at + Vector3.new(side, 0, 0)),
				Color = lot.color(h.Wall),
				Parent = model,
			})
		end
	end
	local sign = h.Sign
	lot.shapes({ { "box", { hx, door[2] + 0.4, hz - d / 2 - 0.35 }, { sign[1], sign[2], 0.5 }, "SignBoard", { Name = "BoathouseSign", Tag = "NeonSign", Label = "SignText" } } }, ground)

	gravel(lot, spec.Paths or {}, spec.Path, ground)
	furnish(lot, ground)
	lot.top = ground
end

return Custom
