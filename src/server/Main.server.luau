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
	"SocialService",
	"EconomyService",
	"SettingsService",
	"AdminService",
	"AntiExploit",
	"StatsService",
	"DataService",
	"PlotService",
	"EggService",
	"SprintService",
	"UpgradeService",
	"GuardianService",
	"PetService",
	"PlaytimeService",
	"IncubatorService",
	"WeatherService",
	"HomeService",
	"RewardService",
	"VehicleService",
	"SkyRideService",
	"TravelService",
	"ResidentService",
	"ShowcaseService",
	"RankService",
	"SeasonService",
	"QuestService",
	"TitleService",
	"MonetizationService",
	"TradeService",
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
