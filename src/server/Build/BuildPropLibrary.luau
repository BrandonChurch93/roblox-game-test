--!strict
-- Builds the fire call props (`World.FireProps`) into `ReplicatedStorage.Assets.Props`, each standing at the origin.
type Ctx = { load: (ModuleScript) -> any }

local BUILDER = "BuildPropLibrary"

local function folderOf(name: string): Folder
	local assets = game.ReplicatedStorage:FindFirstChild("Assets")
	if not assets then
		local made = Instance.new("Folder")
		made.Name = "Assets"
		made.Parent = game.ReplicatedStorage
		assets = made
	end
	local old = (assets :: Instance):FindFirstChild(name)
	if old then
		old:Destroy()
	end
	local folder = Instance.new("Folder")
	folder.Name = name
	folder.Parent = assets
	return folder
end

local function run(ctx: Ctx): { [string]: any }
	local Shared = game.ReplicatedStorage.Source.Shared
	local Build = game.ServerScriptService.Source.Build
	local m = {
		World = ctx.load(Shared.Config.World),
		Palette = ctx.load(Shared.Config.WorldPalette),
		Lighting = ctx.load(Shared.Config.Lighting),
		Kit = ctx.load(Build.Kit),
	}
	local Props = ctx.load(Build.Props)
	local Callouts = ctx.load(Shared.Config.Callouts)
	local folder = folderOf(m.World.FireProps.Folder)
	local parts: { [string]: number } = {}
	for _, name in Callouts.Kinds.fire.Props do
		local maker = Props[name]
		assert(type(maker) == "function", `{BUILDER}: no prop {name}`)
		local model: Model = maker(m, folder, CFrame.identity)
		model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
		local count = 0
		for _, child in model:GetDescendants() do
			if child:IsA("BasePart") then
				count += 1
			end
		end
		model:SetAttribute("Parts", count)
		parts[name] = count
	end
	return { Props = parts }
end

return { run = run }
