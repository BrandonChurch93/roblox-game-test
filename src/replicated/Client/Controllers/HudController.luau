--!strict
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local Format = require(Shared.Format)
local Formulas = require(Shared.Formulas)
local Vehicles = require(Shared.Config.Vehicles) :: any
local World = require(Shared.Config.World) :: any
local UI = script.Parent.Parent:WaitForChild("UI")
local Layers = require(UI.Layers)
local Make = require(UI.Make)
local Theme = require(UI.Theme)
local Hud = UI:WaitForChild("Hud")
local BoostChips = require(Hud.BoostChips)
local CarryStrip = require(Hud.CarryStrip)
local DriveHud = require(Hud.DriveHud)
local EventStrip = require(Hud.EventStrip)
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

local HUD = Theme.Hud
local COMPONENT = Theme.Component
local QUICK = { "Bonk", "Valet", "GoHome", "GateLock" }
local TOUCH_GUI = "TouchGui"
local TOUCH_FRAME = "TouchControlFrame"
local JUMP_BUTTON = "JumpButton"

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
local boosts: BoostChips.BoostChips
local prompt: Prompt.Prompt
local carry: CarryStrip.CarryStrip
local tracker: Tracker.Tracker
local quick: QuickButtons.QuickButtons
local drive: DriveHud.DriveHud
local driving = false
local running = false
local bottomLift = 0
local promptAction: string? = nil
local zoneNames: { [string]: string } = {}

local MAP_CENTER = Vector2.new(World.LoopCenter[1], World.LoopCenter[2])
local MAP_RANGE: number = World.RingRoadRadius / (HUD.MinimapLoopShare / 2)
local HOME_DOT = "Coral"
local HABITAT_DOT = "Teal"
local hiddenBy: { [string]: boolean } = {}

local function now(): number
	return StateController.serverNow()
end

local function mapPoint(x: number, z: number): Vector2
	return (Vector2.new(x, z) - MAP_CENTER) / MAP_RANGE
end

local dotsKey = ""

local function refreshDots()
	local reached: number = StateController.get("Reach") or 1
	local plotIndex = StateController.getPublic(StateController.localKey(), "Plot")
	local key = `{reached}/{plotIndex}`
	if key == dotsKey then
		return
	end
	dotsKey = key
	local reach: number = HUD.MinimapDotReach
	local dots: { Minimap.Dot } = {}
	for index, habitat in World.Habitats do
		if index <= reached then
			local point = mapPoint(habitat.Center[1], habitat.Center[2]) / reach
			table.insert(dots, { Fill = HABITAT_DOT, X = point.X, Y = point.Y })
		end
	end
	local plot = if type(plotIndex) == "number" then World.Plots[plotIndex] else nil
	if plot then
		local point = mapPoint(plot.Center[1], plot.Center[2]) / reach
		table.insert(dots, { Fill = HOME_DOT, X = point.X, Y = point.Y })
	end
	HudController.setMapDots(dots)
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
end

local function refreshShown()
	local hidden = UIController.current() ~= nil or next(hiddenBy) ~= nil
	root.Visible = not hidden
	GuiService.TouchControlsEnabled = UIController.current() == nil
end

local function jumpRect(): (Vector2, number)
	local scale = Layers.scale()
	local playerGui = Players.LocalPlayer:FindFirstChildOfClass("PlayerGui")
	local touchGui = playerGui and playerGui:FindFirstChild(TOUCH_GUI)
	local frame = touchGui and touchGui:FindFirstChild(TOUCH_FRAME)
	local jump = frame and frame:FindFirstChild(JUMP_BUTTON)
	if jump and jump:IsA("GuiObject") and jump.AbsoluteSize.X > 0 then
		local center = (jump.AbsolutePosition + jump.AbsoluteSize / 2 - root.AbsolutePosition) / scale
		return center, jump.AbsoluteSize.X / scale / 2
	end
	local fallback = HUD.JumpFallback
	local size = root.AbsoluteSize
	local center = Vector2.new(size.X - fallback.Right + fallback.Size / 2, size.Y - fallback.Bottom + fallback.Size / 2)
	return center / scale, fallback.Size / scale / 2
end

local function layoutQuick()
	local size: number = HUD.QuickSize
	local shown = quick:shown()
	local inner = root.AbsoluteSize / Layers.scale() - Vector2.new(2, 2) * Theme.Layout.HudMargin
	local device = InputController.device()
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
		for _, holder in shown do
			holder.Position = UDim2.fromOffset(center.X - math.cos(angle) * reach, center.Y - math.sin(angle) * reach)
			angle += step
		end
	else
		local y = inner.Y - size / 2 - HUD.KeyHintSize / 2
		for index, holder in shown do
			holder.Position = UDim2.fromOffset(size / 2 + (index - 1) * (size + Theme.Space.L), y)
		end
	end
end

local function refreshToasts()
	local height = bottom.AbsoluteSize.Y / Layers.scale()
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
	if wanted ~= minimapSize then
		if minimap then
			minimap:Destroy()
		end
		minimapSize = wanted
		local created = Minimap.new({ Size = wanted, Parent = root })
		created.Instance.AnchorPoint = Vector2.new(1, 0)
		created.Instance.Position = UDim2.new(1, 0, 0, mapTop)
		created:setDots(mapDots)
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
	local touch = InputController.device() == "Touch"
	bottomLift = if driving then drive:dialHeight() + Theme.Space.M elseif touch then HUD.TouchBottomLift else 0
	bottom.Position = UDim2.new(0.5, 0, 1, -bottomLift)
	quick.Instance.Visible = not driving
	drive:layout(touch, root.AbsoluteSize / Layers.scale() - Vector2.new(2, 2) * Theme.Layout.HudMargin)
	drive:setExitHint(InputController.hint("ExitCar"))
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
	local row = Vehicles.ById[StateController.get({ "Vehicles", "Active" }) or Vehicles.StarterVehicle]
	local trunkCapacity = if row and (driving or trunk > 0 or inHand > 0) then row.Trunk else nil
	carry:set({ InHand = inHand, HandCapacity = capacity, Trunk = trunk, TrunkCapacity = trunkCapacity })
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
	goal:set(data)
end

function HudController.setBadge(name: string, count: number?, dot: boolean?)
	rail:setBadge(name, count, dot)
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

function HudController.setTracker(data: Tracker.Data?)
	tracker:set(data)
end

function HudController.setCooldown(name: string, endsAt: number?, seconds: number?)
	quick:setCooldown(name, endsAt, seconds)
end

function HudController.setQuickShown(name: string, shown: boolean)
	quick:setShown(name, shown)
	layoutQuick()
end

function HudController.setDriving(car: DriveHud.Car?)
	driving = car ~= nil
	if car then
		drive:setCar(car)
	end
	drive:setShown(driving)
	layout()
	refreshCarry()
end

function HudController.drive(): DriveHud.DriveHud
	return drive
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
		elseif region == "Dots" then
			HudController.setMapDots(data)
		else
			error("hudSet: no region named " .. tostring(region))
		end
		return true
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
			InputController.trigger("Shop")
		end,
	})
	wallet.Instance.LayoutOrder = 1
	goal = NextGoal.new({ Parent = left, LayoutOrder = 2 })
	strip = EventStrip.new({ Parent = root, Now = now })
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
	quick = QuickButtons.new({ Parent = root, OnActivated = InputController.trigger, Now = now })
	drive = DriveHud.new({
		Parent = root,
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
	bottom:GetPropertyChangedSignal("AbsoluteSize"):Connect(refreshToasts)
	strip.Instance:GetPropertyChangedSignal("AbsoluteSize"):Connect(refreshBanner)
	UIController.Changed:Connect(refreshShown)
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

	running = true
	task.spawn(function()
		while running do
			refreshClock()
			refreshDots()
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
