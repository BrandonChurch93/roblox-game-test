--!strict
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local UI = script.Parent.Parent:WaitForChild("UI")
local Glyph = require(UI.Glyph)
local Make = require(UI.Make)
local Motion = require(UI.Motion)
local Sfx = require(UI.Sfx)
local Theme = require(UI.Theme)
local Vfx = require(UI.Vfx)
local ClientTestBus = require(script.Parent.ClientTestBus)
local HudController = require(script.Parent.HudController)
local JobController = require(script.Parent.JobController)
local MinimapController = require(script.Parent.MinimapController)
local StateController = require(script.Parent.StateController)
local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local Copy = require(Shared.Copy)
local Format = require(Shared.Format)
local Formulas = require(Shared.Formulas)
local Net = require(Shared.Net)
local Config = Shared:WaitForChild("Config")
local Callouts = require(Config.Callouts) :: any
local JobRules = require(Config.JobRules) :: any
local Pets = require(Config.Pets) :: any
local RoleLooks = require(Config.RoleLooks) :: any
local Text = require(Config.Text) :: any
local ThemeConfig = require(Config.Theme) :: any
local VfxConfig = require(Config.Vfx) :: any
local World = require(Config.World) :: any

local CalloutFx = {}

type FlameView = { Fx: Vfx.Flame?, Base: number, Shown: number, Out: boolean, Root: BasePart? }
type Gear = { Nozzle: BasePart, Tip: Attachment, Tank: Attachment?, Clipped: BasePart?, Spray: Sound?, Shoulder: Instance?, Aim: Vector3? }
type FireView = {
	Key: number,
	Model: Model,
	Flames: { [number]: FlameView },
	Smoke: ParticleEmitter?,
	Light: PointLight,
	Hit: BasePart,
	Beams: { [string]: Beam },
	Gear: { [string]: Gear },
	Splash: ParticleEmitter?,
	Crackle: Sound?,
	Finished: boolean,
}
type SneakView = { Key: number, Model: Model, Body: Model, Star: BillboardGui, Pet: Model?, PetId: string?, Phase: string? }
type LostView = { Key: number, Model: Model?, Look: string, Alert: BillboardGui?, Rest: CFrame, Drop: number, Cry: Sound? }

local LOOK = ThemeConfig.CallFx
local FX = VfxConfig.CallFire
local CARRY = ThemeConfig.JobBeacon
local KINDS = Callouts.Kinds
local FIRE = KINDS.fire
local SNEAK = KINDS.sneak
local LOST = KINDS.lost_pet
local T = Text.Calls
local CALLS_PATH = { "Calls" }
local JOB_PATH = { "Session", "Job" }
local CARRYING_PATH = { "Session", "Carrying" }
local LOST_PET_ID = "lost_pet"
local MARKER = "call:"
local TAU = 2 * math.pi

local connections: { any } = {}
local folder: Folder? = nil
local fireView: FireView? = nil
local sneakView: SneakView? = nil
local lostView: LostView? = nil
local beacons: { [string]: BasePart } = {}
local spraying = false
local busy = false
local sneakSync: CFrame? = nil
local SNEAK_TORSO_LIFT = 3

local function calls(): { [string]: any }
	return StateController.getWorld(CALLS_PATH) or {}
end

local function vector(list: any): Vector3?
	return if type(list) == "table" then Vector3.new(list[1], list[2], list[3]) else nil
end

local function runtimeCalls(): Instance?
	local runtime = workspace:FindFirstChild(World.Runtime.Root)
	return runtime and runtime:FindFirstChild("Calls")
end

local function localKey(): string
	return tostring(Players.LocalPlayer.UserId)
end

-- Free holder: holds the kind's role and is in no job and carries nothing. Only such a player gets the tracker and beacon.
function CalloutFx.isFreeHolder(kind: string): boolean
	return StateController.get("Role") == KINDS[kind].Role
		and type(StateController.get(JOB_PATH)) ~= "table"
		and StateController.get(CARRYING_PATH) == nil
end

local function rootPosition(): Vector3?
	local character = Players.LocalPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return if root and root:IsA("BasePart") then root.Position else nil
end

local function flat(a: Vector3, b: Vector3): number
	return Vector2.new(a.X - b.X, a.Z - b.Z).Magnitude
end

local function neon(name: string, color: Color3, parent: Instance): Part
	return Make.new("Part", {
		Name = name,
		Anchored = true,
		CanCollide = false,
		CanQuery = false,
		CanTouch = false,
		CastShadow = false,
		Material = Enum.Material.Neon,
		Color = color,
		Size = Vector3.one,
	}, parent)
end

local function ellipsoid(part: BasePart)
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = part
end

local function hexColor(name: string): Color3
	return Color3.fromHex(FIRE.Colors[name])
end

local function loop(key: string, parent: Instance): Sound?
	local sound = Sfx.make(key, "Effects", parent)
	if sound then
		sound.Looped = true
		sound:Play()
	end
	return sound
end

--------------------------------------------------------------------------------
-- Beacons and markers
--------------------------------------------------------------------------------

local function setBeacon(kind: string, at: Vector3?)
	local beacon = beacons[kind]
	if not at then
		if beacon then
			beacon:Destroy()
			beacons[kind] = nil
		end
		return
	end
	if not beacon then
		local made = neon("Beacon", Theme.roleFill(KINDS[kind].Role), folder :: Folder)
		made.Shape = Enum.PartType.Cylinder
		made.Transparency = LOOK.BeaconTransparency
		made.Size = Vector3.new(Callouts.BeaconHeightStuds, LOOK.BeaconWidthStuds, LOOK.BeaconWidthStuds)
		beacons[kind] = made
		beacon = made
	end
	local here = rootPosition()
	local near = here ~= nil and flat(here, at) <= LOOK.BeaconHideStuds
	local column = beacon :: BasePart
	column.Transparency = if near then 1 else LOOK.BeaconTransparency
	local lift = LOOK.BeaconLiftStuds[kind] or 0
	column.CFrame = CFrame.new(at + Vector3.new(0, lift + Callouts.BeaconHeightStuds / 2, 0)) * CFrame.Angles(0, 0, math.pi / 2)
end

local function marker(kind: string, at: Vector3?, radius: number?)
	if not at then
		MinimapController.setMarker(MARKER .. kind, nil)
		return
	end
	MinimapController.setMarker(MARKER .. kind, {
		Glyph = KINDS[kind].Glyph,
		Fill = LOOK.MapFill[kind],
		At = Vector2.new(at.X, at.Z),
		RadiusStuds = radius,
		Name = KINDS[kind].Name,
	})
end

--------------------------------------------------------------------------------
-- Fire
--------------------------------------------------------------------------------

local function flameRoots(): { [number]: BasePart }
	local list: { [number]: BasePart } = {}
	local holder = runtimeCalls()
	local model = holder and holder:FindFirstChild("Fire")
	if model then
		for _, child in model:GetChildren() do
			local index = child:GetAttribute("Index")
			if child:IsA("BasePart") and child.Name == "Flame" and type(index) == "number" then
				list[index] = child
			end
		end
	end
	return list
end

local function invisible(name: string, at: CFrame, parent: Instance): Part
	return Make.new("Part", {
		Name = name,
		Anchored = true,
		CanCollide = false,
		CanQuery = false,
		CanTouch = false,
		Transparency = 1,
		Size = Vector3.one,
		CFrame = at,
	}, parent)
end

local function stationModel(): Model?
	for _, model in CollectionService:GetTagged(World.ProxyBuild.LandmarkTag) do
		if model:IsA("Model") and model:GetAttribute("LandmarkId") == FIRE.Station then
			return model
		end
	end
	return nil
end

-- Kept per part so a ring that starts while another swings never takes a swung pose for the rest.
local bellRest: { [BasePart]: CFrame } = setmetatable({}, { __mode = "k" }) :: any
local lightRest: { [BasePart]: Color3 } = setmetatable({}, { __mode = "k" }) :: any
local ringing: RBXScriptConnection? = nil

-- The station's bell rings and its bay lights blink until `untilAt` on the server clock. Skipped when the station is not streamed in.
local function ringBell(untilAt: number)
	local station = stationModel()
	if not station then
		return
	end
	if ringing then
		ringing:Disconnect()
		ringing = nil
	end
	local bell = station:FindFirstChild("Bell", true)
	local lights: { [BasePart]: Color3 } = {}
	for _, part in station:GetDescendants() do
		if part:IsA("BasePart") and part.Name == "BayLight" then
			lightRest[part] = lightRest[part] or part.Color
			lights[part] = lightRest[part]
		end
	end
	local rest: CFrame? = nil
	if bell and bell:IsA("BasePart") then
		bellRest[bell] = bellRest[bell] or bell.CFrame
		rest = bellRest[bell]
		Sfx.play("fire_bell", bell)
	end
	local flash = hexColor(FX.BellFlashColor)
	local started = os.clock()
	local connection: RBXScriptConnection
	connection = RunService.RenderStepped:Connect(function()
		local now = os.clock()
		local done = StateController.serverNow() >= untilAt or not station.Parent
		local on = not done and math.floor((now - started) * FX.BellFlashHz * 2) % 2 == 0
		for part, color in lights do
			part.Color = if on then flash else color
		end
		if rest and bell and bell:IsA("BasePart") then
			local swing = if done or Motion.isReduced() then 0 else math.sin((now - started) * TAU * FX.BellSwingHz) * math.rad(FX.BellSwingDeg)
			local pivot = rest * CFrame.new(0, bell.Size.Y / 2, 0)
			bell.CFrame = pivot * CFrame.Angles(swing, 0, 0) * CFrame.new(0, -bell.Size.Y / 2, 0)
		end
		if done then
			connection:Disconnect()
			if ringing == connection then
				ringing = nil
			end
		end
	end)
	ringing = connection
end

local function buildFire(row: any): FireView
	local model = Instance.new("Model")
	model.Name = "FireView"
	local anchorAt = vector(row.Anchor) :: Vector3
	local anchor = invisible("Anchor", CFrame.new(anchorAt + Vector3.new(0, 1, 0)), model)
	local light = Make.new("PointLight", { Color = hexColor("Flame"), Range = FX.LightRange, Brightness = FX.LightBrightness, Shadows = false }, anchor)
	local hit = invisible("Hit", anchor.CFrame, model)
	model.Parent = folder
	if row.BellUntil and StateController.serverNow() < row.BellUntil then
		ringBell(row.BellUntil)
	end
	return {
		Key = row.StartedAt,
		Model = model,
		Flames = {},
		Smoke = Vfx.callSmoke(anchor),
		Light = light,
		Hit = hit,
		Beams = {},
		Gear = {},
		Splash = Vfx.callSplash(hit),
		Crackle = loop("fire_crackle_loop", anchor),
		Finished = false,
	}
end

local function flameView(view: FireView, index: number): FlameView
	local existing = view.Flames[index]
	if existing then
		return existing
	end
	local heights = FIRE.FlameHeightStuds
	local base = heights[1] + (heights[2] - heights[1]) * Random.new(index):NextNumber()
	local made: FlameView = { Fx = Vfx.callFlame(view.Model), Base = base, Shown = 1, Out = false, Root = nil }
	view.Flames[index] = made
	return made
end

-- While a player sprays, the nozzle leaves the clip on the tank for the right hand, on a hose.
local function gearFor(view: FireView, userKey: string): Gear?
	local existing = view.Gear[userKey]
	if existing and existing.Nozzle.Parent then
		return existing
	end
	local player = Players:GetPlayerByUserId(tonumber(userKey) :: number)
	local character = player and player.Character
	local hand = character and character:FindFirstChild("RightHand")
	if not character or not hand or not hand:IsA("BasePart") then
		return nil
	end
	local nozzle = Vfx.heldNozzle(hand)
	if not nozzle then
		return nil
	end
	local tip = Instance.new("Attachment")
	tip.Name = "Tip"
	tip.Position = Vector3.new(nozzle.Size.X / 2, 0, 0)
	tip.Parent = nozzle
	local tail = Instance.new("Attachment")
	tail.Name = "Tail"
	tail.Position = Vector3.new(-nozzle.Size.X / 2, 0, 0)
	tail.Parent = nozzle
	local outfit = character:FindFirstChild(RoleLooks.Folder)
	local clipped = outfit and outfit:FindFirstChild("Nozzle", true)
	local tank: Attachment? = nil
	if clipped and clipped:IsA("BasePart") then
		clipped.Transparency = 1
		local made = Instance.new("Attachment")
		made.Name = "HoseTank"
		made.Parent = clipped
		tank = made
		Vfx.callHose(made, tail, nozzle)
	end
	local gear: Gear = { Nozzle = nozzle, Tip = tip, Tank = tank, Clipped = if clipped and clipped:IsA("BasePart") then clipped else nil, Spray = loop("hose_spray_loop", nozzle) }
	local upperArm = character:FindFirstChild("RightUpperArm")
	local shoulder = upperArm and upperArm:FindFirstChild("RightShoulder")
	if shoulder and (shoulder:IsA("Motor6D") or shoulder:IsA("AnimationConstraint")) then
		gear.Shoulder = shoulder
	end
	view.Gear[userKey] = gear
	return gear
end

-- The shoulder's frame before its Transform: a Motor6D's Part0 and C0, or an AnimationConstraint's first attachment.
local function shoulderFrame(joint: Instance): CFrame?
	if joint:IsA("Motor6D") then
		return if joint.Part0 then joint.Part0.CFrame * joint.C0 else nil
	elseif joint:IsA("AnimationConstraint") then
		return if joint.Attachment0 then joint.Attachment0.WorldCFrame else nil
	end
	return nil
end

-- Runs after the animator each step, so the spraying arm points at its flame whatever the walk cycle does.
local function aimArms()
	local view = fireView
	if not view then
		return
	end
	for _, gear in view.Gear do
		local joint = gear.Shoulder
		local frame = joint and shoulderFrame(joint)
		if joint and frame then
			local toward = if gear.Aim then frame:VectorToObjectSpace((gear.Aim - frame.Position).Unit) else nil
			local turn = if toward then CFrame.fromRotationBetweenVectors(-Vector3.yAxis, toward) else CFrame.Angles(math.rad(FX.HoldArmDeg), 0, 0);
			(joint :: any).Transform = turn
		end
	end
end

local function dropGear(gear: Gear)
	gear.Nozzle:Destroy()
	if gear.Tank then
		gear.Tank:Destroy()
	end
	if gear.Clipped then
		gear.Clipped.Transparency = 0
	end
end

local function destroyFire(view: FireView)
	for _, gear in view.Gear do
		dropGear(gear)
	end
	view.Model:Destroy()
end

local function renderFire(row: any, dt: number, now: number)
	local view = fireView :: FireView
	local roots = flameRoots()
	local heat = row.Heat or {}
	local lit, total = 0, 0
	for index, target in heat do
		total += 1
		local flame = flameView(view, index)
		flame.Root = roots[index]
		local root = flame.Root
		flame.Shown += (target - flame.Shown) * math.min(1, dt * FX.HeatLerpPerSecond)
		if target <= 0 and not flame.Out then
			flame.Out = true
			flame.Shown = 0
			if root then
				Vfx.steamPuff(root.Position)
				Sfx.play("steam_hiss", root)
			end
		end
		if target > 0 then
			lit += 1
		end
		local outer = flame.Base * (FIRE.FlameMinScale + (1 - FIRE.FlameMinScale) * flame.Shown)
		if flame.Fx then
			Vfx.poseFlame(flame.Fx, if root then root.Position else Vector3.zero, outer, flame.Shown, index, root ~= nil and not flame.Out)
		end
	end
	if row.Phase == "out" and not view.Finished then
		view.Finished = true
		Vfx.fireOut(vector(row.Anchor) :: Vector3)
	end
	if view.Smoke then
		Vfx.setCallSmoke(view.Smoke, if total > 0 then lit / total else 0)
	end
	view.Light.Enabled = lit > 0
	if view.Crackle and lit == 0 and view.Crackle.IsPlaying then
		view.Crackle:Stop()
	end
	local wanted: { [string]: boolean } = {}
	for userKey, index in row.Sprayers or {} do
		local flame = view.Flames[index]
		local gear = gearFor(view, userKey)
		if flame and flame.Root and gear then
			wanted[userKey] = true
			local target = (flame.Root :: BasePart):FindFirstChild("Hit") :: Attachment?
			if not target then
				local made = Instance.new("Attachment")
				made.Name = "Hit"
				made.Position = Vector3.new(0, FX.HitLiftStuds, 0)
				made.Parent = flame.Root
				target = made
			end
			gear.Aim = (target :: Attachment).WorldPosition
			local beam = view.Beams[userKey]
			if not beam then
				beam = Vfx.callWater(gear.Tip, target :: Attachment, view.Model)
				view.Beams[userKey] = beam
			end
			if beam then
				beam.Attachment0 = gear.Tip
				beam.Attachment1 = target
			end
		end
	end
	for userKey, gear in view.Gear do
		if not wanted[userKey] then
			dropGear(gear)
			view.Gear[userKey] = nil
		end
	end
	local splashing = false
	for userKey, beam in view.Beams do
		if not wanted[userKey] then
			beam:Destroy()
			view.Beams[userKey] = nil
		else
			splashing = true
			local attachment = beam.Attachment1
			if attachment then
				view.Hit.CFrame = CFrame.new(attachment.WorldPosition)
			end
		end
	end
	if view.Splash then
		Vfx.setCallSplash(view.Splash, splashing)
	end
end

--------------------------------------------------------------------------------
-- Sneak
--------------------------------------------------------------------------------

local function block(name: string, size: Vector3, color: string, offset: CFrame, parent: Instance): Part
	return Make.new("Part", {
		Name = name,
		Anchored = true,
		CanCollide = false,
		CanQuery = false,
		CanTouch = false,
		CastShadow = true,
		Material = Enum.Material.SmoothPlastic,
		Color = Theme.color(color),
		Size = size,
		CFrame = offset,
	}, parent)
end

local function buildSneak(key: number): SneakView
	local colors = LOOK.SneakColors
	local model = Instance.new("Model")
	model.Name = "SneakView"
	local body = Instance.new("Model")
	body.Name = "Body"
	local torso = block("Torso", Vector3.new(2, 2, 1), colors.Shirt, CFrame.new(0, 3, 0), body)
	for stripe = 1, 3 do
		block("Stripe" .. stripe, Vector3.new(2.05, 0.28, 1.05), colors.Stripe, CFrame.new(0, 2.3 + stripe * 0.5, 0), body)
	end
	local head = block("Head", Vector3.new(1.4, 1.4, 1.4), colors.Skin, CFrame.new(0, 4.75, 0), body)
	ellipsoid(head)
	block("Mask", Vector3.new(1.46, 0.36, 1.46), colors.Mask, CFrame.new(0, 4.85, 0), body)
	block("Cap", Vector3.new(1.5, 0.35, 1.5), colors.Cap, CFrame.new(0, 5.45, 0), body)
	block("Brim", Vector3.new(1.3, 0.12, 0.8), colors.Cap, CFrame.new(0, 5.3, -0.85), body)
	block("ArmL", Vector3.new(0.6, 1.8, 0.6), colors.Shirt, CFrame.new(-1.3, 3, 0), body)
	block("ArmR", Vector3.new(0.6, 1.8, 0.6), colors.Shirt, CFrame.new(1.3, 3, 0), body)
	block("LegL", Vector3.new(0.8, 2, 0.8), colors.Legs, CFrame.new(-0.5, 1, 0), body)
	block("LegR", Vector3.new(0.8, 2, 0.8), colors.Legs, CFrame.new(0.5, 1, 0), body)
	body.PrimaryPart = torso
	body.Parent = model
	local tag = Make.new("BillboardGui", {
		Name = "Tag",
		Size = UDim2.fromOffset(LOOK.TagPx[1], LOOK.TagPx[2]),
		StudsOffsetWorldSpace = Vector3.new(0, LOOK.TagLiftStuds, 0),
		LightInfluence = 0,
		MaxDistance = LOOK.TagMaxDistanceStuds,
		Adornee = torso,
	}, model)
	local strip = Make.fill("Shade", { Size = UDim2.fromScale(1, 1), AutomaticSize = Enum.AutomaticSize.None }, tag)
	Make.corner(strip, "Pill")
	Make.label(T.World.SneakTag, { Size = "Label", Font = "Heading", Text = "TextOnDark", On = "Shade" }, {
		Size = UDim2.fromScale(1, 1),
		AutomaticSize = Enum.AutomaticSize.None,
		TextXAlignment = Enum.TextXAlignment.Center,
	}, strip)
	local star = Make.new("BillboardGui", {
		Name = "Stars",
		Size = UDim2.fromOffset(LOOK.AlertPx, LOOK.AlertPx),
		StudsOffsetWorldSpace = Vector3.new(0, LOOK.AlertLiftStuds, 0),
		LightInfluence = 0,
		Enabled = false,
		Adornee = head,
	}, model)
	local mark = Glyph.new("star", LOOK.AlertPx, Theme.color("Sun"))
	mark.Parent = star
	model.Parent = folder
	return { Key = key, Model = model, Body = body, Star = star, Pet = nil, PetId = nil }
end

local function renderSneak(row: any, dt: number, now: number)
	local view = sneakView :: SneakView
	local at = sneakSync
	if not at then
		view.Body.Parent = nil
		return
	end
	local fresh = view.Body.Parent == nil
	view.Body.Parent = view.Model
	local phase = row.Phase
	local goal = at
	if fresh then
		view.Body:PivotTo(goal * CFrame.new(0, SNEAK_TORSO_LIFT, 0))
	end
	local reduced = Motion.isReduced()
	local bob = LOOK.Bob
	if phase == "caught" then
		goal *= CFrame.Angles(0, 0, math.rad(LOOK.FlopDegrees)) * CFrame.new(LOOK.FlopShiftStuds, 0, 0)
	elseif phase == "approach" and not reduced then
		goal *= CFrame.new(0, math.abs(math.sin(now * TAU * bob.ApproachHz)) * bob.ApproachStuds, 0)
	elseif (phase == "flee" or phase == "bolt") and not reduced then
		goal *= CFrame.new(0, math.abs(math.sin(now * TAU * bob.RunHz)) * bob.RunStuds, 0)
	end
	local current = view.Body:GetPivot()
	local alpha = math.min(1, dt * LOOK.FollowLerpPerSecond)
	view.Body:PivotTo(current:Lerp(goal * CFrame.new(0, SNEAK_TORSO_LIFT, 0), alpha))
	view.Star.Enabled = phase == "caught"
	if phase ~= view.Phase then
		if (phase == "flee" or phase == "bolt") and view.Phase ~= "flee" and view.Phase ~= "bolt" then
			Sfx.play("sneak_alert", view.Body.PrimaryPart)
		end
		view.Phase = phase
	end
	local wantPet: string? = if row.Pet and (phase == "flee") then row.Pet else nil
	if wantPet ~= view.PetId then
		if view.Pet then
			view.Pet:Destroy()
			view.Pet = nil
		end
		view.PetId = wantPet
		if wantPet then
			local pet = JobController.petModel(wantPet)
			if pet then
				pet:ScaleTo(CARRY.CarryScale)
				pet.Parent = view.Model
				view.Pet = pet
			end
		end
	end
	if view.Pet then
		local headPart = view.Body:FindFirstChild("Head") :: BasePart
		view.Pet:PivotTo(headPart.CFrame * CFrame.new(0, LOOK.PetOverHeadStuds, 0))
	end
end

--------------------------------------------------------------------------------
-- Lost pet
--------------------------------------------------------------------------------

local function renderLost(row: any)
	local view = lostView :: LostView
	local shown = row.Phase == "found" or row.Phase == "carry"
	if shown and not view.Model then
		local model = JobController.petModel(row.Look)
		if model then
			local spot = vector(row.Spot) :: Vector3
			view.Rest = CFrame.new(spot)
			model:PivotTo(view.Rest)
			local box, size = model:GetBoundingBox()
			view.Drop = spot.Y - (box.Position.Y - size.Y / 2)
			model.Parent = folder
			view.Model = model
			local alert = Make.new("BillboardGui", {
				Name = "Alert",
				Size = UDim2.fromOffset(LOOK.AlertPx, LOOK.AlertPx),
				StudsOffsetWorldSpace = Vector3.new(0, LOOK.AlertLiftStuds, 0),
				LightInfluence = 0,
				AlwaysOnTop = true,
				Adornee = model.PrimaryPart or model:FindFirstChildWhichIsA("BasePart"),
			}, model)
			local disc = Make.fill("Sun", { Size = UDim2.fromScale(1, 1), AutomaticSize = Enum.AutomaticSize.None }, alert)
			Make.corner(disc, "Pill")
			Make.stroke(disc, LOOK.AlertRingPx, "Ink")
			local mark = Glyph.new(LOST.Glyph, LOOK.AlertPx * LOOK.AlertMarkShare, Theme.text("Ink", "Sun"))
			mark.AnchorPoint = Vector2.new(0.5, 0.5)
			mark.Position = UDim2.fromScale(0.5, 0.5)
			mark.Parent = disc
			view.Alert = alert
		end
	end
	if not view.Model then
		return
	end
	if view.Alert then
		view.Alert.Enabled = row.Phase == "found" and StateController.get("Role") == LOST.Role
	end
	local crying = row.Phase == "found"
	if crying and not view.Cry then
		local body = view.Model.PrimaryPart or view.Model:FindFirstChildWhichIsA("BasePart")
		view.Cry = if body then loop("lost_pet_cry", body) else nil
	elseif not crying and view.Cry then
		view.Cry:Destroy()
		view.Cry = nil
	end
	local carrier = row.Carrier and Players:GetPlayerByUserId(row.Carrier)
	local head = carrier and carrier.Character and carrier.Character:FindFirstChild("Head")
	if row.Phase == "carry" and head and head:IsA("BasePart") then
		if view.Model:GetScale() ~= CARRY.CarryScale then
			view.Model:ScaleTo(CARRY.CarryScale)
		end
		view.Model:PivotTo(head.CFrame * CFrame.new(0, head.Size.Y / 2 + CARRY.CarryLiftStuds + view.Drop * CARRY.CarryScale, 0))
	else
		view.Model:PivotTo(view.Rest)
	end
end

--------------------------------------------------------------------------------
-- Tracker, markers, beacons
--------------------------------------------------------------------------------

local function petName(id: string?): string
	local row = id and Pets.ById[id]
	return if row then row.Name else ""
end

local function paysLine(kind: string): string
	local reach = StateController.get("Reach") or 1
	local mult = StateController.get({ "Session", "Multiplier" }) or 1
	return Copy.named(T.Pays, { amount = Format.cash(Formulas.callBase(kind, reach) * mult) })
end

local function trackerFor(kind: string, row: any): any?
	if not CalloutFx.isFreeHolder(kind) then
		return nil
	end
	local title: string
	local progress: number? = nil
	local endsAt: number? = row.EndsAt
	if kind == "fire" then
		if row.Phase == "out" then
			return nil
		end
		local lit, removed, count = 0, 0, 0
		for _, heat in row.Heat or {} do
			count += 1
			removed += 1 - heat
			if heat > 0 then
				lit += 1
			end
		end
		local at = rootPosition()
		local anchor = vector(row.Anchor)
		local near = at and anchor and flat(at, anchor) <= FIRE.HoseRangeStuds * LOOK.TrackerNearHoseFactor
		title = if near then Copy.named(T.Tracker.FireSpray, { count = Copy.fillNumber(lit) }) else Copy.named(T.Tracker.Fire, { place = row.Place })
		progress = if count > 0 then removed / count else 0
	elseif kind == "sneak" then
		title = if row.Phase == "flee" or row.Phase == "bolt" then T.Tracker.SneakRun else Copy.named(T.Tracker.Sneak, { resident = row.Resident or "" })
		local parEnds = row.StartedAt + SNEAK.ParSeconds
		endsAt = if StateController.serverNow() < parEnds then parEnds else nil
	else
		local name = petName(row.Look)
		if row.Phase == "carry" then
			if row.Carrier ~= Players.LocalPlayer.UserId then
				return nil
			end
			title = Copy.named(T.Tracker.LostPetCarry, { pet = name, resident = row.Resident or "" })
		elseif row.Phase == "found" then
			title = Copy.named(T.Tracker.LostPet, { resident = row.Resident or "", pet = name })
		else
			title = T.Tracker.LostPetSearch
		end
	end
	return {
		Glyph = KINDS[kind].Glyph,
		Title = title,
		Detail = paysLine(kind),
		Progress = progress,
		EndsAt = endsAt,
		Write = if endsAt
			then function(clock: string): string
				return Copy.named(T.TimeLeft, { time = clock })
			end
			else nil,
	}
end

local lastTrackerKey = ""

local function refreshTracker(list: { [string]: any })
	local chosen: any? = nil
	local key = ""
	for _, kind in Callouts.Order do
		local row = list[kind]
		if row then
			local data = trackerFor(kind, row)
			if data then
				chosen = data
				key = table.concat({ kind, data.Title, data.Detail, tostring(data.EndsAt), tostring(data.Progress and math.floor(data.Progress * 50)) }, "|")
				break
			end
		end
	end
	if key ~= lastTrackerKey then
		lastTrackerKey = key
		HudController.setTrackerFor("call", chosen)
	end
end

local function refreshMarkers(list: { [string]: any })
	local rescuer = StateController.get("Role") == LOST.Role
	for _, kind in Callouts.Order do
		local row = list[kind]
		local at: Vector3? = nil
		local radius: number? = nil
		local beaconAt: Vector3? = nil
		if row then
			if kind == "fire" then
				at = if row.Phase == "out" then nil else vector(row.Anchor)
				beaconAt = at
			elseif kind == "sneak" then
				at = if sneakSync then sneakSync.Position else vector(row.Gate)
				beaconAt = at
			elseif rescuer then
				if row.Phase == "search" and row.Circle then
					at = Vector3.new(row.Circle[1], 0, row.Circle[2])
					radius = row.Circle[3]
				elseif row.Phase == "found" then
					at = vector(row.Spot)
					beaconAt = at
				elseif row.Phase == "carry" then
					at = vector(row.Gate)
					beaconAt = if row.Carrier == Players.LocalPlayer.UserId then at else nil
				end
			end
		end
		marker(kind, at, radius)
		setBeacon(kind, if row and CalloutFx.isFreeHolder(kind) then beaconAt else nil)
	end
end

-- A view is keyed by its call's start time: an end and a new start can arrive in one patch.
local chirped: { [string]: number } = {}

-- A holder hears a chirp when a call of their kind starts, not when they join while one runs.
local function chirp(kind: string, row: any)
	if chirped[kind] == row.StartedAt then
		return
	end
	chirped[kind] = row.StartedAt
	if CalloutFx.isFreeHolder(kind) and StateController.serverNow() - row.StartedAt <= LOOK.ChirpFreshSeconds then
		Sfx.play("call_chirp")
	end
end

local function syncViews(list: { [string]: any })
	for kind, row in list do
		if KINDS[kind] then
			chirp(kind, row)
		end
	end
	local fire = list.fire
	if fireView and (not fire or fireView.Key ~= fire.StartedAt) then
		destroyFire(fireView)
		fireView = nil
	end
	if fire and not fireView then
		fireView = buildFire(fire)
	end
	local sneak = list.sneak
	if sneakView and (not sneak or sneakView.Key ~= sneak.StartedAt) then
		sneakView.Model:Destroy()
		sneakView = nil
		sneakSync = nil
	end
	if sneak and not sneakView then
		sneakView = buildSneak(sneak.StartedAt)
	end
	if not sneak then
		sneakSync = nil
	end
	local lost = list[LOST_PET_ID]
	if lost and (not lostView or lostView.Key ~= lost.StartedAt) then
		if lostView and lostView.Model then
			lostView.Model:Destroy()
		end
		lostView = { Key = lost.StartedAt, Model = nil, Look = lost.Look, Alert = nil, Rest = CFrame.new(), Drop = 0 }
	elseif not lost and lostView then
		if lostView.Model then
			lostView.Model:Destroy()
		end
		lostView = nil
	end
	if not list.fire then
		spraying = false
	end
end

local function frame(dt: number)
	local list = calls()
	local now = os.clock()
	if fireView and list.fire then
		renderFire(list.fire, dt, now)
		local mine = (list.fire.Sprayers or {})[localKey()]
		spraying = mine ~= nil
	end
	if sneakView and list.sneak then
		renderSneak(list.sneak, dt, now)
	end
	if lostView and list[LOST_PET_ID] then
		renderLost(list[LOST_PET_ID])
	end
	refreshMarkers(list)
	refreshTracker(list)
end

--------------------------------------------------------------------------------
-- Prompts
--------------------------------------------------------------------------------

-- "spray" or "stop" when the hose prompt should show, else nil. It wins over every other prompt.
function CalloutFx.hosePrompt(position: Vector3): string?
	if spraying then
		return "stop"
	end
	local row = calls().fire
	if not row or not CalloutFx.isFreeHolder("fire") then
		return nil
	end
	for index, root in flameRoots() do
		local heat = (row.Heat or {})[index]
		if heat and heat > 0 and (root.Position - position).Magnitude <= FIRE.HoseRangeStuds then
			return "spray"
		end
	end
	return nil
end

function CalloutFx.toggleHose()
	if busy then
		return
	end
	busy = true
	local want = not spraying
	task.spawn(function()
		Net.request("CalloutSpray", want)
		busy = false
	end)
end

-- The lost pet's pickup id when this player may pick it up from here.
function CalloutFx.lostPetPickup(position: Vector3): string?
	local row = calls()[LOST_PET_ID]
	if not row or row.Phase ~= "found" or not CalloutFx.isFreeHolder(LOST_PET_ID) then
		return nil
	end
	local spot = vector(row.Spot) :: Vector3
	local reach = if row.Challenge == "tree" then flat(spot, position) <= JobRules.TreeReachStuds else (spot - position).Magnitude <= JobRules.PickupStuds
	return if reach then LOST_PET_ID else nil
end

function CalloutFx.isSpraying(): boolean
	return spraying
end

function CalloutFx.init()
	ClientTestBus.register("callView", function()
		local list = calls()
		local beaconList = {}
		for kind, beacon in beacons do
			beaconList[kind] = tostring(beacon.Position)
		end
		local markerList = {}
		for id, value in MinimapController.markers() do
			if string.sub(id, 1, #MARKER) == MARKER then
				markerList[id] = { Glyph = value.Glyph, Radius = value.RadiusStuds }
			end
		end
		local flames = {}
		if fireView then
			for index, flame in fireView.Flames do
				flames[index] = { Shown = flame.Shown, Out = flame.Out, HasRoot = flame.Root ~= nil }
			end
		end
		return {
			Calls = list,
			Beacons = beaconList,
			Markers = markerList,
			Flames = flames,
			Spraying = spraying,
			Sneak = sneakView ~= nil and sneakView.Body.Parent ~= nil,
			LostPet = lostView ~= nil and lostView.Model ~= nil,
		}
	end)
end

function CalloutFx.start()
	local made = Instance.new("Folder")
	made.Name = "CallView"
	made.Parent = workspace
	folder = made
	local function changed()
		syncViews(calls())
	end
	table.insert(connections, StateController.observeWorld(CALLS_PATH, changed))
	table.insert(
		connections,
		Net.listen("CallSync", function(_at: number, rows: { any })
			for _, row in rows do
				if row[1] == "sneak" and calls().sneak then
					sneakSync = CFrame.new(row[2], row[3], row[4]) * CFrame.Angles(0, row[5], 0)
				end
			end
		end)
	)
	table.insert(connections, RunService.RenderStepped:Connect(frame))
	table.insert(connections, RunService.PreSimulation:Connect(aimArms))
	changed()
end

function CalloutFx.stop()
	for _, connection in connections do
		if typeof(connection) == "RBXScriptConnection" then
			connection:Disconnect()
		else
			connection()
		end
	end
	table.clear(connections)
	HudController.setTrackerFor("call", nil)
	if fireView then
		destroyFire(fireView)
	end
	if folder then
		folder:Destroy()
		folder = nil
	end
	fireView, sneakView, lostView = nil, nil, nil
	table.clear(beacons)
end

return CalloutFx
