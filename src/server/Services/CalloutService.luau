--!strict
local CollectionService = game:GetService("CollectionService")
local PathfindingService = game:GetService("PathfindingService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local Copy = require(Shared.Copy)
local Formulas = require(Shared.Formulas)
local LiveConfig = require(Shared.LiveConfig)
local Log = require(Shared.Log)
local Net = require(Shared.Net)
local PlotFrame = require(Shared.PlotFrame)
local Types = require(Shared.Types)
local Callouts = require(Shared.Config.Callouts) :: any
local Districts = require(Shared.Config.Districts) :: any
local JobRules = require(Shared.Config.JobRules) :: any
local Pets = require(Shared.Config.Pets) :: any
local Roles = require(Shared.Config.Roles) :: any
local Showcase = require(Shared.Config.Showcase) :: any
local Text = require(Shared.Config.Text) :: any
local World = require(Shared.Config.World) :: any
local ActorService = require(script.Parent.ActorService)
local AdminService = require(script.Parent.AdminService)
local AnalyticsHub = require(script.Parent.AnalyticsHub)
local ClockService = require(script.Parent.ClockService)
local EconomyService = require(script.Parent.EconomyService)
local EggService = require(script.Parent.EggService)
local JobService = require(script.Parent.JobService)
local PlotService = require(script.Parent.PlotService)
local ResidentService = require(script.Parent.ResidentService)
local RoleService = require(script.Parent.RoleService)
local ShowcaseService = require(script.Parent.ShowcaseService)
local StateService = require(script.Parent.StateService)
local StatsService = require(script.Parent.StatsService)
local VehicleService = require(script.Parent.VehicleService)

local CalloutService = {}

type Actor = Types.Actor
type Point = { Id: string, Position: Vector3, CFrame: CFrame, Zone: string?, Challenge: string?, Prop: string? }
type Flame = { Root: BasePart, Heat: number, LastSpray: number }
type Path = { Vector3 }
type Call = {
	Kind: string,
	Phase: string,
	StartedAt: number,
	EndsAt: number?,
	Plot: number?,
	PointId: string?,
	Place: string,
	Resident: string?,
	Anchor: CFrame,
	Model: Model?,
	-- fire
	Flames: { Flame }?,
	Removed: { [number]: number }?,
	Sprayers: { [number]: number }?,
	BellUntil: number?,
	-- sneak
	Root: BasePart?,
	Slot: number?,
	Gate: Vector3?,
	Route: { Path }?,
	Leg: number?,
	Along: number?,
	Speed: number?,
	PhaseUntil: number?,
	Carrying: boolean?,
	Holding: boolean?,
	PetId: string?,
	Leaving: boolean?,
	-- lost pet
	Look: string?,
	Spot: Point?,
	Circle: Vector3?,
	Carrier: number?,
}
type Target = { Kind: string, Plot: number?, PointId: string?, Slot: number?, Spot: Point? }
type Countdown = { Left: number, State: string?, Retry: string? }

local TAG = "CalloutService"
local CALLS_WORLD = "Calls"
local BENCH_WORLD = "CallBench"
local STREAK_PATH = { "Session", "CallStreak" }
local CALLS_FOLDER = "Calls"
local LOST_PET_ID = "lost_pet"
local FIRE_ENGINE = "fire_engine"
local TICK_SECONDS: number = 1 / Callouts.TickHz
local KINDS = Callouts.Kinds
local SNEAK = KINDS.sneak
local FIRE = KINDS.fire
local LOST = KINDS.lost_pet
local HEAT_STEP = 0.02

local calls: { [string]: Call } = {}
local countdowns: { [string]: Countdown } = {}
local streaks: { [number]: number } = {}
local bench: { { Seat: number, Until: number, Since: number } } = {}
local pathCache: { [string]: Path | false } = {}
local busyChecks: { (actor: Actor) -> boolean } = {}
local cityEventCheck: (() -> boolean)? = nil
local lastFireTarget: string? = nil
local lastBounce: { [number]: number } = {}
local publishedHeat: { number } = {}
local connections: { RBXScriptConnection } = {}
local random = Random.new()
local startedAt = 0
local lastClock = 0
local accumulated = 0

local function data(actor: Actor): Types.PlayerData
	return actor.Data :: Types.PlayerData
end

local function notify(actor: Actor, key: string, values: { [string]: any }?)
	if actor.Player then
		Net.fire("Notice", actor.Player, key, values or {})
	end
end

-- The player the line is about already has the result toast; the feed line would say it twice.
local function feed(key: string, values: { [string]: any }, except: Actor?)
	for _, player in Players:GetPlayers() do
		if not (except and except.Player == player) then
			Net.fire("Feed", player, key, values)
		end
	end
end

local function nameOf(actor: Actor): string
	return if actor.Player then actor.Player.DisplayName else actor.Name
end

local function flat(a: Vector3, b: Vector3): number
	return Vector2.new(a.X - b.X, a.Z - b.Z).Magnitude
end

local function runtimeFolder(): Instance
	local root = workspace:FindFirstChild(World.Runtime.Root)
	if not root then
		root = Instance.new("Folder")
		root.Name = World.Runtime.Root
		root.Parent = workspace
	end
	local folder = (root :: Instance):FindFirstChild(CALLS_FOLDER)
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = CALLS_FOLDER
		folder.Parent = root
	end
	return folder :: Instance
end

local function groundAt(position: Vector3): Vector3
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local runtime = workspace:FindFirstChild(World.Runtime.Root)
	local skip: { Instance } = {}
	if runtime then
		table.insert(skip, runtime)
	end
	for _, player in Players:GetPlayers() do
		if player.Character then
			table.insert(skip, player.Character)
		end
	end
	params.FilterDescendantsInstances = skip
	local hit = workspace:Raycast(position + Vector3.new(0, 20, 0), Vector3.new(0, -60, 0), params)
	return if hit then hit.Position else position
end

local function tagged(tag: string): { Point }
	local list: { Point } = {}
	for _, part in CollectionService:GetTagged(tag) do
		if part:IsA("BasePart") then
			local id = part:GetAttribute("Id")
			local zone = part:GetAttribute("Zone")
			local challenge = part:GetAttribute("Challenge")
			local prop = part:GetAttribute("Prop")
			table.insert(list, {
				Id = if type(id) == "string" then id else part:GetFullName(),
				Position = part.Position,
				CFrame = part.CFrame,
				Zone = if type(zone) == "string" then zone else nil,
				Challenge = if type(challenge) == "string" then challenge else nil,
				Prop = if type(prop) == "string" then prop else nil,
			})
		end
	end
	table.sort(list, function(a, b)
		return a.Id < b.Id
	end)
	return list
end

local function landmarkName(id: string): string
	for _, row in World.Landmarks do
		if row.Id == id then
			return row.Name
		end
	end
	return id
end

local function plotPoint(plot: number, across: number, along: number): Vector3
	return PlotFrame.point(World.Plots[plot], World.GroundY, across, along)
end

local function gateOf(plot: number): Vector3
	local gate = World.PlotLayout.FrontGate
	return plotPoint(plot, gate[1], gate[2])
end

-- A plot is a call target only while a settled resident lives there: never a player's plot.
local function residentPlot(plot: number): boolean
	return PlotService.ownerOf(plot) == nil and ResidentService.at(plot) ~= nil
end

local function residentPlots(): { number }
	local list = {}
	for plot = 1, #World.Plots do
		if residentPlot(plot) then
			table.insert(list, plot)
		end
	end
	return list
end

local function clearOfPlayers(position: Vector3, cars: boolean): boolean
	local clear: number = Callouts.SpawnClearStuds
	for _, actor in ActorService.all() do
		local at = actor:getPosition()
		if at and flat(at, position) < clear then
			return false
		end
		if cars then
			local car = VehicleService.carOf(actor)
			if car and car.Chassis.Parent and flat(car.Chassis.Position, position) < clear then
				return false
			end
		end
	end
	return true
end

local function pick<X>(list: { X }): X?
	if #list == 0 then
		return nil
	end
	return list[random:NextInteger(1, #list)]
end

--------------------------------------------------------------------------------
-- Holders, streaks, pay
--------------------------------------------------------------------------------

local function isHolder(actor: Actor, kind: string): boolean
	return actor.Data ~= nil and RoleService.get(actor) == KINDS[kind].Role
end

local function isFree(actor: Actor): boolean
	if JobService.inJob(actor) or ShowcaseService.isCarrier(actor) or EggService.isHotCarrier(actor) then
		return false
	end
	for _, check in busyChecks do
		if check(actor) then
			return false
		end
	end
	return true
end

local function holders(kind: string): { Actor }
	local list = {}
	for _, actor in ActorService.all() do
		if isHolder(actor, kind) then
			table.insert(list, actor)
		end
	end
	return list
end

local function kindState(kind: string): string
	local list = holders(kind)
	if #list == 0 then
		return "unstaffed"
	end
	for _, actor in list do
		if isFree(actor) then
			return "on_duty"
		end
	end
	return "busy"
end

local function streakOf(actor: Actor): number
	return streaks[actor.UserId] or 0
end

local function setStreak(actor: Actor, value: number)
	streaks[actor.UserId] = value
	if actor.Data then
		StateService.set(actor, STREAK_PATH, value)
	end
end

local function payCall(actor: Actor, kind: string, seconds: number, helper: boolean): number
	local reach = data(actor).Reach
	local mult = EconomyService.multiplier(actor)
	local amount = if helper
		then Formulas.callHelperPay(kind, reach, mult)
		else Formulas.callPay(kind, reach, Formulas.callSpeedBonus(kind, seconds), Formulas.callStreakBonus(streakOf(actor)), mult)
	local cash = math.floor(amount + 0.5)
	EconomyService.add(actor, "Cash", cash, "call_" .. kind, kind)
	return cash
end

local function credit(actor: Actor, kind: string, cash: number, resultKey: string, values: { [string]: any })
	setStreak(actor, streakOf(actor) + 1)
	StatsService.add(actor, KINDS[kind].Stat)
	RoleService.count(actor, KINDS[kind].Stat)
	StatsService.add(actor, "calls_done")
	values.amount = cash
	notify(actor, resultKey, values)
end

--------------------------------------------------------------------------------
-- World state
--------------------------------------------------------------------------------

local function vector(position: Vector3): { number }
	return { position.X, position.Y, position.Z }
end

local function publish(call: Call)
	local row: { [string]: any } = {
		Kind = call.Kind,
		Phase = call.Phase,
		StartedAt = call.StartedAt,
		EndsAt = call.EndsAt,
		Plot = call.Plot,
		Point = call.PointId,
		Place = call.Place,
		Resident = call.Resident,
		Anchor = vector(call.Anchor.Position),
	}
	if call.Flames then
		local heat = {}
		for index, flame in call.Flames do
			heat[index] = flame.Heat
			publishedHeat[index] = flame.Heat
		end
		row.Heat = heat
		local sprayers = {}
		for userId, index in call.Sprayers or {} do
			sprayers[tostring(userId)] = index
		end
		row.Sprayers = sprayers
		row.BellUntil = call.BellUntil
	end
	if call.Kind == "sneak" then
		row.Slot = call.Slot
		row.Pet = if call.Carrying then call.PetId else nil
		row.Gate = if call.Gate then vector(call.Gate) else nil
		row.Channel = if call.Phase == "grab" then call.PhaseUntil else nil
	end
	if call.Kind == LOST_PET_ID then
		local hidden = call.Phase == "search"
		row.Look = call.Look
		row.Anchor = if hidden and call.Circle then vector(call.Circle) else row.Anchor
		row.Spot = if call.Spot and not hidden then vector(call.Spot.Position) else nil
		row.Challenge = if call.Spot and not hidden then call.Spot.Challenge else nil
		row.Circle = if call.Circle then { call.Circle.X, call.Circle.Z, LOST.SearchRadiusStuds } else nil
		row.Carrier = call.Carrier
		row.Gate = if call.Plot then vector(gateOf(call.Plot)) else nil
	end
	StateService.setWorld({ CALLS_WORLD, call.Kind }, row)
end

local function publishBench()
	local rows = {}
	for _, sitter in bench do
		table.insert(rows, { Seat = sitter.Seat, Until = sitter.Until })
	end
	StateService.setWorld({ BENCH_WORLD }, rows)
end

local function rootPart(name: string, at: Vector3): BasePart
	local part = Instance.new("Part")
	part.Name = name
	part.Size = Vector3.new(2, 1, 2)
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Transparency = 1
	part.CastShadow = false
	part.CFrame = CFrame.new(at)
	return part
end

--------------------------------------------------------------------------------
-- Ending a call
--------------------------------------------------------------------------------

local function sitOnBench()
	local seats: number = SNEAK.BenchSeats
	local now = ClockService.now()
	if #bench >= seats then
		table.sort(bench, function(a, b)
			return a.Since < b.Since
		end)
		table.remove(bench, 1)
	end
	local taken: { [number]: boolean } = {}
	for _, sitter in bench do
		taken[sitter.Seat] = true
	end
	for seat = 1, seats do
		if not taken[seat] then
			table.insert(bench, { Seat = seat, Until = now + SNEAK.TimeOutSeconds, Since = now })
			break
		end
	end
	publishBench()
end

local function finish(call: Call, outcome: string)
	if calls[call.Kind] ~= call then
		return
	end
	calls[call.Kind] = nil
	if call.Kind == "sneak" and call.Plot then
		if call.Holding then
			ResidentService.releaseGate(call.Plot, TAG)
		end
		if call.Carrying and call.Slot and outcome ~= "missed" then
			ResidentService.setAway(call.Plot, call.Slot, false)
		end
	end
	if call.Model then
		call.Model:Destroy()
	end
	if call.Root then
		call.Root:Destroy()
	end
	table.clear(publishedHeat)
	StateService.setWorld({ CALLS_WORLD, call.Kind }, nil)
	local countdown = countdowns[call.Kind]
	local hasHolder = #holders(call.Kind) > 0
	local range = Formulas.calloutGapRange(#ActorService.all(), hasHolder)
	countdown.Left = random:NextNumber(range[1], range[2])
	countdown.Retry = nil
	if outcome == "missed" then
		for _, actor in holders(call.Kind) do
			setStreak(actor, 0)
		end
	end
	local someone = ActorService.firstPlayer()
	if someone and outcome ~= "cancelled" then
		AnalyticsHub.custom(someone, if outcome == "done" then "call_done" else "call_missed", nil, { call.Kind })
	end
	Log.info(TAG, "%s call %s", call.Kind, outcome)
end

local function missed(call: Call, resultKey: string, values: { [string]: any }?)
	for _, actor in holders(call.Kind) do
		notify(actor, resultKey, values)
	end
	finish(call, "missed")
end

--------------------------------------------------------------------------------
-- Fire
--------------------------------------------------------------------------------

local function fireAnchor(target: Target): CFrame?
	if target.Plot then
		local spot = World.PlotLayout.FireSpot
		local at = plotPoint(target.Plot, spot[1], spot[2])
		local ahead = plotPoint(target.Plot, spot[1], spot[2] + 1)
		return CFrame.lookAt(at, Vector3.new(ahead.X, at.Y, ahead.Z))
	end
	for _, point in tagged("FirePoint") do
		if point.Id == target.PointId then
			return point.CFrame
		end
	end
	return nil
end

local function pickFire(): Target?
	local plots: { Target } = {}
	for _, plot in residentPlots() do
		local key = "plot:" .. plot
		local spot = World.PlotLayout.FireSpot
		if key ~= lastFireTarget and clearOfPlayers(plotPoint(plot, spot[1], spot[2]), true) then
			table.insert(plots, { Kind = "fire", Plot = plot })
		end
	end
	local points: { Target } = {}
	for _, point in tagged("FirePoint") do
		if point.Id ~= lastFireTarget and clearOfPlayers(point.Position, true) then
			table.insert(points, { Kind = "fire", PointId = point.Id })
		end
	end
	local first, second = points, plots
	if random:NextNumber() < FIRE.ResidentShare then
		first, second = plots, points
	end
	return pick(if #first > 0 then first else second)
end

local function propFor(name: string): Model?
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local props = assets and assets:FindFirstChild("Props")
	local template = props and props:FindFirstChild(name)
	return if template and template:IsA("Model") then template:Clone() else nil
end

local function startFire(target: Target): Call?
	local anchor = fireAnchor(target)
	if not anchor then
		return nil
	end
	local now = ClockService.now()
	local model = Instance.new("Model")
	model.Name = "Fire"
	model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	model:SetAttribute("Kind", "fire")
	local count = random:NextInteger(FIRE.Flames[1], FIRE.Flames[2])
	local flames: { Flame } = {}
	for index = 1, count do
		local offset = FIRE.FlameOffsets[index]
		local at = groundAt((anchor * CFrame.new(offset[1], 0, -offset[2])).Position)
		local root = rootPart("Flame", at)
		root:SetAttribute("Index", index)
		root.Parent = model
		if index == 1 then
			model.PrimaryPart = root
		end
		table.insert(flames, { Root = root, Heat = 1, LastSpray = now })
	end
	local propName: string = if target.Plot then FIRE.PlotProp else "crates"
	if target.PointId then
		for _, point in tagged("FirePoint") do
			if point.Id == target.PointId and point.Prop then
				propName = point.Prop
			end
		end
	end
	local prop = propFor(propName)
	if prop then
		prop.Name = "Prop"
		prop:PivotTo(CFrame.new(groundAt(anchor.Position)) * anchor.Rotation)
		prop.Parent = model
		local seat = prop:FindFirstChild("FlameSeat", true)
		if seat and seat:IsA("Attachment") then
			flames[1].Root.CFrame = CFrame.new(seat.WorldPosition)
		end
	end
	model:SetAttribute("Prop", propName)
	model.Parent = runtimeFolder()
	local resident = if target.Plot then ResidentService.at(target.Plot) else nil
	local place: string
	if target.Plot and resident then
		place = Copy.named(Text.Calls.Place.Home, { resident = resident.Name })
	else
		local pointLandmark = ""
		for _, row in World.Callouts.FirePoints do
			if row.Id == target.PointId then
				pointLandmark = row.Landmark
			end
		end
		place = landmarkName(pointLandmark)
	end
	local call: Call = {
		Kind = "fire",
		Phase = "burning",
		StartedAt = now,
		EndsAt = now + FIRE.WindowSeconds,
		Plot = target.Plot,
		PointId = target.PointId,
		Place = place,
		Resident = if resident then resident.Name else nil,
		Anchor = anchor,
		Model = model,
		Flames = flames,
		Removed = {},
		Sprayers = {},
		BellUntil = now + FIRE.BellSeconds,
	}
	lastFireTarget = if target.Plot then "plot:" .. target.Plot else target.PointId
	if target.Plot then
		ResidentService.summon(target.Plot, "wave", FIRE.WindowSeconds)
	end
	return call
end

local function litFlameNear(call: Call, at: Vector3, range: number): number?
	local best: number? = nil
	local bestDistance = range
	for index, flame in call.Flames or {} do
		if flame.Heat > 0 then
			local distance = (flame.Root.Position - at).Magnitude
			if distance <= bestDistance then
				best, bestDistance = index, distance
			end
		end
	end
	return best
end

local function seated(actor: Actor): boolean
	local player = actor.Player
	local humanoid = player and player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	return humanoid ~= nil and humanoid.SeatPart ~= nil
end

-- The order a refusal is told in: role, then busy, then distance.
local function sprayRefusal(actor: Actor): (string?, string?)
	if RoleService.get(actor) ~= FIRE.Role then
		return Net.Reason.NotAllowed, "Calls.Reasons.NotFirefighter"
	end
	if not isFree(actor) or seated(actor) or VehicleService.isDriving(actor) then
		return Net.Reason.Busy, "Calls.Reasons.Busy"
	end
	local call = calls.fire
	local at = actor:getPosition()
	if not call or not at or not litFlameNear(call, at, FIRE.HoseRangeStuds) then
		return Net.Reason.TooFar, "Calls.Reasons.TooFar"
	end
	return nil, nil
end

local function engineNear(actor: Actor): boolean
	local car = VehicleService.carOf(actor)
	local at = actor:getPosition()
	return car ~= nil and car.Id == FIRE_ENGINE and at ~= nil and car.Chassis.Parent ~= nil
		and (car.Chassis.Position - at).Magnitude <= FIRE.EngineRangeStuds
end

local function bounce(call: Call, now: number)
	for _, actor in ActorService.all() do
		local character = actor.Player and actor.Player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if root and root:IsA("BasePart") and (lastBounce[actor.UserId] or 0) <= now then
			for _, flame in call.Flames or {} do
				if flame.Heat > 0 and flat(root.Position, flame.Root.Position) <= FIRE.TouchStuds * math.max(flame.Heat, FIRE.FlameMinScale) then
					local away = Vector3.new(root.Position.X - flame.Root.Position.X, 0, root.Position.Z - flame.Root.Position.Z)
					local push = if away.Magnitude > 1e-3 then away.Unit else Vector3.new(1, 0, 0)
					root.CFrame += push * FIRE.BounceStuds
					lastBounce[actor.UserId] = now + FIRE.BounceCooldownSeconds
					break
				end
			end
		end
	end
end

local function fireStep(call: Call, now: number, dt: number)
	if call.Phase == "out" then
		if now >= (call.PhaseUntil or now) then
			finish(call, "done")
		end
		return
	end
	local flames = call.Flames :: { Flame }
	local removed = call.Removed :: { [number]: number }
	local sprayers = call.Sprayers :: { [number]: number }
	local changed = false
	for userId in sprayers do
		local actor = ActorService.byUserId(userId)
		local at = actor and actor:getPosition()
		local index = actor and at and not sprayRefusal(actor) and litFlameNear(call, at, FIRE.HoseRangeStuds)
		if not actor or not index then
			sprayers[userId] = nil
			changed = true
		else
			local flame = flames[index :: number]
			local mult = if engineNear(actor :: Actor) then 1 + Roles.ById[FIRE.Role].Perks.EngineSprayBonus else 1
			local loss = math.min(flame.Heat, dt / FIRE.FlameSeconds * mult)
			flame.Heat -= loss
			if flame.Heat <= 1e-6 then
				flame.Heat = 0
			end
			flame.LastSpray = now
			removed[userId] = (removed[userId] or 0) + loss
			if sprayers[userId] ~= index then
				sprayers[userId] = index :: number
				changed = true
			end
		end
	end
	local lit = 0
	for index, flame in flames do
		if flame.Heat > 0 then
			if now - flame.LastSpray >= FIRE.RegrowDelaySeconds then
				flame.Heat = math.min(1, flame.Heat + FIRE.RegrowPerSecond * dt)
			end
			lit += 1
		end
		if math.abs(flame.Heat - (publishedHeat[index] or -1)) >= HEAT_STEP or (flame.Heat == 0) ~= (publishedHeat[index] == 0) then
			changed = true
		end
	end
	bounce(call, now)
	if lit == 0 then
		local seconds = now - call.StartedAt
		local total = 0
		for _, amount in removed do
			total += amount
		end
		local finisher: Actor? = nil
		for userId, amount in removed do
			local actor = ActorService.byUserId(userId)
			if actor and actor.Data and total > 0 and amount / total >= FIRE.MinShare and isHolder(actor, "fire") and isFree(actor) then
				local cash = payCall(actor, "fire", seconds, false)
				credit(actor, "fire", cash, "Calls.Result.FireOut", {})
				finisher = finisher or actor
			end
		end
		if call.Plot then
			ResidentService.summon(call.Plot, "catch", Showcase.Life.CelebrateSeconds)
		end
		if finisher then
			feed("Calls.Notice.FireOut", { player = nameOf(finisher), place = call.Place }, finisher)
		end
		-- Held a beat so clients see the last flame go out and play the steam ring before the call clears.
		call.Phase = "out"
		call.PhaseUntil = now + FIRE.OutSeconds
		table.clear(sprayers)
		publish(call)
		return
	end
	if call.EndsAt and now >= call.EndsAt then
		missed(call, "Calls.Result.FireGone")
		return
	end
	if changed then
		publish(call)
	end
end

--------------------------------------------------------------------------------
-- Sneak
--------------------------------------------------------------------------------

local function sneakPoints(): { Point }
	local byId: { [string]: Point } = {}
	for _, point in tagged("SneakPoint") do
		byId[point.Id] = point
	end
	local list: { Point } = {}
	for _, row in World.Callouts.SneakPoints do
		local point = byId[row.Id]
		if point then
			table.insert(list, point)
		end
	end
	return list
end

local function standsWithPets(plot: number): { number }
	local resident = ResidentService.at(plot)
	local list = {}
	if resident then
		for slot = 1, resident.Stands do
			if ResidentService.pet(plot, slot) and ShowcaseService.standPosition(plot, slot) then
				table.insert(list, slot)
			end
		end
	end
	return list
end

local function sneakEnds(plot: number): (Point?, Point?)
	local gate = gateOf(plot)
	local points = sneakPoints()
	local start: Point? = nil
	local startDistance = math.huge
	for _, point in points do
		local distance = flat(point.Position, gate)
		if distance < startDistance and clearOfPlayers(point.Position, false) then
			start, startDistance = point, distance
		end
	end
	if not start then
		return nil, nil
	end
	local exit: Point? = nil
	local exitDistance = math.huge
	for _, point in points do
		local distance = flat(point.Position, gate)
		if point.Id ~= (start :: Point).Id and distance < exitDistance then
			exit, exitDistance = point, distance
		end
	end
	return start, exit
end

local function pickSneak(): Target?
	local plots: { number } = {}
	for _, plot in residentPlots() do
		if #standsWithPets(plot) > 0 then
			table.insert(plots, plot)
		end
	end
	local plot = pick(plots)
	if not plot then
		return nil
	end
	local slot = pick(standsWithPets(plot))
	return { Kind = "sneak", Plot = plot, Slot = slot }
end

-- Paths are cached per pair; one with a jump in it counts as no path, since a Sneak glides.
local function pathBetween(key: string, from: Vector3, to: Vector3): Path?
	local cached = pathCache[key]
	if cached ~= nil then
		return if cached then cached else nil
	end
	local agent = Callouts.PathAgent
	local path = PathfindingService:CreatePath({ AgentRadius = agent.RadiusStuds, AgentHeight = agent.HeightStuds, AgentCanJump = agent.CanJump })
	local ok = pcall(function()
		path:ComputeAsync(from, to)
	end)
	if not ok or path.Status ~= Enum.PathStatus.Success then
		pathCache[key] = false
		Log.warn(TAG, "no Sneak path for %s", key)
		return nil
	end
	local points: Path = {}
	for _, waypoint in path:GetWaypoints() do
		if waypoint.Action == Enum.PathWaypointAction.Jump then
			pathCache[key] = false
			Log.warn(TAG, "Sneak path %s needs a jump", key)
			return nil
		end
		table.insert(points, waypoint.Position)
	end
	pathCache[key] = points
	return points
end

local function sneakRoute(plot: number, slot: number, start: Point, exit: Point): { Path }?
	local gate = gateOf(plot)
	local stand = ShowcaseService.standPosition(plot, slot)
	if not stand then
		return nil
	end
	-- It stops on the gate side of the stand, so it reaches the pet without walking onto the stand.
	local towardGate = Vector3.new(gate.X - stand.X, 0, gate.Z - stand.Z)
	local besideStand = groundAt(stand + (if towardGate.Magnitude > 1e-3 then towardGate.Unit else Vector3.zero) * SNEAK.StandOffsetStuds)
	-- It waits on the pavement in front of the gate, not inside the closed gate leaves.
	local front = World.PlotLayout.FrontGate
	local outside = groundAt(plotPoint(plot, front[1], front[2] - SNEAK.WaitOutsideStuds))
	local legs = {
		pathBetween(`{start.Id}>front{plot}`, start.Position, outside),
		pathBetween(`gate{plot}>stand{plot}.{slot}`, gate, besideStand),
		pathBetween(`stand{plot}.{slot}>gate{plot}`, besideStand, gate),
		pathBetween(`front{plot}>{exit.Id}`, outside, exit.Position),
	}
	for index = 1, 4 do
		if not legs[index] then
			return nil
		end
	end
	local inward: Path = { outside }
	table.move(legs[2] :: Path, 1, #(legs[2] :: Path), 2, inward)
	legs[2] = inward
	return legs :: { Path }
end

local function setPhase(call: Call, phase: string, speed: number?)
	call.Phase = phase
	if speed then
		call.Speed = speed
	end
	if call.Root then
		call.Root:SetAttribute("Phase", phase)
	end
	publish(call)
end

local function startLeg(call: Call, leg: number, speed: number)
	call.Leg = leg
	call.Along = 0
	call.Speed = speed
end

-- Moves the Sneak along its current leg; true when the leg's end is reached.
local function walk(call: Call, dt: number): boolean
	local route = call.Route :: { Path }
	local path = route[call.Leg :: number]
	local root = call.Root :: BasePart
	local remaining = (call.Speed :: number) * dt
	local position = root.Position
	local index = call.Along :: number
	while remaining > 0 do
		local nextPoint = path[index + 1]
		if not nextPoint then
			return true
		end
		local goal = nextPoint + Vector3.new(0, root.Size.Y / 2, 0)
		local offset = goal - position
		local distance = offset.Magnitude
		if distance <= remaining then
			position = goal
			remaining -= distance
			index += 1
		else
			position += offset.Unit * remaining
			remaining = 0
		end
	end
	call.Along = index
	local heading = Vector3.new(position.X - root.Position.X, 0, position.Z - root.Position.Z)
	root.CFrame = if heading.Magnitude > 1e-3 then CFrame.lookAt(position, position + heading) else CFrame.new(position) * root.CFrame.Rotation
	return path[index + 1] == nil
end

local function face(call: Call, at: Vector3)
	local root = call.Root :: BasePart
	local position = root.Position
	if Vector3.new(at.X - position.X, 0, at.Z - position.Z).Magnitude > 1e-3 then
		root.CFrame = CFrame.lookAt(position, Vector3.new(at.X, position.Y, at.Z))
	end
end

local function startSneak(target: Target): Call?
	local plot, slot = target.Plot, target.Slot
	if not plot or not slot or not residentPlot(plot) then
		return nil
	end
	local start, exit = sneakEnds(plot)
	if not start or not exit then
		return nil
	end
	local route = sneakRoute(plot, slot, start, exit)
	if not route or not residentPlot(plot) or not ResidentService.pet(plot, slot) then
		return nil
	end
	local resident = ResidentService.at(plot)
	local now = ClockService.now()
	local root = rootPart("Sneak", route[1][1] + Vector3.new(0, 0.5, 0))
	root:SetAttribute("Kind", "sneak")
	root.Parent = runtimeFolder()
	local pet = ResidentService.pet(plot, slot)
	local call: Call = {
		Kind = "sneak",
		Phase = "approach",
		StartedAt = now,
		Plot = plot,
		Slot = slot,
		Place = if resident then resident.Name else "",
		Resident = if resident then resident.Name else nil,
		Anchor = CFrame.new(gateOf(plot)),
		Root = root,
		Gate = gateOf(plot),
		Route = route,
		PetId = if pet then pet.Id else nil,
	}
	startLeg(call, 1, SNEAK.WalkSpeed)
	root:SetAttribute("Phase", "approach")
	return call
end

local function spooked(call: Call): boolean
	local root = call.Root :: BasePart
	for _, actor in holders("sneak") do
		local at = actor:getPosition()
		if at and isFree(actor) and flat(at, root.Position) <= SNEAK.SpookStuds then
			return true
		end
	end
	return false
end

local function leave(call: Call, phase: string, speed: number)
	if call.Holding and call.Plot then
		ResidentService.releaseGate(call.Plot, TAG)
		call.Holding = false
	end
	startLeg(call, 4, speed)
	call.Leaving = true
	setPhase(call, phase, speed)
end

local function sneakStep(call: Call, now: number, dt: number)
	local plot = call.Plot :: number
	local slot = call.Slot :: number
	local phase = call.Phase
	if phase == "caught" then
		if now >= (call.PhaseUntil :: number) then
			sitOnBench()
			finish(call, "done")
		end
		return
	end
	if phase == "approach" then
		if spooked(call) then
			setPhase(call, "bolt", SNEAK.CarrySpeed)
			call.Speed = SNEAK.CarrySpeed
			return
		end
		if walk(call, dt) then
			if ResidentService.isOpen(plot) then
				ResidentService.holdGate(plot, TAG)
				call.Holding = true
				startLeg(call, 2, SNEAK.WalkSpeed)
				setPhase(call, "grab")
			else
				call.PhaseUntil = now + SNEAK.WaitMaxSeconds
				face(call, gateOf(plot))
				setPhase(call, "wait")
			end
		end
	elseif phase == "wait" then
		if spooked(call) then
			leave(call, "bolt", SNEAK.CarrySpeed)
		elseif ResidentService.isOpen(plot) then
			ResidentService.holdGate(plot, TAG)
			call.Holding = true
			-- Grab reads a set PhaseUntil as its channel, so the wait's deadline must not carry over into it.
			call.PhaseUntil = nil
			startLeg(call, 2, SNEAK.WalkSpeed)
			setPhase(call, "grab")
		elseif now >= (call.PhaseUntil :: number) then
			leave(call, "leave", SNEAK.WalkSpeed)
		end
	elseif phase == "grab" then
		if call.PhaseUntil == nil then
			if walk(call, dt) then
				local stand = ShowcaseService.standPosition(plot, slot)
				if stand then
					face(call, stand)
				end
				call.PhaseUntil = now + SNEAK.ChannelSeconds
				ShowcaseService.raiseAlarm(plot, slot)
				ResidentService.summon(plot, "wave", SNEAK.ChannelSeconds + SNEAK.FlopSeconds)
				publish(call)
			end
		elseif now >= call.PhaseUntil then
			call.PhaseUntil = nil
			if ResidentService.pet(plot, slot) then
				ResidentService.setAway(plot, slot, true)
				call.Carrying = true
				startLeg(call, 3, SNEAK.CarrySpeed)
				setPhase(call, "flee", SNEAK.CarrySpeed)
			else
				startLeg(call, 3, SNEAK.WalkSpeed)
				call.Leaving = true
				setPhase(call, "leave", SNEAK.WalkSpeed)
			end
		end
	elseif phase == "bolt" or phase == "flee" or phase == "leave" then
		if walk(call, dt) then
			local leg = call.Leg :: number
			if leg < 4 then
				if call.Holding then
					ResidentService.releaseGate(plot, TAG)
					call.Holding = false
				end
				-- A bolt from approach goes on to the gate's path out, never into the yard.
				startLeg(call, 4, call.Speed :: number)
			else
				if call.Carrying then
					ResidentService.lose(plot, slot)
					call.Carrying = false
				end
				missed(call, "Calls.Result.SneakGone")
			end
		end
	end
end

local function catchSneak(bonker: Actor)
	local call = calls.sneak
	if not call or call.Phase == "caught" or not bonker.Data then
		return
	end
	local now = ClockService.now()
	local plot = call.Plot :: number
	local slot = call.Slot :: number
	if call.Carrying then
		ResidentService.setAway(plot, slot, false)
		ShowcaseService.markSafe(plot, slot)
		call.Carrying = false
	end
	if call.Holding then
		ResidentService.releaseGate(plot, TAG)
		call.Holding = false
	end
	local holder = isHolder(bonker, "sneak") and isFree(bonker)
	local cash = payCall(bonker, "sneak", now - call.StartedAt, not holder)
	if holder then
		credit(bonker, "sneak", cash, "Calls.Result.SneakCaught", {})
	else
		StatsService.add(bonker, SNEAK.Stat)
		RoleService.count(bonker, SNEAK.Stat)
		notify(bonker, "Calls.Result.SneakHelped", { amount = cash })
	end
	StatsService.add(bonker, "pets_saved")
	RoleService.count(bonker, "pets_saved")
	ResidentService.summon(plot, "catch", Showcase.Life.CelebrateSeconds)
	feed("Calls.Notice.SneakCaught", { player = nameOf(bonker) }, bonker)
	call.PhaseUntil = now + SNEAK.FlopSeconds
	setPhase(call, "caught", 0)
end

--------------------------------------------------------------------------------
-- Lost pet
--------------------------------------------------------------------------------

local function lostLook(plot: number): string
	local row = Showcase.Residents[(plot - 1) % #Showcase.Residents + 1]
	local order = math.min(row.PetDistrictOrder, LOST.LookMaxDistrictOrder)
	return Pets.ByDistrict[Districts.Order[order]][1]
end

local function lostSpots(plot: number): { Point }
	local gate = gateOf(plot)
	local taken = JobService.strays()
	local list: { Point } = {}
	for _, spot in tagged(JobRules.Tags.Stray) do
		if spot.Challenge and spot.Zone and table.find(Callouts.MainIslandZones, spot.Zone)
			and flat(spot.Position, gate) >= LOST.MinStudsFromHome
			and not taken[spot.Id]
			and clearOfPlayers(spot.Position, false) then
			table.insert(list, spot)
		end
	end
	return list
end

local function pickLost(): Target?
	local plot = pick(residentPlots())
	if not plot then
		return nil
	end
	local spot = pick(lostSpots(plot))
	if not spot then
		return nil
	end
	return { Kind = LOST_PET_ID, Plot = plot, Spot = spot }
end

local function startLost(target: Target): Call?
	local plot, spot = target.Plot, target.Spot
	if not plot or not spot or not residentPlot(plot) then
		return nil
	end
	local resident = ResidentService.at(plot)
	local now = ClockService.now()
	local angle = random:NextNumber(0, 2 * math.pi)
	local reach = random:NextNumber(0, LOST.SearchOffsetStuds)
	local center = spot.Position + Vector3.new(math.cos(angle) * reach, 0, math.sin(angle) * reach)
	-- The root joins the workspace only once the pet is found: before that its place would give the search away.
	local root = rootPart("LostPet", spot.Position)
	root:SetAttribute("Kind", LOST_PET_ID)
	local look = lostLook(plot)
	return {
		Kind = LOST_PET_ID,
		Phase = "search",
		StartedAt = now,
		EndsAt = now + LOST.WindowSeconds,
		Plot = plot,
		Place = if resident then resident.Name else "",
		Resident = if resident then resident.Name else nil,
		Anchor = CFrame.new(spot.Position),
		Root = root,
		Look = look,
		Spot = spot,
		Circle = center,
	}
end

local function lostPetName(call: Call): string
	local row = call.Look and Pets.ById[call.Look]
	return if row then row.Name else ""
end

local function lostStep(call: Call, now: number)
	local spot = call.Spot :: Point
	if call.Phase == "search" then
		for _, actor in holders(LOST_PET_ID) do
			local at = actor:getPosition()
			if at and isFree(actor) and flat(at, spot.Position) <= LOST.RevealStuds then
				if call.Root then
					call.Root.Parent = runtimeFolder()
				end
				setPhase(call, "found")
				break
			end
		end
	end
	if call.Phase == "search" or call.Phase == "found" then
		if call.EndsAt and now >= call.EndsAt then
			missed(call, "Calls.Result.PetGone", { pet = lostPetName(call) })
		end
		return
	end
	local carrier = call.Carrier and ActorService.byUserId(call.Carrier)
	if not carrier or not isHolder(carrier, LOST_PET_ID) or not isFree(carrier) then
		if carrier then
			notify(carrier, "Calls.Result.Ended")
		end
		finish(call, "cancelled")
		return
	end
	local at = carrier:getPosition()
	if at and flat(at, gateOf(call.Plot :: number)) <= LOST.DeliverStuds then
		local cash = payCall(carrier, LOST_PET_ID, now - call.StartedAt, false)
		EconomyService.add(carrier, "Gems", LOST.GemReward, "call_" .. LOST_PET_ID, LOST_PET_ID)
		credit(carrier, LOST_PET_ID, cash, "Calls.Result.PetHome", { pet = lostPetName(call) })
		ResidentService.summon(call.Plot :: number, "catch", Showcase.Life.CelebrateSeconds)
		feed("Calls.Notice.PetHome", { player = nameOf(carrier), resident = call.Resident or "", pet = lostPetName(call) }, carrier)
		finish(call, "done")
	end
end

-- The stray pickup hands over ids it does not know; this one claims the lost pet's.
local function pickLostPet(actor: Actor, id: string): (boolean?, string?)
	if id ~= LOST_PET_ID then
		return nil, nil
	end
	local call = calls[LOST_PET_ID]
	if not call or call.Phase ~= "found" then
		return false, Net.Reason.NotFound
	end
	if not isHolder(actor, LOST_PET_ID) or not isFree(actor) then
		return false, Net.Reason.NotAllowed
	end
	if VehicleService.isDriving(actor) or seated(actor) then
		notify(actor, "Jobs.OnFoot")
		return false, Net.Reason.NotAllowed
	end
	local at = actor:getPosition()
	local spot = call.Spot :: Point
	if not at then
		return false, Net.Reason.NotReady
	end
	local reach = if spot.Challenge == "tree" then flat(at, spot.Position) <= JobRules.TreeReachStuds
		else (at - spot.Position).Magnitude <= JobRules.PickupStuds
	if not reach then
		notify(actor, "Jobs.Reach")
		return false, Net.Reason.TooFar
	end
	call.Carrier = actor.UserId
	call.EndsAt = nil
	setPhase(call, "carry")
	return true, Net.Reason.Ok
end

--------------------------------------------------------------------------------
-- Dispatcher
--------------------------------------------------------------------------------

local PICKS: { [string]: () -> Target? } = { sneak = pickSneak, fire = pickFire, lost_pet = pickLost }
local STARTS: { [string]: (Target) -> Call? } = { sneak = startSneak, fire = startFire, lost_pet = startLost }
local starting: { [string]: boolean } = {}

local function ambientRange(): { number }
	return Formulas.calloutGapRange(#ActorService.all(), false)
end

local function roll(range: { number }): number
	return random:NextNumber(range[1], range[2])
end

local function announce(call: Call, staffed: boolean)
	local kind = KINDS[call.Kind]
	if not staffed and call.Kind ~= LOST_PET_ID then
		if call.Kind == "sneak" then
			feed("Calls.Notice.Sneak", { resident = call.Resident or "" })
		else
			feed("Calls.Notice.Fire", { place = call.Place })
		end
	end
	local someone = ActorService.firstPlayer()
	if someone then
		AnalyticsHub.custom(someone, "call_started", nil, { call.Kind, if staffed then "holder" else "no_holder" })
	end
	Log.info(TAG, "%s call at %s (%s)", call.Kind, call.Place, kind.Name)
end

local function begin(kind: string, target: Target?): (boolean, string?)
	if calls[kind] or starting[kind] then
		return false, "running"
	end
	starting[kind] = true
	local chosen = target
	local call: Call? = nil
	for _ = 1, 4 do
		chosen = chosen or PICKS[kind]()
		if not chosen then
			break
		end
		call = STARTS[kind](chosen)
		if call then
			break
		end
		chosen = nil
		if target then
			break
		end
	end
	starting[kind] = nil
	if not call then
		return false, "no_target"
	end
	calls[kind] = call
	publish(call)
	announce(call, #holders(kind) > 0)
	return true, nil
end

local function realPlayersSettled(): boolean
	for _, actor in ActorService.all() do
		if actor.Player and actor.Data and data(actor).PlaytimeSeconds < Callouts.AmbientHoldPlaytimeSeconds then
			return false
		end
	end
	return true
end

-- Why a kind may not start now, or nil when it may.
local function blocked(kind: string, state: string): string?
	if not LiveConfig.get("CalloutsEnabled") then
		return "disabled"
	end
	if ClockService.now() - startedAt < Callouts.FirstCallDelaySeconds then
		return "first_delay"
	end
	if Callouts.PauseDuringCityEvents and cityEventCheck and cityEventCheck() then
		return "city_event"
	end
	if state == "busy" or (state == "unstaffed" and not KINDS[kind].Ambient) then
		return "no_holder"
	end
	if state == "unstaffed" and not realPlayersSettled() then
		return "new_player"
	end
	return nil
end

local function dispatch(dt: number)
	for _, kind in Callouts.Order do
		local countdown = countdowns[kind]
		local state = kindState(kind)
		local before = countdown.State
		if before ~= state then
			if before == "unstaffed" then
				countdown.Left = math.min(countdown.Left, roll(Callouts.OnDutyGapSeconds))
			elseif state == "unstaffed" and before ~= nil then
				countdown.Left = roll(ambientRange())
			end
			countdown.State = state
		end
		if not calls[kind] and not starting[kind] then
			local runs = state == "on_duty" or (state == "unstaffed" and KINDS[kind].Ambient)
			if runs then
				countdown.Left -= dt
			end
			if countdown.Left <= 0 then
				local reason = blocked(kind, state)
				if not reason then
					task.spawn(function()
						local ok, why = begin(kind, nil)
						if not ok then
							countdown.Left = Callouts.RetrySeconds
							countdown.Retry = why
						end
					end)
				else
					countdown.Left = Callouts.RetrySeconds
					countdown.Retry = reason
				end
			end
		end
	end
end

local function sync(now: number)
	local rows = {}
	local sneak = calls.sneak
	if sneak and sneak.Root then
		local cf = sneak.Root.CFrame
		local look = cf.LookVector
		table.insert(rows, { "sneak", cf.X, cf.Y - sneak.Root.Size.Y / 2, cf.Z, math.atan2(-look.X, -look.Z) })
	end
	if #rows > 0 then
		Net.fireAll("CallSync", now, rows)
	end
end

local function tick()
	local now = ClockService.now()
	local dt = math.max(now - lastClock, 0)
	lastClock = now
	for index = #bench, 1, -1 do
		if bench[index].Until <= now then
			table.remove(bench, index)
			publishBench()
		end
	end
	local fire = calls.fire
	if fire then
		fireStep(fire, now, dt)
	end
	local sneak = calls.sneak
	if sneak then
		sneakStep(sneak, now, dt)
	end
	local lost = calls[LOST_PET_ID]
	if lost then
		lostStep(lost, now)
	end
	dispatch(dt)
	sync(now)
end

--------------------------------------------------------------------------------
-- Public
--------------------------------------------------------------------------------

function CalloutService.addBusyCheck(check: (actor: Actor) -> boolean)
	table.insert(busyChecks, check)
end

function CalloutService.setCityEventCheck(check: () -> boolean)
	cityEventCheck = check
end

function CalloutService.isFree(actor: Actor): boolean
	return isFree(actor)
end

function CalloutService.streak(actor: Actor): number
	return streakOf(actor)
end

function CalloutService.running(kind: string): boolean
	return calls[kind] ~= nil
end

function CalloutService.spray(actor: Actor, on: boolean): (boolean, string)
	local call = calls.fire
	if not on then
		if call and call.Sprayers and call.Sprayers[actor.UserId] then
			call.Sprayers[actor.UserId] = nil
			publish(call)
		end
		return true, Net.Reason.Ok
	end
	local reason, notice = sprayRefusal(actor)
	if reason then
		notify(actor, notice :: string)
		return false, reason
	end
	local fireCall = call :: Call
	local at = actor:getPosition() :: Vector3
	;(fireCall.Sprayers :: { [number]: number })[actor.UserId] = litFlameNear(fireCall, at, FIRE.HoseRangeStuds) :: number
	publish(fireCall)
	return true, Net.Reason.Ok
end

function CalloutService.pickTarget(kind: string): Target?
	local pickFn = PICKS[kind]
	return if pickFn then pickFn() else nil
end

function CalloutService.startCall(kind: string, target: Target?): (boolean, string?)
	return begin(kind, target)
end

function CalloutService.endAll()
	for _, kind in Callouts.Order do
		local call = calls[kind]
		if call then
			finish(call, "cancelled")
		end
	end
end

function CalloutService.calls(): { [string]: any }
	local list: { [string]: any } = {}
	for kind, call in calls do
		list[kind] = StateService.getWorld({ CALLS_WORLD, kind })
		if call.Flames then
			local removed = {}
			for userId, amount in call.Removed or {} do
				removed[tostring(userId)] = amount
			end
			list[kind].Removed = removed
		end
		if call.Root then
			list[kind].Root = vector(call.Root.Position)
		end
	end
	local kinds: { [string]: any } = {}
	for kind, countdown in countdowns do
		kinds[kind] = { State = kindState(kind), Left = countdown.Left, Retry = countdown.Retry }
	end
	return { Calls = list, Kinds = kinds, Bench = StateService.getWorld({ BENCH_WORLD }), StartedAt = startedAt, Now = ClockService.now() }
end

local function registerCommands()
	AdminService.register("startCall", function(arguments)
		local kind = tostring(arguments.Kind)
		if not KINDS[kind] then
			error("no call kind " .. kind, 0)
		end
		local target: Target? = nil
		if type(arguments.Target) == "number" then
			local plot = arguments.Target
			if not residentPlot(plot) then
				error("plot " .. plot .. " has no settled resident", 0)
			end
			target = { Kind = kind, Plot = plot }
			if kind == "sneak" then
				target.Slot = pick(standsWithPets(plot))
			elseif kind == LOST_PET_ID then
				target.Spot = pick(lostSpots(plot))
			end
		elseif type(arguments.Target) == "string" then
			target = { Kind = kind, PointId = arguments.Target }
		end
		local ok, why = begin(kind, target)
		return { Ok = ok, Why = why, Calls = CalloutService.calls() }
	end)
	AdminService.register("endCalls", function()
		CalloutService.endAll()
		return CalloutService.calls()
	end)
	AdminService.register("getCalls", function()
		return CalloutService.calls()
	end)
	AdminService.register("seedCalls", function(arguments)
		random = Random.new(tonumber(arguments.Seed) or 0)
		return true
	end)
	AdminService.register("pickCallTarget", function(arguments)
		local target = CalloutService.pickTarget(tostring(arguments.Kind))
		if not target then
			return nil
		end
		return { Plot = target.Plot, Point = target.PointId, Slot = target.Slot, Spot = if target.Spot then target.Spot.Id else nil }
	end)
	AdminService.register("callSpray", function(arguments, caller)
		local actor = AdminService.target(arguments, caller)
		return { CalloutService.spray(actor, arguments.On ~= false) }
	end)
	AdminService.register("callCountdown", function(arguments)
		local countdown = countdowns[tostring(arguments.Kind)]
		if countdown and type(arguments.Left) == "number" then
			countdown.Left = arguments.Left
		end
		return CalloutService.calls().Kinds
	end)
end

function CalloutService.init()
	registerCommands()
end

function CalloutService.start()
	startedAt = ClockService.now()
	lastClock = startedAt
	for _, kind in Callouts.Order do
		countdowns[kind] = { Left = roll(ambientRange()), State = nil, Retry = nil }
	end
	for _, child in runtimeFolder():GetChildren() do
		child:Destroy()
	end
	StateService.setWorld({ BENCH_WORLD }, {})
	Net.on("CalloutSpray", function(player: Player, on: boolean)
		local actor = ActorService.get(player)
		if not actor or not actor.Data then
			return false, Net.Reason.NotReady
		end
		return CalloutService.spray(actor, on)
	end)
	ShowcaseService.addBonkKind({
		Name = "sneak",
		find = function(_bonker: Actor, _at: Vector3, _range: number)
			local call = calls.sneak
			if not call or call.Phase == "caught" or not call.Root then
				return {}
			end
			return { { Kind = "sneak", Key = "sneak", Position = call.Root.Position, hit = catchSneak } }
		end,
	})
	JobService.setCallPickup(pickLostPet)
	RoleService.addBlocker(function(actor: Actor): (string?, string?)
		local call = calls[LOST_PET_ID]
		if call and call.Carrier == actor.UserId then
			return Net.Reason.Busy, "Calls.Reasons.CarryingLostPet"
		end
		return nil, nil
	end)
	table.insert(connections, RoleService.Changed:Connect(function(actor: Actor)
		setStreak(actor, 0)
		local fire = calls.fire
		if fire and fire.Sprayers and fire.Sprayers[actor.UserId] then
			fire.Sprayers[actor.UserId] = nil
		end
	end))
	table.insert(connections, ActorService.Added:Connect(function(actor: Actor)
		if actor.Data then
			setStreak(actor, 0)
		end
	end))
	table.insert(connections, ActorService.Removing:Connect(function(actor: Actor)
		streaks[actor.UserId] = nil
		lastBounce[actor.UserId] = nil
	end))
	table.insert(connections, ResidentService.MovedOut:Connect(function(plot: number)
		for _, kind in Callouts.Order do
			local call = calls[kind]
			if call and call.Plot == plot then
				finish(call, "cancelled")
			end
		end
	end))
	table.insert(connections, RunService.Heartbeat:Connect(function(step: number)
		accumulated += step
		if accumulated >= TICK_SECONDS then
			accumulated = 0
			tick()
		end
	end))
end

function CalloutService.stop()
	CalloutService.endAll()
	for _, connection in connections do
		connection:Disconnect()
	end
	table.clear(connections)
end

return CalloutService
