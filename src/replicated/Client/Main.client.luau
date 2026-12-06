--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

if not game:IsLoaded() then
	game.Loaded:Wait()
end

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local Lifecycle = require(Shared.Lifecycle)
local Log = require(Shared.Log)
local Net = require(Shared.Net)

local TAG = "Client"

local ORDER = {
	"StateController",
	"ClientTestBus",
	"WorldFx",
	"HomeFx",
	"GuardianRenderer",
	"PetRenderer",
	"EggRenderer",
	"CameraController",
	"UIController",
	"InputController",
	"NotificationController",
	"HudController",
	"VehicleController",
	"InteractionController",
	"RevealController",
}

local Controllers = script.Parent:WaitForChild("Controllers")
local StateController = require(Controllers:WaitForChild("StateController") :: any)

StateController.connect()
Log.info(TAG, "First state snapshot received")

local clean = Lifecycle.run(TAG, Controllers, ORDER)
Net.send("ClientBooted")
if clean then
	Log.info(TAG, "Boot complete: %d controllers", #ORDER)
end
