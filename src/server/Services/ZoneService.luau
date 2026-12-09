--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local Net = require(Shared.Net)
local Signal = require(Shared.Signal)
local SpeedGates = require(Shared.SpeedGates)
local Types = require(Shared.Types)
local Zones = require(Shared.Zones)
local Balance = require(Shared.Config.Balance) :: any
local Districts = require(Shared.Config.Districts) :: any
local Physics = require(Shared.Config.VehiclePhysics) :: any
local World = require(Shared.Config.World) :: any
local ActorService = require(script.Parent.ActorService)
local AntiExploit = require(script.Parent.AntiExploit)
local StateService = require(script.Parent.StateService)

local ZoneService = {}

type Actor = Types.Actor
-- Moves a turned back player who is in a car; returns true when it moved them.
export type Mover = (actor: Actor, spot: Vector3, facing: Vector3) -> boolean

local ZONE_PATH = { "Session", "Zone" }
local CHECK_SECONDS: number = 1 / Balance.ZoneCheckHz
local GATES = World.GateBuild

local lastZone: { [number]: string } = {}
local spots: { [string]: { Position: Vector3, Facing: Vector3 } } = {}
local mover: Mover? = nil
local elapsed = 0
local heartbeat: RBXScriptConnection? = nil

ZoneService.Changed = Signal.new() :: Signal.Signal<Actor, string, string?>
ZoneService.TurnedBack = Signal.new() :: Signal.Signal<Actor, string>

local groundParams = RaycastParams.new()
groundParams.FilterType = Enum.RaycastFilterType.Exclude
groundParams.CollisionGroup = Physics.CollisionGroups.Vehicles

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

function ZoneService.setMover(fn: Mover)
	mover = fn
end

-- The ground outside a district's gate, `ReturnStuds` out on the side away from the district, and the way out from it.
-- A gate faces into its district; on a bridge neither side lies in a zone, so the side comes from the facing, not the zones.
function ZoneService.gateSpot(district: string): (Vector3?, Vector3?)
	local cached = spots[district]
	if cached then
		return cached.Position, cached.Facing
	end
	local gate = SpeedGates.gateOf(district)
	if not gate then
		return nil, nil
	end
	local root = workspace:FindFirstChild(World.Runtime.Root)
	groundParams.FilterDescendantsInstances = if root then { root } else {}
	local angle = math.rad(gate.FacingDeg)
	local facing = -Vector3.new(math.sin(angle), 0, -math.cos(angle))
	local probe = Vector3.new(gate.Position[1], World.GroundY + GATES.ReturnProbeStuds, gate.Position[2]) + facing * GATES.ReturnStuds
	local hit = workspace:Raycast(probe, Vector3.new(0, -2 * GATES.ReturnProbeStuds, 0), groundParams)
	if not hit then
		return nil, nil
	end
	spots[district] = { Position = hit.Position, Facing = facing }
	return hit.Position, facing
end

-- For a district whose zone is not beside its gate (Cloud Garden), the service that guards it names the spot.
function ZoneService.setGateSpot(district: string, position: Vector3, facing: Vector3)
	spots[district] = { Position = position, Facing = facing }
end

function ZoneService.turnBack(actor: Actor, district: string): boolean
	local spot, facing = ZoneService.gateSpot(district)
	local player = actor.Player
	if not spot or not facing or not player then
		return false
	end
	if not (mover and mover(actor, spot, facing)) then
		local character = player.Character
		if not character then
			return false
		end
		local at = spot + Vector3.yAxis * GATES.ReturnLiftStuds
		AntiExploit.pivot(character, CFrame.lookAt(at, at + facing))
	end
	local row = Districts.ById[district]
	if row.MinRank > 0 then
		Net.fire("Notice", player, "Gate.TurnedBackRank", { district = row.Name, speed = row.MinCarSpeed, rank = row.MinRank })
	else
		Net.fire("Notice", player, "Gate.TurnedBack", { district = row.Name, speed = row.MinCarSpeed })
	end
	ZoneService.TurnedBack:Fire(actor, district)
	return true
end

function ZoneService.refresh(actor: Actor)
	local position = actor:getPosition()
	if not position then
		return
	end
	local previous = lastZone[actor.UserId]
	local zone = ZoneService.zoneAt(position, previous)
	if not zone or zone == previous then
		return
	end
	if actor.Player and actor.Data and not ZoneService.canEnter(actor, zone) and ZoneService.turnBack(actor, zone) then
		return
	end
	lastZone[actor.UserId] = zone
	StateService.set(actor, ZONE_PATH, zone)
	ZoneService.Changed:Fire(actor, zone, previous)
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
