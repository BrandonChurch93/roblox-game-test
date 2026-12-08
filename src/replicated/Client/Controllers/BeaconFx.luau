--!strict
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local Signal = require(Shared.Signal)
local Config = require(Shared.Config.Lighting) :: any
local ClientTestBus = require(script.Parent.ClientTestBus)
local WorldFx = require(script.Parent.WorldFx)

local BeaconFx = {}

local TAG = "Beacon"
local BEAM = "Beam"

local rest: { [Model]: CFrame } = {}
local connections: { RBXScriptConnection } = {}
local nightConnection: Signal.Connection? = nil
local spin: RBXScriptConnection? = nil

local function beams(model: Model): { Instance }
	local list = {}
	for _, item in model:GetDescendants() do
		if item.Name == BEAM and (item:IsA("BasePart") or item:IsA("Beam")) then
			table.insert(list, item)
		end
	end
	return list
end

local function isShown(item: Instance): boolean
	if item:IsA("Beam") then
		return item.Enabled
	end
	return (item :: BasePart).Transparency < 1
end

local function show(model: Model, on: boolean, instant: boolean)
	for _, item in beams(model) do
		if item:IsA("Beam") then
			item.Enabled = on
			continue
		end
		local part = item :: BasePart
		local goal = if on then Config.Beacon.NightTransparency else 1
		if instant then
			part.Transparency = goal
		else
			TweenService:Create(part, TweenInfo.new(Config.Beacon.FadeSeconds), { Transparency = goal }):Play()
		end
	end
end

local function turn()
	local angle = (os.clock() % Config.Beacon.PeriodSeconds) / Config.Beacon.PeriodSeconds * 2 * math.pi
	for model, pivot in rest do
		if model.Parent then
			model:PivotTo(pivot * CFrame.Angles(0, angle, 0))
		end
	end
end

local function setSpinning(on: boolean)
	if on and not spin then
		spin = RunService.Heartbeat:Connect(turn)
	elseif not on and spin then
		spin:Disconnect()
		spin = nil
	end
end

local function add(item: Instance)
	if not item:IsA("Model") then
		return
	end
	local model = item :: Model
	rest[model] = model:GetPivot()
	show(model, WorldFx.isNight(), true)
end

local function switch(night: boolean)
	for model in rest do
		show(model, night, false)
	end
	if night then
		setSpinning(true)
	else
		-- Keep turning through the fade so the beams do not freeze as they go.
		task.delay(Config.Beacon.FadeSeconds, function()
			if not WorldFx.isNight() then
				setSpinning(false)
			end
		end)
	end
end

function BeaconFx.stats(): { [string]: number }
	local count, shown = 0, 0
	for model in rest do
		count += 1
		for _, item in beams(model) do
			if isShown(item) then
				shown += 1
				break
			end
		end
	end
	return { Beacons = count, Shown = shown, Spinning = if spin then 1 else 0 }
end

function BeaconFx.init()
	ClientTestBus.register("beacons", function()
		return BeaconFx.stats()
	end)
end

function BeaconFx.start()
	for _, item in CollectionService:GetTagged(TAG) do
		add(item)
	end
	table.insert(connections, CollectionService:GetInstanceAddedSignal(TAG):Connect(add))
	table.insert(connections, CollectionService:GetInstanceRemovedSignal(TAG):Connect(function(item: Instance)
		if item:IsA("Model") then
			rest[item :: Model] = nil
		end
	end))
	nightConnection = WorldFx.NightChanged:Connect(switch)
	setSpinning(WorldFx.isNight())
end

function BeaconFx.stop()
	setSpinning(false)
	if nightConnection then
		nightConnection:Disconnect()
		nightConnection = nil
	end
	for _, connection in connections do
		connection:Disconnect()
	end
	table.clear(connections)
	table.clear(rest)
end

return BeaconFx
