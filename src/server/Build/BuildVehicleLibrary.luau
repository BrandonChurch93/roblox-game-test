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
-- Every key a body row or a car's Body override may hold: a misspelt flag would otherwise draw nothing and pass.
local BODY_KEYS: { [string]: boolean } = {}
for _, key in {
	"Size", "Wheelbase", "Belt", "Hood", "Cabin", "RoofShare", "CabinInset", "Windshield", "RearGlass",
	"DoorLines", "Fenders", "Sill", "Bubble", "Teardrop", "OpenTop", "RollHoop", "Frame", "LowScreen",
	"Bed", "BedRails", "RoofRails", "RoofRack", "Scoop", "RoofScoop", "WideRear", "Wedge", "Wing", "Fin",
	"Skirts", "Splitter", "Intakes", "TailBar", "ExposedEngine", "BigRear", "BoxBody", "RoofLadder",
	"LightBar", "HoseReels", "Panel", "Fairing", "FoldedTop", "Spare", "BedRack", "Board",
} do
	BODY_KEYS[key] = true
end
local LOOK_KEYS: { [string]: boolean } = {}
for _, key in {
	"Grille", "Lights", "Tail", "TailScale", "Bezel", "RearBumperShare", "Bumper", "Stripe", "Paint", "Accent",
	"Body", "Sign", "SirenColors", "TwoTone", "RoleHubs", "Hubs",
} do
	LOOK_KEYS[key] = true
end

local function modules(ctx: Ctx)
	local Shared = game.ReplicatedStorage.Source.Shared
	return {
		Looks = ctx.load(Shared.Config.VehicleLooks),
		Physics = ctx.load(Shared.Config.VehiclePhysics),
		Vehicles = ctx.load(Shared.Config.Vehicles),
		Cosmetics = ctx.load(Shared.Config.VehicleCosmetics),
		Budgets = ctx.load(Shared.Config.Budgets),
		Roles = ctx.load(Shared.Config.Roles),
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

local function intersect(main: BasePart, others: { BasePart }): BasePart
	local results = GeometryService:IntersectAsync(main, others, CSG_OPTIONS)
	local made = results[1] :: BasePart
	assert(made, `{BUILDER}: intersect returned nothing`)
	return made
end

-- The radius of a circle through both ends of a chord of half length `half` whose middle stands `drop` above them.
local function arcRadius(half: number, drop: number): number
	return (half * half + drop * drop) / (2 * drop)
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
	local base = looks.Bodies[car.Body]
	assert(base, `{BUILDER}: no body {car.Body}`)
	for key in look do
		assert(LOOK_KEYS[key], `{BUILDER}: {id} has the look key {key}, which this builder does not read`)
	end
	-- A car's Body row overrides its body's row key by key; false turns a body feature off.
	local body: any = table.clone(base)
	for key, value in look.Body or {} do
		body[key] = value
	end
	for key in body do
		assert(BODY_KEYS[key], `{BUILDER}: {id} has the body key {key}, which this builder does not draw`)
	end
	local role = if car.Role then m.Roles.ById[car.Role] else nil
	local roleHex: string = if role then role.TagColor else colors.Trim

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
	-- Visual only: the simulation runs every wheel at the rear radius R.
	local function axleR(z: number): number
		return if body.BigRear and z == zFront then R * common.FrontWheelShare else R
	end
	local function archOf(z: number): number
		return 2 * (axleR(z) + common.ArchGapStuds)
	end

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
	local midZ = (z0 + z1) / 2
	local open = body.OpenTop == true
	local cockpitDepth = math.min(common.CockpitDepthStuds, low * common.CockpitMaxShare)
	local floorY = yb - cockpitDepth

	-- Seats: hips low enough that a seated R15 head stays under the roof; in an open car they sit on the cockpit floor.
	local seatTop = if open then floorY + common.SeatStuds[2] else math.clamp(roofBottom - common.SeatHeadroomStuds, c + common.SeatMinLiftStuds, yb)
	local rows = if car.Seats > 2 then 2 else 1
	local seatMid = if rows > 1 then midZ else (r0 + r1) / 2 + L * common.SeatAlongShare
	local seatRows: { number } = {}
	for row = 1, rows do
		table.insert(seatRows, seatMid + (row - (rows + 1) / 2) * common.SeatRowStuds)
	end
	local seatsEnd = seatRows[#seatRows] + common.SeatStuds[3] / 2 + common.SeatBackStuds[3]

	-- Lower body: a rounded side profile with the wheel arches cut out.
	local bubbleRow: any = body.Bubble
	local edge = low * (if bubbleRow then bubbleRow.EdgeShare else common.EdgeRadiusShare)
	local middle = c + low / 2
	-- Every cylinder cut runs once per spin, each turned a further share of a facet about its axis: what lies inside all of them has that many times the facets.
	local spins: { CFrame } = {}
	for i = 0, common.SmoothTurns - 1 do
		table.insert(spins, CFrame.Angles(math.rad(common.SmoothFacetDegrees * i / common.SmoothTurns), 0, 0))
	end
	local function capsule(spin: CFrame): { BasePart }
		local list: { BasePart } = {
			cutter(Vector3.new(W, low - 2 * edge, L), CFrame.new(0, middle, 0)),
			cutter(Vector3.new(W, low, L - 2 * edge), CFrame.new(0, middle, 0)),
		}
		for _, zSign in { -1, 1 } do
			for _, y in { c + edge, yb - edge } do
				table.insert(list, cutter(Vector3.new(W, 2 * edge, 2 * edge), CFrame.new(0, y, zSign * (L / 2 - edge)) * spin, Enum.PartType.Cylinder))
			end
		end
		return list
	end
	local bow: number? = nil
	-- How far out the side stands at height y.
	local function sideAt(y: number): number
		if not bow then
			return W / 2
		end
		local dy = y - middle
		return W / 2 - bow + math.sqrt(math.max(0, bow * bow - dy * dy))
	end
	local first = capsule(CFrame.identity)
	local shell = union(table.remove(first, 1) :: BasePart, first)
	-- Several cutters in one call keep what lies inside any of them.
	for i = 2, #spins do
		shell = intersect(shell, capsule(spins[i]))
	end
	local along = CFrame.Angles(0, math.pi / 2, 0)
	-- Rounded shoulders (a square top edge read as a box) and sides bowed out by SideBulgeStuds at mid height (a flat side caught one even light and read as a slab), for a body reach studs each side of the center.
	local function roundSides(part: BasePart, reach: number, curve: number): BasePart
		local s = bubbleRow.ShoulderStuds
		for _, spin in spins do
			part = intersect(part, {
				cutter(Vector3.new(2 * (reach - s), low, L + 2), CFrame.new(0, middle, 0)),
				cutter(Vector3.new(2 * reach, low - s, L + 2), CFrame.new(0, c + (low - s) / 2, 0)),
				cutter(Vector3.new(L + 2, 2 * s, 2 * s), CFrame.new(-(reach - s), yb - s, 0) * along * spin, Enum.PartType.Cylinder),
				cutter(Vector3.new(L + 2, 2 * s, 2 * s), CFrame.new(reach - s, yb - s, 0) * along * spin, Enum.PartType.Cylinder),
			})
		end
		for _, side in { -1, 1 } do
			for _, spin in spins do
				-- The box keeps the far half: a bow narrower than the body cut the other side too.
				part = intersect(part, {
					cutter(Vector3.new(L + 2, 2 * curve, 2 * curve), CFrame.new(side * (reach - curve), middle, 0) * along * spin, Enum.PartType.Cylinder),
					cutter(Vector3.new(reach + 2, H * 2, L + 2), CFrame.new(-side * (reach + 2) / 2, middle, 0)),
				})
			end
		end
		return part
	end
	if bubbleRow then
		local half = low / 2
		bow = half * half / (2 * bubbleRow.SideBulgeStuds)
		shell = roundSides(shell, W / 2, bow :: number)
	end
	local cuts: { BasePart } = {}
	local arch = archOf(zRear)
	local archInner = wheelX - wheelWidth / 2 - common.ArchGapStuds
	local archLength = W / 2 - archInner + 1
	local fenderZs: { number } = if body.Fenders then { zFront, zRear } elseif body.WideRear then { zRear } else {}
	local flare = if body.Fenders then common.FenderStuds[2] elseif body.WideRear then common.WideRearStuds else 0
	if #fenderZs > 0 then
		-- Fenders join the shell: separate rings read as pieces stuck on.
		local thick, depth = common.FenderStuds[1], common.FenderStuds[3]
		local inner, outer = arch / 2, arch / 2 + thick
		local span = depth + flare
		local rings: { BasePart } = {}
		for _, z in fenderZs do
			for _, side in { -1, 1 } do
				local cx = side * (W / 2 - depth + span / 2)
				local holes: { BasePart } = { cutter(Vector3.new(span + 1, outer, 2 * outer + 1), CFrame.new(cx, R - outer / 2, z)) }
				for _, spin in spins do
					table.insert(holes, cutter(Vector3.new(span + 1, 2 * inner, 2 * inner), CFrame.new(cx, R, z) * spin, Enum.PartType.Cylinder))
				end
				local ring = subtract(cutter(Vector3.new(span, 2 * outer, 2 * outer), CFrame.new(cx, R, z), Enum.PartType.Cylinder), holes)
				for i = 2, #spins do
					ring = intersect(ring, { cutter(Vector3.new(span + 1, 2 * outer, 2 * outer), CFrame.new(cx, R, z) * spins[i], Enum.PartType.Cylinder) })
				end
				table.insert(rings, ring)
			end
		end
		shell = union(shell, rings)
		if bubbleRow then
			-- The fenders take the body's rounding at their own reach: above the shoulder they stood up as ears from the front.
			shell = roundSides(shell, W / 2 + flare, bow :: number)
		end
	end
	local corner = if bubbleRow then bubbleRow.PlanCornerStuds else nil
	local planX = W / 2 + flare
	if corner then
		-- Rounded corners seen from above: square ends read as a slab from every three quarter view.
		local tall = H * 2
		local up = CFrame.Angles(0, 0, math.pi / 2)
		for _, spin in spins do
			local plan: { BasePart } = {
				cutter(Vector3.new(2 * (planX - corner), tall, L + 2), CFrame.new(0, middle, 0)),
				cutter(Vector3.new(2 * planX + 2, tall, L - 2 * corner), CFrame.new(0, middle, 0)),
			}
			for _, xSign in { -1, 1 } do
				for _, zSign in { -1, 1 } do
					table.insert(plan, cutter(Vector3.new(tall, 2 * corner, 2 * corner), CFrame.new(xSign * (planX - corner), middle, zSign * (L / 2 - corner)) * up * spin, Enum.PartType.Cylinder))
				end
			end
			shell = intersect(shell, plan)
		end
	end
	-- How far the body reaches along z at height y and offset x: the rounded ends pull lamps and grilles in.
	local function endAt(y: number, x: number?): number
		if not bubbleRow then
			return L / 2
		end
		local dy = math.max(0, y - (yb - edge), (c + edge) - y)
		local reach = L / 2 - edge + math.sqrt(math.max(0, edge * edge - dy * dy))
		if corner then
			local dx = math.abs(x or 0) - (planX - corner)
			if dx > 0 then
				reach = math.min(reach, L / 2 - corner + math.sqrt(math.max(0, corner * corner - dx * dx)))
			end
		end
		return reach
	end
	-- Which way the end surface faces there: a flat lamp on a curved corner sank into it as a notched disc.
	local function facingAt(y: number, x: number, zSign: number): Vector3
		if not bubbleRow then
			return Vector3.new(0, 0, zSign)
		end
		local dy = if y > yb - edge then y - (yb - edge) elseif y < c + edge then y - (c + edge) else 0
		local run = math.sqrt(math.max(0, edge * edge - dy * dy))
		local facing = Vector3.new(0, dy, zSign * run)
		if corner then
			local dx = math.abs(x) - (planX - corner)
			if dx > 0 then
				local planRun = math.sqrt(math.max(0, corner * corner - dx * dx))
				if planRun - corner < run - edge then
					facing = Vector3.new(math.sign(x) * dx, 0, zSign * planRun)
				end
			end
		end
		return if facing.Magnitude > 0 then facing.Unit else Vector3.new(0, 0, zSign)
	end
	for _, z in { zFront, zRear } do
		local a = archOf(z)
		for _, side in { -1, 1 } do
			for _, spin in spins do
				table.insert(cuts, cutter(Vector3.new(archLength, a, a), CFrame.new(side * (archInner + archLength / 2), axleR(z), z) * spin, Enum.PartType.Cylinder))
			end
		end
	end
	if open then
		table.insert(cuts, cutter(Vector3.new(cabinW, cockpitDepth + 1, cabinLen), CFrame.new(0, floorY + (cockpitDepth + 1) / 2, midZ)))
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
	-- A dark back wall in each arch: the cut face in body color made the wheels look stuck on.
	for _, z in { zFront, zRear } do
		local a = archOf(z)
		for _, side in { -1, 1 } do
			local disc = cutter(Vector3.new(common.LinerStuds, a, a), CFrame.new(side * (archInner + common.LinerStuds / 2), axleR(z), z), Enum.PartType.Cylinder)
			local liner = intersect(disc, { cutter(Vector3.new(1, low, a + 1), CFrame.new(side * archInner, middle, z)) })
			liner.Name = "ArchLiner"
			liner.UsePartColor = true
			liner.Color = Kit.color(colors.Liner)
			liner.CastShadow = false
			finish(liner, "Trim")
		end
	end
	if body.Sill then
		local proud, tall = common.SillStuds[1], common.SillStuds[2]
		local za, zb = zFront + R + common.ArchGapStuds, zRear - R - common.ArchGapStuds
		for _, side in { -1, 1 } do
			add({ Name = "Sill", Size = Vector3.new(proud, tall, zb - za), CFrame = CFrame.new(side * (W / 2 + proud / 2 - 0.03), c + tall / 2, (za + zb) / 2), Color = colors.Trim }, "Trim")
		end
	end

	local function hoodTop(z: number): number
		if not body.Wedge then
			return yb
		end
		local z0, z1 = -L / 2, -L / 2 + L * body.Hood
		local t = math.clamp((z - z0) / (z1 - z0), 0, 1)
		return c + low * noseShare + (yb - (c + low * noseShare)) * t
	end

	local tubInner = archInner - common.TubStuds
	local tubLength = W / 2 - tubInner
	for _, z in { zFront, zRear } do
		local r, a = axleR(z), archOf(z)
		local tubOuter = r + common.ArchGapStuds + common.TubStuds
		if 2 * r + common.ArchGapStuds - hoodTop(z) > common.TubMinStuds then
			for _, side in { -1, 1 } do
				local center = CFrame.new(side * (tubInner + tubLength / 2), r, z)
				local disc = Vector3.new(tubLength, 2 * tubOuter, 2 * tubOuter)
				local tub = cutter(disc, center, Enum.PartType.Cylinder)
				for i = 2, #spins do
					tub = intersect(tub, { cutter(disc, center * spins[i], Enum.PartType.Cylinder) })
				end
				tub = intersect(tub, { cutter(Vector3.new(tubLength + 1, tubOuter, 2 * tubOuter + 1), CFrame.new(center.X, r + tubOuter / 2, z)) })
				local holes: { BasePart } = {}
				for _, spin in spins do
					table.insert(holes, cutter(Vector3.new(archLength, a, a), CFrame.new(side * (archInner + archLength / 2), r, z) * spin, Enum.PartType.Cylinder))
				end
				tub = subtract(tub, holes)
				tub.Name = "WheelTub"
				tub.UsePartColor = true
				tub.Color = Kit.color(paint)
				tub.CastShadow = true
				finish(tub, "Paint")
			end
		end
	end

	-- Cabin: glass with the windshield and rear slopes cut, a roof and pillars in body color.
	local bubble: any = body.Bubble
	local domeRow: any = bubble or (if body.Teardrop then common.Teardrop else nil)
	local domed = type(domeRow) == "table"
	-- A two tone roof keeps the accent whatever the finish: in the Accent group the neon finish lit the whole roof.
	local roofHex = if look.TwoTone then look.Accent else paint
	local roofGroup = if look.TwoTone then "Trim" else "Paint"
	local function dome(grow: number, box: BasePart): BasePart
		local h = roofTop - yb
		local rx = arcRadius(cabinLen / 2, h * (1 - domeRow.EndShare))
		local rz = arcRadius(cabinW / 2, domeRow.SideDropStuds)
		local alongX = cutter(Vector3.new(cabinW + 2 * grow + 2, 2 * (rx + grow), 2 * (rx + grow)), CFrame.new(0, roofTop - rx, midZ), Enum.PartType.Cylinder)
		local alongZ = cutter(Vector3.new(cabinLen + 2 * grow + 2, 2 * (rz + grow), 2 * (rz + grow)), CFrame.new(0, roofTop - rz, midZ) * CFrame.Angles(0, math.pi / 2, 0), Enum.PartType.Cylinder)
		-- One call with both cutters keeps what lies inside either of them, so the cuts run one at a time.
		local shape = box
		for _, cut in { alongX, alongZ } do
			shape = intersect(shape, { cut })
			for i = 2, #spins do
				shape = intersect(shape, { cutter(cut.Size, cut.CFrame * spins[i], Enum.PartType.Cylinder) })
			end
		end
		return shape
	end
	local glassPart: BasePart? = nil
	if domed and not open then
		local h = roofTop - yb
		glassPart = dome(0, cutter(Vector3.new(cabinW, h, cabinLen), CFrame.new(0, yb + h / 2, midZ)))
	elseif not open then
		local glassHeight = roofBottom - yb
		local glass = cutter(Vector3.new(cabinW, glassHeight, cabinLen), CFrame.new(0, yb + glassHeight / 2, midZ))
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
		glassPart = if #glassCuts > 0 then subtract(glass, glassCuts) else glass
	end
	if glassPart then
		glassPart.Name = "Cabin"
		glassPart.UsePartColor = true
		glassPart.Color = Kit.color(colors.Glass)
		-- Not the Glass material: through a solid cabin its refraction reads as static noise on screen.
		glassPart.Material = Enum.Material[looks.GlassMaterial]
		glassPart.Transparency = looks.GlassTransparency
		glassPart.Reflectance = looks.GlassReflectance
		glassPart.CastShadow = false
		finish(glassPart, "Glass")
	end
	if open then
		-- The cut face in body color read as a hole in the car.
		add({ Name = "CockpitFloor", Size = Vector3.new(cabinW, 0.2, cabinLen), CFrame = CFrame.new(0, floorY + 0.1, midZ), Color = colors.Liner }, "Trim")
	end
	if body.LowScreen then
		local bottom = Vector3.new(0, yb, z0)
		local top = Vector3.new(0, H, z0 + (H - yb) * common.ScreenRake)
		local screen = Kit.beam(bottom, top, cabinW, common.ScreenThicknessStuds, {
			Name = "Screen",
			Color = colors.Glass,
			Material = Enum.Material[looks.GlassMaterial],
			Transparency = looks.ScreenTransparency,
			Reflectance = looks.GlassReflectance,
			CastShadow = false,
		})
		finish(screen, "Glass")
		local frame = Kit.rod(top - Vector3.new(cabinW / 2, 0, 0), top + Vector3.new(cabinW / 2, 0, 0), common.ScreenFrameStuds, { Name = "ScreenFrame", Color = colors.Trim })
		finish(frame, "Trim")
	end

	local over = common.RoofOverhangStuds
	if bubble then
		local cap, depth = bubble.CapStuds, bubble.CapDepthStuds
		local roof = dome(cap, cutter(Vector3.new(cabinW + 2 * cap, depth + cap, roofLen), CFrame.new(0, roofTop + cap - (depth + cap) / 2, midZ)))
		roof.Name = "Roof"
		roof.UsePartColor = true
		roof.Color = Kit.color(roofHex)
		roof.CastShadow = true
		finish(roof, roofGroup)
		local grow = bubble.PillarGrowStuds
		local h = roofTop - yb
		for i, share in bubble.PillarShares do
			local box = cutter(Vector3.new(cabinW + 2 * grow, h + grow, common.PillarStuds), CFrame.new(0, yb + (h + grow) / 2, z0 + cabinLen * share))
			local hoop = dome(grow, box)
			hoop.Name = ({ "PillarA", "PillarB", "PillarC" })[i] or "PillarB"
			hoop.UsePartColor = true
			hoop.Color = Kit.color(roofHex)
			hoop.CastShadow = true
			finish(hoop, roofGroup)
		end
	elseif not domed and not open then
		add({
			Name = "Roof",
			Size = Vector3.new(cabinW + 2 * over, roofTop - roofBottom, math.max(roofLen, 0.2) + 2 * over),
			CFrame = CFrame.new(0, (roofTop + roofBottom) / 2, (r0 + r1) / 2),
			Color = roofHex,
		}, roofGroup)
	end
	if body.Panel and not open and not domed then
		local pz = z1 - cabinLen * body.Panel
		local proud = common.PanelProudStuds
		local h = roofBottom - yb
		local len = z1 - pz
		add({ Name = "Panel", Size = Vector3.new(cabinW + 2 * proud, h, len), CFrame = CFrame.new(0, yb + h / 2, (pz + z1) / 2), Color = paint }, "Paint")
		local win = common.PanelWindow
		local frame, seam, belt = common.PanelFrameStuds, common.PanelSeam, common.PanelBelt
		local winH, winL, winY = h * win[1], len * win[2], yb + h * win[3]
		for _, side in { -1, 1 } do
			local face = side * (cabinW / 2 + proud)
			add({
				Name = "PanelFrame",
				Size = Vector3.new(0.08, winH + 2 * frame, winL + 2 * frame),
				CFrame = CFrame.new(face + side * 0.04, winY, (pz + z1) / 2),
				Color = colors.Trim,
			}, "Trim")
			add({
				Name = "PanelWindow",
				Size = Vector3.new(0.1, winH, winL),
				CFrame = CFrame.new(face + side * 0.07, winY, (pz + z1) / 2),
				Color = colors.Glass,
				Reflectance = looks.GlassReflectance,
			}, "Trim")
			add({
				Name = "PanelSeam",
				Size = Vector3.new(0.06, h * seam.HeightShare, seam.Studs),
				CFrame = CFrame.new(face + side * 0.03, yb + h * seam.HeightShare / 2 + h * seam.LiftShare, z1 - len * seam.AlongShare),
				Color = colors.Trim,
			}, "Trim")
			add({
				Name = "PanelBelt",
				Size = Vector3.new(0.06, belt.Studs, len),
				CFrame = CFrame.new(face + side * 0.03, winY - winH / 2 - frame - belt.GapStuds - belt.Studs / 2, (pz + z1) / 2),
				Color = look.Accent,
			}, "Accent")
		end
	end
	local pillar = common.PillarStuds
	for _, side in { -1, 1 } do
		local x = side * (cabinW / 2 - pillar / 2 + 0.05)
		if not domed and not open then
			local p = Kit.beam(Vector3.new(x, yb, z0), Vector3.new(x, roofBottom + 0.1, r0), pillar, pillar, { Name = "PillarA", Color = roofHex })
			finish(p, roofGroup)
			local q = Kit.beam(Vector3.new(x, yb, z1), Vector3.new(x, roofBottom + 0.1, r1), pillar * 1.4, pillar, { Name = "PillarC", Color = roofHex })
			finish(q, roofGroup)
			if roofLen > 4 then
				add({ Name = "PillarB", Size = Vector3.new(pillar, roofBottom - yb + 0.1, pillar), CFrame = CFrame.new(x, (yb + roofBottom + 0.1) / 2, (r0 + r1) / 2), Color = roofHex }, roofGroup)
			end
		end
		if open and not body.LowScreen then
			continue
		end
		if bubble then
			-- A round head on a stalk: a block on the belt read as a stray part.
			local zm = z0 + cabinLen * bubble.PillarShares[1] - common.PillarStuds
			local head = Vector3.new(side * (cabinW / 2 + common.MirrorReachStuds), yb + common.MirrorStuds[2], zm)
			local stalk = Kit.rod(Vector3.new(side * (cabinW / 2 - 0.1), yb + 0.1, zm), head, common.MirrorStalkStuds, { Name = "Mirror", Color = paint })
			finish(stalk, "Paint")
			local cup = Kit.rod(head - Vector3.new(0, 0, common.MirrorStuds[1] / 2), head + Vector3.new(0, 0, common.MirrorStuds[1] / 2), common.MirrorStuds[2], { Name = "Mirror", Color = paint })
			finish(cup, "Paint")
		else
			add({
				Name = "Mirror",
				Size = Vector3.new(common.MirrorStuds[1], common.MirrorStuds[2], common.MirrorStuds[3]),
				CFrame = CFrame.new(side * (cabinW / 2 + common.MirrorStuds[1] / 2 + 0.15), yb + common.MirrorStuds[2], z0 + frontRun * 0.25),
				Color = paint,
			}, "Paint")
		end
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
		if body.BedRack then
			local t = common.RailStuds
			local rx = W / 2 - wall / 2
			local top = roofTop + common.RailLiftStuds
			local front, back = bedFront + t, bedBack - t
			for _, z in { front, back } do
				for _, side in { -1, 1 } do
					finish(Kit.rod(Vector3.new(side * rx, yb + wallHeight, z), Vector3.new(side * rx, top, z), t, { Name = "BedRack", Color = colors.Trim }), "Trim")
				end
				finish(Kit.rod(Vector3.new(-rx, top, z), Vector3.new(rx, top, z), t, { Name = "BedRack", Color = colors.Trim }), "Trim")
			end
			for _, side in { -1, 1 } do
				finish(Kit.rod(Vector3.new(side * rx, top, front), Vector3.new(side * rx, top, back), t, { Name = "BedRack", Color = colors.Trim }), "Trim")
			end
		end
	end
	if body.Spare then
		local s = common.Spare
		local d = D * s.Share
		local y = c + low * s.LiftShare
		local z = endAt(y) - 0.1
		finish(Kit.rod(Vector3.new(0, y, z), Vector3.new(0, y, z + s.DepthStuds), d, { Name = "Spare", Color = colors.Tire }), "Trim")
		finish(Kit.rod(Vector3.new(0, y, z + s.DepthStuds - 0.05), Vector3.new(0, y, z + s.DepthStuds + 0.08), d * s.RimShare, { Name = "SpareRim", Color = colors.Rim }), "Trim")
	end

	-- Bumpers, grille, lights, exhaust.
	local bumper = H * common.BumperHeightShare
	local bumperGroup = look.Bumper or "Trim"
	local bumperHex = if bumperGroup == "Accent" then look.Accent else colors.Trim
	-- A capsule: flat rod ends read as a log.
	for _, zSign in { -1, 1 } do
		-- A slimmer rear bumper keeps the back from mirroring the front.
		local thick = bumper * (if zSign > 0 then look.RearBumperShare or 1 else 1)
		local reach = W * common.BumperWidthShare / 2 - thick / 2
		local y = c + thick / 2
		local z = zSign * (endAt(y) - thick * 0.15)
		local bumperPart = Kit.rod(Vector3.new(-reach, y, z), Vector3.new(reach, y, z), thick, { Name = "Bumper", Color = bumperHex })
		finish(bumperPart, bumperGroup)
		for _, side in { -1, 1 } do
			add({ Name = "Bumper", Shape = Enum.PartType.Ball, Size = Vector3.one * thick, CFrame = CFrame.new(side * reach, y, z), Color = bumperHex }, bumperGroup)
		end
	end
	local front = -L / 2 - 0.05
	local grilleY = c + low * (if body.Wedge then 0.2 else 0.36)
	if not body.Wedge then
		-- On tall bodies the bumper, a share of the height, stood in front of the whole grille.
		grilleY = math.max(grilleY, c + bumper + common.GrilleOverBumperStuds)
	end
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
	elseif grille == "smile" then
		-- A shallow arc of four rods: a bar with raised tips read as a mustache.
		local reachSmile = W * 0.17
		local thick = low * 0.09
		local rise = low * 0.1
		-- Clear of the bumper, which covers the usual grille height.
		grilleY = c + low * 0.55
		local points: { Vector3 } = {}
		for i = 0, 4 do
			local t = i / 2 - 1
			table.insert(points, Vector3.new(t * reachSmile, grilleY + rise * t * t, -endAt(grilleY + rise * t * t)))
		end
		for i = 1, 4 do
			local g = Kit.rod(points[i], points[i + 1], thick, { Name = "Grille", Color = colors.Grille })
			finish(g, "Trim")
		end
	elseif grille == "split" then
		for _, side in { -1, 1 } do
			frontBox("Grille", Vector3.new(W * 0.24, low * 0.22, 0.3), side * W * 0.16, grilleY, colors.Grille, "Trim")
		end
	else
		error(`{BUILDER}: unknown grille {grille}`, 0)
	end

	local headlights = Kit.group(names.Headlights, model)
	local taillights = Kit.group(names.Taillights, model)
	local function lamp(parent: Instance, shape: string, x: number, y: number, z: number, color: string, scale: number, facing: Vector3?)
		local depth = common.LightDepthStuds
		local props: Props = { Name = "Lamp", Color = color, Material = Enum.Material.Neon, CastShadow = false, Parent = parent }
		if shape == "round" then
			local inward = -(facing or Vector3.new(0, 0, if z < 0 then -1 else 1))
			local at = Vector3.new(x, y, z)
			local lampPart = Kit.rod(at, at + inward * 0.25, low * 0.34 * scale, props)
			finish(lampPart, nil, parent)
			if look.Bezel then
				local ring = Kit.rod(at + inward * 0.05, at + inward * 0.35, low * 0.34 * scale * common.BezelShare, { Name = "Bezel", Color = look.Accent })
				finish(ring, "Accent")
			end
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
		local facing = facingAt(lightY, side * lightX, -1)
		local at = Vector3.new(side * lightX, lightY, -endAt(lightY, lightX)) + facing * 0.05
		lamp(headlights, look.Lights, at.X, at.Y, at.Z, colors.Headlight, 1, facing)
	end
	local tailY = c + low * (if bubbleRow then bubbleRow.TailShare else 0.62)
	local back = endAt(tailY, lightX) + 0.05
	if bubbleRow and bubbleRow.RearVents then
		-- Louvres on the engine lid: the rear of a bubble car, and a second cue after the lamps.
		for i = 1, bubbleRow.RearVents do
			local y = tailY + low * common.VentStepShare * i
			add({ Name = "Vent", Size = Vector3.new(W * common.VentWidthShare, common.VentStuds, common.VentStuds), CFrame = CFrame.new(0, y, endAt(y) - common.VentStuds * 0.3), Color = colors.Grille }, "Trim")
		end
	end
	if body.TailBar then
		add({ Name = "TailBar", Size = Vector3.new(W * 0.84, 0.36, common.LightDepthStuds), CFrame = CFrame.new(0, tailY, back), Color = colors.Taillight, Material = Enum.Material.Neon, CastShadow = false, Parent = taillights })
	else
		for _, side in { -1, 1 } do
			local facing = facingAt(tailY, side * lightX, 1)
			local at = Vector3.new(side * lightX, tailY, endAt(tailY, lightX)) + facing * 0.05
			lamp(taillights, look.Tail or (if look.Lights == "twin" then "round" else look.Lights), at.X, at.Y, at.Z, colors.Taillight, look.TailScale or 0.8, facing)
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

	-- From the rounded tail, not the box end: past a capsule end the pipe hung in the air.
	local pipeY = c + common.ExhaustDiameterStuds
	local pipeZ = endAt(pipeY, W * 0.25) - 0.3
	-- Two pipes: one flame off to the side read as a smudge half hidden by the body.
	for _, side in { -1, 1 } do
		local pipeX = side * W * 0.25
		local exhaust = Kit.rod(
			Vector3.new(pipeX, pipeY, pipeZ),
			Vector3.new(pipeX, pipeY, pipeZ + common.ExhaustLengthStuds),
			common.ExhaustDiameterStuds,
			{ Name = "Pipe", Color = colors.Trim }
		)
		finish(exhaust, "Trim")
		local exhaustPoint = Instance.new("Attachment")
		exhaustPoint.Name = names.Exhaust
		exhaustPoint.Position = Vector3.new(pipeX, pipeY - R, pipeZ + common.ExhaustLengthStuds)
		exhaustPoint.Parent = bodyRoot
	end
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
			if not open and not domed then
				stripeAlong(x, r0, r1 + 0.01, roofTop, roofTop, stripeW)
			end
			if not body.Bed and not body.BoxBody then
				stripeAlong(x, z1, L / 2 - edge, yb, yb, stripeW)
			end
		end
	elseif stripe == "hood" then
		stripeAlong(0, nose, z0, hoodTop(nose), hoodTop(z0), W * 0.4)
	elseif stripe == "side" then
		for _, side in { -1, 1 } do
			local x = side * (sideAt(c + low * 0.7) + lift)
			local za, zb = zFront + R + common.ArchGapStuds + 0.3, zRear - R - common.ArchGapStuds - 0.3
			add({ Name = "Stripe", Size = Vector3.new(0.08, low * common.SideStripeShare, zb - za), CFrame = CFrame.new(x, c + low * 0.7, (za + zb) / 2), Color = look.Accent }, "Accent")
		end
	elseif stripe ~= "none" then
		error(`{BUILDER}: unknown stripe {stripe}`, 0)
	end

	if body.DoorLines then
		local seam, handle = common.DoorSeamStuds, common.DoorHandleStuds
		local za = zFront + R + common.ArchGapStuds + common.DoorGapStuds
		local zb = zRear - R - common.ArchGapStuds - common.DoorGapStuds
		for _, side in { -1, 1 } do
			local x = side * (W / 2 + seam[2] / 2 - 0.03)
			-- A straight crease cannot lie on a bowed side.
			local seams: { number } = if bow then {} else { za, zb }
			for _, z in seams do
				-- A crease in body color: dark seams framed the door as a panel glued on.
				-- Under a rounded shoulder the crease stops where the side starts to curve.
				local top = if bubbleRow then yb - bubbleRow.ShoulderStuds else c + low * 0.92
				local bottom = c + low * 0.12
				add({ Name = "DoorSeam", Size = Vector3.new(seam[2], top - bottom, seam[1]), CFrame = CFrame.new(x, (top + bottom) / 2, z), Color = paint }, "Paint")
			end
			add({
				Name = "DoorHandle",
				Size = Vector3.new(handle[1], handle[2], handle[3]),
				CFrame = CFrame.new(side * (W / 2 + handle[1] / 2 - 0.03), c + low * 0.5, zb - handle[3]),
				Color = colors.Trim,
			}, "Trim")
		end
	end

	local function seat(name: string, x: number, seatZ: number)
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
	local seatX = W * common.SeatSideShare
	if car.Seats == 1 then
		seat(names.DriverSeat, 0, seatRows[1])
	else
		seat(names.DriverSeat, -seatX, seatRows[1])
		seat(names.PassengerSeat, seatX, seatRows[1])
	end
	if rows > 1 then
		seat(string.format(names.RearSeat, 2), -seatX, seatRows[2])
		seat(string.format(names.RearSeat, 3), seatX, seatRows[2])
	end

	local function trimRod(name: string, a: Vector3, b: Vector3, diameter: number, color: string)
		finish(Kit.rod(a, b, diameter, { Name = name, Color = color }), "Trim")
	end
	local function ball(name: string, at: Vector3, diameter: number, color: string)
		add({ Name = name, Shape = Enum.PartType.Ball, Size = Vector3.one * diameter, CFrame = CFrame.new(at), Color = color }, "Trim")
	end

	if body.RollHoop then
		local t = common.HoopStuds
		local hx = cabinW / 2 - t / 2
		local hz = seatsEnd + common.HoopBehindStuds
		local corners = { Vector3.new(-hx, H, hz), Vector3.new(hx, H, hz) }
		for _, top in corners do
			trimRod("RollHoop", Vector3.new(top.X, floorY, hz), top, t, colors.Trim)
			ball("RollHoop", top, t, colors.Trim)
		end
		trimRod("RollHoop", corners[1], corners[2], t, colors.Trim)
		if body.Frame then
			local f = common.FrameStuds
			local zf = z0 + (H - yb) * common.ScreenRake
			local fronts = { Vector3.new(-hx, H, zf), Vector3.new(hx, H, zf) }
			for i, top in fronts do
				trimRod("Frame", Vector3.new(top.X, floorY, z0), top, f, colors.Trim)
				trimRod("Frame", top, corners[i], f, colors.Trim)
				ball("Frame", top, f, colors.Trim)
				local tail = Vector3.new(top.X * common.FrameBraceShare, yb, math.min(L / 2 - edge, hz + (H - yb)))
				trimRod("Frame", corners[i], tail, f, colors.Trim)
			end
			trimRod("Frame", fronts[1], fronts[2], f, colors.Trim)
		end
	end

	local behind = math.max(seatsEnd, z1)
	if body.Fairing then
		local d, len, lift = common.FairingStuds[1], common.FairingStuds[2], common.FairingStuds[3]
		local xs = if car.Seats == 1 then { 0 } else { -seatX, seatX }
		for _, x in xs do
			local a = Vector3.new(x, yb + lift, behind + d / 2)
			finish(Kit.rod(a, Vector3.new(x, yb + lift, math.min(behind + len, L / 2 - edge)), d, { Name = "Fairing", Color = paint }), "Paint")
			add({ Name = "Fairing", Shape = Enum.PartType.Ball, Size = Vector3.one * d, CFrame = CFrame.new(a), Color = paint }, "Paint")
		end
	end
	if body.FoldedTop then
		local d = common.FoldedTopStuds
		trimRod("FoldedTop", Vector3.new(-cabinW / 2, yb, behind + d / 2), Vector3.new(cabinW / 2, yb, behind + d / 2), d, colors.Liner)
	end

	if body.RoofRails or body.RoofRack then
		local rx = cabinW / 2 - common.RailInsetStuds
		local lift = common.RailLiftStuds
		local ry = roofTop + lift
		local za, zb = r0 + common.RailInsetStuds, r1 - common.RailInsetStuds
		for _, side in { -1, 1 } do
			trimRod("RoofRail", Vector3.new(side * rx, ry, za), Vector3.new(side * rx, ry, zb), common.RailStuds, colors.Trim)
			for _, z in { za, zb } do
				add({ Name = "RoofRail", Size = Vector3.new(common.RailStuds, lift, common.RailStuds), CFrame = CFrame.new(side * rx, roofTop + lift / 2, z), Color = colors.Trim }, "Trim")
			end
		end
		if body.RoofRack then
			local barY = ry + common.RailStuds / 2
			for i = 1, common.RackBars do
				local z = za + (zb - za) * (i - 0.5) / common.RackBars
				trimRod("RoofRack", Vector3.new(-rx, barY, z), Vector3.new(rx, barY, z), common.RailStuds, colors.Trim)
			end
			if body.Board then
				local b = common.Board
				local y = barY + common.RailStuds / 2 + b.ThickStuds / 2
				local zc = (za + zb) / 2
				local straight = b.LengthStuds - b.WidthStuds
				add({ Name = "Board", Size = Vector3.new(b.WidthStuds, b.ThickStuds, straight), CFrame = CFrame.new(0, y, zc), Color = look.Accent }, "Trim")
				for _, zSign in { -1, 1 } do
					add({ Name = "Board", Shape = Enum.PartType.Cylinder, Size = Vector3.new(b.ThickStuds, b.WidthStuds, b.WidthStuds), CFrame = CFrame.new(0, y, zc + zSign * straight / 2) * CFrame.Angles(0, 0, math.pi / 2), Color = look.Accent }, "Trim")
				end
			end
		end
	end

	local function scoop(name: string, size: { number }, z: number, baseY: number)
		local y = baseY + size[2] / 2
		add({ Name = name, Size = Vector3.new(size[1], size[2], size[3]), CFrame = CFrame.new(0, y, z), Color = paint }, "Paint")
		local share = common.ScoopMouthShare
		add({ Name = name .. "Mouth", Size = Vector3.new(size[1] * share, size[2] * share, 0.1), CFrame = CFrame.new(0, y, z - size[3] / 2 - 0.03), Color = colors.Grille }, "Trim")
	end
	if body.Scoop then
		local z = -L / 2 + L * body.Hood * common.ScoopAlongShare
		scoop("Scoop", common.ScoopStuds, z, hoodTop(z))
	end
	if body.RoofScoop then
		scoop("RoofScoop", common.RoofScoopStuds, r0 + common.RoofScoopStuds[3] / 2, roofTop)
	end

	if body.Skirts then
		local proud, tall = common.SkirtStuds[1], common.SkirtStuds[2]
		local za, zb = zFront + axleR(zFront) + common.ArchGapStuds, zRear - R - common.ArchGapStuds
		for _, side in { -1, 1 } do
			add({ Name = "Skirt", Size = Vector3.new(proud, tall, zb - za), CFrame = CFrame.new(side * (W / 2 + proud / 2 - 0.03), c + tall / 2, (za + zb) / 2), Color = paint }, "Paint")
		end
	end
	if body.Splitter then
		local s = common.SplitterStuds
		add({ Name = "Splitter", Size = Vector3.new(W * s[1], s[2], s[3]), CFrame = CFrame.new(0, c + s[2] / 2, -L / 2 - common.SplitterLeadStuds + s[3] / 2), Color = colors.Trim }, "Trim")
	end

	if body.Fin == "spine" then
		local thick, tall = common.FinStuds[1], (roofTop - yb) * common.SpineShare
		local za, zb = z1, L / 2 - edge
		add({ Name = "Fin", Shape = Enum.PartType.Wedge, Size = Vector3.new(thick, tall, zb - za), CFrame = CFrame.new(0, yb + tall / 2, (za + zb) / 2) * CFrame.Angles(0, math.pi, 0), Color = paint }, "Paint")
	elseif body.Fin then
		local thick, tall = common.FinStuds[1], common.FinStuds[2]
		local za, zb = z1, L / 2 - edge
		local xs = if body.Fin == "twin" then { -W * common.FinTwinShare, W * common.FinTwinShare } else { 0 }
		for _, x in xs do
			-- A wedge part is tallest at its +Z end, the tail.
			add({ Name = "Fin", Shape = Enum.PartType.Wedge, Size = Vector3.new(thick, tall, zb - za), CFrame = CFrame.new(x, yb + tall / 2, (za + zb) / 2), Color = paint }, "Paint")
		end
	end
	if body.Wing then
		local wing = common.Wings[body.Wing]
		assert(wing, `{BUILDER}: no wing {body.Wing}`)
		local span = W * wing.Span
		local t = common.WingThicknessStuds
		local zc = L / 2 - math.max(common.WingInsetStuds, edge) - wing.Chord / 2
		local y = yb + wing.Lift
		add({ Name = "Wing", Size = Vector3.new(span, t, wing.Chord), CFrame = CFrame.new(0, y + t / 2, zc), Color = paint }, "Paint")
		if wing.Posts then
			local post = common.WingPostStuds
			local plate = wing.Endplate
			for _, side in { -1, 1 } do
				add({ Name = "WingPost", Size = Vector3.new(post, wing.Lift, post * 2), CFrame = CFrame.new(side * span * common.WingPostShare, yb + wing.Lift / 2, zc), Color = colors.Trim }, "Trim")
				add({ Name = "WingPlate", Size = Vector3.new(plate[1], plate[2], wing.Chord), CFrame = CFrame.new(side * (span / 2 + plate[1] / 2), y + t / 2, zc), Color = paint }, "Paint")
			end
		end
	end

	if body.ExposedEngine then
		local e = common.Engine
		local hood = L * body.Hood
		local bw, bl = W * e.BlockShare[1], hood * e.BlockShare[2]
		local zc = -L / 2 + hood / 2
		local blockTop = yb + e.BlockStuds
		add({ Name = "EngineBlock", Size = Vector3.new(bw, e.BlockStuds, bl), CFrame = CFrame.new(0, yb + e.BlockStuds / 2, zc), Color = colors.Trim }, "Trim")
		for _, side in { -1, 1 } do
			add({ Name = "EngineHead", Size = Vector3.new(e.HeadStuds, e.HeadStuds, bl), CFrame = CFrame.new(side * bw * e.HeadShare, blockTop + e.HeadStuds / 2, zc), Color = colors.Rim }, "Trim")
			for i = 1, e.Headers do
				local z = zc - bl / 2 + bl * (i - 0.5) / e.Headers
				trimRod("Header", Vector3.new(side * bw / 2, yb + e.BlockStuds / 2, z), Vector3.new(side * (W / 2 + e.HeaderStuds), yb - e.BlockStuds / 2, z + 2 * e.HeaderStuds), e.HeaderStuds, colors.Rim)
			end
		end
		local top = blockTop + e.HeadStuds
		trimRod("AirCleaner", Vector3.new(0, top - 0.05, zc), Vector3.new(0, top + e.CleanerStuds[2], zc), e.CleanerStuds[1], colors.Rim)
	end

	local bar = common.LightBar
	local barZ = if body.BoxBody then r0 + bar.Studs[3] else (r0 + r1) / 2
	if body.LightBar then
		local width = math.min(bar.Studs[1], cabinW * bar.CabinShare)
		local depth = bar.Studs[3]
		add({ Name = "LightBarHousing", Size = Vector3.new(width, bar.Studs[2], depth), CFrame = CFrame.new(0, roofTop + bar.Studs[2] / 2, barZ), Color = roleHex }, "Trim")
		local sirenColors = look.SirenColors or bar.Colors
		local gap = bar.GapStuds
		local lens = (width - (bar.Lenses + 1) * gap) / bar.Lenses
		for i = 1, bar.Lenses do
			local phase = (i - 1) % 2 + 1
			local part = add({
				Name = names.Siren,
				Size = Vector3.new(lens, bar.LensStuds, depth - 2 * gap),
				CFrame = CFrame.new(-width / 2 + gap + lens / 2 + (i - 1) * (lens + gap), roofTop + bar.Studs[2] + bar.LensStuds / 2, barZ),
				Color = colors[sirenColors[phase]],
				Material = (Enum.Material :: any)[looks.SirenFlash.OffMaterial],
				CastShadow = false,
			}, "Lights")
			part:SetAttribute(looks.SirenPhaseAttribute, phase)
		end
	end

	if body.BoxBody then
		local box = common.Box
		local za, zb = z1 + box.GapStuds, L / 2 - box.GapStuds
		local bottom, top = yb - box.DropStuds, H + box.RiseStuds
		local bw = W + 2 * box.ProudStuds
		local mid = (za + zb) / 2
		add({ Name = "BoxBody", Size = Vector3.new(bw, top - bottom, zb - za), CFrame = CFrame.new(0, (top + bottom) / 2, mid), Color = paint }, "Paint")
		local bandY = bottom + (top - bottom) * box.BandShare
		add({ Name = "Band", Size = Vector3.new(bw + box.ProudStuds, box.BandStuds, zb - za + box.ProudStuds), CFrame = CFrame.new(0, bandY + box.BandStuds / 2, mid), Color = look.Accent }, "Accent")
		local doorBottom, doorTop = bandY + box.BandStuds + box.MarginStuds, top - box.MarginStuds
		local doorsFrom = za + box.MarginStuds
		-- Pieces welded into one part keep their own colors (UsePartColor stays false).
		local function weld(name: string, pieces: { BasePart })
			local made = union(table.remove(pieces, 1) :: BasePart, pieces)
			made.Name = name
			finish(made, "Trim")
		end
		if body.HoseReels then
			local pump = common.Pump
			local pz = za + box.MarginStuds + pump.LengthStuds / 2
			local h = doorTop - doorBottom
			for _, side in { -1, 1 } do
				local face = side * bw / 2
				local out = face + side * pump.PlateStuds
				local pieces: { BasePart } = {
					Kit.part({ Size = Vector3.new(pump.PlateStuds, h, pump.LengthStuds), CFrame = CFrame.new(face + side * pump.PlateStuds / 2, (doorTop + doorBottom) / 2, pz), Color = colors[pump.PlateColor] }),
				}
				local gy = doorBottom + h * pump.GaugeLiftShare
				for i = 1, pump.Gauges do
					local gz = pz - pump.LengthStuds / 2 + pump.LengthStuds * (i - 0.5) / pump.Gauges
					table.insert(pieces, Kit.rod(Vector3.new(out - side * 0.05, gy, gz), Vector3.new(out + side * pump.GaugeRingStuds, gy, gz), pump.GaugeStuds + pump.GaugeRingStuds, { Color = colors[pump.GaugeRing] }))
					table.insert(pieces, Kit.rod(Vector3.new(out, gy, gz), Vector3.new(out + side * (pump.GaugeRingStuds + 0.04), gy, gz), pump.GaugeStuds, { Color = colors[pump.GaugeFace] }))
				end
				local hy = doorBottom + h * pump.HoseLiftShare
				for row = 1, pump.HoseRows do
					local y = hy + (row - (pump.HoseRows + 1) / 2) * pump.HoseGapStuds
					table.insert(pieces, Kit.rod(Vector3.new(out, y, pz - pump.LengthStuds / 2), Vector3.new(out, y, pz + pump.LengthStuds / 2), pump.HoseStuds, { Color = colors[pump.HoseColor] }))
				end
				local vy = doorBottom + h * pump.ValveLiftShare
				for i = 1, pump.Valves do
					local vz = pz - pump.LengthStuds / 2 + pump.LengthStuds * (i - 0.5) / pump.Valves
					table.insert(pieces, Kit.rod(Vector3.new(out - side * 0.05, vy, vz), Vector3.new(out + side * pump.ValveDepthStuds, vy, vz), pump.ValveStuds, { Color = colors[pump.ValveColor] }))
				end
				weld("PumpPanel", pieces)
			end
			doorsFrom = pz + pump.LengthStuds / 2 + box.MarginStuds
		end
		local doorsTo = zb - box.MarginStuds
		local doorLen = (doorsTo - doorsFrom - (box.Doors - 1) * box.DoorGapStuds) / box.Doors
		local doorH = doorTop - doorBottom
		for _, side in { -1, 1 } do
			local dx = side * (bw / 2 + box.DoorProudStuds / 2)
			for i = 1, box.Doors do
				local z = doorsFrom + doorLen / 2 + (i - 1) * (doorLen + box.DoorGapStuds)
				local pieces: { BasePart } = {
					Kit.part({ Size = Vector3.new(box.DoorProudStuds, doorH, doorLen), CFrame = CFrame.new(dx, (doorTop + doorBottom) / 2, z), Color = colors[box.DoorColor] }),
				}
				for s = 1, box.Slats do
					local y = doorBottom + doorH * s / (box.Slats + 1)
					table.insert(pieces, Kit.part({ Size = Vector3.new(box.DoorProudStuds + 2 * box.SlatStuds, box.SlatStuds, doorLen), CFrame = CFrame.new(dx, y, z), Color = colors[box.SlatColor] }))
				end
				local hs = box.HandleStuds
				table.insert(pieces, Kit.part({ Size = Vector3.new(box.DoorProudStuds + 2 * hs[2], hs[1], doorLen * box.HandleShare), CFrame = CFrame.new(dx, doorBottom + hs[1], z), Color = colors[box.HandleColor] }))
				weld("RollDoor", pieces)
			end
		end
		-- Chevrons on the back, each stripe rising toward the middle.
		local ch = common.Chevrons
		local reach = ch.Studs[2] / 2 * math.sqrt(0.5)
		local y = bottom + (top - bottom) * ch.HeightShare
		local stripes: { BasePart } = {}
		for _, side in { -1, 1 } do
			for i = 1, ch.PerSide do
				local x = side * bw / 2 * (i - 0.5) / ch.PerSide
				table.insert(stripes, Kit.beam(Vector3.new(x + side * reach, y - reach, zb + 0.03), Vector3.new(x - side * reach, y + reach, zb + 0.03), 0.06, ch.Studs[1], { Color = roleHex }))
			end
		end
		weld("Chevron", stripes)
		do
			local rl = common.RearLadder
			local rz = zb + rl.ProudStuds
			local rx = bw / 2 - rl.SideInsetStuds - rl.WidthStuds / 2
			local ya, yb2 = bottom + rl.BottomStuds, top
			local pieces: { BasePart } = {}
			for _, s in { -1, 1 } do
				local x = rx + s * rl.WidthStuds / 2
				table.insert(pieces, Kit.rod(Vector3.new(x, ya, rz), Vector3.new(x, yb2, rz), rl.RailStuds, { Color = colors.Rim }))
				table.insert(pieces, Kit.rod(Vector3.new(x, yb2, zb - 0.05), Vector3.new(x, yb2, rz), rl.RailStuds, { Color = colors.Rim }))
			end
			for i = 1, rl.Rungs do
				local ry = ya + (yb2 - ya) * (i - 0.5) / rl.Rungs
				table.insert(pieces, Kit.rod(Vector3.new(rx - rl.WidthStuds / 2, ry, rz), Vector3.new(rx + rl.WidthStuds / 2, ry, rz), rl.RungStuds, { Color = colors.Rim }))
			end
			weld("RearLadder", pieces)
		end
		if body.RoofLadder then
			local lad = common.Ladder
			local lx = W * lad.WidthShare / 2
			local ly = top + lad.LiftStuds
			local la = barZ + bar.Studs[3] / 2 + lad.EndInsetStuds
			local lb = zb + lad.OverhangStuds
			local pieces: { BasePart } = {}
			for _, side in { -1, 1 } do
				table.insert(pieces, Kit.rod(Vector3.new(side * lx, ly, la), Vector3.new(side * lx, ly, lb), lad.RailStuds, { Color = colors.Rim }))
			end
			for i = 1, lad.Rungs do
				local z = la + (lb - la) * (i - 0.5) / lad.Rungs
				table.insert(pieces, Kit.rod(Vector3.new(-lx, ly, z), Vector3.new(lx, ly, z), lad.RungStuds, { Color = colors.Rim }))
			end
			weld("Ladder", pieces)
			for _, z in { la + lad.FootStuds, zb - lad.FootStuds } do
				add({ Name = "LadderFoot", Size = Vector3.new(2 * lx + lad.RailStuds, lad.LiftStuds, lad.FootStuds), CFrame = CFrame.new(0, top + lad.LiftStuds / 2, z), Color = colors.Trim }, "Trim")
			end
		end
		ball("Bell", Vector3.new(0, roofTop + common.BellStuds / 2, r0 - over + common.BellStuds / 2), common.BellStuds, colors.Rim)
	end

	local sign = look.Sign
	if sign then
		assert(role, `{BUILDER}: {id} has a sign but no role`)
		local row = common.Signs[sign]
		assert(row, `{BUILDER}: no sign {sign}`)
		local roofZ = (r0 + r1) / 2
		if sign == "taxi" or sign == "parcel" then
			local s = row.Studs
			local y = roofTop + s[2] / 2
			add({ Name = "Sign", Size = Vector3.new(s[1], s[2], s[3]), CFrame = CFrame.new(0, y, roofZ), Color = if sign == "taxi" then colors.Tape else colors.Parcel }, "Trim")
			if sign == "taxi" then
				add({ Name = "SignBand", Size = Vector3.new(s[1] + 0.06, s[2] * row.BandShare, s[3] + 0.06), CFrame = CFrame.new(0, y, roofZ), Color = colors.Grille }, "Trim")
			else
				add({ Name = "SignTape", Size = Vector3.new(row.TapeStuds, s[2] + 0.06, s[3] + 0.06), CFrame = CFrame.new(0, y, roofZ), Color = roleHex }, "Trim")
				add({ Name = "SignTape", Size = Vector3.new(s[1] + 0.06, s[2] + 0.06, row.TapeStuds), CFrame = CFrame.new(0, y, roofZ), Color = roleHex }, "Trim")
			end
		elseif sign == "paw" then
			local p, post = row.PlateStuds, row.PostStuds
			local plateY = roofTop + post[2] + p[2] / 2
			add({ Name = "SignPost", Size = Vector3.new(post[1], post[2], p[3] / 2), CFrame = CFrame.new(0, roofTop + post[2] / 2, roofZ), Color = colors.Trim }, "Trim")
			add({ Name = "Sign", Size = Vector3.new(p[1], p[2], p[3]), CFrame = CFrame.new(0, plateY, roofZ), Color = colors.Tape }, "Trim")
			local through = p[1] / 2 + row.ProudStuds
			local padY = plateY - p[2] * row.PadDropShare
			trimRod("Paw", Vector3.new(-through, padY, roofZ), Vector3.new(through, padY, roofZ), row.PadStuds, roleHex)
			for _, degrees in row.ToeDegrees do
				local turn = math.rad(degrees)
				local reach = row.PadStuds * row.ToeReach
				local y, z = padY + math.cos(turn) * reach, roofZ + math.sin(turn) * reach
				trimRod("Paw", Vector3.new(-through, y, z), Vector3.new(through, y, z), row.ToeStuds, roleHex)
			end
		elseif sign == "flag" then
			local mast, flag = row.MastStuds, row.FlagStuds
			local x, z = W / 2 - row.InsetStuds, L / 2 - row.InsetStuds
			local top = yb + mast[2]
			trimRod("FlagMast", Vector3.new(x, yb - 0.1, z), Vector3.new(x, top, z), mast[1], colors.Trim)
			add({ Name = "Flag", Size = Vector3.new(flag[1], flag[2], flag[3]), CFrame = CFrame.new(x, top - flag[2] / 2, z + flag[3] / 2), Color = roleHex }, "Trim")
		elseif sign == "roundel" then
			local d = math.min(row.DiameterStuds, low * row.LowShare)
			local y = c + low / 2
			local z = (zFront + zRear) / 2
			for _, side in { -1, 1 } do
				local face = side * sideAt(y)
				trimRod("Roundel", Vector3.new(face - side * 0.1, y, z), Vector3.new(face + side * row.ProudStuds, y, z), d, colors.Tape)
				trimRod("Roundel", Vector3.new(face, y, z), Vector3.new(face + side * 2 * row.ProudStuds, y, z), d * row.RingShare, roleHex)
			end
		else
			error(`{BUILDER}: unknown sign {sign}`, 0)
		end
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
		local d = 2 * axleR(z)
		local axis = CFrame.new(x, axleR(z), z)
		local tire = add({ Name = names.Tire, Shape = Enum.PartType.Cylinder, Size = Vector3.new(wheelWidth, d, d), CFrame = axis, Color = colors.Tire, Parent = wheel })
		add({ Name = names.Rim, Shape = Enum.PartType.Cylinder, Size = Vector3.new(wheelWidth + 0.06, d * common.RimShare, d * common.RimShare), CFrame = axis, Color = colors.Rim, Parent = wheel })
		-- A ring between rim and hub: a single bar across the rim read as a screw head.
		add({ Name = "HubRing", Shape = Enum.PartType.Cylinder, Size = Vector3.new(wheelWidth + 0.1, d * common.HubRingShare, d * common.HubRingShare), CFrame = axis, Color = if look.RoleHubs then roleHex elseif look.Hubs == "Accent" then look.Accent else colors.Hub, Parent = wheel })
		add({ Name = names.Hub, Shape = Enum.PartType.Cylinder, Size = Vector3.new(wheelWidth + 0.14, d * common.HubShare, d * common.HubShare), CFrame = axis, Color = colors.Rim, Parent = wheel })
		add({ Name = "HubCap", Shape = Enum.PartType.Cylinder, Size = Vector3.new(wheelWidth + 0.18, d * common.HubCapShare, d * common.HubCapShare), CFrame = axis, Color = colors.Trim, Parent = wheel })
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
	local Vehicles = ctx.load(game.ReplicatedStorage.Source.Shared.Config.Vehicles)
	local list: { Args } = {}
	for _, order in { Vehicles.CashOrder, Vehicles.RoleOrder, Vehicles.PremiumOrder } do
		for _, id in order do
			table.insert(list, { Step = "vehicle", Vehicle = id })
		end
	end
	return list
end

local function run(ctx: Ctx, args: Args?)
	assert(args and args.Vehicle, `{BUILDER}: give a vehicle`)
	return vehicle(modules(ctx), args.Vehicle)
end

return { run = run, steps = steps }
