--!strict
local Config = script.Parent:WaitForChild("Config")
local Districts = require(Config.Districts) :: any
local Vfx = require(Config.Vfx) :: any

local EventProps = {}

local LOOK = Vfx.Events

local function part(name: string, size: Vector3, color: string, parent: Instance, props: { [string]: any }?): Part
	local made = Instance.new("Part")
	made.Name = name
	made.Size = size
	made.Color = Color3.fromHex(color)
	made.Material = Enum.Material.SmoothPlastic
	made.Anchored = true
	made.CanCollide = false
	made.CanTouch = false
	made.CastShadow = true
	made.TopSurface = Enum.SurfaceType.Smooth
	made.BottomSurface = Enum.SurfaceType.Smooth
	for key, value in props or {} do
		(made :: any)[key] = value
	end
	made.Parent = parent
	return made
end

-- A Ball part is always round; a sphere mesh stretches to the part's size, so an egg stays egg shaped.
local function ellipsoid(made: Part)
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = made
end

-- A wooden crate with dark bands and a pale stamp; its pivot is the middle of its base.
function EventProps.crate(district: string?, smoke: boolean): Model
	local c = LOOK.Crate
	local model = Instance.new("Model")
	model.Name = "Crate"
	local s = c.SizeStuds
	local body = part("Body", Vector3.new(s, s, s), c.Wood, model, { Material = Enum.Material.WoodPlanks, CanQuery = true })
	model.PrimaryPart = body
	for _, y in { -s * 0.32, s * 0.32 } do
		part("Band", Vector3.new(s + 0.06, c.BandStuds, s + 0.06), c.Band, model, { CFrame = CFrame.new(0, y, 0), Material = Enum.Material.Wood })
	end
	local row = if district then Districts.ById[district] else nil
	-- A pale square on brown read as a shipping box (loop pass 1, Egg Rush 4): an egg stamp in the district's color on every side.
	-- A cream stamp read as a blank label (loop pass 2), so the district's color stays.
	local tint = if row then row.Palette.Primary else c.EventStamp
	for turn = 0, 3 do
		local face = CFrame.Angles(0, turn * math.pi / 2, 0) * CFrame.new(0, 0, s / 2 + 0.04)
		local stamp = part("Stamp", Vector3.new(c.StampStuds * c.EggShape[1], c.StampStuds * c.EggShape[2], 0.08), tint, model, { CFrame = face, CastShadow = false })
		ellipsoid(stamp)
	end
	if smoke and row then
		local glow = c.Glow
		local inside = part("Glow", Vector3.new(s * glow.InsetShare, 0.06, s * glow.InsetShare), glow.Color, model, {
			CFrame = CFrame.new(0, s / 2 + 0.03, 0),
			Material = Enum.Material.Neon,
			CastShadow = false,
		})
		local light = Instance.new("PointLight")
		light.Color = Color3.fromHex(glow.Color)
		light.Brightness = glow.Brightness
		light.Range = glow.RangeStuds
		light.Parent = inside
		local egg = c.Egg
		local height = s * egg.Share[2]
		local peek = part("Egg", Vector3.new(s * egg.Share[1], height, s * egg.Share[1]), tint, model, { CFrame = CFrame.new(0, s / 2 + height * (egg.ShowShare - 0.5), 0) })
		ellipsoid(peek)
		local lidLook = c.Lid
		local hinge = CFrame.new(0, s / 2, s / 2) * CFrame.Angles(math.rad(lidLook.OpenDeg), 0, 0)
		part("Lid", Vector3.new(s + 0.06, lidLook.Studs, s), c.Wood, model, { CFrame = hinge * CFrame.new(0, lidLook.Studs / 2, -s / 2), Material = Enum.Material.WoodPlanks })
		for _, along in { -s * 0.32, s * 0.32 } do
			part("LidBand", Vector3.new(s + 0.1, lidLook.Studs + 0.06, c.BandStuds), c.Band, model, { CFrame = hinge * CFrame.new(0, lidLook.Studs / 2, -s / 2 + along), Material = Enum.Material.Wood })
		end
		local sparkle = c.Sparkle
		local at = Instance.new("Attachment")
		at.Name = "Sparkle"
		at.Position = Vector3.new(0, s / 2 + height * egg.ShowShare, 0)
		at.Parent = body
		local emitter = Instance.new("ParticleEmitter")
		emitter.Texture = Vfx.SparkTexture
		emitter.Color = ColorSequence.new(Color3.fromHex(sparkle.Color))
		emitter.Rate = sparkle.Rate
		emitter.Size = NumberSequence.new(sparkle.SizeStuds[1], sparkle.SizeStuds[2])
		emitter.Lifetime = NumberRange.new(sparkle.LifeSeconds[1], sparkle.LifeSeconds[2])
		emitter.Speed = NumberRange.new(sparkle.Speed[1], sparkle.Speed[2])
		emitter.SpreadAngle = Vector2.new(sparkle.Spread, sparkle.Spread)
		emitter.LightEmission = 1
		emitter.Parent = at
		local beam = c.Beacon
		local beacon = part("Beacon", Vector3.new(beam.HeightStuds, beam.Studs, beam.Studs), tint, model, {
			CFrame = CFrame.new(0, s / 2 + beam.HeightStuds / 2, 0) * CFrame.Angles(0, 0, math.pi / 2),
			Material = Enum.Material.Neon,
			Transparency = beam.Transparency,
			CastShadow = false,
			CanQuery = false,
		})
		beacon.Shape = Enum.PartType.Cylinder
	end
	if smoke and district then
		local attachment = Instance.new("Attachment")
		attachment.Name = "Smoke"
		attachment.Position = Vector3.new(0, s / 2, 0)
		attachment.Parent = body
		local emitter = Instance.new("ParticleEmitter")
		local look = c.Smoke
		emitter.Texture = LOOK.SmokeTexture
		emitter.Color = ColorSequence.new(Color3.fromHex(if row then row.Palette.Primary else c.EventStamp))
		emitter.Rate = look.Rate
		emitter.Size = NumberSequence.new(look.SizeStuds[1], look.SizeStuds[2])
		emitter.Lifetime = NumberRange.new(look.LifeSeconds[1], look.LifeSeconds[2])
		emitter.Speed = NumberRange.new(look.Speed[1], look.Speed[2])
		emitter.SpreadAngle = Vector2.new(look.Spread, look.Spread)
		emitter.Transparency = NumberSequence.new(look.Transparency[1], look.Transparency[2])
		emitter.LightInfluence = 0.6
		emitter.Parent = attachment
	end
	model:PivotTo(CFrame.new(0, s / 2, 0))
	-- With a PrimaryPart the model's pivot is that part's pivot, not WorldPivot: placed by its middle the crate sat half under the ground (loop pass 1).
	body.PivotOffset = CFrame.new(0, -s / 2, 0)
	return model
end

-- A scorched disc ringed with rocks, a few glowing embers and a tall beacon round a landed meteor egg; pivot is the ground at its middle.
function EventProps.crater(): Model
	local c = LOOK.Crater
	local model = Instance.new("Model")
	model.Name = "Crater"
	local scorch = part("Scorch", Vector3.new(c.ScorchStuds[2], c.ScorchStuds[1], c.ScorchStuds[1]), c.Scorch, model, {
		CFrame = CFrame.new(0, c.ScorchStuds[2] / 2, 0) * CFrame.Angles(0, 0, math.pi / 2),
		CastShadow = false,
		CanQuery = false,
	})
	scorch.Shape = Enum.PartType.Cylinder
	model.PrimaryPart = scorch
	scorch.PivotOffset = CFrame.Angles(0, 0, -math.pi / 2) * CFrame.new(0, -c.ScorchStuds[2] / 2, 0)
	local reach = c.ScorchStuds[1] / 2
	for index = 1, c.RimRocks do
		local angle = (index - 1) / c.RimRocks * 2 * math.pi
		local size = c.RockStuds[1 + (index - 1) % #c.RockStuds]
		local tilt = math.rad(c.RockTiltDeg[1] + (c.RockTiltDeg[2] - c.RockTiltDeg[1]) * ((index * 7) % 5) / 4)
		local out = reach * (0.92 + 0.16 * ((index * 3) % 4) / 3)
		local rock = part("Rim", Vector3.new(size * 1.2, size * 0.75, size), c.Rim, model, {
			CFrame = CFrame.new(math.cos(angle) * out, size * 0.75 * (0.5 - c.RockSinkShare), math.sin(angle) * out) * CFrame.Angles(0, angle + index, tilt),
			CanQuery = false,
		})
		ellipsoid(rock)
	end
	for index = 1, c.Embers do
		local angle = (index - 0.5) / c.Embers * 2 * math.pi
		local ember = part("Ember", Vector3.one * c.EmberStuds, c.Ember, model, {
			CFrame = CFrame.new(math.cos(angle) * reach * 0.55, c.EmberStuds * 0.3, math.sin(angle) * reach * 0.55),
			Material = Enum.Material.Neon,
			CastShadow = false,
			CanQuery = false,
		})
		ellipsoid(ember)
	end
	local pool = part("Pool", Vector3.new(0.05, c.Pool.Studs, c.Pool.Studs), c.Ember, model, {
		CFrame = CFrame.new(0, c.ScorchStuds[2] + 0.03, 0) * CFrame.Angles(0, 0, math.pi / 2),
		Material = Enum.Material.Neon,
		Transparency = c.Pool.Transparency,
		CastShadow = false,
		CanQuery = false,
	})
	pool.Shape = Enum.PartType.Cylinder
	local light = Instance.new("PointLight")
	light.Color = Color3.fromHex(c.Ember)
	light.Range = c.Glow.Range
	light.Brightness = c.Glow.Brightness
	light.Shadows = false
	local holder = part("Glow", Vector3.one * 0.2, c.Ember, model, {
		CFrame = CFrame.new(0, c.Glow.LiftStuds, 0),
		Transparency = 1,
		CastShadow = false,
		CanQuery = false,
	})
	light.Parent = holder
	-- One Beam fades from base to tip: stacked neon cylinders showed a step at every join.
	local beam = c.Beacon
	local base = Instance.new("Attachment")
	base.Name = "BeaconBase"
	base.Parent = holder
	base.Position = Vector3.new(0, -c.Glow.LiftStuds, 0)
	local tip = Instance.new("Attachment")
	tip.Name = "BeaconTip"
	tip.Parent = holder
	tip.Position = Vector3.new(0, beam.HeightStuds - c.Glow.LiftStuds, 0)
	for _, layer in { { Name = "Beacon", Width = 1, Floor = 0 }, { Name = "BeaconHalo", Width = c.BeaconHalo.WidthShare, Floor = c.BeaconHalo.Transparency } } do
		local column = Instance.new("Beam")
		column.Name = layer.Name
		column.Attachment0 = base
		column.Attachment1 = tip
		column.Color = ColorSequence.new(Color3.fromHex(beam.Colors[1]), Color3.fromHex(beam.Colors[2]))
		local fade: { NumberSequenceKeypoint } = {}
		for _, key in beam.Fade do
			table.insert(fade, NumberSequenceKeypoint.new(key[1], key[2] + (1 - key[2]) * layer.Floor))
		end
		column.Transparency = NumberSequence.new(fade)
		column.Width0 = beam.Studs * layer.Width
		column.Width1 = beam.Studs * layer.Width * beam.TopShare
		column.FaceCamera = true
		column.LightEmission = beam.LightEmission
		column.Brightness = beam.Brightness
		column.LightInfluence = 0
		column.Segments = 1
		if layer.Floor > 0 then
			column.Texture = c.BeaconTexture
			column.TextureMode = Enum.TextureMode.Stretch
			column.TextureLength = 1
		end
		column.Parent = holder
	end
	for _, spec in { { Look = c.Rise, Texture = Vfx.SparkTexture, Emission = 1 }, { Look = c.Smoke, Texture = LOOK.SmokeTexture, Emission = 0 } } do
		local look = spec.Look
		local emitter = Instance.new("ParticleEmitter")
		emitter.Texture = spec.Texture
		emitter.Color = ColorSequence.new(Color3.fromHex(look.Color))
		emitter.Rate = look.Rate
		emitter.Size = NumberSequence.new(look.SizeStuds[1], look.SizeStuds[2])
		emitter.Lifetime = NumberRange.new(look.LifeSeconds[1], look.LifeSeconds[2])
		emitter.Speed = NumberRange.new(look.Speed[1], look.Speed[2])
		emitter.SpreadAngle = Vector2.new(look.Spread, look.Spread)
		if look.Transparency then
			emitter.Transparency = NumberSequence.new(look.Transparency[1], look.Transparency[2])
		end
		emitter.LightEmission = spec.Emission
		emitter.Parent = base
	end
	return model
end

-- A striped canopy of panels round a top, with cords down to where the crate hangs; pivot is the hang point.
function EventProps.parachute(): Model
	local p = LOOK.Parachute
	local model = Instance.new("Model")
	model.Name = "Parachute"
	local hang = part("Hang", Vector3.new(0.3, 0.3, 0.3), p.Cord, model, { Transparency = 1, CastShadow = false })
	model.PrimaryPart = hang
	local top = Vector3.new(0, p.CordStuds + p.DropStuds, 0)
	local panelWidth = 2 * math.pi * p.RadiusStuds / p.Panels * 1.08
	local slope = math.atan2(p.DropStuds, p.RadiusStuds)
	for index = 1, p.Panels do
		local angle = (index - 0.5) / p.Panels * 2 * math.pi
		local along = Vector3.new(math.cos(angle), 0, math.sin(angle))
		local middle = top + along * (p.RadiusStuds / 2) - Vector3.new(0, p.DropStuds / 2, 0)
		local length = math.sqrt(p.RadiusStuds ^ 2 + p.DropStuds ^ 2)
		local frame = CFrame.lookAt(middle, middle + along) * CFrame.Angles(-slope, 0, 0)
		part("Panel", Vector3.new(panelWidth, p.PanelThickStuds, length), p.Colors[(index - 1) % #p.Colors + 1], model, { CFrame = frame, CastShadow = false })
		local rim = top + along * p.RadiusStuds - Vector3.new(0, p.DropStuds, 0)
		local cordMiddle = rim / 2
		part("Cord", Vector3.new(0.08, 0.08, rim.Magnitude), p.Cord, model, { CFrame = CFrame.lookAt(cordMiddle, rim), CastShadow = false })
	end
	part("Cap", Vector3.new(1.2, 0.4, 1.2), p.Colors[1], model, { CFrame = CFrame.new(top + Vector3.new(0, 0.1, 0)), Shape = Enum.PartType.Cylinder, CastShadow = false })
	model.WorldPivot = CFrame.new()
	return model
end

-- A spent canopy slumped in a low striped heap beside its crate, leaning back toward it, two cords running up to the crate's side; the crate is at the origin, the heap out along +X.
-- A flat fan on the road could not be seen from the street (loop pass 2).
function EventProps.drapedChute(): Model
	local p = LOOK.Parachute
	local d = p.Drape
	local model = Instance.new("Model")
	model.Name = "DrapedChute"
	local anchor = part("Anchor", Vector3.new(0.3, 0.3, 0.3), p.Cord, model, { Transparency = 1, CastShadow = false })
	model.PrimaryPart = anchor
	local lean = CFrame.new(d.OffsetStuds + d.RadiusStuds, 0, 0) * CFrame.Angles(0, 0, math.rad(d.LeanDeg))
	local top = Vector3.new(0, d.HeightStuds, 0)
	local length = math.sqrt(d.RadiusStuds ^ 2 + d.HeightStuds ^ 2)
	local slope = math.atan2(d.HeightStuds, d.RadiusStuds)
	local width = 2 * math.pi * d.RadiusStuds / d.Panels * 1.1
	for index = 1, d.Panels do
		local angle = (index - 0.5) / d.Panels * 2 * math.pi
		local along = Vector3.new(math.cos(angle), 0, math.sin(angle))
		local middle = top + along * (d.RadiusStuds / 2) - Vector3.new(0, d.HeightStuds / 2, 0)
		local frame = lean * CFrame.lookAt(middle, middle + along) * CFrame.Angles(-slope, 0, 0)
		part("Panel", Vector3.new(width, p.PanelThickStuds, length), p.Colors[(index - 1) % #p.Colors + 1], model, { CFrame = frame })
	end
	local from = Vector3.new(LOOK.Crate.SizeStuds / 2, d.CordHeightStuds, 0)
	for _, side in { -1, 1 } do
		local tip = (lean * CFrame.new(-d.RadiusStuds * 0.8, 0.2, side * d.RadiusStuds * 0.5)).Position
		part("Cord", Vector3.new(0.08, 0.08, (tip - from).Magnitude), p.Cord, model, { CFrame = CFrame.lookAt((from + tip) / 2, tip), CastShadow = false })
	end
	model.WorldPivot = CFrame.new()
	return model
end

-- The Stork Express: a white blimp shaped like a stork with a beak at the front and a basket under it; faces -Z.
function EventProps.stork(): Model
	local k = LOOK.Stork
	local model = Instance.new("Model")
	model.Name = "StorkExpress"
	local body = part("Body", Vector3.new(k.Body[1], k.Body[2], k.Body[3]), k.Plumage, model, { Shape = Enum.PartType.Ball })
	-- A ball part is round whatever its size: a mesh stretches it into the blimp's long body.
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = body
	model.PrimaryPart = body
	local front = -k.Body[3] / 2
	local headAt = Vector3.new(0, k.NeckLift, front - k.Head * 0.15)
	part("Neck", Vector3.new(k.Head * 0.55, k.NeckLift + 2, k.Head * 0.55), k.Plumage, model, { CFrame = CFrame.new(0, k.NeckLift / 2, front + 1) })
	part("Head", Vector3.new(k.Head, k.Head, k.Head), k.Plumage, model, { Shape = Enum.PartType.Ball, CFrame = CFrame.new(headAt) })
	local beakLength = k.Head * 1.6
	part("Beak", Vector3.new(1.2, 1.2, beakLength), k.Beak, model, { CFrame = CFrame.new(headAt + Vector3.new(0, -0.6, -k.Head / 2 - beakLength / 2 + 0.4)) * CFrame.Angles(math.rad(-8), 0, 0) })
	for _, side in { 1, -1 } do
		part("Eye", Vector3.new(0.9, 0.9, 0.9), k.WingTip, model, { Shape = Enum.PartType.Ball, CFrame = CFrame.new(headAt + Vector3.new(side * k.Head * 0.42, 0.8, -k.Head * 0.2)) })
		local wing = part("Wing", Vector3.new(k.WingSpan / 2, 0.6, k.Body[3] * 0.42), k.Plumage, model, { CFrame = CFrame.new(side * (k.Body[1] / 2 + k.WingSpan / 4 - 1), 1.5, 0) })
		wing:SetAttribute("Side", side)
		part("WingTip", Vector3.new(k.WingSpan / 6, 0.62, k.Body[3] * 0.42), k.WingTip, model, { CFrame = CFrame.new(side * (k.Body[1] / 2 + k.WingSpan / 2 - k.WingSpan / 12 - 1), 1.5, 0) })
		part("Leg", Vector3.new(0.6, 7, 0.6), k.Legs, model, { CFrame = CFrame.new(side * 1.6, -k.Body[2] / 2 - 2.5, 4) })
		part("Fin", Vector3.new(0.5, 5, 5), k.Plumage, model, { CFrame = CFrame.new(side * 2.5, 2, k.Body[3] / 2 - 2) * CFrame.Angles(0, 0, math.rad(side * 35)) })
	end
	part("Tail", Vector3.new(0.5, 6, 6), k.WingTip, model, { CFrame = CFrame.new(0, 3, k.Body[3] / 2 - 1.5) })
	local basketTop = -k.Body[2] / 2 - 5.5
	part("Basket", Vector3.new(6, 3.2, 6), k.Basket, model, { Material = Enum.Material.Wood, CFrame = CFrame.new(0, basketTop - 1.6, 2) })
	for _, x in { -1.4, 1.4 } do
		part("Crate", Vector3.new(2, 2, 2), LOOK.Crate.Wood, model, { Material = Enum.Material.WoodPlanks, CFrame = CFrame.new(x, basketTop + 0.4, 2) })
	end
	local lamp = Instance.new("PointLight")
	lamp.Range = k.Light.Range
	lamp.Brightness = k.Light.Brightness
	lamp.Color = Color3.fromHex(k.Light.Color)
	lamp.Parent = body
	model.WorldPivot = body.CFrame
	return model
end

return EventProps
