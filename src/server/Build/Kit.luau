--!strict
local CollectionService = game:GetService("CollectionService")

local Kit = {}
Kit.__index = Kit

export type Kit = typeof(setmetatable({} :: { Name: string }, Kit))
export type Props = { [string]: any }

local BUILDER = "Builder"
local WORLD = "World"

local colors: { [string]: Color3 } = {}

function Kit.color(hex: string): Color3
	local found = colors[hex]
	if not found then
		found = Color3.fromHex(hex)
		colors[hex] = found
	end
	return found
end

function Kit.direction(bearingDeg: number): Vector3
	local radians = math.rad(bearingDeg)
	return Vector3.new(math.sin(radians), 0, -math.cos(radians))
end

function Kit.facing(position: Vector3, bearingDeg: number): CFrame
	return CFrame.lookAt(position, position + Kit.direction(bearingDeg))
end

local function child(parent: Instance, name: string, className: string): Instance
	local found = parent:FindFirstChild(name)
	if not found then
		found = Instance.new(className)
		found.Name = name
		found.Parent = parent
	end
	return found :: Instance
end

function Kit.world(): Instance
	return child(workspace, WORLD, "Folder")
end

function Kit.folder(zone: string, kind: string): Instance
	return child(child(Kit.world(), zone, "Folder"), kind, "Folder")
end

function Kit.new(name: string): Kit
	return setmetatable({ Name = name }, Kit)
end

function Kit.own(self: Kit, instance: Instance): Instance
	instance:SetAttribute(BUILDER, self.Name)
	return instance
end

function Kit.clear(self: Kit, roots: { Instance }?): number
	local removed = 0
	for _, root in roots or { Kit.world() } do
		for _, descendant in root:GetDescendants() do
			if descendant.Parent and descendant:GetAttribute(BUILDER) == self.Name then
				descendant:Destroy()
				removed += 1
			end
		end
	end
	return removed
end

function Kit.model(self: Kit, name: string, parent: Instance?): Model
	local model = Instance.new("Model")
	model.Name = name
	self:own(model)
	model.Parent = parent
	return model
end

-- Static scenery: streams whole and draws as a SLIM composite past the streaming radius.
function Kit.static(model: Model): Model
	model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	model.LevelOfDetail = Enum.ModelLevelOfDetail.SLIM
	return model
end

-- A plain model the caller owns through its parent.
function Kit.group(name: string, parent: Instance?): Model
	local model = Instance.new("Model")
	model.Name = name
	model.Parent = parent
	return model
end

function Kit.part(props: Props): Part
	local part = Instance.new("Part")
	part.Anchored = true
	part.CanTouch = false
	part.Material = Enum.Material.SmoothPlastic
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	local parent = props.Parent
	for key, value in props do
		if key == "Color" and type(value) == "string" then
			part.Color = Kit.color(value)
		elseif key == "Decor" then
			if value then
				part.CanCollide = false
				part.CanQuery = false
			end
		elseif key == "Tag" then
			part:AddTag(value)
		elseif key ~= "Parent" then
			(part :: any)[key] = value
		end
	end
	part.Parent = parent
	return part
end

function Kit.wedge(props: Props): WedgePart
	local wedge = Instance.new("WedgePart")
	wedge.Anchored = true
	wedge.CanTouch = false
	wedge.Material = Enum.Material.SmoothPlastic
	local parent = props.Parent
	for key, value in props do
		if key == "Color" and type(value) == "string" then
			wedge.Color = Kit.color(value)
		elseif key == "Decor" then
			if value then
				wedge.CanCollide = false
				wedge.CanQuery = false
			end
		elseif key ~= "Parent" then
			(wedge :: any)[key] = value
		end
	end
	wedge.Parent = parent
	return wedge
end

-- A box between two points: its length runs from a to b, its width lies level across, its height is up.
function Kit.beam(a: Vector3, b: Vector3, width: number, height: number, props: Props): Part
	local middle = (a + b) / 2
	local length = (b - a).Magnitude
	props.Size = Vector3.new(width, height, length)
	props.CFrame = CFrame.lookAt(middle, b)
	return Kit.part(props)
end

-- A level box given by its footprint and the height of its top face.
function Kit.slab(x0: number, z0: number, x1: number, z1: number, top: number, thickness: number, props: Props): Part
	props.Size = Vector3.new(math.abs(x1 - x0), thickness, math.abs(z1 - z0))
	props.CFrame = CFrame.new((x0 + x1) / 2, top - thickness / 2, (z0 + z1) / 2)
	return Kit.part(props)
end

-- A cylinder from a to b.
function Kit.rod(a: Vector3, b: Vector3, diameter: number, props: Props): Part
	local axis = (b - a).Unit
	local reference = if math.abs(axis.Y) > 0.99 then Vector3.xAxis else Vector3.yAxis
	props.Shape = Enum.PartType.Cylinder
	props.Size = Vector3.new((b - a).Magnitude, diameter, diameter)
	props.CFrame = CFrame.fromMatrix((a + b) / 2, axis, axis:Cross(reference).Unit)
	return Kit.part(props)
end

function Kit.column(base: Vector3, height: number, diameter: number, props: Props): Part
	return Kit.rod(base, base + Vector3.yAxis * height, diameter, props)
end

-- A level disc given by its center, radius and the height of its top face.
function Kit.disc(x: number, z: number, radius: number, top: number, thickness: number, props: Props): Part
	return Kit.column(Vector3.new(x, top - thickness, z), thickness, radius * 2, props)
end

function Kit.ball(center: Vector3, diameter: number, props: Props): Part
	props.Shape = Enum.PartType.Ball
	props.Size = Vector3.new(diameter, diameter, diameter)
	props.CFrame = CFrame.new(center)
	return Kit.part(props)
end

-- A flat triangle: its tip at apex, its base centered on foot, built from two wedges. It lies level unless along (the base's direction) is given.
function Kit.triangle(apex: Vector3, foot: Vector3, halfWidth: number, thickness: number, props: Props, along: Vector3?): { WedgePart }
	local forward = (apex - foot).Unit
	local length = (apex - foot).Magnitude
	local across = if along then along.Unit else Vector3.yAxis:Cross(forward).Unit
	local made: { WedgePart } = {}
	for _, sign in { 1, -1 } do
		local y = across * sign
		local z = -forward
		local copy = table.clone(props)
		copy.Size = Vector3.new(thickness, halfWidth, length)
		copy.CFrame = CFrame.fromMatrix(foot + y * (halfWidth / 2) + forward * (length / 2), y:Cross(z), y, z)
		table.insert(made, Kit.wedge(copy))
	end
	return made
end

-- The point of an ellipsoid at a yaw (0 toward +z, 90 toward +x) and pitch (up from level), with its outward normal, in the frame's space.
function Kit.onEllipsoid(frame: CFrame, radii: Vector3, yawDeg: number, pitchDeg: number): (Vector3, Vector3)
	local yaw, pitch = math.rad(yawDeg), math.rad(pitchDeg)
	local direction = Vector3.new(math.sin(yaw) * math.cos(pitch), math.sin(pitch), math.cos(yaw) * math.cos(pitch))
	local reach = 1 / math.sqrt((direction.X / radii.X) ^ 2 + (direction.Y / radii.Y) ^ 2 + (direction.Z / radii.Z) ^ 2)
	return Kit.ellipsoidPoint(frame, radii, direction * reach)
end

function Kit.ellipsoidPoint(frame: CFrame, radii: Vector3, point: Vector3): (Vector3, Vector3)
	local normal = Vector3.new(point.X / (radii.X * radii.X), point.Y / (radii.Y * radii.Y), point.Z / (radii.Z * radii.Z)).Unit
	return frame * point, frame:VectorToWorldSpace(normal)
end

-- A frame lying on a surface: its -Z looks out along the normal, sunk into the surface by sink.
function Kit.onSurface(point: Vector3, normal: Vector3, sink: number, up: Vector3?): CFrame
	local along = up or Vector3.yAxis
	if math.abs(normal:Dot(along.Unit)) > 0.95 then
		along = if math.abs(normal.Z) < 0.95 then Vector3.zAxis else Vector3.xAxis
	end
	local center = point - normal * sink
	return CFrame.lookAt(center, center + normal, along)
end

function Kit.report(self: Kit, roots: { Instance }?): { [string]: any }
	local byZone: { [string]: { Parts: number, Models: number } } = {}
	local tags: { [string]: number } = {}
	local parts, models = 0, 0
	for _, root in roots or { Kit.world() } do
		for _, descendant in root:GetDescendants() do
			if descendant:GetAttribute(BUILDER) ~= self.Name then
				continue
			end
			local zone = "none"
			local walker: Instance? = descendant
			while walker and walker.Parent ~= root do
				walker = walker.Parent
			end
			if walker and root.Name == WORLD then
				zone = walker.Name
			elseif root.Name ~= WORLD then
				zone = root.Name
			end
			local tally = byZone[zone]
			if not tally then
				tally = { Parts = 0, Models = 0 }
				byZone[zone] = tally
			end
			local function count(instance: Instance)
				if instance:IsA("BasePart") then
					parts += 1
					tally.Parts += 1
				elseif instance:IsA("Model") then
					models += 1
					tally.Models += 1
				end
				for _, tag in instance:GetTags() do
					tags[tag] = (tags[tag] or 0) + 1
				end
			end
			count(descendant)
			for _, inner in descendant:GetDescendants() do
				if inner:GetAttribute(BUILDER) == nil then
					count(inner)
				end
			end
		end
	end
	return { Parts = parts, Models = models, Tags = tags, ByZone = byZone }
end

function Kit.tagged(tag: string): number
	return #CollectionService:GetTagged(tag)
end

return Kit
