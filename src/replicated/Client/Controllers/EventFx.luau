--!strict
local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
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
local NotificationController = require(script.Parent.NotificationController)
local StateController = require(script.Parent.StateController)
local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local CityEventRules = require(Shared.CityEventRules)
local Copy = require(Shared.Copy)
local EventProps = require(Shared.EventProps)
local Net = require(Shared.Net)
local Config = Shared:WaitForChild("Config")
local Events = require(Config.Events) :: any
local Pets = require(Config.Pets) :: any
local Races = require(Config.Races) :: any
local Text = require(Config.Text) :: any
local ThemeConfig = require(Config.Theme) :: any
local VfxConfig = require(Config.Vfx) :: any
local World = require(Config.World) :: any

local EventFx = {}

type Faller = { Model: Model, Chute: Model?, Draped: Model?, Landed: boolean, Gone: boolean }
type Streak = { Head: Part, Landed: boolean, Crater: Model? }
type RaccoonView = {
	Id: number,
	Model: Model,
	Foot: number,
	Sack: Part,
	SackAt: CFrame,
	Dust: ParticleEmitter?,
	DustPart: Part,
	Pet: Model?,
	PetId: string?,
	Phase: string?,
	PhaseSince: number,
	Base: CFrame?,
	Starred: boolean,
}
type StorkView = { Model: Model, Wings: { { Part: BasePart, Rest: CFrame, Side: number } }, Rest: { [BasePart]: CFrame }, Honked: boolean }

local WORLD_PATH = { "CityEvent" }
local STASH_PATH = { "RaccoonStash" }
local STASH_TAG = "RaccoonStash"
local MARKER = "event:"
local LOOK = VfxConfig.Events
local RACE_BUILD = World.RaceBuild
local RACE_LIGHTS = ThemeConfig.Race.Lights
local THEME = ThemeConfig.EventFx
local PLAY = Events.Play
local T = Text.Events
local TAU = 2 * math.pi
-- The golden angle: each crate's spent canopy lies a different way round it.
local GOLDEN_TURN = math.pi * (3 - math.sqrt(5))
local PATROL = "patrol"

local connections: { any } = {}
local folder: Folder? = nil
local groundParams = RaycastParams.new()
groundParams.FilterType = Enum.RaycastFilterType.Include
groundParams.FilterDescendantsInstances = { workspace.Terrain, workspace:WaitForChild("World") }
local beacon: Part? = nil
local runKey = ""
local stork: StorkView? = nil
local crates: { [number]: Faller } = {}
local meteors: { [number]: Streak } = {}
local grid: Model? = nil
local gridLit = ""
local gridRoute: string? = nil
local gridPads: { [number]: BasePart } = {}
local gridMarked = ""
local raccoons: { [number]: RaccoonView } = {}
local raccoonSync: { [number]: CFrame } = {}
local markerIds: { [string]: boolean } = {}
local stripKey = ""
local objective = ""
local resultLine = ""
local shakeUntil = 0
local lastRampagePhase: string? = nil
local rampageBar: { Gui: BillboardGui, Fill: Frame, Root: BasePart, Name: TextLabel }? = nil
local chimed: { [string]: boolean } = {}

local function row(): any
	local value = StateController.getWorld(WORLD_PATH)
	return if type(value) == "table" then value else nil
end

local function vector(list: any): Vector3?
	return if type(list) == "table" and type(list[1]) == "number" then Vector3.new(list[1], list[2], list[3]) else nil
end

local function rootPosition(): Vector3?
	local character = Players.LocalPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return if root and root:IsA("BasePart") then root.Position else nil
end

local function flat(a: Vector3, b: Vector3): number
	return Vector2.new(a.X - b.X, a.Z - b.Z).Magnitude
end

local function eventName(id: string): string
	local found = CityEventRules.rowOf(id)
	return if found then found.Name else id
end

local function petName(id: string?): string
	local found = id and Pets.ById[id]
	return if found then found.Name else ""
end

local function number(value: any): string
	return Copy.fillNumber(tonumber(value) or 0)
end

local function color(hex: string): Color3
	return Color3.fromHex(hex)
end

local function piece(name: string, size: Vector3, tint: Color3, parent: Instance, props: { [string]: any }?): Part
	local made = Make.new("Part", {
		Name = name,
		Anchored = true,
		CanCollide = false,
		CanQuery = false,
		CanTouch = false,
		CastShadow = false,
		Material = Enum.Material.SmoothPlastic,
		Color = tint,
		Size = size,
	}, parent)
	for key, value in props or {} do
		(made :: any)[key] = value
	end
	return made
end

local function shakeFrom(at: Vector3?)
	local here = rootPosition()
	if at and here and flat(at, here) <= LOOK.Shake.RangeStuds and not Motion.isReduced() then
		shakeUntil = os.clock() + LOOK.Shake.Seconds
	end
end

--------------------------------------------------------------------------------
-- Markers, beacon and the strip
--------------------------------------------------------------------------------

local function setMarker(id: string, marker: MinimapController.Marker?)
	MinimapController.setMarker(MARKER .. id, marker)
	markerIds[id] = if marker then true else nil
end

local function clearMarkers(keep: { [string]: boolean })
	for id in markerIds do
		if not keep[id] then
			setMarker(id, nil)
		end
	end
end

local function setBeacon(at: Vector3?, fill: string?)
	if not at or not fill then
		if beacon then
			beacon:Destroy()
			beacon = nil
		end
		return
	end
	local look = LOOK.Marker
	if not beacon then
		local anchor = piece("EventBeacon", Vector3.one * 0.2, Theme.color(fill), folder :: Folder, { Transparency = 1, CastShadow = false })
		local base = Make.new("Attachment", { Name = "Base" }, anchor)
		local tip = Make.new("Attachment", { Name = "Tip", Position = Vector3.new(0, look.BeaconHeightStuds, 0) }, anchor)
		Make.new("Beam", {
			Name = "Column",
			Attachment0 = base,
			Attachment1 = tip,
			FaceCamera = true,
			LightEmission = 0,
			LightInfluence = 0,
			Segments = 1,
			Width0 = look.BeaconWidthStuds,
			Width1 = look.BeaconWidthStuds * look.BeaconTipShare,
			Transparency = NumberSequence.new(look.BeaconTransparency, 1),
		}, anchor)
		beacon = anchor
	end
	local anchor = beacon :: Part
	local column = anchor:FindFirstChild("Column") :: Beam
	column.Color = ColorSequence.new(Theme.color(fill))
	local here = rootPosition()
	column.Enabled = not (here and flat(here, at) <= look.HideWithinStuds)
	anchor.CFrame = CFrame.new(at)
end

local function myHolds(): { any }
	local list = {}
	local patrol = StateController.get("Role") == PATROL
	for _, hold in StateController.getWorld(STASH_PATH) or {} do
		if hold.Owner == Players.LocalPlayer.UserId or patrol then
			table.insert(list, hold)
		end
	end
	return list
end

local function stashPoint(): Vector3?
	for _, part in CollectionService:GetTagged(STASH_TAG) do
		if part:IsA("BasePart") then
			return part.Position
		end
	end
	return nil
end

local function isRacer(info: any): boolean
	for _, racer in info.Racers or {} do
		if racer.UserId == Players.LocalPlayer.UserId then
			return true
		end
	end
	return false
end

local function objectiveFor(current: any): string
	for _, hold in myHolds() do
		if hold.Owner == Players.LocalPlayer.UserId then
			return Copy.named(T.Objective.raccoon_stash, { pet = petName(hold.Pet), left = number(math.max(0, hold.Need - hold.Bonks)) })
		end
	end
	if current and current.Phase == "running" then
		local info = current.Info or {}
		local lines = T.Objective
		if current.Id == "egg_rush" then
			return Copy.named(lines.egg_rush, { district = info.Name or "", opened = number(info.Opened), total = number(info.Total) })
		elseif current.Id == "meteor_shower" then
			return Copy.named(lines.meteor_shower, { taken = number(info.Taken), total = number(info.Total) })
		elseif current.Id == "grand_prix" then
			if info.Phase == "racing" then
				return if isRacer(info) then Copy.named(lines.grand_prix_racing, { route = info.Name or "" }) else ""
			end
			local racers = info.Racers or {}
			local slot = 0
			for index, racer in racers do
				if racer.UserId == Players.LocalPlayer.UserId then
					slot = index
				end
			end
			return Copy.named(if slot > 0 then lines.grand_prix_ready else lines.grand_prix, { route = info.Name or "", slot = number(slot), racers = number(#racers) })
		elseif current.Id == "raccoon_raid" then
			return Copy.named(lines.raccoon_raid, { bonked = number(info.Bonked), total = number(info.Total) })
		elseif current.Id == "guardian_rampage" then
			return Copy.named(lines.guardian_rampage, { guardian = info.Guardian or "", bonks = number(info.Bonks), need = number(info.Need) })
		end
	end
	return ""
end

local function refreshStrip(current: any)
	local strip = HudController.strip()
	local key = ""
	local endsAt: number? = nil
	local template: string? = nil
	if current and current.Phase == "warning" then
		key, endsAt, template = `w{current.Id}{current.StartsAt}`, current.StartsAt, T.Strip.Warning
	elseif current and current.Phase == "running" and current.Info and current.Info.Phase == "signup" and type(current.Info.SignupEnds) == "number" then
		-- Through sign up the banner counts to the start: "3:47 left" did not say what ends (loop pass 4, Grand Prix 6).
		key, endsAt, template = `s{current.Id}{current.Info.SignupEnds}`, current.Info.SignupEnds, T.Strip.SignUp
	elseif current and current.Phase == "running" then
		key, endsAt, template = `r{current.Id}{current.EndsAt}`, current.EndsAt, T.Strip.Running
	end
	if key ~= stripKey then
		stripKey = key
		if endsAt and template then
			local name = eventName(current.Id)
			local line = template
			strip:setWarning(endsAt, function(clock: string): string
				return Copy.named(line, { event = name, time = clock })
			end)
		else
			strip:setWarning(nil)
		end
	end
	local text = objectiveFor(current)
	if text ~= objective then
		objective = text
		strip:setObjective(if text ~= "" then text else nil)
	end
	local result = current and current.Phase == "results" and current.Result
	local line = if result then NotificationController.text(result.Key, result.Values) or "" else ""
	if line ~= resultLine then
		resultLine = line
		strip:setResult(if line ~= "" then line else nil)
	end
end

local function refreshMarkers(current: any)
	local keep: { [string]: boolean } = {}
	local live = current and (current.Phase == "warning" or current.Phase == "running")
	local at = if live then vector(current.Marker) else nil
	local id = if live then current.Id else nil
	local showMain = at ~= nil and not (id == "raccoon_raid" and current.Phase == "running")
	if showMain and at and id then
		keep.main = true
		setMarker("main", { Glyph = THEME.Glyph[id], Fill = THEME.Fill[id], At = Vector2.new(at.X, at.Z), RadiusStuds = current.Radius, Name = eventName(id) })
	end
	setBeacon(if showMain then at else nil, if id then THEME.Fill[id] else nil)
	if live and id == "raccoon_raid" and current.Phase == "running" then
		for raccoonId, view in raccoons do
			local frame = raccoonSync[raccoonId]
			if frame and view.Model.Parent then
				local key = `raccoon{raccoonId}`
				keep[key] = true
				setMarker(key, { Glyph = THEME.Glyph.raccoon_raid, Fill = THEME.RaccoonDotFill, At = Vector2.new(frame.X, frame.Z), Name = T.Map.raccoon_raid })
			end
		end
	end
	if live and id == "meteor_shower" and current.Phase == "running" then
		local now = StateController.serverNow()
		for index, meteor in (current.Info or {}).Meteors or {} do
			local to = vector(meteor.To)
			if to and not meteor.Taken and now >= meteor.FallAt then
				local key = `meteor{index}`
				keep[key] = true
				setMarker(key, { Glyph = THEME.Glyph.meteor_shower, Fill = THEME.Fill.meteor_shower, At = Vector2.new(to.X, to.Z), Name = T.Map.meteor_shower })
			end
		end
	end
	if #myHolds() > 0 then
		local stash = stashPoint()
		if stash then
			keep.stash = true
			setMarker("stash", { Glyph = THEME.Glyph.stash, Fill = THEME.Fill.stash, At = Vector2.new(stash.X, stash.Z), Name = T.Map.stash })
		end
	end
	clearMarkers(keep)
end

--------------------------------------------------------------------------------
-- Egg Rush: the Stork Express and its crates
--------------------------------------------------------------------------------

local function buildStork(): StorkView
	local model = EventProps.stork()
	local pivot = model:GetPivot()
	local rest: { [BasePart]: CFrame } = {}
	local wings = {}
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") then
			part.CanQuery = false
			rest[part] = pivot:ToObjectSpace(part.CFrame)
			local side = part:GetAttribute("Side")
			if part.Name == "Wing" or part.Name == "WingTip" then
				local sign = if type(side) == "number" then side else (if rest[part].X > 0 then 1 else -1)
				table.insert(wings, { Part = part, Rest = rest[part], Side = sign })
			end
		end
	end
	model.Parent = folder
	return { Model = model, Wings = wings, Rest = rest, Honked = false }
end

local function renderStork(info: any, now: number, clock: number)
	local center = vector(info.Center)
	local heading = if type(info.Heading) == "table" then Vector3.new(info.Heading[1], 0, info.Heading[2]) else nil
	local flying = center and heading and type(info.StartedAt) == "number" and now >= info.StartedAt and now <= info.StartedAt + info.StorkSeconds
	if not flying or not center or not heading then
		if stork then
			stork.Model:Destroy()
			stork = nil
		end
		return
	end
	local view = stork or buildStork()
	stork = view
	local look = LOOK.Stork
	local at = CityEventRules.storkAt(center, heading, info.StartedAt, now)
	local still = Motion.isReduced()
	local bob = if still then 0 else math.sin(clock * look.BobHz * TAU) * look.BobStuds
	local frame = CFrame.lookAt(at, at + heading) + Vector3.new(0, bob, 0)
	for part, offset in view.Rest do
		part.CFrame = frame * offset
	end
	local flap = if still then 0 else math.sin(clock * look.WingFlapHz * TAU) * math.rad(look.WingFlapDeg)
	local hingeX = look.Body[1] / 2 - 1
	for _, wing in view.Wings do
		local hinge = CFrame.new(wing.Side * hingeX, wing.Rest.Y, 0)
		wing.Part.CFrame = frame * hinge * CFrame.Angles(0, 0, wing.Side * flap) * hinge:Inverse() * wing.Rest
	end
	if not view.Honked then
		view.Honked = true
		Sfx.play("goose_honk", view.Model.PrimaryPart)
	end
end

local function buildFaller(): Faller
	local model = EventProps.crate(nil, false)
	model.Parent = folder
	local chute = EventProps.parachute()
	chute.Parent = folder
	return { Model = model, Chute = chute, Landed = false, Gone = false }
end

local function foldChute(chute: Model)
	local parts = {}
	for _, part in chute:GetDescendants() do
		if part:IsA("BasePart") and part.Transparency < 1 then
			table.insert(parts, part)
		end
	end
	if Motion.isReduced() then
		chute:Destroy()
		return
	end
	for _, part in parts do
		Motion.tween(part, LOOK.Parachute.FoldSeconds, { Transparency = 1 })
	end
	task.delay(LOOK.Parachute.FoldSeconds, function()
		chute:Destroy()
	end)
end

local function renderCrates(info: any, now: number)
	local look = LOOK.Parachute
	local size = LOOK.Crate.SizeStuds
	for index, crate in info.Crates or {} do
		local view = crates[index]
		local from, to = vector(crate.From), vector(crate.To)
		if not (from and to) or now < crate.DropAt then
			continue
		end
		if now >= crate.LandAt + look.LandHoldSeconds then
			if view and not view.Gone then
				view.Gone = true
				view.Model:Destroy()
			end
			continue
		end
		if not view then
			view = buildFaller()
			crates[index] = view
		end
		local faller = view :: Faller
		if faller.Gone then
			continue
		end
		local share = math.clamp((now - crate.DropAt) / math.max(crate.LandAt - crate.DropAt, 1e-3), 0, 1)
		local at = from:Lerp(to, share)
		local sway = CFrame.new()
		if share < 1 and not Motion.isReduced() then
			local phase = (now - crate.DropAt) * look.SwayHz * TAU
			sway = CFrame.Angles(math.sin(phase) * math.rad(look.SwayDeg), 0, math.cos(phase) * math.rad(look.SwayDeg) * 0.6)
		end
		local hang = CFrame.new(at + Vector3.new(0, size, 0)) * sway
		faller.Model:PivotTo(hang * CFrame.new(0, -size, 0))
		if faller.Chute and not faller.Landed then
			faller.Chute:PivotTo(hang)
		end
		if share >= 1 and not faller.Landed then
			faller.Landed = true
			Vfx.puff(to, 6)
			Sfx.play("car_bump", faller.Model.PrimaryPart)
			shakeFrom(to)
			if faller.Chute then
				foldChute(faller.Chute)
				faller.Chute = nil
			end
			local draped = EventProps.drapedChute()
			draped:PivotTo(CFrame.new(to) * CFrame.Angles(0, (index * GOLDEN_TURN) % TAU, 0))
			draped.Parent = folder
			faller.Draped = draped
		end
	end
end

--------------------------------------------------------------------------------
-- Meteor Shower
--------------------------------------------------------------------------------

local function buildStreak(scale: number?): Streak
	local look = LOOK.Meteor
	local grow = scale or 1
	local head = piece("Meteor", Vector3.one * look.HeadStuds * grow, color(look.Head), folder :: Folder, { Shape = Enum.PartType.Ball, Material = Enum.Material.Neon })
	local attachment = Instance.new("Attachment")
	attachment.Parent = head
	local sky = if scale then look.SkyTrail else nil
	if not sky then
		local sparks = Instance.new("ParticleEmitter")
		sparks.Texture = LOOK.SmokeTexture
		sparks.Color = ColorSequence.new(color(look.Trail[1]), color(look.Trail[2]))
		sparks.LightEmission = 1
		-- Unlit, so the night does not dull the trail to tan (loop pass 4, Meteor Shower 5).
		sparks.LightInfluence = 0
		sparks.Size = NumberSequence.new(look.TrailSize[1] * grow, look.TrailSize[2] * grow)
		sparks.Lifetime = NumberRange.new(look.TrailLife[1], look.TrailLife[2])
		sparks.Rate = if Motion.isReduced() then look.TrailRate / 4 else look.TrailRate
		sparks.Speed = NumberRange.new(0)
		sparks.Transparency = NumberSequence.new(0.1, 1)
		sparks.Parent = attachment
	end
	local width = look.StreakWidthStuds * grow * (if sky then sky.WidthShare else 1)
	local top = Instance.new("Attachment")
	top.Position = Vector3.new(0, width / 2, 0)
	top.Parent = head
	local bottom = Instance.new("Attachment")
	bottom.Position = Vector3.new(0, -width / 2, 0)
	bottom.Parent = head
	local streak = Instance.new("Trail")
	streak.Attachment0 = top
	streak.Attachment1 = bottom
	streak.FaceCamera = true
	streak.LightEmission = if sky then sky.Emission else look.StreakEmission
	streak.LightInfluence = 0
	streak.Lifetime = look.StreakSeconds
	if sky then
		local colors = {}
		for index, hex in sky.Colors do
			table.insert(colors, ColorSequenceKeypoint.new((index - 1) / (#sky.Colors - 1), color(hex)))
		end
		local fade = {}
		for _, key in sky.Fade do
			table.insert(fade, NumberSequenceKeypoint.new(key[1], key[2]))
		end
		streak.Color = ColorSequence.new(colors)
		streak.Transparency = NumberSequence.new(fade)
	else
		streak.Color = ColorSequence.new(color(look.Trail[1]), color(look.Trail[2]))
		streak.Transparency = NumberSequence.new(0, 1)
	end
	streak.WidthScale = NumberSequence.new(1, 0.1)
	streak.Parent = head
	if not scale then
		Make.new("PointLight", { Color = color(look.Head), Range = look.LightRange, Brightness = look.LightBrightness, Shadows = false }, head)
	end
	return { Head = head, Landed = false }
end

local function between(range: { number }): number
	return range[1] + (range[2] - range[1]) * math.random()
end

local skyNext = 0
local function renderSky(clock: number)
	local sky = LOOK.Meteor.Sky
	local camera = workspace.CurrentCamera
	if clock < skyNext or Motion.isReduced() or not camera then
		return
	end
	skyNext = clock + sky.EverySeconds * (0.6 + 0.8 * math.random())
	local flat = camera.CFrame.LookVector * Vector3.new(1, 0, 1)
	if flat.Magnitude < 1e-3 then
		return
	end
	local ahead = flat.Unit
	local side = Vector3.new(-ahead.Z, 0, ahead.X)
	local eye = camera.CFrame.Position
	local ground = eye + ahead * between(sky.DistanceStuds) + side * (2 * math.random() - 1) * sky.SpreadStuds
	local from = Vector3.new(ground.X, eye.Y + between(sky.HeightStuds), ground.Z)
	local across = side * (if math.random() < 0.5 then -1 else 1)
	local run = between(sky.RunStuds)
	local to = from + across * run - Vector3.yAxis * run * 0.7
	local view = buildStreak(between(sky.Scale))
	view.Head.CFrame = CFrame.new(from)
	local seconds = between(sky.Seconds)
	Motion.tween(view.Head, seconds, { CFrame = CFrame.new(to) })
	task.delay(seconds, function()
		local emitter = view.Head:FindFirstChildWhichIsA("ParticleEmitter", true)
		if emitter then
			emitter.Enabled = false
		end
		view.Head.Transparency = 1
		task.delay(LOOK.Meteor.TrailLife[2], function()
			view.Head:Destroy()
		end)
	end)
end

local function ring(at: Vector3)
	local look = LOOK.Meteor
	local seconds = PLAY.Meteors.RingSeconds
	local made = piece("Ring", Vector3.new(0.2, look.RingStuds[1], look.RingStuds[1]), color(look.Ring), folder :: Folder, {
		Shape = Enum.PartType.Cylinder,
		Material = Enum.Material.Neon,
		Transparency = look.RingTransparency[1],
		CFrame = CFrame.new(at + Vector3.new(0, 0.15, 0)) * CFrame.Angles(0, 0, math.pi / 2),
	})
	Motion.tween(made, seconds, { Size = Vector3.new(0.2, look.RingStuds[2], look.RingStuds[2]), Transparency = look.RingTransparency[2] })
	task.delay(seconds, function()
		made:Destroy()
	end)
end

local function renderMeteors(info: any, now: number)
	for index, meteor in info.Meteors or {} do
		local from, to = vector(meteor.From), vector(meteor.To)
		local view = meteors[index]
		-- A landed, untaken meteor egg sits in a scorched crater under a beacon: alone on the road it read as nothing (loop pass 1, Meteor Shower 5).
		if view and view.Landed then
			if meteor.Taken and view.Crater then
				view.Crater:Destroy()
				view.Crater = nil
			elseif not meteor.Taken and not view.Crater and to then
				local crater = EventProps.crater()
				crater:PivotTo(CFrame.new(to))
				crater.Parent = folder
				view.Crater = crater
			end
			continue
		end
		if not (from and to) or now < meteor.FallAt then
			continue
		end
		if not view then
			view = buildStreak()
			meteors[index] = view
		end
		local streak = view :: Streak
		local share = math.clamp((now - meteor.FallAt) / math.max(meteor.LandAt - meteor.FallAt, 1e-3), 0, 1)
		streak.Head.CFrame = CFrame.new(from:Lerp(to, share * share))
		if share >= 1 then
			streak.Landed = true
			streak.Head.Transparency = 1
			local emitter = streak.Head:FindFirstChildWhichIsA("ParticleEmitter", true)
			if emitter then
				emitter.Enabled = false
			end
			local light = streak.Head:FindFirstChildOfClass("PointLight")
			if light then
				light.Enabled = false
			end
			task.delay(LOOK.Meteor.TrailLife[2], function()
				streak.Head:Destroy()
			end)
			ring(to)
			Vfx.puff(to, 10)
			Sfx.play("car_land", streak.Head)
			shakeFrom(to)
		end
	end
end

--------------------------------------------------------------------------------
-- Grand Prix: the start grid
--------------------------------------------------------------------------------

local function slotNumber(pad: Part, index: number)
	local look = LOOK.Grid.Pad
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Top
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = look.PixelsPerStud
	gui.Parent = pad
	Make.new("TextLabel", {
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		Text = tostring(index),
		FontFace = Theme.font(look.Font),
		TextSize = look.NumberPx,
		TextColor3 = Theme.color(look.Number),
	}, gui)
end

-- A pennant points down: two right-angled wedge halves meet on its center line.
local function pennant(at: CFrame, tint: Color3, parent: Instance)
	local size = LOOK.Grid.Bunting.PennantStuds
	local half = Vector3.new(size[1], size[2], size[3] / 2)
	for _, side in { 1, -1 } do
		local turn = if side > 0 then CFrame.Angles(math.pi, 0, 0) else CFrame.Angles(0, 0, math.pi)
		piece("Pennant", half, tint, parent, { Shape = Enum.PartType.Wedge, CFrame = at * CFrame.new(0, -size[2] / 2, side * size[3] / 4) * turn })
	end
end

local function flag(base: Vector3, inward: Vector3, facing: Vector3, parent: Instance)
	local look = LOOK.Grid.Flag
	local pole = look.PoleStuds
	piece("FlagPole", Vector3.new(pole[2], pole[1], pole[1]), color(look.Pole), parent, {
		Shape = Enum.PartType.Cylinder,
		CFrame = CFrame.new(base + Vector3.new(0, pole[2] / 2, 0)) * CFrame.Angles(0, 0, math.pi / 2),
	})
	local square = look.SquareStuds
	local dark, light = color(look.Dark), color(look.Light)
	for r = 1, look.Squares[2] do
		for c = 1, look.Squares[1] do
			local at = base + Vector3.new(0, pole[2] - (r - 0.5) * square, 0) + inward * (pole[1] / 2 + (c - 0.5) * square)
			piece("Check", Vector3.new(square, square, 0.1), if (r + c) % 2 == 0 then dark else light, parent, { CFrame = CFrame.lookAt(at, at + facing) })
		end
	end
end

local function bunting(from: Vector3, back: Vector3, spans: number, parent: Instance)
	local look = LOOK.Grid.Bunting
	local post = look.PostStuds
	local up = Vector3.new(0, post[2], 0)
	local count = 0
	for span = 1, spans do
		local a = from + back * ((span - 1) / spans) + up
		local b = from + back * (span / spans) + up
		piece("Post", Vector3.new(post[2], post[1], post[1]), color(look.Post), parent, {
			Shape = Enum.PartType.Cylinder,
			CFrame = CFrame.new(b - up / 2) * CFrame.Angles(0, 0, math.pi / 2),
		})
		piece("String", Vector3.new(look.LineStuds, look.LineStuds, (b - a).Magnitude), color(look.Post), parent, { CFrame = CFrame.lookAt((a + b) / 2, b) })
		for step = 1, look.Pennants do
			count += 1
			local at = a:Lerp(b, (step - 0.5) / look.Pennants)
			pennant(CFrame.lookAt(at, b), color(look.Colors[(count - 1) % #look.Colors + 1]), parent)
		end
	end
end

local function buildGrid(info: any): Model?
	local data = info.Grid
	if type(data) ~= "table" then
		return nil
	end
	local look = LOOK.Grid
	local play = PLAY.GrandPrix
	local ground = Vector3.new(data[1], data[2], data[3])
	local facing = Vector3.new(data[4], 0, data[5]).Unit
	local right = facing:Cross(Vector3.yAxis).Unit
	local model = Instance.new("Model")
	model.Name = "StartGrid"
	local line = color(look.Line)
	local width = play.GridAcrossStuds * look.SlotShare[1]
	local length = play.GridRowStuds * look.SlotShare[2]
	for index = 1, play.MaxRacers do
		local slot = CityEventRules.gridSlot(ground, facing, index)
		local frame = CFrame.lookAt(slot, slot + facing) + Vector3.new(0, World.MarkingThicknessStuds + look.Lift, 0)
		for _, side in { -1, 1 } do
			piece("Side", Vector3.new(look.LineStuds, 0.1, length), line, model, { CFrame = frame * CFrame.new(side * width / 2, 0, 0) })
		end
		piece("Front", Vector3.new(width, 0.1, look.LineStuds), line, model, { CFrame = frame * CFrame.new(0, 0, -length / 2) })
		-- Turned a quarter so the number on its top face reads upright from behind the grid.
		local pad = piece("Pad", Vector3.new(length, 0.04, width), Theme.color(look.Pad.Fill), model, {
			CFrame = frame * CFrame.new(0, -0.04, 0) * CFrame.Angles(0, -math.pi / 2, 0),
			Transparency = look.Pad.Transparency,
		})
		slotNumber(pad, index)
		gridPads[index] = pad
	end
	local rows = math.ceil(play.MaxRacers / play.GridColumns)
	local outer = (play.GridColumns - 1) / 2 * play.GridAcrossStuds + width / 2 + look.OutsideStuds
	local depth = play.GridBackStuds + (rows - 1) * play.GridRowStuds + length / 2
	for _, side in { -1, 1 } do
		local base = ground + right * side * outer
		flag(base, -right * side, facing, model)
		bunting(base, -facing * depth, rows, model)
	end
	model.Parent = folder
	return model
end

-- The course arch's own start lights: red through sign up, then the countdown for everyone watching.
local function archLights(route: string?): { [number]: BasePart }
	local list: { [number]: BasePart } = {}
	if not route then
		return list
	end
	for _, part in CollectionService:GetTagged(RACE_BUILD.LightTag) do
		local index = part:GetAttribute("Index")
		if part:IsA("BasePart") and part:GetAttribute("Route") == route and type(index) == "number" then
			list[index] = part
		end
	end
	return list
end

local function setArchLight(part: BasePart, role: string?)
	local keys = RACE_BUILD.LightRest
	if part:GetAttribute(keys.Color) == nil then
		part:SetAttribute(keys.Color, part.Color)
		part:SetAttribute(keys.Material, part.Material.Name)
	end
	if role then
		part.Color = Theme.color(role)
		part.Material = Enum.Material.Neon
	else
		part.Color = part:GetAttribute(keys.Color) :: Color3
		part.Material = (Enum.Material :: any)[part:GetAttribute(keys.Material)]
	end
end

local function lightGrid(info: any, now: number)
	local lights = archLights(info.Route)
	local count = #lights
	local lit, role: string? = count, LOOK.Grid.Lights.Ready
	if info.Phase == "racing" and type(info.GoAt) == "number" then
		if isRacer(info) then
			-- The racer's own countdown belongs to RaceController.
			lit, role = 0, nil
		elseif now >= info.GoAt then
			role = RACE_LIGHTS.Go
		else
			lit = math.clamp(math.floor((1 - (info.GoAt - now) / Races.CountdownSeconds) * count) + 1, 1, count)
			role = RACE_LIGHTS.Count
		end
	end
	local key = `{count}{lit}{role}`
	if key == gridLit then
		return
	end
	gridLit = key
	gridRoute = info.Route
	for index, part in lights do
		setArchLight(part, if index <= lit then role else nil)
	end
end

local function markGrid(info: any)
	local racers = info.Racers or {}
	local mine = 0
	for index, racer in racers do
		if racer.UserId == Players.LocalPlayer.UserId then
			mine = index
		end
	end
	local key = `{mine}:{#racers}`
	if key == gridMarked then
		return
	end
	gridMarked = key
	local pad = LOOK.Grid.Pad
	for index, part in gridPads do
		part.Color = Theme.color(if index == mine then pad.Mine else pad.Fill)
		part.Transparency = if index <= #racers then pad.Transparency else pad.OpenTransparency
	end
end

local function dropGrid()
	if grid then
		grid:Destroy()
		grid = nil
	end
	gridPads = {}
	gridMarked = ""
	if gridLit ~= "" then
		for _, part in archLights(gridRoute) do
			setArchLight(part, nil)
		end
	end
	gridLit = ""
	gridRoute = nil
end

local function renderGrid(info: any, now: number)
	local keep = info.Phase == "signup" or (info.Phase == "racing" and type(info.GoAt) == "number" and now < info.GoAt + LOOK.Grid.KeepAfterGoSeconds)
	if keep and not grid then
		grid = buildGrid(info)
	elseif not keep and grid then
		dropGrid()
	end
	if grid then
		lightGrid(info, now)
		markGrid(info)
	end
end

--------------------------------------------------------------------------------
-- Raccoon Raid
--------------------------------------------------------------------------------

-- The bounds of what can be seen, in the pivot's frame: a library pet's invisible root reaches below its feet.
local function visibleBounds(model: Model, pivot: CFrame): (Vector3, Vector3)
	local low = Vector3.one * math.huge
	local high = -Vector3.one * math.huge
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") and part.Transparency < 1 then
			local half = part.Size / 2
			for _, corner in { Vector3.new(1, 1, 1), Vector3.new(1, 1, -1), Vector3.new(1, -1, 1), Vector3.new(1, -1, -1), Vector3.new(-1, 1, 1), Vector3.new(-1, 1, -1), Vector3.new(-1, -1, 1), Vector3.new(-1, -1, -1) } do
				local at = pivot:PointToObjectSpace(part.CFrame:PointToWorldSpace(half * corner))
				low = low:Min(at)
				high = high:Max(at)
			end
		end
	end
	return low, high
end

local function buildRaccoon(id: number): RaccoonView?
	local look = LOOK.Raccoon
	local model = JobController.petModel(look.Pet)
	if not model then
		return nil
	end
	model:ScaleTo(model:GetScale() * look.Scale)
	local pivot = model:GetPivot()
	local low, high = visibleBounds(model, pivot)
	local foot = -low.Y
	local span = high - low
	local backAt = CFrame.new((low.X + high.X) / 2, low.Y + span.Y * look.SackHeightShare, low.Z + span.Z * look.SackBackShare)
	local sackSize = look.SackStuds * look.Scale
	local sack = piece("Sack", Vector3.one * sackSize, color(look.Sack), model, { Shape = Enum.PartType.Ball, Material = Enum.Material.Fabric, CastShadow = true })
	local dustPart = piece("Dust", Vector3.one * 0.2, color(look.Sack), model, { Transparency = 1 })
	local dust = Vfx.dust(dustPart)
	if dust then
		Vfx.setDust(dust, false)
	end
	-- A raccoon on its own did not read as the target (loop pass 1): a paw disc in the raid's color rides over each one.
	local mark = look.Mark
	local board = Make.new("BillboardGui", {
		Name = "Mark",
		Adornee = sack,
		Size = UDim2.fromOffset(mark.Px, mark.Px),
		StudsOffsetWorldSpace = Vector3.new(0, mark.LiftStuds, 0),
		MaxDistance = mark.MaxDistanceStuds,
		LightInfluence = 0,
	}, model)
	local fill = THEME.Fill.raccoon_raid
	local disc = Make.fill(fill, { Size = UDim2.fromScale(1, 1) }, board)
	Make.corner(disc, "Full")
	Make.stroke(disc, mark.Stroke, "Ink")
	local paw = Glyph.new(THEME.Glyph.raccoon_raid, mark.GlyphPx, Theme.textOn(fill))
	paw.AnchorPoint = Vector2.new(0.5, 0.5)
	paw.Position = UDim2.fromScale(0.5, 0.5)
	paw.Parent = disc
	model.Name = `Raccoon{id}`
	model.Parent = folder
	return { Id = id, Model = model, Foot = foot, Sack = sack, SackAt = backAt, Dust = dust, DustPart = dustPart, Pet = nil, PetId = nil, Phase = nil, PhaseSince = 0, Base = nil, Starred = false }
end

local function renderRaccoon(view: RaccoonView, data: any, dt: number, clock: number)
	local look = LOOK.Raccoon
	local target = raccoonSync[view.Id]
	if not target then
		view.Model.Parent = nil
		return
	end
	view.Model.Parent = folder
	if data.Phase ~= view.Phase then
		if data.Phase == "flee" then
			Sfx.play("sneak_alert", view.Sack)
		end
		view.Phase = data.Phase
		view.PhaseSince = clock
	end
	local base = if view.Base then view.Base:Lerp(target, 1 - math.exp(-dt * look.FollowSharpness)) else target
	view.Base = base
	-- The route's height sits over the road in places and the raccoon floated half a body up (loop pass 1, Raccoon Raid 5): its feet go to the ground under it.
	local hit = workspace:Raycast(base.Position + Vector3.new(0, look.GroundProbeStuds, 0), Vector3.new(0, -2 * look.GroundProbeStuds, 0), groundParams)
	if hit then
		base = base - Vector3.new(0, base.Position.Y - hit.Position.Y, 0)
	end
	local since = clock - view.PhaseSince
	local still = Motion.isReduced()
	local body = base
	local running = data.Phase == "flee" or data.Phase == "leave"
	if data.Phase == "out" then
		local share = math.clamp(since / look.OutSeconds, 0, 1)
		body = base * CFrame.new(0, -look.OutDepthStuds * (1 - share), 0)
	elseif data.Phase == "bonked" then
		local share = math.clamp(since / look.FlopSeconds, 0, 1)
		body = base * CFrame.Angles(0, 0, math.rad(90) * share)
		if not view.Starred then
			view.Starred = true
			Vfx.stars(view.Sack, PLAY.Raccoons.FlopSeconds)
		end
	elseif not still then
		local hz = if running then look.RunHz else look.TiptoeHz
		local bob = math.abs(math.sin(clock * hz * math.pi)) * look.BobStuds
		local lean = math.rad(if running then look.LeanDeg else look.SneakLeanDeg)
		local drop = if running then 0 else look.SneakDropStuds
		local wiggle = if data.Phase == "grab" then math.sin(clock * look.WiggleHz * TAU) * math.rad(look.WiggleDeg) else 0
		body = base * CFrame.new(0, bob - drop, 0) * CFrame.Angles(-lean, wiggle, 0)
	end
	local frame = body * CFrame.new(0, view.Foot, 0)
	view.Model:PivotTo(frame)
	view.Sack.CFrame = frame * view.SackAt
	view.DustPart.CFrame = base
	if view.Dust then
		Vfx.setDust(view.Dust, running)
	end
	local wantPet: string? = if data.Phase == "flee" and data.Pet then data.Pet else nil
	if wantPet ~= view.PetId then
		if view.Pet then
			view.Pet:Destroy()
			view.Pet = nil
		end
		view.PetId = wantPet
		if wantPet then
			local pet = JobController.petModel(wantPet)
			if pet then
				pet:ScaleTo(pet:GetScale() * look.PetScale)
				pet.Parent = view.Model
				Make.new("Highlight", {
					FillColor = color(look.PetGlow.Color),
					FillTransparency = look.PetGlow.FillTransparency,
					OutlineColor = color(look.PetGlow.Color),
					OutlineTransparency = 0,
					DepthMode = Enum.HighlightDepthMode.Occluded,
				}, pet)
				view.Pet = pet
			end
		end
	end
	if view.Pet then
		local top = view.Sack.CFrame * CFrame.new(0, view.Sack.Size.Y / 2, 0)
		local _, petSize = view.Pet:GetBoundingBox()
		view.Pet:PivotTo(CFrame.new(top.Position + Vector3.new(0, petSize.Y / 2, 0)) * body.Rotation)
	end
end

local function renderRaccoons(info: any, dt: number, clock: number)
	local seen: { [number]: boolean } = {}
	for _, data in info.Raccoons or {} do
		seen[data.Id] = true
		local view = raccoons[data.Id]
		if not view then
			view = buildRaccoon(data.Id)
			if not view then
				continue
			end
			raccoons[data.Id] = view
		end
		renderRaccoon(view :: RaccoonView, data, dt, clock)
	end
	for id, view in raccoons do
		if not seen[id] then
			view.Model:Destroy()
			raccoons[id] = nil
			raccoonSync[id] = nil
		end
	end
end

--------------------------------------------------------------------------------
-- Guardian Rampage
--------------------------------------------------------------------------------

local function rampageAt(current: any): Vector3?
	local runtime = workspace:FindFirstChild(World.Runtime.Root)
	local guardians = runtime and runtime:FindFirstChild("Guardians")
	local root = guardians and guardians:FindFirstChild("rampage")
	if root and root:IsA("BasePart") then
		return root.Position
	end
	return vector(current.Marker)
end

local function drawRampageBar(info: any)
	local runtime = workspace:FindFirstChild(World.Runtime.Root)
	local guardians = runtime and runtime:FindFirstChild("Guardians")
	local root = guardians and guardians:FindFirstChild("rampage")
	if not (root and root:IsA("BasePart")) then
		return
	end
	local look = LOOK.Rampage.Bar
	if not rampageBar or rampageBar.Root ~= root then
		if rampageBar then
			rampageBar.Gui:Destroy()
		end
		local model = root:FindFirstChildWhichIsA("Model")
		local top = 0
		if model then
			local frame, size = model:GetBoundingBox()
			top = frame.Position.Y + size.Y / 2 - root.Position.Y
		end
		local gui = Make.new("BillboardGui", {
			Name = "RampageBar",
			Adornee = root,
			Size = UDim2.fromOffset(look.Px[1], look.Px[2]),
			StudsOffsetWorldSpace = Vector3.new(0, top + look.LiftStuds, 0),
			MaxDistance = look.MaxDistanceStuds,
			LightInfluence = 0,
		}, folder)
		local track = Make.fill(look.Track, { Size = UDim2.fromScale(1, 1) }, gui)
		Make.corner(track, "Full")
		Make.stroke(track, "Regular", look.Edge)
		Make.padding(track, look.InsetPx)
		local fill = Make.fill(look.Fill, { Size = UDim2.fromScale(1, 1) }, track)
		Make.corner(fill, "Full")
		-- A tick per bonk, so a full bar still reads as a meter and not a nameplate (loop pass 4, Rampage 6).
		local ticks = math.max(math.floor(tonumber(info.Need) or 0), 1)
		for index = 1, ticks - 1 do
			Make.fill(look.Edge, {
				Name = "Tick",
				AnchorPoint = Vector2.new(0.5, 0),
				Position = UDim2.fromScale(index / ticks, 0),
				Size = UDim2.new(0, look.TickPx, 1, 0),
				BackgroundTransparency = look.TickTransparency,
				ZIndex = 2,
			}, track)
		end
		local name = Make.label(info.Guardian or "", { Size = "Label", Font = "Heading", Text = "Ink", On = look.Fill }, {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			ZIndex = 3,
		}, track)
		rampageBar = { Gui = gui, Fill = fill, Root = root, Name = name }
	end
	local need = math.max(tonumber(info.Need) or 1, 1)
	local left = math.clamp(1 - (tonumber(info.Bonks) or 0) / need, 0, 1)
	local bar = rampageBar :: { Gui: BillboardGui, Fill: Frame, Root: BasePart, Name: TextLabel }
	bar.Name.Text = info.Guardian or ""
	bar.Fill.Size = UDim2.fromScale(left, 1)
	bar.Fill.Visible = left > 0
end

local function renderRampage(current: any)
	drawRampageBar(current.Info or {})
	local phase = (current.Info or {}).Phase
	if phase ~= lastRampagePhase then
		lastRampagePhase = phase
		if phase == "swat" then
			shakeFrom(rampageAt(current))
		end
	end
end

--------------------------------------------------------------------------------
-- Frame
--------------------------------------------------------------------------------

local function clearViews()
	if stork then
		stork.Model:Destroy()
		stork = nil
	end
	for _, view in crates do
		if not view.Gone then
			view.Model:Destroy()
		end
		if view.Chute then
			view.Chute:Destroy()
		end
		if view.Draped then
			view.Draped:Destroy()
		end
	end
	table.clear(crates)
	for _, streak in meteors do
		streak.Head:Destroy()
		if streak.Crater then
			streak.Crater:Destroy()
		end
	end
	table.clear(meteors)
	dropGrid()
	for _, view in raccoons do
		view.Model:Destroy()
	end
	table.clear(raccoons)
	table.clear(raccoonSync)
	lastRampagePhase = nil
	if rampageBar then
		rampageBar.Gui:Destroy()
		rampageBar = nil
	end
end

local function chime(current: any)
	local key = `{current.Id}{current.StartsAt}{current.Phase}`
	if chimed[key] then
		return
	end
	chimed[key] = true
	local fresh = if current.Phase == "warning" then StateController.serverNow() - current.WarnAt else StateController.serverNow() - current.StartsAt
	if fresh <= 3 then
		Sfx.play(if current.Phase == "warning" then "call_chirp" else "chime")
	end
end

local goalHeld = false
local skyGrade: ColorCorrectionEffect? = nil

-- Its own effect, so WorldFx's grade for the hour is never touched; the two multiply.
local function gradeSky(on: boolean)
	if on == (skyGrade ~= nil) then
		return
	end
	if on then
		local grade = LOOK.Meteor.SkyGrade
		skyGrade = Make.new("ColorCorrectionEffect", { Name = "EventGrade", TintColor = color(grade.Tint), Saturation = grade.Saturation }, Lighting)
	elseif skyGrade then
		skyGrade:Destroy()
		skyGrade = nil
	end
end

local function frame(dt: number)
	local current = row()
	local key = if current and current.Phase ~= "results" then `{current.Id}{current.StartsAt}` else ""
	if key ~= runKey then
		runKey = key
		clearViews()
	end
	-- A running event holds the Next goal card back: every event critic read it as a second objective beside the event's (loop pass 4).
	local running = current ~= nil and current.Phase == "running"
	if running ~= goalHeld then
		goalHeld = running
		HudController.holdGoal("city_event", running)
	end
	gradeSky(running and current ~= nil and current.Id == "meteor_shower")
	local now = StateController.serverNow()
	local clock = os.clock()
	if current and current.Phase == "running" then
		local info = current.Info or {}
		if current.Id == "egg_rush" then
			renderStork(info, now, clock)
			renderCrates(info, now)
		elseif current.Id == "meteor_shower" then
			renderMeteors(info, now)
			renderSky(clock)
		elseif current.Id == "grand_prix" then
			renderGrid(info, now)
		elseif current.Id == "raccoon_raid" then
			renderRaccoons(info, dt, clock)
		elseif current.Id == "guardian_rampage" then
			renderRampage(current)
		end
	end
	if current and (current.Phase == "warning" or current.Phase == "running") then
		chime(current)
	end
	refreshMarkers(current)
	refreshStrip(current)
end

local function shake()
	local left = shakeUntil - os.clock()
	if left <= 0 or Motion.isReduced() then
		return
	end
	local look = LOOK.Shake
	local camera = workspace.CurrentCamera
	local t = os.clock() * look.Hz * TAU
	local fade = left / look.Seconds
	camera.CFrame *= CFrame.new(math.sin(t) * look.Amplitude * fade, math.cos(t * 1.3) * look.Amplitude * fade, 0)
end

function EventFx.init()
	ClientTestBus.register("eventView", function()
		local raccoonList = {}
		for id, view in raccoons do
			raccoonList[tostring(id)] = { Shown = view.Model.Parent ~= nil, Phase = view.Phase, At = tostring(view.Model:GetPivot().Position), Pet = view.PetId }
		end
		local crateList = {}
		for index, view in crates do
			crateList[tostring(index)] = { Landed = view.Landed, Gone = view.Gone, At = if view.Gone then nil else tostring(view.Model:GetPivot().Position) }
		end
		local meteorList = {}
		for index, streak in meteors do
			meteorList[tostring(index)] = { Landed = streak.Landed }
		end
		local markerList = {}
		for id, value in MinimapController.markers() do
			if string.sub(id, 1, #MARKER) == MARKER then
				markerList[id] = { Glyph = value.Glyph, Radius = value.RadiusStuds }
			end
		end
		return {
			Row = row(),
			Stork = if stork then tostring(stork.Model:GetPivot().Position) else nil,
			Crates = crateList,
			Meteors = meteorList,
			Grid = if grid then #grid:GetChildren() else 0,
			Raccoons = raccoonList,
			Markers = markerList,
			Beacon = if beacon then tostring(beacon.Position) else nil,
			Strip = stripKey,
			Objective = objective,
			Holds = StateController.getWorld(STASH_PATH),
		}
	end)
end

function EventFx.start()
	local made = Instance.new("Folder")
	made.Name = "EventView"
	made.Parent = workspace
	folder = made
	table.insert(
		connections,
		Net.listen("EventSync", function(_at: number, rows: { any })
			for _, entry in rows do
				if entry[1] == "raccoon" then
					raccoonSync[entry[2]] = CFrame.new(entry[3], entry[4], entry[5]) * CFrame.Angles(0, entry[6], 0)
				end
			end
		end)
	)
	table.insert(connections, RunService.RenderStepped:Connect(frame))
	RunService:BindToRenderStep("EventShake", Enum.RenderPriority.Camera.Value + 1, shake)
end

function EventFx.stop()
	for _, connection in connections do
		if typeof(connection) == "RBXScriptConnection" then
			connection:Disconnect()
		else
			connection()
		end
	end
	table.clear(connections)
	RunService:UnbindFromRenderStep("EventShake")
	clearViews()
	clearMarkers({})
	setBeacon(nil, nil)
	if folder then
		folder:Destroy()
		folder = nil
	end
end

return EventFx
