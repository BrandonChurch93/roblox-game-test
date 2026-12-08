--!strict
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local Formulas = require(Shared.Formulas)
local Net = require(Shared.Net)
local Signal = require(Shared.Signal)
local Types = require(Shared.Types)
local JobRules = require(Shared.Config.JobRules) :: any
local Jobs = require(Shared.Config.Jobs) :: any
local Pets = require(Shared.Config.Pets) :: any
local Vehicles = require(Shared.Config.Vehicles) :: any
local ActorService = require(script.Parent.ActorService)
local AdminService = require(script.Parent.AdminService)
local ClockService = require(script.Parent.ClockService)
local EconomyService = require(script.Parent.EconomyService)
local EggService = require(script.Parent.EggService)
local RoleService = require(script.Parent.RoleService)
local ShowcaseService = require(script.Parent.ShowcaseService)
local StateService = require(script.Parent.StateService)
local VehicleService = require(script.Parent.VehicleService)
local ZoneService = require(script.Parent.ZoneService)

local JobService = {}

type Actor = Types.Actor
type Point = { Id: string, Position: Vector3, Zone: string?, Challenge: string? }
type Stray = { Id: string, Position: Vector3, Challenge: string, Look: string, Carrier: number?, ReturnAt: number? }
export type Job = {
	Id: string,
	Phase: string,
	Target: Vector3?,
	TargetId: string?,
	From: Vector3?,
	StartedAt: number,
	Par: number,
	Streak: number,
	Index: number,
	Loop: { Point }?,
	Stray: string?,
}

local JOB_PATH = { "Session", "Job" }
local BUSY_PATH = { "Session", "Busy" }
local BUSY_MARK = "job"
local STRAYS_WORLD = { "Strays" }
local SERVICE_TAG = "ServicePoint"
local TAGS = JobRules.Tags
local PATROL_ROLE = "patrol"
local STAT_OF: { [string]: string } = { delivery = "deliveries", taxi = "taxi_fares", rescue = "rescues" }

JobService.Paid = Signal.new() :: Signal.Signal<Actor, string, number>

local jobs: { [number]: Job } = {}
local strays: { [string]: Stray } = {}
local lastSeen: { [number]: { Position: Vector3, At: number } } = {}
local connections: { RBXScriptConnection } = {}
local random = Random.new(JobRules.Seeds.Stray)
local accumulated = 0
local callPickup: ((actor: Actor, id: string) -> (boolean?, string?))? = nil
local blockers: { (actor: Actor) -> boolean } = {}

local function data(actor: Actor): Types.PlayerData
	return actor.Data :: Types.PlayerData
end

local function notify(actor: Actor, key: string, values: { [string]: any }?)
	if actor.Player then
		Net.fire("Notice", actor.Player, key, values or {})
	end
end

local function flat(a: Vector3, b: Vector3): number
	return Vector2.new(a.X - b.X, a.Z - b.Z).Magnitude
end

local function positionOf(actor: Actor): Vector3?
	return (actor :: any):getPosition()
end

local function tagged(tag: string): { Point }
	local list: { Point } = {}
	for _, part in CollectionService:GetTagged(tag) do
		if part:IsA("BasePart") then
			local zone = part:GetAttribute("Zone")
			local id = part:GetAttribute("Id")
			local challenge = part:GetAttribute("Challenge")
			table.insert(list, {
				Id = if type(id) == "string" then id else part:GetFullName(),
				Position = part.Position,
				Zone = if type(zone) == "string" then zone else nil,
				Challenge = if type(challenge) == "string" then challenge else nil,
			})
		end
	end
	table.sort(list, function(a, b)
		return a.Id < b.Id
	end)
	return list
end

local function servicePoint(id: string): Vector3?
	for _, part in CollectionService:GetTagged(SERVICE_TAG) do
		if part:IsA("BasePart") and part:GetAttribute("Id") == id then
			return part.Position
		end
	end
	return nil
end

local function open(actor: Actor, point: Point): boolean
	return point.Zone == nil or ZoneService.canEnter(actor, point.Zone)
end

local function pickPoint(actor: Actor, tag: string, from: Vector3?, except: string?): Point?
	local far: { Point } = {}
	local any: { Point } = {}
	for _, point in tagged(tag) do
		if point.Id ~= except and open(actor, point) then
			table.insert(any, point)
			if not from or flat(point.Position, from) >= JobRules.MinTargetStuds then
				table.insert(far, point)
			end
		end
	end
	local pool = if #far > 0 then far else any
	if #pool == 0 then
		return nil
	end
	return pool[random:NextInteger(1, #pool)]
end

local function patrolLoop(actor: Actor): { Point }
	local count: number = Jobs.patrol.Checkpoints
	local center = Vector3.new(JobRules.PatrolCenter[1], 0, JobRules.PatrolCenter[2])
	local ring: { { Point: Point, Angle: number } } = {}
	for _, point in tagged(TAGS.Door) do
		local offset = point.Position - center
		if open(actor, point) and Vector2.new(offset.X, offset.Z).Magnitude >= JobRules.PatrolMinRadiusStuds then
			table.insert(ring, { Point = point, Angle = math.atan2(offset.Z, offset.X) % (2 * math.pi) })
		end
	end
	table.sort(ring, function(a, b)
		return a.Angle < b.Angle
	end)
	-- Doors bunch by district, so even angle slices can come up empty; even steps along the sorted ring always fill the loop.
	local loop: { Point } = {}
	local total = #ring
	local shown = math.min(count, total)
	if shown == 0 then
		return loop
	end
	local step = total / shown
	local start = random:NextNumber(0, step)
	for index = 0, shown - 1 do
		table.insert(loop, ring[math.floor(start + index * step) % total + 1].Point)
	end
	return loop
end

local function publish(actor: Actor)
	local job = jobs[actor.UserId]
	if not job then
		StateService.set(actor, JOB_PATH, false)
		return
	end
	local target = job.Target
	StateService.set(actor, JOB_PATH, {
		Id = job.Id,
		Phase = job.Phase,
		Target = if target then { target.X, target.Y, target.Z } else nil,
		TargetId = job.TargetId,
		StartedAt = job.StartedAt,
		Par = job.Par,
		Streak = job.Streak,
		Index = job.Index,
		Count = if job.Loop then #job.Loop else nil,
		Stray = job.Stray,
	})
end

local function publishStrays()
	local list: { [string]: any } = {}
	for id, stray in strays do
		list[id] = {
			At = { stray.Position.X, stray.Position.Y, stray.Position.Z },
			Challenge = stray.Challenge,
			Look = stray.Look,
			Carrier = stray.Carrier,
			Away = stray.ReturnAt ~= nil,
		}
	end
	StateService.setWorld(STRAYS_WORLD, list)
end

local function parFor(jobId: string, from: Vector3, to: Vector3): number
	local per: number? = Jobs[jobId].ParSecondsPer100Studs
	if not per then
		return 0
	end
	return per * flat(from, to) / 100
end

function JobService.current(actor: Actor): Job?
	return jobs[actor.UserId]
end

function JobService.inJob(actor: Actor): boolean
	return jobs[actor.UserId] ~= nil
end

function JobService.taskPay(actor: Actor, jobId: string, parSeconds: number, timeSeconds: number, streak: number): number
	local speed = if parSeconds > 0 then Formulas.jobSpeedBonus(jobId, parSeconds, timeSeconds) else 0
	return Formulas.jobPay(
		jobId,
		data(actor).Reach,
		speed,
		Formulas.jobStreakBonus(jobId, streak),
		Formulas.roleJobBonus(RoleService.get(actor), jobId),
		EconomyService.multiplier(actor)
	)
end

local function setTarget(job: Job, phase: string, point: Point?, from: Vector3?)
	job.Phase = phase
	job.Target = point and point.Position
	job.TargetId = point and point.Id
	job.From = from
	job.StartedAt = ClockService.now()
	job.Par = if point and from then parFor(job.Id, from, point.Position) else 0
end

local function pay(actor: Actor, job: Job, amount: number)
	local cash = math.floor(amount + 0.5)
	EconomyService.add(actor, "Cash", cash, "job", job.Id)
	JobService.Paid:Fire(actor, job.Id, cash)
	return cash
end

local function finishTask(actor: Actor, job: Job)
	local seconds = ClockService.now() - job.StartedAt
	local cash = pay(actor, job, JobService.taskPay(actor, job.Id, job.Par, seconds, job.Streak))
	notify(actor, "Jobs.Paid", { job = Jobs[job.Id].Name, price = cash, id = job.Id })
	job.Streak += 1
	local stat = STAT_OF[job.Id]
	if stat then
		StateService.increment(actor, { "Stats", stat }, 1)
		RoleService.count(actor, stat)
	end
	StateService.increment(actor, { "Stats", "jobs_done" }, 1)
end

local function seats(actor: Actor): number
	local active = data(actor).Vehicles.Active
	local row = Vehicles.ById[active]
	return if row then row.Seats else 0
end

-- Another service that keeps a player from starting a job (a race) says so here.
function JobService.addBlocker(blocked: (actor: Actor) -> boolean)
	table.insert(blockers, blocked)
end

local function refusal(actor: Actor, jobId: string): (string?, string?, { [string]: any }?)
	if ShowcaseService.isCarrier(actor) or EggService.isHotCarrier(actor) then
		return Net.Reason.Busy, "Roles.Busy", nil
	end
	for _, blocked in blockers do
		if blocked(actor) then
			return Net.Reason.Busy, "Roles.Busy", nil
		end
	end
	if jobId == "patrol" and RoleService.get(actor) ~= PATROL_ROLE then
		return Net.Reason.NotAllowed, "Jobs.PatrolOnly", nil
	end
	if jobId == "taxi" and seats(actor) < Jobs.taxi.MinSeats then
		return Net.Reason.NotAllowed, "Jobs.NeedSeats", { seats = Jobs.taxi.MinSeats }
	end
	return nil, nil, nil
end

local function firstTarget(actor: Actor, job: Job, at: Vector3)
	if job.Id == "delivery" then
		local depot = servicePoint(JobRules.Depot)
		if depot and flat(depot, at) > JobRules.ArriveStuds then
			setTarget(job, "depot", { Id = JobRules.Depot, Position = depot }, nil)
		else
			setTarget(job, "deliver", pickPoint(actor, TAGS.Door, at), at)
		end
	elseif job.Id == "taxi" then
		setTarget(job, "pickup", pickPoint(actor, TAGS.Stand, nil), nil)
	elseif job.Id == "rescue" then
		setTarget(job, "find", nil, nil)
	elseif job.Id == "patrol" then
		job.Loop = patrolLoop(actor)
		job.Index = 1
		local loop = job.Loop :: { Point }
		setTarget(job, "patrol", loop[1], nil)
	end
end

function JobService.begin(actor: Actor, jobId: string): (boolean, string)
	if not Jobs[jobId] or not table.find(JobRules.Order, jobId) then
		return false, Net.Reason.NotFound
	end
	if not actor.Data then
		return false, Net.Reason.NotReady
	end
	local current = jobs[actor.UserId]
	if current then
		if current.Id == jobId then
			return true, Net.Reason.Ok
		end
		notify(actor, "Jobs.OneJob")
		return false, Net.Reason.Busy
	end
	local reason, notice, values = refusal(actor, jobId)
	if reason then
		notify(actor, notice :: string, values)
		return false, reason
	end
	local at = positionOf(actor) or Vector3.zero
	local job: Job = { Id = jobId, Phase = "", StartedAt = ClockService.now(), Par = 0, Streak = 0, Index = 0 }
	jobs[actor.UserId] = job
	StateService.set(actor, BUSY_PATH, BUSY_MARK)
	firstTarget(actor, job, at)
	publish(actor)
	notify(actor, "Jobs.Started", { job = Jobs[jobId].Name, id = jobId })
	return true, Net.Reason.Ok
end

local function dropStray(job: Job, home: boolean)
	local id = job.Stray
	if not id then
		return
	end
	job.Stray = nil
	local stray = strays[id]
	if stray then
		stray.Carrier = nil
		if home then
			stray.ReturnAt = ClockService.now() + JobRules.StrayReturnSeconds
		end
	end
	publishStrays()
end

function JobService.quit(actor: Actor, quiet: boolean?): boolean
	local job = jobs[actor.UserId]
	if not job then
		return false
	end
	dropStray(job, false)
	jobs[actor.UserId] = nil
	if StateService.get(actor, BUSY_PATH) == BUSY_MARK then
		StateService.set(actor, BUSY_PATH, nil)
	end
	publish(actor)
	if not quiet then
		notify(actor, "Jobs.Quit", { job = Jobs[job.Id].Name, id = job.Id })
	end
	return true
end

local function strayLook(): string
	local pool: { string } = {}
	for _, district in JobRules.StrayDistricts do
		for _, petId in Pets.ByDistrict[district] or {} do
			local row = Pets.ById[petId]
			if row and JobRules.StrayLookRarities[row.Rarity] then
				table.insert(pool, petId)
			end
		end
	end
	return pool[random:NextInteger(1, #pool)]
end

local function spawnStrays()
	local want: number = Jobs.rescue.ActiveStrays
	local count = 0
	for _ in strays do
		count += 1
	end
	local free: { Point } = {}
	for _, spot in tagged(TAGS.Stray) do
		if not strays[spot.Id] and spot.Challenge then
			table.insert(free, spot)
		end
	end
	while count < want and #free > 0 do
		local spot = table.remove(free, random:NextInteger(1, #free)) :: Point
		strays[spot.Id] = { Id = spot.Id, Position = spot.Position, Challenge = spot.Challenge :: string, Look = strayLook() }
		count += 1
	end
	publishStrays()
end

local function retire(id: string)
	strays[id] = nil
	spawnStrays()
end

function JobService.strays(): { [string]: Stray }
	return strays
end

-- A lost pet on a call is picked up through the same interaction as a stray; CalloutService claims its own ids.
function JobService.setCallPickup(handler: (actor: Actor, id: string) -> (boolean?, string?))
	callPickup = handler
end

function JobService.pickStray(actor: Actor, id: string): (boolean, string)
	if callPickup then
		local claimed, reason = callPickup(actor, id)
		if claimed ~= nil then
			return claimed, reason or Net.Reason.Ok
		end
	end
	local job = jobs[actor.UserId]
	if not job or job.Id ~= "rescue" then
		notify(actor, "Jobs.NotInJob")
		return false, Net.Reason.NotAllowed
	end
	if job.Stray then
		notify(actor, "Jobs.HandsFull")
		return false, Net.Reason.Busy
	end
	local stray = strays[id]
	if not stray or stray.Carrier or stray.ReturnAt then
		return false, Net.Reason.NotFound
	end
	if VehicleService.isDriving(actor) then
		notify(actor, "Jobs.OnFoot")
		return false, Net.Reason.NotAllowed
	end
	local at = positionOf(actor)
	if not at then
		return false, Net.Reason.NotReady
	end
	local reach = if stray.Challenge == "tree" then flat(at, stray.Position) <= JobRules.TreeReachStuds
		else (at - stray.Position).Magnitude <= JobRules.PickupStuds
	if not reach then
		notify(actor, "Jobs.Reach")
		return false, Net.Reason.TooFar
	end
	stray.Carrier = actor.UserId
	job.Stray = id
	local shelter = servicePoint(JobRules.Shelter)
	setTarget(job, "carry", if shelter then { Id = JobRules.Shelter, Position = shelter } else nil, nil)
	publish(actor)
	publishStrays()
	return true, Net.Reason.Ok
end

local function skittish(actor: Actor, at: Vector3, speed: number)
	if speed <= JobRules.Skittish.MaxSpeed then
		return
	end
	for id, stray in strays do
		if stray.Challenge == "skittish" and not stray.Carrier and not stray.ReturnAt and flat(at, stray.Position) <= JobRules.Skittish.Studs then
			local job = jobs[actor.UserId]
			if job and job.Id == "rescue" then
				notify(actor, "Jobs.Ran")
			end
			-- The stray bolts to another skittish spot; the one it left opens for the next draw.
			local spots: { Point } = {}
			for _, spot in tagged(TAGS.Stray) do
				if spot.Challenge == "skittish" and not strays[spot.Id] then
					table.insert(spots, spot)
				end
			end
			if #spots > 0 then
				local spot = spots[random:NextInteger(1, #spots)]
				strays[id] = nil
				strays[spot.Id] = { Id = spot.Id, Position = spot.Position, Challenge = "skittish", Look = stray.Look }
				publishStrays()
			end
			return
		end
	end
end

local function arrived(actor: Actor, at: Vector3, target: Vector3): boolean
	local reach = if VehicleService.isDriving(actor) then JobRules.ArriveDriveStuds else JobRules.ArriveStuds
	return flat(at, target) <= reach
end

local function step(actor: Actor, job: Job, at: Vector3, speed: number)
	local target = job.Target
	if job.Phase == "depot" and target and arrived(actor, at, target) then
		setTarget(job, "deliver", pickPoint(actor, TAGS.Door, at), at)
		publish(actor)
	elseif job.Phase == "deliver" and target and arrived(actor, at, target) then
		finishTask(actor, job)
		setTarget(job, "deliver", pickPoint(actor, TAGS.Door, target, job.TargetId), target)
		publish(actor)
	elseif job.Phase == "pickup" and target and VehicleService.isDriving(actor) and arrived(actor, at, target) and speed <= JobRules.BoardSpeed then
		setTarget(job, "ride", pickPoint(actor, TAGS.Stand, target, job.TargetId), target)
		publish(actor)
	elseif job.Phase == "ride" and target and VehicleService.isDriving(actor) and arrived(actor, at, target) then
		finishTask(actor, job)
		setTarget(job, "pickup", pickPoint(actor, TAGS.Stand, nil, job.TargetId), nil)
		publish(actor)
	elseif job.Phase == "carry" and target and arrived(actor, at, target) then
		local id = job.Stray
		finishTask(actor, job)
		EconomyService.add(actor, "Gems", Jobs.rescue.GemReward, "job", job.Id)
		local rescues: number = (data(actor).Stats :: any).rescues or 0
		if rescues > 0 and rescues % Jobs.rescue.FreeEggEvery == 0 then
			local district = Formulas.districtByOrder(data(actor).Reach)
			local eggId: string = district.Eggs.Day
			local given = EggService.addToInventory(actor, eggId, false)
			if given then
				notify(actor, "Jobs.FreeEgg", { egg = district.EggName })
			end
		end
		job.Stray = nil
		if id then
			retire(id)
		end
		setTarget(job, "find", nil, nil)
		publish(actor)
	elseif job.Phase == "patrol" and target and VehicleService.isDriving(actor) and arrived(actor, at, target) then
		local loop = job.Loop :: { Point }
		local cash = pay(actor, job, JobService.taskPay(actor, job.Id, 0, 0, job.Streak))
		if job.Index >= #loop then
			job.Streak += 1
			StateService.increment(actor, { "Stats", "patrol_loops" }, 1)
			StateService.increment(actor, { "Stats", "jobs_done" }, 1)
			notify(actor, "Jobs.Loop", { price = cash })
			job.Loop = patrolLoop(actor)
			job.Index = 1
		else
			notify(actor, "Jobs.Paid", { job = Jobs[job.Id].Name, price = cash, id = job.Id })
			job.Index += 1
		end
		setTarget(job, "patrol", (job.Loop :: { Point })[job.Index], nil)
		publish(actor)
	end
end

local function tick()
	local now = ClockService.now()
	local changed = false
	for _, stray in strays do
		if stray.ReturnAt and now >= stray.ReturnAt then
			stray.ReturnAt = nil
			changed = true
		end
		if stray.Carrier and not jobs[stray.Carrier] then
			stray.Carrier = nil
			changed = true
		end
	end
	if changed then
		publishStrays()
	end
	for _, actor in ActorService.all() do
		local at = actor.Data and positionOf(actor)
		if at then
			local seen = lastSeen[actor.UserId]
			local speed = if seen and now > seen.At then flat(at, seen.Position) / (now - seen.At) else 0
			lastSeen[actor.UserId] = { Position = at, At = now }
			skittish(actor, at, speed)
			local job = jobs[actor.UserId]
			if job then
				if job.Id == "patrol" and RoleService.get(actor) ~= PATROL_ROLE then
					JobService.quit(actor)
				else
					step(actor, job, at, speed)
				end
			end
		end
	end
end

-- For tests and the gate bots: run one arrival check now, from a given place and speed.
function JobService.check(actor: Actor, at: Vector3, speed: number?)
	local job = jobs[actor.UserId]
	if job then
		step(actor, job, at, speed or 0)
	end
end

local function registerCommands()
	AdminService.register("startJob", function(arguments, caller)
		local actor = AdminService.target(arguments, caller)
		local ok, reason = JobService.begin(actor, tostring(arguments.Id))
		return { Ok = ok, Reason = reason, Job = StateService.get(actor, JOB_PATH) }
	end)
	AdminService.register("quitJob", function(arguments, caller)
		local actor = AdminService.target(arguments, caller)
		return JobService.quit(actor)
	end)
	AdminService.register("jobInfo", function(arguments, caller)
		local actor = AdminService.target(arguments, caller)
		return { Job = StateService.get(actor, JOB_PATH), Stats = data(actor).Stats, Cash = data(actor).Cash }
	end)
	AdminService.register("jobPay", function(arguments, caller)
		local actor = AdminService.target(arguments, caller)
		return JobService.taskPay(actor, tostring(arguments.Id), tonumber(arguments.Par) or 0, tonumber(arguments.Seconds) or 0, tonumber(arguments.Amount) or 0)
	end)
	AdminService.register("strays", function()
		local list = {}
		for id, stray in strays do
			list[id] = { At = { stray.Position.X, stray.Position.Y, stray.Position.Z }, Challenge = stray.Challenge, Look = stray.Look, Carrier = stray.Carrier, Away = stray.ReturnAt ~= nil }
		end
		return list
	end)
	AdminService.register("pickStray", function(arguments, caller)
		local actor = AdminService.target(arguments, caller)
		return { JobService.pickStray(actor, tostring(arguments.Id)) }
	end)
end

function JobService.init()
	registerCommands()
end

function JobService.start()
	Net.on("StartJob", function(player: Player, jobId: string)
		local actor = ActorService.get(player)
		if not actor or not actor.Data then
			return false, Net.Reason.NotReady
		end
		return JobService.begin(actor, jobId)
	end)
	Net.on("QuitJob", function(player: Player)
		local actor = ActorService.get(player)
		if not actor then
			return false, Net.Reason.NotReady
		end
		return JobService.quit(actor), Net.Reason.Ok
	end)
	Net.on("PickStray", function(player: Player, id: string)
		local actor = ActorService.get(player)
		if not actor or not actor.Data then
			return false, Net.Reason.NotReady
		end
		return JobService.pickStray(actor, id)
	end)
	RoleService.addBlocker(function(actor: Actor): string?
		return if jobs[actor.UserId] then Net.Reason.Busy else nil
	end)
	table.insert(connections, ActorService.Added:Connect(function(actor: Actor)
		if actor.Data then
			StateService.set(actor, JOB_PATH, false)
		end
	end))
	table.insert(connections, ActorService.Removing:Connect(function(actor: Actor)
		JobService.quit(actor, true)
		lastSeen[actor.UserId] = nil
	end))
	spawnStrays()
	table.insert(connections, RunService.Heartbeat:Connect(function(dt: number)
		accumulated += dt
		if accumulated >= JobRules.TickSeconds then
			accumulated = 0
			tick()
		end
	end))
end

function JobService.stop()
	for _, connection in connections do
		connection:Disconnect()
	end
	table.clear(connections)
	table.clear(jobs)
	table.clear(strays)
	table.clear(blockers)
	callPickup = nil
end

return JobService
