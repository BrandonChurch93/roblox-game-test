--!strict
local RunService = game:GetService("RunService")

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
	Angle: number?,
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
	_box: CFrame,
	_distance: number,
	_angle: number,
	_turning: boolean,
}, Viewport3D))

local COMPONENT = Theme.Component
local LIGHT = "Paper"
local AMBIENT = "Mist"
local FALLBACK_ON = "Sand"
local LIGHT_DIRECTION = Vector3.new(table.unpack(COMPONENT.ViewportLight))
local START_ANGLE: number = COMPONENT.ViewportStartAngle
local TILT = math.rad(COMPONENT.ViewportTiltDegrees)
local TURN_RATE: number = Theme.Motion.TurnDegreesPerSecond
local TAN_HALF = math.tan(math.rad(COMPONENT.ViewportFieldOfView / 2))
local FILL: number = COMPONENT.ViewportFill
local DEPTH_MARGIN: number = COMPONENT.ViewportDepthMargin

local live: { [Viewport3D]: boolean } = {}
local liveCount = 0
local driver: RBXScriptConnection? = nil

local function aim(self: Viewport3D)
	local turn = CFrame.Angles(0, math.rad(self._angle), 0) * CFrame.Angles(TILT, 0, 0)
	self._camera.CFrame = CFrame.new(self._center) * turn * CFrame.new(0, 0, self._distance)
end

-- A turning model is fitted on height and its turning footprint, so a long low pet fills a wide well instead of sitting inside its bounding sphere.
-- A still model is fitted on the eight corners of its box as the camera sees them, which is exact under perspective.
local function fit(self: Viewport3D)
	local size = self.Instance.AbsoluteSize
	local aspect = if size.Y > 0 then size.X / size.Y else 1
	local extents = self._extents
	if not self._turning then
		local view = CFrame.Angles(0, math.rad(self._angle), 0) * CFrame.Angles(TILT, 0, 0)
		local distance = 0
		for _, x in { -0.5, 0.5 } do
			for _, y in { -0.5, 0.5 } do
				for _, z in { -0.5, 0.5 } do
					local corner = self._box * Vector3.new(x * extents.X, y * extents.Y, z * extents.Z)
					local local3 = view:VectorToObjectSpace(corner - self._center)
					local need = math.max(math.abs(local3.Y) / (TAN_HALF * FILL), math.abs(local3.X) / (TAN_HALF * aspect * FILL))
					distance = math.max(distance, need + local3.Z)
				end
			end
		end
		self._distance = distance
		aim(self)
		return
	end
	local halfFoot = Vector2.new(extents.X, extents.Z).Magnitude / 2
	local halfHeight = extents.Y / 2 * math.cos(TILT) + halfFoot * math.abs(math.sin(TILT))
	local vertical = halfHeight / (TAN_HALF * FILL)
	local horizontal = halfFoot / (TAN_HALF * aspect * FILL)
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
		viewport._angle = (viewport._angle + TURN_RATE * dt) % 360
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
		_box = CFrame.identity,
		_distance = 1,
		_angle = props.Angle or START_ANGLE,
		_turning = props.Turning ~= false,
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
	model.Parent = self._world
	self._model = model
	local pivot, extents = model:GetBoundingBox()
	local low, high = Vector3.one * math.huge, -Vector3.one * math.huge
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") and part.Transparency < 1 then
			local half = part.Size / 2
			for _, corner in { Vector3.new(-1, -1, -1), Vector3.new(-1, -1, 1), Vector3.new(-1, 1, -1), Vector3.new(-1, 1, 1), Vector3.new(1, -1, -1), Vector3.new(1, -1, 1), Vector3.new(1, 1, -1), Vector3.new(1, 1, 1) } do
				local point = pivot:PointToObjectSpace(part.CFrame * (half * corner))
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
	self._box = pivot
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
