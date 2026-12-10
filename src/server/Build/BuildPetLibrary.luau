--!strict
type Ctx = { load: (ModuleScript) -> any }
type Args = { Step: string, District: string? }
type Props = { [string]: any }
type Placed = { Part: BasePart, Side: number, Frame: CFrame, Radii: Vector3 }
type Pet = {
	m: any,
	Build: any,
	Row: any,
	Rig: any,
	Model: Model,
	Roles: { [string]: string },
	Glow: boolean,
	Reflectance: number,
	Material: Enum.Material?,
	Named: { [string]: { Placed } },
	Count: number,
	Eyes: { { Frame: CFrame, Side: number } },
	EyeMid: Vector3,
}

local BUILDER = "BuildPetLibrary"
local CYLINDER_UP = CFrame.Angles(0, 0, math.pi / 2)
local TONES = { Body = true, Accent = true, Belly = true }

local function modules(ctx: Ctx)
	local Shared = game.ReplicatedStorage.Source.Shared
	local Build = game.ServerScriptService.Source.Build
	return {
		Pets = ctx.load(Shared.Config.Pets),
		Build = ctx.load(Shared.Config.PetBuild),
		Rarities = ctx.load(Shared.Config.Rarities),
		Budgets = ctx.load(Shared.Config.Budgets),
		Theme = ctx.load(Shared.Config.Theme),
		Roles = ctx.load(Shared.Config.Roles),
		Kit = ctx.load(Build.Kit),
	}
end

local function vec(list: { number }): Vector3
	return Vector3.new(list[1], list[2], list[3])
end

local function flip(point: Vector3, mirrored: boolean): Vector3
	return if mirrored then Vector3.new(-point.X, point.Y, point.Z) else point
end

-- Mirroring across x keeps the x turn and negates the y and z turns, in any rotation order.
local function turnOf(list: { number }?, mirrored: boolean): CFrame
	if not list then
		return CFrame.identity
	end
	local sign = if mirrored then -1 else 1
	return CFrame.Angles(math.rad(list[1]), math.rad(list[2]) * sign, math.rad(list[3]) * sign)
end

local function merged(base: { [string]: any }?, over: { [string]: any }?): { [string]: any }
	local result = table.clone(base or {})
	for key, value in over or {} do
		result[key] = value
	end
	return result
end

local LISTS = { Add = true, Extras = true, RemoveExtras = true }
local MAPS = { Anchors = true, Eyes = true, Roles = true }

-- Pieces merge by name, lists append and maps merge, so a pet changes what its kits set without restating them.
local function combine(base: { [string]: any }, over: { [string]: any }): { [string]: any }
	local result = table.clone(base)
	for key, value in over do
		if key == "Pieces" then
			local pieces = table.clone(result.Pieces or {})
			for name, change in value do
				pieces[name] = merged(pieces[name], change)
			end
			result.Pieces = pieces
		elseif LISTS[key] then
			local list = table.clone(result[key] or {})
			table.move(value, 1, #value, #list + 1, list)
			result[key] = list
		elseif MAPS[key] then
			result[key] = merged(result[key], value)
		else
			result[key] = value
		end
	end
	return result
end

local function overOf(m: any, id: string): { [string]: any }
	local own = m.Build.Pets[id] or {}
	local result = {}
	for _, name in own.Kits or {} do
		local kit = m.Build.Kits[name]
		assert(kit, `BuildPetLibrary: unknown kit {name} on {id}`)
		result = combine(result, kit)
	end
	return combine(result, own)
end

local function colorOf(p: Pet, role: string): (string, string?)
	local resolved = if role == "Wing" then p.Roles.Wing or "Body" else role
	if TONES[resolved] then
		return p.Row[resolved], resolved
	end
	local themed = p.Build.ThemeRoles[resolved]
	if themed then
		return p.m.Theme.Color[themed], nil
	end
	local fixed = p.Build.Colors[resolved]
	assert(fixed, `BuildPetLibrary: no color for role {resolved}`)
	return fixed, nil
end

local function make(p: Pet, spec: any, name: string, cframe: CFrame, size: Vector3, shape: string): BasePart
	local role = spec.Role
	local hex, tone
	if spec.Color and string.sub(spec.Color, 1, 1) == "#" then
		hex = spec.Color
	else
		hex, tone = colorOf(p, spec.Color or role)
	end
	local props: Props = {
		Name = name,
		Size = size,
		CFrame = cframe,
		Color = hex,
		Decor = true,
		CastShadow = math.max(size.X, size.Y, size.Z) >= p.Build.ShadowMinStuds,
		Parent = p.Model,
	}
	if shape == "ball" then
		props.Shape = Enum.PartType.Ball
	elseif shape == "cyl" then
		props.Shape = Enum.PartType.Cylinder
	end
	local resolved = if role == "Wing" then p.Roles.Wing or "Body" else role
	if spec.Neon or (spec.Glow and p.Glow) then
		props.Material = Enum.Material.Neon
	elseif resolved == "Glass" then
		props.Material = Enum.Material.Glass
		props.Transparency = p.Build.GlassTransparency
	end
	local part = p.m.Kit.part(props)
	if shape == "ell" then
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType = Enum.MeshType.Sphere
		mesh.Parent = part
	end
	part:SetAttribute("Role", resolved)
	if tone then
		part:SetAttribute("Tone", tone)
		part.Reflectance = p.Reflectance
		if p.Material and part.Material ~= Enum.Material.Neon then
			part.Material = p.Material
		end
	end
	p.Count += 1
	return part
end

local function remember(p: Pet, name: string, placed: Placed)
	local list = p.Named[name]
	if not list then
		list = {}
		p.Named[name] = list
	end
	table.insert(list, placed)
end

-- A piece's points are local to its anchor frame. A mirrored copy takes the mirrored anchor frame and flips x inside it,
-- which is the exact mirror image both for a plain point anchor and for a lookAt frame such as an eye's.
local function placeOne(p: Pet, spec: any, name: string, frame: CFrame, mirrored: boolean)
	local shape = spec.Shape
	local side = if mirrored then 1 else -1
	local function point(list: { number }): Vector3
		return frame * flip(vec(list), mirrored)
	end
	if shape == "rod" then
		local a = point(spec.From)
		local b = if spec.ToMid then p.EyeMid else point(spec.To)
		local axis = (b - a).Unit
		local reference = if math.abs(axis.Y) > 0.99 then Vector3.xAxis else Vector3.yAxis
		local cframe = CFrame.fromMatrix((a + b) / 2, axis, axis:Cross(reference).Unit)
		local diameter = spec.Size[1]
		local part = make(p, spec, name, cframe, Vector3.new((b - a).Magnitude, diameter, diameter), "cyl")
		remember(p, name, { Part = part, Side = side, Frame = cframe, Radii = part.Size / 2 })
		return
	end
	local at = point(spec.At)
	local turn = frame.Rotation * turnOf(spec.Turn, mirrored)
	if shape == "ring" then
		local size = vec(spec.Size)
		local tilt = CFrame.Angles(math.rad(spec.Tilt or 0), 0, 0)
		for index = 1, spec.Count do
			local angle = (index - 1) * 2 * math.pi / spec.Count
			local cframe = CFrame.new(at) * turn * CFrame.Angles(0, angle, 0) * CFrame.new(0, 0, spec.Radius) * tilt
			make(p, spec, name, cframe, size, "ell")
		end
		return
	end
	if shape == "arc" then
		for index = 1, spec.Count do
			local share = (index - 1) / (spec.Count - 1)
			local angle = math.rad(spec.From + (spec.To - spec.From) * share)
			local diameter = spec.Size[1] + (spec.Size[2] - spec.Size[1]) * math.sin(math.pi * share)
			local cframe = CFrame.new(at) * turn * CFrame.new(spec.Radius * math.cos(angle), spec.Radius * math.sin(angle), 0)
			make(p, spec, name, cframe, Vector3.one * diameter, "ball")
		end
		return
	end
	local cframe = CFrame.new(at) * turn
	local size: Vector3
	local kind = shape
	if shape == "ell" or shape == "box" then
		size = vec(spec.Size)
	elseif shape == "ball" then
		size = Vector3.one * spec.Size[1]
	elseif shape == "disc" then
		size = Vector3.new(spec.Size[2], spec.Size[1], spec.Size[1])
		cframe *= CYLINDER_UP
		kind = "cyl"
	else
		error(`BuildPetLibrary: unknown shape {shape}`, 0)
	end
	local part = make(p, spec, name, cframe, size, kind)
	local radii = if kind == "cyl" then Vector3.new(size.Y, size.X, size.Z) / 2 else size / 2
	remember(p, name, { Part = part, Side = side, Frame = CFrame.new(at) * turn, Radii = radii })
end

local function place(p: Pet, spec: any, name: string, origin: Vector3, mirror: boolean?)
	placeOne(p, spec, name, CFrame.new(origin), false)
	if mirror then
		placeOne(p, spec, name, CFrame.new(flip(origin, true)), true)
	end
end

local function onEyes(p: Pet, spec: any, name: string)
	assert(#p.Eyes > 0, `BuildPetLibrary: {name} needs the eyes first`)
	for _, at in p.Eyes do
		placeOne(p, spec, name, at.Frame, at.Side > 0)
	end
end

local function scaled(spec: any, factor: number): any
	local copy = table.clone(spec)
	for _, key in { "At", "Size", "From", "To" } do
		if copy[key] then
			local list = {}
			for index, value in copy[key] do
				list[index] = value * factor
			end
			copy[key] = list
		end
	end
	if copy.Radius then
		copy.Radius *= factor
	end
	return copy
end

local function eye(p: Pet, placed: Placed, shareX: number, shareY: number, eyes: any)
	local r = placed.Radii
	local shareZ = -math.sqrt(math.max(0, 1 - shareX * shareX - shareY * shareY))
	local point, normal = p.m.Kit.ellipsoidPoint(placed.Frame, r, Vector3.new(shareX * r.X, shareY * r.Y, shareZ * r.Z))
	local size = vec(eyes.Size)
	local frame = p.m.Kit.onSurface(point, normal, p.Build.Eyes.Inset)
	table.insert(p.Eyes, { Frame = frame, Side = if shareX > 0 then 1 else -1 })
	make(p, { Role = "Eye", Color = eyes.Color, Neon = eyes.Neon }, "Eye", frame, size, "ell")
	local config = p.Build.Eyes
	-- On a near black body the dark eye vanished (Ember, Neon sheets): a pale rim behind it keeps the face.
	local body = p.Row.Body
	local rim = config.DarkRim
	if rim and not eyes.Color and type(body) == "string" and string.sub(body, 1, 1) == "#" then
		local c = Color3.fromHex(body)
		if 0.2126 * c.R + 0.7152 * c.G + 0.0722 * c.B < rim.BelowLuma then
			make(p, { Role = "Paper", Color = rim.Color }, "EyeRim", frame * CFrame.new(0, 0, size.Z * 0.35), size * rim.Scale, "ell")
		end
	end
	local ox, oy = config.ShineOffset[1], config.ShineOffset[2]
	local depth = size.Z / 2 * math.sqrt(math.max(0, 1 - (ox / (size.X / 2)) ^ 2 - (oy / (size.Y / 2)) ^ 2))
	make(p, { Role = "Shine" }, "Shine", frame * CFrame.new(ox, oy, -depth), Vector3.one * config.ShineStuds, "ball")
end

local function eyes(p: Pet, config: any)
	local settings = merged(p.Build.Eyes, config)
	if config.Each then
		local list = p.Named[config.Each]
		assert(list, `BuildPetLibrary: no piece {config.Each} for the eyes`)
		for _, placed in list do
			eye(p, placed, placed.Side * config.Spread, config.Lift, settings)
		end
		return
	end
	local head = p.Named[p.Rig.Head]
	assert(head, `BuildPetLibrary: no head piece {p.Rig.Head}`)
	for _, side in { -1, 1 } do
		eye(p, head[1], side * config.Spread, config.Lift, settings)
	end
end

-- A patch lies on a piece's surface (On, else the rig's Surface): Out lifts it along the normal, Turn turns it in the surface frame (-z out), Mirror adds a copy at -Yaw.
local function patch(p: Pet, spec: any, name: string)
	local surfaceName = spec.On or p.Rig.Surface or p.Build.SurfaceFallback
	local list = p.Named[surfaceName]
	assert(list, `BuildPetLibrary: no surface piece {surfaceName}`)
	local placed = list[1]
	for _, mirrored in (if spec.Mirror then { false, true } else { false }) do
		local yaw = if mirrored then -spec.Yaw else spec.Yaw
		local point, normal = p.m.Kit.onEllipsoid(placed.Frame, placed.Radii, yaw, spec.Pitch)
		local frame = p.m.Kit.onSurface(point, normal, -(spec.Out or 0)) * turnOf(spec.Turn, mirrored)
		make(p, spec, name, frame, vec(spec.Size), "ell")
	end
end

local function emitterColor(p: Pet, value: string?): ColorSequence
	if not value then
		local keys = {}
		local count = p.Build.RainbowKeys
		for index = 0, count - 1 do
			table.insert(keys, ColorSequenceKeypoint.new(index / (count - 1), Color3.fromHSV(index / count, 1, 1)))
		end
		return ColorSequence.new(keys)
	end
	local hex = if string.sub(value, 1, 1) == "#" then value else (colorOf(p, value))
	return ColorSequence.new(p.m.Kit.color(hex))
end

local function emitter(p: Pet, config: any, parent: Instance, color: ColorSequence, name: string)
	local particles = Instance.new("ParticleEmitter")
	particles.Name = name
	particles.Texture = config.Texture
	particles.Color = color
	particles.Rate = config.Rate
	particles.Lifetime = NumberRange.new(config.Lifetime[1], config.Lifetime[2])
	particles.Speed = NumberRange.new(config.Speed[1], config.Speed[2])
	particles.Size = NumberSequence.new(config.Size[1], config.Size[2])
	particles.SpreadAngle = Vector2.new(config.Spread or 0, config.Spread or 0)
	particles.Transparency = NumberSequence.new(config.Transparency or 0, 1)
	particles.LightEmission = p.Build.ParticleLightEmission
	if config.Acceleration then
		particles.Acceleration = vec(config.Acceleration)
	end
	particles.Parent = parent
	return particles
end

local function light(p: Pet, parent: Instance, color: Color3, range: number, brightness: number, name: string): PointLight
	local glow = Instance.new("PointLight")
	glow.Name = name
	glow.Color = color
	glow.Range = range
	glow.Brightness = brightness
	glow.Shadows = false
	glow.Parent = parent
	return glow
end

local function effects(p: Pet, root: BasePart, top: Vector3)
	local config = p.Build.Vfx[p.Row.Vfx]
	assert(config, `BuildPetLibrary: unknown effect {p.Row.Vfx}`)
	local point = Instance.new("Attachment")
	point.Name = "Fx"
	point.Position = Vector3.new(0, p.Build.HeightStuds * p.Build.VfxHeightShare, 0)
	point.Parent = root
	if config.Texture then
		emitter(p, config, point, emitterColor(p, if config.Rainbow then nil else config.Color), "Vfx")
	end
	if config.Light then
		local hex = colorOf(p, config.Light.Color)
		light(p, point, p.m.Kit.color(hex), config.Light.Range, config.Light.Brightness, "VfxLight")
	end

	local marks = p.Build.RarityFx[p.Row.Rarity]
	if not marks then
		return
	end
	local rarityHex = p.Build.RingColors[p.Row.Rarity] or p.m.Rarities.ById[p.Row.Rarity].Color
	local rimHex = if marks.Rainbow then p.m.Theme.Color[p.Build.ThemeRoles[p.Build.SecretRimRole]] else rarityHex
	local rimColor = p.m.Kit.color(rimHex)
	local ground = Instance.new("Attachment")
	ground.Name = "RarityFx"
	ground.Parent = root
	-- Rainbow marks keep their place in the spectrum as Hue so the renderer can slide every mark together.
	local function mark(props: Props, kind: string, share: number?): BasePart
		if marks.Rainbow and share then
			props.Color = Color3.fromHSV(share, p.Build.RainbowSaturation, 1)
		else
			props.Color = props.Color or rimHex
		end
		props.Material = props.Material or Enum.Material.Neon
		props.Decor = true
		props.CastShadow = false
		props.Parent = p.Model
		local part = p.m.Kit.part(props)
		part:SetAttribute("Fx", kind)
		if marks.Rainbow and share then
			part:SetAttribute("Hue", share)
		end
		return part
	end
	local ring = p.Build.Ring
	local reach = 0
	for _, part in p.Model:GetDescendants() do
		if part:IsA("BasePart") and part ~= root and not table.find(ring.ReachSkips, part.Name) then
			local cframe = part.CFrame
			local half = part.Size / 2
			local right, up, back = cframe.RightVector, cframe.UpVector, cframe.LookVector
			local x = math.abs(right.X) * half.X + math.abs(up.X) * half.Y + math.abs(back.X) * half.Z
			local z = math.abs(right.Z) * half.X + math.abs(up.Z) * half.Y + math.abs(back.Z) * half.Z
			reach = math.max(reach, math.abs(cframe.X) + x, math.abs(cframe.Z) + z)
		end
	end
	local outer = reach * ring.DiameterShare
	if marks.Rings then
		local bar = ring.BarStuds * marks.Bar
		local y = ring.LiftStuds + bar / 2
		for band = 1, marks.Rings do
			local radius = outer - (band - 1) * ring.BandGapStuds
			local piece = 2 * math.pi * radius / ring.Segments
			for index = 1, ring.Segments do
				local share = (index - 0.5) / ring.Segments
				mark({
					Name = "Ring",
					Size = Vector3.new(bar, bar, piece * ring.OverlapShare),
					CFrame = CFrame.Angles(0, share * 2 * math.pi, 0) * CFrame.new(radius, y, 0),
				}, "Ring", share)
			end
		end
		mark({
			Name = "RingFill",
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(ring.FillStuds, outer * 2, outer * 2),
			CFrame = CFrame.new(0, ring.LiftStuds / 2, 0) * CYLINDER_UP,
			Color = rarityHex,
			Transparency = marks.FillTransparency or ring.FillTransparency,
		}, "Ring")
	end
	if marks.Pillar then
		local pillar = p.Build.Pillar
		local tip = Instance.new("Attachment")
		tip.Name = "PillarTip"
		tip.Position = Vector3.new(0, pillar.HeightStuds, 0)
		tip.Parent = root
		local beam = Instance.new("Beam")
		beam.Name = "Pillar"
		beam.Attachment0 = ground
		beam.Attachment1 = tip
		beam.Color = if marks.Rainbow then emitterColor(p, nil) else ColorSequence.new(p.m.Kit.color(rarityHex))
		beam.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(pillar.BaseFadeShare, pillar.Transparency[1]),
			NumberSequenceKeypoint.new(1, pillar.Transparency[2]),
		})
		beam.Width0 = pillar.Width[1]
		beam.Width1 = pillar.Width[2]
		beam.LightEmission = 1
		beam.FaceCamera = true
		-- One segment shows only the ends of a color sequence: the rainbow blended to the Mythic's pink.
		beam.Segments = if marks.Rainbow then pillar.RainbowSegments else 1
		beam.Parent = root
	end
	if marks.Sparkles then
		local color = if marks.Rainbow then emitterColor(p, nil) else ColorSequence.new(rimColor)
		local rising = emitter(p, p.Build.Sparkles, ground, color, "Sparkles")
		rising.EmissionDirection = Enum.NormalId.Top
	end
	if marks.Aura then
		emitter(p, p.Build.Aura, ground, ColorSequence.new(p.m.Kit.color(rarityHex)), "Aura")
	end
	if marks.Light then
		local glow = light(p, point, rimColor, p.Build.Light.Range, p.Build.Light.Brightness, "RarityLight")
		glow:SetAttribute("Pulse", marks.Pulse == true)
	end
	if marks.Motes then
		local motes = p.Build.Motes
		for index = 1, motes.Count do
			local share = (index - 1) / motes.Count
			mark({
				Name = "Mote",
				Shape = Enum.PartType.Ball,
				Size = Vector3.one * motes.Studs,
				CFrame = CFrame.Angles(0, share * 2 * math.pi, 0) * CFrame.new(reach * motes.RadiusShare + motes.Studs, p.Build.HeightStuds * motes.HeightShare, 0),
			}, "Mote", share)
		end
	end
	if marks.Halo then
		local halo = p.Build.Halo
		local center = top + Vector3.new(0, halo.LiftStuds, 0)
		for index = 1, halo.Count do
			local share = (index - 1) / halo.Count
			local angle = share * 2 * math.pi
			mark({
				Name = "Halo",
				Shape = Enum.PartType.Ball,
				Size = Vector3.one * halo.Studs,
				CFrame = CFrame.new(center + Vector3.new(halo.Radius * math.sin(angle), 0, halo.Radius * math.cos(angle))),
			}, "Halo", share)
		end
	end
end

local function build(m: any, kit: any, id: string, folder: Instance): { [string]: any }
	local row = m.Pets.ById[id]
	assert(row, `BuildPetLibrary: no pet {id}`)
	local rig = m.Build.Rigs[row.Rig]
	assert(rig, `BuildPetLibrary: no rig {row.Rig}`)
	local over = overOf(m, id)
	local model: Model = kit:model(id, nil)
	local p: Pet = {
		m = m,
		Build = m.Build,
		Row = row,
		Rig = rig,
		Model = model,
		Roles = over.Roles or {},
		Glow = m.Build.GlowVfx[row.Vfx] == true,
		Reflectance = over.Reflectance or 0,
		Material = if over.Material then (Enum.Material :: any)[over.Material] else nil,
		Named = {},
		Count = 0,
		Eyes = {},
		EyeMid = Vector3.zero,
	}
	local root = m.Kit.part({
		Name = "Root",
		Size = Vector3.one,
		CFrame = CFrame.identity,
		Transparency = 1,
		Decor = true,
		CastShadow = false,
		Parent = model,
	})
	model.PrimaryPart = root

	-- Pieces on the body come first, then the eyes, then everything that hangs on an anchor, an eye or a surface piece.
	local pieces = {}
	local later = {}
	for _, piece in rig.Pieces do
		local change = over.Pieces and over.Pieces[piece.Name]
		if not (change and change.Remove) then
			table.insert(pieces, merged(piece, change))
		end
	end
	for _, piece in over.Add or {} do
		if piece.Anchor or piece.Shape == "patch" then
			table.insert(later, piece)
		else
			table.insert(pieces, piece)
		end
	end
	for _, piece in pieces do
		place(p, piece, piece.Name, Vector3.zero, piece.Mirror)
	end

	local anchors = merged(rig.Anchors, over.Anchors)
	local function anchor(name: string): Vector3
		local at = anchors[name]
		assert(at, `BuildPetLibrary: rig {row.Rig} has no {name} anchor`)
		return vec(at)
	end
	local function hang(piece: any, name: string)
		if piece.Shape == "patch" then
			patch(p, piece, name)
		elseif piece.Anchor == "Eye" then
			onEyes(p, piece, name)
		else
			place(p, piece, name, anchor(piece.Anchor), piece.Mirror)
		end
	end

	eyes(p, merged(rig.Eyes, over.Eyes))
	local mid = Vector3.zero
	for _, at in p.Eyes do
		mid += at.Frame.Position / #p.Eyes
	end
	p.EyeMid = mid

	local earKind = over.Ears or row.Ears
	local ears = m.Build.EarKinds[earKind]
	assert(ears, `BuildPetLibrary: unknown ears {earKind} on {id}`)
	for _, piece in ears do
		place(p, scaled(piece, over.EarScale or 1), "Ear", anchor("Ear"), true)
	end
	local tailKind = over.Tail or row.Tail
	local tail = m.Build.TailKinds[tailKind]
	assert(tail, `BuildPetLibrary: unknown tail {tailKind} on {id}`)
	for _, piece in tail do
		place(p, if over.TailRole then merged(piece, { Role = over.TailRole }) else piece, "Tail", anchor("Tail"), piece.Mirror)
	end
	local dropped = {}
	for _, kind in over.RemoveExtras or {} do
		dropped[kind] = true
	end
	local extras = {}
	for _, kind in row.Extras do
		if not dropped[kind] then
			table.insert(extras, kind)
		end
	end
	for _, kind in over.Extras or {} do
		table.insert(extras, kind)
	end
	for _, kind in extras do
		local extra = m.Build.ExtraKinds[kind]
		assert(extra, `BuildPetLibrary: unknown extra {kind} on {id}`)
		for _, piece in extra do
			hang(piece, piece.Name or kind)
		end
	end
	for _, piece in later do
		hang(piece, piece.Name)
	end

	-- Parts are scaled in place, not with ScaleTo: runtime sizes call ScaleTo with an absolute factor, which would replace this one.
	local scale = over.Scale or 1
	if scale ~= 1 then
		for _, part in model:GetDescendants() do
			if part:IsA("BasePart") and part ~= root then
				local frame = part.CFrame
				part.Size *= scale
				part.CFrame = frame.Rotation + frame.Position * scale
			end
		end
	end

	local budget = m.Budgets.PetParts
	local most = if budget.HighRarities[row.Rarity] then budget.HighMax else budget.Max
	assert(p.Count >= budget.Min and p.Count <= most, `BuildPetLibrary: {id} has {p.Count} parts, the budget is {budget.Min} to {most}`)

	local extent = model:GetExtentsSize()
	local box = model:GetBoundingBox()
	local top = box.Position.Y + extent.Y / 2
	effects(p, root, anchor("Top") * scale)

	model:SetAttribute("PetId", id)
	model:SetAttribute("Rig", row.Rig)
	model:SetAttribute("Rarity", row.Rarity)
	model:SetAttribute("District", row.District)
	model:SetAttribute("Hover", if over.Hover ~= nil then over.Hover == true else rig.Hover == true)
	model:SetAttribute("Swim", if over.Swim ~= nil then over.Swim == true else m.Build.Motion.Swim.Rigs[row.Rig] == true)
	model:SetAttribute("Parts", p.Count)
	model:SetAttribute("Height", top)
	model.Parent = folder
	return { Parts = p.Count, Height = math.round(top * 100) / 100 }
end

local function folderOf(m: any): Instance
	local assets = game.ReplicatedStorage:FindFirstChild("Assets")
	if not assets then
		assets = Instance.new("Folder")
		assets.Name = "Assets"
		assets.Parent = game.ReplicatedStorage
	end
	local pets = (assets :: Instance):FindFirstChild(m.Build.Folder)
	if not pets then
		pets = Instance.new("Folder")
		pets.Name = m.Build.Folder
		pets.Parent = assets
	end
	return pets :: Instance
end

local function district(m: any, id: string)
	local list = m.Pets.ByDistrict[id]
	assert(list, `BuildPetLibrary: no district {id}`)
	local folder = folderOf(m)
	local kit = m.Kit.new(`{BUILDER}:{id}`)
	local removed = kit:clear({ folder })
	local each: { [string]: any } = {}
	for _, petId in list do
		each[petId] = build(m, kit, petId, folder)
	end
	local report = kit:report({ folder })
	report.Step = "district"
	report.District = id
	report.Removed = removed
	report.Each = each
	return report
end

-- Role pets belong to no district: the mastery list in Config/Roles names them.
local function roles(m: any)
	local folder = folderOf(m)
	local kit = m.Kit.new(`{BUILDER}:roles`)
	local removed = kit:clear({ folder })
	local each: { [string]: any } = {}
	for _, roleId in m.Roles.Order do
		local petId = m.Roles.ById[roleId].MasteryPet
		if petId ~= "" then
			each[petId] = build(m, kit, petId, folder)
		end
	end
	local report = kit:report({ folder })
	report.Step = "roles"
	report.Removed = removed
	report.Each = each
	return report
end

-- Special pets: every row with no District, except the role pets the roles step builds.
local function specials(m: any)
	local folder = folderOf(m)
	local kit = m.Kit.new(`{BUILDER}:specials`)
	local removed = kit:clear({ folder })
	local rolePets = {}
	for _, roleId in m.Roles.Order do
		rolePets[m.Roles.ById[roleId].MasteryPet] = true
	end
	local ids = {}
	for petId, row in m.Pets.ById do
		if row.District == nil and not rolePets[petId] then
			table.insert(ids, petId)
		end
	end
	table.sort(ids)
	local each: { [string]: any } = {}
	for _, petId in ids do
		each[petId] = build(m, kit, petId, folder)
	end
	local report = kit:report({ folder })
	report.Step = "specials"
	report.Removed = removed
	report.Each = each
	return report
end

local function steps(ctx: Ctx): { Args }
	local list: { Args } = {}
	for _, id in ctx.load(game.ReplicatedStorage.Source.Shared.Config.PetBuild).Districts do
		table.insert(list, { Step = "district", District = id })
	end
	table.insert(list, { Step = "roles" })
	table.insert(list, { Step = "specials" })
	return list
end

local function run(ctx: Ctx, args: Args?)
	if args and args.Step == "roles" then
		return roles(modules(ctx))
	end
	if args and args.Step == "specials" then
		return specials(modules(ctx))
	end
	assert(args and args.District, "BuildPetLibrary: give a district")
	return district(modules(ctx), args.District)
end

return { run = run, steps = steps }
