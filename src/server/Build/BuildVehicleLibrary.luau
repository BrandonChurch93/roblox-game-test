--!strict
type Ctx = { load: (ModuleScript) -> any }
type Args = { Step: string, Vehicle: string? }
type Props = { [string]: any }

local GeometryService = game:GetService("GeometryService")

local BUILDER = "BuildVehicleLibrary"
local CSG_OPTIONS = {
	SplitApart = false,
	CollisionFidelity = Enum.CollisionFidelity.Box,
	RenderFidelity = Enum.RenderFidelity.Precise,
}

local function modules(ctx: Ctx)
	local Shared = game.ReplicatedStorage.Source.Shared
	return {
		Looks = ctx.load(Shared.Config.VehicleLooks),
		Physics = ctx.load(Shared.Config.VehiclePhysics),
		Vehicles = ctx.load(Shared.Config.Vehicles),
		Cosmetics = ctx.load(Shared.Config.VehicleCosmetics),
		Budgets = ctx.load(Shared.Config.Budgets),
		Paint = ctx.load(Shared.VehiclePaint),
		Kit = ctx.load(game.ServerScriptService.Source.Build.Kit),
	}
end

local function paintHex(m: any, name: string): string
	for _, row in m.Cosmetics.PaintColors do
		if row.Name == name then
			return row.Color
		end
	end
	error(`{BUILDER}: no paint color {name}`, 0)
end

-- A loose part for a CSG operation; it is consumed by the operation and never parented to the car.
local function cutter(size: Vector3, cframe: CFrame, shape: Enum.PartType?): Part
	local part = Instance.new("Part")
	part.Anchored = true
	part.Size = size
	part.CFrame = cframe
	if shape then
		part.Shape = shape
	end
	return part
end

local function union(main: BasePart, others: { BasePart }): BasePart
	local results = GeometryService:UnionAsync(main, others, CSG_OPTIONS)
	local made = results[1] :: BasePart
	assert(made, `{BUILDER}: union returned nothing`)
	return made
end

local function subtract(main: BasePart, others: { BasePart }): BasePart
	local results = GeometryService:SubtractAsync(main, others, CSG_OPTIONS)
	local made = results[1] :: BasePart
	assert(made, `{BUILDER}: subtract returned nothing`)
	return made
end

local function build(m: any, kit: any, id: string, folder: Instance): { [string]: any }
	local Kit = m.Kit
	local looks = m.Looks
	local common = looks.Common
	local colors = looks.Colors
	local names = looks.Parts
	local groupsOf = looks.Groups
	local car = m.Vehicles.ById[id]
	local look = looks.Cars[id]
	assert(car and look, `{BUILDER}: no vehicle {id}`)
	local body = looks.Bodies[car.Body]
	assert(body, `{BUILDER}: no body {car.Body}`)
	for _, unsupported in { "OpenTop", "RollHoop", "Frame", "DoorLines", "RoofRails", "RoofRack", "Scoop", "WideRear", "LowScreen", "Skirts", "Splitter", "RollCage", "ExposedEngine", "BigRear", "Wing" } do
		assert(not body[unsupported], `{BUILDER}: {car.Body} needs {unsupported}, which this builder does not draw yet`)
	end

	local L, W, H, D = body.Size[1], body.Size[2], body.Size[3], body.Size[4]
	local R = D / 2
	local c = R * common.ClearanceShare
	local yb = math.max(H * body.Belt, D * common.BeltOverWheelShare)
	local low = yb - c
	local paint = paintHex(m, look.Paint)
	local count = 0

	local model: Model = kit:model(id, nil)
	local groups: { [string]: Model } = {}
	for key, name in groupsOf do
		groups[key] = Kit.group(name, model)
	end

	local function finish(part: BasePart, group: string?, parent: Instance?)
		part.Anchored = true
		part.CanTouch = false
		part.Massless = true
		if part.Name ~= names.Chassis then
			part.CanCollide = false
			part.CanQuery = false
		end
		part.Parent = parent or (group and groups[group]) or model
		count += 1
	end
	local function add(props: Props, group: string?): Part
		local parent = props.Parent
		props.Parent = nil
		local part = Kit.part(props)
		finish(part, group, parent)
		return part
	end

	local physics = m.Physics.Chassis
	-- The collision box starts at axle height so a curb meets the wheels' rays before it meets the box.
	local chassisHeight = R * physics.HeightShare
	local chassisY = R + chassisHeight / 2
	local chassis = add({
		Name = names.Chassis,
		Size = Vector3.new(W * physics.WidthShare, chassisHeight, L * physics.LengthShare),
		CFrame = CFrame.new(0, chassisY, 0),
		Transparency = 1,
		CastShadow = false,
		CustomPhysicalProperties = PhysicalProperties.new(physics.Density, physics.Friction, physics.Elasticity, 1, 1),
	})
	chassis.Massless = false
	chassis.CanCollide = true
	chassis.CanQuery = true
	model.PrimaryPart = chassis
	local bodyRoot = add({ Name = names.Body, Size = Vector3.one * 0.2, CFrame = CFrame.new(0, R, 0), Transparency = 1, CastShadow = false })

	local wheelbase = L * body.Wheelbase
	local wheelWidth = D * common.WheelWidthShare
	local wheelX = W / 2 - wheelWidth / 2 - common.WheelInsetStuds
	local zFront, zRear = -wheelbase / 2, wheelbase / 2

	-- Lower body: a rounded side profile with the wheel arches cut out.
	local edge = low * (if body.Bubble then common.EdgeRadiusShare * 1.4 else common.EdgeRadiusShare)
	local middle = c + low / 2
	local core = cutter(Vector3.new(W, low - 2 * edge, L), CFrame.new(0, middle, 0))
	local pieces: { BasePart } = { cutter(Vector3.new(W, low, L - 2 * edge), CFrame.new(0, middle, 0)) }
	for _, zSign in { -1, 1 } do
		for _, y in { c + edge, yb - edge } do
			table.insert(pieces, cutter(Vector3.new(W, 2 * edge, 2 * edge), CFrame.new(0, y, zSign * (L / 2 - edge)), Enum.PartType.Cylinder))
		end
	end
	local shell = union(core, pieces)
	local cuts: { BasePart } = {}
	local arch = 2 * (R + common.ArchGapStuds)
	local archInner = wheelX - wheelWidth / 2 - common.ArchGapStuds
	local archLength = W / 2 - archInner + 1
	for _, z in { zFront, zRear } do
		for _, side in { -1, 1 } do
			table.insert(cuts, cutter(Vector3.new(archLength, arch, arch), CFrame.new(side * (archInner + archLength / 2), R, z), Enum.PartType.Cylinder))
		end
	end
	local noseShare = 0.45
	if body.Wedge then
		local fromPoint = Vector3.new(0, c + low * noseShare, -L / 2)
		local toPoint = Vector3.new(0, yb, -L / 2 + L * body.Hood)
		local along = (toPoint - fromPoint).Unit
		local slab = 40
		local frame = CFrame.lookAt((fromPoint + toPoint) / 2, (fromPoint + toPoint) / 2 + along) * CFrame.new(0, slab / 2, 0)
		table.insert(cuts, cutter(Vector3.new(W + 4, slab, (toPoint - fromPoint).Magnitude + 20), frame))
	end
	shell = subtract(shell, cuts)
	shell.Name = "LowerBody"
	shell.UsePartColor = true
	shell.Color = Kit.color(paint)
	shell.CastShadow = true
	finish(shell, "Paint")

	local function hoodTop(z: number): number
		if not body.Wedge then
			return yb
		end
		local z0, z1 = -L / 2, -L / 2 + L * body.Hood
		local t = math.clamp((z - z0) / (z1 - z0), 0, 1)
		return c + low * noseShare + (yb - (c + low * noseShare)) * t
	end

	-- Cabin: glass with the windshield and rear slopes cut, a roof and pillars in body color.
	local cabinW = W - 2 * body.CabinInset
	local z0 = -L / 2 + L * body.Hood
	local cabinLen = L * body.Cabin
	local z1 = z0 + cabinLen
	local roofTop = H
	local roofBottom = H - common.RoofThicknessStuds
	local roofLen = cabinLen * body.RoofShare
	local slopes = cabinLen - roofLen
	local frontRun = slopes * body.Windshield / (body.Windshield + body.RearGlass)
	local rearRun = slopes - frontRun
	local r0, r1 = z0 + frontRun, z1 - rearRun
	local glassHeight = roofBottom - yb
	local glass = cutter(Vector3.new(cabinW, glassHeight, cabinLen), CFrame.new(0, yb + glassHeight / 2, (z0 + z1) / 2))
	local glassCuts: { BasePart } = {}
	local function slopeCut(bottom: Vector3, top: Vector3, outward: number)
		local along = (top - bottom).Unit
		local depth = 30
		local frame = CFrame.lookAt((bottom + top) / 2, (bottom + top) / 2 + along)
		local normal = frame.UpVector * outward
		table.insert(glassCuts, cutter(Vector3.new(cabinW + 4, depth, (top - bottom).Magnitude + 30), frame + normal * (depth / 2)))
	end
	if frontRun > 0.01 then
		slopeCut(Vector3.new(0, yb, z0), Vector3.new(0, roofBottom, r0), 1)
	end
	if rearRun > 0.01 then
		slopeCut(Vector3.new(0, yb, z1), Vector3.new(0, roofBottom, r1), 1)
	end
	local glassPart = if #glassCuts > 0 then subtract(glass, glassCuts) else glass
	glassPart.Name = "Cabin"
	glassPart.UsePartColor = true
	glassPart.Color = Kit.color(colors.Glass)
	glassPart.Material = Enum.Material.Glass
	glassPart.Transparency = looks.GlassTransparency
	glassPart.Reflectance = looks.GlassReflectance
	glassPart.CastShadow = false
	finish(glassPart, "Glass")

	local over = common.RoofOverhangStuds
	add({
		Name = "Roof",
		Size = Vector3.new(cabinW + 2 * over, roofTop - roofBottom, math.max(roofLen, 0.2) + 2 * over),
		CFrame = CFrame.new(0, (roofTop + roofBottom) / 2, (r0 + r1) / 2),
		Color = paint,
	}, "Paint")
	local pillar = common.PillarStuds
	for _, side in { -1, 1 } do
		local x = side * (cabinW / 2 - pillar / 2 + 0.05)
		local p = Kit.beam(Vector3.new(x, yb, z0), Vector3.new(x, roofBottom + 0.1, r0), pillar, pillar, { Name = "PillarA", Color = paint })
		finish(p, "Paint")
		local q = Kit.beam(Vector3.new(x, yb, z1), Vector3.new(x, roofBottom + 0.1, r1), pillar * 1.4, pillar, { Name = "PillarC", Color = paint })
		finish(q, "Paint")
		if roofLen > 4 then
			add({ Name = "PillarB", Size = Vector3.new(pillar, roofBottom - yb + 0.1, pillar), CFrame = CFrame.new(x, (yb + roofBottom + 0.1) / 2, (r0 + r1) / 2), Color = paint }, "Paint")
		end
		add({
			Name = "Mirror",
			Size = Vector3.new(common.MirrorStuds[1], common.MirrorStuds[2], common.MirrorStuds[3]),
			CFrame = CFrame.new(side * (cabinW / 2 + common.MirrorStuds[1] / 2 + 0.15), yb + common.MirrorStuds[2], z0 + frontRun * 0.25),
			Color = paint,
		}, "Paint")
	end

	if body.Bed then
		local bedFront = z1 + 0.3
		local bedBack = L / 2 - 0.4
		local wall = 0.4
		local wallHeight = (H - yb) * 0.3
		local bedLen = bedBack - bedFront
		for _, side in { -1, 1 } do
			add({
				Name = "BedWall",
				Size = Vector3.new(wall, wallHeight, bedLen),
				CFrame = CFrame.new(side * (W / 2 - wall / 2), yb + wallHeight / 2, (bedFront + bedBack) / 2),
				Color = paint,
			}, "Paint")
			if body.BedRails then
				local x = side * (W / 2 - wall / 2)
				local railY = yb + wallHeight + 0.25
				local rail = Kit.rod(Vector3.new(x, railY, bedFront), Vector3.new(x, railY, bedBack), 0.35, { Name = "BedRail", Color = colors.Trim })
				finish(rail, "Trim")
			end
		end
		add({ Name = "Tailgate", Size = Vector3.new(W, wallHeight, wall), CFrame = CFrame.new(0, yb + wallHeight / 2, bedBack + wall / 2), Color = paint }, "Paint")
		add({ Name = "BedFloor", Size = Vector3.new(W - 2 * wall, 0.2, bedLen), CFrame = CFrame.new(0, yb + 0.05, (bedFront + bedBack) / 2), Color = colors.Trim }, "Trim")
	end

	-- Bumpers, grille, lights, exhaust.
	local bumper = H * common.BumperHeightShare
	for _, zSign in { -1, 1 } do
		local bumperPart = Kit.rod(
			Vector3.new(-W * common.BumperWidthShare / 2, c + bumper / 2, zSign * (L / 2 - bumper * 0.15)),
			Vector3.new(W * common.BumperWidthShare / 2, c + bumper / 2, zSign * (L / 2 - bumper * 0.15)),
			bumper,
			{ Name = "Bumper", Color = colors.Trim }
		)
		finish(bumperPart, "Trim")
	end
	local front = -L / 2 - 0.05
	local grilleY = c + low * (if body.Wedge then 0.2 else 0.36)
	local lightY = c + low * (if body.Wedge then 0.38 else 0.62)
	local grille = look.Grille
	local function frontBox(name: string, size: Vector3, x: number, y: number, color: string, group: string, z: number?)
		return add({ Name = name, Size = size, CFrame = CFrame.new(x, y, z or front), Color = color }, group)
	end
	if grille == "round" then
		local g = Kit.rod(Vector3.new(0, grilleY, front - 0.1), Vector3.new(0, grilleY, front + 0.2), low * 0.4, { Name = "Grille", Color = colors.Grille })
		finish(g, "Trim")
	elseif grille == "wide" then
		frontBox("Grille", Vector3.new(W * 0.5, low * 0.3, 0.3), 0, grilleY, colors.Grille, "Trim")
	elseif grille == "slot" then
		frontBox("Grille", Vector3.new(W * 0.55, low * 0.14, 0.3), 0, grilleY, colors.Grille, "Trim")
	elseif grille == "mesh" then
		frontBox("Grille", Vector3.new(W * 0.7, low * 0.26, 0.3), 0, grilleY, colors.Grille, "Trim")
	elseif grille == "split" then
		for _, side in { -1, 1 } do
			frontBox("Grille", Vector3.new(W * 0.24, low * 0.22, 0.3), side * W * 0.16, grilleY, colors.Grille, "Trim")
		end
	else
		error(`{BUILDER}: unknown grille {grille}`, 0)
	end

	local headlights = Kit.group(names.Headlights, model)
	local taillights = Kit.group(names.Taillights, model)
	local function lamp(parent: Instance, shape: string, x: number, y: number, z: number, color: string, scale: number)
		local depth = common.LightDepthStuds
		local props: Props = { Name = "Lamp", Color = color, Material = Enum.Material.Neon, CastShadow = false, Parent = parent }
		if shape == "round" then
			local zIn = z + (if z < 0 then 0.25 else -0.25)
			local lampPart = Kit.rod(Vector3.new(x, y, z), Vector3.new(x, y, zIn), low * 0.34 * scale, props)
			finish(lampPart, nil, parent)
		elseif shape == "square" then
			add({ Name = "Lamp", Size = Vector3.new(W * 0.16 * scale, low * 0.26 * scale, depth), CFrame = CFrame.new(x, y, z), Color = color, Material = Enum.Material.Neon, CastShadow = false, Parent = parent })
		elseif shape == "slit" then
			add({ Name = "Lamp", Size = Vector3.new(W * 0.22 * scale, 0.32, depth), CFrame = CFrame.new(x, y, z), Color = color, Material = Enum.Material.Neon, CastShadow = false, Parent = parent })
		elseif shape == "twin" then
			for _, dx in { -0.45, 0.45 } do
				local zIn = z + (if z < 0 then 0.25 else -0.25)
				local lampPart = Kit.rod(Vector3.new(x + dx * W * 0.08, y, z), Vector3.new(x + dx * W * 0.08, y, zIn), low * 0.22 * scale, { Name = "Lamp", Color = color, Material = Enum.Material.Neon, CastShadow = false })
				finish(lampPart, nil, parent)
			end
		else
			error(`{BUILDER}: unknown light shape {shape}`, 0)
		end
	end
	local lightX = W / 2 - W * 0.17
	for _, side in { -1, 1 } do
		lamp(headlights, look.Lights, side * lightX, lightY, front, colors.Headlight, 1)
	end
	local back = L / 2 + 0.05
	local tailY = c + low * 0.62
	if body.LightBar then
		add({ Name = "LightBar", Size = Vector3.new(W * 0.84, 0.36, common.LightDepthStuds), CFrame = CFrame.new(0, tailY, back), Color = colors.Taillight, Material = Enum.Material.Neon, CastShadow = false, Parent = taillights })
	else
		for _, side in { -1, 1 } do
			lamp(taillights, if look.Lights == "twin" then "round" else look.Lights, side * lightX, tailY, back, colors.Taillight, 0.8)
		end
	end

	if body.Intakes then
		for _, side in { -1, 1 } do
			add({
				Name = "Intake",
				Size = Vector3.new(0.25, low * 0.42, R * 0.9),
				CFrame = CFrame.new(side * (W / 2 + 0.02), c + low * 0.55, zRear - R - common.ArchGapStuds - R * 0.55),
				Color = colors.Grille,
			}, "Trim")
		end
	end

	local exhaust = Kit.rod(
		Vector3.new(W * 0.25, c + common.ExhaustDiameterStuds, L / 2 - 0.3),
		Vector3.new(W * 0.25, c + common.ExhaustDiameterStuds, L / 2 + common.ExhaustLengthStuds - 0.3),
		common.ExhaustDiameterStuds,
		{ Name = "Pipe", Color = colors.Trim }
	)
	finish(exhaust, "Trim")
	local exhaustPoint = Instance.new("Attachment")
	exhaustPoint.Name = names.Exhaust
	exhaustPoint.Position = Vector3.new(W * 0.25, c + common.ExhaustDiameterStuds - R, L / 2 + common.ExhaustLengthStuds - 0.3)
	exhaustPoint.Parent = bodyRoot
	local glow = Instance.new("Attachment")
	glow.Name = names.Underglow
	glow.Position = Vector3.new(0, c - R, 0)
	glow.Parent = bodyRoot

	-- Stripes in the accent color.
	local stripe = look.Stripe
	local lift = common.StripeLiftStuds
	local stripeW = common.StripeWidthStuds
	local function stripeAlong(x: number, za: number, zb: number, ya: number, yb2: number, width: number)
		local s = Kit.beam(Vector3.new(x, ya + lift, za), Vector3.new(x, yb2 + lift, zb), width, 0.08, { Name = "Stripe", Color = look.Accent })
		finish(s, "Accent")
	end
	local nose = -L / 2 + (if body.Wedge then 0.4 else edge)
	if stripe == "racing" then
		for _, side in { -1, 1 } do
			local x = side * (stripeW + common.StripeGapStuds) / 2
			stripeAlong(x, nose, z0, hoodTop(nose), hoodTop(z0), stripeW)
			stripeAlong(x, r0, r1 + 0.01, roofTop, roofTop, stripeW)
			if not body.Bed then
				stripeAlong(x, z1, L / 2 - edge, yb, yb, stripeW)
			end
		end
	elseif stripe == "hood" then
		stripeAlong(0, nose, z0, hoodTop(nose), hoodTop(z0), W * 0.4)
	elseif stripe == "side" then
		for _, side in { -1, 1 } do
			local x = side * (W / 2 + lift)
			local za, zb = zFront + R + common.ArchGapStuds + 0.3, zRear - R - common.ArchGapStuds - 0.3
			add({ Name = "Stripe", Size = Vector3.new(0.08, low * 0.16, zb - za), CFrame = CFrame.new(x, c + low * 0.7, (za + zb) / 2), Color = look.Accent }, "Accent")
		end
	elseif stripe ~= "none" then
		error(`{BUILDER}: unknown stripe {stripe}`, 0)
	end

	-- Seats: hips low enough that a seated R15 head stays under the roof.
	local seatTop = math.clamp(roofBottom - common.SeatHeadroomStuds, c + common.SeatMinLiftStuds, yb)
	local seatZ = (r0 + r1) / 2 + L * common.SeatAlongShare
	local function seat(name: string, x: number)
		local s = Instance.new("Seat")
		s.Name = name
		s.Size = Vector3.new(common.SeatStuds[1], common.SeatStuds[2], common.SeatStuds[3])
		s.CFrame = CFrame.new(x, seatTop - common.SeatStuds[2] / 2, seatZ)
		s.Color = Kit.color(colors.Seat)
		s.Material = Enum.Material.SmoothPlastic
		s.TopSurface = Enum.SurfaceType.Smooth
		s.BottomSurface = Enum.SurfaceType.Smooth
		finish(s, nil, model)
		add({
			Name = name .. "Back",
			Size = Vector3.new(common.SeatBackStuds[1], common.SeatBackStuds[2], common.SeatBackStuds[3]),
			CFrame = CFrame.new(x, seatTop + common.SeatBackStuds[2] / 2, seatZ + common.SeatStuds[3] / 2),
			Color = colors.Seat,
		}, "Trim")
	end
	seat(names.DriverSeat, -W * common.SeatSideShare)
	if car.Seats >= 2 then
		seat(names.PassengerSeat, W * common.SeatSideShare)
	end

	-- Wheels hang from attachments on the chassis; the client places and spins them.
	for _, key in looks.WheelKeys do
		local x = if key == "FL" or key == "RL" then -wheelX else wheelX
		local z = if key == "FL" or key == "FR" then zFront else zRear
		local point = Instance.new("Attachment")
		point.Name = string.format(names.WheelAttachment, key)
		point.Position = Vector3.new(x, R - chassisY, z)
		point.Parent = chassis
		local spring = Instance.new("VectorForce")
		spring.Name = string.format(names.Spring, key)
		spring.Attachment0 = point
		spring.RelativeTo = Enum.ActuatorRelativeTo.World
		spring.ApplyAtCenterOfMass = false
		spring.Force = Vector3.zero
		spring.Visible = false
		spring.Parent = chassis
		local wheel = Kit.group(string.format(names.Wheel, key), model)
		local axis = CFrame.new(x, R, z)
		local tire = add({ Name = names.Tire, Shape = Enum.PartType.Cylinder, Size = Vector3.new(wheelWidth, D, D), CFrame = axis, Color = colors.Tire, Parent = wheel })
		add({ Name = names.Rim, Shape = Enum.PartType.Cylinder, Size = Vector3.new(wheelWidth + 0.06, D * common.RimShare, D * common.RimShare), CFrame = axis, Color = colors.Rim, Parent = wheel })
		add({ Name = names.Hub, Shape = Enum.PartType.Cylinder, Size = Vector3.new(wheelWidth + 0.14, D * common.HubShare, D * common.HubShare), CFrame = axis, Color = colors.Hub, Parent = wheel })
		add({ Name = "Spoke", Size = Vector3.new(wheelWidth + 0.1, D * common.RimShare * 0.92, 0.28), CFrame = axis, Color = colors.Hub, Parent = wheel })
		wheel.PrimaryPart = tire
		wheel:SetAttribute("Key", key)
	end

	-- Joints: body parts weld to the Body root, which a Weld holds to the chassis so the client can lean it.
	local bodyWeld = Instance.new("Weld")
	bodyWeld.Name = "BodyWeld"
	bodyWeld.Part0 = chassis
	bodyWeld.Part1 = bodyRoot
	bodyWeld.C0 = chassis.CFrame:ToObjectSpace(bodyRoot.CFrame)
	bodyWeld.Parent = bodyRoot
	for _, descendant in model:GetDescendants() do
		if descendant:IsA("BasePart") and descendant ~= chassis and descendant ~= bodyRoot then
			local wheel = descendant.Parent
			if wheel and wheel:IsA("Model") and wheel:GetAttribute("Key") then
				local tire = (wheel :: Model).PrimaryPart :: BasePart
				if descendant == tire then
					local weld = Instance.new("Weld")
					weld.Name = "WheelWeld"
					weld.Part0 = chassis
					weld.Part1 = tire
					weld.C0 = chassis.CFrame:ToObjectSpace(tire.CFrame)
					weld.Parent = tire
				else
					local weld = Instance.new("WeldConstraint")
					weld.Part0 = tire
					weld.Part1 = descendant
					weld.Parent = descendant
				end
			else
				local weld = Instance.new("WeldConstraint")
				weld.Part0 = bodyRoot
				weld.Part1 = descendant
				weld.Parent = descendant
			end
		end
	end

	m.Paint.apply(model, { Color = paint, Finish = looks.Finishes.gloss, Accent = look.Accent }, looks)

	local budget = m.Budgets.CarPartsMax
	assert(count <= budget, `{BUILDER}: {id} has {count} parts, the budget is {budget}`)
	model:SetAttribute("VehicleId", id)
	model:SetAttribute("Body", car.Body)
	model:SetAttribute("Parts", count)
	chassis:SetAttribute("WheelRadius", R)
	chassis:SetAttribute("Wheelbase", wheelbase)
	chassis:SetAttribute("Track", wheelX * 2)
	chassis:SetAttribute("Length", L)
	chassis:SetAttribute("Width", W)
	chassis:SetAttribute("Height", H)
	model.Parent = folder
	return { Parts = count, Wheelbase = wheelbase, WheelRadius = R }
end

local function folderOf(m: any): Instance
	local assets = game.ReplicatedStorage:FindFirstChild("Assets")
	if not assets then
		assets = Instance.new("Folder")
		assets.Name = "Assets"
		assets.Parent = game.ReplicatedStorage
	end
	local found = (assets :: Instance):FindFirstChild(m.Looks.Folder)
	if not found then
		found = Instance.new("Folder")
		found.Name = m.Looks.Folder
		found.Parent = assets
	end
	return found :: Instance
end

local function vehicle(m: any, id: string)
	local folder = folderOf(m)
	local kit = m.Kit.new(`{BUILDER}:{id}`)
	local removed = kit:clear({ folder })
	local made = build(m, kit, id, folder)
	local report = kit:report({ folder })
	report.Step = "vehicle"
	report.Vehicle = id
	report.Removed = removed
	report.Made = made
	return report
end

local function steps(ctx: Ctx): { Args }
	local list: { Args } = {}
	for _, id in ctx.load(game.ReplicatedStorage.Source.Shared.Config.VehicleLooks).Built do
		table.insert(list, { Step = "vehicle", Vehicle = id })
	end
	return list
end

local function run(ctx: Ctx, args: Args?)
	assert(args and args.Vehicle, `{BUILDER}: give a vehicle`)
	return vehicle(modules(ctx), args.Vehicle)
end

return { run = run, steps = steps }
