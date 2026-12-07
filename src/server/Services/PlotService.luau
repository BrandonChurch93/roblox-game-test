--!strict
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local Log = require(Shared.Log)
local Types = require(Shared.Types)
local PlotFrame = require(Shared.PlotFrame)
local HomePaint = require(Shared.HomePaint)
local World = require(Shared.Config.World) :: any
local Homes = require(Shared.Config.Homes) :: any
local HomeBuild = require(Shared.Config.HomeBuild) :: any
local HomePalette = require(Shared.Config.HomePalette) :: any
local Showcase = require(Shared.Config.Showcase) :: any
local Theme = require(Shared.Config.Theme) :: any
local WorldPalette = require(Shared.Config.WorldPalette) :: any
local ActorService = require(script.Parent.ActorService)
local AdminService = require(script.Parent.AdminService)
local StateService = require(script.Parent.StateService)

local PlotService = {}

type Actor = Types.Actor
type Keep = { Stands: number, Incubators: number }

local TAG = "PlotService"
local PLOT_TAG = "Plot"

local ownerOf: { [number]: Actor } = {}
local plotOfUser: { [number]: number } = {}
local homes: { [number]: Model } = {}
local spawnHooks: { [number]: RBXScriptConnection } = {}
local connections: { RBXScriptConnection } = {}

local function runtimeFolder(name: string): Instance
	local root = workspace:FindFirstChild(World.Runtime.Root)
	if not root then
		root = Instance.new("Folder")
		root.Name = World.Runtime.Root
		root.Parent = workspace
	end
	local folder = (root :: Instance):FindFirstChild(name)
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = name
		folder.Parent = root
	end
	return folder :: Instance
end

local function anchorOf(index: number): BasePart?
	for _, anchor in CollectionService:GetTagged(PLOT_TAG) do
		if anchor:IsA("BasePart") and anchor:GetAttribute("Index") == index then
			return anchor
		end
	end
	return nil
end

local function template(tier: number): Model?
	local assets = ServerStorage:FindFirstChild("Assets")
	local library = assets and assets:FindFirstChild(HomeBuild.Folder)
	local found = library and library:FindFirstChild(string.format(HomeBuild.ModelName, tier))
	return if found and found:IsA("Model") then found else nil
end

local function tierRow(tier: number): any
	return Homes.Tiers[tier] or Homes.Tiers[1]
end

local function writeName(index: number, text: string)
	local anchor = anchorOf(index)
	local plotModel = anchor and anchor.Parent
	local gate = plotModel and plotModel:FindFirstChild("Gate")
	local plate = gate and gate:FindFirstChild("NamePlate")
	if not (plate and plate:IsA("BasePart")) then
		return
	end
	for _, face in { Enum.NormalId.Front, Enum.NormalId.Back } do
		local guiName = "Name" .. face.Name
		local gui = plate:FindFirstChild(guiName) :: SurfaceGui?
		if not gui then
			local made = Instance.new("SurfaceGui")
			made.Name = guiName
			made.Face = face
			made.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
			made.PixelsPerStud = World.Runtime.NamePlatePixelsPerStud
			made.LightInfluence = 1
			local label = Instance.new("TextLabel")
			label.Name = "Owner"
			label.BackgroundTransparency = 1
			label.AnchorPoint = Vector2.new(0.5, 0.5)
			label.Position = UDim2.fromScale(0.5, 0.5)
			label.Size = UDim2.fromScale(World.Runtime.NamePlateTextWidthShare, World.Runtime.NamePlateTextShare)
			label.TextScaled = true
			label.TextColor3 = Color3.fromHex(WorldPalette.SignText)
			label.FontFace = Font.fromName(Theme.Font.Family, (Enum.FontWeight :: any)[Theme.Font.Display])
			label.Parent = made
			made.Parent = plate
			gui = made
		end
		local label = (gui :: SurfaceGui):FindFirstChild("Owner") :: TextLabel
		label.Text = text
	end
end

-- Clones the tier's home onto the plot, paints it, keeps the slots this owner has and marks them with the plot index.
local function place(index: number, tier: number, colors: HomePaint.Colors, keep: Keep, ownerId: number, resident: string?): Model?
	local old = homes[index]
	if old then
		old:Destroy()
		homes[index] = nil
	end
	local anchor = anchorOf(index)
	local source = template(tier) or template(1)
	if not anchor or not source then
		Log.warn(TAG, "Plot %d cannot get a home: anchor %s, template %s", index, tostring(anchor ~= nil), tostring(source ~= nil))
		return nil
	end
	local home = source:Clone()
	home.Name = string.format(World.Runtime.HomeName, index)
	home.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	home:SetAttribute("Plot", index)
	home:SetAttribute("Tier", source:GetAttribute("Tier") or tier)
	home:SetAttribute("OwnerId", ownerId)
	home:SetAttribute("Resident", resident or "")
	HomePaint.apply(home, colors)
	for _, item in home:GetDescendants() do
		if not item:IsA("Model") or item.Parent == nil then
			continue
		end
		local name = item.Name
		if name == "Stand" or name == "Incubator" then
			local slot = item:GetAttribute("Slot")
			local limit = if name == "Stand" then keep.Stands else keep.Incubators
			if type(slot) == "number" and slot > limit then
				item:Destroy()
				continue
			end
			item:SetAttribute("Plot", index)
		elseif name == "Pad" or name == "Mailbox" or name == "HomeSign" then
			item:SetAttribute("Plot", index)
		end
	end
	home:PivotTo(anchor.CFrame)
	home.Parent = runtimeFolder(World.Runtime.Homes)
	homes[index] = home
	return home
end

local function residentIndex(index: number): number
	return (index - 1) % #Showcase.Residents + 1
end

local function placeResident(index: number)
	local row = Showcase.Residents[residentIndex(index)]
	local tier = if template(row.HomeTier) then row.HomeTier else 1
	local paint = HomePalette.Residents[row.Name]
	local colors = if paint then HomePaint.colors(HomePalette, paint.Wall, paint.Trim) else nil
	local spec = tierRow(tier)
	place(index, tier, colors or HomePaint.forTier(HomePalette, tier), { Stands = spec.ShowcaseSlots, Incubators = spec.Incubators }, 0, row.Name)
	writeName(index, row.Name)
end

local function keepFor(actor: Actor): Keep
	local data = actor.Data :: any
	local spec = tierRow(data.Home.Tier)
	return {
		Stands = spec.ShowcaseSlots + (data.Home.ExtraStands or 0),
		Incubators = #data.Incubators,
	}
end

function PlotService.spawnFrame(index: number): CFrame?
	local plot = World.Plots[index]
	if not plot then
		return nil
	end
	local spot = World.PlotLayout.SpawnPoint
	local position = PlotFrame.point(plot, World.GroundY, spot[1], spot[2], World.SpawnHeightOffset)
	local intoPlot = PlotFrame.cframe(plot, position.Y).LookVector
	return CFrame.lookAt(position, position - intoPlot)
end

local function sendHome(actor: Actor, index: number)
	local player = actor.Player
	local frame = PlotService.spawnFrame(index)
	if not player or not frame then
		return
	end
	local character = player.Character
	if not character then
		return
	end
	local ok, why = pcall(function()
		player:RequestStreamAroundAsync(frame.Position)
	end)
	if not ok then
		Log.info(TAG, "Stream request before the plot spawn failed: %s", tostring(why))
	end
	local root = character:WaitForChild("HumanoidRootPart", World.Runtime.CharacterWaitSeconds)
	if root and character.Parent and plotOfUser[actor.UserId] == index then
		character:PivotTo(frame)
		character:SetAttribute(World.Runtime.ArrivedAttribute, workspace:GetServerTimeNow())
	end
end

function PlotService.assign(actor: Actor): number?
	if plotOfUser[actor.UserId] then
		return plotOfUser[actor.UserId]
	end
	local index: number? = nil
	for candidate = 1, #World.Plots do
		if not ownerOf[candidate] then
			index = candidate
			break
		end
	end
	if not index then
		Log.warn(TAG, "No free plot for %s", actor.Name)
		return nil
	end
	ownerOf[index] = actor
	plotOfUser[actor.UserId] = index
	local data = actor.Data :: any
	local tier = data.Home.Tier
	place(index, tier, HomePaint.forTier(HomePalette, tier, data.Home.Wall, data.Home.Trim), keepFor(actor), actor.UserId, nil)
	writeName(index, if actor.Player then actor.Player.DisplayName else actor.Name)
	StateService.setPublic(actor, "Plot", index)
	local player = actor.Player
	if player then
		local anchor = anchorOf(index)
		local pad = anchor and anchor.Parent and anchor.Parent:FindFirstChild("Spawn")
		if pad and pad:IsA("SpawnLocation") then
			player.RespawnLocation = pad
		end
		spawnHooks[actor.UserId] = player.CharacterAdded:Connect(function()
			sendHome(actor, index)
		end)
		if player.Character then
			task.spawn(sendHome, actor, index)
		end
	end
	Log.info(TAG, "%s owns plot %d", actor.Name, index)
	return index
end

function PlotService.release(actor: Actor)
	local index = plotOfUser[actor.UserId]
	local hook = spawnHooks[actor.UserId]
	if hook then
		hook:Disconnect()
		spawnHooks[actor.UserId] = nil
	end
	if not index then
		return
	end
	plotOfUser[actor.UserId] = nil
	ownerOf[index] = nil
	placeResident(index)
end

function PlotService.plotOf(actor: Actor): number?
	return plotOfUser[actor.UserId]
end

function PlotService.ownerOf(index: number): Actor?
	return ownerOf[index]
end

function PlotService.homeOf(index: number): Model?
	return homes[index]
end

function PlotService.init()
	AdminService.register("plots", function()
		local rows = {}
		for index = 1, #World.Plots do
			local home = homes[index]
			local owner = ownerOf[index]
			local parts = 0
			if home then
				for _, item in home:GetDescendants() do
					if item:IsA("BasePart") then
						parts += 1
					end
				end
			end
			table.insert(rows, {
				Index = index,
				Owner = if owner then owner.Name else nil,
				Resident = if home then home:GetAttribute("Resident") else nil,
				Tier = if home then home:GetAttribute("Tier") else nil,
				Parts = parts,
			})
		end
		return rows
	end)
	AdminService.register("spawnFrame", function(arguments)
		local frame = PlotService.spawnFrame(arguments.Index or 1)
		if not frame then
			error("no such plot", 0)
		end
		local look = frame.LookVector
		return { Position = { frame.X, frame.Y, frame.Z }, Look = { look.X, look.Y, look.Z } }
	end)
end

function PlotService.start()
	for _, name in World.Runtime.Folders do
		runtimeFolder(name)
	end
	for index = 1, #World.Plots do
		local anchor = anchorOf(index)
		local gate = anchor and anchor.Parent and anchor.Parent:FindFirstChild("Gate")
		if gate then
			gate:SetAttribute("Plot", index)
		end
		placeResident(index)
	end
	table.insert(connections, ActorService.Added:Connect(function(actor: Actor)
		PlotService.assign(actor)
	end))
	table.insert(connections, ActorService.Removing:Connect(function(actor: Actor)
		PlotService.release(actor)
	end))
	for _, actor in ActorService.all() do
		PlotService.assign(actor)
	end
end

function PlotService.stop()
	for _, connection in connections do
		connection:Disconnect()
	end
	table.clear(connections)
	for _, hook in spawnHooks do
		hook:Disconnect()
	end
	table.clear(spawnHooks)
end

return PlotService
