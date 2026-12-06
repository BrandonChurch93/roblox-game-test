--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local Signal = require(Shared.Signal)
local Types = require(Shared.Types)
local Zones = require(Shared.Zones)
local Balance = require(Shared.Config.Balance) :: any
local Districts = require(Shared.Config.Districts) :: any
local World = require(Shared.Config.World) :: any
local ActorService = require(script.Parent.ActorService)
local StateService = require(script.Parent.StateService)

local ZoneService = {}

type Actor = Types.Actor

local ZONE_PATH = { "Session", "Zone" }
local CHECK_SECONDS: number = 1 / Balance.ZoneCheckHz

local lastZone: { [number]: string } = {}
local elapsed = 0
local heartbeat: RBXScriptConnection? = nil

ZoneService.Changed = Signal.new() :: Signal.Signal<Actor, string, string?>

function ZoneService.zoneAt(position: Vector3, last: string?): string?
	return Zones.resolve(World.Zones, position.X, position.Y, position.Z, last)
end

function ZoneService.zoneOf(actor: Actor): string?
	return lastZone[actor.UserId]
end

function ZoneService.isDistrict(zoneId: string): boolean
	return Districts.ById[zoneId] ~= nil
end

function ZoneService.canEnter(actor: Actor, zoneId: string): boolean
	if not ZoneService.isDistrict(zoneId) then
		return true
	end
	return (actor.Data :: Types.PlayerData).UnlockedDistricts[zoneId] == true
end

function ZoneService.refresh(actor: Actor)
	local position = actor:getPosition()
	if not position then
		return
	end
	local previous = lastZone[actor.UserId]
	local zone = ZoneService.zoneAt(position, previous)
	if zone and zone ~= previous then
		lastZone[actor.UserId] = zone
		StateService.set(actor, ZONE_PATH, zone)
		ZoneService.Changed:Fire(actor, zone, previous)
	end
end

local function step(dt: number)
	elapsed += dt
	if elapsed < CHECK_SECONDS then
		return
	end
	elapsed = 0
	for _, actor in ActorService.all() do
		ZoneService.refresh(actor)
	end
end

function ZoneService.init() end

function ZoneService.start()
	ActorService.Removing:Connect(function(actor: Actor)
		lastZone[actor.UserId] = nil
	end)
	heartbeat = RunService.Heartbeat:Connect(step)
end

function ZoneService.stop()
	if heartbeat then
		heartbeat:Disconnect()
		heartbeat = nil
	end
end

return ZoneService
