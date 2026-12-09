--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local Formulas = require(Shared.Formulas)
local Net = require(Shared.Net)
local Signal = require(Shared.Signal)
local Types = require(Shared.Types)
local Game = require(Shared.Config.Game) :: any
local Pets = require(Shared.Config.Pets) :: any
local RoleLooks = require(Shared.Config.RoleLooks) :: any
local Roles = require(Shared.Config.Roles) :: any
local Theme = require(Shared.Config.Theme) :: any
local Vehicles = require(Shared.Config.Vehicles) :: any
local ActorService = require(script.Parent.ActorService)
local AdminService = require(script.Parent.AdminService)
local ClockService = require(script.Parent.ClockService)
local EggService = require(script.Parent.EggService)
local PetService = require(script.Parent.PetService)
local ShowcaseService = require(script.Parent.ShowcaseService)
local StateService = require(script.Parent.StateService)
local VehicleService = require(script.Parent.VehicleService)

local RoleService = {}

type Actor = Types.Actor
-- A service that can keep a player in their role (a job, a race) says why, or nil when it does not.
-- A blocker returns the reason, and may name the notice that explains it (the default is Roles.Busy).
export type Blocker = (actor: Actor) -> (string?, string?)

local READY_PATH = { "Session", "RoleReadyAt" }
local PUBLIC_PATH = "Role"
local MASTERY_ORIGIN = "mastery"
local DEFAULT_ROLE: string = Roles.Order[1]

RoleService.Changed = Signal.new() :: Signal.Signal<Actor, string, string>
RoleService.Mastered = Signal.new() :: Signal.Signal<Actor, string>

local blockers: { Blocker } = {}
local readyAt: { [number]: number } = {}
local before: { [number]: string } = {}
local connections: { RBXScriptConnection } = {}
local characterHooks: { [number]: RBXScriptConnection } = {}

local function data(actor: Actor): Types.PlayerData
	return actor.Data :: Types.PlayerData
end

local function notify(actor: Actor, key: string, values: { [string]: any }?)
	if actor.Player then
		Net.fire("Notice", actor.Player, key, values or {})
	end
end

function RoleService.get(actor: Actor): string
	local role = actor.Data and (actor.Data :: Types.PlayerData).Role
	return if role and Roles.ById[role] then role else DEFAULT_ROLE
end

function RoleService.perk(actor: Actor, key: string): number
	return Formulas.rolePerk(RoleService.get(actor), key)
end

function RoleService.addBlocker(blocker: Blocker)
	table.insert(blockers, blocker)
end

function RoleService.readyAt(actor: Actor): number
	return readyAt[actor.UserId] or 0
end

-- A role car may be driven only in its role, so it is kept in the garage but never active outside it.
function RoleService.mayDrive(actor: Actor, vehicleId: string): boolean
	local role = Formulas.carRole(vehicleId)
	return role == nil or role == RoleService.get(actor)
end

local function characterOf(actor: Actor): Model?
	if actor.Player then
		return actor.Player.Character
	end
	local bodies = workspace:FindFirstChild(Game.Testing.SimBodies)
	local body = bodies and bodies:FindFirstChild(tostring(actor.UserId))
	return if body and body:IsA("Model") then body else nil
end

local function colorOf(name: string, role: any, look: any): Color3
	if name == "Role" then
		return Color3.fromHex(role.TagColor)
	end
	if name == "Band" then
		return Color3.fromHex(Theme.Color[look.Band])
	end
	return Color3.fromHex(Theme.Color[name])
end

local function hang(folder: Folder, character: Model, piece: any, role: any, look: any)
	local attachment = character:FindFirstChild(piece.On, true)
	if not attachment or not attachment:IsA("Attachment") then
		return
	end
	local host = attachment.Parent :: BasePart
	local reference: number = if host.Name == "Head" then RoleLooks.RefHeadStuds else RoleLooks.RefTorsoStuds
	local scale = (if host.Name == "Head" then host.Size.Y else host.Size.X) / reference
	local part = Instance.new("Part")
	part.Name = piece.Name or piece.Shape
	local size = piece.Size
	part.Size = Vector3.new(size[1], size[2], size[3]) * scale
	-- A Ball part is always round; a sphere mesh on a block takes the block's three sizes, so domes and brims keep their shape.
	if piece.Shape == "Ball" then
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType = Enum.MeshType.Sphere
		mesh.Parent = part
	else
		part.Shape = Enum.PartType[piece.Shape]
	end
	part.Color = colorOf(piece.Color, role, look)
	part.Material = Enum.Material.SmoothPlastic
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Massless = true
	part.CastShadow = false
	local at = piece.At
	local turn = piece.Turn or { 0, 0, 0 }
	local offset = CFrame.new(at[1] * scale, at[2] * scale, at[3] * scale)
		* CFrame.Angles(math.rad(turn[1]), math.rad(turn[2]), math.rad(turn[3]))
	local weld = Instance.new("Weld")
	weld.Part0 = host
	weld.Part1 = part
	weld.C0 = attachment.CFrame * offset
	weld.Parent = part
	part.Parent = folder
end

function RoleService.dress(actor: Actor)
	local character = characterOf(actor)
	if not character then
		return
	end
	local old = character:FindFirstChild(RoleLooks.Folder)
	if old then
		old:Destroy()
	end
	local roleId = RoleService.get(actor)
	local look = RoleLooks.ById[roleId]
	if not look or not (look.Hat or look.Body) then
		return
	end
	local folder = Instance.new("Folder")
	folder.Name = RoleLooks.Folder
	local role = Roles.ById[roleId]
	for _, kind in { { RoleLooks.Hats, look.Hat }, { RoleLooks.Bodies, look.Body } } do
		local pieces = kind[2] and kind[1][kind[2]]
		for _, piece in pieces or {} do
			hang(folder, character, piece, role, look)
		end
	end
	folder.Parent = character
end

-- The mastery pet waits while storage is full and is offered again at the next count, switch or join.
local function checkMastery(actor: Actor, roleId: string)
	local role = Roles.ById[roleId]
	local player = data(actor)
	if role.MasteryGoal <= 0 or role.MasteryPet == "" or player.RoleMasteryClaimed[roleId] then
		return
	end
	if (player.RoleStats[role.MasteryMetric] or 0) < role.MasteryGoal then
		return
	end
	local pet = Pets.ById[role.MasteryPet]
	local uid = PetService.add(actor, {
		Id = role.MasteryPet,
		Finish = "Normal",
		Size = "Regular",
		Auras = {},
		Favorite = false,
		Bonded = true,
		Paid = "none",
		Origin = MASTERY_ORIGIN,
		HatchedAt = ClockService.now(),
		Slot = nil,
	})
	if not uid then
		notify(actor, "Roles.MasteryWaits", { pet = pet.Name })
		return
	end
	StateService.set(actor, { "RoleMasteryClaimed", roleId }, true)
	PetService.addToIndex(actor, role.MasteryPet)
	notify(actor, "Roles.Mastered", { role = role.Name, pet = pet.Name })
	RoleService.Mastered:Fire(actor, roleId)
end

-- Each role counts its own stat, and only while the player holds that role.
function RoleService.count(actor: Actor, metric: string, amount: number?)
	if not actor.Data then
		return
	end
	local roleId = RoleService.get(actor)
	if Roles.ById[roleId].MasteryMetric ~= metric then
		return
	end
	StateService.increment(actor, { "RoleStats", metric }, amount or 1)
	checkMastery(actor, roleId)
end

local function bestCar(actor: Actor): string?
	local best: string? = nil
	local top = -math.huge
	for id in data(actor).Vehicles.Owned do
		local row = Vehicles.ById[id]
		if row and RoleService.mayDrive(actor, id) and row.TopSpeed > top then
			best, top = id, row.TopSpeed
		end
	end
	return best
end

-- The role car becomes the active car when the role is taken, and the car from before comes back when it is left.
local function swapCars(actor: Actor, oldRole: string, newRole: string)
	local active = data(actor).Vehicles.Active
	local oldCar: string = Roles.ById[oldRole].Vehicle
	local newCar: string = Roles.ById[newRole].Vehicle
	if active ~= oldCar or oldCar == "" then
		before[actor.UserId] = active
	end
	if newCar ~= "" and Vehicles.ById[newCar] then
		VehicleService.grant(actor, newCar, true)
		VehicleService.setActive(actor, newCar)
		return
	end
	if not RoleService.mayDrive(actor, data(actor).Vehicles.Active) then
		local back = before[actor.UserId]
		if not (back and VehicleService.owns(actor, back) and RoleService.mayDrive(actor, back)) then
			back = bestCar(actor)
		end
		if back then
			VehicleService.setActive(actor, back)
		end
	end
end

local function blockedBy(actor: Actor): (string?, string?)
	if ShowcaseService.isCarrier(actor) or EggService.isHotCarrier(actor) then
		return Net.Reason.Busy, nil
	end
	for _, blocker in blockers do
		local reason, notice = blocker(actor)
		if reason then
			return reason, notice
		end
	end
	return nil, nil
end

local function apply(actor: Actor, roleId: string)
	local old = RoleService.get(actor)
	StateService.set(actor, { "Role" }, roleId)
	StateService.setPublic(actor, PUBLIC_PATH, roleId)
	swapCars(actor, old, roleId)
	RoleService.dress(actor)
	checkMastery(actor, roleId)
	RoleService.Changed:Fire(actor, old, roleId)
end

function RoleService.switch(actor: Actor, roleId: string, force: boolean?): (boolean, string)
	local role = Roles.ById[roleId]
	if not role then
		return false, Net.Reason.NotFound
	end
	local current = RoleService.get(actor)
	if current == roleId then
		return true, Net.Reason.Ok
	end
	local now = ClockService.now()
	if not force then
		local ready = RoleService.readyAt(actor)
		if now < ready then
			notify(actor, "Roles.Cooldown", { seconds = math.ceil(ready - now) })
			return false, Net.Reason.Busy
		end
		local reason, notice = blockedBy(actor)
		if reason then
			notify(actor, notice or "Roles.Busy")
			return false, reason
		end
		-- The car being driven would stop being usable under the driver.
		local oldCar: string = Roles.ById[current].Vehicle
		if VehicleService.isDriving(actor) and oldCar ~= "" and data(actor).Vehicles.Active == oldCar then
			notify(actor, "Vehicle.Driving")
			return false, Net.Reason.NotAllowed
		end
	end
	apply(actor, roleId)
	local ready = now + Roles.SwitchCooldownSeconds
	readyAt[actor.UserId] = ready
	StateService.set(actor, READY_PATH, ready)
	notify(actor, "Roles.Switched", { role = role.Name })
	return true, Net.Reason.Ok
end

local function onAdded(actor: Actor)
	if not actor.Data then
		return
	end
	local roleId = RoleService.get(actor)
	StateService.setPublic(actor, PUBLIC_PATH, roleId)
	if not RoleService.mayDrive(actor, data(actor).Vehicles.Active) then
		local back = bestCar(actor)
		if back then
			VehicleService.setActive(actor, back)
		end
	end
	checkMastery(actor, roleId)
	local player = actor.Player
	if player then
		characterHooks[actor.UserId] = player.CharacterAdded:Connect(function(character: Model)
			character:WaitForChild("Head", RoleLooks.PartWaitSeconds)
			character:WaitForChild("UpperTorso", RoleLooks.PartWaitSeconds)
			RoleService.dress(actor)
		end)
		if player.Character then
			RoleService.dress(actor)
		end
	end
end

local function registerCommands()
	AdminService.register("setRole", function(arguments, caller)
		local actor = AdminService.target(arguments, caller)
		local ok, reason = RoleService.switch(actor, tostring(arguments.Id), arguments.Flag ~= false)
		return { Ok = ok, Reason = reason, Role = RoleService.get(actor), ReadyAt = RoleService.readyAt(actor) }
	end)
	AdminService.register("roleStat", function(arguments, caller)
		local actor = AdminService.target(arguments, caller)
		RoleService.count(actor, tostring(arguments.Id), tonumber(arguments.Amount) or 1)
		return {
			Stats = data(actor).RoleStats,
			Claimed = data(actor).RoleMasteryClaimed,
		}
	end)
	AdminService.register("roleReady", function(arguments, caller)
		local actor = AdminService.target(arguments, caller)
		readyAt[actor.UserId] = nil
		StateService.set(actor, READY_PATH, 0)
		return true
	end)
	AdminService.register("roleInfo", function(arguments, caller)
		local actor = AdminService.target(arguments, caller)
		local character = characterOf(actor)
		local outfit = character and character:FindFirstChild(RoleLooks.Folder)
		return {
			Role = RoleService.get(actor),
			Public = StateService.getPublic(actor, { PUBLIC_PATH }),
			Active = data(actor).Vehicles.Active,
			Owned = data(actor).Vehicles.Owned,
			ReadyIn = math.max(RoleService.readyAt(actor) - ClockService.now(), 0),
			OutfitParts = if outfit then #outfit:GetChildren() else 0,
			Stats = data(actor).RoleStats,
			Claimed = data(actor).RoleMasteryClaimed,
		}
	end)
end

function RoleService.init()
	registerCommands()
end

function RoleService.start()
	Net.on("SetRole", function(player: Player, roleId: string)
		local actor = ActorService.get(player)
		if not actor or not actor.Data then
			return false, Net.Reason.NotReady
		end
		return RoleService.switch(actor, roleId)
	end)
	VehicleService.setDriveRule(RoleService.mayDrive)
	table.insert(connections, ActorService.Added:Connect(onAdded))
	for _, actor in ActorService.all() do
		onAdded(actor)
	end
	table.insert(connections, ActorService.Removing:Connect(function(actor: Actor)
		readyAt[actor.UserId] = nil
		before[actor.UserId] = nil
		local hook = characterHooks[actor.UserId]
		if hook then
			hook:Disconnect()
			characterHooks[actor.UserId] = nil
		end
	end))
	table.insert(connections, ShowcaseService.Scored:Connect(function(actor: Actor)
		RoleService.count(actor, "snatches")
	end))
	table.insert(connections, ShowcaseService.Saved:Connect(function(actor: Actor)
		RoleService.count(actor, "pets_saved")
	end))
end

function RoleService.stop()
	for _, connection in connections do
		connection:Disconnect()
	end
	table.clear(connections)
	for _, hook in characterHooks do
		hook:Disconnect()
	end
	table.clear(characterHooks)
end

return RoleService
