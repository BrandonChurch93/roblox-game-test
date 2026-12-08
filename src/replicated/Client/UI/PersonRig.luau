--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local PersonBuild = require(Shared.Config.PersonBuild) :: any

local PersonRig = {}

export type Joint = { Name: string, Rest: CFrame, Parent: string?, Pose: CFrame, World: CFrame }
export type Rig = {
	Model: Model,
	Joints: { [string]: Joint },
	Order: { string },
	Parts: { BasePart },
	Offsets: { CFrame },
	PartJoints: { string },
	Props: { [string]: { { Part: BasePart, Alpha: number } } },
	ChairParts: { BasePart },
	ChairOffsets: { CFrame },
	Head: BasePart,
	Height: number,
}
export type Poses = { [string]: CFrame }

local JOINT_PREFIX = "Joint_"
local TAU = 2 * math.pi
local CHAIR = "chair"

function PersonRig.rx(deg: number): CFrame
	return CFrame.Angles(math.rad(deg), 0, 0)
end

function PersonRig.rz(deg: number): CFrame
	return CFrame.Angles(0, 0, math.rad(deg))
end

-- A walk or run cycle: moves the phase on by the speed, fills the poses and returns the new phase.
function PersonRig.walk(out: Poses, phase: number, dt: number, speed: number, running: boolean): number
	local motion = PersonBuild.Motion
	local gait = if running then motion.Run else motion.Walk
	local share = math.clamp(speed / gait.PerSpeed, 0.4, 1.4)
	local turned = (phase + dt * TAU * gait.StepHz * share) % TAU
	local swing = math.sin(turned)
	out.Hips = CFrame.new(0, math.abs(swing) * gait.BobStuds, 0)
	out.Torso = if running then PersonRig.rx(-motion.Run.LeanDeg) else CFrame.identity
	out.LegL = PersonRig.rx(swing * gait.LegSwingDeg)
	out.LegR = PersonRig.rx(-swing * gait.LegSwingDeg)
	out.ArmL = PersonRig.rx(-swing * gait.ArmSwingDeg)
	out.ArmR = PersonRig.rx(swing * gait.ArmSwingDeg)
	return turned
end

function PersonRig.template(lookId: string): Model?
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local library = assets and assets:FindFirstChild(PersonBuild.Folder)
	local template = library and library:FindFirstChild(lookId)
	return if template and template:IsA("Model") then template else nil
end

function PersonRig.new(lookId: string, parent: Instance?): Rig?
	local template = PersonRig.template(lookId)
	if not template then
		return nil
	end
	local model = template:Clone()
	local templateRoot = model.PrimaryPart :: BasePart
	local joints: { [string]: Joint } = {}
	for _, item in templateRoot:GetChildren() do
		if item:IsA("Attachment") and string.sub(item.Name, 1, #JOINT_PREFIX) == JOINT_PREFIX then
			local jointName = string.sub(item.Name, #JOINT_PREFIX + 1)
			local parentName = item:GetAttribute("Parent")
			joints[jointName] = {
				Name = jointName,
				Rest = CFrame.new(item.Position),
				Parent = if type(parentName) == "string" then parentName else nil,
				Pose = CFrame.identity,
				World = CFrame.identity,
			}
		end
	end
	local order: { string } = {}
	local placed: { [string]: boolean } = {}
	local function visit(jointName: string)
		if placed[jointName] then
			return
		end
		local joint = joints[jointName]
		if joint.Parent and joints[joint.Parent] then
			visit(joint.Parent)
		end
		placed[jointName] = true
		table.insert(order, jointName)
	end
	for jointName in joints do
		visit(jointName)
	end

	local parts: { BasePart } = {}
	local offsets: { CFrame } = {}
	local partJoints: { string } = {}
	local props: { [string]: { { Part: BasePart, Alpha: number } } } = {}
	local chairParts: { BasePart } = {}
	local chairOffsets: { CFrame } = {}
	local head: BasePart? = nil
	for _, item in model:GetDescendants() do
		if item:IsA("BasePart") and item ~= templateRoot then
			local jointName = item:GetAttribute("Joint")
			local joint = type(jointName) == "string" and joints[jointName]
			local prop = item:GetAttribute("Prop")
			if type(prop) == "string" then
				local list = props[prop] or {}
				table.insert(list, { Part = item, Alpha = item.Transparency })
				props[prop] = list
			end
			if prop == CHAIR then
				table.insert(chairParts, item)
				table.insert(chairOffsets, item.CFrame)
			elseif joint then
				table.insert(parts, item)
				table.insert(offsets, joint.Rest:Inverse() * item.CFrame)
				table.insert(partJoints, jointName :: string)
				if jointName == "Head" and (not head or item.Size.Magnitude > (head :: BasePart).Size.Magnitude) then
					head = item
				end
			end
		end
	end
	templateRoot:Destroy()
	model.Parent = parent
	local height = model:GetAttribute("Height")
	return {
		Model = model,
		Joints = joints,
		Order = order,
		Parts = parts,
		Offsets = offsets,
		PartJoints = partJoints,
		Props = props,
		ChairParts = chairParts,
		ChairOffsets = chairOffsets,
		Head = head or (parts[1] :: BasePart),
		Height = if type(height) == "number" then height else 0,
	}
end

function PersonRig.showProp(rig: Rig, name: string, shown: boolean)
	for _, entry in rig.Props[name] or {} do
		entry.Part.Transparency = if shown then entry.Alpha else 1
	end
end

function PersonRig.placeChair(rig: Rig, base: CFrame)
	local frames = table.create(#rig.ChairParts)
	for index in rig.ChairParts do
		frames[index] = base * rig.ChairOffsets[index]
	end
	workspace:BulkMoveTo(rig.ChairParts, frames, Enum.BulkMoveMode.FireCFrameChanged)
end

function PersonRig.apply(rig: Rig, base: CFrame, wanted: Poses, alpha: number)
	for _, name in rig.Order do
		local joint = rig.Joints[name]
		joint.Pose = joint.Pose:Lerp(wanted[name] or CFrame.identity, alpha)
		local parent = joint.Parent and rig.Joints[joint.Parent]
		if parent then
			joint.World = parent.World * parent.Rest:Inverse() * joint.Rest * joint.Pose
		else
			joint.World = base * joint.Rest * joint.Pose
		end
	end
	local frames = table.create(#rig.Parts)
	for index in rig.Parts do
		frames[index] = rig.Joints[rig.PartJoints[index]].World * rig.Offsets[index]
	end
	workspace:BulkMoveTo(rig.Parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
end

function PersonRig.setTransparency(rig: Rig, share: number)
	for _, part in rig.Parts do
		local rest = part:GetAttribute("RestAlpha")
		if type(rest) ~= "number" then
			rest = part.Transparency
			part:SetAttribute("RestAlpha", rest)
		end
		part.Transparency = (rest :: number) + (1 - (rest :: number)) * share
	end
end

return PersonRig
