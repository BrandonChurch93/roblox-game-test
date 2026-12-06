--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local Text = require(Shared.Config.Text) :: any
local Vehicles = require(Shared.Config.Vehicles) :: any
local UI = script.Parent.Parent
local Glyph = require(UI.Glyph)
local Make = require(UI.Make)
local Theme = require(UI.Theme)
local IconButton = require(UI.Components.IconButton)

local DriveHud = {}
DriveHud.__index = DriveHud

export type Props = { Parent: Instance?, OnExit: () -> (), OnHorn: () -> () }
export type Pads = { Throttle: number, Steer: number, Handbrake: boolean, Nitro: boolean }
export type Car = { TopSpeed: number, Class: string, NitroSeconds: number }

type Pad = { Name: string, Face: Frame, Scale: UIScale, Fill: string, Touches: { [InputObject]: boolean } }

local DRIVE = Theme.Hud.Drive
local SEGMENT_LIT = "Teal"
local SEGMENT_BOOST = "Sun"
local SEGMENT_OFF = "Sand"
local NITRO_FILL = "Sun"
local NITRO_ACTIVE = "Coral"
local CLASS_FILL = "Ink"
local HINT_FILL = "Ink"
local PRESSED_PLAIN = "Sand"
local PAD_ITEMS = {
	{ Name = "Left", Glyph = "arrow_left", Fill = "Paper", Label = nil },
	{ Name = "Right", Glyph = "arrow_right", Fill = "Paper", Label = nil },
	{ Name = "Gas", Glyph = "arrow_up", Fill = "Teal", Label = "Gas" },
	{ Name = "Brake", Glyph = "arrow_down", Fill = "Paper", Label = "Brake" },
	{ Name = "Nitro", Glyph = "flame", Fill = "Sun", Label = "Nitro" },
	{ Name = "Handbrake", Glyph = "pause", Fill = "Paper", Label = "Handbrake" },
}

local function isPress(input: InputObject): boolean
	return input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1
end

local function arcPoint(size: number, radius: number, degrees: number): UDim2
	local radians = math.rad(degrees)
	return UDim2.fromOffset(size / 2 + radius * math.sin(radians), size / 2 - radius * math.cos(radians))
end

local function hintChip(parent: Instance): (Frame, TextLabel)
	local size: number = Theme.Hud.KeyHintSize
	local chip = Make.fill(HINT_FILL, {
		Name = "Hint",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 1),
		Size = UDim2.fromOffset(size, size),
		AutomaticSize = Enum.AutomaticSize.X,
		ZIndex = 4,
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

	local dial = Make.fill("Paper", {
		Name = "Dial",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.fromScale(0.5, 1),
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
	local tick = Make.fill("Ink", {
		Name = "Tick",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromOffset(DRIVE.TickWidth, DRIVE.TickLength),
		ZIndex = 3,
	}, dial)
	Make.corner(tick, "Full")

	local speed = Make.label("0", { Size = "Display", Font = "Numbers", Text = "Ink", On = "Paper" }, {
		Name = "Speed",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.43),
		TextXAlignment = Enum.TextXAlignment.Center,
		ZIndex = 3,
	}, dial)
	Make.label(Text.Hud.SpeedUnit, { Size = "Caption", Font = "Display", Text = "TextMuted", On = "Paper" }, {
		Name = "Unit",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.6),
		TextXAlignment = Enum.TextXAlignment.Center,
		ZIndex = 3,
	}, dial)

	local nitro = Make.fill(SEGMENT_OFF, {
		Name = "Nitro",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.73),
		Size = UDim2.fromOffset(DRIVE.NitroWidth, DRIVE.NitroHeight),
		ZIndex = 3,
	}, dial)
	Make.corner(nitro, "Full")
	local nitroFill = Make.fill(NITRO_FILL, { Name = "Fill", Size = UDim2.fromScale(1, 1), ZIndex = 4 }, nitro)
	Make.corner(nitroFill, "Full")
	local flame = Glyph.new("flame", Theme.Component.GlyphSize.Small, Theme.color("Ink"))
	flame.AnchorPoint = Vector2.new(1, 0.5)
	flame.Position = UDim2.new(0, -Theme.Space.XS, 0.5, 0)
	flame.ZIndex = 4
	flame.Parent = nitro

	local chipSize: number = DRIVE.ClassChip
	local classChip = Make.fill(CLASS_FILL, {
		Name = "Class",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 1, -chipSize / 2 - Theme.Space.S),
		Size = UDim2.fromOffset(chipSize, chipSize),
		ZIndex = 3,
	}, dial)
	Make.corner(classChip, "Full")
	local classLabel = Make.label("", { Size = "Label", Font = "Display", Text = Theme.textOnRole(CLASS_FILL), On = CLASS_FILL }, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		TextXAlignment = Enum.TextXAlignment.Center,
		ZIndex = 4,
	}, classChip)

	local horn = Make.hit({ Name = "Horn", Size = UDim2.fromScale(1, 1), ZIndex = 5, Selectable = false }, dial)
	table.insert(connections, horn.Activated:Connect(function()
		props.OnHorn()
	end))

	local exitHolder = Make.frame({
		Name = "Exit",
		AnchorPoint = Vector2.new(0, 1),
		Size = UDim2.fromOffset(DRIVE.ExitSize, DRIVE.ExitSize),
	}, root)
	local exitButton = IconButton.new({ Glyph = "exit", Size = DRIVE.ExitSize, Name = "Button", Parent = exitHolder, OnActivated = props.OnExit })
	local exitHint, exitHintLabel = hintChip(exitHolder)

	local padRoot = Make.frame({ Name = "Pads", Size = UDim2.fromScale(1, 1), Visible = false }, root)
	local pads: { [string]: Pad } = {}
	for _, item in PAD_ITEMS do
		local small = item.Name == "Nitro" or item.Name == "Handbrake"
		local width: number = if small then DRIVE.SmallPadSize else DRIVE.PadSize
		local height: number = if item.Name == "Gas" then DRIVE.GasHeight else width
		local holder = Make.frame({ Name = item.Name, Size = UDim2.fromOffset(width, height) }, padRoot)
		local face = Make.fill(item.Fill, {
			Name = "Face",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(1, 1),
		}, holder)
		Make.corner(face, if small then "Full" else "Large")
		Make.stroke(face, "Regular", "Ink")
		Make.shadow(face)
		local scale = Make.scale(face)
		local column = Make.frame({ Size = UDim2.fromScale(1, 1) }, face)
		Make.list(column, "V", Theme.Space.XS, {
			HorizontalAlignment = Enum.HorizontalAlignment.Center,
			VerticalAlignment = Enum.VerticalAlignment.Center,
		})
		local glyphSize: number = if small then Theme.Component.GlyphSize.Medium else Theme.Component.GlyphSize.Huge
		local glyph = Glyph.new(item.Glyph, glyphSize, Theme.textOn(item.Fill))
		glyph.LayoutOrder = 1
		glyph.Parent = column
		if item.Label and not small then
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
		_tick = tick,
		_speed = speed,
		_nitro = nitro,
		_nitroFill = nitroFill,
		_classLabel = classLabel,
		_exit = exitHolder,
		_exitButton = exitButton,
		_exitHint = exitHint,
		_exitHintLabel = exitHintLabel,
		_padRoot = padRoot,
		_pads = pads,
		_connections = connections,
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
	local size: number = DRIVE.DialSize
	local sweep: number = DRIVE.SweepDegrees
	local degrees = -sweep / 2 + sweep * share
	local radius = size / 2 - DRIVE.SegmentInset - DRIVE.SegmentLength / 2
	self._tick.Position = arcPoint(size, radius, degrees)
	self._tick.Rotation = degrees
	self._classLabel.Text = car.Class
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

function DriveHud.setNitro(self: DriveHud, share: number, active: boolean)
	self._nitroFill.Size = UDim2.fromScale(math.clamp(share, 0, 1), 1)
	self._nitroFill.Visible = share > 0
	self._nitroFill.BackgroundColor3 = Theme.color(if active then NITRO_ACTIVE else NITRO_FILL)
end

function DriveHud.setShown(self: DriveHud, shown: boolean)
	self.Instance.Visible = shown
	if not shown then
		for _, pad in self._pads do
			table.clear(pad.Touches)
			pad.Scale.Scale = 1
			pad.Face.BackgroundColor3 = Theme.color(pad.Fill)
		end
	end
end

function DriveHud.setExitHint(self: DriveHud, hint: string?)
	self._exitHint.Visible = hint ~= nil
	self._exitHintLabel.Text = hint or ""
end

-- Touch keeps the thumbstick's corner for the steer pads, so Exit sits above them.
function DriveHud.layout(self: DriveHud, touch: boolean, size: Vector2)
	self._touch = touch
	self._padRoot.Visible = touch
	local gap: number = DRIVE.PadGap
	local pad: number = DRIVE.PadSize
	local small: number = DRIVE.SmallPadSize
	local gas: number = DRIVE.GasHeight
	local hint: number = Theme.Hud.KeyHintSize
	if touch then
		self._exit.Position = UDim2.fromOffset(0, size.Y - pad - gap)
		local pads = self._pads
		local function place(name: string, x: number, y: number)
			local holder = pads[name].Face.Parent :: Frame
			holder.Position = UDim2.fromOffset(x, y)
		end
		place("Left", 0, size.Y - pad)
		place("Right", pad + gap, size.Y - pad)
		place("Gas", size.X - pad, size.Y - gas)
		place("Brake", size.X - 2 * pad - gap, size.Y - pad)
		place("Nitro", size.X - pad + (pad - small) / 2, size.Y - gas - gap - small)
		place("Handbrake", size.X - 2 * pad - gap + (pad - small) / 2, size.Y - pad - gap - small)
	else
		self._exit.Position = UDim2.fromOffset(0, size.Y - hint / 2)
	end
end

function DriveHud.dialHeight(self: DriveHud): number
	return DRIVE.DialSize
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
	self._exitButton:Destroy()
	self.Instance:Destroy()
end

return DriveHud
