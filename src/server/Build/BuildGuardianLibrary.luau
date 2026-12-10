--!strict
type Ctx = { load: (ModuleScript) -> any }
type Args = { Step: string, Guardian: string? }
type Props = { [string]: any }

local BUILDER = "BuildGuardianLibrary"
local JOINT_PREFIX = "Joint_"

local function modules(ctx: Ctx)
	local Shared = game.ReplicatedStorage.Source.Shared
	return {
		Build = ctx.load(Shared.Config.GuardianBuild),
		Specs = ctx.load(Shared.GuardianSpecs),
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

-- Mirroring across x keeps the x turn and negates the y and z turns.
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

local function build(m: any, kit: any, id: string, folder: Instance): { [string]: any }
	local Kit = m.Kit
	local spec = m.Specs.resolve(m.Build, id)
	assert(spec, `{BUILDER}: no guardian {id}`)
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
				assert(parentJoint, `{BUILDER}: {id} joint {name} has no parent {parent}`)
				attachment:SetAttribute("Parent", jointName(parent, parentJoint.Mirror == true, mirrored))
			end
			attachment.Parent = root
		end
	end

	local count = 0
	local top = 0
	local function colorOf(key: string): string
		local hex = spec.Colors[key] or m.Theme.Color[key]
		assert(hex, `{BUILDER}: {id} has no color {key}`)
		return hex
	end
	local function make(piece: any, cframe: CFrame, size: Vector3, shape: string, mirrored: boolean)
		local joint = spec.Joints[piece.Joint]
		assert(joint, `{BUILDER}: {id} has no joint {piece.Joint}`)
		local props: Props = {
			Name = piece.Joint,
			Size = size,
			CFrame = cframe,
			Color = colorOf(piece.Color),
			Decor = true,
			Parent = model,
		}
		local material = piece.Material or (spec.Materials and spec.Materials[piece.Color])
		if material then
			props.Material = (Enum.Material :: any)[material]
		end
		if piece.Transparency then
			props.Transparency = piece.Transparency
		end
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
		count += 1
		top = math.max(top, cframe.Position.Y + size.Y / 2)
	end

	for _, piece in spec.Pieces do
		local sides = if piece.Mirror then { false, true } elseif piece.Side == "R" then { true } else { false }
		for _, mirrored in sides do
			local shape = piece.Shape
			if shape == "rod" then
				local a = flip(vec(piece.From), mirrored)
				local b = flip(vec(piece.To), mirrored)
				local axis = (b - a).Unit
				local reference = if math.abs(axis.Y) > 0.99 then Vector3.xAxis else Vector3.yAxis
				local cframe = CFrame.fromMatrix((a + b) / 2, axis, axis:Cross(reference).Unit)
				make(piece, cframe, Vector3.new((b - a).Magnitude, piece.Size[1], piece.Size[1]), "cyl", mirrored)
			elseif shape == "ring" then
				local at = flip(vec(piece.At), mirrored)
				for index = 1, piece.Count do
					local angle = (index - 1) * 2 * math.pi / piece.Count
					local cframe = CFrame.new(at) * turnOf(piece.Turn, mirrored) * CFrame.Angles(0, angle, 0) * CFrame.new(0, 0, piece.Radius)
					make(piece, cframe, vec(piece.Size), "ell", mirrored)
				end
			else
				local cframe = CFrame.new(flip(vec(piece.At), mirrored)) * turnOf(piece.Turn, mirrored)
				if shape == "ell" or shape == "box" then
					make(piece, cframe, vec(piece.Size), shape, mirrored)
				elseif shape == "ball" then
					make(piece, cframe, Vector3.one * piece.Size[1], "ball", mirrored)
				else
					error(`{BUILDER}: unknown shape {shape}`, 0)
				end
			end
		end
	end

	local budget = m.Budgets.GuardianParts
	assert(count >= budget.Min and count <= budget.Max, `{BUILDER}: {id} has {count} parts, the budget is {budget.Min} to {budget.Max}`)
	model:SetAttribute("Kind", id)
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

local function guardian(m: any, id: string)
	local folder = folderOf(m)
	local kit = m.Kit.new(`{BUILDER}:{id}`)
	local removed = kit:clear({ folder })
	local made = build(m, kit, id, folder)
	local report = kit:report({ folder })
	report.Step = "guardian"
	report.Guardian = id
	report.Removed = removed
	report.Made = made
	return report
end

local function steps(ctx: Ctx): { Args }
	local list: { Args } = {}
	local Shared = game.ReplicatedStorage.Source.Shared
	for _, id in ctx.load(Shared.GuardianSpecs).kinds(ctx.load(Shared.Config.GuardianBuild)) do
		table.insert(list, { Step = "guardian", Guardian = id })
	end
	return list
end

local function run(ctx: Ctx, args: Args?)
	assert(args and args.Guardian, `{BUILDER}: give a guardian`)
	return guardian(modules(ctx), args.Guardian)
end

return { run = run, steps = steps }
