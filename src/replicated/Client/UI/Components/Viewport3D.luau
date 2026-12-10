--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local PetLook = require(ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared"):WaitForChild("PetLook"))
local UI = script.Parent.Parent
local Glyph = require(UI.Glyph)
local Make = require(UI.Make)
local Motion = require(UI.Motion)
local Theme = require(UI.Theme)

local Viewport3D = {}
Viewport3D.__index = Viewport3D

export type Props = {
	Model: Model?,
	Size: UDim2?,
	Turning: boolean?,
	Sway: boolean?,
	Angle: number?,
	Fill: number?,
	Fallback: string?,
	FallbackOn: string?,
	Parent: Instance?,
	LayoutOrder: number?,
}

export type Viewport3D = typeof(setmetatable({} :: {
	Instance: ViewportFrame,
	_camera: Camera,
	_world: WorldModel,
	_model: Model?,
	_center: Vector3,
	_extents: Vector3,
	_points: { Vector3 },
	_offset: Vector2,
	_distance: number,
	_angle: number,
	_turning: boolean,
	_sway: boolean,
	_base: number,
	_clock: number,
	_fill: number,
}, Viewport3D))

local COMPONENT = Theme.Component
local LIGHT = "Paper"
local AMBIENT = "Mist"
local FALLBACK_ON = "Sand"
local LIGHT_DIRECTION = Vector3.new(table.unpack(COMPONENT.ViewportLight))
local START_ANGLE: number = COMPONENT.ViewportStartAngle
local TILT = math.rad(COMPONENT.ViewportTiltDegrees)
local TURN_RATE: number = Theme.Motion.TurnDegreesPerSecond
local SWAY: { Degrees: number, Hz: number } = COMPONENT.ViewportSway
local TAN_HALF = math.tan(math.rad(COMPONENT.ViewportFieldOfView / 2))
local FILL: number = COMPONENT.ViewportFill
local DEPTH_MARGIN: number = COMPONENT.ViewportDepthMargin

local live: { [Viewport3D]: boolean } = {}
local liveCount = 0
local driver: RBXScriptConnection? = nil

local function aim(self: Viewport3D)
	local turn = CFrame.Angles(0, math.rad(self._angle), 0) * CFrame.Angles(TILT, 0, 0)
	local offset = self._offset
	self._camera.CFrame = CFrame.new(self._center) * turn * CFrame.new(offset.X, offset.Y, self._distance)
end

local function stillDistance(points: { Vector3 }, offset: Vector2, aspect: number, fill: number): number
	local distance = 0
	for _, point in points do
		local need = math.max(math.abs(point.Y - offset.Y) / (TAN_HALF * fill), math.abs(point.X - offset.X) / (TAN_HALF * aspect * fill))
		distance = math.max(distance, need + point.Z)
	end
	return distance
end

-- A turning model is fitted on height and its turning footprint, so a long low pet fills a wide well instead of sitting inside its bounding sphere.
-- A still model is fitted on the corners of each visible part as the camera sees them, then shifted so its silhouette sits in the middle of the well.
local function fit(self: Viewport3D)
	local size = self.Instance.AbsoluteSize
	local aspect = if size.Y > 0 then size.X / size.Y else 1
	local extents = self._extents
	if not self._turning and #self._points > 0 then
		local view = CFrame.Angles(0, math.rad(self._angle), 0) * CFrame.Angles(TILT, 0, 0)
		local points: { Vector3 } = {}
		for index, point in self._points do
			points[index] = view:VectorToObjectSpace(point - self._center)
		end
		local distance = stillDistance(points, Vector2.zero, aspect, self._fill)
		local low, high = Vector2.one * math.huge, -Vector2.one * math.huge
		for _, point in points do
			local depth = distance - point.Z
			local seen = Vector2.new(point.X, point.Y) / depth
			low = low:Min(seen)
			high = high:Max(seen)
		end
		local offset = (low + high) / 2 * distance
		self._offset = offset
		self._distance = stillDistance(points, offset, aspect, self._fill)
		aim(self)
		return
	end
	self._offset = Vector2.zero
	local halfFoot = Vector2.new(extents.X, extents.Z).Magnitude / 2
	local halfHeight = extents.Y / 2 * math.cos(TILT) + halfFoot * math.abs(math.sin(TILT))
	local vertical = halfHeight / (TAN_HALF * self._fill)
	local horizontal = halfFoot / (TAN_HALF * aspect * self._fill)
	self._distance = math.max(vertical, horizontal) + halfFoot * DEPTH_MARGIN
	aim(self)
end

local function step(dt: number)
	if Motion.isReduced() then
		return
	end
	for viewport in live do
		if viewport.Instance.Parent == nil then
			live[viewport] = nil
			liveCount -= 1
			continue
		end
		if viewport._sway then
			-- A product sways about its front three quarter view: a full turn left a still showing the pet's back (UI, loop pass 3, Shop).
			viewport._clock += dt
			viewport._angle = viewport._base + SWAY.Degrees * math.sin(viewport._clock * 2 * math.pi * SWAY.Hz)
		else
			viewport._angle = (viewport._angle + TURN_RATE * dt) % 360
		end
		aim(viewport)
	end
	if liveCount <= 0 and driver then
		liveCount = 0
		driver:Disconnect()
		driver = nil
	end
end

local function setLive(self: Viewport3D, on: boolean)
	if on and not live[self] then
		live[self] = true
		liveCount += 1
		if not driver then
			driver = RunService.RenderStepped:Connect(step)
		end
	elseif not on and live[self] then
		live[self] = nil
		liveCount -= 1
		if liveCount <= 0 and driver then
			liveCount = 0
			driver:Disconnect()
			driver = nil
		end
	end
end

function Viewport3D.new(props: Props): Viewport3D
	local frame: ViewportFrame = Make.new("ViewportFrame", {
		Name = "Viewport3D",
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Size = props.Size or UDim2.fromScale(1, 1),
		Ambient = Theme.color(AMBIENT),
		LightColor = Theme.color(LIGHT),
		LightDirection = LIGHT_DIRECTION,
		LayoutOrder = props.LayoutOrder or 0,
	})
	local camera: Camera = Make.new("Camera", { FieldOfView = COMPONENT.ViewportFieldOfView }, frame)
	frame.CurrentCamera = camera
	local world: WorldModel = Make.new("WorldModel", nil, frame)
	local self: Viewport3D = setmetatable({
		Instance = frame,
		_camera = camera,
		_world = world,
		_model = nil :: Model?,
		_center = Vector3.zero,
		_extents = Vector3.one,
		_points = {},
		_offset = Vector2.zero,
		_distance = 1,
		_angle = props.Angle or START_ANGLE,
		_turning = props.Turning ~= false or props.Sway == true,
		_sway = props.Sway == true,
		_base = props.Angle or START_ANGLE,
		_clock = 0,
		_fill = props.Fill or FILL,
	}, Viewport3D)
	frame:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		if self._model then
			fit(self)
		end
	end)
	if props.Model then
		self:setModel(props.Model)
	elseif props.Fallback then
		local glyph = Glyph.new(props.Fallback, COMPONENT.GlyphSize.Large, Theme.text("TextMuted", props.FallbackOn or FALLBACK_ON))
		glyph.AnchorPoint = Vector2.new(0.5, 0.5)
		glyph.Position = UDim2.fromScale(0.5, 0.5)
		glyph.Name = "Fallback"
		glyph.Parent = frame
	end
	frame.Parent = props.Parent
	return self
end

-- Takes ownership of the model: pass a clone.
function Viewport3D.setModel(self: Viewport3D, model: Model?)
	if self._model then
		self._model:Destroy()
		self._model = nil
	end
	if not model then
		setLive(self, false)
		return
	end
	PetLook.forViewport(model)
	model.Parent = self._world
	self._model = model
	local pivot, extents = model:GetBoundingBox()
	local low, high = Vector3.one * math.huge, -Vector3.one * math.huge
	local points: { Vector3 } = {}
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") and part.Transparency < 1 then
			local half = part.Size / 2
			for _, corner in { Vector3.new(-1, -1, -1), Vector3.new(-1, -1, 1), Vector3.new(-1, 1, -1), Vector3.new(-1, 1, 1), Vector3.new(1, -1, -1), Vector3.new(1, -1, 1), Vector3.new(1, 1, -1), Vector3.new(1, 1, 1) } do
				local world = part.CFrame * (half * corner)
				table.insert(points, world)
				local point = pivot:PointToObjectSpace(world)
				low = low:Min(point)
				high = high:Max(point)
			end
		end
	end
	if high.X >= low.X then
		pivot = pivot * CFrame.new((low + high) / 2)
		extents = high - low
	end
	self._center = pivot.Position
	self._extents = extents
	self._points = points
	fit(self)
	setLive(self, self._turning)
end

function Viewport3D.setTurning(self: Viewport3D, turning: boolean)
	self._turning = turning
	setLive(self, turning and self._model ~= nil)
	if self._model then
		fit(self)
	end
end

function Viewport3D.Destroy(self: Viewport3D)
	setLive(self, false)
	self.Instance:Destroy()
end

function Viewport3D.liveCount(): number
	return liveCount
end

return Viewport3D
