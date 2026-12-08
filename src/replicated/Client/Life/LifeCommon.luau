--!strict
-- What the parts of AmbientLife share: the quality share, the camera, the players to keep clear of, fading.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local Formulas = require(Shared.Formulas)
local Budgets = require(Shared.Config.Budgets) :: any
local Life = require(Shared.Config.Life) :: any
local VehicleLooks = require(Shared.Config.VehicleLooks) :: any

local LifeCommon = {}

export type Obstacle = { Position: Vector3, Velocity: Vector3, Radius: number, Vehicle: boolean, Model: Instance? }

local VEHICLE_TAG: string = VehicleLooks.CarSignals.Tag

local shareOverride: number? = nil
local deviceOf: (() -> string)? = nil
local obstacles: { Obstacle } = {}
local container: Folder? = nil

function LifeCommon.setDevice(read: () -> string)
	deviceOf = read
end

function LifeCommon.setShare(share: number?)
	shareOverride = share
end

-- The player's saved graphics level as a share from lowest to highest; Automatic counts as the configured share.
function LifeCommon.share(): number
	if shareOverride then
		return shareOverride
	end
	local ok, level = pcall(function()
		return UserSettings():GetService("UserGameSettings").SavedQualityLevel
	end)
	if ok and typeof(level) == "EnumItem" and level ~= Enum.SavedQualitySetting.Automatic then
		return Formulas.qualityShare(level.Value)
	end
	local device = if deviceOf then deviceOf() else "Keyboard"
	return if device == "Touch" then Budgets.Quality.AutoShareTouch else Budgets.Quality.AutoShare
end

function LifeCommon.count(row: { High: number, Low: number }): number
	return Formulas.qualityCount(row, LifeCommon.share())
end

function LifeCommon.camera(): CFrame
	local camera = workspace.CurrentCamera
	return if camera then camera.CFrame else CFrame.identity
end

-- In front of the camera within its rough cone.
function LifeCommon.inView(camera: CFrame, point: Vector3): boolean
	local toward = point - camera.Position
	local distance = toward.Magnitude
	if distance < 1e-3 then
		return true
	end
	return camera.LookVector:Dot(toward / distance) > Life.ViewDot
end

function LifeCommon.flatDistance(a: Vector3, b: Vector3): number
	local dx, dz = a.X - b.X, a.Z - b.Z
	return math.sqrt(dx * dx + dz * dz)
end

-- Every player's character and every player's car, read once a frame.
function LifeCommon.refreshObstacles()
	table.clear(obstacles)
	local traffic = Life.Traffic
	for _, player in Players:GetPlayers() do
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if root and root:IsA("BasePart") and not (humanoid and humanoid.SeatPart) then
			table.insert(obstacles, { Position = root.Position, Velocity = root.AssemblyLinearVelocity, Radius = traffic.CharacterRadiusStuds, Vehicle = false, Model = character })
		end
	end
	for _, model in CollectionService:GetTagged(VEHICLE_TAG) do
		if model:IsA("Model") and model:IsDescendantOf(workspace) then
			local primary = model.PrimaryPart
			local position = if primary then primary.Position else model:GetPivot().Position
			local velocity = if primary then primary.AssemblyLinearVelocity else Vector3.zero
			table.insert(obstacles, { Position = position, Velocity = velocity, Radius = traffic.VehicleRadiusStuds, Vehicle = true, Model = model })
		end
	end
end

function LifeCommon.obstacles(): { Obstacle }
	return obstacles
end

function LifeCommon.vehicleTag(): string
	return VEHICLE_TAG
end

function LifeCommon.folder(name: string): Folder
	if not container then
		local made = Instance.new("Folder")
		made.Name = "AmbientLife"
		made.Parent = workspace
		container = made
	end
	local root = container :: Folder
	local found = root:FindFirstChild(name)
	if found and found:IsA("Folder") then
		return found
	end
	local folder = Instance.new("Folder")
	folder.Name = name
	folder.Parent = root
	return folder
end

function LifeCommon.root(): Folder?
	return container
end

function LifeCommon.destroy()
	if container then
		container:Destroy()
		container = nil
	end
end

function LifeCommon.template(folderName: string, name: string): Instance?
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local folder = assets and assets:FindFirstChild(folderName)
	return folder and folder:FindFirstChild(name)
end

-- Moves the fade share toward its goal at the configured rate; returns the new share (0 shown, 1 gone).
function LifeCommon.fadeStep(share: number, goal: number, dt: number): number
	local rate = dt / Life.FadeSeconds
	if share < goal then
		return math.min(goal, share + rate)
	end
	return math.max(goal, share - rate)
end

function LifeCommon.pick(rng: Random, weights: { number }): number
	local total = 0
	for _, weight in weights do
		total += weight
	end
	local roll = rng:NextNumber(0, total)
	for index, weight in weights do
		roll -= weight
		if roll <= 0 then
			return index
		end
	end
	return #weights
end

function LifeCommon.range(rng: Random, pair: { number }): number
	return rng:NextNumber(pair[1], pair[2])
end

function LifeCommon.angleLerp(a: number, b: number, alpha: number): number
	local delta = (b - a + math.pi) % (2 * math.pi) - math.pi
	return a + delta * alpha
end

return LifeCommon
