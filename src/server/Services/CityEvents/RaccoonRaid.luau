--!strict
local CollectionService = game:GetService("CollectionService")
local PathfindingService = game:GetService("PathfindingService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local CityEventRules = require(Shared.CityEventRules)
local Log = require(Shared.Log)
local PlotFrame = require(Shared.PlotFrame)
local Types = require(Shared.Types)
local Events = require(Shared.Config.Events) :: any
local Pets = require(Shared.Config.Pets) :: any
local Roles = require(Shared.Config.Roles) :: any
local Showcase = require(Shared.Config.Showcase) :: any
local World = require(Shared.Config.World) :: any
local Services = script.Parent.Parent
local ActorService = require(Services.ActorService)
local EconomyService = require(Services.EconomyService)
local PetService = require(Services.PetService)
local PlotService = require(Services.PlotService)
local ResidentService = require(Services.ResidentService)
local RoleService = require(Services.RoleService)
local ShowcaseService = require(Services.ShowcaseService)
local StateService = require(Services.StateService)
local StatsService = require(Services.StatsService)

local RaccoonRaid = {}

type Actor = Types.Actor
type Path = { Vector3 }
type Taken = { OwnerId: number, Uid: string, PetId: string, Plot: number, Slot: number }
type Raccoon = {
	Id: number,
	Plot: number,
	Slot: number,
	Root: BasePart?,
	Route: { Path }?,
	Leg: number,
	Along: number,
	Speed: number,
	Phase: string,
	PhaseUntil: number?,
	SpawnAt: number,
	Taken: Taken?,
	Rewarded: boolean,
}
type Hold = { Key: string, OwnerId: number, Uid: string, PetId: string, Plot: number, Slot: number, Until: number, Bonks: number }

local TAG = "RaccoonRaid"
local ID = "raccoon_raid"
local STASH_TAG = "RaccoonStash"
local GRATE_TAG = "SewerGrate"
local STASH_WORLD = "RaccoonStash"
local RULES = Showcase.Rules
local RACCOON = Events.Play.Raccoons
local SECONDS_PER_MINUTE = 60
local SHOWN = { out = true, sneak = true, grab = true, flee = true, leave = true, bonked = true }
local BONKABLE = { out = true, sneak = true, grab = true, flee = true, leave = true }

local holds: { [string]: Hold } = {}
local holdCount = 0
local pathCache: { [string]: Path | false } = {}
local active: any = nil
local context: any = nil

local function vector(v: Vector3): { number }
	return { v.X, v.Y, v.Z }
end

local function petName(id: string): string
	local row = Pets.ById[id]
	return if row then row.Name else id
end

local function plotPoint(plot: number, across: number, along: number): Vector3
	return PlotFrame.point(World.Plots[plot], World.GroundY, across, along)
end

local function gateOf(plot: number): Vector3
	local gate = World.PlotLayout.FrontGate
	return plotPoint(plot, gate[1], gate[2])
end

local function grates(): { Vector3 }
	local list = {}
	for _, part in CollectionService:GetTagged(GRATE_TAG) do
		if part:IsA("BasePart") then
			table.insert(list, part.Position)
		end
	end
	return list
end

local function nearest(points: { Vector3 }, to: Vector3): Vector3?
	local best: Vector3? = nil
	local bestDistance = math.huge
	for _, point in points do
		local distance = Vector2.new(point.X - to.X, point.Z - to.Z).Magnitude
		if distance < bestDistance then
			best, bestDistance = point, distance
		end
	end
	return best
end

local function pathBetween(key: string, from: Vector3, to: Vector3): Path?
	local cached = pathCache[key]
	if cached ~= nil then
		return if cached then cached else nil
	end
	local agent = RACCOON.PathAgent
	local path = PathfindingService:CreatePath({ AgentRadius = agent.RadiusStuds, AgentHeight = agent.HeightStuds, AgentCanJump = agent.CanJump })
	local ok = pcall(function()
		path:ComputeAsync(from, to)
	end)
	if not ok or path.Status ~= Enum.PathStatus.Success then
		pathCache[key] = false
		Log.warn(TAG, "no raccoon path for %s", key)
		return nil
	end
	local points: Path = {}
	for _, waypoint in path:GetWaypoints() do
		table.insert(points, waypoint.Position)
	end
	pathCache[key] = points
	return points
end

local function routeFor(plot: number, slot: number, grate: Vector3): { Path }?
	local stand = ShowcaseService.standPosition(plot, slot)
	if not stand then
		return nil
	end
	local gate = gateOf(plot)
	local front = World.PlotLayout.FrontGate
	local outside = plotPoint(plot, front[1], front[2] - RACCOON.OutsideStuds)
	local toward = Vector3.new(gate.X - stand.X, 0, gate.Z - stand.Z)
	local beside = stand + (if toward.Magnitude > 1e-3 then toward.Unit else Vector3.zero) * RACCOON.StandOffsetStuds
	local key = `{math.floor(grate.X)},{math.floor(grate.Z)}`
	local legs = {
		pathBetween(`{key}>front{plot}`, grate, outside),
		pathBetween(`gate{plot}>stand{plot}.{slot}`, gate, beside),
		pathBetween(`stand{plot}.{slot}>gate{plot}`, beside, gate),
		pathBetween(`front{plot}>{key}`, outside, grate),
	}
	for index = 1, 4 do
		if not legs[index] then
			return nil
		end
	end
	local inward: Path = { outside }
	table.move(legs[2] :: Path, 1, #(legs[2] :: Path), 2, inward)
	local outward: Path = { gate }
	table.move(legs[4] :: Path, 1, #(legs[4] :: Path), 2, outward)
	return { legs[1] :: Path, inward, legs[3] :: Path, outward }
end

local function targets(): { { Plot: number, Slot: number } }
	local list = {}
	for plot = 1, #World.Plots do
		local slots = {}
		for slot = 1, ShowcaseService.standCount(plot) do
			if ShowcaseService.raccoonMay(plot, slot) then
				table.insert(slots, slot)
			end
		end
		if #slots > 0 then
			table.insert(list, { Plot = plot, Slot = slots[math.random(1, #slots)] })
		end
	end
	return list
end

local function publishStash()
	local rows = {}
	for key, hold in holds do
		table.insert(rows, { Key = key, Owner = hold.OwnerId, Pet = hold.PetId, Until = hold.Until, Bonks = hold.Bonks, Need = RULES.RaccoonBonksToFreeStash })
	end
	table.sort(rows, function(a, b)
		return a.Key < b.Key
	end)
	StateService.setWorld({ STASH_WORLD }, rows)
end

local function setPetAway(taken: Taken, on: boolean)
	if taken.OwnerId ~= 0 then
		local owner = ActorService.byUserId(taken.OwnerId)
		if owner and owner.Data then
			PetService.setAway(owner, taken.Uid, on)
		end
	else
		ResidentService.setAway(taken.Plot, taken.Slot, on)
	end
	if not on then
		ShowcaseService.markSafe(taken.Plot, taken.Slot)
	end
end

local function freeHold(hold: Hold, by: Actor?)
	holds[hold.Key] = nil
	setPetAway({ OwnerId = hold.OwnerId, Uid = hold.Uid, PetId = hold.PetId, Plot = hold.Plot, Slot = hold.Slot }, false)
	local owner = if hold.OwnerId ~= 0 then ActorService.byUserId(hold.OwnerId) else nil
	if owner and context then
		if not by then
			context.notify(owner, "Events.You.PetBack", { pet = petName(hold.PetId) })
		elseif by ~= owner then
			context.notify(owner, "Events.You.PetFreedBy", { player = context.nameOf(by), pet = petName(hold.PetId) })
		end
	end
	if by and by.Data then
		StatsService.add(by, "pets_saved")
		RoleService.count(by, "pets_saved")
		if context then
			context.notify(by, "Events.You.StashFreed", { pet = petName(hold.PetId) })
		end
	end
	publishStash()
end

local function rootPart(id: number, at: Vector3): BasePart
	local part = Instance.new("Part")
	part.Name = `Raccoon{id}`
	part.Size = Vector3.new(2, 1, 2)
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Transparency = 1
	part.CastShadow = false
	part.CFrame = CFrame.new(at + Vector3.new(0, 0.5, 0))
	part:SetAttribute("Kind", "raccoon")
	return part
end

local function setPhase(raccoon: Raccoon, phase: string)
	raccoon.Phase = phase
	if raccoon.Root then
		raccoon.Root:SetAttribute("Phase", phase)
	end
end

local function startLeg(raccoon: Raccoon, leg: number, speed: number)
	raccoon.Leg = leg
	raccoon.Along = 0
	raccoon.Speed = speed
end

-- Moves along the current leg; true when its end is reached.
local function walk(raccoon: Raccoon, dt: number): boolean
	local route = raccoon.Route :: { Path }
	local path = route[raccoon.Leg]
	local root = raccoon.Root :: BasePart
	local remaining = raccoon.Speed * dt
	local position = root.Position
	local index = raccoon.Along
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
	raccoon.Along = index
	local heading = Vector3.new(position.X - root.Position.X, 0, position.Z - root.Position.Z)
	root.CFrame = if heading.Magnitude > 1e-3 then CFrame.lookAt(position, position + heading) else CFrame.new(position) * root.CFrame.Rotation
	return path[index + 1] == nil
end

local function leave(raccoon: Raccoon)
	if raccoon.Leg <= 2 then
		startLeg(raccoon, 4, RACCOON.WalkSpeed * RACCOON.LeaveSpeedFactor)
	else
		raccoon.Speed = RACCOON.WalkSpeed * RACCOON.LeaveSpeedFactor
	end
	setPhase(raccoon, "leave")
end

local function publishRaccoons(run: any)
	local rows = {}
	for _, raccoon in run.State.Raccoons do
		if raccoon.Root and SHOWN[raccoon.Phase] then
			table.insert(rows, { Id = raccoon.Id, Phase = raccoon.Phase, Plot = raccoon.Plot, Slot = raccoon.Slot, Pet = if raccoon.Taken then raccoon.Taken.PetId else nil, Channel = if raccoon.Phase == "grab" then raccoon.PhaseUntil else nil })
		end
	end
	run.Info.Raccoons = rows
	run.Info.Bonked = run.State.Bonked
	run.Info.Saved = run.State.Saved
	run.Info.Taken = run.State.Escaped
	run.Info.Total = #run.State.Raccoons
	context.publish()
end

local function bonkRaccoon(run: any, raccoon: Raccoon, bonker: Actor)
	if not BONKABLE[raccoon.Phase] or not bonker.Data then
		return
	end
	local now = context.now()
	local taken = raccoon.Taken
	if taken then
		setPetAway(taken, false)
		raccoon.Taken = nil
		run.State.Saved += 1
		StatsService.add(bonker, "pets_saved")
		RoleService.count(bonker, "pets_saved")
		local owner = if taken.OwnerId ~= 0 then ActorService.byUserId(taken.OwnerId) else nil
		if owner and owner ~= bonker then
			context.notify(owner, "Events.You.PetSavedBy", { player = context.nameOf(bonker), pet = petName(taken.PetId) })
		end
	end
	if not raccoon.Rewarded then
		raccoon.Rewarded = true
		local cash = context.incomeCash(bonker, Events.Rewards.RaccoonBonkCashIncomeSeconds)
		local gems = Events.Rewards.RaccoonBonkGems
		EconomyService.add(bonker, "Cash", cash, "raccoon_bonk", ID)
		EconomyService.add(bonker, "Gems", gems, "raccoon_bonk", ID)
		context.notify(bonker, if taken then "Events.You.RaccoonSaved" else "Events.You.RaccoonBonked", { amount = cash, gems = gems, pet = if taken then petName(taken.PetId) else "" })
	end
	run.State.Bonked += 1
	context.join(run, bonker)
	raccoon.PhaseUntil = now + RACCOON.FlopSeconds
	setPhase(raccoon, "bonked")
	publishRaccoons(run)
end

local function escape(run: any, raccoon: Raccoon)
	local taken = raccoon.Taken
	raccoon.Taken = nil
	if taken then
		run.State.Escaped += 1
		holdCount += 1
		local key = `hold_{holdCount}`
		holds[key] = { Key = key, OwnerId = taken.OwnerId, Uid = taken.Uid, PetId = taken.PetId, Plot = taken.Plot, Slot = taken.Slot, Until = context.now() + RULES.RaccoonHoldMinutes * SECONDS_PER_MINUTE, Bonks = 0 }
		local owner = if taken.OwnerId ~= 0 then ActorService.byUserId(taken.OwnerId) else nil
		if owner then
			context.notify(owner, "Events.You.PetHeld", { pet = petName(taken.PetId), minutes = RULES.RaccoonHoldMinutes })
		end
		publishStash()
	end
	setPhase(raccoon, "gone")
	if raccoon.Root then
		raccoon.Root:Destroy()
		raccoon.Root = nil
	end
end

local function grab(run: any, raccoon: Raccoon)
	local plot, slot = raccoon.Plot, raccoon.Slot
	local pet = ShowcaseService.petAt(plot, slot)
	if not pet or not ShowcaseService.raccoonMay(plot, slot) then
		startLeg(raccoon, 3, RACCOON.WalkSpeed)
		leave(raccoon)
		return
	end
	local owner = PlotService.ownerOf(plot)
	raccoon.Taken = { OwnerId = if owner then owner.UserId else 0, Uid = pet.Uid, PetId = pet.Id, Plot = plot, Slot = slot }
	setPetAway(raccoon.Taken :: Taken, true)
	if owner then
		context.notify(owner, "Events.You.PetTaken", { pet = petName(pet.Id) })
	end
	startLeg(raccoon, 3, RULES.RaccoonCarrySpeed)
	setPhase(raccoon, "flee")
end

local function stepRaccoon(run: any, raccoon: Raccoon, now: number, dt: number)
	local phase = raccoon.Phase
	if phase == "waiting" then
		if now >= raccoon.SpawnAt and raccoon.Route then
			local start = raccoon.Route[1][1]
			local root = rootPart(raccoon.Id, start)
			root.Parent = context.folder()
			raccoon.Root = root
			raccoon.PhaseUntil = now + RACCOON.OutSeconds
			setPhase(raccoon, "out")
			publishRaccoons(run)
		end
	elseif phase == "out" then
		if now >= (raccoon.PhaseUntil :: number) then
			startLeg(raccoon, 1, RACCOON.WalkSpeed)
			setPhase(raccoon, "sneak")
			publishRaccoons(run)
		end
	elseif phase == "sneak" then
		if walk(raccoon, dt) then
			if raccoon.Leg == 1 then
				startLeg(raccoon, 2, RACCOON.WalkSpeed)
			else
				raccoon.PhaseUntil = now + RULES.RaccoonChannelSeconds
				ShowcaseService.raiseAlarm(raccoon.Plot, raccoon.Slot)
				setPhase(raccoon, "grab")
				publishRaccoons(run)
			end
		end
	elseif phase == "grab" then
		if now >= (raccoon.PhaseUntil :: number) then
			grab(run, raccoon)
			publishRaccoons(run)
		end
	elseif phase == "flee" or phase == "leave" then
		if walk(raccoon, dt) then
			if raccoon.Leg == 3 then
				startLeg(raccoon, 4, raccoon.Speed)
			else
				escape(run, raccoon)
				publishRaccoons(run)
			end
		end
	elseif phase == "bonked" then
		if now >= (raccoon.PhaseUntil :: number) then
			setPhase(raccoon, "gone")
			if raccoon.Root then
				raccoon.Root:Destroy()
				raccoon.Root = nil
			end
			publishRaccoons(run)
		end
	end
end

function RaccoonRaid.canRun(_ctx: any): boolean
	return #targets() > 0
end

function RaccoonRaid.prepare(ctx: any, run: any)
	context = ctx
	active = run
	run.State = { Raccoons = {} :: { Raccoon }, Bonked = 0, Saved = 0, Escaped = 0, Ending = false }
	run.Info = { Raccoons = {}, Bonked = 0, Saved = 0, Taken = 0, Total = 0 }
	local list = targets()
	local random: Random = ctx.random()
	for index = #list, 2, -1 do
		local other = random:NextInteger(1, index)
		list[index], list[other] = list[other], list[index]
	end
	local count = CityEventRules.raccoonCount(#list)
	local points = grates()
	local center = Vector3.zero
	for index = 1, count do
		local target = list[index]
		local raccoon: Raccoon = { Id = index, Plot = target.Plot, Slot = target.Slot, Root = nil, Route = nil, Leg = 1, Along = 0, Speed = RACCOON.WalkSpeed, Phase = "waiting", PhaseUntil = nil, SpawnAt = math.huge, Taken = nil, Rewarded = false }
		table.insert(run.State.Raccoons, raccoon)
		center += gateOf(target.Plot)
	end
	run.Marker = if count > 0 then center / count else nil
	run.Info.Total = count
	-- Paths are worked out while the warning runs: a path search yields, and the event's tick must not.
	task.spawn(function()
		for _, raccoon in run.State.Raccoons do
			local grate = nearest(points, gateOf(raccoon.Plot))
			raccoon.Route = if grate then routeFor(raccoon.Plot, raccoon.Slot, grate) else nil
			if not raccoon.Route then
				raccoon.Phase = "gone"
			end
		end
	end)
end

function RaccoonRaid.start(ctx: any, run: any): boolean
	if #run.State.Raccoons == 0 then
		return false
	end
	local now = ctx.now()
	for index, raccoon in run.State.Raccoons do
		raccoon.SpawnAt = now + (index - 1) * RACCOON.SpawnEverySeconds
	end
	return true
end

function RaccoonRaid.step(ctx: any, run: any, now: number, dt: number)
	local state = run.State
	if not state.Ending and now >= run.EndsAt then
		state.Ending = true
		run.EndsAt = now + RACCOON.EndGraceSeconds
		for _, raccoon in state.Raccoons do
			if raccoon.Phase == "waiting" then
				raccoon.Phase = "gone"
			elseif raccoon.Phase == "out" or raccoon.Phase == "sneak" or raccoon.Phase == "grab" then
				if raccoon.Phase == "out" then
					startLeg(raccoon, 1, RACCOON.WalkSpeed)
				end
				leave(raccoon)
			end
		end
		publishRaccoons(run)
	end
	local left = 0
	for _, raccoon in state.Raccoons do
		if raccoon.Phase ~= "gone" then
			stepRaccoon(run, raccoon, now, dt)
		end
		if raccoon.Phase ~= "gone" then
			left += 1
		end
	end
	if left == 0 then
		run.Done = true
	end
end

function RaccoonRaid.sync(_ctx: any, run: any): { any }
	local rows = {}
	for _, raccoon in run.State.Raccoons do
		local root = raccoon.Root
		if root then
			local look = root.CFrame.LookVector
			table.insert(rows, { "raccoon", raccoon.Id, root.Position.X, root.Position.Y - root.Size.Y / 2, root.Position.Z, math.atan2(-look.X, -look.Z) })
		end
	end
	return rows
end

function RaccoonRaid.finish(_ctx: any, run: any, _outcome: string)
	if active == run then
		active = nil
	end
	local state = run.State
	if not state then
		return
	end
	for _, raccoon in state.Raccoons do
		if raccoon.Taken then
			setPetAway(raccoon.Taken :: Taken, false)
			raccoon.Taken = nil
		end
		if raccoon.Root then
			raccoon.Root:Destroy()
			raccoon.Root = nil
		end
		raccoon.Phase = "gone"
	end
	run.Info.Raccoons = {}
	run.Result = { Key = "Events.Result.raccoon_raid", Values = { bonked = state.Bonked, saved = state.Saved, taken = state.Escaped } }
end

function RaccoonRaid.always(_ctx: any, now: number)
	for _, hold in holds do
		if now >= hold.Until then
			freeHold(hold, nil)
		elseif hold.OwnerId ~= 0 and not ActorService.byUserId(hold.OwnerId) then
			holds[hold.Key] = nil
			publishStash()
		end
	end
end

local function stashTarget(bonker: Actor, at: Vector3): Vector3?
	local mine = false
	local patrol = bonker.Data ~= nil and (bonker.Data :: Types.PlayerData).Role == "patrol"
	for _, hold in holds do
		if hold.OwnerId == bonker.UserId or patrol then
			mine = true
			break
		end
	end
	if not mine then
		return nil
	end
	for _, part in CollectionService:GetTagged(STASH_TAG) do
		if part:IsA("BasePart") then
			local localAt = part.CFrame:PointToObjectSpace(at)
			local half = part.Size / 2
			local clamped = Vector3.new(math.clamp(localAt.X, -half.X, half.X), math.clamp(localAt.Y, -half.Y, half.Y), math.clamp(localAt.Z, -half.Z, half.Z))
			return part.CFrame:PointToWorldSpace(clamped)
		end
	end
	return nil
end

local function bonkStash(bonker: Actor)
	local patrol = bonker.Data ~= nil and (bonker.Data :: Types.PlayerData).Role == "patrol"
	local freed = {}
	for _, hold in holds do
		if hold.OwnerId == bonker.UserId or patrol then
			hold.Bonks += 1
			if hold.Bonks >= RULES.RaccoonBonksToFreeStash then
				table.insert(freed, hold)
			elseif context then
				context.notify(bonker, "Events.You.StashBonk", { left = RULES.RaccoonBonksToFreeStash - hold.Bonks })
			end
		end
	end
	for _, hold in freed do
		freeHold(hold, bonker)
	end
	publishStash()
end

function RaccoonRaid.setup(ctx: any)
	context = ctx
	assert(Roles.ById.patrol, "the stash rule names the patrol role")
	publishStash()
	ShowcaseService.addBonkKind({
		Name = "raccoon",
		find = function(_bonker: Actor, _at: Vector3, _range: number)
			local list = {}
			local run = active
			if run and run.State then
				for _, raccoon in run.State.Raccoons do
					local root = raccoon.Root
					if root and BONKABLE[raccoon.Phase] then
						table.insert(list, {
							Kind = "raccoon",
							Key = tostring(raccoon.Id),
							Position = root.Position,
							hit = function(by: Actor)
								bonkRaccoon(run, raccoon, by)
							end,
						})
					end
				end
			end
			return list
		end,
	})
	ShowcaseService.addBonkKind({
		Name = "raccoon_stash",
		find = function(bonker: Actor, at: Vector3, _range: number)
			local spot = stashTarget(bonker, at)
			if not spot then
				return {}
			end
			return { { Kind = "raccoon_stash", Key = "stash", Position = spot, hit = bonkStash } }
		end,
	})
end

function RaccoonRaid.holds(): { [string]: any }
	local list = {}
	for key, hold in holds do
		list[key] = table.clone(hold)
	end
	return list
end

function RaccoonRaid.action(ctx: any, run: any, arguments: any, _actor: Actor): any
	if arguments.Action == "expire" then
		for _, hold in holds do
			hold.Until = ctx.now()
		end
		return RaccoonRaid.holds()
	end
	-- Test only: skip the walk so a gate test can bonk a raccoon holding a pet, or fill the stash, in one step.
	if arguments.Action == "grab" or arguments.Action == "escape" then
		if not run or run.Id ~= ID or not run.State then
			error("no raccoon raid is running", 0)
		end
		for _, raccoon in run.State.Raccoons do
			local free = raccoon.Route ~= nil and not raccoon.Taken and (raccoon.Phase == "waiting" or BONKABLE[raccoon.Phase] == true)
			if arguments.Action == "grab" and free then
				if not raccoon.Root then
					local root = rootPart(raccoon.Id, ShowcaseService.standPosition(raccoon.Plot, raccoon.Slot) or raccoon.Route[1][1])
					root.Parent = ctx.folder()
					raccoon.Root = root
				end
				grab(run, raccoon)
			elseif arguments.Action == "escape" and raccoon.Taken then
				escape(run, raccoon)
			end
		end
		publishRaccoons(run)
		return RaccoonRaid.describe(ctx, run)
	end
	error("unknown raccoon action " .. tostring(arguments.Action), 0)
end

function RaccoonRaid.describe(_ctx: any, run: any): any
	local raccoons = {}
	if run and run.Id == ID and run.State then
		for _, raccoon in run.State.Raccoons do
			table.insert(raccoons, { Id = raccoon.Id, Plot = raccoon.Plot, Slot = raccoon.Slot, Phase = raccoon.Phase, Route = raccoon.Route ~= nil, Taken = raccoon.Taken, At = if raccoon.Root then vector(raccoon.Root.Position) else nil })
		end
	end
	return { Raccoons = raccoons, Holds = RaccoonRaid.holds() }
end

return RaccoonRaid
