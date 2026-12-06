--!strict
local ServerStorage = game:GetService("ServerStorage")

type Ctx = { load: (ModuleScript) -> any }
type Rule = { string }
type Pack = {
	Quarantine: string,
	Library: string,
	clean: (string) -> string,
	category: (string, string) -> string,
}

local BANNED_CLASSES = {
	"Tool",
	"ClickDetector",
	"ProximityPrompt",
	"RemoteEvent",
	"RemoteFunction",
	"BindableEvent",
	"ObjectValue",
	"StringValue",
}

local CITY_RULES: { Rule } = {
	{ "_SM_Veh_Car_", "Vehicles" },
	{ "_SM_Bld_", "Buildings" },
	{ "_SM_Env_Road", "Ground" },
	{ "_SM_Env_Sidewalk", "Ground" },
	{ "_SM_Env_Path", "Ground" },
	{ "_SM_Env_Grass", "Ground" },
	{ "_SM_Env_Street_Divider", "Ground" },
	{ "_SM_Env_Tree", "Nature" },
	{ "_SM_Env_Flower", "Nature" },
	{ "_SM_Env_Cloud", "Nature" },
	{ "_SM_Env_", "Structures" },
	{ "_SM_Prop_Sign_", "Signs" },
	{ "_SM_Prop_LargeSign_", "Signs" },
	{ "_SM_Prop_Billboard", "Signs" },
	{ "_SM_Prop_Poster", "Signs" },
	{ "_SM_Prop_Aircon", "Rooftop" },
	{ "_SM_Prop_Roof_", "Rooftop" },
	{ "_SM_Prop_Vents", "Rooftop" },
	{ "_SM_Prop_SatDish", "Rooftop" },
	{ "_SM_Prop_Water_Tower", "Rooftop" },
	{ "_SM_Prop_Skylight", "Rooftop" },
	{ "_SM_Prop_Pipe_", "Rooftop" },
	{ "_SM_Prop_Power", "Rooftop" },
	{ "_SM_Prop_Light_Attachment", "Rooftop" },
	{ "_SM_Prop_SecurityCamera", "Rooftop" },
	{ "_SM_Prop_ShopInterior", "Interior" },
	{ "_SM_Prop_Couch", "Interior" },
	{ "_SM_Prop_Table_", "Interior" },
	{ "_SM_Prop_Door_", "Interior" },
	{ "_SM_Prop_Window_", "Interior" },
	{ "_SM_Veh_", "Interior" },
}

local NATURE_WOOD = { "Branch", "Log", "Stump", "Twig", "Vines", "Root", "Pine_Base" }

local BOX_BUILDINGS = { "^Apartment_%d", "^Apartment_Corner", "^Apartment_Door", "^Apartment_Stack", "^Shop_%d", "^Shop_Corner", "^OfficeOld", "^OfficeSquare" }

local NO_COLLIDE = { Nature = true, Trees = true, Plants = true, Ground = true }

local function trim(text: string): string
	return (text:gsub("^%s+", ""):gsub("%s+$", ""))
end

local function cityClean(raw: string): string
	return trim((raw:gsub("^Meshes/PolygonCity_%a+_SM_%a+_", "")))
end

local function cityCategory(raw: string, _clean: string): string
	for _, rule in CITY_RULES do
		if raw:find(rule[1], 1, true) then
			return rule[2]
		end
	end
	return "Street"
end

local function natureClean(raw: string): string
	local name = raw:gsub("^Meshes/PolygonNature_", "")
	if name:sub(1, 7) == "Meshes/" then
		name = name:sub(8)
		local tail = name:match("^%a+_(Tree_.+)$") or name:match("^%a+_(Plant_.+)$")
		if tail then
			name = tail
		end
	end
	return trim(name)
end

local function natureCategory(_raw: string, clean: string): string
	if clean:sub(1, 5) == "Tree_" then
		for _, word in NATURE_WOOD do
			if clean:find(word, 1, true) then
				return "Wood"
			end
		end
		return "Trees"
	elseif clean:sub(1, 6) == "Plant_" or clean == "PurpleFlower" or clean == "Undergrowth" then
		return "Plants"
	elseif clean:sub(1, 5) == "Rock_" then
		return "Rocks"
	elseif clean:sub(1, 8) == "Terrain_" then
		return "Terrain"
	end
	return "Props"
end

local PACKS: { Pack } = {
	{ Quarantine = "SyntyCityPack", Library = "SyntyCity", clean = cityClean, category = cityCategory },
	{ Quarantine = "SyntyNaturePack", Library = "SyntyNature", clean = natureClean, category = natureCategory },
}

local function partsOf(item: Instance): { BasePart }
	local list: { BasePart } = {}
	if item:IsA("BasePart") then
		table.insert(list, item)
	end
	for _, descendant in item:GetDescendants() do
		if descendant:IsA("BasePart") then
			table.insert(list, descendant)
		end
	end
	return list
end

-- The packs store every mesh turned about Y. The item's own frame is the yaw of its largest part,
-- so a pivot in that frame lets PivotTo place the item square to the world.
local function frameOf(parts: { BasePart }): CFrame
	local main: BasePart? = nil
	local volume = 0
	for _, part in parts do
		local size = part.Size
		local own = size.X * size.Y * size.Z
		if own > volume then
			main, volume = part, own
		end
	end
	if not main then
		return CFrame.identity
	end
	return CFrame.Angles(0, math.rad(main.Orientation.Y), 0)
end

local function boundsOf(parts: { BasePart }, frame: CFrame): (Vector3, Vector3)
	local low = Vector3.new(math.huge, math.huge, math.huge)
	local high = -low
	for _, part in parts do
		local cf, half = frame:ToObjectSpace(part.CFrame), part.Size / 2
		local right, up, back = cf.XVector, cf.YVector, cf.ZVector
		local reach = Vector3.new(
			math.abs(right.X) * half.X + math.abs(up.X) * half.Y + math.abs(back.X) * half.Z,
			math.abs(right.Y) * half.X + math.abs(up.Y) * half.Y + math.abs(back.Y) * half.Z,
			math.abs(right.Z) * half.X + math.abs(up.Z) * half.Y + math.abs(back.Z) * half.Z
		)
		low = low:Min(cf.Position - reach)
		high = high:Max(cf.Position + reach)
	end
	return low, high
end

local function isBoxBuilding(clean: string): boolean
	if clean:find("Roof", 1, true) or clean:find("Stairs", 1, true) then
		return false
	end
	for _, pattern in BOX_BUILDINGS do
		if clean:find(pattern) then
			return true
		end
	end
	return false
end

local function stripTags(instance: Instance): number
	local removed = 0
	for _, tag in instance:GetTags() do
		if tag:sub(1, 10) == "Assistant:" then
			instance:RemoveTag(tag)
			removed += 1
		end
	end
	return removed
end

local function run(ctx: Ctx)
	local Budgets = ctx.load(game.ReplicatedStorage.Source.Shared.Config.Budgets)
	local limits = Budgets.Library

	local quarantine = ServerStorage:FindFirstChild("Quarantine")
	local library = ServerStorage:FindFirstChild("Library") or Instance.new("Folder")
	library.Name = "Library"
	library.Parent = ServerStorage

	local holding = Instance.new("Folder")
	holding.Name = "LibraryHolding"
	holding.Parent = ServerStorage

	local deleted = { Scripts = 0, Banned = 0, Sounds = 0, Tags = 0 }
	local counts: { [string]: { [string]: number } } = {}
	local totals = { Items = 0, Parts = 0, Renamed = 0 }

	for _, pack in PACKS do
		local items: { Instance } = {}
		local source = quarantine and quarantine:FindFirstChild(pack.Quarantine)
		local existing = library:FindFirstChild(pack.Library)
		if source then
			deleted.Tags += stripTags(source)
			items = source:GetChildren()
		elseif existing then
			for _, folder in existing:GetChildren() do
				for _, item in folder:GetChildren() do
					table.insert(items, item)
				end
			end
		else
			holding:Destroy()
			error(`BuildLibrary: insert the pack into ServerStorage.Quarantine as {pack.Quarantine} first`, 0)
		end

		for _, item in items do
			item.Parent = holding
		end
		if source then
			source:Destroy()
		end
		if existing then
			existing:Destroy()
		end

		local packFolder = Instance.new("Folder")
		packFolder.Name = pack.Library
		packFolder.Parent = library
		counts[pack.Library] = {}
		local used: { [string]: boolean } = {}

		for index, item in items do
			for _, descendant in item:GetDescendants() do
				deleted.Tags += stripTags(descendant)
				if descendant:IsA("LuaSourceContainer") then
					deleted.Scripts += 1
					descendant:Destroy()
				elseif descendant:IsA("Sound") then
					deleted.Sounds += 1
					descendant:Destroy()
				elseif table.find(BANNED_CLASSES, descendant.ClassName) then
					deleted.Banned += 1
					descendant:Destroy()
				end
			end
			deleted.Tags += stripTags(item)

			local raw = (item:GetAttribute("Source") :: string?) or item.Name
			local clean = pack.clean(raw)
			local category = pack.category(raw, clean)
			local name = clean
			local suffix = 1
			while used[`{category}/{name}`] do
				suffix += 1
				name = `{clean}_{suffix}`
			end
			if name ~= clean then
				totals.Renamed += 1
			end
			used[`{category}/{name}`] = true

			local parts = partsOf(item)
			local frame = frameOf(parts)
			local low, high = boundsOf(parts, frame)
			local extent = high - low
			local largest = math.max(extent.X, extent.Y, extent.Z)
			local flat = extent.Y <= limits.FlatMaxStuds
			local solid = not (flat or largest <= limits.DecorMaxStuds or NO_COLLIDE[category])
			local fidelity = if solid and not (category == "Buildings" and isBoxBuilding(clean))
				then Enum.CollisionFidelity.Hull
				else Enum.CollisionFidelity.Box
			local shadow = largest > limits.ShadowMinStuds and not flat

			for _, part in parts do
				local glass = part.Material == Enum.Material.Glass
				part.Anchored = true
				part.CanTouch = false
				part.CanCollide = solid and not glass
				part.CanQuery = solid and not glass
				part.CastShadow = shadow and not glass
				if part.Material == Enum.Material.Plastic then
					part.Material = Enum.Material.SmoothPlastic
				end
				if part:IsA("MeshPart") then
					part.CollisionFidelity = if glass then Enum.CollisionFidelity.Box else fidelity
				end
				if part ~= item and glass then
					part.Name = "Glass"
				end
			end

			local pivot = frame * CFrame.new((low.X + high.X) / 2, low.Y, (low.Z + high.Z) / 2)
			if item:IsA("Model") then
				item.WorldPivot = pivot
			elseif item:IsA("BasePart") then
				item.PivotOffset = item.CFrame:ToObjectSpace(pivot)
			end

			item.Name = name
			item:SetAttribute("Source", raw)
			item:SetAttribute("Extent", extent)
			item:SetAttribute("Solid", solid)

			local folder = packFolder:FindFirstChild(category) or Instance.new("Folder")
			folder.Name = category
			folder.Parent = packFolder
			item.Parent = folder

			counts[pack.Library][category] = (counts[pack.Library][category] or 0) + 1
			totals.Items += 1
			totals.Parts += #parts
			if index % Budgets.Generator.YieldEvery == 0 then
				task.wait()
			end
		end
	end

	holding:Destroy()

	return { Deleted = deleted, Packs = counts, Totals = totals }
end

return { run = run }
