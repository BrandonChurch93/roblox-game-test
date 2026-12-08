--!strict
type Ctx = { load: (ModuleScript) -> any }
type Args = { Step: string, Id: string }

local BUILDER = "BuildFun"

local function modules(ctx: Ctx)
	local Shared = game.ReplicatedStorage.Source.Shared
	local Build = game.ServerScriptService.Source.Build
	return {
		World = ctx.load(Shared.Config.World),
		Palette = ctx.load(Shared.Config.WorldPalette),
		Kit = ctx.load(Build.Kit),
	}
end

local function colorOf(m: any, path: string): Color3
	local value = m.Palette
	for piece in string.gmatch(path, "[^%.]+") do
		value = value[tonumber(piece) or piece]
	end
	assert(type(value) == "string", `BuildFun: no palette color {path}`)
	return m.Kit.color(value)
end

local function skipped(): { Instance }
	local world = workspace:FindFirstChild("World")
	local proxies = world and world:FindFirstChild("Proxies")
	return if proxies then { proxies } else {}
end

local function groundAt(x: number, z: number, ignore: { Instance }): number
	local params = RaycastParams.new()
	local exclude = skipped()
	for _, item in ignore do
		table.insert(exclude, item)
	end
	params.ExcludeInstances = exclude
	local hit = workspace:Raycast(Vector3.new(x, 150, z), Vector3.new(0, -400, 0), params)
	assert(hit, `BuildFun: no ground at {math.floor(x)}, {math.floor(z)}`)
	return hit.Position.Y
end

local function blockers(frame: CFrame, size: Vector3, ignore: { Instance }): { string }
	local params = OverlapParams.new()
	local exclude = skipped()
	for _, item in ignore do
		table.insert(exclude, item)
	end
	params.ExcludeInstances = exclude
	local names: { string } = {}
	for _, part in workspace:GetPartBoundsInBox(frame, size, params) do
		table.insert(names, part:GetFullName())
	end
	return names
end

local function laneBlockers(lane: any, from: Vector3, travel: Vector3, length: number, width: number, ignore: { Instance }): { string }
	local mid = from + travel * (length / 2)
	local base = groundAt(mid.X, mid.Z, ignore) + lane.LiftStuds + lane.HeightStuds / 2
	local at = Vector3.new(mid.X, base, mid.Z)
	local params = OverlapParams.new()
	local exclude = skipped()
	for _, item in ignore do
		table.insert(exclude, item)
	end
	params.ExcludeInstances = exclude
	local names: { string } = {}
	for _, part in workspace:GetPartBoundsInBox(CFrame.lookAt(at, at + travel), Vector3.new(width + lane.SideStuds * 2, lane.HeightStuds, length), params) do
		if part.CanCollide and not table.find(lane.Ignore, part.Name) then
			table.insert(names, part:GetFullName())
		end
	end
	return names
end

local function jumpOf(World: any, id: string): any
	for _, row in World.FunBuild.Jumps do
		if row.Id == id then
			return row
		end
	end
	error(`BuildFun: no jump {id}`, 0)
end

-- Each piece is placed along the travel direction; an up ramp's thin edge meets the oncoming car.
local function build(m: any, kit: any, row: any): { [string]: any }
	local Kit = m.Kit
	local c = m.World.FunBuild
	local kind = c.Kinds[row.Kind]
	assert(kind, `BuildFun: unknown kind {tostring(row.Kind)}`)
	local look = c.Looks[row.Look]
	local travel = Kit.direction(row.FacingDeg)
	local center = Vector3.new(row.At[1], 0, row.At[2])
	local width, height, ramp = kind.WidthStuds, kind.HeightStuds, kind.RampStuds
	local sink = c.SinkStuds
	local model = Kit.static(kit:model(row.Id, nil))
	model:SetAttribute("Id", row.Id)
	model:AddTag(c.Tag)
	local body = colorOf(m, look.Body)
	local material = (Enum.Material :: any)[look.Material]
	local pieces: { { kind: string, along: number, length: number, up: boolean? } } = {}
	if row.Kind == "kicker" then
		table.insert(pieces, { kind = "ramp", along = 0, length = ramp, up = true })
	elseif row.Kind == "tabletop" then
		local top = kind.TopStuds
		table.insert(pieces, { kind = "ramp", along = -(top + ramp) / 2, length = ramp, up = true })
		table.insert(pieces, { kind = "deck", along = 0, length = top })
		table.insert(pieces, { kind = "ramp", along = (top + ramp) / 2, length = ramp, up = false })
	else
		-- The landing has a back slope, so a car too slow to clear the gap rolls through the dip instead of hitting a wall.
		local deck, gap, back = kind.DeckStuds, kind.GapStuds, kind.BackStuds
		table.insert(pieces, { kind = "ramp", along = -(gap / 2 + deck + ramp / 2), length = ramp, up = true })
		table.insert(pieces, { kind = "deck", along = -(gap / 2 + deck / 2), length = deck })
		table.insert(pieces, { kind = "ramp", along = gap / 2 + back / 2, length = back, up = true })
		table.insert(pieces, { kind = "deck", along = gap / 2 + back + deck / 2, length = deck })
		table.insert(pieces, { kind = "ramp", along = gap / 2 + back + deck + ramp / 2, length = ramp, up = false })
	end
	local footprint = 0
	for _, piece in pieces do
		footprint = math.max(footprint, math.abs(piece.along) + piece.length / 2)
	end
	local blocked = blockers(CFrame.lookAt(center + Vector3.yAxis * (groundAt(center.X, center.Z, {}) + height / 2 + 0.6), center + Vector3.yAxis * (groundAt(center.X, center.Z, {}) + height / 2 + 0.6) + travel), Vector3.new(width, height + 1, footprint * 2), {})
	local first: BasePart? = nil
	for _, piece in pieces do
		local at = center + travel * piece.along
		local base = groundAt(at.X, at.Z, { model }) - sink
		local size = Vector3.new(width, height + sink, piece.length)
		local mid = Vector3.new(at.X, base + size.Y / 2, at.Z)
		local part: BasePart
		if piece.kind == "ramp" then
			local facing = if piece.up then -travel else travel
			part = Kit.wedge({ Name = "Ramp", Size = size, CFrame = CFrame.lookAt(mid, mid + facing), Color = body, Material = material, Parent = model })
		else
			part = Kit.part({ Name = "Deck", Size = size, CFrame = CFrame.lookAt(mid, mid + travel), Color = body, Material = material, Parent = model })
		end
		first = first or part
		-- Stripes mark only a takeoff lip or the landing crest a car aims for, so a car reads the jump from the run-up.
		local edges: { number } = {}
		if row.Kind == "kicker" then
			table.insert(edges, piece.length / 2)
		elseif row.Kind == "tabletop" and piece.kind == "deck" then
			edges = { -piece.length / 2, piece.length / 2 }
		elseif row.Kind == "gap" and piece.kind == "deck" then
			table.insert(edges, if piece.along < 0 then piece.length / 2 else -piece.length / 2)
		end
		local stripe = c.StripeStuds
		for _, edge in edges do
			local lipAt = at + travel * edge
			local lip = Vector3.new(lipAt.X, base + size.Y + stripe[2] / 2 - 0.05, lipAt.Z) - travel * (if edge > 0 then stripe[1] / 2 else -stripe[1] / 2)
			-- Tagged NeonSign: at night the lip glows, so the takeoff still reads from the run-up.
			Kit.part({ Name = "Lip", Size = Vector3.new(width, stripe[2], stripe[1]), CFrame = CFrame.lookAt(lip, lip + travel), Color = colorOf(m, look.Stripe), Decor = true, CastShadow = false, Tag = "NeonSign", Parent = model })
		end
	end
	model.PrimaryPart = first
	model.Parent = Kit.folder(row.Zone, "Props")
	local startAlong, endAlong = math.huge, -math.huge
	for _, piece in pieces do
		startAlong = math.min(startAlong, piece.along - piece.length / 2)
		endAlong = math.max(endAlong, piece.along + piece.length / 2)
	end
	local lane = c.Lane
	return {
		Blocked = blocked,
		RunUp = laneBlockers(lane, center + travel * (startAlong - lane.RunUpStuds), travel, lane.RunUpStuds, width, { model }),
		RunOut = laneBlockers(lane, center + travel * endAlong, travel, lane.RunOutStuds, width, { model }),
	}
end

local function steps(ctx: Ctx): { Args }
	local World = ctx.load(game.ReplicatedStorage.Source.Shared.Config.World)
	local list: { Args } = {}
	for _, row in World.FunBuild.Jumps do
		table.insert(list, { Step = "jump", Id = row.Id })
	end
	return list
end

local function run(ctx: Ctx, args: Args?)
	assert(args and args.Id, "BuildFun: give a jump id")
	local m = modules(ctx)
	local row = jumpOf(m.World, args.Id)
	local kit = m.Kit.new(`{BUILDER}:{args.Id}`)
	local removed = kit:clear()
	local notes = build(m, kit, row)
	local report = kit:report()
	report.Step = "jump"
	report.Id = args.Id
	report.Removed = removed
	report.Notes = notes
	return report
end

return { run = run, steps = steps }
