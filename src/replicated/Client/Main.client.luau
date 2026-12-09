--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Loading = require(script.Parent:WaitForChild("UI"):WaitForChild("Loading") :: any)
local loading = Loading.show()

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
	"ServerNoticeController",
	"ClientTestBus",
	"WorldFx",
	"WeatherFx",
	"BeaconFx",
	"HomeFx",
	"NeonFx",
	"LavaFx",
	"ProxyFx",
	"GuardianRenderer",
	"ResidentRenderer",
	"RoleTagController",
	"PetRenderer",
	"FollowerRenderer",
	"EggRenderer",
	"AmbientLife",
	"CameraController",
	"UIController",
	"InputController",
	"NotificationController",
	"HudController",
	"VehicleController",
	"SkyRideController",
	"CarFx",
	"GateController",
	"ShowroomController",
	"ShowcaseController",
	"JobController",
	"CalloutFx",
	"EventFx",
	"RivalRenderer",
	"RaceController",
	"ReactionController",
	"InteractionController",
	"GymController",
	"RevealController",
	"TutorialController",
	"SoundController",
	"FxController",
	"GoalController",
	"MinimapController",
	"TradeController",
	"PhotoController",
	"NewsController",
	"ShopController",
	"AdminTools",
}

local Controllers = script.Parent:WaitForChild("Controllers")
local StateController = require(Controllers:WaitForChild("StateController") :: any)

StateController.connect()
Log.info(TAG, "First state snapshot received")

local clean = Lifecycle.run(TAG, Controllers, ORDER)
Net.send("ClientBooted")
task.spawn(Loading.hide, loading)
if clean then
	Log.info(TAG, "Boot complete: %d controllers", #ORDER)
end
