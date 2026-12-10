--!strict
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local Log = require(Shared.Log)
local Net = require(Shared.Net)
local Signal = require(Shared.Signal)
local Types = require(Shared.Types)
local Balance = require(Shared.Config.Balance) :: any
local Districts = require(Shared.Config.Districts) :: any
local Eggs = require(Shared.Config.Eggs) :: any
local GuardianBuild = require(Shared.Config.GuardianBuild) :: any
local GuardianSpecs = require(Shared.GuardianSpecs)
local World = require(Shared.Config.World) :: any
local ActorService = require(script.Parent.ActorService)
local AdminService = require(script.Parent.AdminService)
local ClockService = require(script.Parent.ClockService)
local EggService = require(script.Parent.EggService)
local SprintService = require(script.Parent.SprintService)
local StateService = require(script.Parent.StateService)

local GuardianService = {}

type Actor = Types.Actor
export type State = "idle" | "alert" | "chase" | "windup" | "lunge" | "return" | "celebrate"
type Guardian = {
	Id: string,
	Kind: string,
	District: string,
	Index: number,
	Center: Vector3,
	Radius: number,
	Speed: number,
	Lunges: boolean,
	Post: Vector3,
	Position: Vector3,
	Facing: number,
	State: State,
	Target: number?,
	ChaseStart: number,
	RestUntil: number,
	Goal: Vector3?,
	PauseUntil: number,
	Until: number,
	NextLunge: number,
	LungeDirection: Vector3,
	Root: BasePart,
	Driven: boolean?,
}

local TAG = "GuardianService"
local POST_TAG = "GuardianPost"
local ROOT_TAG = "Guardian"
local IMMUNE_PATH = { "Session", "ImmuneUntil" }
local TICK_SECONDS: number = 1 / Balance.GuardianTickHz
local ROOT_SIZE = Vector3.new(4, 1, 4)

local guardians: { Guardian } = {}
local connections: { RBXScriptConnection } = {}
local rng = Random.new()
local elapsed = 0
local groundFilter = RaycastParams.new()
groundFilter.FilterType = Enum.RaycastFilterType.Include

GuardianService.Bonked = Signal.new() :: Signal.Signal<Actor, string>

local function flat(vector: Vector3): Vector3
	return Vector3.new(vector.X, 0, vector.Z)
end

local function flatDistance(a: Vector3, b: Vector3): number
	return flat(a - b).Magnitude
end

local function habitatOf(district: string): any
	for _, habitat in World.Habitats do
		if habitat.District == district then
			return habitat
		end
	end
	return nil
end

local function runtimeFolder(): Instance
	local root = workspace:FindFirstChild(World.Runtime.Root)
	if not root then
		root = Instance.new("Folder")
		root.Name = World.Runtime.Root
		root.Parent = workspace
	end
	local folder = (root :: Instance):FindFirstChild("Guardians")
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = "Guardians"
		folder.Parent = root
	end
	return folder :: Instance
end

local function groundAt(position: Vector3): Vector3
	local probe = Balance.GuardianGroundProbeStuds
	local hit = workspace:Raycast(position + Vector3.new(0, probe / 2, 0), Vector3.new(0, -probe, 0), groundFilter)
	if hit then
		return Vector3.new(position.X, hit.Position.Y, position.Z)
	end
	return position
end

function GuardianService.isImmune(actor: Actor): boolean
	local untilTime = StateService.get(actor, IMMUNE_PATH)
	return type(untilTime) == "number" and untilTime > ClockService.now()
end

local function carriesFrom(actor: Actor, district: string): boolean
	for _, eggId in EggService.carried(actor) do
		local row = Eggs.ById[eggId]
		if row and row.District == district then
			return true
		end
	end
	return false
end

local function inHabitat(g: Guardian, position: Vector3, extra: number): boolean
	return flatDistance(position, g.Center) <= g.Radius + extra
end

local function setState(g: Guardian, state: State)
	if g.State == state then
		return
	end
	g.State = state
	g.Root:SetAttribute("State", state)
end

local function setTarget(g: Guardian, userId: number?)
	g.Target = userId
	g.Root:SetAttribute("Target", userId or 0)
end

-- Moves g to the ground under target unless that means climbing a wall; false when blocked.
local function stepTo(g: Guardian, target: Vector3): boolean
	local landing = groundAt(target)
	if landing.Y - g.Position.Y > Balance.GuardianClimbMaxStuds then
		return false
	end
	g.Position = landing
	return true
end

-- True once at the goal, or when a wall stands in the way so the caller can pick another goal.
local function moveToward(g: Guardian, goal: Vector3, speed: number, dt: number): boolean
	local offset = flat(goal - g.Position)
	local distance = offset.Magnitude
	if distance < 1e-3 then
		return true
	end
	local stepLength = math.min(distance, speed * dt)
	local direction = offset / distance
	g.Facing = math.atan2(-direction.X, -direction.Z)
	if not stepTo(g, g.Position + direction * stepLength) then
		return true
	end
	return distance - stepLength <= Balance.GuardianArriveStuds
end

local function face(g: Guardian, point: Vector3)
	local offset = flat(point - g.Position)
	if offset.Magnitude > 1e-3 then
		g.Facing = math.atan2(-offset.X, -offset.Z)
	end
end

local function targetedByOther(g: Guardian, userId: number): boolean
	for _, other in guardians do
		if other ~= g and other.Target == userId then
			return true
		end
	end
	return false
end

local function bonk(g: Guardian, actor: Actor)
	local returned = EggService.returnCarried(actor)
	local caught = actor:getPosition()
	if caught then
		face(g, caught)
	end
	SprintService.stun(actor, Balance.GuardianBonkStunSeconds)
	StateService.set(actor, IMMUNE_PATH, ClockService.now() + Balance.GuardianBonkImmunitySeconds)
	local player = actor.Player
	if player then
		Net.fire("Bonked", player, g.Position, Balance.GuardianBonkStunSeconds)
		Net.fire("Notice", player, if returned == 1 then "Guardian.BonkedOne" else "Guardian.Bonked", { guardian = Districts.ById[g.District].Guardian })
	end
	setTarget(g, nil)
	setState(g, "celebrate")
	g.Until = os.clock() + Balance.GuardianCelebrateSeconds
	GuardianService.Bonked:Fire(actor, g.District)
	Log.info(TAG, "%s bonked %s (%d eggs back to nests)", g.Id, actor.Name, returned)
end

local function endChase(g: Guardian)
	setTarget(g, nil)
	setState(g, "return")
	g.RestUntil = os.clock() + Balance.GuardianChaseRestSeconds
end

local function pickCarrier(g: Guardian, actors: { Actor }): Actor?
	local best: Actor? = nil
	local bestDistance = math.huge
	local bestShared = true
	for _, actor in actors do
		local position = actor:getPosition()
		if position and inHabitat(g, position, 0) and carriesFrom(actor, g.District) and not GuardianService.isImmune(actor) and not SprintService.isStunned(actor) then
			local shared = targetedByOther(g, actor.UserId)
			local distance = flatDistance(position, g.Position)
			if (bestShared and not shared) or (shared == bestShared and distance < bestDistance) then
				best, bestDistance, bestShared = actor, distance, shared
			end
		end
	end
	return best
end

local function nearestVisitor(g: Guardian, actors: { Actor }): Vector3?
	local best: Vector3? = nil
	local bestDistance = math.huge
	for _, actor in actors do
		local position = actor:getPosition()
		if position and inHabitat(g, position, 0) then
			local distance = flatDistance(position, g.Position)
			if distance < bestDistance then
				best, bestDistance = position, distance
			end
		end
	end
	return best
end

local function chaseValid(g: Guardian, now: number): Actor?
	local actor = g.Target and ActorService.byUserId(g.Target)
	if not actor then
		return nil
	end
	local position = actor:getPosition()
	if not position then
		return nil
	end
	if not inHabitat(g, position, Balance.GuardianLeashStuds) then
		return nil
	end
	if now - g.ChaseStart > Balance.GuardianChaseSeconds then
		return nil
	end
	if not carriesFrom(actor, g.District) or GuardianService.isImmune(actor) then
		return nil
	end
	return actor
end

-- Measured from the line along her neck, root to reach: her head is part of her, and the player sees the bonk land there.
local function touches(g: Guardian, actor: Actor): boolean
	local position = actor:getPosition()
	if not position then
		return false
	end
	local row = GuardianSpecs.resolve(GuardianBuild, g.Kind)
	local reach = if row and row.ReachStuds then row.ReachStuds else 0
	local look = Vector3.new(-math.sin(g.Facing), 0, -math.cos(g.Facing))
	local offset = flat(position - g.Position)
	local along = math.clamp(offset:Dot(look), 0, reach)
	return (offset - look * along).Magnitude <= Balance.GuardianTouchStuds
end

local function step(g: Guardian, actors: { Actor }, dt: number)
	local now = os.clock()
	local state = g.State

	if state == "celebrate" then
		if now < g.Until then
			return
		end
		setState(g, "return")
		state = "return"
	end

	if state == "chase" or state == "windup" or state == "lunge" then
		local actor = chaseValid(g, now)
		if not actor then
			endChase(g)
			return
		end
		local position = actor:getPosition() :: Vector3
		if state == "windup" then
			if now >= g.Until then
				setState(g, "lunge")
				g.Until = now + Balance.GuardianLungeSeconds
			end
		elseif state == "lunge" then
			stepTo(g, g.Position + g.LungeDirection * g.Speed * Balance.GuardianLungeSpeedFactor * dt)
			if now >= g.Until then
				setState(g, "chase")
				g.NextLunge = now + Balance.GuardianLungeEverySeconds
			end
		else
			moveToward(g, position, g.Speed, dt)
			if g.Lunges and now >= g.NextLunge then
				local offset = flat(position - g.Position)
				if offset.Magnitude > 1e-3 then
					g.LungeDirection = offset.Unit
					face(g, position)
					setState(g, "windup")
					g.Until = now + Balance.GuardianLungeWindupSeconds
				end
			end
		end
		if touches(g, actor) then
			bonk(g, actor)
		end
		return
	end

	if now >= g.RestUntil then
		local carrier = pickCarrier(g, actors)
		if carrier then
			setTarget(g, carrier.UserId)
			setState(g, "chase")
			g.ChaseStart = now
			g.NextLunge = now + Balance.GuardianLungeEverySeconds
			return
		end
	end

	if state == "return" then
		if moveToward(g, g.Post, g.Speed * Balance.GuardianReturnSpeedFactor, dt) then
			setState(g, "idle")
		end
		return
	end

	local visitor = nearestVisitor(g, actors)
	if visitor then
		setState(g, "alert")
		face(g, visitor)
		return
	end
	setState(g, "idle")
	if g.Goal then
		if moveToward(g, g.Goal, g.Speed * Balance.GuardianWanderSpeedFactor, dt) then
			g.Goal = nil
			local pause = Balance.GuardianWanderPauseSeconds
			g.PauseUntil = now + rng:NextNumber(pause[1], pause[2])
		end
	elseif now >= g.PauseUntil then
		local angle = rng:NextNumber(0, 2 * math.pi)
		local reach = rng:NextNumber(0, Balance.GuardianWanderRadiusStuds)
		g.Goal = g.Post + Vector3.new(math.cos(angle) * reach, 0, math.sin(angle) * reach)
	end
end

local function sync()
	local rows = table.create(#guardians)
	for index, g in guardians do
		rows[index] = { g.Id, g.Position.X, g.Position.Y, g.Position.Z, g.Facing }
	end
	local now = ClockService.now()
	for _, actor in ActorService.all() do
		local player = actor.Player
		if player and StateService.isBooted(actor) then
			Net.fire("GuardianSync", player, now, rows)
		end
	end
end

local function tick(dt: number)
	elapsed += dt
	if elapsed < TICK_SECONDS then
		return
	end
	local stepSeconds = elapsed
	elapsed = 0
	local actors = ActorService.all()
	for _, g in guardians do
		if not g.Driven then
			step(g, actors, stepSeconds)
		end
		g.Root.CFrame = CFrame.new(g.Position) * CFrame.Angles(0, g.Facing, 0)
	end
	if #guardians > 0 then
		sync()
	end
end

local function newGuardian(id: string, district: string, index: number, center: Vector3, radius: number, post: Vector3, root: BasePart): Guardian
	local row = Districts.ById[district]
	return {
		Id = id,
		Kind = GuardianSpecs.kindFor(GuardianBuild, district, index) :: string,
		District = district,
		Index = index,
		Center = center,
		Radius = radius,
		Speed = row.GuardianSpeed,
		Lunges = row.Order >= Balance.GuardianLungeFromDistrictOrder,
		Post = post,
		Position = post,
		Facing = 0,
		State = "idle",
		Target = nil,
		ChaseStart = 0,
		RestUntil = 0,
		Goal = nil,
		PauseUntil = 0,
		Until = 0,
		NextLunge = 0,
		LungeDirection = Vector3.zAxis,
		Root = root,
	}
end

function GuardianService.testGuardian(district: string, center: Vector3, radius: number): any
	return newGuardian("test_" .. district, district, 0, center, radius, center, Instance.new("Part"))
end

function GuardianService.testStep(g: any, actors: { Actor }, dt: number)
	step(g, actors, dt)
end

function GuardianService.testTouches(g: any, actor: Actor): boolean
	return touches(g, actor)
end

local function spawnGuardians()
	local folder = runtimeFolder()
	for _, child in folder:GetChildren() do
		child:Destroy()
	end
	local ground: { Instance } = { workspace.Terrain }
	local world = workspace:FindFirstChild("World")
	if world then
		table.insert(ground, world)
	end
	groundFilter.FilterDescendantsInstances = ground
	local posts = CollectionService:GetTagged(POST_TAG)
	table.sort(posts, function(a, b)
		return tostring(a:GetAttribute("District")) .. tostring(a:GetAttribute("Index")) < tostring(b:GetAttribute("District")) .. tostring(b:GetAttribute("Index"))
	end)
	for _, post in posts do
		local district = post:GetAttribute("District")
		local index = post:GetAttribute("Index")
		local row = type(district) == "string" and Districts.ById[district]
		local kind = type(district) == "string" and type(index) == "number" and GuardianSpecs.kindFor(GuardianBuild, district, index)
		local habitat = type(district) == "string" and habitatOf(district)
		if not (row and kind and habitat and type(index) == "number" and post:IsA("BasePart")) then
			continue
		end
		local districtId = district :: string
		local id = `{district}_{index}`
		local start = groundAt((post :: BasePart).Position)
		local root = Instance.new("Part")
		root.Name = id
		root.Size = ROOT_SIZE
		root.Anchored = true
		root.CanCollide = false
		root.CanQuery = false
		root.CanTouch = false
		root.Transparency = 1
		root.CastShadow = false
		root.CFrame = CFrame.new(start)
		root:SetAttribute("Kind", kind)
		root:SetAttribute("District", district)
		root:SetAttribute("State", "idle")
		root:SetAttribute("Target", 0)
		root:AddTag(ROOT_TAG)
		root.Parent = folder
		local center = Vector3.new(habitat.Center[1], start.Y, habitat.Center[2])
		table.insert(guardians, newGuardian(id, districtId, index :: number, center, habitat.Radius, start, root))
	end
end

-- A guardian another system moves (the Guardian Rampage): the same root, sync and look, none of the habitat rules.
function GuardianService.addDriven(id: string, kind: string, district: string, position: Vector3, scale: number): any
	local root = Instance.new("Part")
	root.Name = id
	root.Size = ROOT_SIZE
	root.Anchored = true
	root.CanCollide = false
	root.CanQuery = false
	root.CanTouch = false
	root.Transparency = 1
	root.CastShadow = false
	root.CFrame = CFrame.new(position)
	root:SetAttribute("Kind", kind)
	root:SetAttribute("District", district)
	root:SetAttribute("State", "idle")
	root:SetAttribute("Target", 0)
	root:SetAttribute("Scale", scale)
	root:AddTag(ROOT_TAG)
	root.Parent = runtimeFolder()
	local g = newGuardian(id, district, 1, position, 0, position, root)
	g.Kind = kind
	g.Driven = true
	table.insert(guardians, g)
	return g
end

function GuardianService.drive(g: any, position: Vector3, facing: number, state: State?)
	g.Position = groundAt(position)
	g.Facing = facing
	if state then
		setState(g, state)
	end
end

function GuardianService.removeDriven(id: string)
	for index, g in guardians do
		if g.Id == id and g.Driven then
			table.remove(guardians, index)
			g.Root:Destroy()
			return
		end
	end
end

function GuardianService.list(): { { [string]: any } }
	local rows = {}
	for _, g in guardians do
		table.insert(rows, {
			Id = g.Id,
			Kind = g.Kind,
			State = g.State,
			Target = g.Target,
			Position = { g.Position.X, g.Position.Y, g.Position.Z },
			Post = { g.Post.X, g.Post.Y, g.Post.Z },
		})
	end
	return rows
end

function GuardianService.init()
	AdminService.register("guardians", function()
		return GuardianService.list()
	end)
	AdminService.register("guardianHome", function(arguments)
		for _, g in guardians do
			g.Position = g.Post
			g.Goal = nil
			if type(arguments.Facing) == "number" then
				g.Facing = math.rad(arguments.Facing)
			end
			g.PauseUntil = os.clock() + (tonumber(arguments.HoldSeconds) or 0)
			setTarget(g, nil)
			setState(g, "idle")
		end
		return GuardianService.list()
	end)
end

function GuardianService.start()
	spawnGuardians()
	Log.info(TAG, "%d guardians", #guardians)
	table.insert(connections, RunService.Heartbeat:Connect(tick))
end

function GuardianService.stop()
	for _, connection in connections do
		connection:Disconnect()
	end
	table.clear(connections)
end

return GuardianService
