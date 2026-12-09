--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local PetLook = require(Shared.PetLook)
local Budgets = require(Shared.Config.Budgets) :: any
local PetBuild = require(Shared.Config.PetBuild) :: any
local Pets = require(Shared.Config.Pets) :: any
local AuraFx = require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("AuraFx"))
local ClientTestBus = require(script.Parent.ClientTestBus)
local StateController = require(script.Parent.StateController)
local WorldFx = require(script.Parent.WorldFx)

local PetRenderer = {}

type Rig = {
	Key: string,
	Uid: string,
	Owner: string,
	Look: string,
	Model: Model,
	Parts: { BasePart },
	Offsets: { CFrame },
	Head: { number },
	HeadPivot: CFrame,
	Eyes: { { Part: BasePart, Size: Vector3 } },
	Shines: { BasePart },
	Glints: { BasePart },
	Twinkle: { Seconds: number, OnShare: number }?,
	Point: Attachment,
	Home: Model?,
	Base: CFrame,
	Seed: number,
	Hover: boolean,
	Rainbow: boolean,
	DayPet: boolean,
	Yaw: number,
	Pitch: number,
	HopStart: number?,
	HopReadyAt: number,
	WasNear: boolean,
	BlinkAt: number,
	BlinkUntil: number,
	GlanceAt: number,
	GlanceYaw: number,
	Grounded: { [number]: boolean },
	Limbs: { Limb },
	Swim: boolean,
	FlickAt: number,
	FlickStart: number?,
	YawVelocity: number,
	HeadYaw: number,
	Tilt: number,
	GlanceStart: number?,
	BeatAt: number,
	BeatStart: number?,
	BeatKind: string?,
	CenterY: number,
	NextTint: number,
	Frames: { CFrame },
	Scaled: { CFrame },
	Joints: { [number]: CFrame },
	SleepYaw: number,
}
type Limb = {
	Index: number,
	Hinge: CFrame,
	Axis: string,
	Sign: number,
	FlickRad: number,
	SwimRad: number,
	Lag: number,
	InHead: boolean,
	Parent: number?,
}
type Want = { Key: string, Owner: string, Entry: any, Point: Attachment, Distance: number, Scale: number }

local MOTION = PetBuild.Motion
local TAU = 2 * math.pi
local HOMES_FOLDER = "Homes"
local SLOT_MODELS = { Pad = "interior", Stand = "showcase" }
local SLOT_KINDS = { interior = true, showcase = true }
local RESIDENTS_PATH = "Residents"

local rigs: { [string]: Rig } = {}
local connections: { any } = {}
local homesFolder: Instance? = nil
local container: Folder? = nil
local dirty = true
local lastResync = 0
local rng = Random.new()

local function template(petId: string): Model?
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local folder = assets and assets:FindFirstChild(PetBuild.Folder)
	local found = folder and folder:FindFirstChild(petId)
	return if found and found:IsA("Model") then found else nil
end

local function homeOf(plot: number): Model?
	local folder = homesFolder
	if not folder then
		return nil
	end
	local found = folder:FindFirstChild(string.format("Plot%02d", plot))
	return if found and found:IsA("Model") then found else nil
end

local function petPoints(home: Model): { [string]: Attachment }
	local points: { [string]: Attachment } = {}
	for _, item in home:GetDescendants() do
		local kind = SLOT_MODELS[item.Name]
		if kind and item:IsA("Model") then
			local slot = item:GetAttribute("Slot")
			local point = item:FindFirstChild("PetPoint", true)
			if type(slot) == "number" and point and point:IsA("Attachment") then
				points[`{kind}_{slot}`] = point
			end
		end
	end
	return points
end

local function streetFacing(home: Model, point: Attachment): CFrame
	local look = -home:GetPivot().LookVector
	local flat = Vector3.new(look.X, 0, look.Z)
	if flat.Magnitude < 1e-3 then
		flat = Vector3.zAxis
	end
	local at = point.WorldPosition
	return CFrame.lookAt(at, at + flat.Unit)
end

local function headGroup(model: Model, parts: { BasePart }): ({ number }, CFrame)
	local rig = PetBuild.Rigs[model:GetAttribute("Rig") :: string]
	local headName = rig and rig.Head
	local head = headName and headName ~= "Body" and model:FindFirstChild(headName)
	if not head or not head:IsA("BasePart") then
		return {}, CFrame.identity
	end
	local pivot = model:GetPivot()
	local center = pivot:PointToObjectSpace(head.Position)
	local radius = math.max(head.Size.X, head.Size.Y, head.Size.Z) / 2
	local reach = radius * MOTION.HeadReachShare + MOTION.HeadReachPadStuds
	local floor = center.Y - head.Size.Y / 2 * MOTION.HeadBelowShare
	local list = {}
	for index, part in parts do
		local at = pivot:PointToObjectSpace(part.Position)
		if part == head or ((at - center).Magnitude <= reach and at.Y >= floor) then
			table.insert(list, index)
		end
	end
	return list, CFrame.new(center - Vector3.new(0, head.Size.Y / 2, 0))
end

local function halfExtent(offset: CFrame, size: Vector3): Vector3
	local x = offset.RightVector * size.X / 2
	local y = offset.UpVector * size.Y / 2
	local z = offset.LookVector * size.Z / 2
	return Vector3.new(
		math.abs(x.X) + math.abs(y.X) + math.abs(z.X),
		math.abs(x.Y) + math.abs(y.Y) + math.abs(z.Y),
		math.abs(x.Z) + math.abs(y.Z) + math.abs(z.Z)
	)
end

local function limbsOf(parts: { BasePart }, offsets: { CFrame }, head: { number }): { Limb }
	local inHead = {}
	for _, index in head do
		inHead[index] = true
	end
	local list: { Limb } = {}
	local byName: { [string]: number } = {}
	for index, part in parts do
		local spec = MOTION.Limbs[part.Name]
		if spec and not spec.Parent then
			byName[part.Name] = index
		end
	end
	for index, part in parts do
		local spec = MOTION.Limbs[part.Name]
		if spec then
			local offset = offsets[index]
			local at = offset.Position
			local half = halfExtent(offset, part.Size)
			local side = if at.X < 0 then -1 else 1
			local hinge = if spec.Hinge == "Front"
				then Vector3.new(at.X, at.Y, at.Z - half.Z)
				elseif spec.Hinge == "Inner" then Vector3.new(at.X - side * half.X, at.Y + half.Y / 2, at.Z)
				else Vector3.new(at.X, at.Y - half.Y, at.Z)
			local limb: Limb = {
				Index = index,
				Hinge = CFrame.new(hinge),
				Axis = spec.Axis,
				Sign = if spec.Hinge == "Inner" then side else 1,
				FlickRad = math.rad(spec.FlickDeg),
				SwimRad = math.rad(spec.SwimDeg),
				Lag = spec.Lag or 0,
				InHead = inHead[index] == true,
				Parent = if spec.Parent then byName[spec.Parent] else nil,
			}
			table.insert(list, limb)
		end
	end
	-- A limb that rides on another is moved after it.
	table.sort(list, function(a, b)
		local aChild, bChild = a.Parent ~= nil, b.Parent ~= nil
		if aChild ~= bChild then
			return bChild
		end
		return a.Index < b.Index
	end)
	return list
end

local function destroy(key: string)
	local rig = rigs[key]
	if rig then
		rig.Model:Destroy()
		rigs[key] = nil
	end
end

local function build(want: Want): Rig?
	local entry = want.Entry
	local source = template(entry.Id)
	if not source then
		return nil
	end
	local model = source:Clone()
	PetLook.apply(model, entry.Finish, entry.Size)
	if want.Scale ~= 1 then
		model:ScaleTo(model:GetScale() * want.Scale)
	end
	AuraFx.attach(model, entry.Auras)
	local home = want.Point:FindFirstAncestorWhichIsA("Model")
	while home and home.Parent ~= homesFolder do
		home = home:FindFirstAncestorWhichIsA("Model")
	end
	local base = if home then streetFacing(home, want.Point) else want.Point.WorldCFrame
	local pivot = model:GetPivot()
	local parts: { BasePart } = {}
	local offsets: { CFrame } = {}
	local eyes = {}
	local shines = {}
	local glints = {}
	for _, item in model:GetDescendants() do
		if item:IsA("BasePart") then
			item.Anchored = true
			item.CanCollide = false
			item.CanQuery = false
			item.CanTouch = false
			table.insert(parts, item)
			table.insert(offsets, pivot:ToObjectSpace(item.CFrame))
			if item.Name == PetLook.GlintName then
				table.insert(glints, item)
			elseif item:GetAttribute("Role") == "Eye" and string.sub(item.Name, 1, 3) == "Eye" then
				table.insert(eyes, { Part = item, Size = item.Size })
			elseif item:GetAttribute("Role") == "Shine" then
				table.insert(shines, item)
			end
		end
	end
	local head, headPivot = headGroup(model, parts)
	local limbs = limbsOf(parts, offsets, head)
	local box = model:GetBoundingBox()
	local centerY = pivot:PointToObjectSpace(box.Position).Y
	local grounded = {}
	for index, part in parts do
		if MOTION.GroundedNames[part.Name] then
			grounded[index] = true
		end
	end
	model:PivotTo(base)
	model.Name = want.Key
	model:SetAttribute("Uid", entry.Uid)
	model:SetAttribute("Owner", want.Owner)
	model.Parent = container
	local now = os.clock()
	local row = Pets.ById[entry.Id]
	local look = PetBuild.FinishLooks[entry.Finish]
	return {
		Key = want.Key,
		Uid = entry.Uid,
		Owner = want.Owner,
		Look = `{entry.Uid}|{entry.Id}|{entry.Finish}|{entry.Size}|{AuraFx.key(entry.Auras)}`,
		Model = model,
		Parts = parts,
		Offsets = offsets,
		Head = head,
		HeadPivot = headPivot,
		Eyes = eyes,
		Shines = shines,
		Glints = glints,
		Twinkle = if look and look.Glints then look.Glints.Twinkle else nil,
		Point = want.Point,
		Home = home,
		Base = base,
		Seed = rng:NextNumber(0, 100),
		Hover = model:GetAttribute("Hover") == true,
		Rainbow = entry.Finish == "Rainbow",
		DayPet = row ~= nil and row.Time == "day",
		Yaw = 0,
		Pitch = 0,
		HopStart = nil,
		HopReadyAt = 0,
		WasNear = false,
		BlinkAt = now + rng:NextNumber(MOTION.BlinkEverySeconds[1], MOTION.BlinkEverySeconds[2]),
		BlinkUntil = 0,
		GlanceAt = now + rng:NextNumber(MOTION.GlanceEverySeconds[1], MOTION.GlanceEverySeconds[2]),
		GlanceYaw = 0,
		Grounded = grounded,
		Limbs = limbs,
		Swim = if model:GetAttribute("Swim") ~= nil then model:GetAttribute("Swim") == true else MOTION.Swim.Rigs[model:GetAttribute("Rig") :: string] == true,
		FlickAt = now + rng:NextNumber(MOTION.Flick.EverySeconds[1], MOTION.Flick.EverySeconds[2]),
		FlickStart = nil,
		YawVelocity = 0,
		HeadYaw = 0,
		Tilt = 0,
		GlanceStart = nil,
		BeatAt = now + rng:NextNumber(MOTION.Beats.EverySeconds[1], MOTION.Beats.EverySeconds[2]),
		BeatStart = nil,
		BeatKind = nil,
		CenterY = centerY,
		NextTint = 0,
		Frames = table.create(#parts),
		Scaled = table.create(#parts),
		Joints = {},
		SleepYaw = 0,
	}
end

local function cameraPosition(): Vector3
	local camera = workspace.CurrentCamera
	return if camera then camera.CFrame.Position else Vector3.zero
end

local function resync()
	dirty = false
	lastResync = os.clock()
	local from = cameraPosition()
	local wants: { Want } = {}
	local sources: { [string]: { Plot: any, Slots: any } } = {}
	for owner, entry in StateController.allPublic() do
		sources[owner] = { Plot = entry.Plot, Slots = entry.Slots }
	end
	local residents = StateController.getWorld(RESIDENTS_PATH)
	if type(residents) == "table" then
		for plotKey, resident in residents do
			local plot = tonumber(plotKey)
			if plot and type(resident) == "table" then
				sources[`r{plot}`] = { Plot = plot, Slots = resident.Slots }
			end
		end
	end
	for owner, entry in sources do
		local plot = entry.Plot
		local slots = entry.Slots
		local home = type(plot) == "number" and homeOf(plot)
		if home and type(slots) == "table" then
			local points = petPoints(home)
			for slotKey, pet in slots do
				local kind = string.match(slotKey, "^(%a+)_")
				local point = points[slotKey]
				if kind and SLOT_KINDS[kind] and point and type(pet) == "table" and Pets.ById[pet.Id] then
					table.insert(wants, {
						Key = `{owner}_{slotKey}`,
						Owner = owner,
						Entry = pet,
						Point = point,
						Distance = (point.WorldPosition - from).Magnitude,
						Scale = PetBuild.SlotScale[kind] or 1,
					})
				end
			end
		end
	end
	table.sort(wants, function(a, b)
		return a.Distance < b.Distance
	end)
	local keep: { [string]: boolean } = {}
	for index = 1, math.min(#wants, Budgets.PetsRenderedMax) do
		local want = wants[index]
		local entry = want.Entry
		local look = `{entry.Uid}|{entry.Id}|{entry.Finish}|{entry.Size}|{AuraFx.key(entry.Auras)}`
		local rig = rigs[want.Key]
		if rig and (rig.Look ~= look or rig.Point ~= want.Point or not rig.Point.Parent) then
			destroy(want.Key)
			rig = nil
		end
		if not rig then
			local built = build(want)
			if built then
				rigs[want.Key] = built
			end
		end
		keep[want.Key] = true
	end
	for key in rigs do
		if not keep[key] then
			destroy(key)
		end
	end
end

local function playerPoints(): { Vector3 }
	local list = {}
	for _, player in Players:GetPlayers() do
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if root and root:IsA("BasePart") then
			table.insert(list, root.Position)
		end
	end
	return list
end

local function localRoot(): Vector3?
	local character = Players.LocalPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return if root and root:IsA("BasePart") then root.Position else nil
end

local function glanceToward(rig: Rig, at: Vector3): number
	local target = rig.Base:PointToObjectSpace(at)
	local limit = math.rad(MOTION.GlanceMaxDeg)
	return math.clamp(math.atan2(-target.X, -target.Z), -limit, limit)
end

local function setGlance(rig: Rig, yaw: number, now: number)
	rig.GlanceYaw = yaw
	rig.GlanceStart = now
	rig.GlanceAt = now + rng:NextNumber(MOTION.GlanceEverySeconds[1], MOTION.GlanceEverySeconds[2])
end

local function neighborOf(rig: Rig): Rig?
	local best: Rig? = nil
	local bestDistance = MOTION.Neighbor.Studs
	for _, other in rigs do
		if other ~= rig then
			local distance = (other.Base.Position - rig.Base.Position).Magnitude
			if distance < bestDistance then
				best, bestDistance = other, distance
			end
		end
	end
	return best
end

local function pickGlance(rig: Rig, now: number)
	local neighbor = if rng:NextNumber() < MOTION.Neighbor.Chance then neighborOf(rig) else nil
	if neighbor then
		setGlance(rig, glanceToward(rig, neighbor.Base.Position), now)
		setGlance(neighbor, glanceToward(neighbor, rig.Base.Position), now)
		return
	end
	local limit = math.rad(MOTION.GlanceMaxDeg)
	if rig.Swim then
		-- A fish has no head to lead, so it swims round to either side; head on it read as a ball.
		local side = if rng:NextNumber() < 0.5 then -1 else 1
		setGlance(rig, side * rng:NextNumber(math.rad(MOTION.SwimGlanceMinDeg), math.rad(MOTION.SwimGlanceMaxDeg)), now)
		return
	end
	local step = math.rad(MOTION.GlanceMinStepDeg)
	local reach = math.rad(MOTION.GlanceMaxStepDeg)
	local pick = rng:NextNumber(math.max(-limit, rig.GlanceYaw - reach), math.min(limit, rig.GlanceYaw + reach))
	if math.abs(pick - rig.GlanceYaw) < step then
		pick = rig.GlanceYaw + (if pick >= rig.GlanceYaw then step else -step)
		if math.abs(pick) > limit then
			pick = 2 * rig.GlanceYaw - pick
		end
	end
	setGlance(rig, pick, now)
end

local function animate(rig: Rig, now: number, dt: number, points: { Vector3 }, mine: Vector3?, night: boolean)
	local asleep = night and rig.DayPet
	local phase = (now + rig.Seed) * TAU
	local lift = 0
	if rig.Hover then
		lift = math.sin(phase * MOTION.BobHz) * MOTION.BobStuds * (if asleep then MOTION.SleepBobShare else 1)
			+ MOTION.HoverLiftStuds
			+ math.sin(phase * MOTION.HoverHz) * MOTION.HoverStuds
	end

	local bob = math.sin(phase * MOTION.BobHz)
	local stretch = 1
	local rise = 0
	if asleep then
		local breath = math.sin((now + rig.Seed) * TAU * MOTION.SleepBreath.Hz)
		stretch = 1 + MOTION.SleepBreath.Stretch * breath
		rise = math.rad(MOTION.SleepBreath.HeadRiseDeg) * breath
	elseif not rig.Swim then
		local reach = if bob >= 0 then MOTION.BobStretch.High - 1 else 1 - MOTION.BobStretch.Low
		stretch = 1 + reach * bob
	end

	local beats = MOTION.Beats
	local spinYaw, spinRoll, dart, peck = 0, 0, 0, 0
	if not rig.BeatStart and now >= rig.BeatAt then
		local kinds = if rig.Swim then beats.Swim else beats.Land
		local kind = if asleep then "settle" else kinds[rng:NextInteger(1, #kinds)]
		local every = if asleep then beats.SleepEverySeconds else beats.EverySeconds
		rig.BeatAt = now + rng:NextNumber(every[1], every[2])
		if kind == "settle" then
			rig.SleepYaw = rng:NextNumber(-1, 1) * math.rad(beats.SettleTurnDeg)
		end
		if kind == "hop" then
			if not rig.HopStart then
				rig.HopStart = now
			end
		else
			rig.BeatStart = now
			rig.BeatKind = kind
		end
	end
	local beatStart = rig.BeatStart
	if beatStart then
		local kind = rig.BeatKind
		local seconds = if kind == "spin"
			then beats.SpinCrouchSeconds + beats.SpinSeconds
			elseif kind == "dart" then beats.DartSeconds
			elseif kind == "peck" then beats.PeckSeconds
			elseif kind == "settle" then beats.SettleSeconds
			else beats.RollSeconds
		local elapsed = now - beatStart
		if elapsed >= seconds then
			rig.BeatStart = nil
			rig.BeatKind = nil
		elseif kind == "spin" then
			if elapsed < beats.SpinCrouchSeconds then
				stretch = 1 - (1 - beats.SpinCrouchStretch) * math.sin(math.pi * elapsed / beats.SpinCrouchSeconds)
			else
				local share = (elapsed - beats.SpinCrouchSeconds) / beats.SpinSeconds
				spinYaw = TAU * share * share * (3 - 2 * share)
			end
		elseif kind == "dart" then
			dart = beats.DartStuds * math.sin(math.pi * elapsed / seconds)
		elseif kind == "peck" then
			peck = math.rad(beats.PeckDeg) * math.sin(math.pi * elapsed / seconds)
		elseif kind == "settle" then
			local dip = math.sin(math.pi * elapsed / seconds)
			peck = math.rad(beats.SettleDeg) * dip
			stretch *= 1 - (1 - beats.SettleStretch) * dip
		else
			local share = elapsed / seconds
			spinRoll = TAU * share * share * (3 - 2 * share)
		end
	end

	local base = rig.Base
	local position = base.Position
	if mine and rig.Owner == StateController.localKey() then
		local near = (mine - position).Magnitude <= MOTION.HopNearStuds
		if near and not rig.WasNear and now >= rig.HopReadyAt and not asleep then
			rig.HopStart = now
			rig.HopReadyAt = now + MOTION.HopCooldownSeconds
		end
		rig.WasNear = near
	end
	if rig.HopStart then
		local elapsed = now - rig.HopStart
		local crouch = MOTION.HopCrouchSeconds
		local share = (elapsed - crouch) / MOTION.HopSeconds
		if share >= 1 then
			local landShare = (elapsed - crouch - MOTION.HopSeconds) / MOTION.HopLandSeconds
			if landShare >= 1 then
				rig.HopStart = nil
			else
				stretch = 1 - (1 - MOTION.HopStretch.Land) * math.sin(math.pi * landShare)
			end
		elseif share < 0 then
			local dip = math.sin(math.pi * elapsed / crouch)
			lift -= MOTION.HopCrouchStuds * dip
			stretch = 1 - (1 - MOTION.HopStretch.Crouch) * dip
		else
			lift += 4 * MOTION.HopStuds * share * (1 - share)
			stretch = 1 + (MOTION.HopStretch.Takeoff - 1) * (1 - share)
		end
	end

	local wantYaw, wantPitch = 0, 0
	if asleep then
		wantPitch = -math.rad(MOTION.SleepDroopDeg)
		wantYaw = rig.SleepYaw
	else
		local best: Vector3? = nil
		local bestDistance = MOTION.LookStuds
		for _, point in points do
			local distance = (point - position).Magnitude
			if distance < bestDistance then
				best, bestDistance = point, distance
			end
		end
		if best then
			local localTarget = base:PointToObjectSpace(best)
			local maxYaw = math.rad(MOTION.LookMaxDeg)
			wantYaw = math.clamp(math.atan2(-localTarget.X, -localTarget.Z), -maxYaw, maxYaw)
			local maxPitch = math.rad(MOTION.LookPitchMaxDeg)
			wantPitch = math.clamp(math.atan2(localTarget.Y, math.sqrt(localTarget.X ^ 2 + localTarget.Z ^ 2)), -maxPitch, maxPitch)
		else
			-- With nobody in reach a still head read as a statue: a small glance now and then.
			if now >= rig.GlanceAt then
				pickGlance(rig, now)
			end
			wantYaw = rig.GlanceYaw + math.rad(MOTION.Wander.Deg) * math.sin((now + rig.Seed) * TAU * MOTION.Wander.Hz)
		end
	end
	local blend = 1 - math.exp(-MOTION.LookSharpness * dt)
	local spring = MOTION.TurnSpring
	local omega = TAU * spring.Hz
	local step = math.min(dt, MOTION.SpringStepMaxSeconds)
	local cap = math.rad(MOTION.TurnMaxDegPerSecond)
	local accel = omega * omega * (wantYaw - rig.Yaw) - 2 * spring.Damping * omega * rig.YawVelocity
	rig.YawVelocity = math.clamp(rig.YawVelocity + accel * step, -cap, cap)
	rig.Yaw += rig.YawVelocity * step
	local headCap = math.rad(MOTION.HeadTurnMaxDegPerSecond) * dt
	rig.HeadYaw += math.clamp((wantYaw - rig.HeadYaw) * (1 - math.exp(-MOTION.HeadLeadSharpness * dt)), -headCap, headCap)
	rig.Pitch += (wantPitch - rig.Pitch) * blend
	local glanceStart = rig.GlanceStart
	if glanceStart then
		local crouch = MOTION.GlanceCrouch
		local elapsed = now - glanceStart
		if elapsed >= crouch.Seconds then
			rig.GlanceStart = nil
		else
			stretch *= 1 - (1 - crouch.Stretch) * math.sin(math.pi * elapsed / crouch.Seconds)
		end
	end

	local calm = if asleep then MOTION.SleepBobShare else 1
	local roll, nod
	if rig.Swim then
		roll = math.sin((now + rig.Seed) * TAU * MOTION.HoverHz) * math.rad(MOTION.Swim.RollDeg) * calm
		nod = 0
	else
		roll = math.sin((now + rig.Seed) * TAU * MOTION.RockHz) * math.rad(MOTION.RockDeg) * calm
		nod = math.sin(phase * MOTION.BobHz) * math.rad(MOTION.NodDeg) * calm
	end
	local bodyYaw = rig.Yaw * MOTION.BodyTurnShare
	local driftX, driftZ = 0, 0
	if rig.Hover then
		local wander = (now + rig.Seed) * TAU * MOTION.Drift.Hz
		driftX = MOTION.Drift.Studs * math.sin(wander) * calm
		driftZ = MOTION.Drift.Studs * MOTION.Drift.DepthShare * math.sin(2 * wander) * calm
	end
	local center = CFrame.new(0, rig.CenterY, 0)
	local root = base
		* CFrame.new(driftX, lift, driftZ)
		* CFrame.Angles(0, bodyYaw + spinYaw, 0)
		* CFrame.new(0, 0, -dart)
		* CFrame.Angles(nod, 0, roll)
		* center
		* CFrame.Angles(0, 0, spinRoll)
		* center:Inverse()
	local offsets = rig.Offsets
	if stretch ~= 1 then
		local wide = 1 / math.sqrt(stretch)
		local scaled = rig.Scaled
		for index, offset in rig.Offsets do
			local at = offset.Position
			scaled[index] = offset + (Vector3.new(at.X * wide, at.Y * stretch, at.Z * wide) - at)
		end
		offsets = scaled
	end
	local frames = rig.Frames
	local grounded = rig.Grounded
	for index, offset in offsets do
		frames[index] = if grounded[index] then base * rig.Offsets[index] else root * offset
	end
	local turn = CFrame.identity
	if #rig.Head > 0 then
		local headMax = math.rad(MOTION.HeadMaxDeg)
		-- A hard clamp parked the head on its limit like a neck hitting a stop.
		local headYaw = headMax * math.tanh((rig.HeadYaw - bodyYaw) / headMax)
		rig.Tilt += (math.rad(MOTION.HeadTiltDeg) * headYaw / headMax - rig.Tilt) * blend
		turn = rig.HeadPivot
			* CFrame.Angles(0, headYaw, 0)
			* CFrame.Angles(rig.Pitch - peck + rise, 0, rig.Tilt)
			* rig.HeadPivot:Inverse()
		for _, index in rig.Head do
			frames[index] = root * turn * offsets[index]
		end
	end

	local flick = 0
	if not rig.Swim and not asleep then
		if not rig.FlickStart and now >= rig.FlickAt then
			rig.FlickStart = now
		end
		local start = rig.FlickStart
		if start then
			local elapsed = now - start
			if elapsed >= MOTION.Flick.Seconds then
				rig.FlickStart = nil
				rig.FlickAt = now + rng:NextNumber(MOTION.Flick.EverySeconds[1], MOTION.Flick.EverySeconds[2])
			else
				flick = math.sin(TAU * MOTION.Flick.Hz * elapsed) * math.sin(math.pi * elapsed / MOTION.Flick.Seconds)
			end
		end
	end
	if rig.Swim or flick ~= 0 then
		local joints = rig.Joints
		local limbShare = if rig.BeatKind == "roll" then beats.RollLimbShare else 1
		for _, limb in rig.Limbs do
			local angle
			if rig.Swim then
				angle = math.sin((now + rig.Seed - limb.Lag) * TAU * MOTION.Swim.Hz) * calm * limbShare * limb.SwimRad
			elseif limb.Axis == "Roll" then
				-- A wing swung both ways pushed into the body: on land it only lifts.
				angle = math.abs(flick) * limb.FlickRad
			else
				angle = flick * limb.FlickRad
			end
			local swing = if limb.Axis == "Yaw" then CFrame.Angles(0, angle, 0) else CFrame.Angles(0, 0, angle * limb.Sign)
			local parent = limb.Parent
			local carrier = if parent and joints[parent] then joints[parent] elseif limb.InHead then root * turn else root
			local joint = carrier * limb.Hinge * swing * limb.Hinge:Inverse()
			joints[limb.Index] = joint
			frames[limb.Index] = joint * offsets[limb.Index]
		end
	end
	workspace:BulkMoveTo(rig.Parts, frames, Enum.BulkMoveMode.FireCFrameChanged)

	local closed = asleep or now < rig.BlinkUntil
	if not asleep and now >= rig.BlinkAt then
		rig.BlinkUntil = now + MOTION.BlinkSeconds
		rig.BlinkAt = now + rng:NextNumber(MOTION.BlinkEverySeconds[1], MOTION.BlinkEverySeconds[2])
		closed = true
	end
	for _, eye in rig.Eyes do
		local size = if closed then Vector3.new(eye.Size.X, eye.Size.Y * MOTION.BlinkSquash, eye.Size.Z) else eye.Size
		if eye.Part.Size ~= size then
			eye.Part.Size = size
		end
	end
	for _, shine in rig.Shines do
		local transparency = if closed then 1 else 0
		if shine.Transparency ~= transparency then
			shine.Transparency = transparency
		end
	end

	local twinkle = rig.Twinkle
	if twinkle then
		local count = #rig.Glints
		for index, glint in rig.Glints do
			local phase = ((now + rig.Seed) / twinkle.Seconds + index / count) % 1
			glint.Transparency = if phase < twinkle.OnShare then 1 - math.sin(math.pi * phase / twinkle.OnShare) else 1
		end
	end

	if rig.Rainbow and now >= rig.NextTint then
		rig.NextTint = now + 1 / MOTION.RainbowStepHz
		PetLook.tint(rig.Model, now)
	end
end

local function render(dt: number)
	if dirty or os.clock() - lastResync >= MOTION.ResyncSeconds then
		resync()
	end
	local now = os.clock()
	local from = cameraPosition()
	local points = playerPoints()
	local mine = localRoot()
	local night = WorldFx.isNight()
	for _, rig in rigs do
		-- A bought or upgraded home rises out of the ground: a base taken when the pet was built left it under the floor.
		if (rig.Point.WorldPosition - rig.Base.Position).Magnitude > MOTION.RebaseStuds then
			rig.Base = if rig.Home then streetFacing(rig.Home, rig.Point) else rig.Point.WorldCFrame
			rig.Model:PivotTo(rig.Base)
		end
		if (rig.Base.Position - from).Magnitude <= MOTION.AnimateStuds then
			animate(rig, now, dt, points, mine, night)
		end
	end
end

function PetRenderer.rigs(): { [string]: Rig }
	return rigs
end

function PetRenderer.init()
	ClientTestBus.register("petRigs", function()
		local list = {}
		for key, rig in rigs do
			local position = rig.Model:GetPivot().Position
			table.insert(list, {
				Key = key,
				Uid = rig.Uid,
				Look = rig.Look,
				Parts = #rig.Parts,
				Head = #rig.Head,
				Eyes = #rig.Eyes,
				At = { position.X, position.Y, position.Z },
			})
		end
		return list
	end)
end

function PetRenderer.start()
	local folder = Instance.new("Folder")
	folder.Name = "Pets"
	folder.Parent = workspace
	container = folder
	local runtime = workspace:WaitForChild("Runtime")
	homesFolder = runtime:WaitForChild(HOMES_FOLDER)
	local homes = homesFolder :: Instance
	local function markDirty()
		dirty = true
	end
	table.insert(connections, homes.ChildAdded:Connect(markDirty))
	table.insert(connections, homes.ChildRemoved:Connect(markDirty))
	table.insert(connections, StateController.PublicChanged:Connect(function(_key: string, path: { string | number }?)
		if path == nil or #path == 0 or path[1] == "Slots" or path[1] == "Plot" then
			dirty = true
		end
	end))
	local unobserve = StateController.observeWorld(RESIDENTS_PATH, markDirty)
	table.insert(connections, { Disconnect = unobserve })
	table.insert(connections, RunService.RenderStepped:Connect(render))
end

function PetRenderer.stop()
	for _, connection in connections do
		connection:Disconnect()
	end
	table.clear(connections)
	for key in rigs do
		destroy(key)
	end
	if container then
		container:Destroy()
		container = nil
	end
end

return PetRenderer
