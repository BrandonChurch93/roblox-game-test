--!strict
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local World = require(Shared.Config.World) :: any
local ClientTestBus = require(script.Parent.ClientTestBus)

local ProxyFx = {}

local BUILD = World.ProxyBuild
local TAG: string = BUILD.LandmarkTag

local present: { [string]: number } = {}
local proxies: { [string]: { Model } } = {}
local hidden: { [Model]: boolean } = {}
local connections: { RBXScriptConnection } = {}

local function setShown(model: Model, shown: boolean)
	if (hidden[model] == true) == not shown then
		return
	end
	hidden[model] = not shown
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") then
			part.LocalTransparencyModifier = if shown then 0 else 1
		end
	end
end

local function refresh(id: string)
	local list = proxies[id]
	if not list then
		return
	end
	local inView = (present[id] or 0) > 0
	for _, model in list do
		setShown(model, not inView)
	end
end

local function idOf(instance: Instance, attribute: string): string?
	local id = instance:GetAttribute(attribute)
	return if type(id) == "string" then id else nil
end

local function addProxy(child: Instance)
	if not child:IsA("Model") or hidden[child] ~= nil then
		return
	end
	local id = idOf(child, "For")
	if not id then
		return
	end
	local list = proxies[id] or {}
	proxies[id] = list
	table.insert(list, child)
	hidden[child] = false
	-- A part that arrives after the proxy was hidden takes the same state.
	table.insert(connections, child.DescendantAdded:Connect(function(part: Instance)
		if part:IsA("BasePart") and hidden[child] then
			part.LocalTransparencyModifier = 1
		end
	end))
	refresh(id)
end

local function landmarkIn(model: Instance)
	local id = idOf(model, "LandmarkId")
	if id then
		present[id] = (present[id] or 0) + 1
		refresh(id)
	end
end

local function landmarkOut(model: Instance)
	local id = idOf(model, "LandmarkId")
	if id then
		present[id] = math.max(0, (present[id] or 0) - 1)
		refresh(id)
	end
end

function ProxyFx.init()
	ClientTestBus.register("proxies", function()
		local shown, off = {}, {}
		for model, isHidden in hidden do
			table.insert(if isHidden then off else shown, model.Name)
		end
		table.sort(shown)
		table.sort(off)
		local landmarks = 0
		for _, count in present do
			landmarks += count
		end
		return { Shown = shown, Hidden = off, Landmarks = landmarks }
	end)
end

function ProxyFx.start()
	for _, model in CollectionService:GetTagged(TAG) do
		landmarkIn(model)
	end
	table.insert(connections, CollectionService:GetInstanceAddedSignal(TAG):Connect(landmarkIn))
	table.insert(connections, CollectionService:GetInstanceRemovedSignal(TAG):Connect(landmarkOut))
	task.spawn(function()
		local folder = workspace:WaitForChild("World"):WaitForChild(BUILD.Folder)
		table.insert(connections, folder.ChildAdded:Connect(addProxy))
		for _, child in folder:GetChildren() do
			addProxy(child)
		end
	end)
end

function ProxyFx.stop()
	for _, connection in connections do
		connection:Disconnect()
	end
	table.clear(connections)
end

return ProxyFx
