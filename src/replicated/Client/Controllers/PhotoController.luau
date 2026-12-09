--!strict
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local Copy = require(Shared.Copy)
local Text = require(Shared.Config.Text) :: any
local World = require(Shared.Config.World) :: any
local UI = script.Parent.Parent:WaitForChild("UI")
local Layers = require(UI.Layers)
local Make = require(UI.Make)
local Theme = require(UI.Theme)
local Button = require(UI.Components.Button)
local Slider = require(UI.Components.Slider)
local ClientTestBus = require(script.Parent.ClientTestBus)
local InputController = require(script.Parent.InputController)
local NotificationController = require(script.Parent.NotificationController)
local UIController = require(script.Parent.UIController)
local VehicleController = require(script.Parent.VehicleController)

local PhotoController = {}

local T = Text.PhotoMode
local CAMERA = World.Runtime.PhotoCamera
local BIND = "HatchBayPhoto"
local FILL = "Paper"
local PITCH_LIMIT = math.rad(CAMERA.PitchLimitDegrees)

type Saved = {
	Humanoid: Humanoid,
	WalkSpeed: number,
	JumpHeight: number,
	JumpPower: number,
	AutoRotate: boolean,
	CameraType: Enum.CameraType,
}

local player = Players.LocalPlayer
local active = false
local saved: Saved? = nil
local position = Vector3.zero
local yaw = 0
local pitch = 0
local pad = Vector2.zero
local mouseLooking = false
local lookTouch: InputObject? = nil
local lastPointer = Vector3.zero
local blur: number = CAMERA.BlurDefault
local depth: DepthOfFieldEffect? = nil
local bar: Frame? = nil
local blurSlider: Slider.Slider? = nil
local parts: { { Destroy: (any) -> () } } = {}
local connections: { RBXScriptConnection } = {}

-- PlayerScripts holds no PlayerModule in this engine (measured), so the stick and keys are read back from the humanoid: its MoveDirection is still filled while WalkSpeed is 0, relative to this camera's yaw.
local function moveInput(): Vector3
	local body = saved and saved.Humanoid
	if not body then
		return Vector3.zero
	end
	return CFrame.fromOrientation(0, yaw, 0):VectorToObjectSpace(body.MoveDirection)
end

local function rootPart(): BasePart?
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return if root and root:IsA("BasePart") then root else nil
end

local function hint(): string
	local device = InputController.device()
	if device == "Touch" then
		return T.HintTouch
	elseif device == "Gamepad" then
		return T.HintGamepad
	end
	return T.HintKeyboard
end

local function look(dx: number, dy: number)
	yaw -= dx
	pitch = math.clamp(pitch - dy, -PITCH_LIMIT, PITCH_LIMIT)
end

local function place(want: Vector3, root: BasePart)
	local center = root.Position
	local offset = want - center
	local radius: number = CAMERA.RadiusStuds
	if offset.Magnitude > radius then
		want = center + offset.Unit * radius
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { player.Character :: Instance }
	params.RespectCanCollide = true
	local travel = want - position
	if travel.Magnitude > 1e-3 then
		-- Invisible walls (a plot's ceiling, a habitat barrier) stop people, not the photo camera.
		for _ = 1, CAMERA.SeeThroughHits do
			local hit = workspace:Raycast(position, travel, params)
			if not hit then
				break
			end
			if hit.Instance.Transparency < 1 then
				want = hit.Position + hit.Normal * CAMERA.WallGapStuds
				break
			end
			params:AddToFilter(hit.Instance)
		end
	end
	position = want
end

local function step(dt: number)
	local root = rootPart()
	local camera = workspace.CurrentCamera
	if not root or not camera then
		PhotoController.exit()
		return
	end
	if pad.Magnitude > CAMERA.PadDeadzone then
		local rate = CAMERA.PadRadiansPerSecond * dt
		look(pad.X * rate, -pad.Y * rate)
	end
	if mouseLooking then
		UserInputService.MouseBehavior = Enum.MouseBehavior.LockCurrentPosition
	end
	local turn = CFrame.fromOrientation(pitch, yaw, 0)
	place(position + turn:VectorToWorldSpace(moveInput()) * CAMERA.FlyStudsPerSecond * dt, root)
	camera.CFrame = CFrame.new(position) * turn
	-- Read every frame: the slider only reports on release, and the blur should follow the drag.
	if blurSlider then
		blur = blurSlider:value()
	end
	if depth then
		depth.FocusDistance = (root.Position - position).Magnitude
		depth.FarIntensity = blur
		depth.NearIntensity = blur * CAMERA.NearShare
	end
end

local function buildBar()
	local margin = Theme.Layout.HudMargin
	local wrapper = Make.frame({
		Name = "PhotoBar",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -margin),
		Size = UDim2.new(1, -2 * margin, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
	})
	Make.new("UISizeConstraint", { MaxSize = Vector2.new(Theme.Component.PhotoBarWidth, math.huge) }, wrapper)
	local face = Make.fill(FILL, { Name = "Face", Size = UDim2.fromScale(1, 0), AutomaticSize = Enum.AutomaticSize.Y }, wrapper)
	Make.corner(face, "Large")
	Make.stroke(face, "Regular", "Ink")
	Make.shadow(face)
	-- The button's raised edge sits below its box: an even pad left it touching the bar's bottom.
	Make.padding(face, Theme.Space.L, Theme.Space.M, Theme.Space.L, Theme.Space.L)
	Make.list(face, "V", Theme.Space.S)
	Make.label(hint(), { Size = "Body", Font = "Body", Text = "TextMuted", On = FILL }, {
		Name = "Hint",
		LayoutOrder = 1,
		Size = UDim2.fromScale(1, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		TextWrapped = true,
	}, face)
	local row = Make.frame({ Name = "Row", Size = UDim2.fromScale(1, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 2 }, face)
	Make.list(row, "H", Theme.Space.L, { VerticalAlignment = Enum.VerticalAlignment.Center })
	local slider = Slider.new({
		Name = "Blur",
		Text = T.Blur,
		Value = blur,
		Min = 0,
		Max = 1,
		Step = CAMERA.BlurStep,
		Inline = true,
		Parent = row,
		LayoutOrder = 1,
		Show = function(value: number)
			return Copy.named(T.Amount, { value = tostring(math.round(value * 100)) })
		end,
	})
	slider.Instance.Size = UDim2.new(0, 0, 0, Theme.Layout.TouchTargetMin)
	Make.flex(slider.Instance)
	blurSlider = slider
	table.insert(parts, slider :: any)
	table.insert(parts, Button.new({
		Name = "Done",
		Text = T.Exit,
		Variant = "primary",
		Glyph = "check",
		Size = "Small",
		Parent = row,
		LayoutOrder = 2,
		OnActivated = function()
			PhotoController.exit()
		end,
	}) :: any)
	wrapper.Parent = Layers.root("Overlays")
	bar = wrapper
end

local function onInputBegan(input: InputObject, processed: boolean)
	if input.KeyCode == Enum.KeyCode.ButtonB then
		PhotoController.exit()
		return
	end
	if processed then
		return
	end
	if input.UserInputType == Enum.UserInputType.MouseButton2 then
		mouseLooking = true
		lastPointer = input.Position
	elseif input.UserInputType == Enum.UserInputType.Touch and not lookTouch then
		local camera = workspace.CurrentCamera
		if camera and input.Position.X > camera.ViewportSize.X / 2 then
			lookTouch = input
			lastPointer = input.Position
		end
	end
end

-- A locked mouse reports Delta and keeps its Position; injected input (the Studio test tools) moves Position with a zero Delta. Either one turns the camera.
local function pointerDelta(input: InputObject): Vector3
	local delta = input.Delta
	if delta.Magnitude < 1e-3 then
		delta = input.Position - lastPointer
	end
	lastPointer = input.Position
	return delta
end

local function onInputChanged(input: InputObject)
	if input.KeyCode == Enum.KeyCode.Thumbstick2 then
		pad = Vector2.new(input.Position.X, input.Position.Y)
	elseif input.UserInputType == Enum.UserInputType.MouseMovement and mouseLooking then
		local rate: number = CAMERA.MouseRadiansPerPixel
		local delta = pointerDelta(input)
		look(delta.X * rate, delta.Y * rate)
	elseif input == lookTouch then
		local rate: number = CAMERA.TouchRadiansPerPixel
		local delta = pointerDelta(input)
		look(delta.X * rate, delta.Y * rate)
	end
end

local function onInputEnded(input: InputObject)
	if input.UserInputType == Enum.UserInputType.MouseButton2 then
		mouseLooking = false
		UserInputService.MouseBehavior = Enum.MouseBehavior.Default
	elseif input == lookTouch then
		lookTouch = nil
	end
end

function PhotoController.isActive(): boolean
	return active
end

function PhotoController.enter(): boolean
	if active then
		return true
	end
	if VehicleController.isDriving() then
		NotificationController.toast(T.Driving, "info", "camera")
		return false
	end
	local root = rootPart()
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local camera = workspace.CurrentCamera
	if not root or not humanoid or not camera then
		return false
	end
	active = true
	saved = {
		Humanoid = humanoid,
		WalkSpeed = humanoid.WalkSpeed,
		JumpHeight = humanoid.JumpHeight,
		JumpPower = humanoid.JumpPower,
		AutoRotate = humanoid.AutoRotate,
		CameraType = camera.CameraType,
	}
	humanoid.WalkSpeed = 0
	humanoid.JumpHeight = 0
	humanoid.JumpPower = 0
	humanoid.AutoRotate = false
	local frame = camera.CFrame
	local forward = frame.LookVector
	yaw = math.atan2(-forward.X, -forward.Z)
	pitch = math.clamp(math.asin(math.clamp(forward.Y, -1, 1)), -PITCH_LIMIT, PITCH_LIMIT)
	position = frame.Position
	pad = Vector2.zero
	mouseLooking = false
	lookTouch = nil
	camera.CameraType = Enum.CameraType.Scriptable
	InputController.setMode("Photo")
	Layers.setHudVisible(false)
	local effect = Instance.new("DepthOfFieldEffect")
	effect.Name = "PhotoDepth"
	effect.InFocusRadius = CAMERA.InFocusStuds
	effect.Parent = Lighting
	depth = effect
	buildBar()
	table.insert(connections, UserInputService.InputBegan:Connect(onInputBegan))
	table.insert(connections, UserInputService.InputChanged:Connect(onInputChanged))
	table.insert(connections, UserInputService.InputEnded:Connect(onInputEnded))
	table.insert(connections, UIController.Changed:Connect(function(name: string?)
		if name then
			PhotoController.exit()
		end
	end))
	RunService:BindToRenderStep(BIND, Enum.RenderPriority.Camera.Value + 1, step)
	return true
end

function PhotoController.exit()
	if not active then
		return
	end
	active = false
	RunService:UnbindFromRenderStep(BIND)
	for _, connection in connections do
		connection:Disconnect()
	end
	table.clear(connections)
	for _, part in parts do
		part:Destroy()
	end
	table.clear(parts)
	blurSlider = nil
	if bar then
		bar:Destroy()
		bar = nil
	end
	if depth then
		depth:Destroy()
		depth = nil
	end
	mouseLooking = false
	lookTouch = nil
	UserInputService.MouseBehavior = Enum.MouseBehavior.Default
	local was = saved
	saved = nil
	if was and was.Humanoid.Parent then
		was.Humanoid.WalkSpeed = was.WalkSpeed
		was.Humanoid.JumpHeight = was.JumpHeight
		was.Humanoid.JumpPower = was.JumpPower
		was.Humanoid.AutoRotate = was.AutoRotate
	end
	local camera = workspace.CurrentCamera
	if camera then
		camera.CameraType = if was then was.CameraType else Enum.CameraType.Custom
	end
	Layers.setHudVisible(true)
	InputController.setMode("OnFoot")
end

function PhotoController.init()
	ClientTestBus.register("photoState", function()
		local root = rootPart()
		local camera = workspace.CurrentCamera
		return {
			Active = active,
			Distance = if root then (root.Position - position).Magnitude else nil,
			Blur = blur,
			Depth = depth ~= nil and depth.Parent ~= nil,
			CameraType = if camera then camera.CameraType.Name else nil,
			Mode = InputController.mode(),
			Hud = Layers.gui("Hud").Enabled,
			Bar = bar ~= nil and bar.Parent ~= nil,
			Move = tostring(moveInput()),
		}
	end)
	ClientTestBus.register("photoNudge", function(arguments: ClientTestBus.Arguments)
		local root = rootPart()
		if not active or not root then
			error("photoNudge: photo mode is off")
		end
		place(position + Vector3.new(arguments.X or 0, arguments.Y or 0, arguments.Z or 0), root)
		if arguments.Yaw then
			yaw = math.rad(arguments.Yaw)
		end
		if arguments.Pitch then
			pitch = math.rad(arguments.Pitch)
		end
		if arguments.Blur and blurSlider then
			blurSlider:set(arguments.Blur)
		end
		return (root.Position - position).Magnitude
	end)
	ClientTestBus.register("photoExit", function()
		PhotoController.exit()
		return active
	end)
end

function PhotoController.start()
	player.CharacterRemoving:Connect(function()
		PhotoController.exit()
	end)
end

return PhotoController
