--!strict
type Ctx = { load: (ModuleScript) -> any }

local CollectionService = game:GetService("CollectionService")

-- The Home screen shows each tier from the street. The full homes stay on the server, so this copies the outside of every
-- home template into ReplicatedStorage: walls, roof, windows, porch and garden, without the rooms or the yard's game pieces.
local function skipped(spec: any, name: string): boolean
	if table.find(spec.Skip, name) then
		return true
	end
	for _, prefix in spec.SkipPrefixes do
		if string.sub(name, 1, #prefix) == prefix then
			return true
		end
	end
	return false
end

local function run(ctx: Ctx)
	local spec = ctx.load(game.ReplicatedStorage.Source.Shared.Config.HomePreview)
	local source = game.ServerStorage:WaitForChild("Assets"):WaitForChild("Homes")
	local assets = game.ReplicatedStorage:FindFirstChild("Assets")
	assert(assets, "BuildHomePreviews: no ReplicatedStorage.Assets")
	local old = assets:FindFirstChild(spec.Folder)
	if old then
		old:Destroy()
	end
	local folder = Instance.new("Folder")
	folder.Name = spec.Folder
	local parts = 0
	for _, home in source:GetChildren() do
		if not home:IsA("Model") then
			continue
		end
		local copy = home:Clone()
		copy.PrimaryPart = nil
		for _, child in copy:GetChildren() do
			if skipped(spec, child.Name) then
				child:Destroy()
			end
		end
		for _, item in copy:GetDescendants() do
			if item:IsA("LuaSourceContainer") or item:IsA("Light") or item:IsA("ProximityPrompt") or item:IsA("Sound") or item:IsA("ParticleEmitter") or item:IsA("Beam") then
				item:Destroy()
			elseif item:IsA("BasePart") then
				item.Anchored = true
				item.CanCollide = false
				item.CanQuery = false
				item.CanTouch = false
				parts += 1
			end
		end
		-- Untagged: client controllers look for their tags, and a preview must never be taken for a live sign or stand.
		for _, item in copy:GetDescendants() do
			for _, tag in CollectionService:GetTags(item) do
				CollectionService:RemoveTag(item, tag)
			end
		end
		for _, tag in CollectionService:GetTags(copy) do
			CollectionService:RemoveTag(copy, tag)
		end
		copy.Parent = folder
	end
	folder.Parent = assets
	return { Homes = #folder:GetChildren(), Parts = parts }
end

return { run = run }
