--!strict
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local Signal = require(Shared.Signal)
local Make = require(script.Parent.Make)
local Theme = require(script.Parent.Theme)

local Layers = {}

export type LayerName = "World" | "Hud" | "Screens" | "Overlays" | "Toasts"

local DISPLAY_ORDER = { World = 1, Hud = 10, Scrim = 19, Screens = 20, OverlayScrim = 29, Overlays = 30, Toasts = 40 }
local PADDED = { Hud = true, Toasts = true }

Layers.Changed = Signal.new()

local guis: { [string]: ScreenGui } = {}
local roots: { [string]: Frame } = {}
local scales: { [string]: UIScale } = {}
local scrims: { [string]: Frame } = {}
local currentScale = 1
local cameraConnection: RBXScriptConnection? = nil

local function viewportHeight(): number
	local camera = Workspace.CurrentCamera
	return if camera then camera.ViewportSize.Y else Theme.Layout.ReferenceHeight
end

local function refresh()
	local layout = Theme.Layout
	local scale = math.clamp(viewportHeight() / layout.ReferenceHeight, layout.MinScale, layout.MaxScale)
	currentScale = scale
	for name, root in roots do
		scales[name].Scale = scale
		root.Size = UDim2.fromScale(1 / scale, 1 / scale)
	end
	Layers.Changed:Fire(scale, Layers.designSize())
end

local function watchCamera()
	if cameraConnection then
		cameraConnection:Disconnect()
		cameraConnection = nil
	end
	local camera = Workspace.CurrentCamera
	if camera then
		cameraConnection = camera:GetPropertyChangedSignal("ViewportSize"):Connect(refresh)
	end
	refresh()
end

local function makeGui(name: string, insets: Enum.ScreenInsets, parent: Instance): ScreenGui
	return Make.new("ScreenGui", {
		Name = name,
		DisplayOrder = DISPLAY_ORDER[name],
		ResetOnSpawn = false,
		ScreenInsets = insets,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	}, parent)
end

function Layers.init()
	local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
	for _, name in { "Scrim", "OverlayScrim" } do
		local scrimGui = makeGui(name, Enum.ScreenInsets.None, playerGui)
		scrims[name] = Make.fill("Scrim", {
			Name = "Scrim",
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			Visible = false,
			Active = true,
		}, scrimGui)
		guis[name] = scrimGui
	end
	for _, name in { "World", "Hud", "Screens", "Overlays", "Toasts" } do
		local gui = makeGui(name, Enum.ScreenInsets.DeviceSafeInsets, playerGui)
		local root = Make.frame({ Name = "Root", Size = UDim2.fromScale(1, 1) }, gui)
		scales[name] = Make.scale(root)
		if PADDED[name] then
			Make.padding(root, Theme.Layout.HudMargin)
		end
		guis[name] = gui
		roots[name] = root
	end
	Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(watchCamera)
	guis.Hud:GetPropertyChangedSignal("AbsoluteSize"):Connect(refresh)
	GuiService:GetPropertyChangedSignal("TopbarInset"):Connect(refresh)
	watchCamera()
end

-- How far the engine's own top bar reaches into the Screens layer, in design pixels.
function Layers.engineBand(): number
	local screens = roots.Screens
	if not screens then
		return 0
	end
	local inset = GuiService:GetGuiInset()
	local top = screens.AbsolutePosition.Y + inset.Y
	return math.max(0, GuiService.TopbarInset.Max.Y - top) / currentScale
end

function Layers.root(name: LayerName): Frame
	return roots[name]
end

function Layers.gui(name: LayerName): ScreenGui
	return guis[name]
end

function Layers.scrim(name: "Scrim" | "OverlayScrim"): Frame
	return scrims[name]
end

function Layers.isReady(): boolean
	return roots.Hud ~= nil
end

function Layers.scale(): number
	return currentScale
end

function Layers.designSize(): Vector2
	local hud = guis.Hud
	if not hud then
		return Vector2.new(Theme.Layout.ReferenceHeight, Theme.Layout.ReferenceHeight)
	end
	return hud.AbsoluteSize / currentScale
end

-- A text size constraint counts screen pixels, not design pixels: unscaled it holds TextScaled text above the box on small screens.
function Layers.fitText(label: TextLabel, minSize: number, maxSize: number): UITextSizeConstraint
	local constraint = Make.new("UITextSizeConstraint", {}, label) :: UITextSizeConstraint
	local function apply()
		constraint.MinTextSize = math.max(1, math.floor(minSize * currentScale))
		constraint.MaxTextSize = math.max(constraint.MinTextSize, math.ceil(maxSize * currentScale))
	end
	apply()
	local connection = Layers.Changed:Connect(apply)
	constraint.Destroying:Connect(function()
		connection:Disconnect()
	end)
	return constraint
end

function Layers.isSheet(): boolean
	local size = Layers.designSize()
	local layout = Theme.Layout
	return size.Y < layout.PanelMaxHeight + 2 * layout.HudMargin or size.X < layout.PanelMaxWidth + 2 * layout.HudMargin
end

function Layers.setHudVisible(visible: boolean)
	guis.Hud.Enabled = visible
	guis.World.Enabled = visible
end

return Layers
