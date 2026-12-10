--!strict
-- The roads of Shared/PathRoads: bridges on piers, Redwood Road's climb, the landing link, Caldera Road on its shelf,
-- the pads where they meet other roads, and the notch at the top of the volcano with its stair down into the crater.
type Ctx = { load: (ModuleScript) -> any }
type Args = { Step: string, Road: string? }

local BUILDER = "BuildPaths"

local function modules(ctx: Ctx)
	local Shared = game.ReplicatedStorage.Source.Shared
	local Build = game.ServerScriptService.Source.Build
	local m = {
		World = ctx.load(Shared.Config.World),
		Palette = ctx.load(Shared.Config.WorldPalette),
		Lighting = ctx.load(Shared.Config.Lighting),
		Plan = ctx.load(Shared.RoadPlan),
		Layout = ctx.load(Shared.RoadLayout),
		PathRoads = ctx.load(Shared.PathRoads),
		Kit = ctx.load(Build.Kit),
		Props = ctx.load(Build.Props),
		Ground = ctx.load(Build.Ground),
		Paths = {} :: { [string]: any },
	}
	m.Paths = m.PathRoads.build(m.World, m.Plan)
	return m
end

local function colorOf(m: any, path: string): string
	local value = m.Palette
	for piece in string.gmatch(path, "[^%.]+") do
		value = value[tonumber(piece) or piece]
	end
	assert(type(value) == "string", `BuildPaths: no palette color {path}`)
	return value
end

type Group = { From: number, To: number, Frame: CFrame, Length: number, ExtA: number, ExtB: number, S0: number, S1: number }

-- Runs of samples that one straight box can carry: the heading, grade and bank stay within the build's steps.
local function groups(m: any, path: any, top: (number) -> number): { Group }
	local build = m.World.PathBuild
	local samples = path.Samples
	local function grade(index: number): number
		local a, b = samples[index], samples[index + 1]
		return if b.S > a.S then (b.Y - a.Y) / (b.S - a.S) else 0
	end
	local function heading(index: number): number
		return math.atan2(samples[index].DX, -samples[index].DZ)
	end
	local function turned(a: number, b: number): number
		local d = (b - a + math.pi) % (2 * math.pi) - math.pi
		return math.abs(math.deg(d))
	end
	local list: { Group } = {}
	local index = 1
	local count = #samples
	while index < count do
		local last = index + 1
		while last < count do
			local candidate = last + 1
			if turned(heading(index), heading(candidate)) > build.BoxTurnDeg then
				break
			end
			if math.abs(grade(candidate - 1) - grade(index)) > build.BoxGradeStep then
				break
			end
			if math.abs(samples[candidate].Bank - samples[index].Bank) > build.BoxBankStepDeg then
				break
			end
			if samples[candidate].S - samples[index].S > build.BoxMaxStuds then
				break
			end
			last = candidate
		end
		local a, b = samples[index], samples[last]
		local pa = Vector3.new(a.X, top(a.Y), a.Z)
		local pb = Vector3.new(b.X, top(b.Y), b.Z)
		local bank = (a.Bank + b.Bank) / 2
		local frame = CFrame.lookAt((pa + pb) / 2, pb) * CFrame.Angles(0, 0, -math.rad(bank))
		table.insert(list, { From = index, To = last, Frame = frame, Length = (pb - pa).Magnitude, ExtA = 0, ExtB = 0, S0 = a.S, S1 = b.S })
		index = last
	end
	for k = 1, #list - 1 do
		local a, b = list[k].Frame.LookVector, list[k + 1].Frame.LookVector
		local flatA = Vector3.new(a.X, 0, a.Z).Unit
		local flatB = Vector3.new(b.X, 0, b.Z).Unit
		local angle = math.acos(math.clamp(flatA:Dot(flatB), -1, 1))
		local ext = path.Half * math.tan(angle / 2) + 0.05
		list[k].ExtB = ext
		list[k + 1].ExtA = ext
	end
	-- A box's end face is square to its chord, so where a path ends on a bend the face leaves a wedge open against the deck it meets.
	local function endExt(group: Group, sample: any): number
		local look = group.Frame.LookVector
		local flat = Vector3.new(look.X, 0, look.Z).Unit
		local angle = math.acos(math.clamp(flat:Dot(Vector3.new(sample.DX, 0, sample.DZ).Unit), -1, 1))
		return if angle > 1e-4 then path.Half * math.tan(angle) + 0.05 else 0
	end
	if #list > 0 then
		list[1].ExtA = endExt(list[1], samples[1])
		list[#list].ExtB = endExt(list[#list], samples[count])
	end
	return list
end

-- A point on the group's top face: across (positive right) and along from its start.
local function onTop(group: Group, across: number, along: number): CFrame
	return group.Frame * CFrame.new(across, 0, group.Length / 2 - along)
end

-- A box lying on the group's frame, from offset a to b across, from along u0 to u1, its top at lift above the deck top.
local function strip(m: any, group: Group, a: number, b: number, u0: number, u1: number, lift: number, height: number, props: { [string]: any }): Part
	local width = math.abs(b - a)
	local length = u1 - u0
	props.Size = Vector3.new(width, height, length)
	props.CFrame = onTop(group, (a + b) / 2, (u0 + u1) / 2) * CFrame.new(0, lift - height / 2, 0)
	return m.Kit.part(props)
end

-- The downhill side, and whether the ground is level across the road there (the plateau, where Redwood Road is a plain road).
local function sideOfDownhill(m: any, path: any, group: Group): (number, boolean)
	local World = m.World
	local probe = path.Half + World.RoadCutMarginStuds + 4
	local mid = onTop(group, 0, group.Length / 2)
	local right = mid.RightVector
	local flatRight = Vector3.new(right.X, 0, right.Z).Unit
	local p = mid.Position
	local r = m.Ground.heightAt(World, p.X + flatRight.X * probe, p.Z + flatRight.Z * probe) or World.SeaFloorY
	local l = m.Ground.heightAt(World, p.X - flatRight.X * probe, p.Z - flatRight.Z * probe) or World.SeaFloorY
	return if r < l then 1 else -1, math.abs(r - l) < World.PathBuild.LevelAcrossStuds
end

local function road(m: any, id: string)
	local World, Kit, Palette = m.World, m.Kit, m.Palette
	local build = World.PathBuild
	local level = m.Layout.levels(World)
	local path = m.Paths[id]
	assert(path, `BuildPaths: {id} is not in RoadPlan.Paths`)
	local kit = Kit.new(`{BUILDER}:{id}`)
	local removed = kit:clear()
	local deckModel = Kit.static(kit:model(id, nil))
	local marks = Kit.static(kit:model(id .. "_Markings", nil))
	local sides = Kit.static(kit:model(id .. "_Sides", nil))
	local propsFolder = Kit.folder(path.Zone, "Props")
	local kind = path.Kind
	local half = path.Half
	local thickness = build.DeckThicknessStuds[kind] or World.RoadBuild.DeckThicknessStuds
	local function top(y: number): number
		return level.DeckTop + y
	end
	local list = groups(m, path, top)
	local markThick = World.MarkingThicknessStuds
	local line = World.RoadBuild.LineWidthStuds
	local lane = World.LaneWidth

	-- Ends that sit under a pad carry no rail, lamp or marking.
	local padReach: { number } = { 0, 0 }
	for index, ending in path.Ends do
		if ending == "pad" then
			padReach[index] = half + build.PadExtraStuds
		elseif ending == "notch" then
			padReach[index] = build.Notch.RadiusStuds
		end
	end
	local function clearOfPads(s: number): boolean
		return s >= padReach[1] and s <= path.Length - padReach[2]
	end

	local downhill: { number } = {}
	local level: { boolean } = {}
	for k, group in list do
		strip(m, group, -half, half, -group.ExtA, group.Length + group.ExtB, 0, thickness, {
			Name = "Deck",
			Color = Palette.Asphalt,
			Tag = World.RoadBuild.DeckTag,
			Parent = deckModel,
		})
		if kind == "hill" then
			downhill[k], level[k] = sideOfDownhill(m, path, group)
		elseif kind == "spiral" then
			downhill[k] = if path.Samples[group.From].Turn > 0 then -1 else 1
		end
		if k % 40 == 0 then
			task.wait()
		end
	end
	task.wait()

	local railFrom, railTo = padReach[1], path.Length - padReach[2]
	local function span(group: Group, from: number?, to: number?): (number?, number?)
		local a, b = from or railFrom, to or railTo
		local scale = group.Length / math.max(group.S1 - group.S0, 1e-6)
		local u0 = math.max(a - group.S0, 0) * scale - (if group.S0 >= a then group.ExtA else 0)
		local u1 = math.min(b - group.S0, group.S1 - group.S0) * scale + (if group.S1 <= b then group.ExtB else 0)
		if u1 <= u0 then
			return nil, nil
		end
		return u0, u1
	end

	-- Lane lines: an edge line along each lane's outer side and a dashed center, clear of the pads.
	local dash, gap = World.RoadBuild.DashLengthStuds, World.RoadBuild.DashGapStuds
	for _, group in list do
		local u0, u1 = span(group)
		if not (u0 and u1) then
			continue
		end
		for _, side in { -1, 1 } do
			strip(m, group, side * lane - line / 2, side * lane + line / 2, u0, u1, markThick, markThick, {
				Name = "EdgeLine",
				Color = Palette.LanePaint,
				Decor = true,
				CastShadow = false,
				Parent = marks,
			})
		end
	end
	local stride = dash + gap
	local s = padReach[1] + gap
	local g = 1
	while s + dash <= path.Length - padReach[2] do
		local middle = s + dash / 2
		while g < #list and list[g].S1 < middle do
			g += 1
		end
		local group = list[g]
		local scale = group.Length / math.max(group.S1 - group.S0, 1e-6)
		local u = (middle - group.S0) * scale
		strip(m, group, -line / 2, line / 2, u - dash / 2, u + dash / 2, markThick, markThick, {
			Name = "CenterDash",
			Color = Palette.LanePaint,
			Decor = true,
			CastShadow = false,
			Parent = marks,
		})
		s += stride
	end
	task.wait()

	-- Sides: parapets and a girder on bridges, guard rails on the link and on the hill's downhill side, walls on Caldera Road.
	local rail = build.GuardRail
	local function guardRail(group: Group, side: number, u0: number, u1: number)
		local x = side * (half - rail.InsetStuds)
		strip(m, group, x - rail.BeamStuds[1] / 2, x + rail.BeamStuds[1] / 2, u0, u1, rail.BeamHeightStuds + rail.BeamStuds[2] / 2, rail.BeamStuds[2], {
			Name = "RailBeam",
			Color = colorOf(m, rail.Beam),
			CastShadow = false,
			Parent = sides,
		})
	end
	local function railPosts(side: number, from: number, to: number, base: (Group, number, number) -> CFrame)
		local count = math.max(1, math.floor((to - from) / rail.PostEveryStuds))
		local gi = 1
		for k = 0, count do
			local at = from + (to - from) * k / count
			while gi < #list and list[gi].S1 < at do
				gi += 1
			end
			local group = list[gi]
			local scale = group.Length / math.max(group.S1 - group.S0, 1e-6)
			local frame = base(group, side, (at - group.S0) * scale)
			Kit.part({
				Name = "RailPost",
				Size = Vector3.new(rail.PostStuds, rail.PostHeightStuds, rail.PostStuds),
				CFrame = CFrame.new(frame.Position + Vector3.yAxis * (rail.PostHeightStuds / 2)),
				Color = colorOf(m, rail.Post),
				CastShadow = false,
				Parent = sides,
			})
		end
	end
	local railSides: { [number]: boolean } = {}

	if kind == "bridge" then
		local parapet = build.Parapet
		local girder = build.Girder
		for k, group in list do
			strip(m, group, -half * girder.WidthShare, half * girder.WidthShare, -group.ExtA, group.Length + group.ExtB, -thickness, girder.DepthStuds, {
				Name = "Girder",
				Color = colorOf(m, girder.Color),
				Parent = sides,
			})
			local u0, u1 = span(group)
			if u0 and u1 then
				for _, side in { -1, 1 } do
					local inner = side * (half - parapet.WidthStuds)
					strip(m, group, inner, side * half, u0, u1, parapet.HeightStuds, parapet.HeightStuds + thickness, {
						Name = "Parapet",
						Color = colorOf(m, parapet.Color),
						Parent = sides,
					})
					strip(m, group, inner - side * 0.15, side * (half + 0.15), u0, u1, parapet.HeightStuds + parapet.CapStuds, parapet.CapStuds, {
						Name = "ParapetCap",
						Color = colorOf(m, parapet.Cap),
						CastShadow = false,
						Parent = sides,
					})
				end
			end
			if k % 30 == 0 then
				task.wait()
			end
		end
		task.wait()

		local pier = build.Pier
		local piers = 0
		local at = pier.EveryStuds / 2
		while at < path.Length do
			local sample = m.PathRoads.at(path, at)
			local deckBottom = top(sample.Y) - thickness - girder.DepthStuds
			local right = Vector3.new(-sample.DZ, 0, sample.DX)
			local placed = 0
			for _, side in { -1, 1 } do
				local p = Vector3.new(sample.X, 0, sample.Z) + right * side * half * pier.InsetShare
				local ground = m.Ground.surfaceAt(World, p.X, p.Z)
				if deckBottom - ground >= pier.MinClearStuds then
					Kit.column(Vector3.new(p.X, ground - pier.SinkStuds, p.Z), deckBottom - ground + pier.SinkStuds, pier.DiameterStuds, {
						Name = "Pier",
						Color = colorOf(m, pier.Color),
						Parent = sides,
					})
					placed += 1
				end
			end
			if placed == 2 then
				local center = Vector3.new(sample.X, deckBottom - pier.CapStuds[2] / 2, sample.Z)
				local reach = half * pier.InsetShare + pier.DiameterStuds / 2 + pier.CapStuds[1] / 2
				Kit.beam(center - right * reach, center + right * reach, pier.CapStuds[1], pier.CapStuds[2], {
					Name = "PierCap",
					Color = colorOf(m, pier.Color),
					Parent = sides,
				})
				piers += 1
			end
			at += pier.EveryStuds
		end
		task.wait()
	elseif kind == "link" or kind == "hill" then
		for k, group in list do
			local u0, u1 = span(group)
			if u0 and u1 then
				for _, side in { -1, 1 } do
					if kind == "link" or (downhill[k] == side and not level[k]) then
						guardRail(group, side, u0, u1)
						railSides[side] = true
					end
				end
			end
		end
		for side in railSides do
			if kind == "link" then
				railPosts(side, railFrom, railTo, function(group: Group, sideOf: number, along: number): CFrame
					return onTop(group, sideOf * (half - rail.InsetStuds), along)
				end)
			end
		end
		if kind == "hill" then
			local gi = 1
			local count = math.max(1, math.floor((railTo - railFrom) / rail.PostEveryStuds))
			for k = 0, count do
				local at = railFrom + (railTo - railFrom) * k / count
				while gi < #list and list[gi].S1 < at do
					gi += 1
				end
				local group = list[gi]
				if level[gi] then
					continue
				end
				local side = downhill[gi]
				local scale = group.Length / math.max(group.S1 - group.S0, 1e-6)
				local frame = onTop(group, side * (half - rail.InsetStuds), (at - group.S0) * scale)
				Kit.part({
					Name = "RailPost",
					Size = Vector3.new(rail.PostStuds, rail.PostHeightStuds, rail.PostStuds),
					CFrame = CFrame.new(frame.Position + Vector3.yAxis * (rail.PostHeightStuds / 2)),
					Color = colorOf(m, rail.Post),
					CastShadow = false,
					Parent = sides,
				})
			end
		end
		task.wait()
	elseif kind == "spiral" then
		local wall = build.Spiral
		for k, group in list do
			local up = -downhill[k]
			local outer = half + wall.WallThicknessStuds
			local mid = onTop(group, 0, group.Length / 2)
			local right = mid.RightVector
			local flat = Vector3.new(right.X, 0, right.Z).Unit
			local highest, lowest = -math.huge, math.huge
			for _, share in { 0, 0.5, 1 } do
				local p = onTop(group, 0, group.Length * share).Position
				local upHere = m.Ground.heightAt(World, p.X + flat.X * up * (outer + 4), p.Z + flat.Z * up * (outer + 4)) or p.Y
				local downHere = m.Ground.heightAt(World, p.X - flat.X * up * (outer + 1), p.Z - flat.Z * up * (outer + 1)) or World.SeaFloorY
				highest = math.max(highest, upHere - p.Y)
				lowest = math.min(lowest, downHere - p.Y)
			end
			-- The walls stop at a pad's edge, as they would stand up through the pad; the notch end keeps them.
			local u0, u1 = span(group, if path.Ends[1] == "pad" then padReach[1] else -math.huge, if path.Ends[2] == "pad" then path.Length - padReach[2] else math.huge)
			if not (u0 and u1) then
				continue
			end
			local rise = math.max(highest + wall.UphillLipStuds, wall.UphillLipStuds)
			strip(m, group, up * half, up * outer, u0, u1, rise, rise + thickness, {
				Name = "CutWall",
				Color = colorOf(m, wall.Wall),
				Material = Enum.Material.Basalt,
				Parent = sides,
			})
			local drop = math.min(lowest - wall.DownhillSinkStuds, -thickness)
			strip(m, group, -up * half, -up * outer, u0, u1, 0, -drop, {
				Name = "ShelfWall",
				Color = colorOf(m, wall.Wall),
				Material = Enum.Material.Basalt,
				Parent = sides,
			})
			local su0, su1 = span(group)
			if su0 and su1 then
				guardRail(group, -up, su0, su1)
				strip(m, group, -up * half, -up * outer, su0, su1, 0.4, 0.4, {
					Name = "ShelfCap",
					Color = colorOf(m, wall.Cap),
					CastShadow = false,
					Parent = sides,
				})
			end
			if k % 30 == 0 then
				task.wait()
			end
		end
		local gi = 1
		local count = math.max(1, math.floor((railTo - railFrom) / rail.PostEveryStuds))
		for k = 0, count do
			local at = railFrom + (railTo - railFrom) * k / count
			while gi < #list and list[gi].S1 < at do
				gi += 1
			end
			local group = list[gi]
			local side = downhill[gi]
			local scale = group.Length / math.max(group.S1 - group.S0, 1e-6)
			local frame = onTop(group, side * (half - rail.InsetStuds), (at - group.S0) * scale)
			Kit.part({
				Name = "RailPost",
				Size = Vector3.new(rail.PostStuds, rail.PostHeightStuds, rail.PostStuds),
				CFrame = CFrame.new(frame.Position + Vector3.yAxis * (rail.PostHeightStuds / 2)),
				Color = colorOf(m, rail.Post),
				CastShadow = false,
				Parent = sides,
			})
		end
		task.wait()
	end

	-- Lamps: both sides staggered on bridges and the link, on the uphill side of the hill, on the outer wall of Caldera Road.
	local lamps = 0
	local every = build.LampEveryStuds[kind] or World.BlockLampSpacing
	local inset = build.LampInsetStuds
	local function lampAt(at: number, side: number)
		local gi = 1
		while gi < #list and list[gi].S1 < at do
			gi += 1
		end
		local group = list[gi]
		local scale = group.Length / math.max(group.S1 - group.S0, 1e-6)
		local offset = if kind == "bridge"
			then side * (half - build.Parapet.WidthStuds / 2)
			elseif kind == "hill" then side * (half + inset)
			elseif kind == "spiral" then side * (half + build.Spiral.WallThicknessStuds / 2)
			else side * (half - inset)
		local frame = onTop(group, offset, (at - group.S0) * scale)
		local base = frame.Position
		if kind == "bridge" then
			base += Vector3.yAxis * (build.Parapet.HeightStuds + build.Parapet.CapStuds)
		elseif kind == "hill" then
			base += Vector3.yAxis * (World.CurbHeight - 0.2)
		end
		local center = onTop(group, 0, (at - group.S0) * scale).Position
		local bearing = math.deg(math.atan2(center.X - base.X, -(center.Z - base.Z)))
		lamps += 1
		m.Props.lamp(m, kit, `Lamp_{id}_{lamps}`, base, bearing, propsFolder)
	end
	local at = railFrom + every / 2
	local flip = 1
	while at < railTo do
		if kind == "bridge" or kind == "link" then
			lampAt(at, flip)
			flip = -flip
		elseif kind == "hill" then
			local gi = 1
			while gi < #list and list[gi].S1 < at do
				gi += 1
			end
			lampAt(at, -downhill[gi])
			if build.HillLampsBothSides and at + every / 2 < railTo then
				local gj = gi
				while gj < #list and list[gj].S1 < at + every / 2 do
					gj += 1
				end
				lampAt(at + every / 2, downhill[gj])
			end
		elseif kind == "spiral" then
			local gi = 1
			while gi < #list and list[gi].S1 < at do
				gi += 1
			end
			lampAt(at, downhill[gi])
		end
		at += every
	end
	task.wait()

	-- Pads over the meetings with other roads.
	for index, ending in path.Ends do
		if ending ~= "pad" then
			continue
		end
		local sample = if index == 1 then path.Samples[1] else path.Samples[#path.Samples]
		Kit.disc(sample.X, sample.Z, half + build.PadExtraStuds, top(sample.Y) + build.PadLiftStuds, World.RoadBuild.DeckThicknessStuds, {
			Name = "Pad",
			Color = Palette.Asphalt,
			Tag = World.RoadBuild.DeckTag,
			Parent = deckModel,
		})
	end

	local folder = Kit.folder(path.Zone, "Roads")
	deckModel.Parent = folder
	marks.Parent = folder
	sides.Parent = folder
	local report = kit:report()
	report.Step = "path"
	report.Road = id
	report.Removed = removed
	report.Boxes = #list
	report.Length = math.round(path.Length)
	report.Lamps = lamps
	return report
end

-- The notch: paved from Caldera Road's end to the crater's edge, a rail along the edge, and a stair down the crater wall.
local function notch(m: any)
	local World, Kit, Palette = m.World, m.Kit, m.Palette
	local build = World.PathBuild
	local level = m.Layout.levels(World)
	local kit = Kit.new(`{BUILDER}:notch`)
	local removed = kit:clear()
	local found = m.PathRoads.notch(World, m.Paths)
	assert(found, "BuildPaths: no notch without Caldera Road")
	local path = m.Paths.ember_spiral
	local model = Kit.static(kit:model("Notch", nil))
	local stair = build.Stair
	local top = level.DeckTop + found.Y
	local cx, cz = found.Center[1], found.Center[2]
	local b = math.rad(found.Bearing)
	local out = Vector3.new(math.sin(b), 0, -math.cos(b))
	local across = Vector3.new(math.cos(b), 0, math.sin(b))
	local center = Vector3.new(cx, 0, cz)

	-- No pad here: a disc at the road's end hung out over the slope beyond it. The channel paves the turn into the rim.
	local inner = center + out * found.From
	local outer = center + out * found.To
	Kit.beam(inner + Vector3.yAxis * (top - World.RoadBuild.DeckThicknessStuds / 2), outer + Vector3.yAxis * (top - World.RoadBuild.DeckThicknessStuds / 2), found.Half * 2, World.RoadBuild.DeckThicknessStuds, {
		Name = "Channel",
		Color = if build.Notch.Channel then colorOf(m, build.Notch.Channel) else Palette.Asphalt,
		Tag = World.RoadBuild.DeckTag,
		Parent = model,
	})

	-- The stair runs clockwise round the crater wall from beside the channel's mouth down to the floor.
	local crater: any = nil
	for _, entry in World.Land do
		if entry.Id == build.Notch.Land then
			crater = entry
		end
	end
	local floor = crater.CraterY
	local radius = found.From - stair.WidthStuds / 2
	local mouthHalf = math.deg(found.Half / found.From)
	local startDeg = found.Bearing + mouthHalf
	local steps = math.ceil((top - floor) / stair.RiseStuds)
	local stepDeg = math.deg(stair.TreadStuds / radius)
	local stone = colorOf(m, stair.Color)
	local function block(fromDeg: number, toDeg: number, height: number, name: string)
		local mid = math.rad((fromDeg + toDeg) / 2)
		local dir = Vector3.new(math.sin(mid), 0, -math.cos(mid))
		local width = 2 * found.From * math.tan(math.rad((toDeg - fromDeg) / 2)) + 0.1
		local base = center + dir * radius
		local bottom = floor - stair.SinkStuds
		Kit.part({
			Name = name,
			Size = Vector3.new(width, height - bottom, stair.WidthStuds),
			CFrame = CFrame.lookAt(base + Vector3.yAxis * ((height + bottom) / 2), base + Vector3.yAxis * ((height + bottom) / 2) + dir),
			Color = stone,
			Material = Enum.Material.Slate,
			Parent = model,
		})
	end
	block(found.Bearing - mouthHalf, startDeg, top, "Landing")
	for k = 1, steps do
		local height = math.max(floor, top - k * stair.RiseStuds)
		block(startDeg + (k - 1) * stepDeg, startDeg + k * stepDeg, height, "Step")
	end
	local endDeg = startDeg + steps * stepDeg

	-- Rails: along the inner edge of the landing and the stair, and across the channel's mouth beside the landing.
	local railColor = colorOf(m, build.GuardRail.Post)
	local beam = colorOf(m, build.GuardRail.Beam)
	local function railRun(fromDeg: number, toDeg: number, fromTop: number, toTop: number, at: number)
		local pieces = math.max(1, math.ceil((toDeg - fromDeg) / stair.RailStepDeg))
		for k = 0, pieces do
			local deg = fromDeg + (toDeg - fromDeg) * k / pieces
			local dir = Vector3.new(math.sin(math.rad(deg)), 0, -math.cos(math.rad(deg)))
			local height = fromTop + (toTop - fromTop) * k / pieces
			local base = center + dir * at + Vector3.yAxis * height
			Kit.part({
				Name = "RailPost",
				Size = Vector3.new(stair.RailPostStuds, stair.RailHeightStuds, stair.RailPostStuds),
				CFrame = CFrame.new(base + Vector3.yAxis * (stair.RailHeightStuds / 2)),
				Color = railColor,
				CastShadow = false,
				Parent = model,
			})
			if k > 0 then
				local prevDeg = fromDeg + (toDeg - fromDeg) * (k - 1) / pieces
				local prevDir = Vector3.new(math.sin(math.rad(prevDeg)), 0, -math.cos(math.rad(prevDeg)))
				local prevHeight = fromTop + (toTop - fromTop) * (k - 1) / pieces
				local a = center + prevDir * at + Vector3.yAxis * (prevHeight + stair.RailHeightStuds)
				local c = base + Vector3.yAxis * stair.RailHeightStuds
				Kit.beam(a, c, stair.RailBarStuds, stair.RailBarStuds, {
					Name = "RailBar",
					Color = beam,
					CastShadow = false,
					Parent = model,
				})
			end
		end
	end
	local railAt = radius - stair.WidthStuds / 2 + stair.RailInsetStuds
	railRun(found.Bearing - mouthHalf, startDeg, top, top, railAt)
	railRun(startDeg, endDeg, top - stair.RiseStuds, floor, railAt)
	local endDir = Kit.direction(found.Bearing - mouthHalf)
	local closeFrom = center + endDir * railAt + Vector3.yAxis * (top + stair.RailHeightStuds)
	local closeTo = center + endDir * found.From + Vector3.yAxis * (top + stair.RailHeightStuds)
	Kit.beam(closeFrom, closeTo, stair.RailBarStuds, stair.RailBarStuds, {
		Name = "RailBar",
		Color = beam,
		CastShadow = false,
		Parent = model,
	})
	Kit.part({
		Name = "RailPost",
		Size = Vector3.new(stair.RailPostStuds, stair.RailHeightStuds, stair.RailPostStuds),
		CFrame = CFrame.new(closeTo - Vector3.yAxis * (stair.RailHeightStuds / 2)),
		Color = railColor,
		CastShadow = false,
		Parent = model,
	})

	model.Parent = Kit.folder(path.Zone, "Roads")
	local report = kit:report()
	report.Step = "notch"
	report.Removed = removed
	report.Steps = steps
	report.StairEndDeg = math.round(endDeg * 10) / 10
	return report
end

local function steps(ctx: Ctx): { Args }
	local Plan = ctx.load(game.ReplicatedStorage.Source.Shared.RoadPlan)
	local list: { Args } = {}
	for _, row in Plan.Paths or {} do
		table.insert(list, { Step = "path", Road = row.Id })
	end
	table.insert(list, { Step = "notch" })
	return list
end

local function run(ctx: Ctx, args: Args?)
	assert(args, "BuildPaths: give a step")
	local m = modules(ctx)
	if args.Step == "path" then
		return road(m, args.Road :: string)
	elseif args.Step == "notch" then
		return notch(m)
	end
	error("BuildPaths: unknown step " .. tostring(args.Step), 0)
end

return { run = run, steps = steps }
