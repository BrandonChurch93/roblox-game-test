--!strict
local CollectionService = game:GetService("CollectionService")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local Format = require(Shared.Format)
local Formulas = require(Shared.Formulas)
local Net = require(Shared.Net)
local Signal = require(Shared.Signal)
local Events = require(Shared.Config.Events) :: any
local Vehicles = require(Shared.Config.Vehicles) :: any
local World = require(Shared.Config.World) :: any
local UI = script.Parent.Parent:WaitForChild("UI")
local Layers = require(UI.Layers)
local Make = require(UI.Make)
local Theme = require(UI.Theme)
local Waiting = require(UI.Waiting)
local Hud = UI:WaitForChild("Hud")
local BoostChips = require(Hud.BoostChips)
local CarryStrip = require(Hud.CarryStrip)
local DriveHud = require(Hud.DriveHud)
local EdgeMark = require(Hud.EdgeMark)
local EventStrip = require(Hud.EventStrip)
local Guide = require(Hud.Guide)
local Minimap = require(Hud.Minimap)
local NextGoal = require(Hud.NextGoal)
local Prompt = require(Hud.Prompt)
local QuickButtons = require(Hud.QuickButtons)
local Rail = require(Hud.Rail)
local Tracker = require(Hud.Tracker)
local Wallet = require(Hud.Wallet)
local ClientTestBus = require(script.Parent.ClientTestBus)
local InputController = require(script.Parent.InputController)
local NotificationController = require(script.Parent.NotificationController)
local StateController = require(script.Parent.StateController)
local UIController = require(script.Parent.UIController)

local HudController = {}

HudController.GoalActivated = Signal.new() :: Signal.Signal<()>
HudController.MarkerChanged = Signal.new() :: Signal.Signal<()>

local HUD = Theme.Hud
local COMPONENT = Theme.Component
local QUICK = { "Bonk", "Valet", "GoHome", "GateLock" }
local TOUCH_GUI = "TouchGui"
local TOUCH_FRAME = "TouchControlFrame"
local JUMP_BUTTON = "JumpButton"
local GUARDIAN_TAG = "Guardian"

local root: Frame
local left: Frame
local bottom: Frame
local wallet: Wallet.Wallet
local goal: NextGoal.NextGoal
local strip: EventStrip.EventStrip
local rail: Rail.Rail
local minimap: Minimap.Minimap?
local minimapSize = 0
local mapDots: { Minimap.Dot }? = nil
local mapRings: { Minimap.Ring }? = nil
local boosts: BoostChips.BoostChips
local prompt: Prompt.Prompt
local carry: CarryStrip.CarryStrip
local tracker: Tracker.Tracker
local guide: Guide.Guide
local guideData: Guide.Data? = nil
local holding = false
local guideHolds: { [string]: boolean } = {}
local marker: Vector2? = nil
local edges: Frame
local guideEdge: EdgeMark.EdgeMark
local dangerEdge: EdgeMark.EdgeMark
local snatchEdge: EdgeMark.EdgeMark
local snatchTarget: Vector3? = nil
local guideTarget: Vector3? = nil
local quick: QuickButtons.QuickButtons
local drive: DriveHud.DriveHud
local driving = false

-- On a phone the guide sat over the road ahead while driving (it lifts above the dial); the minimap marker still points the way.
local function guideHidden(): boolean
	return holding or next(guideHolds) ~= nil or (driving and Layers.isSheet())
end
-- A phone turned or a sheet change while driving flips the rule above, so layout checks it again.
local guideWasHidden = false
local goalData: NextGoal.Goal? = nil
-- Holds on the goal card alone; the guide stays, so a new player keeps their next step through a city event.
local goalHolds: { [string]: boolean } = {}
local function goalHeld(): boolean
	return next(guideHolds) ~= nil or next(goalHolds) ~= nil
end
-- The trunk belongs to the car out in the world, which the server sizes by its own id, not by the Active choice.
local drivenId: string? = nil
local running = false
local bottomLift = 0
local promptAction: string? = nil
local zoneNames: { [string]: string } = {}

local MAP_CENTER = Vector2.new(World.LoopCenter[1], World.LoopCenter[2])
local MAP_RANGE: number = World.RingRoadRadius / (HUD.MinimapLoopShare / 2)
local hiddenBy: { [string]: boolean } = {}

local function now(): number
	return StateController.serverNow()
end

local function mapPoint(x: number, z: number): Vector2
	return (Vector2.new(x, z) - MAP_CENTER) / MAP_RANGE
end

local MAP_ROAD_KINDS: { [string]: boolean } = {}
for _, kind in Theme.Map.RoadKinds do
	MAP_ROAD_KINDS[kind] = true
end
local mapRoads: { Minimap.Road }? = nil

local function roadsOnMap(): { Minimap.Road }
	if mapRoads then
		return mapRoads
	end
	local list: { Minimap.Road } = {}
	for _, road in World.Roads do
		if road.Kind == "ring" then
			table.insert(list, { Center = mapPoint(road.Center[1], road.Center[2]), Radius = road.Radius / MAP_RANGE })
		elseif road.Points and MAP_ROAD_KINDS[road.Kind] then
			local points = {}
			for _, point in road.Points do
				table.insert(points, mapPoint(point[1], point[2]))
			end
			table.insert(list, { Points = points })
		end
	end
	mapRoads = list
	return list
end

local mapLand: { Minimap.Land }? = nil

local function landOnMap(): { Minimap.Land }
	if mapLand then
		return mapLand
	end
	local list: { Minimap.Land } = {}
	for _, entry in World.Land do
		local look = Theme.Map.Land[entry.Material] or Theme.Map.Land.Grass
		if entry.Rect then
			local r = entry.Rect
			local width, depth = r[3] - r[1], r[4] - r[2]
			table.insert(list, {
				Center = mapPoint((r[1] + r[3]) / 2, (r[2] + r[4]) / 2),
				Size = Vector2.new(width, depth) / MAP_RANGE,
				Corner = (entry.CornerRadius or 0) / math.min(width, depth),
				Fill = look.Fill,
				Transparency = look.Transparency,
			})
		elseif entry.Circle then
			local c = entry.Circle
			table.insert(list, { Center = mapPoint(c[1], c[2]), Size = Vector2.new(2, 2) * c[3] / MAP_RANGE, Corner = 0.5, Fill = look.Fill, Transparency = look.Transparency })
		end
	end
	mapLand = list
	return list
end

local CHASING: { [string]: boolean } = { chase = true, windup = true, lunge = true }

local function nearestChaser(at: Vector3): (BasePart?, number)
	local me = Players.LocalPlayer.UserId
	local best: BasePart? = nil
	local bestGap = math.huge
	for _, guardian in CollectionService:GetTagged(GUARDIAN_TAG) do
		if guardian:IsA("BasePart") and guardian:GetAttribute("Target") == me and CHASING[tostring(guardian:GetAttribute("State"))] then
			local head = guardian.Position + guardian.CFrame.LookVector * HUD.CarryDanger.AheadStuds
			local gap = Vector2.new(head.X - at.X, head.Z - at.Z).Magnitude
			if gap < bestGap then
				best, bestGap = guardian, gap
			end
		end
	end
	return best, bestGap
end

local function chaseShare(at: Vector3?): number?
	if not at then
		return nil
	end
	local chaser, gap = nearestChaser(at)
	if not chaser then
		return nil
	end
	local danger = HUD.CarryDanger
	return 1 - math.clamp((gap - danger.NearStuds) / (danger.FarStuds - danger.NearStuds), 0, 1)
end

local function refreshEdges()
	if not edges then
		return
	end
	local character = Players.LocalPlayer.Character
	local body = character and character:FindFirstChild("HumanoidRootPart")
	local at = if body and body:IsA("BasePart") then body.Position else nil
	local chaser = if at and not driving then nearestChaser(at) else nil
	local lift = Vector3.new(0, HUD.EdgeMark.Danger.LiftStuds, 0)
	local avoid: { GuiObject } = { bottom, left, rail.Instance, boosts.Instance }
	if minimap then
		table.insert(avoid, minimap.Instance)
	end
	for _, holder in quick:shown() do
		table.insert(avoid, holder)
	end
	-- Someone carrying your pet outranks every other mark: it is the one thing you can still undo.
	local snatched = if driving then nil else snatchTarget
	snatchEdge:point(if snatched then snatched + Vector3.new(0, HUD.EdgeMark.Snatch.LiftStuds, 0) else nil, edges, avoid)
	dangerEdge:point(if chaser and not snatched then chaser.Position + lift else nil, edges, avoid)
	-- A chase off screen owns the edge (two discs on one side read as one alarm); while she is in view the run home keeps its mark (G6.1 five minutes round 4).
	-- A guide held by an alert or a pet carry drops its mark too: the goal pin pulled away from the chase (G10.9 round 2). An egg carry keeps it, it points home.
	guideEdge:point(if driving or next(guideHolds) ~= nil or dangerEdge.Instance.Visible or snatchEdge.Instance.Visible then nil else guideTarget, edges, avoid)
end

local function refreshMap()
	local map = minimap
	if not map then
		return
	end
	local character = Players.LocalPlayer.Character
	local body = character and character:FindFirstChild("HumanoidRootPart")
	if body and body:IsA("BasePart") then
		local point = mapPoint(body.Position.X, body.Position.Z)
		map:setPlayer(point.X, point.Y)
	end
	local camera = workspace.CurrentCamera
	if camera then
		local look = camera.CFrame.LookVector
		map:setHeading(math.deg(math.atan2(look.X, -look.Z)))
	end
	local carried = StateController.get({ "Session", "Carry" })
	local plotIndex = StateController.getPublic(StateController.localKey(), "Plot")
	local plot = if type(plotIndex) == "number" then World.Plots[plotIndex] else nil
	local at = if body and body:IsA("BasePart") then body.Position else nil
	carry:setDanger(if driving then nil else chaseShare(at))
	if driving or not camera or not plot or not at or type(carried) ~= "table" or #carried == 0 then
		carry:setHome(nil)
		return
	end
	local look = camera.CFrame.LookVector
	local ahead = Vector2.new(look.X, look.Z)
	local right = Vector2.new(-look.Z, look.X)
	local way = Vector2.new(plot.Center[1] - at.X, plot.Center[2] - at.Z)
	carry:setHome(math.deg(math.atan2(way:Dot(right), way:Dot(ahead))))
end

local function refreshShown()
	local hidden = UIController.current() ~= nil or next(hiddenBy) ~= nil
	root.Visible = not hidden
	-- The car has its own steer pads: the engine's thumbstick ring showed under them when this turned it back on.
	GuiService.TouchControlsEnabled = UIController.current() == nil and not driving
end

local function jumpButton(): GuiObject?
	local playerGui = Players.LocalPlayer:FindFirstChildOfClass("PlayerGui")
	local touchGui = playerGui and playerGui:FindFirstChild(TOUCH_GUI)
	local frame = touchGui and touchGui:FindFirstChild(TOUCH_FRAME)
	local jump = frame and frame:FindFirstChild(JUMP_BUTTON)
	return if jump and jump:IsA("GuiObject") then jump else nil
end

local function jumpRect(): (Vector2, number)
	local scale = Layers.scale()
	local jump = jumpButton()
	if jump and jump.AbsoluteSize.X > 0 then
		local center = (jump.AbsolutePosition + jump.AbsoluteSize / 2 - root.AbsolutePosition) / scale
		return center, jump.AbsoluteSize.X / scale / 2
	end
	local fallback = HUD.JumpFallback
	local size = root.AbsoluteSize
	local center = Vector2.new(size.X - fallback.Right + fallback.Size / 2, size.Y - fallback.Bottom + fallback.Size / 2)
	return center / scale, fallback.Size / scale / 2
end

local watchedJump: GuiObject? = nil

-- Left handed mirrors only on touch: a keyboard or pad has no thumb cluster to move.
local function mirrored(): boolean
	return InputController.device() == "Touch" and StateController.get({ "Settings", "LeftHanded" }) == true
end

local function layoutQuick()
	-- The engine moves its jump button after a viewport change, later than Layers.Changed, so the arc follows the button itself.
	local jump = jumpButton()
	if jump and jump ~= watchedJump then
		watchedJump = jump
		jump:GetPropertyChangedSignal("AbsolutePosition"):Connect(function()
			task.defer(layoutQuick)
		end)
	end
	local size: number = HUD.QuickSize
	local device = InputController.device()
	-- On a keyboard or a pad the reaction wheel has its own key; touch has no key, so it gets a button on the arc.
	quick:setShown("Reactions", device == "Touch")
	local shown = quick:shown()
	local inner = root.AbsoluteSize / Layers.scale() - Vector2.new(2, 2) * Theme.Layout.HudMargin
	for _, name in QUICK do
		quick:setHint(name, InputController.hint(name))
	end
	if device == "Touch" then
		local margin = Theme.Layout.HudMargin
		local center, radius = jumpRect()
		center -= Vector2.new(margin, margin)
		local reach = radius + HUD.QuickArcGap + size / 2
		local step = 2 * math.asin(math.min(1, (size + Theme.Space.L) / (2 * reach)))
		local angle = math.rad(HUD.QuickArcStartDegrees)
		-- A phone's jump button sits close to the right edge, so the sweep slides down, and tightens last, to keep every button on screen.
		local highest = math.acos(math.clamp((center.X - inner.X + size / 2) / reach, -1, 1))
		local lowest = math.asin(math.clamp((center.Y - inner.Y + size / 2) / reach, -1, 1))
		local span = math.max(0, #shown - 1) * step
		if angle + span > highest then
			angle = math.max(lowest, highest - span)
			if span > 0 and angle + span > highest then
				step = (highest - angle) / (#shown - 1)
			end
		end
		local flip = mirrored()
		for _, holder in shown do
			local x = center.X - math.cos(angle) * reach
			holder.Position = UDim2.fromOffset(if flip then inner.X - x else x, center.Y - math.sin(angle) * reach)
			angle += step
		end
	else
		local y = inner.Y - size / 2 - HUD.KeyHintSize / 2 - Theme.Space.S
		for index, holder in shown do
			holder.Position = UDim2.fromOffset(size / 2 + (index - 1) * (size + Theme.Space.L), y)
		end
	end
end

local function refreshToasts()
	-- A hidden HUD frees the bottom edge, and an open screen's footer sits where the lifted stack would land.
	local height = if root.Visible then bottom.AbsoluteSize.Y / Layers.scale() else 0
	local offset = if height > 0 then height + bottomLift + Theme.Space.M else 0
	NotificationController.setBottomOffset(math.max(COMPONENT.ToastBottomOffset, offset))
end

local function layout()
	local sheet = Layers.isSheet()
	local design = Layers.designSize()
	local wanted: number = if sheet then HUD.MinimapSize.Sheet else HUD.MinimapSize.Card
	local railHeight: number = COMPONENT.IconButtonSize
	local mapTop = railHeight + Theme.Space.M
	left.Position = if sheet then UDim2.fromOffset(0, mapTop) else UDim2.fromScale(0, HUD.WalletTopShare)
	tracker:setSheet(sheet)
	guide:setSheet(sheet)
	if wanted ~= minimapSize then
		if minimap then
			minimap:Destroy()
		end
		minimapSize = wanted
		local created = Minimap.new({ Size = wanted, Roads = roadsOnMap(), Land = landOnMap(), Parent = root })
		created.Instance.AnchorPoint = Vector2.new(1, 0)
		created.Instance.Position = UDim2.new(1, 0, 0, mapTop)
		created:setDots(mapDots)
		created:setRings(mapRings)
		minimap = created
	end
	if sheet then
		boosts:setDirection("V")
		boosts.Instance.Position = UDim2.new(1, -(wanted + Theme.Space.M), 0, mapTop)
	else
		boosts:setDirection("H")
		boosts.Instance.Position = UDim2.new(1, 0, 0, mapTop + wanted + Theme.Space.M)
	end
	local side = Rail.width() + Theme.Layout.HudMargin + Theme.Space.XL
	strip:setMaxWidth(design.X - 2 * side)
	local flip = mirrored()
	rail:setMirrored(flip)
	rail.Instance.AnchorPoint = Vector2.new(if flip then 0 else 1, 0)
	-- The engine's own buttons hold the top left of the top bar: a mirrored rail starts after them.
	local clear = (GuiService.TopbarInset.Min.X - root.AbsolutePosition.X) / Layers.scale() - Theme.Layout.HudMargin + Theme.Space.S
	rail.Instance.Position = if flip then UDim2.fromOffset(math.max(0, clear), 0) else UDim2.fromScale(1, 0)
	local touch = InputController.device() == "Touch"
	bottomLift = if driving then drive:dialHeight() + Theme.Space.M elseif touch then HUD.TouchBottomLift else 0
	bottom.Position = UDim2.new(0.5, 0, 1, -bottomLift)
	quick.Instance.Visible = not driving
	-- On a phone the pads, dial and wallet took over a third of the screen while driving: gems and the goal wait until the car stops.
	local compact = driving and sheet
	wallet:setCompact(compact)
	goal:set(if compact or goalHeld() then nil else goalData)
	drive:layout(touch, root.AbsoluteSize / Layers.scale() - Vector2.new(2, 2) * Theme.Layout.HudMargin, sheet)
	drive:setExitHint(InputController.hint("ExitCar"))
	if guideHidden() ~= guideWasHidden then
		guideWasHidden = guideHidden()
		guide:set(if guideWasHidden then nil else guideData)
	end
	layoutQuick()
	refreshToasts()
end

local function refreshCarry()
	local list = StateController.get({ "Session", "Carry" })
	local inHand = if type(list) == "table" then #list else 0
	local capacity = Formulas.carryCapacity(StateController.get({ "Upgrades", "backpack" }) or 0)
	local trunk = 0
	for _, count in StateController.get("Trunk") or {} do
		trunk += count
	end
	local row = Vehicles.ById[drivenId or StateController.get({ "Vehicles", "Active" }) or Vehicles.StarterVehicle]
	-- On foot an empty trunk count beside a held egg read as "0 of 2 carried", so it shows only once eggs are stashed.
	local trunkCapacity = if row and (driving or trunk > 0) then row.Trunk else nil
	drive:setTrunk(trunk, if driving then trunkCapacity else nil)
	carry:set(if driving and inHand == 0 then nil else { InHand = inHand, HandCapacity = capacity, Trunk = trunk, TrunkCapacity = trunkCapacity })
	-- One message slot at the bottom: while an egg is in hand the strip speaks and the guide steps aside (the guide line, the strip and a toast said one thing three times).
	local wasHolding = holding
	holding = inHand > 0 and not driving
	if holding ~= wasHolding then
		guideWasHidden = guideHidden()
		guide:set(if guideWasHidden then nil else guideData)
	end
end

local function refreshClock()
	local clock = StateController.getWorld({ "Clock" })
	local map = minimap
	if not clock or not map then
		return
	end
	local cycle = clock.DaySeconds + clock.NightSeconds
	local position = if clock.Paused then clock.PausedAt else now() - clock.Anchor
	map:setClock((position % cycle) / cycle, clock.DaySeconds / cycle)
end


local function refreshBanner()
	local height = strip.Instance.AbsoluteSize.Y / Layers.scale()
	local offset = if height > 0 then height + Theme.Space.S else 0
	NotificationController.setTopOffset(math.max(COMPONENT.BannerTopOffset, offset))
end

function HudController.setRate(perSecond: number?)
	wallet:setRate(perSecond)
end

function HudController.setGoal(data: NextGoal.Goal?)
	goalData = data
	goal:set(if (driving and Layers.isSheet()) or goalHeld() then nil else data)
end

function HudController.setRailWord(name: string, word: string?)
	rail:setWord(name, word)
end

function HudController.setBadge(name: string, count: number?, dot: boolean?)
	rail:setBadge(name, count, dot)
end

function HudController.pulseRail(name: string)
	rail:pulse(name)
end

function HudController.setBoosts(list: { BoostChips.Boost })
	boosts:set(list)
end

function HudController.setPrompt(data: { Text: string, Action: string?, Hold: boolean? }?)
	if not data then
		promptAction = nil
		prompt:set(nil)
		return
	end
	local action = data.Action or "Interact"
	promptAction = action
	prompt:set({ Text = data.Text, Hint = InputController.hint(action), Hold = data.Hold })
end

function HudController.setHold(share: number)
	prompt:setHold(share)
end

function HudController.setCarry(data: CarryStrip.Data?)
	carry:set(data)
end

function HudController.setHidden(by: string, hidden: boolean)
	hiddenBy[by] = if hidden then true else nil
	refreshShown()
end

function HudController.setMapDots(dots: { Minimap.Dot }?)
	mapDots = dots
	if minimap then
		minimap:setDots(dots)
	end
end

function HudController.mapDots(): { Minimap.Dot }
	return mapDots or {}
end

function HudController.setMapRings(rings: { Minimap.Ring }?)
	mapRings = rings
	if minimap then
		minimap:setRings(rings)
	end
end

-- World X and Z to minimap units: -1 to 1 across the minimap's whole range, north up.
function HudController.mapPoint(x: number, z: number): Vector2
	return mapPoint(x, z)
end

function HudController.mapRange(): number
	return MAP_RANGE
end

function HudController.minimap(): Minimap.Minimap?
	return minimap
end

function HudController.setTracker(data: Tracker.Data?)
	tracker:set(data)
end

-- Races, city events, calls and jobs each own a tracker line; the first in Callouts.TrackerOrder shows.
local trackerSources: { [string]: Tracker.Data } = {}
local TRACKER_ORDER: { string } = (require(Shared.Config.Callouts) :: any).TrackerOrder

function HudController.setTrackerFor(source: string, data: Tracker.Data?)
	trackerSources[source] = data
	for _, name in TRACKER_ORDER do
		local shown = trackerSources[name]
		if shown then
			tracker:set(shown)
			return
		end
	end
	tracker:set(nil)
end

function HudController.setGuide(data: Guide.Data?)
	local ended = guideData ~= nil and data == nil
	guideData = data
	guideWasHidden = guideHidden()
	guide:set(if guideWasHidden then nil else data)
	if ended then
		goal:pop()
	end
end

-- Another system speaking to the player (a snatch alarm, a pet in hand) holds the guide and the goal card back, so neither competes with the moment.
function HudController.holdGuide(key: string, on: boolean)
	local was = guideHidden()
	local held = next(guideHolds) ~= nil
	guideHolds[key] = if on then true else nil
	if guideHidden() ~= was then
		guideWasHidden = guideHidden()
		guide:set(if guideWasHidden then nil else guideData)
	end
	if (next(guideHolds) ~= nil) ~= held then
		goal:set(if goalHeld() or (driving and Layers.isSheet()) then nil else goalData)
	end
end

function HudController.holdGoal(key: string, on: boolean)
	goalHolds[key] = if on then true else nil
	goal:set(if goalHeld() or (driving and Layers.isSheet()) then nil else goalData)
end

-- The guide's target on the minimap, as world X and Z.
function HudController.setGuideTarget(point: Vector3?)
	guideTarget = point
end

-- Where the player carrying your pet is now; the edge mark points there while they are off screen.
function HudController.setSnatchTarget(point: Vector3?)
	snatchTarget = point
end

-- The spot the guide or the Next goal chip points to, as world X and Z.
function HudController.setMarker(point: Vector2?)
	marker = point
	HudController.MarkerChanged:Fire()
end

function HudController.marker(): Vector2?
	return marker
end

function HudController.setCooldown(name: string, endsAt: number?, seconds: number?)
	quick:setCooldown(name, endsAt, seconds)
end

function HudController.setQuickAlert(name: string, on: boolean)
	quick:setAlert(name, on)
end

function HudController.setQuickShown(name: string, shown: boolean)
	quick:setShown(name, shown)
	layoutQuick()
end

function HudController.setDriving(car: DriveHud.Car?)
	local wasHidden = guideHidden()
	driving = car ~= nil
	if car then
		drivenId = car.Id
		drive:setCar(car)
	end
	drive:setShown(driving)
	layout()
	refreshCarry()
	refreshShown()
	if guideHidden() ~= wasHidden then
		guideWasHidden = guideHidden()
		guide:set(if guideWasHidden then nil else guideData)
	end
end

function HudController.drive(): DriveHud.DriveHud
	return drive
end

function HudController.coveredShare(): number
	local gui = Layers.gui("Hud")
	if not gui or not bottom or gui.AbsoluteSize.Y <= 0 then
		return 0
	end
	local floor = gui.AbsolutePosition.Y + gui.AbsoluteSize.Y
	return math.clamp((floor - bottom.AbsolutePosition.Y) / gui.AbsoluteSize.Y, 0, 1)
end

function HudController.strip(): EventStrip.EventStrip
	return strip
end

function HudController.regions(): { [string]: GuiObject }
	return {
		Wallet = wallet.Instance,
		NextGoal = goal.Instance,
		EventStrip = strip.Instance,
		Rail = rail.Instance,
		Minimap = (minimap :: Minimap.Minimap).Instance,
		Boosts = boosts.Instance,
		Prompt = prompt.Instance,
		Carry = carry.Instance,
		Tracker = tracker.Instance,
		Guide = guide.Instance,
	}
end

local function rectOf(object: GuiObject): { number }
	local position, size = object.AbsolutePosition, object.AbsoluteSize
	return { position.X, position.Y, size.X, size.Y }
end

local function registerCommands()
	ClientTestBus.register("hudSet", function(arguments: ClientTestBus.Arguments)
		local region: string = arguments.Region
		local data = arguments.Data
		if region == "Rate" then
			HudController.setRate(data)
		elseif region == "Goal" then
			if data and type(data.Price) == "number" then
				data.Price = Format.cash(data.Price)
			end
			HudController.setGoal(data)
		elseif region == "Badge" then
			HudController.setBadge(data.Name, data.Count, data.Dot)
		elseif region == "Boosts" then
			local list = {}
			for _, boost in data or {} do
				table.insert(list, { Id = boost.Id, Glyph = boost.Glyph, Fill = boost.Fill, EndsAt = now() + boost.Seconds })
			end
			HudController.setBoosts(list)
		elseif region == "Prompt" then
			HudController.setPrompt(data)
		elseif region == "Hold" then
			HudController.setHold(data)
		elseif region == "Carry" then
			HudController.setCarry(data)
		elseif region == "Tracker" then
			if data and data.Seconds then
				data.EndsAt = now() + data.Seconds
			end
			HudController.setTracker(data)
		elseif region == "Cooldown" then
			HudController.setCooldown(data.Name, if data.Seconds then now() + data.Seconds else nil, data.Seconds)
		elseif region == "QuickShown" then
			HudController.setQuickShown(data.Name, data.Shown)
		elseif region == "Zone" then
			strip:showZone(data)
		elseif region == "Warning" then
			if data then
				local line: string = data.Line
				strip:setWarning(now() + data.Seconds, function(clock: string): string
					return (string.gsub(line, "{time}", clock))
				end)
			else
				strip:setWarning(nil)
			end
		elseif region == "Objective" then
			strip:setObjective(data)
		elseif region == "Notice" then
			strip:pushNotice(data)
		elseif region == "Result" then
			strip:setResult(data)
		elseif region == "Dots" then
			HudController.setMapDots(data)
		else
			error("hudSet: no region named " .. tostring(region))
		end
		return true
	end)
	ClientTestBus.register("hudFeed", function()
		local shown = {}
		for _, child in strip.Instance:WaitForChild("Feed"):GetChildren() do
			local label = child:FindFirstChildWhichIsA("TextLabel")
			if label then
				table.insert(shown, { Order = (child :: GuiObject).LayoutOrder, Text = label.Text })
			end
		end
		table.sort(shown, function(a, b)
			return a.Order < b.Order
		end)
		local result = strip.Instance:FindFirstChild("Result") :: GuiObject?
		local resultLabel = result and result:FindFirstChildWhichIsA("TextLabel")
		return {
			Queued = strip:queued(),
			Shown = shown,
			Result = if result and result.Visible and resultLabel then resultLabel.Text else nil,
			Clock = os.clock(),
		}
	end)
	ClientTestBus.register("hudLayout", function()
		local rects: { [string]: any } = {}
		for name, object in HudController.regions() do
			rects[name] = { Rect = rectOf(object), Visible = object.Visible }
		end
		for _, holder in quick:shown() do
			rects["Quick" .. holder.Name] = { Rect = rectOf(holder), Visible = holder.Visible }
		end
		local playerGui = Players.LocalPlayer:FindFirstChildOfClass("PlayerGui")
		local touchGui = playerGui and playerGui:FindFirstChild(TOUCH_GUI)
		local frame = touchGui and touchGui:FindFirstChild(TOUCH_FRAME)
		local engine: { [string]: any } = {}
		if frame then
			for _, child in frame:GetChildren() do
				if child:IsA("GuiObject") then
					engine[child.Name] = { Rect = rectOf(child), Visible = child.Visible }
				end
			end
		end
		local camera = workspace.CurrentCamera
		return {
			Scale = Layers.scale(),
			Sheet = Layers.isSheet(),
			Device = InputController.device(),
			Viewport = if camera then { camera.ViewportSize.X, camera.ViewportSize.Y } else nil,
			HudRoot = rectOf(root),
			Regions = rects,
			Engine = engine,
		}
	end)
end

function HudController.init()
	for _, zone in World.Zones do
		zoneNames[zone.Id] = zone.Name
	end
	root = Layers.root("Hud")
	left = Make.frame({ Name = "Left", AutomaticSize = Enum.AutomaticSize.XY }, root)
	Make.list(left, "V", Theme.Space.M)
	wallet = Wallet.new({
		Parent = left,
		OnAdd = function()
			UIController.open("Shop", { Tab = "Cash" })
		end,
	})
	wallet.Instance.LayoutOrder = 1
	goal = NextGoal.new({
		Parent = left,
		LayoutOrder = 2,
		OnActivated = function()
			HudController.GoalActivated:Fire()
		end,
	})
	strip = EventStrip.new({ Parent = root, Now = now, Gap = Events.NoticeMinGapSeconds, QueueMax = Events.NoticeFeedMax })
	strip.Instance.AnchorPoint = Vector2.new(0.5, 0)
	strip.Instance.Position = UDim2.fromScale(0.5, 0)
	rail = Rail.new({ Parent = root, OnActivated = InputController.trigger })
	rail.Instance.AnchorPoint = Vector2.new(1, 0)
	rail.Instance.Position = UDim2.fromScale(1, 0)
	boosts = BoostChips.new({ Parent = root, Now = now })
	boosts.Instance.AnchorPoint = Vector2.new(1, 0)
	bottom = Make.frame({
		Name = "Bottom",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.fromScale(0.5, 1),
		AutomaticSize = Enum.AutomaticSize.XY,
	}, root)
	Make.list(bottom, "V", Theme.Space.S, {
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		VerticalAlignment = Enum.VerticalAlignment.Bottom,
	})
	guide = Guide.new({ Parent = bottom, LayoutOrder = 0 })
	tracker = Tracker.new({ Parent = bottom, LayoutOrder = 1, Now = now })
	carry = CarryStrip.new({ Parent = bottom, LayoutOrder = 2 })
	prompt = Prompt.new({
		Parent = bottom,
		LayoutOrder = 3,
		OnPressed = function()
			if promptAction then
				InputController.trigger(promptAction)
			end
		end,
		OnReleased = function()
			if promptAction then
				InputController.Released:Fire(promptAction)
			end
		end,
	})
	edges = Make.frame({ Name = "Edges", Size = UDim2.fromScale(1, 1) }, root)
	guideEdge = EdgeMark.new({ Parent = edges, Name = "GuideEdge", Fill = HUD.EdgeMark.Guide.Fill, Glyph = HUD.EdgeMark.Guide.Glyph })
	dangerEdge = EdgeMark.new({ Parent = edges, Name = "DangerEdge", Fill = HUD.EdgeMark.Danger.Fill, Glyph = HUD.EdgeMark.Danger.Glyph })
	snatchEdge = EdgeMark.new({ Parent = edges, Name = "SnatchEdge", Fill = HUD.EdgeMark.Snatch.Fill, Glyph = HUD.EdgeMark.Snatch.Glyph })
	quick = QuickButtons.new({ Parent = root, OnActivated = InputController.trigger, Now = now })
	drive = DriveHud.new({
		Parent = root,
		Backdrop = Layers.root("World"),
		OnExit = function()
			InputController.trigger("ExitCar")
		end,
		OnHorn = function()
			InputController.trigger("Horn")
		end,
	})
	registerCommands()
end

function HudController.start()
	layout()
	Layers.Changed:Connect(layout)
	InputController.DeviceChanged:Connect(layout)
	StateController.observe({ "Settings", "LeftHanded" }, layout)
	GuiService:GetPropertyChangedSignal("TopbarInset"):Connect(layout)
	bottom:GetPropertyChangedSignal("AbsoluteSize"):Connect(refreshToasts)
	root:GetPropertyChangedSignal("Visible"):Connect(refreshToasts)
	strip.Instance:GetPropertyChangedSignal("AbsoluteSize"):Connect(refreshBanner)
	UIController.Changed:Connect(refreshShown)
	Net.listen("Feed", function(key: string, values: { [string]: any }?)
		local text = NotificationController.text(key, values)
		if text then
			strip:pushNotice(text)
		end
	end)
	local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
	playerGui.ChildAdded:Connect(function(child: Instance)
		if child.Name == TOUCH_GUI then
			task.defer(layout)
		end
	end)

	wallet:setCash(StateController.get("Cash") or 0)
	wallet:setGems(StateController.get("Gems") or 0)
	StateController.observe("Cash", function(value: any)
		wallet:setCash(value or 0)
	end)
	StateController.observe("Gems", function(value: any)
		wallet:setGems(value or 0)
	end)
	local function refreshRate()
		local rate = StateController.get({ "Session", "Income" })
		wallet:setRate(if type(rate) == "number" then rate else 0)
	end
	refreshRate()
	StateController.observe({ "Session", "Income" }, refreshRate)
	refreshCarry()
	StateController.observe({ "Session", "Carry" }, refreshCarry)
	StateController.observe({ "Upgrades", "backpack" }, refreshCarry)
	StateController.observe("Trunk", refreshCarry)
	StateController.observe({ "Vehicles", "Active" }, refreshCarry)
	local function showZone(value: any)
		local name = zoneNames[value]
		if name then
			strip:showZone(name)
		end
	end
	showZone(StateController.get({ "Session", "Zone" }))
	StateController.observe({ "Session", "Zone" }, showZone)
	local shownMenu, shownQuests = -1, -1
	local function refreshBadges()
		local menu, quests = Waiting.total(StateController), Waiting.quests(StateController)
		if menu ~= shownMenu then
			shownMenu = menu
			HudController.setBadge("Menu", menu)
		end
		if quests ~= shownQuests then
			shownQuests = quests
			HudController.setBadge("Quests", quests)
		end
	end
	refreshBadges()
	for _, path in Waiting.Paths do
		StateController.observe(path, refreshBadges)
	end

	running = true
	RunService.RenderStepped:Connect(refreshEdges)
	task.spawn(function()
		while running do
			refreshClock()
			task.wait(HUD.ClockRefreshSeconds)
		end
	end)
	task.spawn(function()
		while running do
			refreshMap()
			task.wait(HUD.MinimapRefreshSeconds)
		end
	end)
end

function HudController.stop()
	running = false
end

return HudController
