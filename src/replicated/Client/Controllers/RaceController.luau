--!strict
-- The racing player's view of a time trial: the countdown, the start lights, the next checkpoint's arch, the tracker with the place line, the result card.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local UI = script.Parent.Parent:WaitForChild("UI")
local Glyph = require(UI.Glyph)
local Layers = require(UI.Layers)
local Make = require(UI.Make)
local Motion = require(UI.Motion)
local Sfx = require(UI.Sfx)
local Theme = require(UI.Theme)
local Button = require(UI.Components.Button)
local Surface = require(UI.Components.Surface)
local ClientTestBus = require(script.Parent.ClientTestBus)
local HudController = require(script.Parent.HudController)
local MinimapController = require(script.Parent.MinimapController)
local RivalRenderer = require(script.Parent.RivalRenderer)
local StateController = require(script.Parent.StateController)
local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local Copy = require(Shared.Copy)
local Format = require(Shared.Format)
local Net = require(Shared.Net)
local RaceCourse = require(Shared.RaceCourse)
local Config = Shared:WaitForChild("Config")
local Audio = require(Config.Audio) :: any
local Races = require(Config.Races) :: any
local Text = require(Config.Text) :: any
local ThemeConfig = require(Config.Theme) :: any
local World = require(Config.World) :: any

local RaceController = {}

type Card = { Surface: Surface.Surface, Button: Button.Button, Lines: { string }, Closing: boolean }

local LOOK = ThemeConfig.Race
local SOUND = Audio.Race
local T = Text.Races
local RACE_PATH = { "Session", "Race" }
local MARKER_ID = "race"
local TRACKER_ID = "race"
local LIGHT_TAG = World.RaceBuild.LightTag

local connections: { any } = {}
local folder: Folder? = nil
local key: string? = nil
local lastKey: string? = nil
local race: any? = nil
local seen = { Next = 0, Lap = 0 }
local archKey = ""
local trackerKey = ""
local lastTracker: any? = nil
local resultFor: string? = nil
local hadRivals = false
local disc: { Root: Frame, Fill: Frame, Label: TextLabel, Scale: UIScale, Shown: string }? = nil
local card: Card? = nil
local lightRest: { [BasePart]: { Color: Color3, Material: Enum.Material } } = setmetatable({}, { __mode = "k" }) :: any
local lightsDone = true

local function routeOf(id: string): any
	for _, row in Races.Routes do
		if row.Id == id then
			return row
		end
	end
	return nil
end

local function rootPosition(): Vector3?
	local character = Players.LocalPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return if root and root:IsA("BasePart") then root.Position else nil
end

local function record(routeId: string): any?
	local value = StateController.get({ "Races", routeId })
	return if type(value) == "table" then value else nil
end

local function heldMedal(routeId: string): string?
	local row = record(routeId)
	return if row and type(row.Medal) == "string" and row.Medal ~= "" then row.Medal else nil
end

-- The next medal up from the one already held: the time the player is racing for.
local function targetMedal(routeId: string): string?
	local had = heldMedal(routeId)
	local order = RaceCourse.medalOrder()
	for index = #order, 1, -1 do
		if RaceCourse.isBetter(order[index], had) then
			return order[index]
		end
	end
	return nil
end

--------------------------------------------------------------------------------
-- Countdown disc and start lights
--------------------------------------------------------------------------------

local function makeDisc()
	local look = LOOK.Countdown
	local root = Make.frame({
		Name = "RaceCountdown",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.36),
		Size = UDim2.fromOffset(look.Px, look.Px),
		Visible = false,
	}, Layers.root("Overlays"))
	local fill = Make.fill(look.Fill, { Size = UDim2.fromScale(1, 1) }, root)
	Make.corner(fill, "Pill")
	Make.stroke(fill, "Heavy", "Ink")
	Make.shadow(fill)
	local label = Make.label("", { Size = "Mega", Font = "Numbers", Text = "Ink", On = look.Fill }, {
		AutomaticSize = Enum.AutomaticSize.None,
		Size = UDim2.fromScale(1, 1),
		TextXAlignment = Enum.TextXAlignment.Center,
	}, fill)
	disc = { Root = root, Fill = fill, Label = label, Scale = Make.scale(root), Shown = "" }
end

local function showDisc(text: string?, go: boolean)
	local view = disc
	if not view then
		return
	end
	if not text then
		view.Root.Visible = false
		view.Shown = ""
		return
	end
	if view.Shown == text then
		return
	end
	view.Shown = text
	local fillRole = if go then LOOK.Countdown.GoFill else LOOK.Countdown.Fill
	view.Fill.BackgroundColor3 = Theme.color(fillRole)
	view.Label.TextColor3 = Theme.text("Ink", fillRole)
	view.Label.Text = text
	view.Root.Visible = true
	view.Scale.Scale = LOOK.Countdown.PopScale
	Motion.to(view.Scale, 1)
	Sfx.play(if go then SOUND.Go else SOUND.Tick, nil, "Ui")
end

local function lightsOf(routeId: string): { [number]: BasePart }
	local list: { [number]: BasePart } = {}
	for _, part in CollectionService:GetTagged(LIGHT_TAG) do
		local index = part:GetAttribute("Index")
		if part:IsA("BasePart") and part:GetAttribute("Route") == routeId and type(index) == "number" then
			list[index] = part
		end
	end
	return list
end

local function setLight(part: BasePart, role: string?)
	local rest = lightRest[part]
	if not rest then
		local keys = World.RaceBuild.LightRest
		local color = part:GetAttribute(keys.Color)
		local material = part:GetAttribute(keys.Material)
		rest = {
			Color = if typeof(color) == "Color3" then color else part.Color,
			Material = if type(material) == "string" then (Enum.Material :: any)[material] else part.Material,
		}
		lightRest[part] = rest
	end
	if role then
		part.Color = Theme.color(role)
		part.Material = Enum.Material.Neon
	else
		part.Color = rest.Color
		part.Material = rest.Material
	end
end

-- Lights fill in turn through the countdown and all turn green at the go.
local function renderStart(current: any, now: number)
	local left = current.GoAt - now
	local hold = LOOK.Countdown.GoHoldSeconds
	if left > 0 then
		showDisc(Format.number(math.ceil(left)), false)
	elseif now - current.GoAt < hold then
		showDisc(T.Go, true)
	else
		showDisc(nil, false)
	end
	if lightsDone then
		return
	end
	local lights = lightsOf(current.Route)
	local count = #lights
	if left > 0 then
		local share = 1 - left / Races.CountdownSeconds
		local lit = math.clamp(math.floor(share * count) + 1, 1, count)
		for index, part in lights do
			setLight(part, if index <= lit then LOOK.Lights.Count else nil)
		end
	elseif now - current.GoAt < hold then
		for _, part in lights do
			setLight(part, LOOK.Lights.Go)
		end
	else
		for _, part in lights do
			setLight(part, nil)
		end
		lightsDone = true
	end
end

local function resetLights(routeId: string?)
	if routeId then
		for _, part in lightsOf(routeId) do
			setLight(part, nil)
		end
	end
	lightsDone = true
end

--------------------------------------------------------------------------------
-- The next checkpoint's arch
--------------------------------------------------------------------------------

local function clearArch()
	if folder then
		folder:ClearAllChildren()
	end
	archKey = ""
end

local function isFinish(current: any): boolean
	return current.Next == current.Count and current.Lap == current.Laps
end

local function buildArch(current: any)
	local target = current.Target
	if type(target) ~= "table" or not folder then
		clearArch()
		return
	end
	local finish = isFinish(current)
	local made = table.concat({ target[1], target[3], target[4], tostring(finish) }, "|")
	if made == archKey then
		return
	end
	clearArch()
	archKey = made
	local a = LOOK.Arch
	local base = CFrame.new(target[1], target[2], target[3]) * CFrame.Angles(0, math.rad(target[5]), 0)
	local half = target[4] / 2 - a.MarginStuds
	local rise = target[4] * a.RiseShare
	local color = Theme.color(if finish then a.FinishColor else a.Color)
	local model = Instance.new("Model")
	model.Name = "RaceArch"
	local function point(t: number): Vector3
		local angle = math.pi * (1 - t)
		return Vector3.new(math.cos(angle) * half, math.sin(angle) * rise, 0)
	end
	for index = 1, a.Segments do
		local p, q = point((index - 1) / a.Segments), point(index / a.Segments)
		local length = (q - p).Magnitude
		local along = (q - p).Unit
		local piece = CFrame.fromMatrix((p + q) / 2, along, Vector3.zAxis:Cross(along))
		Make.new("Part", {
			Name = "Segment",
			Anchored = true,
			CanCollide = false,
			CanQuery = false,
			CanTouch = false,
			CastShadow = false,
			Material = Enum.Material.Neon,
			Color = color,
			Transparency = a.Transparency,
			Size = Vector3.new(length + a.ThickStuds / 2, a.ThickStuds, a.DepthStuds),
			CFrame = base * piece,
		}, model)
	end
	model.Parent = folder
end

--------------------------------------------------------------------------------
-- Tracker and marker
--------------------------------------------------------------------------------

local function detailLine(current: any): string
	local parts: { string } = {}
	if isFinish(current) then
		table.insert(parts, T.Tracker.Finish)
	else
		table.insert(parts, Copy.named(T.Tracker.Checkpoint, { index = Copy.fillNumber(current.Next), count = Copy.fillNumber(current.Count) }))
	end
	if current.Laps > 1 then
		table.insert(parts, Copy.named(T.Tracker.Lap, { lap = Copy.fillNumber(current.Lap), laps = Copy.fillNumber(current.Laps) }))
	end
	local medal = targetMedal(current.Route)
	local medals = current.Medals or {}
	if medal and medals[medal] then
		table.insert(parts, Copy.named(T.Tracker.Target, { medal = T.Medals[medal], time = Format.raceTime(medals[medal]) }))
	elseif type(current.Best) == "number" and current.Best > 0 then
		table.insert(parts, Copy.named(T.Result.Best, { time = Format.raceTime(current.Best) }))
	end
	return table.concat(parts, " · ")
end

local function refreshTracker(current: any)
	local route = routeOf(current.Route)
	local name: string = if route then route.Name else current.Route
	local title = name
	local here = rootPosition()
	if RivalRenderer.active() and here then
		local placeAt, total = RivalRenderer.place(here, current.Lap)
		title = Copy.named(Text.Rivals.Place, { place = Copy.fillNumber(placeAt), total = Copy.fillNumber(total) }) .. " · " .. name
	end
	local progress = ((current.Lap - 1) * current.Count + (current.Next - 1)) / math.max(1, current.Count * current.Laps)
	local data = {
		Glyph = LOOK.Glyph,
		Title = title,
		Detail = detailLine(current),
		Progress = progress,
		Since = current.GoAt,
	}
	local made = table.concat({ data.Title, data.Detail, tostring(math.floor(progress * 100)), tostring(current.GoAt) }, "|")
	if made ~= trackerKey then
		trackerKey = made
		lastTracker = data
		HudController.setTrackerFor(TRACKER_ID, data)
		-- The goal card and guide wait out the race: they covered the road beside the race panel (loop pass 1, cars in motion 6).
		HudController.holdGuide(TRACKER_ID, true)
	end
end

local function refreshMarker(current: any)
	local target = current.Target
	if type(target) ~= "table" then
		MinimapController.setMarker(MARKER_ID, nil)
		return
	end
	local route = routeOf(current.Route)
	MinimapController.setMarker(MARKER_ID, {
		Glyph = LOOK.Glyph,
		Fill = LOOK.MapFill,
		At = Vector2.new(target[1], target[3]),
		Name = if route then route.Name else nil,
	})
end

--------------------------------------------------------------------------------
-- Result card
--------------------------------------------------------------------------------

local function closeCard()
	local open = card
	if not open or open.Closing then
		return
	end
	open.Closing = true
	open.Surface:leave(function()
		open.Button:Destroy()
		open.Surface:Destroy()
		if card == open then
			card = nil
		end
	end)
end

-- The fastest rival the time beat, every rival, or the slowest one's win: beating a rival and earning its medal are the same thing.
local function rivalLine(medal: string?): string?
	if not hadRivals or not Races.Rivals.Enabled then
		return nil
	end
	local list = Races.Rivals.List
	local earned: { [string]: boolean } = {}
	for _, name in RaceCourse.medalsEarned(medal) do
		earned[name] = true
	end
	local fastest: any? = nil
	local slowest: any? = nil
	local beaten = 0
	for _, row in list do
		local pace = Races.MedalPace[row.Medal]
		if not slowest or pace < Races.MedalPace[slowest.Medal] then
			slowest = row
		end
		if earned[row.Medal] then
			beaten += 1
			if not fastest or pace > Races.MedalPace[fastest.Medal] then
				fastest = row
			end
		end
	end
	if beaten == #list and beaten > 0 then
		return Text.Rivals.BeatAll
	elseif fastest then
		return Copy.named(Text.Rivals.Beat, { rival = fastest.Name })
	elseif slowest then
		return Copy.named(Text.Rivals.None, { rival = slowest.Name })
	end
	return nil
end

local function prizeRow(prize: any, order: number, parent: Instance)
	local row = Make.frame({ Size = UDim2.fromScale(0, 0), AutomaticSize = Enum.AutomaticSize.XY, LayoutOrder = order }, parent)
	Make.list(row, "H", Theme.Space.S)
	Make.label(Copy.named(T.Result.Prize, { medal = T.Medals[prize.Medal] or prize.Medal }), { Size = "Body", Font = "Heading", Text = "Ink", On = "Paper" }, { LayoutOrder = 1 }, row)
	local size = Theme.Component.GlyphSize.Small
	local gem = Glyph.new("gem", size, Theme.color(LOOK.Result.GemMark))
	gem.LayoutOrder = 2
	gem.Parent = row
	Make.label(Format.number(prize.Gems), { Size = "Body", Font = "Numbers", Text = "Ink", On = "Paper" }, { LayoutOrder = 3 }, row)
	local coin = Glyph.new("coin", size, Theme.color(LOOK.Result.CashMark))
	coin.LayoutOrder = 4
	coin.Parent = row
	Make.label(Format.cash(prize.Cash), { Size = "Body", Font = "Numbers", Text = "Ink", On = "Paper" }, { LayoutOrder = 5 }, row)
end

local function showResult(result: any)
	if card then
		card.Button:Destroy()
		card.Surface:Destroy()
		card = nil
	end
	local look = LOOK.Result
	local surface = Surface.new({ Width = look.Width, Name = "RaceResult", Parent = Layers.root("Overlays") })
	surface:setRest(UDim2.fromScale(0.5, 0.4))
	local body = surface.Card
	Make.padding(body, Theme.Space.L)
	Make.list(body, "V", Theme.Space.S, { HorizontalAlignment = Enum.HorizontalAlignment.Center })
	local medal: string? = result.Medal
	local fillRole = if medal then LOOK.MedalFill[medal] else "Mist"
	local well = Make.fill(fillRole, { Size = UDim2.fromOffset(look.MedalPx, look.MedalPx), LayoutOrder = 1 }, body)
	Make.corner(well, "Pill")
	Make.stroke(well, "Regular", "Ink")
	local mark = Glyph.new(if medal then LOOK.MedalGlyph else LOOK.Glyph, math.floor(look.MedalPx * look.GlyphShare), Theme.text("Ink", fillRole))
	mark.AnchorPoint = Vector2.new(0.5, 0.5)
	mark.Position = UDim2.fromScale(0.5, 0.5)
	mark.Parent = well
	local route = routeOf(result.Route)
	local lines: { string } = {}
	local function line(text: string, style: Make.LabelStyle, order: number)
		table.insert(lines, text)
		Make.label(text, style, { LayoutOrder = order, TextXAlignment = Enum.TextXAlignment.Center }, body)
	end
	if route then
		line(route.Name, { Size = "Label", Font = "Heading", Text = "InkSoft", On = "Paper" }, 2)
	end
	line(if medal then Copy.named(T.Result.Medal, { medal = T.Medals[medal] }) else T.Result.NoMedal, { Size = "Headline", Font = "Display", Text = "Ink", On = "Paper" }, 3)
	line(Format.raceTime(result.Seconds), { Size = "Display", Font = "Numbers", Text = "Ink", On = "Paper" }, 4)
	if result.NewBest then
		line(T.Result.NewBest, { Size = "Body", Font = "Heading", Text = "TextGood", On = "Paper" }, 5)
	else
		line(Copy.named(T.Result.Best, { time = Format.raceTime(result.Best) }), { Size = "Body", Font = "Body", Text = "InkSoft", On = "Paper" }, 5)
	end
	local rivals = rivalLine(medal)
	if rivals then
		line(rivals, { Size = "Body", Font = "Body", Text = "Ink", On = "Paper" }, 6)
	end
	for index, prize in result.Prizes or {} do
		prizeRow(prize, 6 + index, body)
		table.insert(lines, prize.Medal)
	end
	local made: Card
	local button = Button.new({
		Text = T.Result.Done,
		Variant = "primary",
		Size = "Medium",
		LayoutOrder = 20,
		Parent = body,
		OnActivated = function()
			if card == made then
				closeCard()
			end
		end,
	})
	made = { Surface = surface, Button = button, Lines = lines, Closing = false }
	card = made
	surface:enter()
	Sfx.play(if medal then SOUND.Medal else SOUND.Missed, nil, "Ui")
	task.delay(look.Seconds, function()
		if card == made then
			closeCard()
		end
	end)
end

--------------------------------------------------------------------------------
-- The race's life
--------------------------------------------------------------------------------

local function endRace(endedKey: string, routeId: string)
	MinimapController.setMarker(MARKER_ID, nil)
	HudController.setTrackerFor(TRACKER_ID, nil)
	HudController.holdGuide(TRACKER_ID, false)
	trackerKey = ""
	lastTracker = nil
	clearArch()
	showDisc(nil, false)
	resetLights(routeId)
	-- The result may come just after the race state: give it a moment before deciding the player left.
	task.delay(LOOK.ResultGraceSeconds, function()
		if key ~= nil then
			return
		end
		if resultFor ~= endedKey then
			RivalRenderer.clear()
			Sfx.play(SOUND.Missed, nil, "Ui")
		end
	end)
end

local function changed(value: any)
	local current = if type(value) == "table" then value else nil
	local newKey = if current then `{current.Route}|{current.GoAt}` else nil
	if newKey ~= key then
		local old, oldRace = key, race
		key = newKey
		race = current
		if old and oldRace then
			endRace(old, oldRace.Route)
		end
		if current then
			lastKey = newKey
			resultFor = nil
			seen.Next, seen.Lap = current.Next, current.Lap
			lightsDone = false
			hadRivals = RivalRenderer.begin(current.Route, current.Laps, current.GoAt, current.Car, current.Medals or {})
		end
	end
	race = current
	if not current then
		return
	end
	if current.Next ~= seen.Next or current.Lap ~= seen.Lap then
		seen.Next, seen.Lap = current.Next, current.Lap
		Sfx.play(SOUND.Checkpoint, nil, "Ui")
	end
	buildArch(current)
	refreshMarker(current)
	refreshTracker(current)
end

local function frame()
	local current = race
	if not current then
		return
	end
	renderStart(current, StateController.serverNow())
	if current.Phase == "racing" then
		refreshTracker(current)
	end
end

local function onResult(result: any)
	if type(result) ~= "table" then
		return
	end
	-- The result and the race's end can arrive in either order: it belongs to the last race on its route.
	local last = lastKey
	if last and string.sub(last, 1, #result.Route + 1) == result.Route .. "|" then
		resultFor = last
	end
	showResult(result)
end

function RaceController.leave(): boolean
	local ok = Net.request("LeaveRace")
	return ok == true
end

function RaceController.init()
	ClientTestBus.register("raceHud", function()
		local view = disc
		local open = card
		local arch = folder and folder:FindFirstChild("RaceArch")
		local lights = {}
		if race then
			for index, part in lightsOf(race.Route) do
				lights[index] = part.Color:ToHex()
			end
		end
		return {
			Race = race,
			Tracker = lastTracker and { Title = lastTracker.Title, Detail = lastTracker.Detail, Progress = lastTracker.Progress },
			Countdown = if view and view.Root.Visible then view.Label.Text else nil,
			Arch = if arch then { Segments = #arch:GetChildren(), At = tostring((arch :: Model):GetPivot().Position) } else nil,
			Lights = lights,
			Result = open and open.Lines,
			Rivals = RivalRenderer.active(),
			HadRivals = hadRivals,
		}
	end)
	ClientTestBus.register("raceResultClose", function()
		closeCard()
		return true
	end)
end

function RaceController.start()
	local made = Instance.new("Folder")
	made.Name = "RaceView"
	made.Parent = workspace
	folder = made
	makeDisc()
	table.insert(connections, StateController.observe(RACE_PATH, changed))
	table.insert(connections, Net.listen("RaceResult", onResult))
	table.insert(connections, RunService.RenderStepped:Connect(frame))
	changed(StateController.get(RACE_PATH))
end

function RaceController.stop()
	for _, connection in connections do
		if typeof(connection) == "RBXScriptConnection" then
			connection:Disconnect()
		else
			connection()
		end
	end
	table.clear(connections)
	HudController.setTrackerFor(TRACKER_ID, nil)
	HudController.holdGuide(TRACKER_ID, false)
	MinimapController.setMarker(MARKER_ID, nil)
	if race then
		resetLights(race.Route)
	end
	RivalRenderer.clear()
	if card then
		card.Button:Destroy()
		card.Surface:Destroy()
		card = nil
	end
	if disc then
		disc.Root:Destroy()
		disc = nil
	end
	if folder then
		folder:Destroy()
		folder = nil
	end
	key, race = nil, nil
end

return RaceController
