--!strict
-- The city's life on this client: traffic and parked cars, pedestrians, birds, boats, the blimp, flags (step 4 of Phase 11).
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Client = script.Parent.Parent
local Life = Client:WaitForChild("Life")
local LifeCommon = require(Life:WaitForChild("LifeCommon"))
local Traffic = require(Life:WaitForChild("Traffic"))
local Pedestrians = require(Life:WaitForChild("Pedestrians"))
local Wildlife = require(Life:WaitForChild("Wildlife"))
local ClientTestBus = require(script.Parent.ClientTestBus)
local InputController = require(script.Parent.InputController)
local PetRenderer = require(script.Parent.PetRenderer)
local FollowerRenderer = require(script.Parent.FollowerRenderer)

local AmbientLife = {}

local connections: { RBXScriptConnection } = {}
local frameMs = 0

local function otherPets(): number
	local count = 0
	for _ in PetRenderer.rigs() do
		count += 1
	end
	for _ in FollowerRenderer.followers() do
		count += 1
	end
	return count
end

local function refreshExclude()
	local list: { Instance } = { LifeCommon.folder("Pedestrians").Parent :: Instance }
	for _, name in { "Pets", "Followers" } do
		local found = workspace:FindFirstChild(name)
		if found then
			table.insert(list, found)
		end
	end
	for _, player in Players:GetPlayers() do
		if player.Character then
			table.insert(list, player.Character)
		end
	end
	Pedestrians.setProbeExclude(list)
end

local function step(dt: number)
	local started = os.clock()
	LifeCommon.refreshObstacles()
	local now = os.clock()
	Traffic.step(dt, now)
	Pedestrians.step(dt, now)
	Wildlife.step(dt, now)
	frameMs = (os.clock() - started) * 1000
end

function AmbientLife.init()
	LifeCommon.setDevice(function(): string
		return InputController.device()
	end)
	ClientTestBus.register("life", function(arguments)
		if arguments.Share ~= nil then
			LifeCommon.setShare(if arguments.Share == false then nil else arguments.Share)
		end
		return {
			Share = LifeCommon.share(),
			FrameMs = frameMs,
			Traffic = Traffic.report(),
			Pedestrians = Pedestrians.report(),
			Wildlife = Wildlife.report(),
			OtherPets = otherPets(),
		}
	end)
end

function AmbientLife.start()
	Traffic.setup()
	Pedestrians.setup(otherPets)
	Wildlife.setup()
	refreshExclude()
	local function onPlayer(player: Player)
		table.insert(connections, player.CharacterAdded:Connect(refreshExclude))
	end
	for _, player in Players:GetPlayers() do
		onPlayer(player)
	end
	table.insert(connections, Players.PlayerAdded:Connect(onPlayer))
	table.insert(connections, Players.PlayerRemoving:Connect(function()
		task.defer(refreshExclude)
	end))
	table.insert(connections, workspace.ChildAdded:Connect(function(child: Instance)
		if child.Name == "Pets" or child.Name == "Followers" then
			refreshExclude()
		end
	end))
	table.insert(connections, RunService.RenderStepped:Connect(step))
end

function AmbientLife.stop()
	for _, connection in connections do
		connection:Disconnect()
	end
	table.clear(connections)
	Traffic.stop()
	Pedestrians.stop()
	Wildlife.stop()
	LifeCommon.destroy()
end

return AmbientLife
