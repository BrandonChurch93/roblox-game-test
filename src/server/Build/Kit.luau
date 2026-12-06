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
