--!strict
local CollectionService = game:GetService("CollectionService")
local PathfindingService = game:GetService("PathfindingService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local Copy = require(Shared.Copy)
local PlotFrame = require(Shared.PlotFrame)
local TutorialFlow = require(Shared.TutorialFlow)
local Text = require(Shared.Config.Text) :: any
local Tutorial = require(Shared.Config.Tutorial) :: any
local World = require(Shared.Config.World) :: any
local UI = script.Parent.Parent:WaitForChild("UI")
local Motion = require(UI.Motion)
local Theme = require(UI.Theme)
local ClientTestBus = require(script.Parent.ClientTestBus)
local HudController = require(script.Parent.HudController)
local StateController = require(script.Parent.StateController)
local VehicleController = require(script.Parent.VehicleController)

local TutorialController = {}

type Shown = { Number: number, Target: string, Line: string, Point: Vector3? }

local MARKER = Tutorial.Marker
local LAYOUT = World.PlotLayout
local FOLDER_NAME = "TutorialMarker"
local EGG_FOLDER = "Eggs"
local HOMES_FOLDER = "Homes"
local INCUBATOR = "Incubator"
local DOT_START_STUDS = 4
local BAY_TAG = "TreadmillBay"
local HOME_SIGN = "HomeSign"
local QUESTS = "Quests"

local habitats: { [string]: any } = {}
for _, row in World.Habitats do
	habitats[row.District] = row
end
local gym: any = nil
for _, row in World.Landmarks do
	if row.Id == Tutorial.GymLandmark then
		gym = row
	end
end

local folder: Folder? = nil
local arrow: Model? = nil
local ring: BasePart? = nil
local dots: { BasePart } = {}
local arrowParts: { BasePart } = {}
local shown: Shown? = nil
local target: Vector3? = nil
local route: { Vector3 }? = nil
local routeFrom: Vector3? = nil
local routeTo: Vector3? = nil
local dotCount = 0
local running = false
local render: RBXScriptConnection? = nil
local unobserve: { () -> () } = {}
local probe = RaycastParams.new()
probe.FilterType = Enum.RaycastFilterType.Exclude

local function rootPosition(): Vector3?
	local character = Players.LocalPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return if root and root:IsA("BasePart") then root.Position else nil
end

local function part(name: string, shape: Enum.PartType, size: Vector3, fill: string, parent: Instance): Part
	local made = Instance.new("Part")
	made.Name = name
	made.Shape = shape
	made.Size = size
	made.Color = Theme.color(fill)
	made.Material = Enum.Material.SmoothPlastic
	made.Anchored = true
	made.CanCollide = false
	made.CanQuery = false
	made.CanTouch = false
	made.CastShadow = false
	made.Parent = parent
	return made
end

local function build()
	local made = Instance.new("Folder")
	made.Name = FOLDER_NAME
	local model = Instance.new("Model")
	model.Name = "Arrow"
	local head = MARKER.HeadStuds
	local shaft = MARKER.ShaftStuds
	local stroke: number = shaft[1]
	local tall = head[2] / 2 + shaft[2]
	local stem = part("Shaft", Enum.PartType.Cylinder, Vector3.new(tall, stroke, stroke), MARKER.Fill, model)
	stem.CFrame = CFrame.new(0, tall / 2, 0) * CFrame.Angles(0, 0, math.rad(90))
	local tip = part("Tip", Enum.PartType.Ball, Vector3.one * stroke, MARKER.Fill, model)
	tip.CFrame = CFrame.new(0, 0, 0)
	local top = part("Cap", Enum.PartType.Ball, Vector3.one * stroke, MARKER.Fill, model)
	top.CFrame = CFrame.new(0, tall, 0)
	local half = head[1] / 2
	local length = math.sqrt(half * half + head[2] * head[2])
	local tilt = math.atan2(head[2], half)
	for _, side in { -1, 1 } do
		local bar = part("Head", Enum.PartType.Cylinder, Vector3.new(length, stroke, stroke), MARKER.Fill, model)
		bar.CFrame = CFrame.new(side * half / 2, head[2] / 2, 0) * CFrame.Angles(0, 0, side * tilt)
		local end_ = part("End", Enum.PartType.Ball, Vector3.one * stroke, MARKER.Fill, model)
		end_.CFrame = CFrame.new(side * half, head[2], 0)
	end
	model.PrimaryPart = tip
	local outline = Instance.new("Highlight")
	outline.FillTransparency = 1
	outline.OutlineColor = Theme.color(MARKER.Outline)
	outline.DepthMode = Enum.HighlightDepthMode.Occluded
	outline.Adornee = model
	outline.Parent = model
	model.Parent = made
	arrow = model
	for _, item in model:GetChildren() do
		if item:IsA("BasePart") then
			table.insert(arrowParts, item)
		end
	end
	local disc = part("Ring", Enum.PartType.Cylinder, Vector3.new(MARKER.RingStuds[2], MARKER.RingStuds[1], MARKER.RingStuds[1]), MARKER.Fill, made)
	disc.Transparency = MARKER.RingTransparency
	ring = disc
	for index = 1, MARKER.DotCount do
		local dot = part("Dot" .. index, Enum.PartType.Cylinder, Vector3.new(MARKER.DotStuds[2], MARKER.DotStuds[1], MARKER.DotStuds[1]), MARKER.DotColor, made)
		dot.Transparency = 1
		dots[index] = dot
	end
	made.Parent = workspace
	folder = made
end

local function excluded(): { Instance }
	local list: { Instance } = {}
	if folder then
		table.insert(list, folder)
	end
	for _, player in Players:GetPlayers() do
		if player.Character then
			table.insert(list, player.Character)
		end
	end
	local car = VehicleController.ownCar()
	if car then
		table.insert(list, car)
	end
	return list
end

local function ground(x: number, z: number, near: number, up: number?): number?
	local lift = up or MARKER.ProbeUpStuds
	local origin = Vector3.new(x, near + lift, z)
	local hit = workspace:Raycast(origin, Vector3.new(0, -(lift + MARKER.ProbeDownStuds), 0), probe)
	return if hit then hit.Position.Y else nil
end

local function ownPlot(): any
	local index = StateController.getPublic(StateController.localKey(), "Plot")
	return if type(index) == "number" then World.Plots[index] else nil
end

local function ownHome(): Instance?
	local index = StateController.getPublic(StateController.localKey(), "Plot")
	local runtime = workspace:FindFirstChild(World.Runtime.Root)
	local homes = runtime and runtime:FindFirstChild(HOMES_FOLDER)
	return if type(index) == "number" and homes then homes:FindFirstChild(string.format("Plot%02d", index)) else nil
end

local function nearestNest(from: Vector3, district: string): Vector3?
	local prefix = district .. "_"
	local habitat = habitats[district]
	local runtime = workspace:FindFirstChild(World.Runtime.Root)
	local eggs = runtime and runtime:FindFirstChild(EGG_FOLDER)
	local best: Vector3? = nil
	local bestDistance = math.huge
	for _, model in if eggs then eggs:GetChildren() else {} do
		local key = model:GetAttribute("Nest")
		if model:IsA("Model") and type(key) == "string" and string.sub(key, 1, #prefix) == prefix then
			local position = model:GetPivot().Position
			local distance = (position - from).Magnitude
			if distance < bestDistance then
				best, bestDistance = position, distance
			end
		end
	end
	if best then
		return best
	end
	if habitat then
		return Vector3.new(habitat.Center[1], habitat.Y, habitat.Center[2])
	end
	return nil
end

local function rectCenter(plot: any, rect: { number }, y: number): Vector3
	return PlotFrame.point(plot, y, (rect[1] + rect[3]) / 2, (rect[2] + rect[4]) / 2)
end

local function nearestBay(from: Vector3): Vector3?
	local best: Vector3? = nil
	local bestDistance = math.huge
	for _, bay in CollectionService:GetTagged(BAY_TAG) do
		if bay:IsA("BasePart") and bay:IsDescendantOf(workspace) then
			local distance = (bay.Position - from).Magnitude
			if distance < bestDistance then
				best, bestDistance = bay.Position, distance
			end
		end
	end
	return best
end

local function resolve(kind: string, from: Vector3, district: string): Vector3?
	if kind == "Nest" then
		return nearestNest(from, district)
	elseif kind == "Gym" then
		-- The bays stream in only near the gym: from afar the lot's center leads there.
		return nearestBay(from) or (if gym then Vector3.new(gym.Position[1], gym.Y, gym.Position[2]) else nil)
	end
	local plot = ownPlot()
	if not plot then
		return nil
	end
	local y = from.Y
	if kind == "Gate" then
		return PlotFrame.point(plot, y, LAYOUT.FrontGate[1], LAYOUT.FrontGate[2])
	elseif kind == "Incubator" then
		local home = ownHome()
		local best: Vector3? = nil
		local bestDistance = math.huge
		for _, item in if home then home:GetDescendants() else {} do
			if item.Name == INCUBATOR and item:IsA("Model") then
				local position = item:GetPivot().Position
				local distance = (position - from).Magnitude
				if distance < bestDistance then
					best, bestDistance = position, distance
				end
			end
		end
		return best or rectCenter(plot, LAYOUT.Porch, y)
	elseif kind == "Car" then
		local car = VehicleController.ownCar()
		if car then
			return car:GetPivot().Position
		end
		return rectCenter(plot, LAYOUT.Driveway, y)
	elseif kind == "HomeSign" then
		local home = ownHome()
		local sign = home and home:FindFirstChild(HOME_SIGN, true)
		if sign and sign:IsA("Model") then
			return sign:GetPivot().Position
		elseif sign and sign:IsA("BasePart") then
			return sign.Position
		end
		return rectCenter(plot, LAYOUT.Porch, y)
	end
	return nil
end

local function carrying(): boolean
	local list = StateController.get({ "Session", "Carry" })
	if type(list) == "table" and #list > 0 then
		return true
	end
	for _, count in StateController.get("Trunk") or {} do
		if count > 0 then
			return true
		end
	end
	return false
end

local function enabled(): boolean
	return StateController.get({ "Settings", "TutorialGuide" }) ~= false
end

local function copyFor(state: TutorialFlow.State, number: number, field: "Line" | "Item"): string
	local row = TutorialFlow.steps()[number]
	local remaining = if TutorialFlow.current(state) == number then TutorialFlow.remaining(state) else TutorialFlow.needed(number)
	local copy: { [string]: string } = Text.Tutorial.Steps[row.Id] :: any
	local line = if remaining == 1 and copy[field .. "One"] then copy[field .. "One"] else copy[field]
	return Copy.named(line, { n = tostring(remaining) })
end

local function present()
	local state = TutorialFlow.normalize(StateController.get("Tutorial"))
	local number, kind = TutorialFlow.presented(state, carrying())
	if not number or not kind or not enabled() then
		shown = nil
		HudController.setGuide(nil)
		return
	end
	local first, last = TutorialFlow.window(number)
	local items: { any } = {}
	for index = first, last do
		local status = if index < number then "done" elseif index == number then "current" else "next"
		table.insert(items, { Text = copyFor(state, index, "Item"), State = status })
	end
	local line = copyFor(state, number, "Line")
	shown = { Number = number, Target = kind, Line = line, Point = shown and shown.Point }
	HudController.setGuide({ Items = items, Line = line })
end

local function hideMarker()
	target = nil
	route = nil
	routeFrom = nil
	routeTo = nil
	dotCount = 0
	if folder then
		folder.Parent = nil
	end
	HudController.setMarker(nil)
	HudController.setGuideTarget(nil)
end

local function refreshTarget()
	local current = shown
	local from = rootPosition()
	if not current or not from then
		hideMarker()
		return
	end
	local row = TutorialFlow.steps()[current.Number]
	local point = resolve(current.Target, from, (row and row.District) or Tutorial.District)
	if not point then
		hideMarker()
		return
	end
	probe.FilterDescendantsInstances = excluded()
	-- A short probe: from high up it landed on the gate's crossbeam.
	local floor = ground(point.X, point.Z, point.Y, MARKER.TargetProbeUpStuds) or point.Y
	target = Vector3.new(point.X, floor, point.Z)
	current.Point = target
	if not folder then
		build()
	end
	(folder :: Folder).Parent = workspace
	HudController.setMarker(Vector2.new(point.X, point.Z))
	HudController.setGuideTarget(Vector3.new(point.X, floor + MARKER.ArrowLiftStuds, point.Z))
end

local function computeRoute(from: Vector3, to: Vector3): { Vector3 }?
	local flat = Vector3.new(from.X - to.X, 0, from.Z - to.Z)
	local back = if flat.Magnitude > 1e-3 then flat.Unit else Vector3.zero
	for _, studs in MARKER.RouteGoalBackStuds do
		local path = PathfindingService:CreatePath({
			AgentRadius = MARKER.RouteAgentRadius,
			AgentHeight = MARKER.RouteAgentHeight,
			AgentCanJump = false,
		})
		local ok = pcall(function()
			path:ComputeAsync(from, to + back * studs)
		end)
		if ok and path.Status == Enum.PathStatus.Success then
			local points: { Vector3 } = {}
			for _, waypoint in path:GetWaypoints() do
				table.insert(points, waypoint.Position)
			end
			table.insert(points, to)
			return points
		end
	end
	return nil
end

-- Called from the refresh loop only: ComputeAsync yields.
local function refreshRoute()
	local to = target
	local from = rootPosition()
	if not to or not from then
		return
	end
	local stale = not routeTo
		or (routeTo - to).Magnitude > 1
		or not routeFrom
		or (routeFrom - from).Magnitude > MARKER.RouteRefreshStuds
	if not stale then
		return
	end
	routeFrom, routeTo = from, to
	local found = computeRoute(from, to)
	if target == to then
		route = found
	end
end

local function lengthsOf(points: { Vector3 }): { number }
	local total = { 0 }
	for index = 2, #points do
		local a, b = points[index - 1], points[index]
		total[index] = total[index - 1] + Vector2.new(b.X - a.X, b.Z - a.Z).Magnitude
	end
	return total
end

local function project(points: { Vector3 }, lengths: { number }, at: Vector3): number
	local best, bestGap = 0, math.huge
	for index = 2, #points do
		local a, b = points[index - 1], points[index]
		local segment = Vector2.new(b.X - a.X, b.Z - a.Z)
		local size = segment.Magnitude
		local offset = Vector2.new(at.X - a.X, at.Z - a.Z)
		local share = if size > 1e-3 then math.clamp(offset:Dot(segment) / (size * size), 0, 1) else 0
		local gap = (offset - segment * share).Magnitude
		if gap < bestGap then
			best, bestGap = lengths[index - 1] + size * share, gap
		end
	end
	return best
end

local function sample(points: { Vector3 }, lengths: { number }, along: number): Vector3
	for index = 2, #points do
		if along <= lengths[index] then
			local span = lengths[index] - lengths[index - 1]
			local share = if span > 1e-3 then (along - lengths[index - 1]) / span else 0
			return points[index - 1]:Lerp(points[index], share)
		end
	end
	return points[#points]
end

local function step()
	local at = target
	local from = rootPosition()
	if not at or not from or not arrow or not ring then
		return
	end
	local still = Motion.isReduced()
	local clock = os.clock()
	local bob = if still then 0 else math.sin(clock * MARKER.ArrowBobHz * 2 * math.pi) * MARKER.ArrowBobStuds
	local lifted = at + Vector3.new(0, MARKER.ArrowLiftStuds + bob, 0)
	local camera = workspace.CurrentCamera
	local eye = if camera then camera.CFrame.Position else from
	-- The arrow is drawn flat, so it turns its face to the camera; spun, it read as a flower from the side.
	local facing = Vector3.new(eye.X, lifted.Y, eye.Z)
	arrow:PivotTo(if (facing - lifted).Magnitude > 0.01 then CFrame.lookAt(lifted, facing) else CFrame.new(lifted))
	ring.CFrame = CFrame.new(at + Vector3.new(0, MARKER.RingStuds[2] / 2, 0)) * CFrame.Angles(0, 0, math.rad(90))

	local near = Vector2.new(at.X - from.X, at.Z - from.Z).Magnitude < MARKER.ArrowHideStuds
	local character = Players.LocalPlayer.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	-- Knocked out of range by a bonk, the arrow came back over the nest and covered the guardian at her hit (G6.1 grab round 7).
	local hidden = near or (humanoid ~= nil and humanoid.PlatformStand)
	for _, item in arrowParts do
		item.Transparency = if hidden then 1 else 0
	end

	local points = route or { from, at }
	local lengths = lengthsOf(points)
	local start = project(points, lengths, from)
	local distance = lengths[#lengths] - start
	local spacing: number = MARKER.DotSpacingStuds
	local reach = lengths[#lengths] - MARKER.PathHideStuds / 2
	local count = 0
	if distance > MARKER.PathHideStuds then
		local offset = if still then 0 else (clock * MARKER.DotMarchStudsPerSecond) % spacing
		local fadeFrom = 1 - MARKER.DotFadeShare
		for index, dot in dots do
			local along = start + DOT_START_STUDS + offset + (index - 1) * spacing
			local share = (index - 1 + offset / spacing) / #dots
			local spot = sample(points, lengths, along)
			local floor = if along < reach then ground(spot.X, spot.Z, spot.Y) else nil
			if floor then
				local point = Vector3.new(spot.X, floor + MARKER.DotLiftStuds, spot.Z)
				dot.CFrame = CFrame.new(point) * CFrame.Angles(0, 0, math.rad(90))
				local fade = math.clamp((share - fadeFrom) / MARKER.DotFadeShare, 0, 1)
				local enter = math.clamp(offset / spacing, 0, 1)
				local first = if index == 1 and not still then 1 - enter else 0
				dot.Transparency = MARKER.DotTransparency + (1 - MARKER.DotTransparency) * math.max(fade, first)
				count += 1
			else
				dot.Transparency = 1
			end
		end
	else
		for _, dot in dots do
			dot.Transparency = 1
		end
	end
	dotCount = count
end

function TutorialController.init()
	ClientTestBus.register("tutorial", function()
		local current = shown
		return {
			Number = current and current.Number,
			Target = current and current.Target,
			Line = current and current.Line,
			Point = if target then { target.X, target.Y, target.Z } else nil,
			Dots = dotCount,
			Route = if route then #route else 0,
			Shown = folder ~= nil and folder.Parent ~= nil,
		}
	end)
end

function TutorialController.start()
	local wasDone = TutorialFlow.normalize(StateController.get("Tutorial")).Done
	local function changed()
		present()
		refreshTarget()
		-- Only the moment the guide ends in play: a player who finished it earlier is not nudged again on join.
		local done = TutorialFlow.normalize(StateController.get("Tutorial")).Done
		if done and not wasDone then
			HudController.pulseRail(QUESTS)
		end
		wasDone = done
	end
	for _, path in { "Tutorial", { "Settings", "TutorialGuide" }, { "Session", "Carry" }, "Trunk" } do
		table.insert(unobserve, StateController.observe(path, changed))
	end
	changed()
	running = true
	task.spawn(function()
		while running do
			refreshTarget()
			refreshRoute()
			task.wait(MARKER.RefreshSeconds)
		end
	end)
	render = RunService.RenderStepped:Connect(step)
end

function TutorialController.stop()
	running = false
	if render then
		render:Disconnect()
		render = nil
	end
	for _, stopObserving in unobserve do
		stopObserving()
	end
	table.clear(unobserve)
	if folder then
		folder:Destroy()
		folder = nil
	end
end

return TutorialController
