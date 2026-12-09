--!strict
local CollectionService = game:GetService("CollectionService")

type Ctx = { load: (ModuleScript) -> any }
type Args = { Step: string }

local BUILDER = "BuildJobPoints"
local UP = Vector3.yAxis

local function modules(ctx: Ctx)
	local Shared = game.ReplicatedStorage.Source.Shared
	local Build = game.ServerScriptService.Source.Build
	return {
		World = ctx.load(Shared.Config.World),
		Palette = ctx.load(Shared.Config.WorldPalette),
		Lighting = ctx.load(Shared.Config.Lighting),
		Theme = ctx.load(Shared.Config.Theme),
		Text = ctx.load(Shared.Config.Text),
		Zones = ctx.load(Shared.Zones),
		Kit = ctx.load(Build.Kit),
		Props = ctx.load(Build.Props),
	}
end

local function colorOf(m: any, path: string): Color3
	local value = m.Palette
	for piece in string.gmatch(path, "[^%.]+") do
		value = value[tonumber(piece) or piece]
	end
	assert(type(value) == "string", `BuildJobPoints: no palette color {path}`)
	return m.Kit.color(value)
end

local function skipped(): { Instance }
	local list: { Instance } = {}
	local world = workspace:FindFirstChild("World")
	local proxies = world and world:FindFirstChild("Proxies")
	if proxies then
		table.insert(list, proxies)
	end
	local runtime = workspace:FindFirstChild("Runtime")
	if runtime then
		table.insert(list, runtime)
	end
	return list
end

local function down(m: any, x: number, z: number, from: number?): RaycastResult?
	local params = RaycastParams.new()
	params.ExcludeInstances = skipped()
	params.IgnoreWater = false
	local top = from or m.World.JobPoints.ProbeTopStuds
	return workspace:Raycast(Vector3.new(x, top, z), Vector3.new(0, -top - 400, 0), params)
end

local function deckTop(x: number, z: number): number?
	local params = RaycastParams.new()
	params.IncludeInstances = CollectionService:GetTagged("RoadDeck")
	local hit = workspace:Raycast(Vector3.new(x, 200, z), Vector3.new(0, -400, 0), params)
	return hit and hit.Position.Y
end

local function inHabitat(m: any, x: number, z: number): boolean
	local margin = m.World.JobPoints.HabitatMarginStuds
	for _, row in m.World.Habitats do
		local dx, dz = x - row.Center[1], z - row.Center[2]
		if math.sqrt(dx * dx + dz * dz) < row.Radius + margin then
			return true
		end
	end
	return false
end

-- Names of what stands in a box, leaving out the ground kinds and the given parts.
local function blockers(frame: CFrame, size: Vector3, ignore: { Instance }): { string }
	local params = OverlapParams.new()
	local exclude = skipped()
	for _, item in ignore do
		table.insert(exclude, item)
	end
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = exclude
	local names: { string } = {}
	for _, part in workspace:GetPartBoundsInBox(frame, size, params) do
		if part:HasTag("RoadDeck") or part.Name == "Sidewalk" or part.Name == "Curb" then
			continue
		end
		table.insert(names, part:GetFullName())
	end
	return names
end

type Spot = { Position: Vector3, Ground: Instance }

-- A spot is good when it stands on open ground in its zone, off roads and walks, outside every habitat, and nothing near it rises over the flat height.
local function goodSpot(m: any, x: number, z: number, zone: string, clear: number, flat: number, on: Instance?): Spot?
	local c = m.World.JobPoints
	local hit = down(m, x, z, if on then (on :: BasePart).Position.Y + 20 else c.ZoneProbeTopStuds[zone])
	if not hit then
		return nil
	end
	local ground = hit.Instance
	if on and ground ~= on then
		return nil
	end
	if hit.Material == Enum.Material.Water or hit.Normal.Y < c.MinNormalY then
		return nil
	end
	if ground:HasTag("RoadDeck") or table.find(c.NoGround, ground.Name) then
		return nil
	end
	if hit.Position.Y <= m.World.WaterY then
		return nil
	end
	if not on then
		local params = RaycastParams.new()
		params.IncludeInstances = { workspace.Terrain }
		local terrain = workspace:Raycast(Vector3.new(x, hit.Position.Y + 1, z), Vector3.new(0, -400, 0), params)
		if not terrain or hit.Position.Y - terrain.Position.Y > c.MaxLiftStuds then
			return nil
		end
	end
	if inHabitat(m, x, z) then
		return nil
	end
	if m.Zones.at(m.World.Zones, x, hit.Position.Y + 2, z) ~= zone then
		return nil
	end
	local height = 10
	local box = CFrame.new(hit.Position + UP * (flat + height / 2))
	if #blockers(box, Vector3.new(clear * 2, height, clear * 2), {}) > 0 then
		return nil
	end
	return { Position = hit.Position, Ground = ground }
end

local function search(m: any, near: { number }, zone: string, reach: number, on: Instance?): Spot?
	local probe = m.World.Callouts.PointProbe
	local step = probe.StepStuds
	local offsets: { Vector2 } = {}
	local count = math.floor(reach / step)
	for i = -count, count do
		for j = -count, count do
			local offset = Vector2.new(i * step, j * step)
			if offset.Magnitude <= reach then
				table.insert(offsets, offset)
			end
		end
	end
	table.sort(offsets, function(a, b)
		return a.Magnitude < b.Magnitude
	end)
	for _, offset in offsets do
		local spot = goodSpot(m, near[1] + offset.X, near[2] + offset.Y, zone, probe.ClearStuds, probe.FlatStuds, on)
		if spot then
			return spot
		end
	end
	return nil
end

local function anchor(m: any, parent: Instance, name: string, tag: string, position: Vector3, attributes: { [string]: any }): Part
	local size = m.World.JobPoints.AnchorStuds
	local part = m.Kit.part({
		Name = name,
		Size = Vector3.one * size,
		CFrame = CFrame.new(position + UP * (size / 2)),
		Transparency = 1,
		Decor = true,
		CastShadow = false,
		Tag = tag,
		Parent = parent,
	})
	for key, value in attributes do
		part:SetAttribute(key, value)
	end
	return part
end

local function signText(m: any, part: BasePart, face: Enum.NormalId, text: string, color: Color3, share: number, pixels: number)
	local gui = Instance.new("SurfaceGui")
	gui.Name = face.Name
	gui.Face = face
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = pixels
	gui.LightInfluence = 1
	gui.Parent = part
	local label = Instance.new("TextLabel")
	label.Name = "Title"
	label.BackgroundTransparency = 1
	label.AnchorPoint = Vector2.new(0.5, 0.5)
	label.Position = UDim2.fromScale(0.5, 0.5)
	label.Size = UDim2.fromScale(0.9, share)
	label.Text = text
	label.TextScaled = true
	label.TextColor3 = color
	label.FontFace = Font.fromName(m.Theme.Font.Family, (Enum.FontWeight :: any)[m.Theme.Font.Display])
	label.Parent = gui
end

local function roadOf(m: any, id: string): any
	for _, row in m.World.Roads do
		if row.Id == id then
			return row
		end
	end
	error(`BuildJobPoints: no road {id}`, 0)
end

local function taxi(m: any, kit: any): { [string]: any }
	local c = m.World.JobPoints.Taxi
	local Kit = m.Kit
	local notes: { [string]: any } = {}
	for _, row in c.Stands do
		local road = roadOf(m, row.Road)
		local a, b = road.Points[1], road.Points[2]
		local d = Vector3.new(b[1] - a[1], 0, b[2] - a[2]).Unit
		local out = Vector3.new(-d.Z, 0, d.X) * row.Side
		local travel = d * row.Side
		local half = road.Width / 2
		local at = Vector3.new(row.At[1], 0, row.At[2])
		-- The bay fills the shoulder between the lane's edge line and the curb.
		local laneOuter = if road.Kind == "boulevard" then m.World.MedianWidth / 2 + m.World.LaneWidth else m.World.LaneWidth
		local bayIn, bayOut = laneOuter + c.Bay.EdgeClearStuds, half - c.Bay.CurbGapStuds
		local bayWidth = bayOut - bayIn
		local bayCenter = at + out * ((bayIn + bayOut) / 2)
		local y = deckTop(bayCenter.X, bayCenter.Z)
		assert(y, `BuildJobPoints: no deck under {row.Id}`)
		local model = Kit.static(kit:model(row.Id, nil))
		local frame = CFrame.lookAt(Vector3.new(bayCenter.X, y, bayCenter.Z), Vector3.new(bayCenter.X, y, bayCenter.Z) + travel)
		local bay = c.Bay
		local line = bay.LineStuds
		local lift = 0.03
		local function paint(name: string, offset: CFrame, size: Vector3)
			Kit.part({ Name = name, Size = size, CFrame = frame * offset, Color = colorOf(m, bay.Color), Decor = true, CastShadow = false, Parent = model })
		end
		for _, side in { -1, 1 } do
			paint("BayLine", CFrame.new(side * (bayWidth / 2 - line / 2), lift, 0), Vector3.new(line, 0.05, bay.LengthStuds))
			paint("BayEnd", CFrame.new(0, lift, side * (bay.LengthStuds / 2 - line / 2)), Vector3.new(bayWidth, 0.05, line))
		end
		local postBase = at + travel * (bay.LengthStuds / 2 - 1) + out * (half + c.Post.OffsetStuds)
		local hit = down(m, postBase.X, postBase.Z)
		local groundY = if hit then hit.Position.Y else y
		local post = Kit.column(Vector3.new(postBase.X, groundY, postBase.Z), c.Post.HeightStuds, c.Post.DiameterStuds, { Name = "TaxiPost", Color = m.Palette[c.Post.Color], Parent = model })
		model.PrimaryPart = post
		local s = c.Sign.Studs
		local signCenter = Vector3.new(postBase.X, groundY + c.Post.HeightStuds - s[2] / 2, postBase.Z) - out * (s[1] / 2 - 0.4) - travel * ((s[3] + c.Post.DiameterStuds) / 2)
		local sign = Kit.part({
			Name = "TaxiSign",
			Size = Vector3.new(s[1], s[2], s[3]),
			CFrame = CFrame.lookAt(signCenter, signCenter - travel),
			Color = colorOf(m, c.Sign.Board),
			Tag = "NeonSign",
			Parent = model,
		})
		for _, face in { Enum.NormalId.Front, Enum.NormalId.Back } do
			signText(m, sign, face, m.Text.Stand.Taxi, colorOf(m, c.Sign.Text), c.Sign.TextShare, c.Sign.PixelsPerStud)
		end
		local benchBase = postBase - travel * c.BenchOffsetStuds[1] + out * (c.BenchOffsetStuds[2] - c.Post.OffsetStuds)
		local benchHit = down(m, benchBase.X, benchBase.Z)
		local benchAt = Vector3.new(benchBase.X, if benchHit then benchHit.Position.Y else groundY, benchBase.Z)
		m.Props.bench(m, model, CFrame.lookAt(benchAt, benchAt - out))
		local point = Kit.part({
			Name = "TaxiStand",
			Size = Vector3.one * m.World.JobPoints.AnchorStuds,
			CFrame = frame * CFrame.new(0, 1, 0),
			Transparency = 1,
			Decor = true,
			CastShadow = false,
			Tag = "TaxiStand",
			Parent = model,
		})
		point:SetAttribute("Zone", row.Zone)
		point:SetAttribute("Id", row.Id)
		model.Parent = Kit.folder(row.Zone, "Props")
		local blocked = blockers(CFrame.new(postBase + UP * (groundY + 4)), Vector3.new(1.5, 7, 1.5), { model })
		for _, name in blockers(CFrame.new(benchAt + UP * 2), Vector3.new(4, 3, 2), { model }) do
			table.insert(blocked, name)
		end
		notes[row.Id] = { Bay = string.format("%.1f, %.2f, %.1f", bayCenter.X, y, bayCenter.Z), Blocked = blocked }
	end
	return notes
end

local function trunkTop(part: BasePart): Vector3
	local a = part.CFrame:PointToWorldSpace(Vector3.new(part.Size.X / 2, 0, 0))
	local b = part.CFrame:PointToWorldSpace(Vector3.new(-part.Size.X / 2, 0, 0))
	return if a.Y > b.Y then a else b
end

local function nearestPart(m: any, near: { number }, test: (BasePart) -> boolean, taken: { [Instance]: boolean }): BasePart?
	local best: BasePart? = nil
	local bestDistance = m.World.JobPoints.SearchStuds
	for _, item in m.Kit.world():GetDescendants() do
		if item:IsA("BasePart") and not taken[item] and test(item) then
			local dx, dz = item.Position.X - near[1], item.Position.Z - near[2]
			local distance = math.sqrt(dx * dx + dz * dz)
			if distance < bestDistance then
				best, bestDistance = item, distance
			end
		end
	end
	return best
end

local function insideHabitatFolder(part: Instance): boolean
	return string.find(part:GetFullName(), "%.Habitat%.") ~= nil
end

local function halfExtent(part: BasePart, direction: Vector3): number
	local cf, s = part.CFrame, part.Size / 2
	return math.abs(cf.XVector:Dot(direction)) * s.X + math.abs(cf.YVector:Dot(direction)) * s.Y + math.abs(cf.ZVector:Dot(direction)) * s.Z
end

local function roofSpot(m: any, roof: BasePart, zone: string): Spot?
	local probe = m.World.Callouts.PointProbe
	local hx, hz = halfExtent(roof, Vector3.xAxis), halfExtent(roof, Vector3.zAxis)
	local reach = math.min(hx, hz)
	local inset = probe.ClearStuds * 0.5
	local best: Spot? = nil
	local bestDistance = math.huge
	local step = probe.StepStuds
	for x = -hx + inset, hx - inset, step do
		for z = -hz + inset, hz - inset, step do
			local distance = math.sqrt(x * x + z * z)
			if distance < bestDistance then
				local spot = goodSpot(m, roof.Position.X + x, roof.Position.Z + z, zone, math.min(probe.ClearStuds, reach - inset), probe.FlatStuds, roof)
				if spot then
					best, bestDistance = spot, distance
				end
			end
		end
	end
	return best
end

local function ladder(m: any, parent: Instance, roof: BasePart, side: { number }): { string }
	local c = m.World.JobPoints.Ladder
	local direction = Vector3.new(side[1], 0, side[2]).Unit
	local top = roof.Position.Y + halfExtent(roof, UP)
	local center = roof.Position + direction * (halfExtent(roof, direction) + c.OutStuds)
	local hit = down(m, center.X, center.Z, top - 0.5)
	local groundY = if hit then hit.Position.Y else 0
	local height = math.ceil((top + c.OverStuds - groundY) / 2) * 2
	local truss = Instance.new("TrussPart")
	truss.Name = "Ladder"
	truss.Anchored = true
	truss.Size = Vector3.new(c.WidthStuds, height, c.WidthStuds)
	truss.CFrame = CFrame.lookAt(Vector3.new(center.X, groundY + height / 2, center.Z), Vector3.new(center.X, groundY + height / 2, center.Z) + direction)
	truss.Color = m.Kit.color(m.Palette[c.Color])
	truss.Material = Enum.Material.Metal
	truss.Parent = parent
	return blockers(truss.CFrame, truss.Size - Vector3.new(0.2, 1, 0.2), { parent, roof })
end

local function strays(m: any, kit: any): { [string]: any }
	local c = m.World.JobPoints
	local notes: { [string]: any } = {}
	local taken: { [Instance]: boolean } = {}
	local counts: { [string]: number } = {}
	for _, row in c.Strays do
		local folder = m.Kit.folder(row.Zone, "Props")
		local spot: Vector3? = nil
		local extra: { [string]: any } = {}
		if row.Challenge == "skittish" or row.Challenge == "fence" then
			local found = search(m, row.Near, row.Zone, c.SearchStuds, nil)
			spot = found and found.Position
		elseif row.Challenge == "tree" then
			local trunk = nearestPart(m, row.Near, function(part)
				return part.Name == "Trunk" and not insideHabitatFolder(part)
			end, taken)
			if trunk then
				taken[trunk] = true
				spot = trunkTop(trunk)
				extra.Of = trunk:GetFullName()
			end
		elseif row.Challenge == "boat" then
			local deck = nearestPart(m, row.Near, function(part)
				local boat = part.Parent
				return part.Name == "Deck" and boat ~= nil and boat.Name == "Sailboat"
			end, taken)
			if deck then
				taken[deck] = true
				spot = deck.Position + UP * halfExtent(deck, UP)
				extra.Of = deck:GetFullName()
			end
		elseif row.Challenge == "roof" then
			local roof = nearestPart(m, row.Near, function(part)
				return string.find(part.Name, "Roof") ~= nil and part.Name ~= "RoofUnit"
			end, taken)
			if roof then
				taken[roof] = true
				local found = roofSpot(m, roof, row.Zone)
				spot = found and found.Position
				extra.Of = roof:GetFullName()
				local holder = m.Kit.group(row.Id .. "Ladder", nil)
				kit:own(holder)
				extra.LadderBlocked = ladder(m, holder, roof, row.Ladder)
				holder.Parent = folder
			end
		else
			error(`BuildJobPoints: unknown challenge {tostring(row.Challenge)}`, 0)
		end
		assert(spot, `BuildJobPoints: no spot for {row.Id}`)
		local part = anchor(m, folder, "StraySpot", "StraySpot", spot, { Id = row.Id, Zone = row.Zone, Challenge = row.Challenge })
		kit:own(part)
		counts[row.Challenge] = (counts[row.Challenge] or 0) + 1
		local dx, dz = spot.X - row.Near[1], spot.Z - row.Near[2]
		extra.At = string.format("%.1f, %.2f, %.1f", spot.X, spot.Y, spot.Z)
		extra.Moved = math.floor(math.sqrt(dx * dx + dz * dz) * 10 + 0.5) / 10
		notes[row.Id] = extra
	end
	notes.Counts = counts
	return notes
end

local function sneak(m: any, kit: any): { [string]: any }
	local probe = m.World.Callouts.PointProbe
	local notes: { [string]: any } = {}
	for _, row in m.World.Callouts.SneakPoints do
		local found = search(m, row.Near, "loop", probe.SearchStuds, nil)
		assert(found, `BuildJobPoints: no good spot near Sneak point {row.Id}`)
		local part = anchor(m, m.Kit.folder("loop", "Props"), "SneakPoint", "SneakPoint", found.Position, { Id = row.Id })
		kit:own(part)
		local dx, dz = found.Position.X - row.Near[1], found.Position.Z - row.Near[2]
		notes[row.Id] = {
			At = string.format("%.1f, %.2f, %.1f", found.Position.X, found.Position.Y, found.Position.Z),
			Moved = math.floor(math.sqrt(dx * dx + dz * dz) * 10 + 0.5) / 10,
			On = found.Ground:GetFullName(),
		}
	end
	return notes
end

local BUILDERS: { [string]: (any, any) -> { [string]: any } } = {
	taxi = taxi,
	strays = strays,
	sneak = sneak,
}

local function steps(_ctx: Ctx): { Args }
	return { { Step = "taxi" }, { Step = "strays" }, { Step = "sneak" } }
end

local function run(ctx: Ctx, args: Args?)
	assert(args and BUILDERS[args.Step], "BuildJobPoints: give a step: taxi, strays or sneak")
	local m = modules(ctx)
	local kit = m.Kit.new(`{BUILDER}:{args.Step}`)
	local removed = kit:clear()
	local notes = BUILDERS[args.Step](m, kit)
	local report = kit:report()
	report.Step = args.Step
	report.Removed = removed
	report.Notes = notes
	return report
end

return { run = run, steps = steps }
