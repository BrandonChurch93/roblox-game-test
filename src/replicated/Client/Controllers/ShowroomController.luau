--!strict
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local Balance = require(Shared.Config.Balance) :: any
local City = require(Shared.Config.City) :: any
local Physics = require(Shared.Config.VehiclePhysics) :: any
local Vehicles = require(Shared.Config.Vehicles) :: any
local UI = script.Parent.Parent:WaitForChild("UI")
local Motion = require(UI.Motion)
local ClientTestBus = require(script.Parent.ClientTestBus)
local StateController = require(script.Parent.StateController)

local ShowroomController = {}

type Show = { Disc: BasePart, Id: string, Model: Model, Center: CFrame, Offset: CFrame }

local TAG = "Turntable"
local FOLDER = "Showroom"
local TABLE = City.Shell.Turntable
local TURN = math.rad(TABLE.TurnDegreesPerSecond)
local SHOW_STUDS: number = TABLE.ShowStuds
local PROMPT_STUDS: number = Balance.TurntablePromptStuds

local shows: { [BasePart]: Show } = {}
local connections: { any } = {}
local angle = 0
local folder: Folder? = nil

local function holder(): Folder
	if folder and folder.Parent then
		return folder
	end
	local made = Instance.new("Folder")
	made.Name = FOLDER
	made.Parent = workspace
	folder = made
	return made
end

local function template(id: string): Model?
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local library = assets and assets:FindFirstChild(Physics.Folders.Library)
	local found = library and library:FindFirstChild(id)
	return if found and found:IsA("Model") then found else nil
end

-- Each turntable shows its class's next car to buy; a class the player owns whole shows its fastest.
local function carFor(index: number): string?
	local class = Vehicles.ClassOrder[index]
	if not class then
		return nil
	end
	local owned = StateController.get({ "Vehicles", "Owned" }) or {}
	local last: string? = nil
	for _, id in Vehicles.CashOrder do
		if Vehicles.ById[id].Class == class then
			if owned[id] == nil then
				return id
			end
			last = id
		end
	end
	return last
end

local function topOf(disc: BasePart): Vector3
	local cframe = disc.CFrame
	local half = disc.Size / 2
	local rise = math.abs(cframe.RightVector.Y) * half.X + math.abs(cframe.UpVector.Y) * half.Y + math.abs(cframe.LookVector.Y) * half.Z
	return disc.Position + Vector3.yAxis * rise
end

-- A display car is scenery on this client only: anchored, its seats shut, nothing to touch.
local function dress(model: Model)
	for _, item in model:GetDescendants() do
		if item:IsA("BasePart") then
			item.Anchored = true
			item.CanTouch = false
		end
		if item:IsA("Seat") or item:IsA("VehicleSeat") then
			item.Disabled = true
		end
		if item:IsA("Script") or item:IsA("LocalScript") then
			item:Destroy()
		end
	end
end

local function clear(disc: BasePart)
	local show = shows[disc]
	if show then
		show.Model:Destroy()
		shows[disc] = nil
	end
end

local function place(disc: Instance)
	if not disc:IsA("BasePart") then
		return
	end
	local index = disc:GetAttribute("Index")
	local id = if type(index) == "number" then carFor(index) else nil
	local current = shows[disc]
	if current and current.Id == id then
		return
	end
	clear(disc)
	local source = id and template(id)
	if not id or not source then
		return
	end
	local model = source:Clone()
	dress(model)
	local top = topOf(disc)
	model:PivotTo(CFrame.new(top))
	local box, size = model:GetBoundingBox()
	local center = CFrame.new(top + Vector3.yAxis * (size.Y / 2))
	local shift = center.Position - box.Position
	model:PivotTo(model:GetPivot() + shift)
	local offset = center:ToObjectSpace(model:GetPivot())
	model.Name = id
	model:SetAttribute("Turntable", index)
	model.Parent = holder()
	shows[disc] = { Disc = disc, Id = id, Model = model, Center = center, Offset = offset }
end

local function refreshAll()
	for _, disc in CollectionService:GetTagged(TAG) do
		place(disc)
	end
end

local function turn(dt: number)
	if Motion.isReduced() then
		return
	end
	angle = (angle + TURN * dt) % (2 * math.pi)
	local camera = workspace.CurrentCamera
	local eye = if camera then camera.CFrame.Position else nil
	for _, show in shows do
		if eye and (show.Center.Position - eye).Magnitude <= SHOW_STUDS then
			show.Model:PivotTo(show.Center * CFrame.Angles(0, angle, 0) * show.Offset)
		end
	end
end

-- The car on the turntable nearest this point, within reach of its prompt.
function ShowroomController.nearest(position: Vector3): (string?, number)
	local best: string? = nil
	local bestDistance = PROMPT_STUDS
	for disc, show in shows do
		local flat = Vector3.new(disc.Position.X - position.X, 0, disc.Position.Z - position.Z).Magnitude
		if flat <= bestDistance then
			best, bestDistance = show.Id, flat
		end
	end
	return best, bestDistance
end

function ShowroomController.init()
	ClientTestBus.register("showroom", function()
		local list = {}
		for disc, show in shows do
			list[tostring(disc:GetAttribute("Index"))] = show.Id
		end
		return { Cars = list }
	end)
end

function ShowroomController.start()
	refreshAll()
	table.insert(connections, CollectionService:GetInstanceAddedSignal(TAG):Connect(place))
	table.insert(connections, CollectionService:GetInstanceRemovedSignal(TAG):Connect(function(disc: Instance)
		if disc:IsA("BasePart") then
			clear(disc)
		end
	end))
	table.insert(connections, StateController.observe({ "Vehicles", "Owned" }, function()
		refreshAll()
	end))
	table.insert(connections, RunService.Heartbeat:Connect(turn))
end

function ShowroomController.stop()
	for _, connection in connections do
		if type(connection) == "function" then
			connection()
		else
			connection:Disconnect()
		end
	end
	table.clear(connections)
	for disc in shows do
		clear(disc)
	end
end

return ShowroomController
