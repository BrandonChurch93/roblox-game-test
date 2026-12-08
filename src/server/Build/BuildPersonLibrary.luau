--!strict
type Ctx = { load: (ModuleScript) -> any }
type Args = { Step: string, Look: string? }
type Props = { [string]: any }

local BUILDER = "BuildPersonLibrary"
local JOINT_PREFIX = "Joint_"

local function modules(ctx: Ctx)
	local Shared = game.ReplicatedStorage.Source.Shared
	return {
		Build = ctx.load(Shared.Config.PersonBuild),
		Budgets = ctx.load(Shared.Config.Budgets),
		Theme = ctx.load(Shared.Config.Theme),
		Kit = ctx.load(game.ServerScriptService.Source.Build.Kit),
	}
end

local function vec(list: { number }): Vector3
	return Vector3.new(list[1], list[2], list[3])
end

local function flip(point: Vector3, mirrored: boolean): Vector3
	return if mirrored then Vector3.new(-point.X, point.Y, point.Z) else point
end

local function turnOf(list: { number }?, mirrored: boolean): CFrame
	if not list then
		return CFrame.identity
	end
	local sign = if mirrored then -1 else 1
	return CFrame.Angles(math.rad(list[1]), math.rad(list[2]) * sign, math.rad(list[3]) * sign)
end

local function jointName(base: string, mirrorable: boolean, mirrored: boolean): string
	if not mirrorable then
		return base
	end
	return base .. (if mirrored then "R" else "L")
end

local function piecesOf(build: any, look: any): { { Piece: any, Prop: string? } }
	local list = {}
	local function add(pieces: { any }?, prop: string?)
		for _, piece in pieces or {} do
			table.insert(list, { Piece = piece, Prop = prop })
		end
	end
	add(build.Body)
	add(build.Hair[look.Hair])
	if look.Hat then
		add(build.Hats[look.Hat])
	end
	for _, extra in look.Extras do
		add(build.Extras[extra])
	end
	for name, pieces in build.Props do
		if not look.Props or table.find(look.Props, name) then
			add(pieces, name)
		end
	end
	return list
end

local function build(m: any, kit: any, id: string, folder: Instance): { [string]: any }
	local Kit = m.Kit
	local spec = m.Build
	local look = spec.Looks[id] or spec.PedestrianLooks[id]
	assert(look, `{BUILDER}: no look {id}`)
	assert(spec.Hair[look.Hair], `{BUILDER}: {id} has no hair {look.Hair}`)
	assert(not look.Hat or spec.Hats[look.Hat], `{BUILDER}: {id} has no hat {look.Hat}`)
	for _, extra in look.Extras do
		assert(spec.Extras[extra], `{BUILDER}: {id} has no extra {extra}`)
	end
	local model: Model = kit:model(id, nil)
	local root = Kit.part({
		Name = "Root",
		Size = Vector3.one,
		CFrame = CFrame.identity,
		Transparency = 1,
		Decor = true,
		CastShadow = false,
		Parent = model,
	})
	model.PrimaryPart = root

	for name, joint in spec.Joints do
		for _, mirrored in (if joint.Mirror then { false, true } else { false }) do
			local attachment = Instance.new("Attachment")
			attachment.Name = JOINT_PREFIX .. jointName(name, joint.Mirror == true, mirrored)
			attachment.Position = flip(vec(joint.Pivot), mirrored)
			local parent = joint.Parent
			if parent then
				local parentJoint = spec.Joints[parent]
				assert(parentJoint, `{BUILDER}: joint {name} has no parent {parent}`)
				attachment:SetAttribute("Parent", jointName(parent, parentJoint.Mirror == true, mirrored))
			end
			attachment.Parent = root
		end
	end

	local count = 0
	local top = 0
	local function colorOf(key: string): string
		local hex = look.Colors[key] or spec.Colors[key] or m.Theme.Color[key]
		assert(hex, `{BUILDER}: {id} has no color {key}`)
		return hex
	end
	local function make(piece: any, prop: string?, cframe: CFrame, size: Vector3, shape: string, mirrored: boolean)
		local joint = spec.Joints[piece.Joint]
		assert(joint, `{BUILDER}: {id} has no joint {piece.Joint}`)
		local props: Props = {
			Name = piece.Joint,
			Size = size,
			CFrame = cframe,
			Color = colorOf(piece.Color),
			Transparency = piece.Transparency or 0,
			Decor = true,
			Parent = model,
		}
		if shape == "ball" then
			props.Shape = Enum.PartType.Ball
		elseif shape == "cyl" then
			props.Shape = Enum.PartType.Cylinder
		end
		local part = Kit.part(props)
		if shape == "ell" then
			local mesh = Instance.new("SpecialMesh")
			mesh.MeshType = Enum.MeshType.Sphere
			mesh.Parent = part
		end
		part:SetAttribute("Joint", jointName(piece.Joint, joint.Mirror == true, mirrored))
		if prop then
			part:SetAttribute("Prop", prop)
		end
		count += 1
		if not prop then
			top = math.max(top, cframe.Position.Y + size.Y / 2)
		end
	end

	for _, entry in piecesOf(spec, look) do
		local piece = entry.Piece
		local sides = if piece.Mirror then { false, true } elseif piece.Side == "R" then { true } else { false }
		for _, mirrored in sides do
			local shape = piece.Shape
			if shape == "rod" then
				local a = flip(vec(piece.From), mirrored)
				local b = flip(vec(piece.To), mirrored)
				local axis = (b - a).Unit
				local reference = if math.abs(axis.Y) > 0.99 then Vector3.xAxis else Vector3.yAxis
				local cframe = CFrame.fromMatrix((a + b) / 2, axis, axis:Cross(reference).Unit)
				make(piece, entry.Prop, cframe, Vector3.new((b - a).Magnitude, piece.Size[1], piece.Size[1]), "cyl", mirrored)
			elseif shape == "ring" then
				local at = flip(vec(piece.At), mirrored)
				for index = 1, piece.Count do
					local angle = (index - 1) * 2 * math.pi / piece.Count
					local cframe = CFrame.new(at) * turnOf(piece.Turn, mirrored) * CFrame.Angles(0, angle, 0) * CFrame.new(0, 0, piece.Radius)
					make(piece, entry.Prop, cframe, vec(piece.Size), "ell", mirrored)
				end
			else
				local cframe = CFrame.new(flip(vec(piece.At), mirrored)) * turnOf(piece.Turn, mirrored)
				if shape == "ell" or shape == "box" or shape == "cyl" then
					make(piece, entry.Prop, cframe, vec(piece.Size), shape, mirrored)
				elseif shape == "ball" then
					make(piece, entry.Prop, cframe, Vector3.one * piece.Size[1], "ball", mirrored)
				else
					error(`{BUILDER}: unknown shape {shape}`, 0)
				end
			end
		end
	end

	local budget = m.Budgets.PersonParts
	assert(count >= budget.Min and count <= budget.Max, `{BUILDER}: {id} has {count} parts, the budget is {budget.Min} to {budget.Max}`)
	model:SetAttribute("Look", id)
	model:SetAttribute("Parts", count)
	model:SetAttribute("Height", top)
	model.Parent = folder
	return { Parts = count, Height = top }
end

local function folderOf(m: any): Instance
	local assets = game.ReplicatedStorage:FindFirstChild("Assets")
	if not assets then
		assets = Instance.new("Folder")
		assets.Name = "Assets"
		assets.Parent = game.ReplicatedStorage
	end
	local found = (assets :: Instance):FindFirstChild(m.Build.Folder)
	if not found then
		found = Instance.new("Folder")
		found.Name = m.Build.Folder
		found.Parent = assets
	end
	return found :: Instance
end

local function person(m: any, id: string)
	local folder = folderOf(m)
	local kit = m.Kit.new(`{BUILDER}:{id}`)
	local removed = kit:clear({ folder })
	local made = build(m, kit, id, folder)
	local report = kit:report({ folder })
	report.Step = "person"
	report.Look = id
	report.Removed = removed
	report.Made = made
	return report
end

local function steps(ctx: Ctx): { Args }
	local list: { Args } = {}
	local ids = {}
	local spec = ctx.load(game.ReplicatedStorage.Source.Shared.Config.PersonBuild)
	for _, looks in { spec.Looks, spec.PedestrianLooks } do
		for id in looks do
			table.insert(ids, id)
		end
	end
	table.sort(ids)
	for _, id in ids do
		table.insert(list, { Step = "person", Look = id })
	end
	return list
end

local function run(ctx: Ctx, args: Args?)
	assert(args and args.Look, `{BUILDER}: give a look`)
	return person(modules(ctx), args.Look)
end

return { run = run, steps = steps }
