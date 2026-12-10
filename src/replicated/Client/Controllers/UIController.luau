--!strict
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local Log = require(Shared.Log)
local Signal = require(Shared.Signal)
local UI = script.Parent.Parent:WaitForChild("UI")
local Layers = require(UI.Layers)
local Make = require(UI.Make)
local Motion = require(UI.Motion)
local Theme = require(UI.Theme)
local Glyph = require(UI.Glyph)
local UiSound = require(UI.UiSound)
local Countdown = require(UI.Components.Countdown)
local Modal = require(UI.Components.Modal)
local Panel = require(UI.Components.Panel)
local Tooltip = require(UI.Components.Tooltip)
local Viewport3D = require(UI.Components.Viewport3D)
local ClientTestBus = require(script.Parent.ClientTestBus)
local StateController = require(script.Parent.StateController)

local UIController = {}

export type Context = { close: () -> (), args: any }
export type View = { Panel: Panel.Panel, FirstFocus: GuiObject?, Destroy: (() -> ())? }
export type Screen = {
	Name: string,
	StudioOnly: boolean?,
	AdminOnly: boolean?,
	build: ((context: Context) -> View)?,
	Launch: ((args: any?) -> ())?,
}

type Open = { Name: string, View: View }

local TAG = "UIController"

UIController.Changed = Signal.new()

local MODAL_Z = 3
local WELCOME = "WelcomeBack"
local WELCOME_PATH = { "Session", "WelcomeBack" }

local screens: { [string]: Screen } = {}
local current: Open? = nil
local modal: Modal.Modal? = nil
local modalShade: Frame? = nil
local sheet: { Panel: Panel.Panel, OnClosed: (() -> ())?, Dimmed: boolean }? = nil
local opened = 0
local closed = 0

local function usesPad(): boolean
	return UserInputService.PreferredInput == Enum.PreferredInput.Gamepad
end

local function showScrim(name: "Scrim" | "OverlayScrim")
	local scrim = Layers.scrim(name)
	scrim.Visible = true
	Motion.tween(scrim, Theme.Motion.Base, { BackgroundTransparency = Theme.ScrimTransparency })
end

local function hideScrim(name: "Scrim" | "OverlayScrim", stillWanted: () -> boolean)
	local scrim = Layers.scrim(name)
	local tween = Motion.tween(scrim, Theme.Motion.Fast, { BackgroundTransparency = 1 })
	tween.Completed:Once(function()
		if not stillWanted() then
			scrim.Visible = false
		end
	end)
end

-- A screen names a Button's frame as its first focus; the selectable part is the hit inside it.
local function focusTarget(target: Instance?): GuiObject?
	if not target then
		return nil
	end
	if target:IsA("GuiObject") and target.Selectable then
		return target
	end
	for _, item in target:GetDescendants() do
		if item:IsA("GuiButton") and item.Selectable then
			return item
		end
	end
	return nil
end

local function focus(target: GuiObject?)
	if usesPad() then
		GuiService.SelectedObject = focusTarget(target)
	end
end

local function dropFocus(inside: Instance)
	local selected = GuiService.SelectedObject
	if selected and selected:IsDescendantOf(inside) then
		GuiService.SelectedObject = nil
	end
end

local function retire(open: Open)
	local view = open.View
	dropFocus(view.Panel.Instance)
	view.Panel.Surface:leave(function()
		if view.Destroy then
			view.Destroy()
		end
		view.Panel:Destroy()
		closed += 1
	end)
end

function UIController.register(screen: Screen)
	if screens[screen.Name] then
		error("UIController: screen " .. screen.Name .. " is registered twice", 2)
	end
	if screen.StudioOnly and not RunService:IsStudio() then
		return
	end
	if screen.AdminOnly and not (require(script.Parent.AdminTools) :: any).isAdmin() then
		return
	end
	screens[screen.Name] = screen
end

function UIController.has(name: string): boolean
	return screens[name] ~= nil
end

function UIController.current(): string?
	return if current then current.Name else nil
end

function UIController.isBlocking(): boolean
	return current ~= nil or modal ~= nil or sheet ~= nil
end

function UIController.open(name: string, args: any?): boolean
	local screen = screens[name]
	if not screen then
		Log.warn(TAG, "No screen named %s", name)
		return false
	end
	if current and current.Name == name then
		return true
	end
	Tooltip.hide()
	if sheet then
		UIController.closeSheet()
	end
	local launch = screen.Launch
	if launch then
		UIController.close()
		launch(args)
		return true
	end
	local build = screen.build :: (context: Context) -> View
	local previous = current
	local view = build({ close = UIController.close, args = args })
	current = { Name = name, View = view }
	opened += 1
	if previous then
		retire(previous)
	else
		showScrim("Scrim")
	end
	view.Panel.Instance.Parent = Layers.root("Screens")
	view.Panel.Surface:enter()
	UiSound.play("open")
	focus(view.FirstFocus or view.Panel.Close.Hit)
	UIController.Changed:Fire(name)
	return true
end

function UIController.close()
	local open = current
	if not open then
		return
	end
	if sheet then
		UIController.closeSheet()
	end
	current = nil
	Tooltip.hide()
	retire(open)
	hideScrim("Scrim", function()
		return current ~= nil
	end)
	UiSound.play("close")
	UIController.Changed:Fire(nil)
end

function UIController.toggle(name: string, args: any?)
	if current and current.Name == name then
		UIController.close()
	else
		UIController.open(name, args)
	end
end

local function closeModal(instance: Modal.Modal)
	if modal ~= instance then
		return
	end
	modal = nil
	dropFocus(instance.Instance)
	local shade = modalShade
	if shade then
		modalShade = nil
		Motion.tween(shade, Theme.Motion.Fast, { BackgroundTransparency = 1 }).Completed:Once(function()
			shade:Destroy()
		end)
	else
		hideScrim("OverlayScrim", function()
			return modal ~= nil or (sheet ~= nil and sheet.Dimmed)
		end)
	end
	instance.Surface:leave(function()
		instance:Destroy()
	end)
	if current then
		focus(current.View.FirstFocus or current.View.Panel.Close.Hit)
	end
	UIController.Changed:Fire(UIController.current())
end

function UIController.confirm(props: Modal.Props): Modal.Modal
	if modal then
		modal:cancel()
	end
	Tooltip.hide()
	local instance = Modal.new(props)
	modal = instance
	instance.Closed = function()
		closeModal(instance)
	end
	-- The overlay scrim sits under the Overlays layer, so it cannot dim an open sheet: the modal brings its own shade.
	if sheet then
		if not modalShade then
			local shade = Make.fill("Scrim", { Name = "ModalShade", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = MODAL_Z - 1 }, Layers.root("Overlays"))
			Motion.tween(shade, Theme.Motion.Base, { BackgroundTransparency = Theme.ScrimTransparency })
			modalShade = shade
		end
	else
		showScrim("OverlayScrim")
	end
	instance.Instance.ZIndex = MODAL_Z
	instance.Instance.Parent = Layers.root("Overlays")
	instance.Surface:enter()
	UiSound.play("open")
	focus(instance.Cancel.Hit)
	UIController.Changed:Fire(UIController.current())
	return instance
end

function UIController.modal(): Modal.Modal?
	return modal
end

function UIController.closeSheet()
	local open = sheet
	if not open then
		return
	end
	sheet = nil
	Tooltip.hide()
	dropFocus(open.Panel.Instance)
	if open.Dimmed then
		hideScrim("OverlayScrim", function()
			return modal ~= nil or (sheet ~= nil and sheet.Dimmed)
		end)
	end
	if current then
		current.View.Panel.Close.Instance.Visible = true
		current.View.Panel.Surface:moveTo(current.View.Panel:rest())
		focus(current.View.FirstFocus or current.View.Panel.Close.Hit)
	end
	open.Panel.Surface:leave(function()
		open.Panel:Destroy()
	end)
	if open.OnClosed then
		task.spawn(open.OnClosed)
	end
	UiSound.play("close")
	UIController.Changed:Fire(UIController.current())
end

-- A sheet sits beside the open screen when both fit side by side, and over it with a dimmer when they do not.
function UIController.openSheet(panel: Panel.Panel, onClosed: (() -> ())?)
	if sheet then
		UIController.closeSheet()
	end
	Tooltip.hide()
	local gap: number = Theme.Component.SheetGap
	local sheetWidth = panel.Instance.Size.X.Offset
	local beside = false
	if current and not Layers.isSheet() then
		local screenWidth = current.View.Panel.Instance.Size.X.Offset
		if screenWidth + sheetWidth + gap <= Layers.designSize().X then
			beside = true
			current.View.Panel.Surface:moveTo(UDim2.new(0.5, -(sheetWidth + gap) / 2, 0.5, 0))
			panel.Surface:setRest(UDim2.new(0.5, (screenWidth + gap) / 2, 0.5, 0))
		end
	end
	sheet = { Panel = panel, OnClosed = onClosed, Dimmed = not beside }
	if not beside then
		showScrim("OverlayScrim")
		-- Under the shade the screen's own close button still showed beside the sheet's, two of the same control.
		if current then
			current.View.Panel.Close.Instance.Visible = false
		end
	end
	panel.Instance.Parent = Layers.root("Overlays")
	panel.Surface:enter()
	UiSound.play("open")
	focus(panel.Close.Hit)
	UIController.Changed:Fire(UIController.current())
end

function UIController.hasSheet(): boolean
	return sheet ~= nil
end

function UIController.back()
	if modal then
		modal:cancel()
	elseif sheet then
		UIController.closeSheet()
	elseif current then
		UIController.close()
	end
end

function UIController.counts(): { Opened: number, Closed: number }
	return { Opened = opened, Closed = closed }
end

local function shownUnder(item: GuiObject, root: Instance): boolean
	local at: Instance? = item
	while at and at ~= root do
		if at:IsA("GuiObject") and not at.Visible then
			return false
		end
		at = at.Parent
	end
	return true
end

local function hitsUnder(root: Instance): { GuiButton }
	local hits: { GuiButton } = {}
	for _, item in root:GetDescendants() do
		if item:IsA("GuiButton") and item.Selectable and shownUnder(item, root) then
			table.insert(hits, item)
		end
	end
	return hits
end

type Rect = { X0: number, Y0: number, X1: number, Y1: number }

local OVERLAP_SHARE = 0.15

local function rectOf(item: GuiObject): Rect
	local at, size = item.AbsolutePosition, item.AbsoluteSize
	return { X0 = at.X, Y0 = at.Y, X1 = at.X + size.X, Y1 = at.Y + size.Y }
end

local function clip(a: Rect, b: Rect): Rect?
	local r = { X0 = math.max(a.X0, b.X0), Y0 = math.max(a.Y0, b.Y0), X1 = math.min(a.X1, b.X1), Y1 = math.min(a.Y1, b.Y1) }
	return if r.X1 - r.X0 > 1 and r.Y1 - r.Y0 > 1 then r else nil
end

-- The part of an item left on screen once every clipping ancestor (a scroll window, ClipsDescendants) has cut it.
local function seen(item: GuiObject, stop: Instance): Rect?
	local rect: Rect? = rectOf(item)
	local at = item.Parent
	while rect and at and at ~= stop do
		if at:IsA("GuiObject") and (at:IsA("ScrollingFrame") or at.ClipsDescendants) then
			rect = clip(rect, rectOf(at))
		end
		at = at.Parent
	end
	return rect
end

local function draws(item: GuiObject): boolean
	if (item:IsA("TextLabel") or item:IsA("TextButton") or item:IsA("TextBox")) and (item :: any).Text ~= "" and (item :: any).TextTransparency < 1 then
		return true
	end
	if (item:IsA("ImageLabel") or item:IsA("ImageButton")) and (item :: any).Image ~= "" and (item :: any).ImageTransparency < 1 then
		return true
	end
	return item.BackgroundTransparency < 1
end

local function ancestorOf(a: Instance, b: Instance): boolean
	return a:IsAncestorOf(b) or b:IsAncestorOf(a)
end

-- Layout faults of what is open at this screen size: anything drawn past the safe area or under the engine's top bar,
-- text that does not fit its box, buttons whose hit areas overlap, plus the gamepad walk.
local function audit(root: Instance): { [string]: any }
	local gui = root:FindFirstAncestorOfClass("ScreenGui") :: ScreenGui
	local safe = { X0 = gui.AbsolutePosition.X, Y0 = gui.AbsolutePosition.Y, X1 = gui.AbsolutePosition.X + gui.AbsoluteSize.X, Y1 = gui.AbsolutePosition.Y + gui.AbsoluteSize.Y }
	local insetY = GuiService:GetGuiInset().Y
	local bar = GuiService.TopbarInset
	local barBottom = bar.Max.Y - insetY
	local out, under, unfit, overlap = {}, {}, {}, {}
	local checked = 0
	for _, item in root:GetDescendants() do
		if not item:IsA("GuiObject") or not shownUnder(item, root) or not draws(item) then
			continue
		end
		local rect = seen(item, gui)
		if not rect then
			continue
		end
		checked += 1
		if rect.X0 < safe.X0 - 1 or rect.Y0 < safe.Y0 - 1 or rect.X1 > safe.X1 + 1 or rect.Y1 > safe.Y1 + 1 then
			table.insert(out, item:GetFullName())
		end
		-- A scrim dims the whole screen on purpose, the engine's bar included.
		if item.Name ~= "Scrim" and rect.Y0 < barBottom - 1 and (rect.X0 < bar.Min.X - 1 or rect.X1 > bar.Max.X + 1) then
			table.insert(under, item:GetFullName())
		end
		-- TextFits reads false on a label sized by its own text even when the text is whole, so compare the bounds instead.
		if (item:IsA("TextLabel") or item:IsA("TextButton")) and (item :: any).TextTruncate == Enum.TextTruncate.None then
			local bounds: Vector2 = (item :: any).TextBounds
			if bounds.X > item.AbsoluteSize.X + 1 or bounds.Y > item.AbsoluteSize.Y + 1 then
				table.insert(unfit, item:GetFullName() .. " '" .. string.sub((item :: any).Text, 1, 30) .. "'")
			end
		end
	end
	local hits = hitsUnder(root)
	for i = 1, #hits do
		local a = seen(hits[i], gui)
		for j = i + 1, #hits do
			local b = seen(hits[j], gui)
			if a and b and not ancestorOf(hits[i], hits[j]) and clip(a, b) then
				local c = clip(a, b) :: Rect
				local area = function(r: Rect): number
					return (r.X1 - r.X0) * (r.Y1 - r.Y0)
				end
				-- Touch minimums grow small hits past their faces, so neighbours may share a thin strip; a fault is a real share.
				if area(c) > OVERLAP_SHARE * math.min(area(a), area(b)) then
					table.insert(overlap, hits[i]:GetFullName() .. " x " .. hits[j]:GetFullName())
				end
			end
		end
	end
	return { Checked = checked, Out = out, UnderBar = under, Unfit = unfit, Overlap = overlap }
end

local function registerCommands()
	ClientTestBus.register("uiOpen", function(arguments: ClientTestBus.Arguments)
		return UIController.open(arguments.Name, arguments.Args)
	end)
	ClientTestBus.register("uiClose", function()
		UIController.back()
		return UIController.current()
	end)
	ClientTestBus.register("uiConfirm", function(arguments: ClientTestBus.Arguments)
		UIController.confirm({ Title = arguments.Title, Body = arguments.Body, Glyph = arguments.Glyph, Danger = arguments.Danger })
		return true
	end)
	ClientTestBus.register("uiState", function()
		local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
		local selected = GuiService.SelectedObject
		return {
			Current = UIController.current(),
			Modal = modal ~= nil,
			Sheet = sheet ~= nil,
			Counts = UIController.counts(),
			Instances = #playerGui:GetDescendants(),
			ScreenChildren = #Layers.root("Screens"):GetChildren(),
			OverlayChildren = #Layers.root("Overlays"):GetChildren(),
			Selected = if selected then selected:GetFullName() else nil,
			Reduced = Motion.isReduced(),
			Sounds = UiSound.counts(),
			Countdowns = Countdown.liveCount(),
			Viewports = Viewport3D.liveCount(),
		}
	end)
	ClientTestBus.register("uiTab", function(arguments: ClientTestBus.Arguments)
		local open = current
		if not open or not open.View.Panel.Tabs then
			error("uiTab: the open screen has no tabs")
		end
		(open.View.Panel.Tabs :: any):choose(arguments.Id)
		return true
	end)
	ClientTestBus.register("uiScroll", function(arguments: ClientTestBus.Arguments)
		local open = current
		if not open then
			error("uiScroll: no screen is open")
		end
		local body = open.View.Panel.Body
		local range = math.max(0, body.AbsoluteCanvasSize.Y - body.AbsoluteWindowSize.Y)
		local target = if arguments.Pixels then arguments.Pixels * Layers.scale() else range * (arguments.Share or 0)
		body.CanvasPosition = Vector2.new(0, math.clamp(target, 0, range))
		return { Range = range, Position = body.CanvasPosition.Y, Window = body.AbsoluteWindowSize.Y }
	end)
	ClientTestBus.register("uiWalk", function()
		local root: Instance? = if modal then modal.Instance
			elseif sheet then sheet.Panel.Instance
			elseif current then current.View.Panel.Instance
			else nil
		if not root then
			error("uiWalk: nothing is open")
		end
		local hits = hitsUnder(root)
		local missing = {}
		local selectedOk = 0
		local touch = Theme.Layout.TouchTargetMin * Layers.scale()
		local small = {}
		for _, hit in hits do
			if hit.SelectionImageObject == nil then
				table.insert(missing, hit:GetFullName())
			end
			GuiService.SelectedObject = hit
			if GuiService.SelectedObject == hit then
				selectedOk += 1
			end
			if hit.AbsoluteSize.X < touch - 1 or hit.AbsoluteSize.Y < touch - 1 then
				table.insert(small, hit:GetFullName())
			end
		end
		GuiService.SelectedObject = nil
		return { Hits = #hits, Selected = selectedOk, MissingRing = missing, UnderTouchMin = small }
	end)
	ClientTestBus.register("hudAudit", function(arguments: ClientTestBus.Arguments)
		local root = Layers.root(arguments.Layer or "Hud")
		local result = audit(root)
		local touch = Theme.Layout.TouchTargetMin * Layers.scale()
		local small, onJump = {}, {}
		local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
		local touchGui = playerGui:FindFirstChild("TouchGui")
		local jump = touchGui and touchGui:FindFirstChild("JumpButton", true) :: GuiObject?
		local jumpRect = if jump and jump.Visible and touchGui and (touchGui :: ScreenGui).Enabled then rectOf(jump) else nil
		local shown = 0
		for _, hit in hitsUnder(root) do
			local rect = seen(hit, root:FindFirstAncestorOfClass("ScreenGui") :: Instance)
			if not rect then
				continue
			end
			shown += 1
			if hit.AbsoluteSize.X < touch - 1 or hit.AbsoluteSize.Y < touch - 1 then
				table.insert(small, hit:GetFullName())
			end
			if jumpRect and clip(rect, jumpRect) then
				table.insert(onJump, hit:GetFullName())
			end
		end
		result.Buttons = shown
		result.UnderTouchMin = small
		result.OnJump = onJump
		result.Jump = jumpRect ~= nil
		return result
	end)
	ClientTestBus.register("uiAudit", function()
		local root: Instance? = if modal then modal.Instance
			elseif sheet then sheet.Panel.Instance
			elseif current then current.View.Panel.Instance
			else nil
		if not root then
			error("uiAudit: nothing is open")
		end
		local result = audit(root)
		local tabs = {}
		local open = current
		local panelTabs = open and not modal and not sheet and open.View.Panel.Tabs
		if panelTabs then
			for _, entry in (panelTabs :: any)._entries do
				table.insert(tabs, entry.Id)
			end
			result.Tab = (panelTabs :: any):selected()
		end
		result.Tabs = tabs
		result.Sheet = Layers.isSheet()
		-- What a pad lands on when this screen opens (focus() runs only when the engine reports a pad).
		local target: GuiObject? = if open and not modal and not sheet then focusTarget(open.View.FirstFocus or open.View.Panel.Close.Hit) else nil
		-- After a redraw the first focus may be gone; the SelectedObject watcher then gives the pad the panel's first button.
		if open and not modal and not sheet and (target == nil or not target:IsDescendantOf(root :: Instance)) then
			target = hitsUnder(root :: Instance)[1]
			result.FocusAfterRedraw = true
		end
		result.Focus = if target then target:GetFullName() else nil
		result.FocusReady = target ~= nil and target:IsDescendantOf(root :: Instance) and shownUnder(target, root :: Instance)
		return result
	end)
	ClientTestBus.register("uiSelect", function(arguments: ClientTestBus.Arguments)
		local root: Instance? = if modal then modal.Instance
			elseif sheet then sheet.Panel.Instance
			elseif current then current.View.Panel.Instance
			else nil
		if not root then
			error("uiSelect: nothing is open")
		end
		local hits = hitsUnder(root)
		local target: GuiButton? = nil
		for _, hit in hits do
			local parent = hit.Parent
			if parent and parent.Name == arguments.Name then
				target = hit
				break
			end
		end
		GuiService.SelectedObject = target
		return target ~= nil
	end)
	ClientTestBus.register("glyphCheck", function()
		local built, failed = 0, {}
		for _, name in Theme.Glyphs do
			local ok, result = pcall(Glyph.new, name, Theme.Component.GlyphSize.Medium, Theme.color("Ink"))
			if ok and #result:GetChildren() > 0 then
				built += 1
				result:Destroy()
			else
				table.insert(failed, name)
			end
		end
		return { Required = #Theme.Glyphs, Built = built, Failed = failed, Known = #Glyph.names() }
	end)
	ClientTestBus.register("uiReduceMotion", function(arguments: ClientTestBus.Arguments)
		Motion.setReduced(arguments.On == true)
		return Motion.isReduced()
	end)
end

function UIController.init()
	Layers.init()
	registerCommands()
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, false)
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false)
	Motion.setReduced(StateController.get({ "Settings", "ReduceMotion" }) == true)
	StateController.observe({ "Settings", "ReduceMotion" }, function(value: any)
		Motion.setReduced(value == true)
	end)
end

function UIController.start()
	-- The engine keeps Escape for its own menu and never passes it to scripts
	-- (measured), so a screen closes when that menu opens.
	GuiService.MenuOpened:Connect(function()
		if modal then
			modal:cancel()
		end
		UIController.close()
	end)
	-- A screen that draws its rows again destroys the button a pad had selected (the Thread catalog on load); the pad moves
	-- to the panel's first button instead of being left with nothing selected.
	GuiService:GetPropertyChangedSignal("SelectedObject"):Connect(function()
		if GuiService.SelectedObject ~= nil or not usesPad() or modal or sheet or not current then
			return
		end
		task.defer(function()
			local open = current
			if GuiService.SelectedObject == nil and open and not modal and not sheet then
				GuiService.SelectedObject = hitsUnder(open.View.Panel.Instance)[1]
			end
		end)
	end)
	local screenFolder = UI:WaitForChild("Screens")
	for _, module in screenFolder:GetChildren() do
		if module:IsA("ModuleScript") then
			UIController.register(require(module) :: any)
		end
	end
	local function welcome(value: any)
		if value ~= nil and UIController.current() ~= WELCOME then
			UIController.open(WELCOME)
		end
	end
	StateController.observe(WELCOME_PATH, welcome)
	welcome(StateController.get(WELCOME_PATH))
end

return UIController
