--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local CityEventRules = require(Shared.CityEventRules)
local GuardianSpecs = require(Shared.GuardianSpecs)
local Net = require(Shared.Net)
local Types = require(Shared.Types)
local Districts = require(Shared.Config.Districts) :: any
local Events = require(Shared.Config.Events) :: any
local GuardianBuild = require(Shared.Config.GuardianBuild) :: any
local World = require(Shared.Config.World) :: any
local Services = script.Parent.Parent
local ActorService = require(Services.ActorService)
local EconomyService = require(Services.EconomyService)
local GuardianService = require(Services.GuardianService)
local ShowcaseService = require(Services.ShowcaseService)
local SprintService = require(Services.SprintService)

local GuardianRampage = {}

type Actor = Types.Actor

local ID = "guardian_rampage"
local GUARDIAN_ID = "rampage"
local RAMPAGE = Events.Play.Rampage
local REWARDS = Events.Rewards
local BONKABLE = { enter = true, roam = true, windup = true, swat = true }

local active: any = nil
local context: any = nil

local function flat(vector: Vector3): Vector3
	return Vector3.new(vector.X, 0, vector.Z)
end

local function facingOf(direction: Vector3): number
	return math.atan2(-direction.X, -direction.Z)
end

local function plaza(): any
	for _, row in World.Landmarks do
		if row.Id == RAMPAGE.Landmark then
			return row
		end
	end
	error("GuardianRampage: no landmark " .. RAMPAGE.Landmark, 0)
end

local function plazaCenter(): Vector3
	local row = plaza()
	return Vector3.new(row.Position[1], row.Y, row.Position[2])
end

local function inPlaza(position: Vector3, margin: number): boolean
	local row = plaza()
	return math.abs(position.X - row.Position[1]) <= row.Size[1] / 2 + margin and math.abs(position.Z - row.Position[2]) <= row.Size[2] / 2 + margin
end

local function edges(): { Vector3 }
	local row = plaza()
	local center = plazaCenter()
	return {
		center + Vector3.new(row.Size[1] / 2 - RAMPAGE.EdgeInsetStuds, 0, 0),
		center + Vector3.new(-(row.Size[1] / 2 - RAMPAGE.EdgeInsetStuds), 0, 0),
		center + Vector3.new(0, 0, row.Size[2] / 2 - RAMPAGE.EdgeInsetStuds),
		center + Vector3.new(0, 0, -(row.Size[2] / 2 - RAMPAGE.EdgeInsetStuds)),
	}
end

local function footprint(part: BasePart): number
	local cf, size = part.CFrame, part.Size
	local x = math.abs(cf.RightVector.X) * size.X + math.abs(cf.UpVector.X) * size.Y + math.abs(cf.LookVector.X) * size.Z
	local z = math.abs(cf.RightVector.Z) * size.X + math.abs(cf.UpVector.Z) * size.Y + math.abs(cf.LookVector.Z) * size.Z
	return math.max(x, z)
end

local function blockers(point: Vector3): { [BasePart]: true }
	local params = OverlapParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local runtime = workspace:FindFirstChild(World.Runtime.Root)
	params.FilterDescendantsInstances = if runtime then { runtime } else {}
	local width = RAMPAGE.BodyRadiusStuds * 2
	local box = CFrame.new(point + Vector3.new(0, RAMPAGE.ClearFloorStuds + RAMPAGE.ClearHeightStuds / 2, 0))
	local found = {}
	for _, part in workspace:GetPartBoundsInBox(box, Vector3.new(width, RAMPAGE.ClearHeightStuds, width), params) do
		if part.Anchored and part.CanCollide and footprint(part) >= RAMPAGE.ClearBigStuds then
			found[part] = true
		end
	end
	return found
end

-- What already touches the body at the start is ignored for one body width, so the guardian can step away from it.
local function clearWalk(from: Vector3, goal: Vector3): boolean
	local line = flat(goal - from)
	local steps = math.max(1, math.ceil(line.Magnitude / RAMPAGE.ClearStepStuds))
	local touching = blockers(from)
	for step = 1, steps do
		local share = step / steps
		local near = line.Magnitude * share <= RAMPAGE.BodyRadiusStuds * 2
		for part in blockers(from:Lerp(goal, share)) do
			if not (near and touching[part]) then
				return false
			end
		end
	end
	return true
end

local function openEdges(): { Vector3 }
	local center = plazaCenter()
	local open = {}
	for _, point in edges() do
		local ring = center + flat(point - center).Unit * RAMPAGE.RoamStuds
		if clearWalk(point, Vector3.new(ring.X, point.Y, ring.Z)) then
			table.insert(open, point)
		end
	end
	return if #open > 0 then open else edges()
end

local function edgePoint(random: Random): Vector3
	local list = openEdges()
	return list[random:NextInteger(1, #list)]
end

local function nearestEdge(position: Vector3): Vector3
	local best: Vector3? = nil
	local bestClear = false
	for _, point in edges() do
		local clear = clearWalk(position, point)
		local closer = best == nil or flat(point - position).Magnitude < flat((best :: Vector3) - position).Magnitude
		if (clear and not bestClear) or (clear == bestClear and closer) then
			best, bestClear = point, clear
		end
	end
	return best :: Vector3
end

local function districtFor(ctx: any): string
	local reaches = {}
	for _, actor in ctx.actors() do
		table.insert(reaches, (actor.Data :: Types.PlayerData).Reach)
	end
	return CityEventRules.reached(Districts.Order, reaches)
end

local function needFor(state: any): number
	return CityEventRules.bonksNeeded(state.Present)
end

local function publishInfo(run: any)
	local state = run.State
	run.Info.Bonks = state.Total
	run.Info.Need = needFor(state)
	run.Info.Phase = state.Phase
	context.publish()
end

local function setPhase(run: any, phase: string, guardianState: string)
	local state = run.State
	state.Phase = phase
	GuardianService.drive(state.Guardian, state.Position, state.Facing, guardianState :: any)
	publishInfo(run)
end

local function walk(state: any, goal: Vector3, speed: number, dt: number): boolean
	local offset = flat(goal - state.Position)
	local distance = offset.Magnitude
	if distance < 1e-3 then
		return true
	end
	local stepLength = math.min(distance, speed * dt)
	state.Position += offset / distance * stepLength
	state.Facing = facingOf(offset)
	GuardianService.drive(state.Guardian, state.Position, state.Facing)
	state.Position = Vector3.new(state.Position.X, state.Guardian.Position.Y, state.Position.Z)
	return stepLength >= distance - 1e-3
end

local function leaveSeconds(state: any): number
	return flat(state.Edge - state.Position).Magnitude / (RAMPAGE.WalkSpeed * RAMPAGE.LeaveSpeedFactor) + RAMPAGE.BowSeconds
end

local function swat(run: any)
	local state = run.State
	for _, actor in ActorService.all() do
		local position = actor:getPosition()
		if actor.Data and position and flat(position - state.Position).Magnitude <= RAMPAGE.SwatRadiusStuds and not SprintService.isStunned(actor) then
			SprintService.stun(actor, RAMPAGE.SwatStunSeconds)
			if actor.Player then
				Net.fire("Bonked", actor.Player, state.Position, RAMPAGE.SwatStunSeconds)
			end
		end
	end
end

local function pay(run: any)
	local state = run.State
	local tokens, top = CityEventRules.rampageTokens(state.Bonks)
	state.Top = top
	for userId, amount in tokens do
		local actor = ActorService.byUserId(userId)
		if actor and actor.Data then
			EconomyService.add(actor, "BossTokens", amount, "rampage", ID)
			context.notify(actor, if userId == top then "Events.You.RampageTop" else "Events.You.RampageTokens", { tokens = amount, guardian = run.Info.Guardian })
		end
	end
end

local function bonkGuardian(run: any, bonker: Actor)
	local state = run.State
	if active ~= run or not BONKABLE[state.Phase] or not bonker.Data then
		return
	end
	local entry = state.Bonks[bonker.UserId] or { Count = 0, At = 0 }
	entry.Count += 1
	entry.At = context.now()
	state.Bonks[bonker.UserId] = entry
	state.Total += 1
	context.join(run, bonker)
	if state.Total >= needFor(state) then
		local now = context.now()
		state.PhaseUntil = now + RAMPAGE.BowSeconds
		state.Edge = nearestEdge(state.Position)
		run.EndsAt = math.max(run.EndsAt, state.PhaseUntil + leaveSeconds(state))
		setPhase(run, "bow", "celebrate")
		pay(run)
	else
		publishInfo(run)
	end
end

local function present(state: any)
	local count = 0
	for _, actor in context.actors() do
		local position = actor:getPosition()
		if state.Bonks[actor.UserId] or (position and inPlaza(position, RAMPAGE.PresentMarginStuds)) then
			count += 1
		end
	end
	if count > state.Present then
		state.Present = count
		return true
	end
	return false
end

-- A quarter turn at most from where it stands, so the straight walk there stays off the fountain.
-- The plaza holds a stage, a kiosk and the fountain: a goal is kept only if the giant body walks there without clipping one.
local function roamGoal(random: Random, from: Vector3): Vector3
	local offset = flat(from - plazaCenter())
	for _ = 1, RAMPAGE.RoamTries do
		local angle = math.atan2(offset.Z, offset.X) + random:NextNumber(-math.pi / 2, math.pi / 2)
		local reach = random:NextNumber(RAMPAGE.RoamMinStuds, RAMPAGE.RoamStuds)
		local goal = plazaCenter() + Vector3.new(math.cos(angle) * reach, 0, math.sin(angle) * reach)
		goal = Vector3.new(goal.X, from.Y, goal.Z)
		if clearWalk(from, goal) then
			return goal
		end
	end
	return from
end

local function nextSwat(random: Random, now: number): number
	return now + random:NextNumber(RAMPAGE.SwatEverySeconds[1], RAMPAGE.SwatEverySeconds[2])
end

function GuardianRampage.canRun(ctx: any): boolean
	if #ctx.actors() == 0 then
		return false
	end
	return GuardianSpecs.kindFor(GuardianBuild, districtFor(ctx), 1) ~= nil
end

function GuardianRampage.prepare(ctx: any, run: any)
	context = ctx
	local district = districtFor(ctx)
	local row = Districts.ById[district]
	run.State = { District = district, Kind = GuardianSpecs.kindFor(GuardianBuild, district, 1), Phase = "waiting", Bonks = {}, Total = 0, Present = 1 }
	run.Marker = plazaCenter()
	run.Radius = RAMPAGE.RoamStuds
	run.Info = { District = district, Guardian = row.Guardian, Bonks = 0, Need = CityEventRules.bonksNeeded(1), Phase = "waiting" }
end

function GuardianRampage.start(ctx: any, run: any): boolean
	local state = run.State
	if not state.Kind then
		return false
	end
	local random: Random = ctx.random()
	local edge = edgePoint(random)
	state.Edge = edge
	state.Position = edge
	state.Facing = facingOf(flat(plazaCenter() - edge))
	state.Guardian = GuardianService.addDriven(GUARDIAN_ID, state.Kind, state.District, edge, RAMPAGE.Scale)
	state.Goal = roamGoal(random, edge)
	state.NextSwat = math.huge
	active = run
	present(state)
	setPhase(run, "enter", "return")
	return true
end

function GuardianRampage.step(ctx: any, run: any, now: number, dt: number)
	local state = run.State
	local random: Random = ctx.random()
	if present(state) then
		publishInfo(run)
	end
	local phase = state.Phase
	if phase ~= "bow" and phase ~= "leave" and now >= run.EndsAt then
		state.Edge = nearestEdge(state.Position)
		run.EndsAt = now + leaveSeconds(state)
		setPhase(run, "leave", "return")
		return
	end
	if phase == "enter" then
		if walk(state, state.Goal, RAMPAGE.WalkSpeed, dt) then
			state.NextSwat = nextSwat(random, now)
			state.PhaseUntil = now + random:NextNumber(RAMPAGE.RoamPauseSeconds[1], RAMPAGE.RoamPauseSeconds[2])
			state.Goal = nil
			setPhase(run, "roam", "alert")
		end
	elseif phase == "roam" then
		if now >= state.NextSwat then
			state.PhaseUntil = now + RAMPAGE.WindupSeconds
			setPhase(run, "windup", "windup")
		elseif state.Goal then
			if walk(state, state.Goal, RAMPAGE.WalkSpeed, dt) then
				state.Goal = nil
				state.PhaseUntil = now + random:NextNumber(RAMPAGE.RoamPauseSeconds[1], RAMPAGE.RoamPauseSeconds[2])
				GuardianService.drive(state.Guardian, state.Position, state.Facing, "alert")
			end
		elseif now >= state.PhaseUntil then
			state.Goal = roamGoal(random, state.Position)
			GuardianService.drive(state.Guardian, state.Position, state.Facing, "return")
		end
	elseif phase == "windup" then
		if now >= state.PhaseUntil then
			state.PhaseUntil = now + RAMPAGE.SwatSeconds
			setPhase(run, "swat", "lunge")
			swat(run)
		end
	elseif phase == "swat" then
		if now >= state.PhaseUntil then
			state.NextSwat = nextSwat(random, now)
			state.PhaseUntil = now
			state.Goal = nil
			setPhase(run, "roam", "alert")
		end
	elseif phase == "bow" then
		if now >= state.PhaseUntil then
			state.Edge = nearestEdge(state.Position)
			run.EndsAt = math.max(run.EndsAt, now + leaveSeconds(state))
			setPhase(run, "leave", "return")
		end
	elseif phase == "leave" then
		if walk(state, state.Edge, RAMPAGE.WalkSpeed * RAMPAGE.LeaveSpeedFactor, dt) then
			run.Done = true
		end
	end
end

function GuardianRampage.finish(_ctx: any, run: any, _outcome: string)
	if active == run then
		active = nil
	end
	local state = run.State
	if not state then
		return
	end
	if state.Guardian then
		GuardianService.removeDriven(GUARDIAN_ID)
		state.Guardian = nil
	end
	local tired = state.Total >= needFor(state)
	if tired then
		local top = state.Top and ActorService.byUserId(state.Top)
		run.Result = { Key = "Events.Result.guardian_rampage", Values = { guardian = run.Info.Guardian, player = if top then context.nameOf(top) else "" } }
	else
		run.Result = { Key = "Events.Result.guardian_rampage_left", Values = { guardian = run.Info.Guardian } }
	end
end

function GuardianRampage.setup(ctx: any)
	context = ctx
	ShowcaseService.addBonkKind({
		Name = "rampage",
		find = function(_bonker: Actor, at: Vector3, _range: number)
			local run = active
			if not run or not run.State or not BONKABLE[run.State.Phase] then
				return {}
			end
			local state = run.State
			local offset = flat(at - state.Position)
			local reach = math.min(offset.Magnitude, RAMPAGE.BodyRadiusStuds)
			local point = state.Position + (if offset.Magnitude > 1e-3 then offset.Unit * reach else Vector3.zero)
			return {
				{
					Kind = "rampage",
					Key = GUARDIAN_ID,
					Position = point,
					hit = function(by: Actor)
						bonkGuardian(run, by)
					end,
				},
			}
		end,
	})
end

function GuardianRampage.teardown(_ctx: any)
	GuardianService.removeDriven(GUARDIAN_ID)
end

function GuardianRampage.describe(_ctx: any, run: any): any
	if not run or run.Id ~= ID or not run.State then
		return nil
	end
	local state = run.State
	local bonks = {}
	for userId, entry in state.Bonks do
		bonks[tostring(userId)] = entry.Count
	end
	return {
		District = state.District,
		Kind = state.Kind,
		Phase = state.Phase,
		Total = state.Total,
		Need = needFor(state),
		Present = state.Present,
		Bonks = bonks,
		At = if state.Position then { state.Position.X, state.Position.Y, state.Position.Z } else nil,
	}
end

return GuardianRampage
