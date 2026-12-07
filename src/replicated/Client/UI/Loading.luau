--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local Game = require(Shared.Config.Game) :: any
local Text = require(Shared.Config.Text) :: any
local Make = require(script.Parent.Make)
local Motion = require(script.Parent.Motion)
local Preview = require(script.Parent.Preview)
local Theme = require(script.Parent.Theme)
local Viewport3D = require(script.Parent.Components.Viewport3D)

local Loading = {}

export type Screen = { Gui: ScreenGui, Group: CanvasGroup, ShownAt: number, Running: boolean, Egg: Viewport3D.Viewport3D }

local CONFIG = Game.Loading
local COMPONENT = Theme.Component
local FILL = "Teal"
local CARD = "Paper"

-- A few tips in a fresh order each join, so a slow load does not show the same line twice.
local function pickTips(): { string }
	local pool = table.clone(Game.LoadingTips)
	local picked: { string } = {}
	local rng = Random.new()
	for _ = 1, math.min(CONFIG.TipCount, #pool) do
		table.insert(picked, table.remove(pool, rng:NextInteger(1, #pool)) :: string)
	end
	return picked
end

local function scaleOf(): number
	local camera = Workspace.CurrentCamera
	local height = if camera then camera.ViewportSize.Y else Theme.Layout.ReferenceHeight
	-- Boosted past the panel scale: nothing else is on screen, and at panel scale the group floated in a third of a 1080p screen.
	return math.clamp(height / Theme.Layout.ReferenceHeight * COMPONENT.LoadingScaleBoost, Theme.Layout.MinScale, COMPONENT.LoadingMaxScale)
end

function Loading.show(): Screen
	local gui = Make.new("ScreenGui", {
		Name = "Loading",
		DisplayOrder = CONFIG.DisplayOrder,
		-- None, not IgnoreGuiInset: that still kept a phone's notch margins, and the world showed at both sides.
		ScreenInsets = Enum.ScreenInsets.None,
		ResetOnSpawn = false,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	}) :: ScreenGui
	local group = Make.new("CanvasGroup", {
		Name = "Group",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
	}, gui) :: CanvasGroup
	-- A UIGradient on the CanvasGroup itself would tint every card inside it.
	local backdrop = Make.fill(FILL, { Name = "Backdrop", Size = UDim2.fromScale(1, 1), ZIndex = 0 }, group)
	Make.gradient(backdrop, FILL, "TealDeep")
	-- Two faint hills rising from the bottom edge: on a bare gradient the lower third of the screen was empty.
	for index, wave in COMPONENT.LoadingWaves do
		local hill = Make.fill(CARD, {
			Name = `Wave{index}`,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(wave.X, 1),
			Size = UDim2.fromScale(wave.Size, wave.Size),
			SizeConstraint = Enum.SizeConstraint.RelativeYY,
			BackgroundTransparency = COMPONENT.LoadingWaveTint,
			ZIndex = 1,
		}, group)
		Make.corner(hill, "Full")
	end
	local scale = scaleOf()
	local body = Make.frame({
		Name = "Body",
		ZIndex = 2,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(1 / scale, 1 / scale),
	}, group)
	Make.scale(body, scale)
	Make.list(body, "V", Theme.Space.XL, {
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		VerticalAlignment = Enum.VerticalAlignment.Center,
	})

	local eggSize: number = CONFIG.EggSizePx
	local stage = Make.frame({ Name = "Stage", Size = UDim2.fromOffset(eggSize, eggSize), LayoutOrder = 1 }, body)
	-- A halo of stacked Paper rings, faintest outside, so it falls off like a glow: one flat ring read as a border, three read as bands.
	-- The outer ring's overhang stays inside the list gap, or it runs into the title.
	local inner: Frame? = nil
	for index, ring in COMPONENT.LoadingHaloRings do
		local size = eggSize * ring.Scale
		local halo = Make.fill(CARD, {
			Name = `Halo{index}`,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromOffset(size, size),
			BackgroundTransparency = ring.Tint,
		}, stage)
		Make.corner(halo, "Full")
		inner = halo
	end
	-- The inner ring breathes while the screen is up: a still frame of this screen read as frozen.
	if inner and not Motion.isReduced() then
		TweenService:Create(
			inner,
			TweenInfo.new(COMPONENT.LoadingPulseSeconds, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
			{ BackgroundTransparency = COMPONENT.LoadingPulseTint }
		):Play()
	end
	local disc = Make.fill(CARD, { Name = "Disc", Size = UDim2.fromScale(1, 1), ZIndex = 2 }, stage)
	Make.corner(disc, "Full")
	-- Regular, not Heavy: a heavy Ink ring inside the halo read as two rings fighting.
	Make.stroke(disc, "Regular", "Ink")
	Make.shadow(disc)
	local egg = Viewport3D.new({
		Model = Preview.egg(CONFIG.EggId),
		Size = UDim2.fromScale(COMPONENT.LoadingEggFill, COMPONENT.LoadingEggFill),
		Turning = not Motion.isReduced(),
		Fallback = "egg",
		FallbackOn = CARD,
		Parent = disc,
	})
	egg.Instance.AnchorPoint = Vector2.new(0.5, 0.5)
	egg.Instance.Position = UDim2.fromScale(0.5, 0.5)
	egg.Instance.ZIndex = 2

	local title = Make.label(Game.Name, { Size = "Mega", Font = "Display", Text = "Ink", On = FILL }, { Name = "Title", LayoutOrder = 2 }, body)
	-- A Paper outline round the letters, like a sticker: flat Ink type on teal was the plainest thing on the screen.
	Make.stroke(title, "Heavy", CARD).ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual

	-- The pill fits its line up to TipWidthPx: at a fixed width a short tip floated in a wide band of Paper.
	local card = Make.fill(CARD, {
		Name = "Tip",
		Size = UDim2.fromOffset(0, 0),
		AutomaticSize = Enum.AutomaticSize.XY,
		LayoutOrder = 3,
	}, body)
	Make.corner(card, "Pill")
	-- A shadow, not an Ink outline: outlined, the pill read as a text field a player might tap.
	Make.shadow(card)
	Make.padding(card, Theme.Space.XL, Theme.Space.M)
	local tipLabel = Make.label("", { Size = "Label", Font = "Body", Text = "Ink", On = CARD }, {
		AutomaticSize = Enum.AutomaticSize.XY,
		Size = UDim2.fromOffset(0, 0),
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Center,
	}, card)
	Make.new("UISizeConstraint", { MaxSize = Vector2.new(CONFIG.TipWidthPx - 2 * Theme.Space.XL, math.huge) }, tipLabel)

	local screen: Screen = { Gui = gui, Group = group, ShownAt = os.clock(), Running = true, Egg = egg }
	local tips = pickTips()
	tipLabel.Text = tips[1] or ""
	-- One dot per tip, the current one a solid pill: without it nothing on screen said the load was moving.
	local dots: { Frame } = {}
	if #tips > 1 then
		local dotSize: number = COMPONENT.LoadingDotSize
		local row = Make.frame({ Name = "Dots", Size = UDim2.fromOffset(0, dotSize), AutomaticSize = Enum.AutomaticSize.X, LayoutOrder = 4 }, body)
		Make.list(row, "H", Theme.Space.S)
		for index = 1, #tips do
			local dot = Make.fill(CARD, { Name = `Dot{index}`, Size = UDim2.fromOffset(dotSize, dotSize), LayoutOrder = index }, row)
			Make.corner(dot, "Full")
			table.insert(dots, dot)
		end
	end
	local function mark(current: number)
		local dotSize: number = COMPONENT.LoadingDotSize
		for index, dot in dots do
			local shown = index == current
			Motion.tween(dot, Theme.Motion.Base, {
				BackgroundTransparency = if shown then 0 else COMPONENT.LoadingDotDim,
				Size = UDim2.fromOffset(if shown then COMPONENT.LoadingDotActiveWidth else dotSize, dotSize),
			})
		end
	end
	mark(1)
	Make.label(Text.Loading.Status, { Size = "Label", Font = "Body", Text = "Ink", On = FILL }, { Name = "Status", LayoutOrder = 5 }, body)
	task.spawn(function()
		local index = 1
		while screen.Running and #tips > 1 do
			task.wait(CONFIG.TipSeconds)
			if not screen.Running then
				break
			end
			index = index % #tips + 1
			tipLabel.TextTransparency = 1
			tipLabel.Text = tips[index]
			Motion.tween(tipLabel, Theme.Motion.Base, { TextTransparency = 0 })
			mark(index)
		end
	end)
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	return screen
end

-- Waits out the shortest showing time so a fast boot does not flash, then fades away.
function Loading.hide(screen: Screen)
	local left = CONFIG.MinSeconds - (os.clock() - screen.ShownAt)
	if left > 0 then
		task.wait(left)
	end
	screen.Running = false
	Motion.tween(screen.Group, CONFIG.FadeSeconds, { GroupTransparency = 1 }).Completed:Once(function()
		screen.Egg:Destroy()
		screen.Gui:Destroy()
	end)
end

return Loading
