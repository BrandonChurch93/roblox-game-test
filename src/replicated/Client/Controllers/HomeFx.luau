--!strict
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local NightPick = require(Shared.NightPick)
local Signal = require(Shared.Signal)
local Config = require(Shared.Config.Lighting) :: any
local Palette = require(Shared.Config.WorldPalette) :: any
local ClientTestBus = require(script.Parent.ClientTestBus)
local WorldFx = require(script.Parent.WorldFx)

local HomeFx = {}

type Look = { Material: Enum.Material, Color: Color3, Transparency: number }

local WINDOW_TAG = "LitWindow"
-- Neon draws brighter than its color, so this deeper tone renders as the kit's warm lit glass under night bloom.
local LIT_COLOR = Color3.fromHex(Palette.WindowLitNeon)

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
	part.Color = if on then LIT_COLOR else look.Color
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
