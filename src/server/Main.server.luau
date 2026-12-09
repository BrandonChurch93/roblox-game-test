--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local Lifecycle = require(Shared.Lifecycle)
local Log = require(Shared.Log)
local Net = require(Shared.Net)

local TAG = "Server"

local ORDER = {
	"AnalyticsHub",
	"ActorService",
	"StateService",
	"ClockService",
	"PolicyFlags",
	"ZoneService",
	"LiftService",
	"WheelService",
	"EconomyService",
	"SettingsService",
	"AdminService",
	"DataService",
	"PlotService",
	"EggService",
	"SprintService",
	"UpgradeService",
	"GuardianService",
	"PetService",
	"IncubatorService",
	"WeatherService",
	"HomeService",
	"RewardService",
	"VehicleService",
	"SkyRideService",
	"ResidentService",
	"ShowcaseService",
	"RoleService",
	"JobService",
	"CalloutService",
	"RaceService",
	"CityEventService",
	"LeaderboardService",
	"ReactionService",
	"OutfitService",
	"TutorialService",
	"BotService",
	"AdminPanelService",
}

Net.serverInit()
local clean = Lifecycle.run(TAG, script.Parent:WaitForChild("Services"), ORDER)
if clean then
	Log.info(TAG, "Boot complete: %d services", #ORDER)
end
