--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local Copy = require(Shared.Copy)
local Text = require(Shared.Config.Text) :: any
local Vehicles = require(Shared.Config.Vehicles) :: any
local UI = script.Parent.Parent
local CarStats = require(UI.CarStats)
local Glyph = require(UI.Glyph)
local Make = require(UI.Make)
local Motion = require(UI.Motion)
local Theme = require(UI.Theme)
local Focus = require(UI.Focus)
local UiSound = require(UI.UiSound)

local DriveHud = {}
DriveHud.__index = DriveHud

export type Props = { Parent: Instance?, Backdrop: Instance?, OnExit: () -> (), OnHorn: () -> () }
export type Pads = { Throttle: number, Steer: number, Handbrake: boolean, Nitro: boolean }
export type Car = { Id: string, TopSpeed: number, Class: string, NitroSeconds: number }

type Pad = { Name: string, Face: Frame, Scale: UIScale, Fill: string, Touches: { [InputObject]: boolean } }
type Streak = { Line: Frame, Angle: number, Phase: number }

local DRIVE = Theme.Hud.Drive
local SEGMENT_LIT = "Teal"
local SEGMENT_BOOST = "Sun"
local SEGMENT_OFF = "Sand"
local NITRO_FILL = "Sun"
local PILL_FILL = "Paper"
local CLASS_FILL = "Ink"
local HINT_FILL = "Ink"
local PRESSED_PLAIN = "Sand"
-- Pale in nitro too: yellow streaks over the sky and palms read as confetti.
local STREAK_FILL = "Paper"
local PAD_ITEMS = {
	{ Name = "Left", Glyph = "arrow_left", Fill = "Paper", Label = nil },
	{ Name = "Right", Glyph = "arrow_right", Fill = "Paper", Label = nil },
	{ Name = "Gas", Glyph = "arrow_up", Fill = "Teal", Label = "Gas" },
	{ Name = "Brake", Glyph = "arrow_down", Fill = "Paper", Label = "Brake" },
	{ Name = "Nitro", Glyph = "flame", Fill = "Sun", Label = "Nitro" },
	{ Name = "Handbrake", Glyph = "handbrake", Fill = "Paper", Label = "Handbrake" },
}

local function isPress(input: InputObject): boolean
	return input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1
end

local function arcPoint(size: number, radius: number, degrees: number): UDim2
	local radians = math.rad(degrees)
	return UDim2.fromOffset(size / 2 + radius * math.sin(radians), size / 2 - radius * math.cos(radians))
end

local function hintChip(parent: Instance, order: number): (Frame, TextLabel)
	local size: number = Theme.Hud.KeyHintSize
	local chip = Make.fill(HINT_FILL, {
		Name = "Hint",
		Size = UDim2.fromOffset(size, size),
		AutomaticSize = Enum.AutomaticSize.X,
		LayoutOrder = order,
	}, parent)
	Make.corner(chip, "Small")
	Make.padding(chip, Theme.Space.XS, 0)
	local label = Make.label("", { Size = "Caption", Font = "Display", Text = Theme.textOnRole(HINT_FILL), On = HINT_FILL }, {
		Size = UDim2.fromScale(0, 1),
		AutomaticSize = Enum.AutomaticSize.X,
		TextXAlignment = Enum.TextXAlignment.Center,
	}, chip)
	Make.new("UISizeConstraint", { MinSize = Vector2.new(size - 2 * Theme.Space.XS, 0) }, label)
	return chip, label
end

function DriveHud.new(props: Props)
	local root = Make.frame({ Name = "Drive", Size = UDim2.fromScale(1, 1), Visible = false })
	local size: number = DRIVE.DialSize
	local connections: { RBXScriptConnection } = {}

	local random = Random.new()
	-- On the World layer under the HUD: drawn inside the HUD, the lines crossed the money and goal pills.
	local streakLayer = Make.frame({ Name = "Streaks", Size = UDim2.fromScale(1, 1), Visible = false }, props.Backdrop or root)
	local streaks: { Streak } = {}
	for _ = 1, DRIVE.StreakCount do
		local line = Make.fill(STREAK_FILL, {
			Name = "Streak",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Size = UDim2.fromOffset(DRIVE.StreakWidth, DRIVE.StreakLength[1]),
			BackgroundTransparency = 1,
		}, streakLayer)
		Make.corner(line, "Full")
		-- The frame's top points out from the middle: solid at the outer end, fading to nothing toward the car.
		Make.new("UIGradient", {
			Rotation = 90,
			Transparency = NumberSequence.new(0, 1),
		}, line)
		table.insert(streaks, { Line = line, Angle = random:NextNumber(0, 2 * math.pi), Phase = random:NextNumber() })
	end

	local dial = Make.fill("Paper", {
		Name = "Dial",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -DRIVE.BottomGap),
		Size = UDim2.fromOffset(size, size),
	}, root)
	Make.corner(dial, "Full")
	Make.stroke(dial, "Regular", "Ink")
	Make.shadow(dial)

	local count: number = DRIVE.Segments
	local sweep: number = DRIVE.SweepDegrees
	local radius = size / 2 - DRIVE.SegmentInset - DRIVE.SegmentLength / 2
	local segments: { Frame } = {}
	for index = 1, count do
		local degrees = -sweep / 2 + sweep * (index - 0.5) / count
		local segment = Make.fill(SEGMENT_OFF, {
			Name = "Segment",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = arcPoint(size, radius, degrees),
			Size = UDim2.fromOffset(DRIVE.SegmentWidth, DRIVE.SegmentLength),
			Rotation = degrees,
			ZIndex = 2,
		}, dial)
		Make.corner(segment, "Full")
		segments[index] = segment
	end

	local speed = Make.label("0", { Size = "Display", Font = "Numbers", Text = "Ink", On = "Paper" }, {
		Name = "Speed",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.43),
		TextXAlignment = Enum.TextXAlignment.Center,
		ZIndex = 3,
	}, dial)
	Make.label(Text.Hud.SpeedUnit, { Size = "Label", Font = "Display", Text = "TextMuted", On = "Paper" }, {
		Name = "Unit",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, DRIVE.UnitY),
		TextXAlignment = Enum.TextXAlignment.Center,
		ZIndex = 3,
	}, dial)

	local side = Make.frame({
		Name = "Side",
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0.5, size / 2 + DRIVE.SideGap, 1, -DRIVE.BottomGap),
		AutomaticSize = Enum.AutomaticSize.XY,
	}, root)
	Make.list(side, "V", Theme.Space.S)
	local function sidePill(name: string, order: number): (Frame, UIScale)
		local holder = Make.frame({ Name = name, Size = UDim2.fromOffset(0, DRIVE.SidePill), AutomaticSize = Enum.AutomaticSize.X, LayoutOrder = order }, side)
		local pill = Make.fill(PILL_FILL, {
			Name = "Face",
			Size = UDim2.fromScale(0, 1),
			AutomaticSize = Enum.AutomaticSize.X,
		}, holder)
		Make.corner(pill, "Pill")
		Make.stroke(pill, "Regular", "Ink")
		Make.shadow(pill)
		Make.padding(pill, Theme.Space.L, 0)
		Make.list(pill, "H", Theme.Space.S)
		return pill, Make.scale(pill)
	end

	local trunkPill = sidePill("Trunk", 1)
	local trunkGlyph = Glyph.new("trunk", Theme.Component.GlyphSize.Medium, Theme.text("Ink", PILL_FILL))
	trunkGlyph.LayoutOrder = 1
	trunkGlyph.Parent = trunkPill
	local trunkCount = Make.label("", { Size = "Title", Font = "Numbers", Text = "Ink", On = PILL_FILL }, { Name = "Count", LayoutOrder = 2 }, trunkPill)

	local nitroPill, nitroScale = sidePill("Nitro", 2)
	local flame = Glyph.new("flame", Theme.Component.GlyphSize.Medium, Theme.text("Ink", PILL_FILL))
	flame.LayoutOrder = 1
	flame.Parent = nitroPill
	local nitro = Make.fill(SEGMENT_OFF, {
		Name = "Bar",
		Size = UDim2.fromOffset(DRIVE.NitroWidth, DRIVE.NitroHeight),
		LayoutOrder = 2,
	}, nitroPill)
	Make.corner(nitro, "Full")
	Make.stroke(nitro, "Thin", "Ink")
	-- The fill sits inside the outline: touching it, the unfilled end of the track read as a dark ring past the fill.
	local fillInset: number = Theme.Stroke.Regular
	Make.padding(nitro, fillInset, fillInset, fillInset, fillInset)
	local nitroFill = Make.fill(NITRO_FILL, { Name = "Fill", Size = UDim2.fromScale(1, 1) }, nitro)
	Make.corner(nitroFill, "Full")

	local chipSize: number = DRIVE.ClassChip
	local classChip = Make.fill(CLASS_FILL, {
		Name = "Class",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 1, -chipSize / 2 - Theme.Space.S),
		Size = UDim2.fromOffset(0, chipSize),
		AutomaticSize = Enum.AutomaticSize.X,
		ZIndex = 3,
	}, dial)
	Make.corner(classChip, "Full")
	Make.padding(classChip, Theme.Space.S, 0)
	local classLabel = Make.label("", { Size = "Label", Font = "Display", Text = Theme.textOnRole(CLASS_FILL), On = CLASS_FILL }, {
		Size = UDim2.fromScale(0, 1),
		AutomaticSize = Enum.AutomaticSize.X,
		TextXAlignment = Enum.TextXAlignment.Center,
		ZIndex = 4,
	}, classChip)

	local horn = Make.hit({ Name = "Horn", Size = UDim2.fromScale(1, 1), ZIndex = 5, Selectable = false }, dial)
	table.insert(connections, horn.Activated:Connect(function()
		props.OnHorn()
	end))

	-- A labelled pill on the dial's floor line, as on board 03: the key cap leads on a keyboard, the exit glyph on touch.
	local exitHolder = Make.frame({
		Name = "Exit",
		AnchorPoint = Vector2.new(1, 1),
		Size = UDim2.fromOffset(0, DRIVE.SidePill),
		AutomaticSize = Enum.AutomaticSize.X,
	}, root)
	local exitFace = Make.fill(PILL_FILL, { Name = "Face", Size = UDim2.fromScale(0, 1), AutomaticSize = Enum.AutomaticSize.X }, exitHolder)
	Make.corner(exitFace, "Pill")
	Make.stroke(exitFace, "Regular", "Ink")
	Make.shadow(exitFace)
	Make.padding(exitFace, Theme.Space.M, 0, Theme.Space.L, 0)
	Make.list(exitFace, "H", Theme.Space.S)
	local exitScale = Make.scale(exitFace)
	local exitGlyph = Glyph.new("exit", Theme.Component.GlyphSize.Medium, Theme.text("Ink", PILL_FILL))
	exitGlyph.LayoutOrder = 1
	exitGlyph.Parent = exitFace
	local exitHint, exitHintLabel = hintChip(exitFace, 1)
	exitHint.Visible = false
	Make.label(Text.Hud.Exit, { Size = "Title", Font = "Heading", Text = "Ink", On = PILL_FILL }, { Name = "Label", LayoutOrder = 2 }, exitFace)
	local exitHit = Make.hit({ Name = "Hit", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), ZIndex = 5 }, exitHolder)
	Make.new("UISizeConstraint", { MinSize = Vector2.new(Theme.Layout.TouchTargetMin, Theme.Layout.TouchTargetMin) }, exitHit)
	Focus.attach(exitHit, "Pill", 1, math.min(1, DRIVE.SidePill / Theme.Layout.TouchTargetMin))
	for _, connection in Motion.pressable(exitHit, exitScale) do
		table.insert(connections, connection)
	end
	table.insert(connections, exitHit.Activated:Connect(function()
		UiSound.play("click")
		task.spawn(props.OnExit)
	end))

	local padRoot = Make.frame({ Name = "Pads", Size = UDim2.fromScale(1, 1), Visible = false }, root)
	local pads: { [string]: Pad } = {}
	for _, item in PAD_ITEMS do
		local padSize: number = DRIVE.PadSize
		local holder = Make.frame({ Name = item.Name, Size = UDim2.fromOffset(padSize, padSize) }, padRoot)
		local face = Make.fill(item.Fill, {
			Name = "Face",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(1, 1),
		}, holder)
		Make.corner(face, "Large")
		Make.stroke(face, "Regular", "Ink")
		Make.shadow(face)
		local scale = Make.scale(face)
		local column = Make.frame({ Size = UDim2.fromScale(1, 1) }, face)
		Make.list(column, "V", Theme.Space.XS, {
			HorizontalAlignment = Enum.HorizontalAlignment.Center,
			VerticalAlignment = Enum.VerticalAlignment.Center,
		})
		local glyph = Glyph.new(item.Glyph, Theme.Component.GlyphSize.Large, Theme.textOn(item.Fill))
		glyph.LayoutOrder = 1
		glyph.Parent = column
		if item.Label then
			Make.label(Text.Hud.Drive[item.Label], { Size = "Caption", Font = "Display", Text = Theme.textOnRole(item.Fill), On = item.Fill }, {
				LayoutOrder = 2,
			}, column)
		end
		local pad: Pad = { Name = item.Name, Face = face, Scale = scale, Fill = item.Fill, Touches = {} }
		pads[item.Name] = pad
		local hit = Make.hit({ Name = "Hit", Size = UDim2.fromScale(1, 1), ZIndex = 5, Selectable = false }, holder)
		table.insert(connections, hit.InputBegan:Connect(function(input: InputObject)
			if isPress(input) then
				pad.Touches[input] = true
				scale.Scale = DRIVE.PressedScale
				local deep = Theme.deepRole(pad.Fill)
				face.BackgroundColor3 = Theme.color(if deep == pad.Fill then PRESSED_PLAIN else deep)
			end
		end))
	end
	local function release(input: InputObject)
		for _, pad in pads do
			if pad.Touches[input] then
				pad.Touches[input] = nil
				if next(pad.Touches) == nil then
					pad.Scale.Scale = 1
					pad.Face.BackgroundColor3 = Theme.color(pad.Fill)
				end
			end
		end
	end
	table.insert(connections, UserInputService.InputEnded:Connect(release))
	table.insert(connections, UserInputService.TouchEnded:Connect(release))

	local self = setmetatable({
		Instance = root,
		_dial = dial,
		_segments = segments,
		_speed = speed,
		_nitro = nitroPill.Parent :: Frame,
		_nitroFill = nitroFill,
		_nitroScale = nitroScale,
		_nitroBar = nitro,
		_boosting = false,
		_trunk = trunkPill.Parent :: Frame,
		_trunkCount = trunkCount,
		_classLabel = classLabel,
		_exit = exitHolder,
		_exitGlyph = exitGlyph,
		_exitScale = exitScale,
		_exitHint = exitHint,
		_exitHintLabel = exitHintLabel,
		_padRoot = padRoot,
		_pads = pads,
		_connections = connections,
		_streakLayer = streakLayer,
		_streaks = streaks,
		_random = random,
		_max = 1,
		_shown = 0,
		_lit = -1,
		_boostFrom = count + 1,
		_touch = false,
	}, DriveHud)
	root.Parent = props.Parent
	return self
end

export type DriveHud = typeof(DriveHud.new({ OnExit = function() end, OnHorn = function() end }))

function DriveHud.setCar(self: DriveHud, car: Car)
	local boosted = car.NitroSeconds > 0
	self._max = car.TopSpeed * (1 + Vehicles.NitroSpeedBonus)
	local share = car.TopSpeed / self._max
	local count = #self._segments
	self._boostFrom = math.floor(share * count + 0.5) + 1
	self._classLabel.Text = CarStats.classText(car.Id)
	self._nitro.Visible = boosted
	self._lit = -1
	self:setSpeed(0)
end

function DriveHud.setSpeed(self: DriveHud, value: number)
	local shown = math.max(0, math.floor(value + 0.5))
	if shown ~= self._shown then
		self._shown = shown
		self._speed.Text = tostring(shown)
	end
	local count = #self._segments
	local lit = math.clamp(math.floor(value / self._max * count + 0.5), 0, count)
	if lit == self._lit then
		return
	end
	self._lit = lit
	for index, segment in self._segments do
		local role = if index > lit then SEGMENT_OFF elseif index >= self._boostFrom then SEGMENT_BOOST else SEGMENT_LIT
		segment.BackgroundColor3 = Theme.color(role)
	end
end

-- Nitro is Sun everywhere, as the dial's boost range is: burning shows by the pill's pop and the Sun streaks, not a second color.
function DriveHud.setNitro(self: DriveHud, share: number, active: boolean)
	self._nitroFill.Size = UDim2.fromScale(math.clamp(share, 0, 1), 1)
	self._nitroFill.Visible = share > 0
	if active ~= self._boosting then
		self._boosting = active
		if not Motion.isReduced() then
			Motion.tween(self._nitroScale, Theme.Motion.Base, { Scale = if active then DRIVE.NitroActiveScale else 1 })
		end
	end
end

function DriveHud.setTrunk(self: DriveHud, count: number, capacity: number?)
	self._trunk.Visible = capacity ~= nil and capacity > 0
	if capacity then
		self._trunkCount.Text = Copy.named(Text.Common.Count, { count = tostring(count), capacity = tostring(capacity) })
	end
end

-- Lines that run out from the middle toward the edges, behind every other part of the HUD; the middle stays clear for the car.
function DriveHud.setStreaks(self: DriveHud, strength: number, dt: number)
	local on = strength > 0 and not Motion.isReduced()
	self._streakLayer.Visible = on
	if not on then
		return
	end
	local size = self._streakLayer.AbsoluteSize
	local short, long = DRIVE.StreakLength[1], DRIVE.StreakLength[2]
	for _, streak in self._streaks do
		streak.Phase += dt * DRIVE.StreakRate
		if streak.Phase >= 1 then
			streak.Phase -= 1
			streak.Angle = self._random:NextNumber(0, 2 * math.pi)
		end
		local phase = streak.Phase
		local reach = (DRIVE.StreakInner + (DRIVE.StreakOuter - DRIVE.StreakInner) * phase) / 2
		local x, y = math.cos(streak.Angle), math.sin(streak.Angle)
		local line = streak.Line
		line.Position = UDim2.fromScale(0.5 + x * reach, 0.5 + y * reach)
		line.Rotation = math.deg(math.atan2(y * size.Y, x * size.X)) + 90
		line.Size = UDim2.fromOffset(DRIVE.StreakWidth, short + (long - short) * strength * phase)
		line.BackgroundTransparency = 1 - DRIVE.StreakOpacity * strength * math.sin(math.pi * phase)
	end
end

function DriveHud.setShown(self: DriveHud, shown: boolean)
	self.Instance.Visible = shown
	if not shown then
		self._streakLayer.Visible = false
		self._boosting = false
		self._nitroScale.Scale = 1
		for _, pad in self._pads do
			table.clear(pad.Touches)
			pad.Scale.Scale = 1
			pad.Face.BackgroundColor3 = Theme.color(pad.Fill)
		end
	end
end

function DriveHud.setExitHint(self: DriveHud, hint: string?)
	self._exitHint.Visible = hint ~= nil
	self._exitGlyph.Visible = hint == nil
	self._exitHintLabel.Text = hint or ""
end

-- Exit, trunk and nitro gather round the dial on every device, so the eye reads the car's state in one place.
function DriveHud.layout(self: DriveHud, touch: boolean, size: Vector2, sheet: boolean)
	self._touch = touch
	self._padRoot.Visible = touch
	local gap: number = DRIVE.PadGap
	local pad: number = if sheet then DRIVE.PadSizeSheet else DRIVE.PadSize
	local floor = size.Y - DRIVE.BottomGap
	self._exit.Position = UDim2.fromOffset(size.X / 2 - DRIVE.DialSize / 2 - DRIVE.SideGap, floor)
	-- On a phone the gap between the dial and the pads is narrower than the bar, so the bar takes what is left.
	local sideX = size.X / 2 + DRIVE.DialSize / 2 + DRIVE.SideGap
	local room = if touch then size.X - 2 * pad - gap - DRIVE.SideClear - sideX else math.huge
	local fixed = 2 * Theme.Space.L + Theme.Component.GlyphSize.Medium + Theme.Space.S
	local bar = math.clamp(room / DRIVE.NitroActiveScale - fixed, DRIVE.NitroMinWidth, DRIVE.NitroWidth)
	self._nitroBar.Size = UDim2.fromOffset(bar, DRIVE.NitroHeight)
	if touch then
		local pads = self._pads
		local function place(name: string, x: number, y: number)
			local holder = pads[name].Face.Parent :: Frame
			holder.Position = UDim2.fromOffset(x, y)
			holder.Size = UDim2.fromOffset(pad, pad)
		end
		local low, high = floor - pad, floor - 2 * pad - gap
		local right, left = size.X - pad, size.X - 2 * pad - gap
		place("Left", 0, low)
		place("Right", pad + gap, low)
		place("Gas", right, low)
		place("Brake", left, low)
		place("Nitro", right, high)
		place("Handbrake", left, high)
	end
end

function DriveHud.dialHeight(self: DriveHud): number
	return DRIVE.DialSize + DRIVE.BottomGap
end

function DriveHud.pads(self: DriveHud): Pads
	local pads = self._pads
	local function down(name: string): boolean
		return next(pads[name].Touches) ~= nil
	end
	local throttle = (if down("Gas") then 1 else 0) - (if down("Brake") then 1 else 0)
	local steer = (if down("Right") then 1 else 0) - (if down("Left") then 1 else 0)
	return { Throttle = throttle, Steer = steer, Handbrake = down("Handbrake"), Nitro = down("Nitro") }
end

function DriveHud.Destroy(self: DriveHud)
	for _, connection in self._connections do
		connection:Disconnect()
	end
	Motion.stop(self._exitScale)
	self.Instance:Destroy()
end

return DriveHud
