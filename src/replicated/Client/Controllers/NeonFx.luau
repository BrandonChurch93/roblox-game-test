--!strict
-- Chase bulbs and pixel tiles (Config/FarLots.Neon). Only parts near the camera step; streamed out parts drop out by their tags.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local FarLots = require(Shared.Config.FarLots) :: any
local Palette = require(Shared.Config.WorldPalette) :: any
local ClientTestBus = require(script.Parent.ClientTestBus)

local NeonFx = {}

type Bulb = { index: number, color: Color3, dim: Color3, lit: boolean? }

local NEON = FarLots.Neon

local function lookup(path: string): any
	local value = Palette
	for piece in string.gmatch(path, "[^%.]+") do
		value = value[tonumber(piece) or piece]
	end
	return value
end

local DIM = Color3.fromHex(lookup(NEON.Dim))
local TILE_COLORS: { Color3 } = {}
for _, hex in lookup(NEON.Tiles) do
	table.insert(TILE_COLORS, Color3.fromHex(hex))
end

local bulbs: { [BasePart]: Bulb } = {}
local tiles: { [BasePart]: number } = {}
local connections: { RBXScriptConnection } = {}
local chaseElapsed, tileElapsed = 0, 0
local chaseStep, tileStep = 0, 0
local stepped = { Bulbs = 0, Tiles = 0 }

local function addBulb(instance: Instance)
	if not instance:IsA("BasePart") then
		return
	end
	local index = instance:GetAttribute("Index")
	bulbs[instance] = { index = if type(index) == "number" then index else 0, color = instance.Color, dim = instance.Color:Lerp(DIM, NEON.DimShare) }
end

local function addTile(instance: Instance)
	if not instance:IsA("BasePart") then
		return
	end
	local wave = instance:GetAttribute("Wave")
	tiles[instance] = if type(wave) == "number" then wave else 0
end

local function near(part: BasePart, eye: Vector3): boolean
	return (part.Position - eye).Magnitude <= NEON.RangeStuds
end

local function stepBulbs(eye: Vector3)
	local count = 0
	for part, bulb in bulbs do
		if not near(part, eye) then
			continue
		end
		count += 1
		local lit = (bulb.index + chaseStep) % NEON.ChaseGroups == 0
		if bulb.lit ~= lit then
			bulb.lit = lit
			part.Color = if lit then bulb.color else bulb.dim
			part.Material = if lit then Enum.Material.Neon else Enum.Material.SmoothPlastic
		end
	end
	stepped.Bulbs = count
end

local function stepTiles(eye: Vector3)
	local count = 0
	for part, wave in tiles do
		if near(part, eye) then
			count += 1
			part.Color = TILE_COLORS[(tileStep + wave) % #TILE_COLORS + 1]
		end
	end
	stepped.Tiles = count
end

function NeonFx.init()
	ClientTestBus.register("neon", function()
		local bulbCount, tileCount = 0, 0
		for _ in bulbs do
			bulbCount += 1
		end
		for _ in tiles do
			tileCount += 1
		end
		return { Bulbs = bulbCount, Tiles = tileCount, SteppedBulbs = stepped.Bulbs, SteppedTiles = stepped.Tiles, ChaseStep = chaseStep, TileStep = tileStep }
	end)
end

function NeonFx.start()
	for _, instance in CollectionService:GetTagged(NEON.ChaseTag) do
		addBulb(instance)
	end
	for _, instance in CollectionService:GetTagged(NEON.TileTag) do
		addTile(instance)
	end
	table.insert(connections, CollectionService:GetInstanceAddedSignal(NEON.ChaseTag):Connect(addBulb))
	table.insert(connections, CollectionService:GetInstanceRemovedSignal(NEON.ChaseTag):Connect(function(instance: Instance)
		bulbs[instance :: BasePart] = nil
	end))
	table.insert(connections, CollectionService:GetInstanceAddedSignal(NEON.TileTag):Connect(addTile))
	table.insert(connections, CollectionService:GetInstanceRemovedSignal(NEON.TileTag):Connect(function(instance: Instance)
		tiles[instance :: BasePart] = nil
	end))
	table.insert(connections, RunService.Heartbeat:Connect(function(dt: number)
		local camera = workspace.CurrentCamera
		if not camera then
			return
		end
		chaseElapsed += dt
		tileElapsed += dt
		if chaseElapsed >= NEON.ChaseStepSeconds then
			chaseElapsed = 0
			chaseStep += 1
			stepBulbs(camera.CFrame.Position)
		end
		if tileElapsed >= NEON.TileStepSeconds then
			tileElapsed = 0
			tileStep += 1
			stepTiles(camera.CFrame.Position)
		end
	end))
end

function NeonFx.stop()
	for _, connection in connections do
		connection:Disconnect()
	end
	table.clear(connections)
	table.clear(bulbs)
	table.clear(tiles)
end

return NeonFx
