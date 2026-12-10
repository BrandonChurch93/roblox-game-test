--!strict
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local NightPick = require(Shared.NightPick)
local Signal = require(Shared.Signal)
local Config = require(Shared.Config.Lighting) :: any
local Palette = require(Shared.Config.WorldPalette) :: any
local VfxConfig = require(Shared.Config.Vfx) :: any
local World = require(Shared.Config.World) :: any
local UI = script.Parent.Parent:WaitForChild("UI")
local Motion = require(UI.Motion)
local Vfx = require(UI.Vfx)
local ClientTestBus = require(script.Parent.ClientTestBus)
local WorldFx = require(script.Parent.WorldFx)

local HomeFx = {}

type Look = { Material: Enum.Material, Color: Color3, Transparency: number }

local WINDOW_TAG = "LitWindow"
-- Neon draws brighter than its color, so this deeper tone renders as the kit's warm lit glass under night bloom.
local LIT_COLOR = Color3.fromHex(Palette.WindowLitNeon)
local TINTS: { Color3 } = {}
for _, hex in Config.LitWindowTints do
	table.insert(TINTS, Color3.fromHex(hex))
end

local dayLook: { [BasePart]: Look } = {}
local litNow: { [BasePart]: boolean } = {}
local connections: { RBXScriptConnection } = {}
local nightConnection: Signal.Connection? = nil

function HomeFx.buildingKey(part: Instance): string
	local node = part.Parent
	while node and node ~= workspace do
		if node:IsA("Model") then
			local plot = node:GetAttribute("Plot")
			if type(plot) == "number" then
				return "Plot" .. tostring(plot)
			end
			local landmark = node:GetAttribute("LandmarkId")
			if type(landmark) == "string" then
				return landmark
			end
		end
		node = node.Parent
	end
	return if part.Parent then part.Parent:GetFullName() else part.Name
end

-- A window keeps its tint from night to night; AlwaysLit glass (shop fronts, signs) keeps the house tint.
function HomeFx.tintOf(part: BasePart): Color3
	if part:GetAttribute("AlwaysLit") == true then
		return LIT_COLOR
	end
	local index = 1 + math.floor(NightPick.value(HomeFx.buildingKey(part) .. "|tint|" .. NightPick.positionKey(part.Position), 0) * #TINTS)
	return TINTS[math.min(index, #TINTS)]
end

local function shouldLight(part: BasePart, night: number): boolean
	if part:GetAttribute("AlwaysLit") == true then
		return true
	end
	local building = HomeFx.buildingKey(part)
	local share = NightPick.share(building, night, Config.LitWindowShare.Min, Config.LitWindowShare.Max)
	return NightPick.isLit(building, NightPick.positionKey(part.Position), night, share)
end

local function apply(item: Instance)
	if not item:IsA("BasePart") or item.Parent == nil then
		return
	end
	local part = item :: BasePart
	local on = WorldFx.isNight() and shouldLight(part, WorldFx.nightNumber())
	if litNow[part] == on then
		return
	end
	local day = dayLook[part]
	if not day then
		day = { Material = part.Material, Color = part.Color, Transparency = part.Transparency }
		dayLook[part] = day
	end
	local look = day :: Look
	litNow[part] = on
	part.Material = if on then Enum.Material.Neon else look.Material
	part.Color = if on then HomeFx.tintOf(part) else look.Color
	local litTransparency = if part:GetAttribute("Storefront") == true then Config.StorefrontLitTransparency else Config.LitWindowTransparency
	part.Transparency = if on then litTransparency else look.Transparency
end

local function applyAll(staggered: boolean)
	for _, item in CollectionService:GetTagged(WINDOW_TAG) do
		if staggered then
			task.delay(WorldFx.stagger(), apply, item)
		else
			apply(item)
		end
	end
end

local function backOut(share: number, overshoot: number): number
	local t = share - 1
	return 1 + (overshoot + 1) * t * t * t + overshoot * t * t
end

local function puffAround(home: Model, look: any)
	local frame, size = home:GetBoundingBox()
	local floor = frame.Position.Y - size.Y / 2 + look.PuffLiftStuds
	for index = 1, look.PuffSpots do
		local angle = (index - 1) / look.PuffSpots * 2 * math.pi
		local at = frame:PointToWorldSpace(Vector3.new(math.cos(angle) * size.X / 2, 0, math.sin(angle) * size.Z / 2))
		Vfx.puff(Vector3.new(at.X, floor, at.Z), look.PuffCount)
	end
end

-- One Heartbeat moves every part with BulkMoveTo: a top tier home holds up to 900 parts, too many for a tween each.
function HomeFx.rise(home: Model)
	local look = VfxConfig.HomeBuild
	local parts: { BasePart } = {}
	for _, item in home:GetDescendants() do
		if item:IsA("BasePart") then
			table.insert(parts, item)
		end
	end
	if #parts == 0 then
		return
	end
	puffAround(home, look)
	if Motion.isReduced() then
		return
	end
	local bottom, top = math.huge, -math.huge
	for _, part in parts do
		bottom = math.min(bottom, part.Position.Y)
		top = math.max(top, part.Position.Y)
	end
	local span = math.max(top - bottom, 1)
	local final: { CFrame } = table.create(#parts)
	local starts: { number } = table.create(#parts)
	for index, part in parts do
		final[index] = part.CFrame
		local band = math.min(math.floor((part.Position.Y - bottom) / span * look.Bands), look.Bands - 1)
		starts[index] = band * look.GapSeconds
		part.LocalTransparencyModifier = 1
	end
	local total = (look.Bands - 1) * look.GapSeconds + look.RiseSeconds
	local began = os.clock()
	local frames: { CFrame } = table.create(#parts)
	local connection: RBXScriptConnection
	connection = RunService.Heartbeat:Connect(function()
		local elapsed = os.clock() - began
		local done = elapsed >= total or home.Parent == nil
		for index, part in parts do
			local share = if done then 1 else math.clamp((elapsed - starts[index]) / look.RiseSeconds, 0, 1)
			if elapsed >= starts[index] or done then
				part.LocalTransparencyModifier = 0
			end
			frames[index] = final[index] - Vector3.new(0, (1 - backOut(share, look.Overshoot)) * look.DropStuds, 0)
		end
		workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
		if done then
			connection:Disconnect()
		end
	end)
end

local function fresh(home: Instance)
	local built = home:GetAttribute("BuiltAt")
	if home:IsA("Model") and type(built) == "number" and workspace:GetServerTimeNow() - built <= VfxConfig.HomeBuild.FreshSeconds then
		HomeFx.rise(home)
	end
end

function HomeFx.windowStats(): { [string]: number }
	local windows, on = 0, 0
	for _, item in CollectionService:GetTagged(WINDOW_TAG) do
		windows += 1
		if item:IsA("BasePart") and litNow[item] then
			on += 1
		end
	end
	return { Windows = windows, Lit = on }
end

function HomeFx.init()
	ClientTestBus.register("windows", function()
		applyAll(false)
		return HomeFx.windowStats()
	end)
	ClientTestBus.register("homeRise", function(args: any)
		local runtime = workspace:FindFirstChild(World.Runtime.Root)
		local homes = runtime and runtime:FindFirstChild(World.Runtime.Homes)
		local home = homes and homes:FindFirstChild(string.format(World.Runtime.HomeName, args.Plot))
		if home and home:IsA("Model") then
			HomeFx.rise(home)
			return true
		end
		return false
	end)
end

function HomeFx.start()
	nightConnection = WorldFx.NightChanged:Connect(function()
		applyAll(true)
	end)
	table.insert(connections, CollectionService:GetInstanceAddedSignal(WINDOW_TAG):Connect(apply))
	table.insert(connections, CollectionService:GetInstanceRemovedSignal(WINDOW_TAG):Connect(function(item: Instance)
		if item:IsA("BasePart") then
			dayLook[item] = nil
			litNow[item] = nil
		end
	end))
	applyAll(false)
	task.spawn(function()
		local homes = workspace:WaitForChild(World.Runtime.Root):WaitForChild(World.Runtime.Homes)
		table.insert(connections, homes.ChildAdded:Connect(fresh))
	end)
end

function HomeFx.stop()
	if nightConnection then
		nightConnection:Disconnect()
		nightConnection = nil
	end
	for _, connection in connections do
		connection:Disconnect()
	end
	table.clear(connections)
end

return HomeFx
