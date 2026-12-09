--!strict
-- The Fast Travel pass (`09-MONETIZATION.md` section 5): from the Map to the station of any district the player has
-- opened. A carrier, a hot egg carrier, a driver and a busy player stay where they are, the same as for Go Home.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local Log = require(Shared.Log)
local Net = require(Shared.Net)
local Types = require(Shared.Types)
local Districts = require(Shared.Config.Districts) :: any
local World = require(Shared.Config.World) :: any
local ActorService = require(script.Parent.ActorService)
local AdminService = require(script.Parent.AdminService)
local AntiExploit = require(script.Parent.AntiExploit)
local EconomyService = require(script.Parent.EconomyService)
local StateService = require(script.Parent.StateService)
local VehicleService = require(script.Parent.VehicleService)
local ZoneService = require(script.Parent.ZoneService)

local TravelService = {}

type Actor = Types.Actor

local TAG = "TravelService"
local PASS = "fast_travel"
local STATION_TAG = "Station"
local ZONE_ATTRIBUTE = "Zone"
local BUSY_PATH = { "Session", "Busy" }

local function stationRow(zone: string): any
	for _, row in World.Stations do
		if row.Zone == zone then
			return row
		end
	end
	return nil
end

local function padOf(zone: string): BasePart?
	for _, part in CollectionService:GetTagged(STATION_TAG) do
		if part:IsA("BasePart") and part:GetAttribute(ZONE_ATTRIBUTE) == zone then
			return part
		end
	end
	return nil
end

-- Why the player may not travel now, as a notice key and its fill, or nil.
function TravelService.block(actor: Actor, zone: string): (string?, { [string]: any }?)
	local onFoot = VehicleService.onFootReason(actor)
	if onFoot then
		return onFoot, nil
	end
	if StateService.get(actor, BUSY_PATH) then
		return "Showcase.GoHomeBusy", nil
	end
	if not ZoneService.canEnter(actor, zone) then
		local district = Districts.ById[zone]
		return "Travel.Locked", { district = if district then district.Name else zone }
	end
	return nil, nil
end

function TravelService.travel(actor: Actor, zone: string): (boolean, string)
	local player = actor.Player
	local character = player and player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not player or not character or not humanoid or not root or humanoid.Health <= 0 then
		return false, Net.Reason.NotReady
	end
	local row = stationRow(zone)
	local pad = padOf(zone)
	if not row or not pad then
		return false, Net.Reason.NotFound
	end
	if not EconomyService.hasPass(actor, PASS) then
		return false, Net.Reason.NotAllowed
	end
	local block, fill = TravelService.block(actor, zone)
	if not block and humanoid.SeatPart ~= nil then
		block = "Vehicle.Driving"
	end
	if block then
		Net.fire("Notice", player, block, fill)
		return false, Net.Reason.NotAllowed
	end
	local top = pad.Position + Vector3.yAxis * (pad.Size.Y / 2 + World.SpawnHeightOffset)
	local flat = (top - root.Position) * Vector3.new(1, 0, 1)
	if flat.Magnitude <= pad.Size.X then
		Net.fire("Notice", player, "Travel.Here")
		return false, Net.Reason.Empty
	end
	local ok, why = pcall(function()
		player:RequestStreamAroundAsync(top)
	end)
	if not ok then
		Log.info(TAG, "Stream request before travel failed: %s", tostring(why))
	end
	if character.Parent == nil or humanoid.Health <= 0 or humanoid.SeatPart ~= nil then
		return false, Net.Reason.NotReady
	end
	local look = pad.CFrame.LookVector * Vector3.new(1, 0, 1)
	AntiExploit.pivot(character, CFrame.lookAt(top, top + (if look.Magnitude > 1e-3 then look.Unit else Vector3.xAxis)))
	character:SetAttribute(World.Runtime.ArrivedAttribute, workspace:GetServerTimeNow())
	Net.fire("Notice", player, "Travel.Arrived", { station = row.Name })
	return true, Net.Reason.Ok
end

function TravelService.init()
	AdminService.register("fastTravel", function(arguments, caller)
		local actor = AdminService.target(arguments, caller)
		local ok, reason = TravelService.travel(actor, tostring(arguments.Zone))
		return { Ok = ok, Reason = reason }
	end)
end

function TravelService.start()
	Net.on("FastTravel", function(player: Player, zone: string)
		local actor = ActorService.get(player)
		if not actor or not actor.Data then
			return false, Net.Reason.NotReady
		end
		return TravelService.travel(actor, zone)
	end)
end

return TravelService
