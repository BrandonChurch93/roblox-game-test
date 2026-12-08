--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local Copy = require(Shared.Copy)
local Format = require(Shared.Format)
local Net = require(Shared.Net)
local PetLook = require(Shared.PetLook)
local PlotFrame = require(Shared.PlotFrame)
local Balance = require(Shared.Config.Balance) :: any
local Game = require(Shared.Config.Game) :: any
local PetBuild = require(Shared.Config.PetBuild) :: any
local Pets = require(Shared.Config.Pets) :: any
local Showcase = require(Shared.Config.Showcase) :: any
local Text = require(Shared.Config.Text) :: any
local World = require(Shared.Config.World) :: any
local UI = script.Parent.Parent:WaitForChild("UI")
local Glyph = require(UI.Glyph)
local Make = require(UI.Make)
local Motion = require(UI.Motion)
local Preview = require(UI.Preview)
local Sfx = require(UI.Sfx)
local Theme = require(UI.Theme)
local Vfx = require(UI.Vfx)
local Viewport3D = require(UI.Components.Viewport3D)
local ClientTestBus = require(script.Parent.ClientTestBus)
local HudController = require(script.Parent.HudController)
local InputController = require(script.Parent.InputController)
local MinimapController = require(script.Parent.MinimapController)
local NotificationController = require(script.Parent.NotificationController)
local PetRenderer = require(script.Parent.PetRenderer)
local StateController = require(script.Parent.StateController)
local VehicleController = require(script.Parent.VehicleController)
local WorldFx = require(script.Parent.WorldFx)

local ShowcaseController = {}

type Stand = { Plot: number, Slot: number, Model: Model, Point: Attachment, Facing: Vector3, Row: number }
type Label = { Part: Part, Key: string, Guis: { SurfaceGui }, Stand: Stand, Lift: number, Light: SpotLight }
type Fence = { Model: Model, Bars: { BasePart } }
type Alarm = { Until: number, Slot: number, From: number, Base: Vector3?, Highlight: Highlight?, Sound: Sound?, Beam: BasePart? }
type Arm = Motor6D | AnimationConstraint
type Carried = { Key: string, Look: string, Model: Model?, Glow: Highlight?, Hot: boolean, Lift: number, Tall: number, Marker: BillboardGui?, Arms: { Arm } }
type Alert = { Banner: any, Arrow: Frame, Target: () -> Vector3?, Viewport: any }
type SlotOwner = { Owner: string?, Resident: boolean, Slots: { [string]: any } }

local LOOK = Theme.Showcase
local LABEL = LOOK.Label
local FENCE = LOOK.Fence
local ALARM = LOOK.Alarm
local CARRY = LOOK.Carry
local MALLET = LOOK.Mallet
local FLAG = LOOK.RevengeFlag
local DOTS = LOOK.MapDots
local RULES = Showcase.Rules
local PLAY = Showcase.Play
local TAU = 2 * math.pi
local HANDS = { "RightHand", "LeftHand" }
local SHOWCASE_PREFIX = "showcase_"
local MARKER_PREFIX = "showcase:"
local HOME_FOLDER = "Homes"

local container: Folder? = nil
local stands: { [string]: Stand } = {}
local labels: { [string]: Label } = {}
local fences: { [number]: Fence } = {}
local alarms: { [number]: Alarm } = {}
local carried: { [string]: Carried } = {}
local markers: { [string]: string } = {}
local alert: Alert? = nil
local alertCarrier: string? = nil
local flag: { Model: Model, Parts: { BasePart }, Offsets: { CFrame }, Plot: number }? = nil
local connections: { any } = {}
local running = false
local pending = false
local standsDirty = true
local bonking = false
local lockShown = false
local guideHeld = false
local bonkCalled = false
local ringsHushed = false

local function serverNow(): number
	return StateController.serverNow()
end

local function myKey(): string
	return StateController.localKey()
end

local function homesFolder(): Instance?
	local runtime = workspace:FindFirstChild("Runtime")
	return runtime and runtime:FindFirstChild(HOME_FOLDER)
end

local function characterOf(key: string): Model?
	local userId = tonumber(key)
	local player = userId and Players:GetPlayerByUserId(userId)
	if player then
		return player.Character
	end
	local bodies = workspace:FindFirstChild(Game.Testing.SimBodies)
	local body = bodies and bodies:FindFirstChild(key)
	return if body and body:IsA("Model") then body else nil
end

local function rootOf(key: string): BasePart?
	local character = characterOf(key)
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return if root and root:IsA("BasePart") then root else nil
end

local function ownPlot(): number?
	local plot = StateController.getPublic(myKey(), "Plot")
	return if type(plot) == "number" then plot else nil
end

local function flat(vector: Vector3): Vector3
	return Vector3.new(vector.X, 0, vector.Z)
end

-- The gate's beam and name plate span the opening, so the fence probe passes through anything under a model named in skip.
local function groundAt(x: number, z: number, skip: string?): number
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local ignore: { Instance } = {}
	if container then
		table.insert(ignore, container)
	end
	for _, player in Players:GetPlayers() do
		if player.Character then
			table.insert(ignore, player.Character)
		end
	end
	local probe = Showcase.Life.ProbeStuds
	for _ = 1, Showcase.Life.ProbeTries do
		params.FilterDescendantsInstances = ignore
		local hit = workspace:Raycast(Vector3.new(x, World.GroundY + probe, z), Vector3.new(0, -2 * probe, 0), params)
		if not hit then
			break
		end
		local parent = hit.Instance.Parent
		if not (skip and parent and parent.Name == skip) then
			return hit.Position.Y
		end
		table.insert(ignore, parent)
	end
	return World.GroundY
end

-- Who holds each plot's stands: players from public state, residents from the world.
local function slotOwners(): { [number]: SlotOwner }
	local owners: { [number]: SlotOwner } = {}
	for key, entry in StateController.allPublic() do
		if type(entry.Plot) == "number" then
			owners[entry.Plot] = { Owner = key, Resident = false, Slots = if type(entry.Slots) == "table" then entry.Slots else {} }
		end
	end
	local residents = StateController.getWorld("Residents")
	if type(residents) == "table" then
		for plotKey, resident in residents do
			local plot = tonumber(plotKey)
			if plot and type(resident) == "table" and not owners[plot] then
				owners[plot] = { Owner = nil, Resident = true, Slots = if type(resident.Slots) == "table" then resident.Slots else {} }
			end
		end
	end
	return owners
end

local function scanStands()
	standsDirty = false
	table.clear(stands)
	local folder = homesFolder()
	if not folder then
		return
	end
	for _, home in folder:GetChildren() do
		local plot = tonumber(string.match(home.Name, "^Plot(%d+)$") or "")
		if plot and home:IsA("Model") then
			local look = -home:GetPivot().LookVector
			local facing = flat(look)
			facing = if facing.Magnitude > 1e-3 then facing.Unit else Vector3.zAxis
			local found: { Stand } = {}
			for _, item in home:GetDescendants() do
				local slot = item:GetAttribute("Slot")
				if item.Name == "Stand" and item:IsA("Model") and type(slot) == "number" then
					local point = item:FindFirstChild("PetPoint", true)
					if point and point:IsA("Attachment") then
						local stand: Stand = { Plot = plot, Slot = slot, Model = item, Point = point, Facing = facing, Row = 0 }
						stands[`{plot}_{slot}`] = stand
						table.insert(found, stand)
					end
				end
			end
			table.sort(found, function(a, b)
				return a.Point.WorldPosition:Dot(facing) > b.Point.WorldPosition:Dot(facing)
			end)
			local row, rowDepth = 0, nil
			for _, stand in found do
				local depth = stand.Point.WorldPosition:Dot(facing)
				if rowDepth and rowDepth - depth > LABEL.RowToleranceStuds then
					row += 1
				end
				if not rowDepth or rowDepth - depth > LABEL.RowToleranceStuds then
					rowDepth = depth
				end
				stand.Row = row
			end
		end
	end
end

local function safeUntil(plot: number, slot: number): number
	local value = StateController.getWorld({ "Showcase", tostring(plot), "Safe", tostring(slot) })
	return if type(value) == "number" then value else 0
end

-- A fixed size text line: long names shrink to fit instead of being cut, short ones keep the full size.
local function fitLine(text: string, style: any, px: number, width: number, order: number, parent: Instance): TextLabel
	local label = Make.label(text, style, {
		AutomaticSize = Enum.AutomaticSize.None,
		Size = UDim2.fromOffset(width, px),
		TextScaled = true,
		TextXAlignment = Enum.TextXAlignment.Center,
		LayoutOrder = order,
	}, parent)
	Make.new("UITextSizeConstraint", { MaxTextSize = px }, label)
	return label
end

-- One face of a stand label: name and lock on top, the rarity bar and its name, then the income.
local function labelFace(part: Part, face: Enum.NormalId, pet: any, locked: boolean): SurfaceGui
	local row = Pets.ById[pet.Id]
	local gui = Make.new("SurfaceGui", {
		Name = "Label" .. face.Name,
		Face = face,
		SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud,
		PixelsPerStud = LABEL.PixelsPerStud,
		LightInfluence = 0,
		MaxDistance = LABEL.MaxDistanceStuds,
		ResetOnSpawn = false,
	}, part) :: SurfaceGui
	local panel = Make.fill(LABEL.Fill, {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = LABEL.FillTransparency,
	}, gui)
	Make.corner(panel, LABEL.Corner)
	Make.padding(panel, LABEL.PadPx)
	Make.list(panel, "V", LABEL.GapPx, { HorizontalAlignment = Enum.HorizontalAlignment.Center, VerticalAlignment = Enum.VerticalAlignment.Center })
	local inner = LABEL.WidthStuds * LABEL.PixelsPerStud - 2 * LABEL.PadPx
	local top = Make.frame({ Size = UDim2.fromOffset(inner, LABEL.NamePx), LayoutOrder = 1 }, panel)
	Make.list(top, "H", LABEL.GapPx, { HorizontalAlignment = Enum.HorizontalAlignment.Center, VerticalAlignment = Enum.VerticalAlignment.Center })
	local lockWidth = if locked then LABEL.LockPx + LABEL.GapPx else 0
	fitLine(row.Name, { Font = "Heading", Text = "TextOnDark", On = LABEL.Fill }, LABEL.NamePx, inner - lockWidth, 1, top)
	if locked then
		local lock = Glyph.new("lock", LABEL.LockPx, Theme.text(LABEL.Lock, LABEL.Fill))
		lock.Name = "Lock"
		lock.LayoutOrder = 2
		lock.Parent = top
	end
	local line = Make.frame({ AutomaticSize = Enum.AutomaticSize.XY, LayoutOrder = 2 }, panel)
	Make.list(line, "H", LABEL.GapPx, { HorizontalAlignment = Enum.HorizontalAlignment.Center, VerticalAlignment = Enum.VerticalAlignment.Center })
	local bar = Make.new("Frame", {
		Name = "RarityBar",
		BackgroundColor3 = Theme.rarityFill(row.Rarity),
		BorderSizePixel = 0,
		Size = UDim2.fromOffset(LABEL.BarPx[1], LABEL.BarPx[2]),
		LayoutOrder = 1,
	}, line)
	Make.corner(bar, "Full")
	Make.label(row.Rarity, { Font = "Heading", Color = Theme.rarityNameOnDark(row.Rarity, LABEL.Fill) }, { TextSize = LABEL.LinePx, LayoutOrder = 2 }, line)
	if type(pet.Income) == "number" then
		fitLine(Format.cashRate(pet.Income), { Font = "Numbers", Text = LABEL.Income, On = LABEL.Fill }, LABEL.LinePx, inner, 3, panel)
	end
	return gui
end

local function dropLabel(key: string)
	local label = labels[key]
	if label then
		label.Part:Destroy()
		labels[key] = nil
	end
end

local function petHeight(pet: any): number
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local folder = assets and assets:FindFirstChild(PetBuild.Folder)
	local model = folder and folder:FindFirstChild(pet.Id)
	local height = (model and model:GetAttribute("Height") :: number?) or PetBuild.HeightStuds
	local ok, size = pcall(PetLook.scale, pet.Size or "Regular")
	return height * (if ok then size else 1) * (PetBuild.SlotScale.showcase or 1)
end

local function standPet(owners: { [number]: SlotOwner }, stand: Stand): any?
	local owner = owners[stand.Plot]
	local pet = owner and owner.Slots[SHOWCASE_PREFIX .. stand.Slot]
	if pet and type(pet) == "table" and Pets.ById[pet.Id] and stand.Point.Parent then
		return pet
	end
	return nil
end

local function ownLift(pet: any): number
	return petHeight(pet) + LABEL.ClearStuds + LABEL.HeightStuds / 2
end

-- Each label sits over its own pet and only rises to clear a label in a nearer row that it would overlap side to side (one height per row floated short pets' labels far up, G10.9 round 2).
local function standFloors(owners: { [number]: SlotOwner }): { [string]: number }
	type Entry = { Key: string, Stand: Stand, Own: number, Lat: number, Top: number }
	local byPlot: { [number]: { Entry } } = {}
	for key, stand in stands do
		local pet = standPet(owners, stand)
		if pet then
			local list = byPlot[stand.Plot] or {}
			byPlot[stand.Plot] = list
			local side = Vector3.yAxis:Cross(stand.Facing)
			table.insert(list, { Key = key, Stand = stand, Own = ownLift(pet), Lat = stand.Point.WorldPosition:Dot(side), Top = 0 })
		end
	end
	local floors: { [string]: number } = {}
	for _, list in byPlot do
		table.sort(list, function(a, b)
			return a.Stand.Row < b.Stand.Row
		end)
		for index, entry in list do
			local y = entry.Stand.Point.WorldPosition.Y
			local floor = 0
			for other = 1, index - 1 do
				local front = list[other]
				if front.Stand.Row < entry.Stand.Row and math.abs(front.Lat - entry.Lat) < LABEL.WidthStuds + LABEL.RowGapStuds then
					floor = math.max(floor, front.Top + LABEL.HeightStuds + LABEL.RowGapStuds - y)
				end
			end
			entry.Top = y + math.max(entry.Own, floor)
			floors[entry.Key] = floor
		end
	end
	return floors
end

local function refreshLabels(owners: { [number]: SlotOwner }, now: number)
	local keep: { [string]: boolean } = {}
	local floors = standFloors(owners)
	for key, stand in stands do
		local pet = standPet(owners, stand)
		if pet then
			local locked = pet.NoSnatch ~= nil or safeUntil(stand.Plot, stand.Slot) > now
			local lift = math.max(ownLift(pet), floors[key] or 0)
			local look = `{pet.Uid}|{pet.Id}|{pet.Size}|{pet.Income}|{locked}|{math.round(lift * 100)}`
			local label = labels[key]
			if label and (label.Key ~= look or label.Stand ~= stand) then
				dropLabel(key)
				label = nil
			end
			if not label then
				local at = stand.Point.WorldPosition + Vector3.new(0, lift, 0)
				local part = Instance.new("Part")
				part.Name = `StandLabel{key}`
				part.Size = Vector3.new(LABEL.WidthStuds, LABEL.HeightStuds, 0.05)
				part.CFrame = CFrame.lookAt(at, at + stand.Facing)
				part.Transparency = 1
				part.Anchored = true
				part.CanCollide = false
				part.CanQuery = false
				part.CanTouch = false
				part.CastShadow = false
				local guis = { labelFace(part, Enum.NormalId.Front, pet, locked), labelFace(part, Enum.NormalId.Back, pet, locked) }
				local light = Instance.new("SpotLight")
				light.Face = Enum.NormalId.Bottom
				light.Color = Theme.color(LABEL.Light.Color)
				light.Brightness = LABEL.Light.Brightness
				light.Range = LABEL.Light.RangeStuds
				light.Angle = LABEL.Light.AngleDeg
				light.Shadows = false
				light.Enabled = WorldFx.isNight()
				light.Parent = part
				part.Parent = container
				labels[key] = { Part = part, Key = look, Guis = guis, Stand = stand, Lift = lift, Light = light }
			end
			keep[key] = true
		end
	end
	local night = WorldFx.isNight()
	for key, label in labels do
		if not keep[key] then
			dropLabel(key)
		elseif label.Light.Enabled ~= night then
			label.Light.Enabled = night
		end
	end
end

-- Seen from below, a row further back drops toward eye level, so each row rises until its bottom clears the top of the row in front.
local function liftLabels()
	local camera = workspace.CurrentCamera
	if not camera then
		return
	end
	local eye = camera.CFrame.Position
	local look = camera.CFrame.LookVector
	local byPlot: { [number]: { [number]: { Label } } } = {}
	local lastRow: { [number]: number } = {}
	for _, label in labels do
		local plot = label.Stand.Plot
		local rows = byPlot[plot] or {}
		byPlot[plot] = rows
		local list = rows[label.Stand.Row] or {}
		rows[label.Stand.Row] = list
		table.insert(list, label)
		lastRow[plot] = math.max(lastRow[plot] or 0, label.Stand.Row)
	end
	for plot, rows in byPlot do
		local frontTop: number? = nil
		local frontDepth = 0
		for row = 0, lastRow[plot] do
			local list = rows[row]
			if list then
				local depth = 0
				for _, label in list do
					depth += (label.Stand.Point.WorldPosition - eye):Dot(look)
				end
				depth /= #list
				local need = -math.huge
				if frontTop and frontDepth > 0 and depth > frontDepth then
					need = eye.Y + (frontTop - eye.Y) * depth / frontDepth + LABEL.HeightStuds / 2
				end
				local top = -math.huge
				for _, label in list do
					local rest = label.Stand.Point.WorldPosition.Y + label.Lift
					local center = math.max(rest, math.min(need, rest + LABEL.RiseMaxStuds))
					local part = label.Part
					local shift = center - part.Position.Y
					if math.abs(shift) > 0.01 then
						part.CFrame += Vector3.new(0, shift, 0)
					end
					top = math.max(top, center)
				end
				frontTop = top + LABEL.HeightStuds / 2 + LABEL.RowGapStuds
				frontDepth = depth
			end
		end
	end
end

local function lockedPlots(owners: { [number]: SlotOwner }, now: number): { [number]: boolean }
	local locked: { [number]: boolean } = {}
	for plot, owner in owners do
		if owner.Resident then
			local gate = StateController.getWorld({ "Residents", tostring(plot), "Gate" })
			locked[plot] = type(gate) == "table" and gate.Open == false
		else
			local lock = StateController.getWorld({ "Showcase", tostring(plot), "Lock" })
			locked[plot] = type(lock) == "table" and type(lock.Until) == "number" and lock.Until > now
		end
	end
	return locked
end

-- A coral disc with a padlock in the gate opening, so the street reads "locked" and not "neon trim" (G10.9 round 1).
local function lockPlate(at: CFrame, parent: Instance)
	local plate = FENCE.Plate
	local disc = Instance.new("Part")
	disc.Name = "LockPlate"
	disc.Shape = Enum.PartType.Cylinder
	disc.Size = Vector3.new(FENCE.BarStuds + plate.ProudStuds, plate.Studs, plate.Studs)
	disc.CFrame = at
	disc.Color = Theme.color(plate.Fill)
	disc.Material = Enum.Material.SmoothPlastic
	disc.Anchored = true
	disc.CanCollide = false
	disc.CanQuery = false
	disc.CanTouch = false
	disc.CastShadow = false
	disc.Parent = parent
	Make.new("PointLight", { Color = Theme.color(plate.Fill), Brightness = plate.Light.Brightness, Range = plate.Light.RangeStuds, Shadows = false }, disc)
	for _, face in { Enum.NormalId.Right, Enum.NormalId.Left } do
		local gui = Make.new("SurfaceGui", {
			Name = "Lock" .. face.Name,
			Face = face,
			SizingMode = Enum.SurfaceGuiSizingMode.FixedSize,
			CanvasSize = Vector2.new(plate.Px, plate.Px),
			LightInfluence = 0,
			ResetOnSpawn = false,
		}, disc) :: SurfaceGui
		-- The face is painted unlit too: the lit part went dark red at night and the lock glyph sank into it (G10.9 round 2).
		local face = Make.fill(plate.Fill, {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.new(1, -2 * plate.RingPx, 1, -2 * plate.RingPx),
		}, gui)
		Make.corner(face, "Full")
		Make.new("UIStroke", { Color = Theme.color(plate.Ring), Thickness = plate.RingPx, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, face)
		local glyph = Glyph.new("lock", plate.GlyphPx, Theme.text(plate.Glyph, plate.Fill))
		glyph.AnchorPoint = Vector2.new(0.5, 0.5)
		glyph.Position = UDim2.fromScale(0.5, 0.5)
		glyph.Parent = face
	end
end

-- Laser bars across the gate and the driveway mouth: the two ways into the yard.
local function buildFence(plot: number): Fence
	local row = World.Plots[plot]
	local layout = World.PlotLayout
	local gate = layout.FrontGate
	local half = World.PlotBuild.GateOpeningStuds / 2
	local drive = layout.Driveway
	local spans = { { gate[1] - half, gate[1] + half }, { drive[1], drive[3] } }
	local model = Instance.new("Model")
	model.Name = `GateLock{plot}`
	local bars: { BasePart } = {}
	local color = Theme.color(FENCE.Color)
	local z = FENCE.FrontStuds
	-- Coral Neon pulsed toward Paper bloomed to white (round 2); plain plastic went dull brown at night (round 4). Deep coral Neon pulsing toward coral stays red and glows.
	local function part(size: Vector3, cframe: CFrame, barrier: boolean): Part
		local made = Instance.new("Part")
		made.Size = size
		made.CFrame = cframe
		made.Color = if barrier then color else Theme.color("InkSoft")
		made.Material = if barrier then Enum.Material[FENCE.Material] else Enum.Material.SmoothPlastic
		made.Transparency = if barrier then FENCE.Transparency else 0
		made.Anchored = true
		made.CanCollide = false
		made.CanQuery = false
		made.CanTouch = false
		made.CastShadow = false
		made.Parent = model
		return made
	end
	for _, span in spans do
		local a = PlotFrame.point(row, 0, span[1], z)
		local b = PlotFrame.point(row, 0, span[2], z)
		local ground = groundAt((a.X + b.X) / 2, (a.Z + b.Z) / 2, FENCE.GateModel)
		local along = flat(b - a)
		local length = along.Magnitude
		local direction = along.Unit
		local middle = Vector3.new((a.X + b.X) / 2, ground, (a.Z + b.Z) / 2)
		local frame = CFrame.lookAt(middle, middle + direction)
		for _, height in FENCE.HeightsStuds do
			table.insert(bars, part(Vector3.new(FENCE.BarStuds, FENCE.BarStuds, length), frame * CFrame.new(0, height, 0), true))
		end
		local curtainHeight = FENCE.PostStuds[2]
		local curtain = part(Vector3.new(FENCE.CurtainStuds, curtainHeight, length), frame * CFrame.new(0, curtainHeight / 2, 0), true)
		curtain.Name = "Curtain"
		curtain.Material = Enum.Material.SmoothPlastic
		curtain.Color = Theme.color(FENCE.CurtainColor)
		curtain.Transparency = FENCE.CurtainTransparency
		if span == spans[1] then
			lockPlate(frame * CFrame.new(0, FENCE.Plate.LiftStuds, 0), model)
			continue
		end
		-- Only the driveway mouth needs posts; at the gate they poked out of the pillars as dark strips.
		for _, side in { -1, 1 } do
			local post = FENCE.PostStuds
			part(Vector3.new(post[1], post[2], post[1]), frame * CFrame.new(0, post[2] / 2, side * length / 2), false)
			table.insert(bars, part(Vector3.new(post[1] * 1.1, FENCE.BarStuds * 2, post[1] * 1.1), frame * CFrame.new(0, post[2], side * length / 2), true))
		end
	end
	model.Parent = container
	return { Model = model, Bars = bars }
end

local function refreshFences(locked: { [number]: boolean })
	for plot, on in locked do
		if on and not fences[plot] then
			fences[plot] = buildFence(plot)
			local bar = fences[plot].Bars[1]
			if bar then
				Sfx.play("gate_lock_on", bar)
			end
		elseif not on and fences[plot] then
			local bar = fences[plot].Bars[1]
			if bar then
				Sfx.play("gate_lock_off", bar)
			end
			fences[plot].Model:Destroy()
			fences[plot] = nil
		end
	end
	for plot, fence in fences do
		if locked[plot] == nil then
			fence.Model:Destroy()
			fences[plot] = nil
		end
	end
end

local function standModel(plot: number, slot: number): Model?
	local stand = stands[`{plot}_{slot}`]
	return if stand and stand.Model.Parent then stand.Model else nil
end

local function clearAlarm(plot: number)
	local alarm = alarms[plot]
	if alarm then
		if alarm.Highlight then
			alarm.Highlight:Destroy()
		end
		if alarm.Sound then
			alarm.Sound:Destroy()
		end
		if alarm.Beam then
			alarm.Beam:Destroy()
		end
		alarms[plot] = nil
	end
end

local function refreshAlarms(now: number)
	local world = StateController.getWorld("Showcase")
	local seen: { [number]: boolean } = {}
	if type(world) == "table" then
		for plotKey, entry in world do
			local plot = tonumber(plotKey)
			local alarm = type(entry) == "table" and entry.Alarm
			if plot and type(alarm) == "table" and type(alarm.Until) == "number" and alarm.Until > now then
				seen[plot] = true
				local current = alarms[plot]
				if not current or current.Until ~= alarm.Until or current.Slot ~= alarm.Slot then
					clearAlarm(plot)
					local stand = standModel(plot, alarm.Slot)
					local made: Alarm = { Until = alarm.Until, Slot = alarm.Slot, From = now }
					if stand then
						local highlight = Instance.new("Highlight")
						highlight.Name = "SnatchAlarm"
						highlight.FillColor = Theme.color(ALARM.Color)
						highlight.OutlineColor = Theme.color(ALARM.Color)
						highlight.FillTransparency = ALARM.FillTransparency
						highlight.DepthMode = Enum.HighlightDepthMode.Occluded
						highlight.Adornee = stand
						highlight.Parent = container
						made.Highlight = highlight
						local size = ALARM.BeamStuds
						local base = stand:GetPivot().Position
						local beam = Instance.new("Part")
						beam.Name = "SnatchBeam"
						beam.Shape = Enum.PartType.Cylinder
						beam.Size = Vector3.new(size[2], size[1], size[1])
						beam.CFrame = CFrame.new(base + Vector3.new(0, size[2] / 2, 0)) * CFrame.Angles(0, 0, math.pi / 2)
						-- Neon under bloom lifts a color about one step, so the deeper coral lands on the banner's coral.
						beam.Color = Theme.color(ALARM.BeamColor)
						beam.Material = Enum.Material.Neon
						beam.Transparency = ALARM.BeamTransparency
						beam.Anchored = true
						beam.CanCollide = false
						beam.CanQuery = false
						beam.CanTouch = false
						beam.CastShadow = false
						beam.Parent = container
						made.Beam = beam
						made.Base = base
						local sound = Sfx.make(ALARM.Sound, "Effects", stand.PrimaryPart or stand:FindFirstChildWhichIsA("BasePart", true))
						if sound then
							sound.RollOffMaxDistance = ALARM.SoundRangeStuds
							sound.Looped = true
							sound:Play()
							task.delay(ALARM.SoundSeconds, function()
								sound:Destroy()
							end)
							made.Sound = sound
						end
					end
					alarms[plot] = made
				end
			end
		end
	end
	for plot in alarms do
		if not seen[plot] then
			clearAlarm(plot)
		end
	end
end

local function dropCarried(key: string)
	local entry = carried[key]
	if entry then
		if entry.Model then
			entry.Model:Destroy()
		end
		if entry.Glow then
			entry.Glow:Destroy()
		end
		if entry.Marker then
			entry.Marker:Destroy()
		end
		for _, arm in entry.Arms do
			arm.Transform = CFrame.identity
		end
		carried[key] = nil
	end
end

-- A paw disc over the carried pet, so a carrier stands out down the street. Not on top: an on-top billboard did not show in captures (G10.9 round 2).
local function carrierMarker(character: Model, petStuds: number, petName: string?): BillboardGui?
	local head = character:FindFirstChild("Head")
	if not head or not head:IsA("BasePart") then
		return nil
	end
	local look = CARRY.Marker
	local lift = head.Size.Y / 2 + CARRY.AboveHeadStuds + petStuds + look.LiftStuds
	local nameTall = if petName then look.NamePx + look.GapPx else 0
	local board = Make.new("BillboardGui", {
		Name = "CarrierMarker",
		Adornee = head,
		Size = UDim2.fromOffset(if petName then look.NameWidthPx else look.Px, look.Px + nameTall),
		-- The disc sits on the pet; the name hangs above it so it never covers the pet.
		SizeOffset = Vector2.new(0, (nameTall / 2) / (look.Px + nameTall)),
		StudsOffsetWorldSpace = Vector3.new(0, lift, 0),
		AlwaysOnTop = false,
		LightInfluence = 0,
		MaxDistance = look.RangeStuds,
		ResetOnSpawn = false,
	}, container) :: BillboardGui
	if petName then
		local pill = Make.fill(look.NameFill, {
			Name = "Name",
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.fromScale(0.5, 0),
			Size = UDim2.fromOffset(0, look.NamePx),
			AutomaticSize = Enum.AutomaticSize.X,
		}, board)
		Make.corner(pill, "Full")
		Make.padding(pill, Theme.Space.M, 0)
		Make.label(petName, { Size = "Body", Font = "Display", Text = Theme.textOnRole(look.NameFill), On = look.NameFill }, {
			Size = UDim2.fromScale(0, 1),
			AutomaticSize = Enum.AutomaticSize.X,
			TextXAlignment = Enum.TextXAlignment.Center,
		}, pill)
	end
	local disc = Make.fill(look.Fill, {
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.fromScale(0.5, 1),
		Size = UDim2.fromOffset(look.Px, look.Px),
	}, board)
	Make.corner(disc, "Full")
	local glyph = Glyph.new("paw", look.GlyphPx, Theme.text(look.Glyph, look.Fill))
	glyph.AnchorPoint = Vector2.new(0.5, 0.5)
	glyph.Position = UDim2.fromScale(0.5, 0.5)
	glyph.Parent = disc
	return board
end

-- The shoulders that hold the pet up; holdArms poses them every frame while the carry lasts.
local function carryArms(character: Model): { Arm }
	local arms: { Arm } = {}
	for _, path in { { "RightUpperArm", "RightShoulder" }, { "LeftUpperArm", "LeftShoulder" } } do
		local limb = character:FindFirstChild(path[1])
		local joint = limb and limb:FindFirstChild(path[2])
		if joint and (joint:IsA("Motor6D") or joint:IsA("AnimationConstraint")) then
			table.insert(arms, joint)
		end
	end
	return arms
end

-- Runs after the Animator each frame: current rigs use AnimationConstraint joints whose C0 is read only, and the walk animation rewrites Transform every step (G10.9 round 2).
local function holdArms()
	local up = CFrame.Angles(math.rad(CARRY.ArmsUpDeg), 0, 0)
	for _, entry in carried do
		for _, arm in entry.Arms do
			arm.Transform = up
		end
	end
end

local function glowFor(character: Model, role: string): Highlight
	local glow = Instance.new("Highlight")
	glow.Name = "CarrierGlow"
	glow.FillColor = Theme.color(role)
	glow.OutlineColor = Theme.color(role)
	glow.FillTransparency = CARRY.GlowFill
	glow.OutlineTransparency = CARRY.GlowOutline
	glow.DepthMode = Enum.HighlightDepthMode.Occluded
	glow.Adornee = character
	glow.Parent = container
	return glow
end

local function refreshCarried(now: number)
	local keep: { [string]: boolean } = {}
	for key, entry in StateController.allPublic() do
		local carrying = entry.Carrying
		local hot = type(entry.HotUntil) == "number" and entry.HotUntil > now
		local character = characterOf(key)
		if character and (type(carrying) == "table" or hot) then
			local look = if type(carrying) == "table" then `{carrying.Id}|{carrying.Finish}|{carrying.Size}` else "hot"
			local current = carried[key]
			if current and (current.Look ~= look or (current.Glow and current.Glow.Adornee ~= character)) then
				dropCarried(key)
				current = nil
			end
			if not current then
				local made: Carried = { Key = key, Look = look, Hot = type(carrying) ~= "table", Lift = 0, Tall = 0, Arms = {} }
				if type(carrying) == "table" then
					local model = Preview.pet(carrying.Id, carrying.Finish, carrying.Size)
					local tall = 0
					if model then
						model:ScaleTo(model:GetScale() * CARRY.Scale)
						local bottom, top = math.huge, -math.huge
						for _, item in model:GetDescendants() do
							if item:IsA("BasePart") then
								item.Anchored = true
								item.CanCollide = false
								item.CanQuery = false
								item.CanTouch = false
								if item.Transparency < 1 then
									bottom = math.min(bottom, item.Position.Y - item.Size.Y / 2)
									top = math.max(top, item.Position.Y + item.Size.Y / 2)
								end
							end
						end
						-- The bounding box counts hidden rig parts, so the pet rests on its visible bottom instead (p10 carrier, a seal floated a body length up).
						made.Lift = if bottom < math.huge then model:GetPivot().Position.Y - bottom else 0
						tall = if top > bottom then top - bottom else 0
						model.Name = `Carried{key}`
						-- Its own outline: against a house front the brown pet melted into the wall behind it (G10.9 round 4).
						Make.new("Highlight", {
							Name = "CarriedOutline",
							FillTransparency = 1,
							OutlineColor = Theme.color(CARRY.Glow),
							OutlineTransparency = CARRY.GlowOutline,
							DepthMode = Enum.HighlightDepthMode.Occluded,
						}, model)
						model.Parent = container
						made.Model = model
					end
					made.Tall = tall
					local row = Pets.ById[carrying.Id]
					local name = if row then row.Name else nil
					if name and carrying.Owner == tonumber(myKey()) then
						name = Copy.named(Text.Showcase.CarriedYours, { pet = name })
					end
					made.Marker = carrierMarker(character, tall, name)
					made.Arms = carryArms(character)
				end
				made.Glow = glowFor(character, if made.Hot then CARRY.HotGlow else CARRY.Glow)
				carried[key] = made
			end
			keep[key] = true
		end
	end
	for key in carried do
		if not keep[key] then
			dropCarried(key)
		end
	end
end

local function followCarried(now: number)
	local reduced = Motion.isReduced()
	for key, entry in carried do
		local model = entry.Model
		local character = characterOf(key)
		local head = character and character:FindFirstChild("Head")
		if model and head and head:IsA("BasePart") then
			local bob = if reduced then 0 else math.sin(now * TAU * CARRY.BobHz) * CARRY.BobStuds
			local spin = if reduced then 0 else math.rad(now * CARRY.SpinDegPerSecond)
			local rest = head.Position.Y + head.Size.Y / 2 + CARRY.AboveHeadStuds
			-- On the raised hands when there are any: over the head the pet floated a stud clear of them (G10.9 round 2).
			if #entry.Arms > 0 and character then
				local top = -math.huge
				for _, name in HANDS do
					local hand = character:FindFirstChild(name)
					if hand and hand:IsA("BasePart") then
						top = math.max(top, hand.Position.Y + hand.Size.Y / 2)
					end
				end
				if top > -math.huge then
					rest = top + CARRY.OnHandsStuds
				end
			end
			local at = Vector3.new(head.Position.X, rest + entry.Lift + bob, head.Position.Z)
			model:PivotTo(CFrame.new(at) * CFrame.Angles(0, spin, 0))
			if entry.Marker then
				entry.Marker.StudsOffsetWorldSpace = Vector3.new(0, rest + entry.Tall + CARRY.Marker.LiftStuds - head.Position.Y, 0)
			end
		end
	end
end

local function clearAlert()
	local current = alert
	if current then
		alert = nil
		alertCarrier = nil
		if current.Viewport then
			current.Viewport:Destroy()
		end
		if NotificationController.current() == current.Banner then
			NotificationController.clearBanner()
		end
	end
	HudController.setSnatchTarget(nil)
end

local function showAlert(text: string, petId: string, finish: string?, size: string?, seconds: number, target: () -> Vector3?)
	clearAlert()
	local banner = NotificationController.banner(text, "alert", seconds, false)
	local root = banner.Instance
	local picture = LOOK.AlertPicturePx
	local viewport = Viewport3D.new({ Model = Preview.pet(petId, finish, size), Size = UDim2.fromOffset(picture, picture), Turning = false, Parent = root })
	viewport.Instance.LayoutOrder = 0
	local arrow = Glyph.new("arrow_up", LOOK.AlertArrowPx, Theme.textOn(ALARM.Color))
	arrow.Name = "Arrow"
	arrow.LayoutOrder = 3
	arrow.Parent = root
	alert = { Banner = banner, Arrow = arrow, Target = target, Viewport = viewport }
end

local function alertsOn(): boolean
	return StateController.get({ "Settings", "SnatchAlerts" }) ~= false
end

local function pointAlert()
	local current = alert
	if not current then
		return
	end
	if not current.Banner.Instance.Parent then
		alert = nil
		HudController.setSnatchTarget(nil)
		return
	end
	local target = current.Target()
	local camera = workspace.CurrentCamera
	if not target or not camera then
		current.Arrow.Visible = false
		return
	end
	-- In view, the stand's beam or the thief's glow already shows where; an arrow pointing "up" at it read as nonsense.
	local _, onScreen = camera:WorldToViewportPoint(target)
	current.Arrow.Visible = not onScreen
	local offset = flat(target - camera.CFrame.Position)
	local forward = flat(camera.CFrame.LookVector)
	local right = flat(camera.CFrame.RightVector)
	if offset.Magnitude > 1e-3 and forward.Magnitude > 1e-3 then
		current.Arrow.Rotation = math.deg(math.atan2(offset:Dot(right.Unit), offset:Dot(forward.Unit)))
	end
	HudController.setSnatchTarget(target)
end

local function refreshOwnerAlert()
	local mine = tonumber(myKey())
	local carrier: string? = nil
	local carrying: any = nil
	for key, entry in StateController.allPublic() do
		if type(entry.Carrying) == "table" and entry.Carrying.Owner == mine and key ~= myKey() then
			carrier, carrying = key, entry.Carrying
			break
		end
	end
	if carrier and carrier ~= alertCarrier and alertsOn() then
		local row = Pets.ById[carrying.Id]
		local text = Copy.named(Text.Showcase.Alert, { pet = if row then row.Name else carrying.Id })
		local key = carrier :: string
		showAlert(text, carrying.Id, carrying.Finish, carrying.Size, 0, function()
			local root = rootOf(key)
			return if root then root.Position else nil
		end)
		alertCarrier = carrier
	elseif not carrier and alertCarrier then
		clearAlert()
	end
end

local function onSnatchAlarm(plot: number, slot: number, _snatcherId: number, petId: string)
	if not alertsOn() or alertCarrier then
		return
	end
	local row = Pets.ById[petId]
	local text = Copy.named(Text.Showcase.Snatching, { pet = if row then row.Name else petId })
	showAlert(text, petId, nil, nil, LOOK.AlertSeconds, function()
		local stand = stands[`{plot}_{slot}`]
		return if stand and stand.Point.Parent then stand.Point.WorldPosition else nil
	end)
end

local function buildFlag(plot: number)
	local row = World.Plots[plot]
	local gate = World.PlotLayout.FrontGate
	local base = PlotFrame.point(row, 0, gate[1], gate[2])
	local ground = groundAt(base.X, base.Z)
	local model = Instance.new("Model")
	model.Name = "RevengeFlag"
	local parts: { BasePart } = {}
	local offsets: { CFrame } = {}
	local function add(size: Vector3, offset: CFrame, role: string, neon: boolean)
		local part = Instance.new("Part")
		part.Size = size
		part.Color = Theme.color(role)
		part.Material = if neon then Enum.Material.Neon else Enum.Material.SmoothPlastic
		part.Anchored = true
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.CastShadow = false
		part.Parent = model
		table.insert(parts, part)
		table.insert(offsets, offset)
	end
	local pole, cloth = FLAG.PoleStuds, FLAG.FlagStuds
	add(Vector3.new(pole[1], pole[2], pole[1]), CFrame.new(0, pole[2] / 2, 0), FLAG.Pole, false)
	add(Vector3.new(cloth[1], cloth[2], cloth[3]), CFrame.new(cloth[1] / 2 + pole[1] / 2, pole[2] - cloth[2] / 2, 0), FLAG.Flag, true)
	model.Parent = container
	local facing = PlotFrame.cframe(row, 0).LookVector
	local origin = CFrame.lookAt(Vector3.new(base.X, ground + FLAG.LiftStuds, base.Z), Vector3.new(base.X, ground + FLAG.LiftStuds, base.Z) - facing)
	flag = { Model = model, Parts = parts, Offsets = { origin * offsets[1], origin * offsets[2] }, Plot = plot }
end

local function refreshRevenge(now: number)
	local mark = StateController.get({ "Session", "Revenge" })
	local plot = type(mark) == "table" and type(mark.Until) == "number" and mark.Until > now and mark.Plot or nil
	if flag and flag.Plot ~= plot then
		flag.Model:Destroy()
		flag = nil
	end
	if type(plot) == "number" and not flag then
		buildFlag(plot)
	end
end

local function waveFlag(now: number)
	local current = flag
	if not current then
		return
	end
	local reduced = Motion.isReduced()
	local bob = if reduced then 0 else math.sin(now * TAU * FLAG.BobHz) * FLAG.BobStuds
	local wave = if reduced then 0 else math.sin(now * TAU * FLAG.WaveHz) * FLAG.WaveDeg
	local pole = current.Offsets[1]
	local cloth = current.Offsets[2]
	local lift = CFrame.new(0, bob, 0)
	local hinge = pole * CFrame.new(FLAG.PoleStuds[1] / 2, 0, 0)
	local swung = hinge * CFrame.Angles(0, math.rad(wave), 0) * hinge:Inverse() * cloth
	workspace:BulkMoveTo(current.Parts, { lift * pole, lift * swung }, Enum.BulkMoveMode.FireCFrameChanged)
end

local function setMarker(id: string, look: any?, x: number?, z: number?)
	local full = MARKER_PREFIX .. id
	if not look or not x or not z then
		if markers[full] then
			markers[full] = nil
			MinimapController.setMarker(full, nil)
		end
		return
	end
	local key = `{look.Glyph}|{math.floor(x / 4)}|{math.floor(z / 4)}`
	if markers[full] ~= key then
		markers[full] = key
		MinimapController.setMarker(full, { Glyph = look.Glyph, Fill = look.Fill, At = Vector2.new(x, z) })
	end
end

local function refreshMarkers(now: number)
	local wanted: { [string]: boolean } = {}
	local mine = tonumber(myKey())
	for key, entry in StateController.allPublic() do
		local carrying = entry.Carrying
		local hot = type(entry.HotUntil) == "number" and entry.HotUntil > now
		local look = nil
		if type(carrying) == "table" and (carrying.Owner == mine or carrying.Shown) and key ~= myKey() then
			look = DOTS.Carrier
		elseif hot and key ~= myKey() then
			look = DOTS.HotEgg
		end
		local root = look and rootOf(key)
		if look and root then
			wanted["carrier" .. key] = true
			setMarker("carrier" .. key, look, root.Position.X, root.Position.Z)
		end
	end
	local golden = StateController.getWorld("GoldenNests")
	local unlocked = StateController.get("UnlockedDistricts") or {}
	if type(golden) == "table" then
		for nestKey, nest in golden do
			if type(nest) == "table" and (nest.District == nil or unlocked[nest.District] == true) then
				wanted["golden" .. nestKey] = true
				setMarker("golden" .. nestKey, DOTS.Golden, nest.X, nest.Z)
			end
		end
	end
	local mark = StateController.get({ "Session", "Revenge" })
	if type(mark) == "table" and type(mark.Plot) == "number" and type(mark.Until) == "number" and mark.Until > now then
		local row = World.Plots[mark.Plot]
		if row then
			wanted.revenge = true
			setMarker("revenge", DOTS.Revenge, row.Center[1], row.Center[2])
		end
	end
	for full in markers do
		local id = string.sub(full, #MARKER_PREFIX + 1)
		if not wanted[id] then
			setMarker(id, nil)
		end
	end
end

local function onOwnPlot(): boolean
	local plot = ownPlot()
	local row = plot and World.Plots[plot]
	local character = Players.LocalPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not row or not root or not root:IsA("BasePart") then
		return false
	end
	local x, z = PlotFrame.toLocal(row, root.Position.X, root.Position.Z)
	return math.abs(x) <= row.Width / 2 and z >= 0 and z <= row.Depth
end

-- While your pet is in danger your other pets' rarity rings step back: an idle Mythic ring outshone the alarm (G10.9 round 4).
local function hushRings(on: boolean)
	local mine = myKey()
	for _, rig in PetRenderer.rigs() do
		if rig.Owner == mine then
			for _, part in rig.Parts do
				if part:GetAttribute("Fx") == "Ring" then
					part.LocalTransparencyModifier = if on then ALARM.RingHush else 0
				end
			end
		end
	end
end

local function refresh()
	local now = serverNow()
	if standsDirty then
		scanStands()
	end
	local owners = slotOwners()
	refreshLabels(owners, now)
	refreshFences(lockedPlots(owners, now))
	refreshAlarms(now)
	refreshCarried(now)
	refreshOwnerAlert()
	refreshRevenge(now)
	refreshMarkers(now)
	local busy = alert ~= nil or type(StateController.getPublic(myKey(), "Carrying")) == "table"
	if busy ~= guideHeld then
		guideHeld = busy
		HudController.holdGuide("showcase", busy)
	end
	local chase = alertCarrier ~= nil
	if chase ~= bonkCalled then
		bonkCalled = chase
		HudController.setQuickAlert("Bonk", chase)
	end
	local home = ownPlot()
	local hush = chase or (home ~= nil and alarms[home] ~= nil)
	if hush or hush ~= ringsHushed then
		ringsHushed = hush
		hushRings(hush)
	end
	local showLock = onOwnPlot() and not VehicleController.isDriving()
	if showLock ~= lockShown then
		lockShown = showLock
		HudController.setQuickShown("GateLock", showLock)
	end
end

local function mallet(character: Model): (Model?, Weld?)
	local hand = character:FindFirstChild("RightHand")
	if not hand or not hand:IsA("BasePart") then
		return nil
	end
	local model = Instance.new("Model")
	model.Name = "Bonker"
	local handleSize = Vector3.new(MALLET.HandleStuds[1], MALLET.HandleStuds[2], MALLET.HandleStuds[3])
	local handle = Instance.new("Part")
	handle.Name = "Handle"
	handle.Size = handleSize
	handle.Color = Theme.color(MALLET.Handle)
	handle.Material = Enum.Material.SmoothPlastic
	handle.Massless = true
	handle.CanCollide = false
	handle.CanQuery = false
	handle.CanTouch = false
	handle.Parent = model
	local head = Instance.new("Part")
	head.Name = "Head"
	head.Shape = Enum.PartType.Cylinder
	head.Size = Vector3.new(MALLET.HeadStuds[1], MALLET.HeadStuds[2], MALLET.HeadStuds[3])
	head.Color = Theme.color(MALLET.Head)
	head.Material = Enum.Material.SmoothPlastic
	head.Massless = true
	head.CanCollide = false
	head.CanQuery = false
	head.CanTouch = false
	head.CFrame = handle.CFrame * CFrame.new(0, handleSize.Y / 2, 0)
	head.Parent = model
	local joint = Instance.new("WeldConstraint")
	joint.Part0 = handle
	joint.Part1 = head
	joint.Parent = handle
	local grip = Instance.new("Weld")
	grip.Part0 = hand
	grip.Part1 = handle
	grip.C1 = CFrame.new(0, -handleSize.Y / 2, 0)
	grip.Parent = handle
	model.Parent = character
	return model, grip
end

local function swing(userId: number)
	local player = Players:GetPlayerByUserId(userId)
	local character = player and player.Character
	if not character then
		return
	end
	local old = character:FindFirstChild("Bonker")
	if old then
		old:Destroy()
	end
	local model, grip = mallet(character)
	if not model or not grip then
		return
	end
	local started = os.clock()
	local total = MALLET.SwingSeconds + MALLET.ReturnSeconds
	local connection: RBXScriptConnection
	connection = RunService.RenderStepped:Connect(function()
		local t = os.clock() - started
		local angle: number
		if t < MALLET.SwingSeconds then
			local share = t / MALLET.SwingSeconds
			angle = MALLET.RestDeg + (MALLET.SwingDeg - MALLET.RestDeg) * share * share
		else
			local share = math.min((t - MALLET.SwingSeconds) / MALLET.ReturnSeconds, 1)
			angle = MALLET.SwingDeg + (MALLET.RestDeg - MALLET.SwingDeg) * share
		end
		grip.C0 = CFrame.Angles(math.rad(-angle), 0, 0)
		if t >= total then
			connection:Disconnect()
			model:Destroy()
		end
	end)
end

local function hitAt(userId: number, target: Vector3?)
	if not target then
		return
	end
	local player = Players:GetPlayerByUserId(userId)
	local character = player and player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local from = if root and root:IsA("BasePart") then root.Position else target
	task.delay(MALLET.SwingSeconds, function()
		Vfx.bonkHit(target, from)
		local anchor = Instance.new("Attachment")
		anchor.WorldPosition = target
		anchor.Parent = workspace.Terrain
		Sfx.play("bonk", anchor)
		task.delay(ALARM.SoundSeconds, function()
			anchor:Destroy()
		end)
	end)
end

local function bonk()
	if bonking or VehicleController.isDriving() then
		return
	end
	bonking = true
	swing(Players.LocalPlayer.UserId)
	task.spawn(function()
		local _, info = Net.request("Bonk")
		bonking = false
		if type(info) == "table" and type(info.ReadyAt) == "number" then
			HudController.setCooldown("Bonk", info.ReadyAt, RULES.BonkCooldownSeconds)
		end
	end)
end

local function goHome()
	task.spawn(function()
		Net.request("GoHome")
	end)
end

local function gateLock()
	task.spawn(function()
		Net.request("GateLock")
	end)
end

-- The nearest stand of someone else's home that holds a pet, inside the snatch reach.
function ShowcaseController.nearestStand(position: Vector3): { Plot: number, Slot: number, Id: string }?
	local mine = ownPlot()
	local owners = slotOwners()
	local best: { Plot: number, Slot: number, Id: string }? = nil
	local bestDistance = PLAY.StandRangeStuds
	for _, stand in stands do
		local owner = owners[stand.Plot]
		local pet = owner and owner.Slots[SHOWCASE_PREFIX .. stand.Slot]
		if stand.Plot ~= mine and type(pet) == "table" and stand.Model.Parent then
			local distance = flat(stand.Model:GetPivot().Position - position).Magnitude
			if distance <= bestDistance then
				best, bestDistance = { Plot = stand.Plot, Slot = stand.Slot, Id = pet.Id }, distance
			end
		end
	end
	return best
end

function ShowcaseController.isCarrying(): boolean
	return StateController.get({ "Session", "Carrying" }) ~= nil
end

function ShowcaseController.init()
	ClientTestBus.register("showcase", function()
		local list = {}
		for key in labels do
			table.insert(list, key)
		end
		table.sort(list)
		local fenced = {}
		for plot in fences do
			table.insert(fenced, plot)
		end
		table.sort(fenced)
		local carriedKeys = {}
		for key, entry in carried do
			table.insert(carriedKeys, { Key = key, Hot = entry.Hot, Model = entry.Model ~= nil })
		end
		local alarmed = {}
		for plot in alarms do
			table.insert(alarmed, plot)
		end
		local count = 0
		for _ in stands do
			count += 1
		end
		return {
			Stands = count,
			Labels = list,
			Fences = fenced,
			Alarms = alarmed,
			Carried = carriedKeys,
			Alert = alert ~= nil,
			AlertCarrier = alertCarrier,
			Flag = if flag then flag.Plot else nil,
			Markers = markers,
		}
	end)
	ClientTestBus.register("showcaseAlert", function(arguments: ClientTestBus.Arguments)
		if arguments.Clear then
			clearAlert()
			return false
		end
		onSnatchAlarm(arguments.Plot, arguments.Slot, 0, arguments.Pet)
		return alert ~= nil
	end)
	ClientTestBus.register("bonkSwing", function()
		swing(Players.LocalPlayer.UserId)
		return true
	end)
end

function ShowcaseController.start()
	local folder = Instance.new("Folder")
	folder.Name = "Showcase"
	folder.Parent = workspace
	container = folder
	-- Changes come in bursts (a snatch writes several paths at once): one refresh on the next frame covers them all.
	local function markDirty()
		if not pending then
			pending = true
			task.defer(function()
				pending = false
				if running then
					refresh()
				end
			end)
		end
	end
	local function markStands()
		standsDirty = true
		markDirty()
	end
	local runtime = workspace:WaitForChild("Runtime")
	local homes = runtime:WaitForChild(HOME_FOLDER)
	table.insert(connections, homes.ChildAdded:Connect(markStands))
	table.insert(connections, homes.ChildRemoved:Connect(markStands))
	table.insert(connections, homes.DescendantAdded:Connect(function(item: Instance)
		if item.Name == "Stand" then
			markStands()
		end
	end))
	table.insert(connections, StateController.PublicChanged:Connect(markDirty))
	for _, path in { "Showcase", "Residents", "GoldenNests" } do
		table.insert(connections, StateController.observeWorld(path, markDirty))
	end
	for _, path in { { "Session", "Revenge" }, { "Session", "Carrying" }, { "UnlockedDistricts" } } do
		table.insert(connections, StateController.observe(path, markDirty))
	end
	table.insert(connections, StateController.observe({ "Session", "GoHomeAt" }, function(at: any)
		if type(at) == "number" then
			HudController.setCooldown("GoHome", at, Balance.GoHomeCooldownSeconds)
		end
	end))
	table.insert(connections, StateController.observe({ "Session", "GateLockReady" }, function(at: any)
		if type(at) == "number" and at > serverNow() then
			HudController.setCooldown("GateLock", at, at - serverNow())
		end
	end))
	table.insert(connections, InputController.on("Bonk", bonk))
	table.insert(connections, InputController.on("GoHome", goHome))
	table.insert(connections, InputController.on("GateLock", gateLock))
	table.insert(connections, Net.listen("SnatchAlarm", onSnatchAlarm))
	table.insert(connections, Net.listen("BonkSwing", function(userId: number, target: Vector3?)
		if userId ~= Players.LocalPlayer.UserId then
			swing(userId)
		end
		hitAt(userId, target)
	end))
	table.insert(connections, Net.listen("Feed", function(key: string, values: { [string]: any }?)
		local text = NotificationController.text(key, values)
		if text then
			HudController.strip():pushNotice(text)
		end
	end))
	table.insert(connections, RunService.RenderStepped:Connect(function()
		local now = os.clock()
		local server = serverNow()
		local beat = if Motion.isReduced() then 0 else math.sin(now * TAU * FENCE.PulseHz) * 0.5 + 0.5
		local barColor = Theme.color(FENCE.Color):Lerp(Theme.color(FENCE.PulseColor), FENCE.PulseShare * beat)
		for _, fence in fences do
			for _, bar in fence.Bars do
				bar.Color = barColor
			end
		end
		for _, alarm in alarms do
			if alarm.Highlight then
				local live = alarm.Until > server
				local wave = if Motion.isReduced() then 1 else math.sin(now * TAU * ALARM.FlashHz) * 0.5 + 0.5
				alarm.Highlight.FillTransparency = if live then ALARM.FillLow + (ALARM.FillTransparency - ALARM.FillLow) * wave else 1
				alarm.Highlight.OutlineTransparency = if live then 0 else 1
			end
			local beam, base = alarm.Beam, alarm.Base
			if beam and base then
				local span = alarm.Until - alarm.From
				local left = if span > 0 then math.clamp((alarm.Until - server) / span, 0, 1) else 1
				local size = ALARM.BeamStuds
				local tall = math.max(size[2] * left, ALARM.BeamMinStuds)
				beam.Size = Vector3.new(tall, size[1], size[1])
				beam.CFrame = CFrame.new(base + Vector3.new(0, tall / 2, 0)) * CFrame.Angles(0, 0, math.pi / 2)
			end
		end
		followCarried(now)
		liftLabels()
		waveFlag(now)
		pointAlert()
	end))
	table.insert(connections, RunService.PreSimulation:Connect(holdArms))
	running = true
	task.spawn(function()
		while running do
			refresh()
			task.wait(LOOK.MapRefreshSeconds)
		end
	end)
end

function ShowcaseController.stop()
	running = false
	for _, connection in connections do
		if type(connection) == "function" then
			connection()
		else
			connection:Disconnect()
		end
	end
	table.clear(connections)
	clearAlert()
	if container then
		container:Destroy()
		container = nil
	end
end

return ShowcaseController
