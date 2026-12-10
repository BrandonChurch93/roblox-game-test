--!strict
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local Log = require(Shared.Log)
local Net = require(Shared.Net)
local Signal = require(Shared.Signal)
local Types = require(Shared.Types)
local PlotFrame = require(Shared.PlotFrame)
local HomePaint = require(Shared.HomePaint)
local HomeTrophies = require(Shared.HomeTrophies)
local IndexBook = require(Shared.IndexBook)
local World = require(Shared.Config.World) :: any
local Balance = require(Shared.Config.Balance) :: any
local Homes = require(Shared.Config.Homes) :: any
local HomeBuild = require(Shared.Config.HomeBuild) :: any
local HomePalette = require(Shared.Config.HomePalette) :: any
local Showcase = require(Shared.Config.Showcase) :: any
local Theme = require(Shared.Config.Theme) :: any
local WorldPalette = require(Shared.Config.WorldPalette) :: any
local ActorService = require(script.Parent.ActorService)
local AdminService = require(script.Parent.AdminService)
local AntiExploit = require(script.Parent.AntiExploit)
local ClockService = require(script.Parent.ClockService)
local StateService = require(script.Parent.StateService)
local ZoneService = require(script.Parent.ZoneService)

local PlotService = {}

type Actor = Types.Actor
type Keep = { Stands: number, Incubators: number }

local TAG = "PlotService"
local PLOT_TAG = "Plot"
local CARRYING_PATH = { "Session", "Carrying" }
local CARRY_PATH = { "Session", "Carry" }
local BUSY_PATH = { "Session", "Busy" }
local GO_HOME_PATH = { "Session", "GoHomeAt" }
local STATION_TAG = "Station"
local ZONE_ATTRIBUTE = "Zone"
local DEEP = World.Runtime.DeepWater

PlotService.Claimed = Signal.new() :: Signal.Signal<number, Actor>
PlotService.Freed = Signal.new() :: Signal.Signal<number>

local ownerOf: { [number]: Actor } = {}
local plotOfUser: { [number]: number } = {}
local homes: { [number]: Model } = {}
local spawnHooks: { [number]: RBXScriptConnection } = {}
local farStation: { [number]: string } = {}
local deepSince: { [number]: number } = {}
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

local function decorOf(id: string?): { [string]: string }
	return HomePalette.Decor[id or ""] or HomePalette.Decor[Homes.DecorThemes[1].Id]
end

-- Clones the tier's home onto the plot, paints it, keeps the slots this owner has and marks them with the plot index.
local function trophiesOf(seen: { [string]: boolean }): { HomeTrophies.State }
	local states: { HomeTrophies.State } = {}
	for _, page in IndexBook.pages() do
		table.insert(states, HomeTrophies.state(IndexBook.found(seen, page.Pets), #page.Pets))
	end
	return states
end

local function place(index: number, tier: number, colors: HomePaint.Colors, keep: Keep, trophies: { HomeTrophies.State }, ownerId: number, resident: string?, decor: string?, built: boolean?, style: string?): Model?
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
	if built then
		home:SetAttribute("BuiltAt", workspace:GetServerTimeNow())
	end
	HomePaint.apply(home, colors)
	if style then
		HomePaint.applyMaterials(home, HomePalette, style)
		home:SetAttribute("Style", style)
	end
	HomePaint.applyDecor(home, decorOf(decor), colors)
	HomeTrophies.apply(home, trophies, HomePalette.Trophy)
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
	local trophies = HomeTrophies.resident(tier, #IndexBook.pages(), HomeBuild.Furniture.Trophy.ResidentCompletePerTier)
	place(index, tier, colors or HomePaint.forTier(HomePalette, tier), { Stands = spec.ShowcaseSlots, Incubators = spec.Incubators }, trophies, 0, row.Name)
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

local function stationRow(zone: string): any
	for _, row in World.Stations do
		if row.Zone == zone then
			return row
		end
	end
	return nil
end

-- The top of a station's pad, facing the way the pad faces.
function PlotService.stationFrame(zone: string): CFrame?
	for _, part in CollectionService:GetTagged(STATION_TAG) do
		if part:IsA("BasePart") and part:GetAttribute(ZONE_ATTRIBUTE) == zone then
			local top = part.Position + Vector3.yAxis * (part.Size.Y / 2 + World.SpawnHeightOffset)
			local look = part.CFrame.LookVector * Vector3.new(1, 0, 1)
			return CFrame.lookAt(top, top + (if look.Magnitude > 1e-3 then look.Unit else Vector3.xAxis))
		end
	end
	return nil
end

-- The far station a respawn returns this actor to, or nil for their plot.
function PlotService.respawnStation(actor: Actor): string?
	return farStation[actor.UserId]
end

local function moveTo(actor: Actor, frame: CFrame, still: () -> boolean)
	local player = actor.Player
	local character = player and player.Character
	if not player or not character then
		return
	end
	local ok, why = pcall(function()
		player:RequestStreamAroundAsync(frame.Position)
	end)
	if not ok then
		Log.info(TAG, "Stream request before a spawn failed: %s", tostring(why))
	end
	local root = character:WaitForChild("HumanoidRootPart", World.Runtime.CharacterWaitSeconds)
	if root and character.Parent and still() then
		AntiExploit.pivot(character, frame)
		character:SetAttribute(World.Runtime.ArrivedAttribute, workspace:GetServerTimeNow())
	end
end

local function sendHome(actor: Actor, index: number)
	local frame = PlotService.spawnFrame(index)
	if frame then
		moveTo(actor, frame, function()
			return plotOfUser[actor.UserId] == index
		end)
	end
end

local function respawn(actor: Actor, index: number)
	local zone = farStation[actor.UserId]
	local frame = zone and PlotService.stationFrame(zone)
	if zone and frame then
		moveTo(actor, frame, function()
			return plotOfUser[actor.UserId] == index
		end)
	else
		sendHome(actor, index)
	end
end

local function onZone(actor: Actor, zone: string)
	local row = stationRow(zone)
	farStation[actor.UserId] = if row and row.Far then zone else nil
end

local waterParams = RaycastParams.new()
waterParams.FilterType = Enum.RaycastFilterType.Exclude
waterParams.IgnoreWater = true

-- Whether someone at this position is swimming over water too deep to stand in.
function PlotService.isDeepWater(position: Vector3, ignore: { Instance }?): boolean
	if position.Y > World.WaterY + DEEP.AboveWaterStuds then
		return false
	end
	waterParams.FilterDescendantsInstances = ignore or {}
	local hit = workspace:Raycast(position, Vector3.new(0, -DEEP.ProbeStuds, 0), waterParams)
	return hit == nil or hit.Position.Y < World.WaterY - DEEP.DepthStuds
end

local function checkWater()
	local now = os.clock()
	for _, actor in ActorService.all() do
		local index = plotOfUser[actor.UserId]
		local player = actor.Player
		local character = player and player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if not index or not character or not humanoid or humanoid.SeatPart or not root or not root:IsA("BasePart") then
			deepSince[actor.UserId] = nil
			continue
		end
		if not PlotService.isDeepWater(root.Position, { character, workspace:FindFirstChild(World.Runtime.Root) :: Instance }) then
			deepSince[actor.UserId] = nil
			continue
		end
		local since = deepSince[actor.UserId]
		if not since then
			deepSince[actor.UserId] = now
		elseif since > 0 and now - since >= DEEP.Seconds then
			deepSince[actor.UserId] = -1
			task.spawn(function()
				respawn(actor, index)
				deepSince[actor.UserId] = nil
			end)
		end
	end
end

-- Why the player may not go home now, as a notice key, or nil. Jobs and races add their own busy mark later.
function PlotService.goHomeBlock(actor: Actor): string?
	if StateService.get(actor, CARRYING_PATH) ~= nil then
		return "Showcase.CarrierOnFoot"
	end
	local carry = StateService.get(actor, CARRY_PATH)
	if (type(carry) == "table" and #carry > 0) or next((actor.Data :: any).Trunk) ~= nil then
		return "Showcase.GoHomeEggs"
	end
	if StateService.get(actor, BUSY_PATH) then
		return "Showcase.GoHomeBusy"
	end
	return nil
end

function PlotService.goHome(actor: Actor): (boolean, string, number?)
	local index = plotOfUser[actor.UserId]
	local player = actor.Player
	local character = player and player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not index or not humanoid or humanoid.Health <= 0 then
		return false, Net.Reason.NotReady
	end
	local now = ClockService.now()
	local readyAt = StateService.get(actor, GO_HOME_PATH)
	if type(readyAt) == "number" and readyAt > now then
		return false, Net.Reason.Busy, readyAt
	end
	local block = PlotService.goHomeBlock(actor)
	if not block and humanoid.SeatPart ~= nil then
		block = "Vehicle.Driving"
	end
	if block then
		Net.fire("Notice", player :: Player, block)
		return false, Net.Reason.NotAllowed
	end
	local nextAt = now + Balance.GoHomeCooldownSeconds
	StateService.set(actor, GO_HOME_PATH, nextAt)
	task.spawn(sendHome, actor, index)
	return true, Net.Reason.Ok, nextAt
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
	PlotService.Claimed:Fire(index, actor)
	PlotService.refresh(actor, false)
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
			respawn(actor, index)
		end)
		if player.Character then
			task.spawn(sendHome, actor, index)
		end
	end
	Log.info(TAG, "%s owns plot %d", actor.Name, index)
	return index
end

-- Whether the owner may show a Designer style: HomeService sets the pass rule. Without it no style shows.
local styleRule: (actor: Actor) -> boolean = function()
	return false
end

function PlotService.setStyleRule(rule: (actor: Actor) -> boolean)
	styleRule = rule
end

-- The Designer style the home wears, or nil for Classic (the owner's paint).
function PlotService.styleOf(actor: Actor): string?
	local style = (actor.Data :: any).Home.Style
	if type(style) == "string" and HomePalette.Styles[style] and styleRule(actor) then
		return style
	end
	return nil
end

local function colorsFor(actor: Actor): HomePaint.Colors
	local home = (actor.Data :: any).Home
	local style = PlotService.styleOf(actor)
	local styled = if style then HomePaint.styleColors(HomePalette, style) else nil
	return styled or HomePaint.forTier(HomePalette, home.Tier, home.Wall, home.Trim)
end

-- Builds the owner's home again from their data; `built` marks it so clients play the build animation.
function PlotService.refresh(actor: Actor, built: boolean): Model?
	local index = plotOfUser[actor.UserId]
	if not index then
		return nil
	end
	local data = actor.Data :: any
	local home = data.Home
	return place(index, home.Tier, colorsFor(actor), keepFor(actor), trophiesOf(data.Index), actor.UserId, nil, home.Decor, built, PlotService.styleOf(actor))
end

-- The trophy wall follows the Index without rebuilding the home.
function PlotService.showIndex(actor: Actor)
	local index = plotOfUser[actor.UserId]
	local model = index and homes[index]
	if model then
		HomeTrophies.apply(model, trophiesOf((actor.Data :: any).Index), HomePalette.Trophy)
	end
end

-- Paint and decor change colors only, so the model stays and nothing is rebuilt.
function PlotService.repaint(actor: Actor)
	local index = plotOfUser[actor.UserId]
	local model = index and homes[index]
	if not model then
		return
	end
	local colors = colorsFor(actor)
	HomePaint.apply(model, colors)
	HomePaint.applyDecor(model, decorOf((actor.Data :: any).Home.Decor), colors)
end

function PlotService.release(actor: Actor)
	local index = plotOfUser[actor.UserId]
	local hook = spawnHooks[actor.UserId]
	if hook then
		hook:Disconnect()
		spawnHooks[actor.UserId] = nil
	end
	farStation[actor.UserId] = nil
	deepSince[actor.UserId] = nil
	if not index then
		return
	end
	plotOfUser[actor.UserId] = nil
	ownerOf[index] = nil
	placeResident(index)
	PlotService.Freed:Fire(index)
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
	AdminService.register("goHome", function(arguments, caller)
		local actor = AdminService.target(arguments, caller)
		local ok, reason, readyAt = PlotService.goHome(actor)
		return { Ok = ok, Reason = reason, ReadyAt = readyAt, Block = PlotService.goHomeBlock(actor) }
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
	table.insert(connections, ZoneService.Changed:Connect(onZone))
	local waterElapsed = 0
	table.insert(connections, RunService.Heartbeat:Connect(function(dt: number)
		waterElapsed += dt
		if waterElapsed >= DEEP.CheckSeconds then
			waterElapsed = 0
			checkWater()
		end
	end))
	for _, actor in ActorService.all() do
		PlotService.assign(actor)
	end
	Net.on("GoHome", function(player: Player)
		local actor = ActorService.get(player)
		if not actor or not actor.Data then
			return false, Net.Reason.NotReady
		end
		return PlotService.goHome(actor)
	end)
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
