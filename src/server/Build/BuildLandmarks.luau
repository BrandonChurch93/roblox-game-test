--!strict
type Ctx = { load: (ModuleScript) -> any }
type Args = { Step: string, Id: string }
type Props = { [string]: any }

local BUILDER = "BuildLandmarks"
local UP = Vector3.yAxis

local function modules(ctx: Ctx)
	local Shared = game.ReplicatedStorage.Source.Shared
	local Build = game.ServerScriptService.Source.Build
	return {
		World = ctx.load(Shared.Config.World),
		Palette = ctx.load(Shared.Config.WorldPalette),
		Lighting = ctx.load(Shared.Config.Lighting),
		Theme = ctx.load(Shared.Config.Theme),
		Kit = ctx.load(Build.Kit),
		Layout = ctx.load(Shared.RoadLayout),
		Props = ctx.load(Build.Props),
	}
end

-- One lot: a frame whose -Z is the landmark's front, and helpers that place in it.
type Lot = {
	m: any,
	kit: any,
	row: any,
	config: any,
	model: Model,
	frame: CFrame,
	ground: number,
	top: number,
	at: (x: number, y: number, z: number) -> Vector3,
	box: (x0: number, z0: number, x1: number, z1: number, y0: number, y1: number, props: Props) -> Part,
}

local function lotOf(m: any, kit: any, row: any): Lot
	local World, Kit = m.World, m.Kit
	local level = m.Layout.levels(World)
	local frame = Kit.facing(Vector3.new(row.Position[1], 0, row.Position[2]), row.RotationDeg)
	local model = Kit.static(kit:model(row.Id, nil))
	model:SetAttribute("LandmarkId", row.Id)
	model:AddTag(World.ProxyBuild.LandmarkTag)
	local lot = {
		m = m,
		kit = kit,
		row = row,
		config = World.LoopLots[row.Id],
		model = model,
		frame = frame,
		ground = row.Y,
		top = row.Y + level.WalkTop - World.GroundY + World.LoopLots.PadLiftStuds,
	} :: any
	function lot.at(x: number, y: number, z: number): Vector3
		return frame * Vector3.new(x, y, z)
	end
	function lot.box(x0: number, z0: number, x1: number, z1: number, y0: number, y1: number, props: Props): Part
		props.Size = Vector3.new(math.abs(x1 - x0), y1 - y0, math.abs(z1 - z0))
		props.CFrame = frame * CFrame.new((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2)
		props.Parent = props.Parent or model
		return Kit.part(props)
	end
	return lot :: Lot
end

local function standY(lot: Lot, x: number, z: number): number
	local s = lot.config.Surface
	if math.abs(x) <= s[1] / 2 and math.abs(z) <= s[2] / 2 then
		return lot.top
	end
	return lot.ground
end

local function facingIn(lot: Lot, x: number, z: number, deg: number): CFrame
	return lot.frame * CFrame.new(x, standY(lot, x, z), z) * CFrame.Angles(0, -math.rad(deg), 0)
end

local function surface(lot: Lot, color: string, size: { number }?): Part
	local s = size or lot.config.Surface
	local thickness = lot.m.World.LoopLots.PadThicknessStuds
	local pad = lot.box(-s[1] / 2, -s[2] / 2, s[1] / 2, s[2] / 2, lot.top - thickness, lot.top, { Name = "Surface", Color = color, CastShadow = false })
	lot.model.PrimaryPart = pad
	return pad
end

local function entrances(lot: Lot)
	local Kit, Palette = lot.m.Kit, lot.m.Palette
	local thickness = lot.m.World.LoopLots.PadThicknessStuds
	for _, line in lot.config.Entrances do
		local a = lot.at(line[1][1], lot.top - thickness / 2, line[1][2])
		local b = lot.at(line[2][1], lot.top - thickness / 2, line[2][2])
		Kit.beam(a, b, lot.config.EntranceWidthStuds, thickness, { Name = "Entrance", Color = Palette.PathGravel, CastShadow = false, Parent = lot.model })
	end
end

local function furnish(lot: Lot)
	local m, c = lot.m, lot.config
	for _, bench in c.Benches or {} do
		m.Props.bench(m, lot.model, facingIn(lot, bench[1], bench[2], bench[3]))
	end
	for _, bin in c.Bins or {} do
		m.Props.bin(m, lot.model, lot.at(bin[1], standY(lot, bin[1], bin[2]), bin[2]))
	end
	for _, lantern in c.Lanterns or {} do
		m.Props.lantern(m, lot.model, lot.at(lantern[1], standY(lot, lantern[1], lantern[2]), lantern[2]))
	end
	for index, tree in c.Trees or {} do
		m.Props.tree(m, lot.model, lot.at(tree[1], lot.ground, tree[2]), #lot.row.Id * 31 + index)
	end
end

-- Palms are their own owned models, so they stand beside the landmark, never inside it.
local function palms(lot: Lot, folder: Instance)
	local m = lot.m
	for index, palm in lot.config.Palms or {} do
		m.Props.palm(m, lot.kit, `{lot.row.Id}Palm{index}`, lot.at(palm[1], lot.ground, palm[2]), #lot.row.Id * 17 + index, folder)
	end
end

local function playground(lot: Lot)
	local m, c, Kit, Palette = lot.m, lot.config, lot.m.Kit, lot.m.Palette
	local top = lot.top
	surface(lot, Palette.SoftFall)
	local s, edge = c.Surface, c.EdgeStuds
	local gap = c.EntranceWidthStuds / 2
	local hx, hz = s[1] / 2, s[2] / 2
	local edgeProps = function(): Props
		return { Name = "Edge", Color = Palette.Curb, CastShadow = false }
	end
	lot.box(-hx, -hz, -gap, -hz + edge[1], top - 0.3, top + edge[2], edgeProps())
	lot.box(gap, -hz, hx, -hz + edge[1], top - 0.3, top + edge[2], edgeProps())
	lot.box(-hx, hz - edge[1], hx, hz, top - 0.3, top + edge[2], edgeProps())
	lot.box(-hx, -hz, -hx + edge[1], hz, top - 0.3, top + edge[2], edgeProps())
	lot.box(hx - edge[1], -hz, hx, hz, top - 0.3, top + edge[2], edgeProps())

	local t = c.Tower
	local tx, tz = t.At[1], t.At[2]
	local half = t.DeckStuds / 2
	local tower = Kit.group("Tower", lot.model)
	for _, sx in { -1, 1 } do
		for _, sz in { -1, 1 } do
			Kit.column(lot.at(tx + sx * (half - t.PostStuds / 2), top, tz + sz * (half - t.PostStuds / 2)), t.PostHeightStuds, t.PostStuds, { Name = "Post", Color = Palette.Awning[4], Parent = tower })
		end
	end
	local deckTop = top + t.DeckHeightStuds
	lot.box(tx - half, tz - half, tx + half, tz + half, deckTop - 0.6, deckTop, { Name = "Deck", Color = Palette.Wood, Parent = tower })
	for _, sz in { -1, 1 } do
		lot.box(tx - half, tz + sz * half - 0.2, tx + half, tz + sz * half + 0.2, deckTop, deckTop + t.RailHeightStuds, {
			Name = "Wall",
			Color = Palette.Awning[3],
			CastShadow = false,
			Parent = tower,
		})
	end
	local canopy = t.CanopyStuds
	lot.box(tx - canopy[1] / 2, tz - canopy[1] / 2, tx + canopy[1] / 2, tz + canopy[1] / 2, top + t.PostHeightStuds, top + t.PostHeightStuds + canopy[2], {
		Name = "Canopy",
		Color = Palette.Awning[1],
		Parent = tower,
	})
	Kit.ball(lot.at(tx, top + t.PostHeightStuds + canopy[2] + t.FinialStuds * 0.3, tz), t.FinialStuds, { Name = "Finial", Color = Palette.Awning[3], Decor = true, CastShadow = false, Parent = tower })

	local slide = c.Slide
	local drop = t.DeckHeightStuds - 0.6
	local run = math.sqrt(slide.LengthStuds ^ 2 - drop ^ 2)
	local from = lot.at(tx - half, deckTop - 0.2, tz)
	local to = lot.at(tx - half - run, top + 0.6, tz)
	Kit.beam(from, to, slide.WidthStuds, 0.4, { Name = "Slide", Color = Palette.Awning[3], Parent = tower })
	local across = (lot.frame.RightVector:Cross(UP)).Unit
	for _, side in { -1, 1 } do
		local shift = across * side * (slide.WidthStuds / 2) + UP * (slide.SideStuds[2] / 2)
		Kit.beam(from + shift, to + shift, slide.SideStuds[1], slide.SideStuds[2], { Name = "SlideSide", Color = Palette.Awning[1], Decor = true, CastShadow = false, Parent = tower })
	end

	local ladder = c.Ladder
	local lx = tx + half + 0.4
	for _, side in { -1, 1 } do
		Kit.rod(lot.at(lx, top, tz + side * ladder.WidthStuds / 2), lot.at(lx, deckTop + 2, tz + side * ladder.WidthStuds / 2), ladder.RailStuds, { Name = "LadderRail", Color = Palette.Awning[4], Parent = tower })
	end
	for rung = 1, ladder.Rungs do
		local y = top + rung * t.DeckHeightStuds / (ladder.Rungs + 1)
		Kit.rod(lot.at(lx, y, tz - ladder.WidthStuds / 2), lot.at(lx, y, tz + ladder.WidthStuds / 2), ladder.RungStuds, { Name = "Rung", Color = Palette.BuildingWhite, Decor = true, CastShadow = false, Parent = tower })
	end

	local sw = c.Swings
	local swings = Kit.group("Swings", lot.model)
	local sx0, sz0 = sw.At[1], sw.At[2]
	for _, side in { -1, 1 } do
		local x = sx0 + side * sw.SpanStuds / 2
		local apex = lot.at(x, top + sw.HeightStuds, sz0)
		for _, spread in { -1, 1 } do
			Kit.rod(lot.at(x, top, sz0 + spread * sw.SpreadStuds / 2), apex, sw.LegStuds, { Name = "Leg", Color = Palette.Awning[2], Parent = swings })
		end
	end
	Kit.rod(lot.at(sx0 - sw.SpanStuds / 2, top + sw.HeightStuds, sz0), lot.at(sx0 + sw.SpanStuds / 2, top + sw.HeightStuds, sz0), sw.LegStuds, { Name = "TopBar", Color = Palette.Awning[2], Parent = swings })
	for seat = 1, sw.Seats do
		local x = sx0 - sw.SpanStuds / 2 + seat * sw.SpanStuds / (sw.Seats + 1)
		local size = sw.SeatStuds
		lot.box(x - size[1] / 2, sz0 - size[3] / 2, x + size[1] / 2, sz0 + size[3] / 2, top + sw.SeatHeightStuds, top + sw.SeatHeightStuds + size[2], { Name = "Seat", Color = Palette.Awning[1], Parent = swings })
		for _, side in { -1, 1 } do
			local cx = x + side * (size[1] / 2 - 0.2)
			Kit.rod(lot.at(cx, top + sw.SeatHeightStuds, sz0), lot.at(cx, top + sw.HeightStuds, sz0), sw.ChainStuds, { Name = "Chain", Color = Palette.MetalDark, Decor = true, CastShadow = false, Parent = swings })
		end
	end

	local ss = c.Seesaw
	local seesaw = Kit.group("Seesaw", lot.model)
	local px, pz = ss.At[1], ss.At[2]
	Kit.column(lot.at(px, top, pz), ss.PivotStuds[2], ss.PivotStuds[1], { Name = "Pivot", Color = Palette.Awning[4], Parent = seesaw })
	local plank = ss.PlankStuds
	local tilt = math.rad(ss.TiltDeg)
	local pivotTop = top + ss.PivotStuds[2] + plank[2] / 2
	local plankPart = Kit.part({
		Name = "Plank",
		Size = Vector3.new(plank[1], plank[2], plank[3]),
		CFrame = lot.frame * CFrame.new(px, pivotTop, pz) * CFrame.Angles(0, 0, tilt),
		Color = Palette.Awning[3],
		Parent = seesaw,
	})
	for _, side in { -1, 1 } do
		local foot = plankPart.CFrame * Vector3.new(side * (plank[1] / 2 - 1.4), plank[2] / 2, 0)
		Kit.rod(foot, foot + UP * ss.HandleStuds[2], ss.HandleStuds[1], { Name = "Handle", Color = Palette.MetalDark, Decor = true, CastShadow = false, Parent = seesaw })
	end

	local sb = c.Sandbox
	local box = Kit.group("Sandbox", lot.model)
	local bx, bz = sb.At[1], sb.At[2]
	local w, d = sb.SizeStuds[1] / 2, sb.SizeStuds[2] / 2
	local f = sb.FrameStuds
	lot.box(bx - w, bz - d, bx + w, bz - d + f[1], top - 0.2, top + f[2], { Name = "Frame", Color = Palette.Wood, Parent = box })
	lot.box(bx - w, bz + d - f[1], bx + w, bz + d, top - 0.2, top + f[2], { Name = "Frame", Color = Palette.Wood, Parent = box })
	lot.box(bx - w, bz - d + f[1], bx - w + f[1], bz + d - f[1], top - 0.2, top + f[2], { Name = "Frame", Color = Palette.Wood, Parent = box })
	lot.box(bx + w - f[1], bz - d + f[1], bx + w, bz + d - f[1], top - 0.2, top + f[2], { Name = "Frame", Color = Palette.Wood, Parent = box })
	lot.box(bx - w + f[1], bz - d + f[1], bx + w - f[1], bz + d - f[1], top - 0.2, top + sb.SandLiftStuds, { Name = "Sand", Color = Palette.Sand, CastShadow = false, Parent = box })

	local r = c.Roundabout
	local spin = Kit.group("Roundabout", lot.model)
	local center = lot.at(r.At[1], top, r.At[2])
	Kit.column(center, r.HeightStuds, r.RadiusStuds * 2, { Name = "Disc", Color = Palette.Awning[2], Parent = spin })
	Kit.column(center + UP * r.HeightStuds, 0.1, r.RadiusStuds * 1.4, { Name = "Top", Color = Palette.Awning[3], Decor = true, CastShadow = false, Parent = spin })
	local hub = center + UP * (r.HeightStuds + r.RailHeightStuds)
	Kit.column(center + UP * r.HeightStuds, r.RailHeightStuds, 0.6, { Name = "Hub", Color = Palette.MetalDark, Parent = spin })
	for step = 1, 4 do
		local out = Kit.direction(step * 90 + 45) * (r.RadiusStuds - 0.6)
		Kit.rod(hub, center + out + UP * (r.HeightStuds + r.RailHeightStuds * 0.55), r.RailStuds, { Name = "Handle", Color = Palette.BuildingWhite, Decor = true, CastShadow = false, Parent = spin })
	end

	local dome = c.Dome
	local domeAt = lot.at(dome.At[1], top + dome.DiameterStuds * (0.5 - dome.SinkShare), dome.At[2])
	Kit.ball(domeAt, dome.DiameterStuds, { Name = "Dome", Color = Palette.Awning[4], Parent = lot.model })
	local domeFoot = lot.at(dome.At[1], top, dome.At[2])
	Kit.column(domeFoot - UP * 0.1, dome.BandStuds + 0.1, dome.DiameterStuds + 0.4, { Name = "DomeBand", Color = Palette.Awning[3], Decor = true, CastShadow = false, Parent = lot.model })

	local rider = c.SpringRider
	for index, spot in c.SpringRiders do
		local group = Kit.group("SpringRider", lot.model)
		local foot = lot.at(spot[1], top, spot[2])
		Kit.column(foot, rider.CoilStuds[2], rider.CoilStuds[1], { Name = "Coil", Color = Palette.MetalDark, Parent = group })
		local body = foot + UP * (rider.CoilStuds[2] + rider.BodyStuds * 0.4)
		Kit.ball(body, rider.BodyStuds, { Name = "Body", Color = Palette.Awning[(index % #Palette.Awning) + 1], Parent = group })
		local handle = body + UP * (rider.BodyStuds * 0.45)
		local side = lot.frame.RightVector * (rider.HandleStuds[2] / 2)
		Kit.rod(handle - side, handle + side, rider.HandleStuds[1], { Name = "Handle", Color = Palette.BuildingWhite, Decor = true, CastShadow = false, Parent = group })
	end

	entrances(lot)
	furnish(lot)
end

local function splashPark(lot: Lot, folder: Instance)
	local m, c, Kit, Palette = lot.m, lot.config, lot.m.Kit, lot.m.Palette
	local top = lot.top
	surface(lot, Palette.Sidewalk)
	local pad = c.Pad
	local center = lot.at(0, 0, 0)
	Kit.disc(center.X, center.Z, pad.RadiusStuds + pad.RingStuds, top + pad.LiftStuds / 2, 0.4, { Name = "PadRing", Color = Palette.BuildingWhite, CastShadow = false, Parent = lot.model })
	Kit.disc(center.X, center.Z, pad.RadiusStuds, top + pad.LiftStuds, 0.4, { Name = "Pad", Color = Palette.Awning[4], CastShadow = false, Parent = lot.model })
	local padTop = top + pad.LiftStuds
	Kit.disc(center.X, center.Z, c.Jets.RadiusStuds - 3, padTop + 0.06, 0.1, { Name = "Inner", Color = Palette.Water, Decor = true, CastShadow = false, Parent = lot.model })

	local jets = c.Jets
	local spray = Kit.group("Jets", lot.model)
	for step = 1, jets.Count do
		local spot = center + Kit.direction(step * 360 / jets.Count) * jets.RadiusStuds
		local base = Vector3.new(spot.X, padTop, spot.Z)
		Kit.column(base, jets.NozzleStuds[2], jets.NozzleStuds[1], { Name = "Nozzle", Color = Palette.BuildingWhite, Decor = true, CastShadow = false, Parent = spray })
		Kit.column(base, jets.HeightsStuds[step % 2 + 1], jets.WaterStuds, {
			Name = "Spray",
			Color = Palette.Water,
			Transparency = jets.Transparency,
			Decor = true,
			CastShadow = false,
			Parent = spray,
		})
	end

	local f = c.Fountain
	local fountain = Kit.group("Fountain", lot.model)
	local foot = Vector3.new(center.X, padTop, center.Z)
	Kit.column(foot, f.StemStuds[2], f.StemStuds[1], { Name = "Stem", Color = Palette.BuildingWhite, Parent = fountain })
	Kit.column(foot + UP * f.StemStuds[2], f.CapStuds[2], f.CapStuds[1], { Name = "Cap", Color = Palette.Awning[3], Parent = fountain })
	Kit.column(foot + UP * (f.StemStuds[2] - f.CurtainHeightStuds), f.CurtainHeightStuds, f.CurtainStuds, {
		Name = "Curtain",
		Color = Palette.Water,
		Transparency = f.CurtainTransparency,
		Decor = true,
		CastShadow = false,
		Parent = fountain,
	})
	Kit.ball(foot + UP * (f.StemStuds[2] + f.CapStuds[2] + f.FinialStuds * 0.3), f.FinialStuds, { Name = "Finial", Color = Palette.Awning[1], Decor = true, CastShadow = false, Parent = fountain })

	local arch = c.ArchStuds
	for index, at in c.Arches do
		local group = Kit.group(`Arch{index}`, lot.model)
		local last: Vector3? = nil
		for step = 0, arch.Pieces do
			local angle = math.pi * step / arch.Pieces
			local point = lot.at(at[1] - math.cos(angle) * arch.SpanStuds / 2, top + math.sin(angle) * arch.HeightStuds, at[2])
			if last then
				Kit.rod(last, point, arch.PipeStuds, { Name = "Pipe", Color = if index % 2 == 0 then Palette.Awning[2] else Palette.Awning[1], Parent = group })
			end
			last = point
		end
	end

	for index, spot in c.Umbrellas do
		local base = lot.at(spot[1], top, spot[2])
		m.Props.umbrella(m, lot.model, base, Palette.Awning[(index - 1) % #Palette.Awning + 1])
		if c.TablesUnder then
			m.Props.picnicTable(m, lot.model, facingIn(lot, spot[1], spot[2], 0))
		end
	end

	entrances(lot)
	furnish(lot)
	palms(lot, folder)
end

local function ballCourt(lot: Lot)
	local c, Kit, Palette = lot.config, lot.m.Kit, lot.m.Palette
	local top = lot.top
	surface(lot, Palette.Asphalt)
	local court = c.Court
	local cw, cd = court.SizeStuds[1] / 2, court.SizeStuds[2] / 2
	local courtTop = top + court.LiftStuds
	lot.box(-cw, -cd, cw, cd, courtTop - 0.3, courtTop, { Name = "Court", Color = Palette.Court, CastShadow = false })
	local key = court.KeyStuds
	for _, side in { -1, 1 } do
		local x1 = side * cw
		local x0 = side * (cw - key[1])
		lot.box(math.min(x0, x1), -key[2] / 2, math.max(x0, x1), key[2] / 2, courtTop - 0.3, courtTop + 0.03, { Name = "Key", Color = Palette.Awning[1], Decor = true, CastShadow = false })
	end
	local line = court.LineStuds
	local lineTop = courtTop + 0.1
	local function paint(x0: number, z0: number, x1: number, z1: number)
		lot.box(x0, z0, x1, z1, lineTop - 0.1, lineTop, { Name = "Line", Color = Palette.LanePaint, Decor = true, CastShadow = false })
	end
	paint(-cw, -cd, cw, -cd + line)
	paint(-cw, cd - line, cw, cd)
	paint(-cw, -cd, -cw + line, cd)
	paint(cw - line, -cd, cw, cd)
	paint(-line / 2, -cd, line / 2, cd)
	local mid = lot.at(0, 0, 0)
	Kit.disc(mid.X, mid.Z, court.CircleStuds / 2, lineTop, 0.1, { Name = "Circle", Color = Palette.LanePaint, Decor = true, CastShadow = false, Parent = lot.model })
	Kit.disc(mid.X, mid.Z, court.CircleStuds / 2 - line, lineTop + 0.05, 0.1, { Name = "CircleInner", Color = Palette.Court, Decor = true, CastShadow = false, Parent = lot.model })

	local h = c.Hoop
	for _, side in { -1, 1 } do
		local hoop = Kit.group("Hoop", lot.model)
		local px = side * (cw + h.SetbackStuds)
		Kit.column(lot.at(px, top, 0), h.PoleStuds[2], h.PoleStuds[1], { Name = "Pole", Color = Palette.MetalDark, Parent = hoop })
		local bx = px - side * h.ArmStuds
		Kit.beam(lot.at(px, top + h.PoleStuds[2] - 0.5, 0), lot.at(bx, top + h.PoleStuds[2] - 0.5, 0), 0.5, 0.5, { Name = "Arm", Color = Palette.MetalDark, Decor = true, CastShadow = false, Parent = hoop })
		local board = h.BoardStuds
		lot.box(bx - board[3] / 2, -board[1] / 2, bx + board[3] / 2, board[1] / 2, top + h.BoardBottomStuds, top + h.BoardBottomStuds + board[2], { Name = "Board", Color = Palette.BuildingWhite, Parent = hoop })
		local sq = h.SquareStuds
		local fx = bx - side * (board[3] / 2 + sq[3] / 2)
		lot.box(fx - sq[3] / 2, -sq[1] / 2, fx + sq[3] / 2, sq[1] / 2, top + h.BoardBottomStuds + 0.6, top + h.BoardBottomStuds + 0.6 + sq[2], { Name = "Square", Color = Palette.Awning[1], Decor = true, CastShadow = false, Parent = hoop })
		local rim = h.RimStuds
		local rimCenter = lot.at(bx - side * (board[3] / 2 + rim[1] / 2 + 0.2), top + h.BoardBottomStuds + 0.6, 0)
		for step = 1, 8 do
			local a = rimCenter + Kit.direction(step * 45) * (rim[1] / 2)
			local b = rimCenter + Kit.direction(step * 45 + 45) * (rim[1] / 2)
			Kit.beam(a, b, rim[2], rim[2], { Name = "Rim", Color = Palette.Awning[1], Decor = true, CastShadow = false, Parent = hoop })
		end
		Kit.column(rimCenter - UP * 1.4, 1.4, rim[1] * 0.9, { Name = "Net", Color = Palette.BuildingWhite, Transparency = 0.55, Decor = true, CastShadow = false, Parent = hoop })
	end

	local fence = c.Fence
	local s = c.Surface
	local hx, hz = s[1] / 2 - 0.5, s[2] / 2 - 0.5
	local corners = { { -hx, -hz }, { hx, -hz }, { hx, hz }, { -hx, hz } }
	local wall = Kit.group("Fence", lot.model)
	local gapHalf = fence.GapStuds / 2
	for index = 1, 4 do
		local a, b = corners[index], corners[index % 4 + 1]
		local length = math.sqrt((b[1] - a[1]) ^ 2 + (b[2] - a[2]) ^ 2)
		local count = math.ceil(length / fence.PostEveryStuds)
		local entrance = index == 3
		for step = 0, count - 1 do
			local t0, t1 = step / count, (step + 1) / count
			local x0, z0 = a[1] + (b[1] - a[1]) * t0, a[2] + (b[2] - a[2]) * t0
			local x1, z1 = a[1] + (b[1] - a[1]) * t1, a[2] + (b[2] - a[2]) * t1
			Kit.column(lot.at(x0, top, z0), fence.HeightStuds, fence.PostStuds, { Name = "Post", Color = Palette.MetalDark, Parent = wall })
			local midX = (x0 + x1) / 2
			if entrance and math.abs(midX) < gapHalf then
				continue
			end
			local pa, pb = lot.at(x0, top + fence.HeightStuds / 2, z0), lot.at(x1, top + fence.HeightStuds / 2, z1)
			Kit.beam(pa, pb, 0.15, fence.HeightStuds - 0.4, { Name = "Panel", Color = Palette.MetalDark, Transparency = fence.PanelTransparency, CastShadow = false, Parent = wall })
			Kit.beam(pa + UP * (fence.HeightStuds / 2), pb + UP * (fence.HeightStuds / 2), fence.RailStuds, fence.RailStuds, { Name = "Rail", Color = Palette.MetalDark, Decor = true, CastShadow = false, Parent = wall })
		end
	end

	entrances(lot)
	furnish(lot)
end

local function cornerMarket(lot: Lot, folder: Instance)
	local m, c, Kit, Palette, Theme = lot.m, lot.config, lot.m.Kit, lot.m.Palette, lot.m.Theme
	local top = lot.top
	local court = c.Forecourt
	local thickness = m.World.LoopLots.PadThicknessStuds
	local pad = lot.box(court[1], court[2], court[3], c.Building.Rect[4] + 1, top - thickness, top, { Name = "Forecourt", Color = Palette.Concrete, CastShadow = false })
	lot.model.PrimaryPart = pad

	local b = c.Building
	local x0, z0, x1, z1 = b.Rect[1], b.Rect[2], b.Rect[3], b.Rect[4]
	local height = b.WallHeightStuds
	local wallTop = top + height
	local trim = Palette.Awning[2]
	local function wall(ax0: number, az0: number, ax1: number, az1: number, y0: number, y1: number, name: string?)
		lot.box(ax0, az0, ax1, az1, top + y0, top + y1, { Name = name or "Wall", Color = Palette.BuildingWhite })
	end
	local g = c.Glass
	local door = c.Door
	wall(x0, z0, g.From, z0 + 1, 0, height)
	wall(g.To, z0, x1, z0 + 1, 0, height)
	wall(g.From, z0, g.To, z0 + 1, g.Top, height)
	wall(g.From, z0, -door.WidthStuds / 2, z0 + 1, 0, g.Bottom)
	wall(door.WidthStuds / 2, z0, g.To, z0 + 1, 0, g.Bottom)
	wall(-door.WidthStuds / 2, z0, door.WidthStuds / 2, z0 + 1, door.HeightStuds, g.Top)
	wall(x0, z1 - 1, x1, z1, 0, height)
	local proud, frameWidth = c.ProudStuds, c.FrameStuds
	local backRise = c.BackWindowRise
	for _, window in c.BackWindows do
		local pane = lot.box(window[1], z1, window[2], z1 + proud, top + backRise[1], top + backRise[2], { Name = "Pane", Color = Palette.WindowDay, CastShadow = false })
		pane:AddTag("LitWindow")
		local function strip(ax0: number, ax1: number, y0: number, y1: number)
			lot.box(ax0, z1, ax1, z1 + proud * 1.5, top + y0, top + y1, { Name = "WindowFrame", Color = Palette.Awning[2], Decor = true, CastShadow = false })
		end
		strip(window[1] - frameWidth, window[2] + frameWidth, backRise[1] - frameWidth, backRise[1])
		strip(window[1] - frameWidth, window[2] + frameWidth, backRise[2], backRise[2] + frameWidth)
		strip(window[1] - frameWidth, window[1], backRise[1], backRise[2])
		strip(window[2], window[2] + frameWidth, backRise[1], backRise[2])
	end
	local backDoor = c.BackDoor
	lot.box(backDoor.X - backDoor.WidthStuds / 2, z1, backDoor.X + backDoor.WidthStuds / 2, z1 + proud, top, top + backDoor.HeightStuds, { Name = "BackDoor", Color = Palette.MetalDark, CastShadow = false })
	local hood = backDoor.HoodStuds
	lot.box(backDoor.X - hood[1] / 2, z1, backDoor.X + hood[1] / 2, z1 + hood[2], top + backDoor.HeightStuds + 0.6, top + backDoor.HeightStuds + 0.6 + hood[3], { Name = "Hood", Color = Palette.Awning[2] })
	local rise = c.SideWindowRise
	for _, side in { -1, 1 } do
		local xa = if side < 0 then x0 else x1 - 1
		local xb = xa + 1
		local cursor = z0 + 1
		for _, window in c.SideWindows do
			wall(xa, cursor, xb, window[1], 0, height)
			wall(xa, window[1], xb, window[2], 0, rise[1])
			wall(xa, window[1], xb, window[2], rise[2], height)
			local pane = lot.box(xa + 0.3, window[1], xb - 0.3, window[2], top + rise[1], top + rise[2], {
				Name = "Pane",
				Color = Palette.WindowDay,
				Transparency = 0.2,
				CastShadow = false,
			})
			pane:AddTag("LitWindow")
			cursor = window[2]
		end
		wall(xa, cursor, xb, z1 - 1, 0, height)
	end
	lot.box(x0 - 0.15, z0 - 0.15, x1 + 0.15, z1 + 0.15, top, top + b.BaseStuds, { Name = "Base", Color = trim, Decor = true, CastShadow = false })
	lot.box(x0, z0, x1, z1, wallTop - 0.8, wallTop, { Name = "Roof", Color = Palette.Concrete })
	local cap = b.ParapetStuds
	lot.box(x0 - 0.3, z0 - 0.3, x1 + 0.3, z0 - 0.3 + cap[1], wallTop, wallTop + cap[2] + 0.6, { Name = "Parapet", Color = trim })
	lot.box(x0 - 0.3, z1 + 0.3 - cap[1], x1 + 0.3, z1 + 0.3, wallTop, wallTop + cap[2] + 0.6, { Name = "Parapet", Color = trim })
	lot.box(x0 - 0.3, z0 - 0.3, x0 - 0.3 + cap[1], z1 + 0.3, wallTop, wallTop + cap[2] + 0.6, { Name = "Parapet", Color = trim })
	lot.box(x1 + 0.3 - cap[1], z0 - 0.3, x1 + 0.3, z1 + 0.3, wallTop, wallTop + cap[2] + 0.6, { Name = "Parapet", Color = trim })
	for _, unit in c.RoofUnits do
		lot.box(unit[1] - unit[3] / 2, unit[2] - unit[4] / 2, unit[1] + unit[3] / 2, unit[2] + unit[4] / 2, wallTop, wallTop + unit[5], { Name = "RoofUnit", Color = Palette.Stone, CastShadow = false })
	end

	lot.box(g.From, z0 + 1, g.To, z1 - 1, top, top + 0.1, { Name = "Floor", Color = Palette.Sidewalk, Decor = true, CastShadow = false })
	lot.box(g.From, z0 + 12, g.To, z0 + 13, top, top + height - 1, { Name = "Backdrop", Color = Palette.Sidewalk, Decor = true, CastShadow = false })
	for index, x in { -14, 0, 14 } do
		lot.box(x - 5, z0 + 9, x + 5, z0 + 11, top, top + 6, { Name = "Shelf", Color = Palette.Wood, Decor = true, CastShadow = false })
		for row = 1, 2 do
			lot.box(x - 4.6, z0 + 8.8, x + 4.6, z0 + 9.2, top + row * 2.4, top + row * 2.4 + 1.2, {
				Name = "Goods",
				Color = Palette.Awning[(index + row) % #Palette.Awning + 1],
				Decor = true,
				CastShadow = false,
			})
		end
	end
	local function pane(from: number, to: number)
		local part = lot.box(from, z0 + 0.35, to, z0 + 0.65, top + g.Bottom, top + g.Top, {
			Name = "Glass",
			Color = Palette.WindowDay,
			Transparency = 0.45,
			CastShadow = false,
		})
		part:AddTag("LitWindow")
	end
	pane(g.From, -door.WidthStuds / 2)
	pane(door.WidthStuds / 2, g.To)
	local mullionAt = g.From
	while mullionAt <= g.To + 0.01 do
		if math.abs(mullionAt) < door.WidthStuds / 2 + g.MullionStuds then
			mullionAt += g.MullionEveryStuds
			continue
		end
		lot.box(mullionAt - g.MullionStuds / 2, z0 - 0.1, mullionAt + g.MullionStuds / 2, z0 + 0.4, top + g.Bottom, top + g.Top, { Name = "Mullion", Color = Palette.MetalDark, Decor = true, CastShadow = false })
		mullionAt += g.MullionEveryStuds
	end
	for _, side in { -1, 1 } do
		local x = side * door.WidthStuds / 2
		lot.box(x - g.FrameStuds / 2, z0 - 0.15, x + g.FrameStuds / 2, z0 + 1, top, top + door.HeightStuds, { Name = "DoorFrame", Color = Palette.MetalDark, Decor = true, CastShadow = false })
	end

	local aw = c.Awning
	local each = (aw.To - aw.From) / aw.Stripes
	local slope = math.atan2(aw.High - aw.Low, aw.Reach)
	local length = math.sqrt(aw.Reach ^ 2 + (aw.High - aw.Low) ^ 2)
	for stripe = 1, aw.Stripes do
		local x = aw.From + (stripe - 0.5) * each
		Kit.part({
			Name = "Awning",
			Size = Vector3.new(each, aw.ThicknessStuds, length),
			CFrame = lot.frame * CFrame.new(x, top + (aw.High + aw.Low) / 2, z0 - aw.Reach / 2) * CFrame.Angles(-slope, 0, 0),
			Color = if stripe % 2 == 1 then Palette.Awning[1] else Palette.BuildingWhite,
			Parent = lot.model,
		})
	end
	lot.box(aw.From, z0 - aw.Reach - 0.15, aw.To, z0 - aw.Reach + 0.15, top + aw.Low - 1, top + aw.Low, { Name = "Valance", Color = Palette.Awning[1], Decor = true, CastShadow = false })

	local sign = c.Sign
	local size = sign.SizeStuds
	local board = Kit.part({
		Name = "Sign",
		Size = Vector3.new(size[1], size[2], size[3]),
		CFrame = lot.frame * CFrame.new(0, top + sign.BottomStuds + size[2] / 2, z0 - 0.3),
		Color = Palette.SignBoard,
		Parent = lot.model,
	})
	local gui = Instance.new("SurfaceGui")
	gui.Name = "Face"
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = sign.PixelsPerStud
	gui.LightInfluence = 1
	gui.Parent = board
	local label = Instance.new("TextLabel")
	label.Name = "Title"
	label.BackgroundTransparency = 1
	label.AnchorPoint = Vector2.new(0.5, 0.5)
	label.Position = UDim2.fromScale(0.5, 0.5)
	label.Size = UDim2.fromScale(0.92, sign.TextShare)
	label.Text = lot.row.Name
	label.TextScaled = true
	label.TextColor3 = Kit.color(Palette.SignText)
	label.FontFace = Font.fromName(Theme.Font.Family, (Enum.FontWeight :: any)[Theme.Font.Display])
	label.Parent = gui
	board:AddTag("NeonSign")

	local stalls = c.Stalls
	local lineTop = top + 0.06
	for _, side in { -1, 1 } do
		for step = 0, stalls.Count do
			local x = side * (stalls.WalkwayStuds / 2 + step * stalls.WidthStuds)
			lot.box(x - stalls.LineStuds / 2, court[2], x + stalls.LineStuds / 2, court[2] + stalls.DepthStuds, lineTop - 0.1, lineTop, { Name = "StallLine", Color = Palette.LanePaint, Decor = true, CastShadow = false })
		end
	end
	local planter = c.PlanterStuds
	for index, spot in c.Planters do
		lot.box(spot[1] - planter[2] / 2, spot[2] - planter[1] / 2, spot[1] + planter[2] / 2, spot[2] + planter[1] / 2, top, top + planter[3], { Name = "Planter", Color = Palette.Wood })
		for step = -1, 1, 2 do
			m.Props.bush(m, lot.model, lot.at(spot[1], top + planter[3] - 0.6, spot[2] + step * planter[1] / 4), index * 3 + step)
		end
	end

	local spot = lot.at(0, top + c.DoorPointStuds / 2, z0 - c.DoorPointStuds)
	local point = Kit.part({
		Name = "DoorPoint",
		Size = Vector3.new(c.DoorPointStuds, c.DoorPointStuds, c.DoorPointStuds),
		CFrame = CFrame.lookAt(spot, spot + lot.frame.LookVector),
		Transparency = 1,
		Decor = true,
		CastShadow = false,
		Tag = "DoorPoint",
		Parent = lot.model,
	})
	point:SetAttribute("Zone", lot.row.Zone)

	entrances(lot)
	furnish(lot)
	palms(lot, folder)
end

local builders: { [string]: (lot: Lot, folder: Instance) -> () } = {
	playground = playground,
	splash_park = splashPark,
	ball_court = ballCourt,
	corner_market = cornerMarket,
}

local function rowOf(World: any, id: string): any
	for _, row in World.Landmarks do
		if row.Id == id then
			return row
		end
	end
	error(`BuildLandmarks: no landmark {id}`, 0)
end

local function steps(ctx: Ctx): { Args }
	local World = ctx.load(game.ReplicatedStorage.Source.Shared.Config.World)
	local list: { Args } = {}
	for _, row in World.Landmarks do
		if builders[row.Id] then
			table.insert(list, { Step = "landmark", Id = row.Id })
		end
	end
	return list
end

local function run(ctx: Ctx, args: Args?)
	assert(args and args.Id, "BuildLandmarks: give a landmark id")
	local build = builders[args.Id]
	assert(build, `BuildLandmarks: {args.Id} has no builder yet`)
	local m = modules(ctx)
	local row = rowOf(m.World, args.Id)
	local kit = m.Kit.new(`{BUILDER}:{args.Id}`)
	local removed = kit:clear()
	local folder = m.Kit.folder(row.Zone, "Landmarks")
	local lot = lotOf(m, kit, row)
	build(lot, folder)
	lot.model.Parent = folder
	local report = kit:report()
	report.Step = "landmark"
	report.Id = args.Id
	report.Removed = removed
	return report
end

return { run = run, steps = steps }
