--!strict
-- Templates for the city's life, in ReplicatedStorage.Assets: the Synty prop cars for traffic and parking, and the gull,
-- the pigeon, two boats and the blimp built from parts. Every template looks along -z with its origin where the client
-- places it: a car on the road under its middle, a bird's body center (a pigeon's feet), a boat at the waterline, the
-- blimp's middle. Parts that move on their own carry a Joint attribute and the model carries the joint's pivot.
type Ctx = { load: (ModuleScript) -> any }
type Args = { Step: string }
type Props = { [string]: any }

local BUILDER = "BuildLifeLibrary"

local function modules(ctx: Ctx)
	local Shared = game.ReplicatedStorage.Source.Shared
	return {
		Life = ctx.load(Shared.Config.Life),
		Kit = ctx.load(game.ServerScriptService.Source.Build.Kit),
	}
end

local function assetsFolder(name: string): Instance
	local assets = game.ReplicatedStorage:FindFirstChild("Assets")
	if not assets then
		assets = Instance.new("Folder")
		assets.Name = "Assets"
		assets.Parent = game.ReplicatedStorage
	end
	local found = (assets :: Instance):FindFirstChild(name)
	if not found then
		found = Instance.new("Folder")
		found.Name = name
		found.Parent = assets
	end
	return found :: Instance
end

local function vec(list: { number }): Vector3
	return Vector3.new(list[1], list[2], list[3])
end

local function quiet(part: BasePart)
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
end

local function egg(m: any, props: Props): Part
	local part = m.Kit.part(props)
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = part
	return part
end

local function template(m: any, kit: any, folder: Instance, name: string): (Model, Part)
	local model = kit:model(name, nil)
	local root = m.Kit.part({ Name = "Root", Size = Vector3.new(0.2, 0.2, 0.2), CFrame = CFrame.identity, Transparency = 1, Parent = model })
	model.PrimaryPart = root
	model.Parent = folder
	return model, root
end

local function finish(model: Model)
	for _, item in model:GetDescendants() do
		if item:IsA("BasePart") then
			quiet(item)
		end
	end
end

local function traffic(m: any, kit: any)
	local folder = assetsFolder(m.Life.Traffic.Folder)
	local source = game.ServerStorage.Library.SyntyCity.Vehicles
	local made = 0
	for _, name in m.Life.Traffic.Models do
		local original = source:FindFirstChild(name)
		assert(original and original:IsA("BasePart"), `{BUILDER}: no Synty vehicle {name}`)
		local copy = original:Clone()
		for _, item in copy:GetChildren() do
			if not item:IsA("DataModelMesh") and not item:IsA("SurfaceAppearance") then
				item:Destroy()
			end
		end
		for key in copy:GetAttributes() do
			copy:SetAttribute(key, nil)
		end
		copy.CFrame = CFrame.new(0, copy.Size.Y / 2, 0)
		copy.Anchored = true
		copy.CanCollide = true
		copy.CanQuery = false
		copy.CanTouch = false
		kit:own(copy)
		copy.Parent = folder
		made += 1
	end
	return { Made = made, Folder = folder }
end

local function gull(m: any, kit: any, folder: Instance)
	local spec = m.Life.Build.Gull
	local c = spec.Colors
	local model = template(m, kit, folder, m.Life.Gulls.Template)
	local body = vec(spec.Body)
	egg(m, { Name = "Body", Size = body, CFrame = CFrame.identity, Color = c.Body, Parent = model })
	local headAt = vec(spec.HeadAt)
	m.Kit.ball(headAt, spec.Head, { Name = "Head", Color = c.Body, Parent = model })
	local beak = vec(spec.Beak)
	m.Kit.part({ Name = "Beak", Size = beak, CFrame = CFrame.new(headAt + Vector3.new(0, -0.05, -spec.Head / 2 - beak.Z / 2 + 0.05)), Color = c.Beak, Parent = model })
	for _, side in { -1, 1 } do
		m.Kit.ball(headAt + Vector3.new(side * spec.Head * 0.42, 0.08, -spec.Head * 0.22), 0.12, { Name = "Eye", Color = c.Eye, Parent = model })
	end
	local wing, tip = vec(spec.Wing), vec(spec.WingTip)
	local shoulder = Vector3.new(body.X * 0.35, body.Y * 0.2, -0.1)
	for _, side in { -1, 1 } do
		local joint = if side < 0 then "WingL" else "WingR"
		local base = Vector3.new(side * shoulder.X, shoulder.Y, shoulder.Z)
		m.Kit.part({ Name = "Wing", Size = wing, CFrame = CFrame.new(base + Vector3.new(side * wing.X / 2, 0, 0)), Color = c.Wing, Parent = model }):SetAttribute("Joint", joint)
		m.Kit.part({ Name = "WingTip", Size = tip, CFrame = CFrame.new(base + Vector3.new(side * (wing.X + tip.X / 2 - 0.05), 0, tip.Z / 2 - wing.Z / 2)), Color = c.Tip, Parent = model }):SetAttribute("Joint", joint)
		model:SetAttribute(joint, CFrame.new(base))
	end
	local tail = vec(spec.Tail)
	m.Kit.part({ Name = "Tail", Size = tail, CFrame = CFrame.new(0, 0.05, body.Z / 2 + tail.Z / 2 - 0.25), Color = c.Body, Parent = model })
	finish(model)
	return model
end

local function pigeon(m: any, kit: any, folder: Instance)
	local spec = m.Life.Build.Pigeon
	local c = spec.Colors
	local model = template(m, kit, folder, m.Life.Pigeons.Template)
	local leg, body = vec(spec.Leg), vec(spec.Body)
	local center = Vector3.new(0, leg.Y + body.Y / 2 - 0.05, 0)
	egg(m, { Name = "Body", Size = body, CFrame = CFrame.new(center), Color = c.Body, Parent = model })
	local headAt = center + vec(spec.HeadAt)
	local neck = vec(spec.Neck)
	local neckAt = center + Vector3.new(0, body.Y * 0.32, -body.Z * 0.32)
	egg(m, { Name = "Neck", Size = neck, CFrame = CFrame.new(neckAt), Color = c.Neck, Parent = model }):SetAttribute("Joint", "Head")
	m.Kit.ball(headAt, spec.Head, { Name = "Head", Color = c.Head, Parent = model }):SetAttribute("Joint", "Head")
	local beak = vec(spec.Beak)
	m.Kit.part({ Name = "Beak", Size = beak, CFrame = CFrame.new(headAt + Vector3.new(0, -0.04, -spec.Head / 2 - beak.Z / 2 + 0.04)), Color = c.Beak, Parent = model }):SetAttribute("Joint", "Head")
	for _, side in { -1, 1 } do
		m.Kit.ball(headAt + Vector3.new(side * spec.Head * 0.4, 0.05, -spec.Head * 0.2), 0.09, { Name = "Eye", Color = c.Eye, Parent = model }):SetAttribute("Joint", "Head")
	end
	model:SetAttribute("Head", CFrame.new(neckAt))
	local wing = vec(spec.Wing)
	for _, side in { -1, 1 } do
		local joint = if side < 0 then "WingL" else "WingR"
		local base = center + Vector3.new(side * body.X * 0.38, body.Y * 0.25, 0.05)
		m.Kit.part({ Name = "Wing", Size = wing, CFrame = CFrame.new(base + Vector3.new(side * wing.X / 2, 0, 0)), Color = c.Wing, Parent = model }):SetAttribute("Joint", joint)
		for index = 1, 2 do
			m.Kit.part({ Name = "WingBar", Size = Vector3.new(wing.X * 0.5, wing.Y + 0.02, 0.07), CFrame = CFrame.new(base + Vector3.new(side * wing.X * 0.6, 0, 0.08 + index * 0.13)), Color = c.Bar, Parent = model }):SetAttribute("Joint", joint)
		end
		model:SetAttribute(joint, CFrame.new(base))
		m.Kit.part({ Name = "Leg", Size = leg, CFrame = CFrame.new(side * body.X * 0.2, leg.Y / 2, 0.05), Color = c.Leg, Parent = model })
	end
	local tail = vec(spec.Tail)
	m.Kit.part({ Name = "Tail", Size = tail, CFrame = CFrame.new(center + Vector3.new(0, 0.02, body.Z / 2 + tail.Z / 2 - 0.15)) * CFrame.Angles(math.rad(12), 0, 0), Color = c.Bar, Parent = model })
	finish(model)
	return model
end

local function hullAndDeck(m: any, model: Model, spec: any): (number, Vector3)
	local c = spec.Colors
	local hull = vec(spec.Hull)
	local hullY = hull.Y * (0.5 - spec.DraftShare)
	local hullTop = hullY + hull.Y / 2
	egg(m, { Name = "Hull", Size = hull, CFrame = CFrame.new(0, hullY, 0), Color = c.Hull, Parent = model })
	egg(m, { Name = "HullStripe", Size = Vector3.new(hull.X + 0.1, spec.Stripe, hull.Z + 0.1), CFrame = CFrame.new(0, hullY + hull.Y * 0.22, 0), Color = c.Stripe, Parent = model })
	local deck = vec(spec.Deck)
	local deckBottom = hullTop - deck.Y * 0.9
	m.Kit.part({ Name = "Deck", Size = deck, CFrame = CFrame.new(0, deckBottom + deck.Y / 2, 0.5), Color = c.Deck, Parent = model })
	return deckBottom + deck.Y, hull
end

local function motorboat(m: any, kit: any, folder: Instance)
	local spec = m.Life.Build.Motorboat
	local c = spec.Colors
	local model = template(m, kit, folder, "Motorboat")
	local deckTop = hullAndDeck(m, model, spec)
	local cabin = vec(spec.Cabin)
	local cabinAt = Vector3.new(0, deckTop + cabin.Y / 2, spec.CabinZ)
	m.Kit.part({ Name = "Cabin", Size = cabin, CFrame = CFrame.new(cabinAt), Color = c.Cabin, Parent = model })
	local screen = vec(spec.Screen)
	m.Kit.part({ Name = "CabinGlass", Size = Vector3.new(cabin.X * 0.86, screen.Y, 0.1), CFrame = CFrame.new(cabinAt + Vector3.new(0, cabin.Y * 0.12, -cabin.Z / 2 - 0.05)), Color = c.Glass, Parent = model })
	for _, side in { -1, 1 } do
		m.Kit.part({ Name = "CabinGlass", Size = Vector3.new(0.1, screen.Y, cabin.Z * 0.7), CFrame = CFrame.new(cabinAt + Vector3.new(side * (cabin.X / 2 + 0.05), cabin.Y * 0.12, 0)), Color = c.Glass, Parent = model })
	end
	local deck = vec(spec.Deck)
	for _, side in { -1, 1 } do
		local x = side * (deck.X / 2 - 0.3)
		m.Kit.rod(Vector3.new(x, deckTop + 1, -deck.Z / 2 + 1.5), Vector3.new(x, deckTop + 1, deck.Z / 2 - 1), spec.Rail, { Name = "Rail", Color = c.Rail, Parent = model })
		for _, z in { -deck.Z / 2 + 1.5, 0, deck.Z / 2 - 1 } do
			m.Kit.column(Vector3.new(x, deckTop, z), 1, spec.Rail, { Name = "RailPost", Color = c.Rail, Parent = model })
		end
	end
	finish(model)
	return model
end

local function sailboat(m: any, kit: any, folder: Instance)
	local spec = m.Life.Build.Sailboat
	local c = spec.Colors
	local model = template(m, kit, folder, "Sailboat")
	local deckTop, hull = hullAndDeck(m, model, spec)
	local cabin = vec(spec.Cabin)
	m.Kit.part({ Name = "Cabin", Size = cabin, CFrame = CFrame.new(0, deckTop + cabin.Y / 2, spec.CabinZ), Color = c.Cabin, Parent = model })
	for _, side in { -1, 1 } do
		m.Kit.part({ Name = "CabinGlass", Size = Vector3.new(0.1, cabin.Y * 0.4, cabin.Z * 0.7), CFrame = CFrame.new(side * (cabin.X / 2 + 0.05), deckTop + cabin.Y * 0.55, spec.CabinZ), Color = c.Glass, Parent = model })
	end
	local mast, boom = spec.Mast, spec.Boom
	m.Kit.rod(Vector3.new(0, deckTop, spec.MastZ), Vector3.new(0, deckTop + mast[2], spec.MastZ), mast[1], { Name = "Mast", Color = c.Mast, Parent = model })
	local boomY = deckTop + spec.BoomLift
	m.Kit.rod(Vector3.new(0, boomY, spec.MastZ), Vector3.new(0, boomY, spec.MastZ + boom[2]), boom[1], { Name = "Boom", Color = c.Mast, Parent = model })
	local height = (mast[2] - spec.BoomLift) * spec.SailShare
	local mainAt = Vector3.new(0, boomY + height / 2, spec.MastZ + boom[2] / 2)
	m.Kit.wedge({ Name = "Sail", Size = Vector3.new(spec.Sail, height, boom[2]), CFrame = CFrame.lookAt(mainAt, mainAt + Vector3.zAxis), Color = c.Sail, CastShadow = false, Parent = model })
	local jibHeight = (mast[2] - spec.BoomLift) * spec.JibShare
	local jibLength = math.abs(spec.MastZ + hull.Z / 2) - 1
	local jibAt = Vector3.new(0, deckTop + 0.6 + jibHeight / 2, spec.MastZ - jibLength / 2)
	m.Kit.wedge({ Name = "Jib", Size = Vector3.new(spec.Sail, jibHeight, jibLength), CFrame = CFrame.lookAt(jibAt, jibAt - Vector3.zAxis), Color = c.Sail, CastShadow = false, Parent = model })
	finish(model)
	return model
end

local function blimp(m: any, kit: any, folder: Instance)
	local spec = m.Life.Build.Blimp
	local c = spec.Colors
	local model = template(m, kit, folder, m.Life.Blimp.Template)
	local envelope = vec(spec.Envelope)
	egg(m, { Name = "Envelope", Size = envelope, CFrame = CFrame.identity, Color = c.Envelope, Parent = model })
	local function radiusAt(z: number): number
		return envelope.X / 2 * math.sqrt(math.max(0, 1 - (2 * z / envelope.Z) ^ 2))
	end
	for _, z in spec.BandAt do
		local diameter = radiusAt(z) * 2 + 0.25
		m.Kit.rod(Vector3.new(0, 0, z - spec.Band / 2), Vector3.new(0, 0, z + spec.Band / 2), diameter, { Name = "Band", Color = c.Band, Parent = model })
	end
	local fin = vec(spec.Fin)
	local root = radiusAt(spec.FinAt)
	for index = 0, 3 do
		local turn = CFrame.Angles(0, 0, index * math.pi / 2)
		local at = turn * CFrame.new(0, root + fin.Y / 2 - 1, spec.FinAt)
		m.Kit.wedge({ Name = "Fin", Size = fin, CFrame = at, Color = c.Fin, Parent = model })
	end
	local gondola = vec(spec.Gondola)
	m.Kit.part({ Name = "Gondola", Size = gondola, CFrame = CFrame.new(0, spec.GondolaY, 0), Color = c.Gondola, Parent = model })
	local window = vec(spec.Window)
	for _, side in { -1, 1 } do
		m.Kit.part({ Name = "Window", Size = window, CFrame = CFrame.new(side * (gondola.X / 2 + window.X / 2), spec.GondolaY + 0.3, 0), Color = c.Window, Material = Enum.Material.Neon, CastShadow = false, Parent = model })
	end
	finish(model)
	return model
end

local MAKERS: { [string]: (any, any, Instance) -> Model } = {
	gull = gull,
	pigeon = pigeon,
	motorboat = motorboat,
	sailboat = sailboat,
	blimp = blimp,
}

local function run(ctx: Ctx, args: Args?)
	assert(args, `{BUILDER}: give a step`)
	local m = modules(ctx)
	local kit = m.Kit.new(`{BUILDER}:{args.Step}`)
	if args.Step == "traffic" then
		local folder = assetsFolder(m.Life.Traffic.Folder)
		local removed = kit:clear({ folder })
		local made = traffic(m, kit)
		local report = kit:report({ folder })
		report.Step = args.Step
		report.Removed = removed
		report.Made = made.Made
		return report
	end
	local maker = MAKERS[args.Step]
	assert(maker, `{BUILDER}: unknown step {args.Step}`)
	local folder = assetsFolder(m.Life.Folder)
	local removed = kit:clear({ folder })
	local model = maker(m, kit, folder)
	local report = kit:report({ folder })
	report.Step = args.Step
	report.Removed = removed
	local _, size = model:GetBoundingBox()
	report.Size = { size.X, size.Y, size.Z }
	return report
end

local function steps(_ctx: Ctx): { Args }
	return { { Step = "traffic" }, { Step = "gull" }, { Step = "pigeon" }, { Step = "motorboat" }, { Step = "sailboat" }, { Step = "blimp" } }
end

return { run = run, steps = steps }
