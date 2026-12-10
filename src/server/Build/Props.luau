--!strict
-- Code built street props shared by the generators. Takes its modules from the caller.
local Props = {}

export type Modules = { Kit: any, World: any, Palette: any, Lighting: any }

local UP = Vector3.yAxis

-- A street lamp standing on base, its arm reaching out along the bearing.
function Props.lamp(m: Modules, kit: any, name: string, base: Vector3, bearingDeg: number, parent: Instance): Model
	local Kit, palette = m.Kit, m.Palette
	local config, light = m.World.StreetLamp, m.Lighting.Lamp
	local metal = Props.colorOf(palette, config.PostColor)
	local model: Model = kit:model(name, nil)
	model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	local out = Kit.direction(bearingDeg)

	Kit.column(base, config.BaseHeightStuds, config.BaseDiameterStuds, {
		Name = "Base",
		Color = metal,
		CastShadow = false,
		Parent = model,
	})
	local post = Kit.column(base, config.HeightStuds, config.PostDiameterStuds, {
		Name = "Post",
		Color = metal,
		Parent = model,
	})
	local head = config.HeadSizeStuds
	local bulb = config.BulbSizeStuds
	local top = base + UP * (config.HeightStuds - config.ArmThicknessStuds / 2)
	Kit.beam(top - out * (config.PostDiameterStuds / 2), top + out * config.ArmLengthStuds, config.ArmThicknessStuds, config.ArmThicknessStuds, {
		Name = "Arm",
		Color = metal,
		Decor = true,
		CastShadow = false,
		Parent = model,
	})
	local headCenter = top + out * (config.ArmLengthStuds + head[3] / 2 - config.ArmThicknessStuds)
	local headFrame = CFrame.lookAt(headCenter, headCenter + out)
	Kit.part({
		Name = "Head",
		Size = Vector3.new(head[1], head[2], head[3]),
		CFrame = headFrame,
		Color = metal,
		Decor = true,
		CastShadow = false,
		Parent = model,
	})
	local glow = Kit.part({
		Name = "Bulb",
		Size = Vector3.new(bulb[1], bulb[2], bulb[3]),
		CFrame = headFrame * CFrame.new(0, -(head[2] + bulb[2]) / 2, 0),
		Color = palette.LampOff,
		Decor = true,
		CastShadow = false,
		Parent = model,
	})
	local spot = Instance.new("SpotLight")
	spot.Name = "Light"
	spot.Enabled = false
	spot.Face = Enum.NormalId.Bottom
	spot.Angle = light.Spot.AngleDeg
	spot.Range = light.Spot.Range
	spot.Brightness = light.Spot.Brightness
	spot.Color = Kit.color(light.Spot.Color)
	spot.Shadows = false
	spot.Parent = glow

	model.PrimaryPart = post
	model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	model:AddTag("Lamp")
	model.Parent = parent
	return model
end

-- A palm with a curved trunk. The seed fixes its height, lean and turn, so a rebuild gives the same tree.
function Props.palm(m: Modules, kit: any, name: string, base: Vector3, seed: number, parent: Instance): Model
	local Kit, palette = m.Kit, m.Palette
	local config = m.World.Palm
	local random = Random.new(seed)
	local height = random:NextNumber(config.HeightStuds[1], config.HeightStuds[2])
	local lean = math.rad(random:NextNumber(config.LeanDeg[1], config.LeanDeg[2]))
	local heading = random:NextNumber(0, math.pi * 2)
	local side = Vector3.new(math.cos(heading), 0, math.sin(heading))

	local model: Model = kit:model(name, nil)
	model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic

	local segments = config.TrunkSegments
	local each = height / segments
	local point = base
	local first: Part? = nil
	for index = 1, segments do
		local angle = lean * index / segments * 2
		local direction = UP * math.cos(angle) + side * math.sin(angle)
		local share = (index - 0.5) / segments
		local diameter = config.TrunkBaseStuds + (config.TrunkTopStuds - config.TrunkBaseStuds) * share
		local next = point + direction * each
		local piece = Kit.rod(point - direction * (diameter / 4), next + direction * (diameter / 4), diameter, {
			Name = "Trunk",
			Color = palette.PalmTrunk,
			Parent = model,
		})
		first = first or piece
		point = next
	end

	Kit.ball(point, config.CrownDiameterStuds, {
		Name = "Crown",
		Color = palette.Foliage[2],
		Decor = true,
		CastShadow = false,
		Parent = model,
	})
	for index = 1, config.Coconuts do
		local turn = heading + index * math.pi * 2 / config.Coconuts
		local offset = Vector3.new(math.cos(turn), -0.9, math.sin(turn)) * (config.CrownDiameterStuds / 2)
		Kit.ball(point + offset, config.CoconutStuds, {
			Name = "Coconut",
			Color = palette.Wood,
			Decor = true,
			CastShadow = false,
			Parent = model,
		})
	end

	local tones = { palette.Foliage[2], palette.Foliage[1], palette.Foliage[3] }
	local pieces = config.FrondSegments
	for frond = 1, config.Fronds do
		local turn = heading + (frond - 1 + random:NextNumber(-0.18, 0.18)) * math.pi * 2 / config.Fronds
		local flat = Vector3.new(math.cos(turn), 0, math.sin(turn))
		local lift = random:NextNumber(-5, 5)
		local from = point
		for level, piece in pieces do
			local pitch = math.rad(piece[3] + lift)
			local direction = flat * math.cos(pitch) + UP * math.sin(pitch)
			local to = from + direction * piece[1]
			Kit.beam(from - direction * 0.3, to, piece[2], config.FrondThicknessStuds, {
				Name = "Frond",
				Color = tones[math.min(level, #tones)],
				Decor = true,
				CastShadow = level < #pieces,
				Parent = model,
			})
			from = to
		end
	end

	model.PrimaryPart = first
	model.Parent = parent
	return model
end

local function puffs(m: Modules, parent: Instance, name: string, center: Vector3, size: number, heading: number, list: { { number } }, tag: string?)
	local side = Vector3.new(math.cos(heading), 0, math.sin(heading))
	local across = Vector3.new(-side.Z, 0, side.X)
	for index, puff in list do
		m.Kit.ball(center + (side * puff[2] + UP * puff[3] + across * puff[4]) * size, size * puff[1], {
			Name = name,
			Color = m.Palette[puff[6] or "Foliage"][puff[5]],
			Decor = true,
			CastShadow = index == 1,
			Tag = tag,
			Parent = parent,
		})
	end
end

-- A round tree in the palette's greens, built into parent. The seed fixes its size and turn.
function Props.tree(m: Modules, parent: Instance, base: Vector3, seed: number)
	local config = m.World.Tree
	local random = Random.new(seed)
	local height = random:NextNumber(config.TrunkHeightStuds[1], config.TrunkHeightStuds[2])
	local crown = random:NextNumber(config.CrownStuds[1], config.CrownStuds[2])
	local heading = random:NextNumber(0, math.pi * 2)
	local shape = config.Puffs
	if config.Variants then
		local total = 0
		for _, variant in config.Variants do
			total += variant.Weight
		end
		local pick = random:NextNumber(0, total)
		for _, variant in config.Variants do
			pick -= variant.Weight
			shape = variant.Puffs
			if pick <= 0 then
				break
			end
		end
	end
	m.Kit.column(base, height + crown * config.CrownLift, config.TrunkStuds, {
		Name = "Trunk",
		Color = m.Palette[config.TrunkColor or "PalmTrunk"],
		Parent = parent,
	})
	puffs(m, parent, "Crown", base + UP * (height + crown * config.CrownLift), crown, heading, shape, m.World.Canopy.Tag)
end

-- A tall tree of stacked crowns, darker than the round tree: the hills' redwoods.
function Props.conifer(m: Modules, parent: Instance, base: Vector3, seed: number)
	local config = m.World.Conifer
	local random = Random.new(seed)
	local height = random:NextNumber(config.TrunkHeightStuds[1], config.TrunkHeightStuds[2])
	local crown = random:NextNumber(config.CrownStuds[1], config.CrownStuds[2])
	m.Kit.column(base, height + crown * config.CrownLift, config.TrunkStuds, {
		Name = "Trunk",
		Color = m.Palette[config.TrunkColor],
		Parent = parent,
	})
	puffs(m, parent, "Crown", base + UP * (height + crown * config.CrownLift), crown, random:NextNumber(0, math.pi * 2), config.Puffs, m.World.Canopy.Tag)
end

function Props.bush(m: Modules, parent: Instance, base: Vector3, seed: number)
	local config = m.World.Bush
	local random = Random.new(seed)
	local size = random:NextNumber(config.SizeStuds[1], config.SizeStuds[2])
	puffs(m, parent, "Bush", base, size, random:NextNumber(0, math.pi * 2), config.Puffs)
end

-- The props below stand on base, the frame's -Z is their front. Each is a plain model inside parent.
local function box(m: Modules, model: Model, frame: CFrame, name: string, size: Vector3, offset: CFrame, props: { [string]: any }): Part
	props.Name = name
	props.Size = size
	props.CFrame = frame * offset
	props.Parent = model
	return m.Kit.part(props)
end

local function begin(m: Modules, name: string, parent: Instance): Model
	return m.Kit.group(name, parent)
end

function Props.bench(m: Modules, parent: Instance, frame: CFrame, lengthStuds: number?): Model
	local c, palette = m.World.ParkProps.Bench, m.Palette
	local length = lengthStuds or c.LengthStuds
	local model = begin(m, "Bench", parent)
	local seatY = c.SeatHeightStuds - c.SeatStuds / 2
	local seat = box(m, model, frame, "Seat", Vector3.new(length, c.SeatStuds, c.DepthStuds), CFrame.new(0, seatY, 0), { Color = palette.Wood })
	local tilt = math.rad(c.BackTiltDeg)
	box(m, model, frame, "Back", Vector3.new(length, c.BackHeightStuds, c.BackStuds),
		CFrame.new(0, c.SeatHeightStuds + c.BackHeightStuds / 2 * math.cos(tilt), c.DepthStuds / 2 - c.BackStuds / 2 + c.BackHeightStuds / 2 * math.sin(tilt)) * CFrame.Angles(tilt, 0, 0),
		{ Color = palette.Wood, Decor = true })
	for _, side in { -1, 1 } do
		box(m, model, frame, "Leg", Vector3.new(c.LegStuds, c.SeatHeightStuds - c.SeatStuds, c.DepthStuds * 0.85),
			CFrame.new(side * (length / 2 - c.LegStuds * 1.5), (c.SeatHeightStuds - c.SeatStuds) / 2, 0),
			{ Color = palette.MetalDark, Decor = true, CastShadow = false })
	end
	model.PrimaryPart = seat
	return model
end

function Props.bin(m: Modules, parent: Instance, base: Vector3, color: string?): Model
	local c, palette, Kit = m.World.ParkProps.Bin, m.Palette, m.Kit
	local model = begin(m, "Bin", parent)
	local body = Kit.column(base, c.HeightStuds, c.DiameterStuds, { Name = "Body", Color = color or palette.BinBody, Parent = model })
	Kit.column(base + UP * c.HeightStuds, c.LidStuds, c.DiameterStuds + c.LidLipStuds, { Name = "Lid", Color = palette.MetalDark, Decor = true, CastShadow = false, Parent = model })
	model.PrimaryPart = body
	return model
end

-- A short park lamp with a round globe. Tagged Lamp like the street lamps: a Bulb part holding a PointLight named Light.
function Props.lantern(m: Modules, parent: Instance, base: Vector3): Model
	local c, palette, Kit = m.World.ParkProps.Lantern, m.Palette, m.Kit
	local light = m.Lighting.Lamp
	local metal = Props.colorOf(palette, c.PostColor)
	local model = begin(m, "Lantern", parent)
	Kit.column(base, c.BaseStuds[2], c.BaseStuds[1], { Name = "Base", Color = metal, CastShadow = false, Parent = model })
	local post = Kit.column(base, c.HeightStuds, c.PostStuds, { Name = "Post", Color = metal, Parent = model })
	local center = base + UP * (c.HeightStuds + c.GlobeStuds * 0.4)
	local bulb = Kit.ball(center, c.GlobeStuds, { Name = "Bulb", Color = palette.LampOff, Decor = true, CastShadow = false, Parent = model })
	Kit.column(center + UP * (c.GlobeStuds * 0.38), c.CapStuds[2], c.CapStuds[1], { Name = "Cap", Color = metal, Decor = true, CastShadow = false, Parent = model })
	local point = Instance.new("PointLight")
	point.Name = "Light"
	point.Enabled = false
	point.Range = light.Range
	point.Brightness = light.Brightness
	point.Color = Kit.color(light.Color)
	point.Shadows = false
	point.Parent = bulb
	model.PrimaryPart = post
	model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	model:AddTag("Lamp")
	return model
end

-- A tall yard mast with a bar of lamps leaning toward `toward`. Tagged Lamp: WorldFx lights the Bulb bar at night and gives its SpotLight the Range and Brightness set here.
function Props.floodMast(m: Modules, parent: Instance, base: Vector3, toward: Vector3, spec: any): Model
	local palette, Kit = m.Palette, m.Kit
	local model = begin(m, "FloodMast", parent)
	local flat = Vector3.new(toward.X - base.X, 0, toward.Z - base.Z).Unit
	Kit.column(base, spec.FootStuds[2], spec.FootStuds[1], { Name = "Base", Color = palette.MetalDark, CastShadow = false, Parent = model })
	local post = Kit.column(base, spec.HeightStuds, spec.PostStuds, { Name = "Post", Color = palette.MetalDark, Parent = model })
	local headAt = base + UP * spec.HeightStuds + flat * spec.ReachStuds
	local frame = CFrame.lookAt(headAt, headAt + flat) * CFrame.Angles(-math.rad(spec.TiltDeg), 0, 0)
	Kit.beam(base + UP * (spec.HeightStuds - spec.HeadStuds[2] / 2), headAt, spec.PostStuds * 0.6, spec.PostStuds * 0.6, { Name = "Arm", Color = palette.MetalDark, Decor = true, CastShadow = false, Parent = model })
	local head = spec.HeadStuds
	Kit.part({ Name = "Head", Size = Vector3.new(head[1], head[2], head[3]), CFrame = frame, Color = palette.MetalDark, Decor = true, CastShadow = false, Parent = model })
	local bulbSize = spec.BulbStuds
	local bulb = Kit.part({
		Name = "Bulb",
		Size = Vector3.new(bulbSize[1], bulbSize[2], bulbSize[3]),
		CFrame = frame * CFrame.new(0, -(head[2] + bulbSize[2]) / 2, 0),
		Color = palette.LampOff,
		Decor = true,
		CastShadow = false,
		Parent = model,
	})
	local spot = Instance.new("SpotLight")
	spot.Name = "Light"
	spot.Enabled = false
	spot.Face = Enum.NormalId.Bottom
	spot.Angle = spec.AngleDeg
	spot.Shadows = false
	spot:SetAttribute("Range", spec.Range)
	spot:SetAttribute("Brightness", spec.Brightness)
	spot:SetAttribute("Priority", true)
	spot.Parent = bulb
	model.PrimaryPart = post
	model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	model:AddTag("Lamp")
	return model
end

-- A ground fixture at `at` throwing light up a face. Tagged Lamp like the masts: WorldFx lights its Bulb at night.
function Props.uplight(m: Modules, parent: Instance, at: Vector3, spec: any): Model
	local palette, Kit = m.Palette, m.Kit
	local model = begin(m, "Uplight", parent)
	local s = spec.HousingStuds
	local housing = Kit.part({ Name = "Housing", Size = Vector3.new(s[1], s[2], s[1]), CFrame = CFrame.new(at + UP * s[2] / 2), Color = palette.MetalDark, Decor = true, CastShadow = false, Parent = model })
	local bulb = Kit.part({
		Name = "Bulb",
		Size = Vector3.new(s[1] * 0.8, spec.BulbStuds, s[1] * 0.8),
		CFrame = CFrame.new(at + UP * (s[2] + spec.BulbStuds / 2)),
		Color = palette.LampOff,
		Decor = true,
		CastShadow = false,
		Parent = model,
	})
	local spot = Instance.new("SpotLight")
	spot.Name = "Light"
	spot.Enabled = false
	spot.Face = Enum.NormalId.Top
	spot.Angle = spec.AngleDeg
	spot.Shadows = false
	spot:SetAttribute("Range", spec.Range)
	spot:SetAttribute("Brightness", spec.Brightness)
	spot:SetAttribute("Priority", true)
	spot.Parent = bulb
	model.PrimaryPart = housing
	model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	model:AddTag("Lamp")
	return model
end

function Props.picnicTable(m: Modules, parent: Instance, frame: CFrame): Model
	local c, palette, Kit = m.World.ParkProps.PicnicTable, m.Palette, m.Kit
	local model = begin(m, "PicnicTable", parent)
	local top = c.TopStuds
	local tablePart = box(m, model, frame, "Top", Vector3.new(top[1], top[2], top[3]), CFrame.new(0, c.TopHeightStuds - top[2] / 2, 0), { Color = palette.Wood })
	local seat = c.SeatStuds
	for _, side in { -1, 1 } do
		box(m, model, frame, "Seat", Vector3.new(seat[1], seat[2], seat[3]), CFrame.new(0, c.SeatHeightStuds - seat[2] / 2, side * c.SeatOffsetStuds), { Color = palette.Wood })
	end
	local legX = top[1] / 2 - c.LegInsetStuds
	for _, sx in { -1, 1 } do
		local x = sx * legX
		for _, sz in { -1, 1 } do
			local foot = (frame * CFrame.new(x, 0, sz * (c.SeatOffsetStuds + seat[3] / 2 - 0.3))).Position
			local head = (frame * CFrame.new(x, c.TopHeightStuds - top[2], sz * 0.4)).Position
			Kit.rod(foot, head, c.LegStuds, { Name = "Leg", Color = palette.MetalDark, Decor = true, CastShadow = false, Parent = model })
		end
		box(m, model, frame, "Brace", Vector3.new(c.LegStuds, c.LegStuds, c.SeatOffsetStuds * 2 + seat[3]), CFrame.new(x, c.SeatHeightStuds - seat[2] - c.LegStuds / 2, 0), { Color = palette.MetalDark, Decor = true, CastShadow = false })
	end
	model.PrimaryPart = tablePart
	return model
end

function Props.flowerBed(m: Modules, parent: Instance, base: Vector3, seed: number): Model
	local c, palette, Kit = m.World.ParkProps.FlowerBed, m.Palette, m.Kit
	local model = begin(m, "FlowerBed", parent)
	local curb = Kit.column(base - UP * 0.3, c.CurbStuds[2] + 0.3, c.RadiusStuds * 2, { Name = "Curb", Color = palette.Stone, Parent = model })
	Kit.column(base + UP * (c.CurbStuds[2] - 0.2), 0.2 + 0.05, (c.RadiusStuds - c.CurbStuds[1]) * 2, { Name = "Soil", Color = palette.PalmTrunk, Decor = true, CastShadow = false, Parent = model })
	local random = Random.new(seed)
	local turn = random:NextNumber(0, 360)
	local tone = 0
	for ring, row in c.Rings do
		local radius = row[1] * (c.RadiusStuds - c.CurbStuds[1])
		for step = 1, row[2] do
			local bearing = turn + step * 360 / row[2] + ring * 17
			local spot = base + Kit.direction(bearing) * radius + UP * (c.SoilLiftStuds + row[3] * 0.3)
			tone += 1
			local color = if ring == 1 then palette.Foliage[2] elseif (step + ring) % 3 == 0 then palette.Foliage[3] else palette.Blossom[(tone + seed) % #palette.Blossom + 1]
			Kit.ball(spot, row[3], { Name = "Bloom", Color = color, Decor = true, CastShadow = false, Parent = model })
		end
	end
	model.PrimaryPart = curb
	return model
end

-- A sloped cone of gores in two alternating colors: stacked discs read as plates from the beach (G7.4 round 2).
function Props.umbrella(m: Modules, parent: Instance, base: Vector3, color: string): Model
	local c, palette, Kit = m.World.ParkProps.Umbrella, m.Palette, m.Kit
	local model = begin(m, "Umbrella", parent)
	local rim = base + UP * c.RimStuds
	local apex = rim + UP * c.RiseStuds
	local pole = Kit.column(base, c.RimStuds + c.RiseStuds, c.PoleStuds, { Name = "Pole", Color = palette.BuildingWhite, Parent = model })
	local step = 360 / c.Gores
	for index = 1, c.Gores do
		local a = Kit.direction((index - 1) * step) * c.RadiusStuds
		local b = Kit.direction(index * step) * c.RadiusStuds
		Kit.triangle(apex, rim + (a + b) / 2, (b - a).Magnitude / 2, c.ThickStuds, {
			Name = "Canopy",
			Color = if index % 2 == 1 then color else palette.BuildingWhite,
			Decor = true,
			Parent = model,
		}, b - a)
	end
	Kit.ball(apex, c.FinialStuds, { Name = "Finial", Color = color, Decor = true, CastShadow = false, Parent = model })
	model.PrimaryPart = pole
	return model
end

-- Text on one face of a sign board, in the game font. m needs City (the sign's pixel density and text share) and Theme.
function Props.signFace(m: any, board: BasePart, face: Enum.NormalId, text: string, colorHex: string)
	local sign = m.City.Shell.Sign
	local gui = Instance.new("SurfaceGui")
	gui.Name = "Face"
	gui.Face = face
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
	label.Text = text
	label.TextScaled = true
	label.TextColor3 = m.Kit.color(colorHex)
	label.FontFace = Font.fromName(m.Theme.Font.Family, (Enum.FontWeight :: any)[m.Theme.Font.Display])
	label.Parent = gui
end

-- A storm grate lying flat at top, its bars across the frame's X axis.
function Props.grate(m: Modules, parent: Instance, frame: CFrame, index: number): Model
	local c, palette = m.World.ParkProps.Grate, m.Palette
	local model = begin(m, `Grate{index}`, parent)
	local size, frameWidth = c.SizeStuds, c.FrameStuds
	local plate = box(m, model, frame, "Grate", Vector3.new(size, c.ThicknessStuds, size), CFrame.new(0, -c.ThicknessStuds / 2, 0), { Color = palette.Asphalt, CastShadow = false })
	plate:AddTag("SewerGrate")
	plate:SetAttribute("Index", index)
	local lift = c.LiftStuds
	for _, side in { -1, 1 } do
		box(m, model, frame, "Frame", Vector3.new(size, lift * 2, frameWidth), CFrame.new(0, lift, side * (size - frameWidth) / 2), { Color = palette.Curb, Decor = true, CastShadow = false })
		box(m, model, frame, "Frame", Vector3.new(frameWidth, lift * 2, size - frameWidth * 2), CFrame.new(side * (size - frameWidth) / 2, lift, 0), { Color = palette.Curb, Decor = true, CastShadow = false })
	end
	local inner = size - frameWidth * 2
	for bar = 1, c.Bars do
		local z = -inner / 2 + (bar - 0.5) * inner / c.Bars
		box(m, model, frame, "Bar", Vector3.new(inner, lift * 2, c.BarStuds), CFrame.new(0, lift, z), { Color = palette.MetalDark, Decor = true, CastShadow = false })
	end
	model.PrimaryPart = plate
	return model
end

-- The pivot is the ground frame, so a placed copy stands on the ground. FlameSeat marks where the first flame burns.
local function seat(model: Model, frame: CFrame, at: { number })
	local base = model.PrimaryPart :: BasePart
	base.PivotOffset = base.CFrame:ToObjectSpace(frame)
	local spot = Instance.new("Attachment")
	spot.Name = "FlameSeat"
	spot.Parent = base
	spot.WorldPosition = (frame * CFrame.new(at[1], at[2], at[3])).Position
end

local function ellipsoid(part: BasePart)
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = part
end

-- A kettle grill on three legs, its lid tipped open behind the bowl.
function Props.grill(m: Modules, parent: Instance, frame: CFrame): Model
	local c, Kit = m.World.FireProps.grill, m.Kit
	local color = Props.colorOf(m.Palette, c.Color)
	local metal = Props.colorOf(m.Palette, c.Metal)
	local model = begin(m, "grill", parent)
	local origin = frame.Position
	local pan = Kit.column(origin + UP * (c.BowlY - c.PanStuds[2]), c.PanStuds[2], c.PanStuds[1], { Name = "Pan", Color = color, Parent = model })
	Kit.column(origin + UP * c.BowlY, c.BowlStuds[2], c.BowlStuds[1], { Name = "Bowl", Color = color, Parent = model })
	local top = c.BowlY + c.BowlStuds[2]
	Kit.column(origin + UP * (top - c.RimStuds[2] / 2), c.RimStuds[2], c.RimStuds[1], { Name = "Rim", Color = metal, Decor = true, CastShadow = false, Parent = model })
	for index = 1, 3 do
		local turn = (index - 1) * 120
		local out = frame:VectorToWorldSpace(Kit.direction(turn))
		Kit.rod(origin + out * c.LegFootRadius, origin + out * c.LegTopRadius + UP * (c.BowlY - c.PanStuds[2] / 2), c.LegStuds, { Name = "Leg", Color = metal, Decor = true, CastShadow = false, Parent = model })
	end
	local radius = c.BowlStuds[1] / 2
	local open = math.rad(c.LidOpenDeg)
	-- Hinged at the side: tipped back, the lid showed the street a full disc and read as a ball on the grill.
	local hinge = frame * CFrame.new(radius, top, 0)
	local lid = box(m, model, hinge, "Lid", Vector3.new(c.LidStuds[1], c.LidStuds[2], c.LidStuds[1]), CFrame.new(-radius * math.cos(open), radius * math.sin(open), 0) * CFrame.Angles(0, 0, -open), { Color = color, Decor = true })
	ellipsoid(lid)
	local h = c.HandleStuds
	box(m, model, frame, "Handle", Vector3.new(h[1], h[2], h[3]), CFrame.new(0, top - c.BowlStuds[2] / 2, -radius - h[3] / 2), { Color = metal, Decor = true, CastShadow = false })
	model.PrimaryPart = pan
	seat(model, frame, c.Seat)
	return model
end

-- Two wheeled bins side by side, the right one's lid flipped open.
function Props.bins(m: Modules, parent: Instance, frame: CFrame): Model
	local c, Kit = m.World.FireProps.bins, m.Kit
	local model = begin(m, "bins", parent)
	local b, l = c.BodyStuds, c.LidStuds
	local first: Part? = nil
	for index, side in { -1, 1 } do
		local color = Props.colorOf(m.Palette, c.Colors[index])
		local lidColor = Kit.color(color):Lerp(Kit.color(Props.colorOf(m.Palette, c.Shade)), c.LidShade)
		local at = frame * CFrame.new(side * (b[1] + c.GapStuds) / 2, 0, 0) * CFrame.Angles(0, math.rad(c.TurnDeg * side), 0)
		local body = box(m, model, at, "Body", Vector3.new(b[1], b[2], b[3]), CFrame.new(0, b[2] / 2, 0), { Color = color })
		first = first or body
		local hinge = at * CFrame.new(0, b[2] + l[2] / 2, b[3] / 2)
		local open = if side == 1 then math.rad(c.OpenLidDeg) else 0
		local reach = l[3] / 2
		box(m, model, hinge, "Lid", Vector3.new(l[1], l[2], l[3]), CFrame.new(0, reach * math.sin(open), -reach * math.cos(open)) * CFrame.Angles(open, 0, 0), { Color = lidColor, Decor = true })
		local w = c.WheelStuds
		for _, wheelSide in { -1, 1 } do
			local x = wheelSide * (b[1] / 2 + w[2] / 2)
			Kit.rod((at * CFrame.new(x - w[2] / 2, w[1] / 2, b[3] / 2 - w[1] / 2)).Position, (at * CFrame.new(x + w[2] / 2, w[1] / 2, b[3] / 2 - w[1] / 2)).Position, w[1], { Name = "Wheel", Color = Props.colorOf(m.Palette, c.Shade), Decor = true, CastShadow = false, Parent = model })
		end
		local y = b[2] - c.HandleStuds
		Kit.rod((at * CFrame.new(-b[1] / 2 + c.HandleStuds, y, b[3] / 2 + c.HandleStuds)).Position, (at * CFrame.new(b[1] / 2 - c.HandleStuds, y, b[3] / 2 + c.HandleStuds)).Position, c.HandleStuds, { Name = "Handle", Color = lidColor, Decor = true, CastShadow = false, Parent = model })
	end
	model.PrimaryPart = first
	seat(model, frame, c.Seat)
	return model
end

-- Three wooden crates on a pallet, the third crate turned on top of the two.
function Props.crates(m: Modules, parent: Instance, frame: CFrame): Model
	local c = m.World.FireProps.crates
	local model = begin(m, "crates", parent)
	local p, r = c.PalletStuds, c.RunnerStuds
	local pallet = Props.colorOf(m.Palette, c.Pallet)
	for _, share in { -0.5, 0, 0.5 } do
		box(m, model, frame, "Runner", Vector3.new(p[1], r[2], r[1]), CFrame.new(0, r[2] / 2, share * (p[3] - r[1])), { Color = pallet })
	end
	local deck = box(m, model, frame, "Deck", Vector3.new(p[1], p[2], p[3]), CFrame.new(0, r[2] + p[2] / 2, 0), { Color = pallet })
	local size = c.CrateStuds
	local floor = r[2] + p[2]
	local wood = Props.colorOf(m.Palette, c.Color)
	local slat = Props.colorOf(m.Palette, c.Slat)
	local function crate(at: CFrame)
		box(m, model, at, "Crate", Vector3.one * size, CFrame.new(0, size / 2, 0), { Color = wood })
		for _, share in c.SlatsAt do
			box(m, model, at, "Slat", Vector3.new(size + c.SlatStuds[1] * 2, c.SlatStuds[2], size + c.SlatStuds[1] * 2), CFrame.new(0, size * share, 0), { Color = slat, Decor = true, CastShadow = false })
		end
	end
	for _, spot in c.Spots do
		crate(frame * CFrame.new(spot[1], floor, spot[2]))
	end
	crate(frame * CFrame.new(0, floor + size, 0) * CFrame.Angles(0, math.rad(c.TopTurnDeg), 0))
	model.PrimaryPart = deck
	seat(model, frame, c.Seat)
	return model
end

-- A snack cart on two wheels and a leg, a handle at -x, under a striped umbrella.
function Props.cart(m: Modules, parent: Instance, frame: CFrame): Model
	local c, Kit = m.World.FireProps.cart, m.Kit
	local model = begin(m, "cart", parent)
	local b, t = c.BodyStuds, c.TopStuds
	local color = Props.colorOf(m.Palette, c.Color)
	local trim = Props.colorOf(m.Palette, c.Trim)
	local metal = Props.colorOf(m.Palette, c.Metal)
	local body = box(m, model, frame, "Body", Vector3.new(b[1], b[2], b[3]), CFrame.new(0, c.BodyY + b[2] / 2, 0), { Color = color })
	box(m, model, frame, "Trim", Vector3.new(b[1] + 0.06, c.TrimStuds, b[3] + 0.06), CFrame.new(0, c.BodyY + b[2] - c.TrimStuds * 1.5, 0), { Color = trim, Decor = true, CastShadow = false })
	local deckY = c.BodyY + b[2]
	box(m, model, frame, "Counter", Vector3.new(t[1], t[2], t[3]), CFrame.new(0, deckY + t[2] / 2, 0), { Color = trim, Decor = true })
	local w = c.WheelStuds
	for _, side in { -1, 1 } do
		local z = side * (b[3] / 2 + w[2] / 2)
		Kit.rod((frame * CFrame.new(c.WheelAtX, w[1] / 2, z - w[2] / 2)).Position, (frame * CFrame.new(c.WheelAtX, w[1] / 2, z + w[2] / 2)).Position, w[1], { Name = "Wheel", Color = Props.colorOf(m.Palette, c.Tyre), Decor = true, Parent = model })
	end
	Kit.rod(frame.Position + frame:VectorToWorldSpace(Vector3.new(c.LegAtX, 0, 0)), (frame * CFrame.new(c.LegAtX, c.BodyY, 0)).Position, c.PoleStuds * 2, { Name = "Leg", Color = metal, Decor = true, CastShadow = false, Parent = model })
	local handleY = deckY - c.TrimStuds
	Kit.rod((frame * CFrame.new(-b[1] / 2 - c.HandleReachStuds, handleY, -b[3] / 2 + 0.2)).Position, (frame * CFrame.new(-b[1] / 2 - c.HandleReachStuds, handleY, b[3] / 2 - 0.2)).Position, c.PoleStuds, { Name = "Handle", Color = metal, Decor = true, CastShadow = false, Parent = model })
	local poleBase = (frame * CFrame.new(b[1] / 2 - c.PoleStuds * 2, deckY + t[2], 0)).Position
	local rim = frame.Position + UP * c.RimStuds + (poleBase - frame.Position) * Vector3.new(1, 0, 1)
	local apex = rim + UP * c.RiseStuds
	Kit.rod(poleBase, apex, c.PoleStuds, { Name = "Pole", Color = metal, Decor = true, CastShadow = false, Parent = model })
	local step = 360 / c.Gores
	for index = 1, c.Gores do
		local a = Kit.direction((index - 1) * step) * c.RadiusStuds
		local e = Kit.direction(index * step) * c.RadiusStuds
		Kit.triangle(apex, rim + (a + e) / 2, (e - a).Magnitude / 2, c.ThickStuds, {
			Name = "Canopy",
			Color = Props.colorOf(m.Palette, c.Canopy[(index - 1) % #c.Canopy + 1]),
			Decor = true,
			Parent = model,
		}, e - a)
	end
	Kit.ball(apex, c.FinialStuds, { Name = "Finial", Color = trim, Decor = true, CastShadow = false, Parent = model })
	model.PrimaryPart = body
	seat(model, frame, c.Seat)
	return model
end

-- A palette key such as "Awning.2", or a hex value, as a hex value.
function Props.colorOf(palette: any, path: string): string
	if string.sub(path, 1, 1) == "#" then
		return path
	end
	local value = palette
	for piece in string.gmatch(path, "[^%.]+") do
		value = value[tonumber(piece) or piece]
	end
	assert(type(value) == "string", `Props: no palette color {path}`)
	return value
end

-- A sagging wire of bulbs from a to b, lit at night with every NeonSign. spec: SagStuds, EveryStuds, BulbStuds, WireStuds, Wire, Bulbs (palette keys).
function Props.festoon(m: Modules, parent: Instance, a: Vector3, b: Vector3, spec: any)
	local Kit = m.Kit
	local function hang(t: number): Vector3
		return a:Lerp(b, t) - UP * spec.SagStuds * (1 - math.abs(2 * t - 1))
	end
	local wire = Kit.color(Props.colorOf(m.Palette, spec.Wire))
	Kit.rod(hang(0), hang(0.5), spec.WireStuds, { Name = "Wire", Color = wire, Decor = true, CastShadow = false, Parent = parent })
	Kit.rod(hang(0.5), hang(1), spec.WireStuds, { Name = "Wire", Color = wire, Decor = true, CastShadow = false, Parent = parent })
	local count = math.floor((b - a).Magnitude / spec.EveryStuds)
	for index = 1, count - 1 do
		Kit.ball(hang(index / count) - UP * (spec.BulbStuds * 0.6), spec.BulbStuds, {
			Name = "Bulb",
			Color = Kit.color(Props.colorOf(m.Palette, spec.Bulbs[index % #spec.Bulbs + 1])),
			Tag = "NeonSign",
			Decor = true,
			CastShadow = false,
			Parent = parent,
		})
	end
end

-- A sagging wire of triangle pennants from a to b. spec: SagStuds, EveryStuds, SizeStuds, WireStuds, Wire, Colors; color turns a palette key into a color.
function Props.pennants(m: Modules, parent: Instance, a: Vector3, b: Vector3, spec: any, color: (string) -> any)
	local Kit, size = m.Kit, spec.SizeStuds
	local function hang(t: number): Vector3
		return a:Lerp(b, t) - UP * spec.SagStuds * (1 - (2 * t - 1) ^ 2)
	end
	local pieces = 4
	for piece = 1, pieces do
		Kit.rod(hang((piece - 1) / pieces), hang(piece / pieces), spec.WireStuds, { Name = "PennantWire", Color = color(spec.Wire), Decor = true, CastShadow = false, Parent = parent })
	end
	local direction = Vector3.new(b.X - a.X, 0, b.Z - a.Z).Unit
	local count = math.floor((b - a).Magnitude / spec.EveryStuds)
	for index = 1, count - 1 do
		local at = hang(index / count) - UP * size[2] / 2
		Kit.wedge({
			Name = "Pennant",
			Size = Vector3.new(size[3], size[2], size[1]),
			CFrame = CFrame.lookAt(at, at - direction) * CFrame.Angles(0, 0, math.pi),
			Color = color(spec.Colors[index % #spec.Colors + 1]),
			CastShadow = false,
			CanCollide = false,
			CanQuery = false,
			Parent = parent,
		})
	end
	-- Optional bulbs between the flags, tagged NeonSign so the night switch lights them.
	local bulbs = spec.Bulbs
	if bulbs then
		local lit = math.floor((b - a).Magnitude / bulbs.EveryStuds)
		for index = 1, lit - 1 do
			Kit.ball(hang(index / lit) - UP * bulbs.DropStuds, bulbs.Studs, {
				Name = "Bulb",
				Color = color(bulbs.Colors[index % #bulbs.Colors + 1]),
				Tag = "NeonSign",
				Decor = true,
				CastShadow = false,
				Parent = parent,
			})
		end
	end
end

-- A shipping container standing on frame, long along the frame's X, its doors at +X. color is a hex value.
function Props.container(m: Modules, parent: Instance, frame: CFrame, color: string): Model
	local c, palette = m.World.ParkProps.Container, m.Palette
	-- Every yard, the ship and Dock 9 pass the light awning set: under golden light it washed out to pastel (G7.4 round 4).
	local h, s, v = m.Kit.color(color):ToHSV()
	color = "#" .. Color3.fromHSV(h, math.min(1, s * c.Deepen.Saturation), v * c.Deepen.Value):ToHex()
	local model = begin(m, "Container", parent)
	local size = Vector3.new(c.SizeStuds[1], c.SizeStuds[2], c.SizeStuds[3])
	local body = box(m, model, frame, "Body", size, CFrame.new(0, size.Y / 2, 0), { Color = color })
	local rib, bar = c.RibStuds, c.DoorBarStuds
	local ribs = math.floor(size.X / c.RibEveryStuds) - 1
	local height = size.Y - c.RibInsetStuds * 2
	for index = 1, ribs do
		local x = -size.X / 2 + index * size.X / (ribs + 1)
		for _, side in { -1, 1 } do
			box(m, model, frame, "Rib", Vector3.new(rib[1], height, rib[2]), CFrame.new(x, size.Y / 2, side * (size.Z / 2 + rib[2] / 2)), { Color = color, Decor = true, CastShadow = false })
		end
	end
	-- A darker door leaf pair with a seam and four locking bars: a plain end read as a blank wall at the end of an alley.
	local door = c.Door
	local shade = m.Kit.color(color):Lerp(m.Kit.color(palette[c.DoorBar]), door.Share)
	box(m, model, frame, "DoorLeaf", Vector3.new(door.ProudStuds, height, size.Z - c.Frame.Studs * 2), CFrame.new(size.X / 2 + door.ProudStuds / 2, size.Y / 2, 0), { Color = shade, Decor = true, CastShadow = false })
	box(m, model, frame, "DoorSeam", Vector3.new(door.ProudStuds * 2, height, door.SeamStuds), CFrame.new(size.X / 2 + door.ProudStuds, size.Y / 2, 0), { Color = palette[c.DoorBar], Decor = true, CastShadow = false })
	for _, share in door.BarsAt do
		box(m, model, frame, "DoorBar", Vector3.new(bar[2], height, bar[1]), CFrame.new(size.X / 2 + door.ProudStuds + bar[2] / 2, size.Y / 2, share * size.Z), { Color = palette[c.DoorBar], Decor = true, CastShadow = false })
	end
	-- A darker frame on the edges: without it a stack read as one flat block at street level.
	local f = c.Frame.Studs
	local edge = m.Kit.color(color):Lerp(m.Kit.color(palette[c.Frame.Toward]), c.Frame.Share)
	local proud = c.Frame.ProudStuds
	local px, pz, top = size.X / 2 - f / 2 + proud, size.Z / 2 - f / 2 + proud, size.Y - f / 2
	for _, sx in { -1, 1 } do
		for _, sz in { -1, 1 } do
			box(m, model, frame, "Corner", Vector3.new(f, size.Y, f), CFrame.new(sx * px, size.Y / 2, sz * pz), { Color = edge, Decor = true, CastShadow = false })
		end
		box(m, model, frame, "TopRail", Vector3.new(px * 2, f, f), CFrame.new(0, top, sx * pz), { Color = edge, Decor = true, CastShadow = false })
		box(m, model, frame, "EndRail", Vector3.new(f, f, pz * 2), CFrame.new(sx * px, top, 0), { Color = edge, Decor = true, CastShadow = false })
	end
	model.PrimaryPart = body
	return model
end

-- A container on a road chassis standing on frame, its nose at -X, wheels under the back and a landing leg under the front.
function Props.trailer(m: Modules, parent: Instance, frame: CFrame, color: string): Model
	local t, palette, Kit = m.World.ParkProps.Trailer, m.Palette, m.Kit
	local model = begin(m, "Trailer", parent)
	local chassis = t.ChassisStuds
	box(m, model, frame, "Chassis", Vector3.new(chassis[1], chassis[2], chassis[3]), CFrame.new(0, t.DeckY - chassis[2] / 2, 0), { Color = palette[t.Color] })
	Props.container(m, model, frame * CFrame.new(0, t.DeckY, 0), color)
	local wheel = t.WheelStuds
	for _, x in t.WheelsAtX do
		for _, side in { -1, 1 } do
			local z = side * (chassis[3] / 2 - wheel[2] / 2)
			Kit.rod((frame * CFrame.new(x, wheel[1] / 2, z - wheel[2] / 2)).Position, (frame * CFrame.new(x, wheel[1] / 2, z + wheel[2] / 2)).Position, wheel[1], { Name = "Wheel", Color = palette[t.Tyre], Parent = model })
		end
	end
	for _, side in { -1, 1 } do
		box(m, model, frame, "Leg", Vector3.new(t.LegStuds, t.DeckY - chassis[2], t.LegStuds), CFrame.new(t.LegAtX, (t.DeckY - chassis[2]) / 2, side * (chassis[3] / 2 - 1)), { Color = palette[t.Color], Decor = true, CastShadow = false })
	end
	return model
end

return Props
