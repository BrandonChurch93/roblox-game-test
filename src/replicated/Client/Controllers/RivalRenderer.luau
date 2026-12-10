--!strict
-- The three rivals of a time trial: drawn on the racing player's client only, each driving the recorded line at one even pace
-- that crosses the finish at its medal's time for the player's car. The server never knows them.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local UI = script.Parent.Parent:WaitForChild("UI")
local Make = require(UI.Make)
local Theme = require(UI.Theme)
local ClientTestBus = require(script.Parent.ClientTestBus)
local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local RaceCourse = require(Shared.RaceCourse)
local VehiclePaint = require(Shared.VehiclePaint)
local Config = Shared:WaitForChild("Config")
local Looks = require(Config.VehicleLooks) :: any
local Physics = require(Config.VehiclePhysics) :: any
local RaceLines = require(Config.RaceLines) :: any
local Races = require(Config.Races) :: any
local ThemeConfig = require(Config.Theme) :: any

local RivalRenderer = {}

type Rival = { Row: any, Model: Model, Finish: number, Lift: number, Done: number? }
type Field = {
	Route: string,
	Line: RaceCourse.Line,
	Laps: number,
	GoAt: number,
	Rivals: { Rival },
	Closed: boolean,
	Player: number,
	PlayerLocal: number,
	PlayerLap: number,
}

local TAG = "Rival"
local LOOK = ThemeConfig.Race.Rival
local RIVALS = Races.Rivals

local field: Field? = nil
local folder: Folder? = nil
local connection: RBXScriptConnection? = nil
local lines: { [string]: RaceCourse.Line } = {}

local function serverNow(): number
	return workspace:GetServerTimeNow()
end

function RivalRenderer.lineOf(routeId: string): RaceCourse.Line?
	local cached = lines[routeId]
	if cached then
		return cached
	end
	local samples = RaceLines[routeId]
	if not samples or #samples < 2 then
		return nil
	end
	local line = RaceCourse.line(samples)
	lines[routeId] = line
	return line
end

local function tag(model: Model, name: string, order: number)
	local body = model.PrimaryPart
	if not body then
		return
	end
	-- The chassis sits low in the body, so the tag is lifted from the top of the whole car or the roof hides it.
	local box, size = model:GetBoundingBox()
	local top = box.Position.Y + size.Y / 2 - body.Position.Y
	local board = Make.new("BillboardGui", {
		Name = "RivalTag",
		Adornee = body,
		Size = UDim2.fromOffset(LOOK.TagPx[1], LOOK.TagPx[2]),
		-- Each rival's tag a step higher than the one before: bunched on the grid, three tags at one height ran into one smear (loop pass 1).
		StudsOffsetWorldSpace = Vector3.new(0, top + LOOK.TagLiftStuds + (order - 1) * LOOK.TagStaggerStuds, 0),
		MaxDistance = LOOK.TagMaxDistanceStuds,
		LightInfluence = 0,
		AlwaysOnTop = false,
	}, body)
	local strip = Make.fill("Shade", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = ThemeConfig.TextStripTransparency }, board)
	Make.corner(strip, "Pill")
	Make.label(name, { Size = "Label", Font = "Heading", Text = "TextOnDark", On = "Shade" }, {
		Size = UDim2.fromScale(1, 1),
		TextXAlignment = Enum.TextXAlignment.Center,
	}, strip)
end

local function build(carId: string, row: any, order: number): (Model?, number)
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local library = assets and assets:FindFirstChild(Physics.Folders.Library)
	local template = library and library:FindFirstChild(carId)
	if not (template and template:IsA("Model")) then
		return nil, 0
	end
	local model = template:Clone()
	model.Name = "Rival_" .. row.Id
	local car = Looks.Cars[carId]
	VehiclePaint.apply(model, { Color = row.Paint, Finish = Looks.Finishes[RIVALS.Finish], Accent = if car then car.Accent else row.Paint }, Looks)
	for _, item in model:GetDescendants() do
		if item:IsA("BasePart") then
			item.Anchored = true
			item.CanCollide = false
			item.CanQuery = false
			item.CanTouch = false
		elseif item:IsA("Seat") then
			item.Disabled = true
		elseif item:IsA("Sound") or item:IsA("ProximityPrompt") or item:IsA("Script") or item:IsA("LocalScript") then
			item:Destroy()
		end
	end
	model:AddTag(TAG)
	model:SetAttribute("Rival", row.Id)
	local chassis = model.PrimaryPart
	local lift = 0
	if chassis then
		local radius = chassis:GetAttribute("WheelRadius")
		lift = (if type(radius) == "number" then radius else 0) + chassis.Size.Y / 2 + Physics.Server.SpawnLiftStuds
	end
	tag(model, row.Name, order)
	return model, lift
end

local function place(rival: Rival, line: RaceCourse.Line, distance: number)
	local at, way = RaceCourse.at(line, distance)
	local flat = Vector3.new(way.X, 0, way.Z)
	local right = if flat.Magnitude > 1e-6 then flat.Unit:Cross(Vector3.yAxis) else Vector3.zero
	local position = at + right * (rival.Row.ShiftStuds or 0) + Vector3.yAxis * rival.Lift
	rival.Model:PivotTo(CFrame.lookAt(position, position + way))
end

function RivalRenderer.clear()
	if connection then
		connection:Disconnect()
		connection = nil
	end
	if field then
		for _, rival in field.Rivals do
			rival.Model:Destroy()
		end
	end
	field = nil
end

local function fade(rival: Rival, share: number)
	for _, item in rival.Model:GetDescendants() do
		if item:IsA("BasePart") then
			local base = item:GetAttribute("RivalBase")
			if type(base) ~= "number" then
				base = item.Transparency
				item:SetAttribute("RivalBase", base)
			end
			item.Transparency = (base :: number) + (1 - (base :: number)) * share
		elseif item:IsA("BillboardGui") then
			item.Enabled = share < 1
		end
	end
end

local function step()
	local current = field
	if not current then
		return
	end
	local elapsed = serverNow() - current.GoAt
	local alive = 0
	for _, rival in current.Rivals do
		local distance, lap, done = RaceCourse.rivalDistance(current.Line, current.Laps, rival.Row.GridAheadStuds, math.max(0, elapsed), rival.Finish)
		if done then
			rival.Done = rival.Done or (current.GoAt + rival.Finish)
			local share = math.clamp((serverNow() - (rival.Done :: number)) / RIVALS.FadeSeconds, 0, 1)
			place(rival, current.Line, current.Line.Total)
			fade(rival, share)
			if share < 1 then
				alive += 1
			end
		else
			place(rival, current.Line, distance)
			alive += 1
		end
		rival.Model:SetAttribute("Lap", lap)
	end
	if alive == 0 then
		RivalRenderer.clear()
	end
end

-- Starts the field for a race whose route has a line: the three rivals in one file ahead of the player's car, the fastest in front.
function RivalRenderer.begin(routeId: string, laps: number, goAt: number, carId: string, medals: { [string]: number }): boolean
	RivalRenderer.clear()
	if not RIVALS.Enabled then
		return false
	end
	local line = RivalRenderer.lineOf(routeId)
	if not line then
		return false
	end
	local samples = RaceLines[routeId]
	local first, last = samples[1], samples[#samples]
	local closed = math.abs(first[1] - last[1]) < 0.5 and math.abs(first[3] - last[3]) < 0.5
	local made: Field = {
		Route = routeId,
		Line = line,
		Laps = laps,
		GoAt = goAt,
		Rivals = {},
		Closed = closed,
		Player = 0,
		PlayerLocal = 0,
		PlayerLap = 1,
	}
	for order, row in RIVALS.List do
		local model, lift = build(carId, row, order)
		local seconds = medals[row.Medal]
		if model and seconds then
			local rival: Rival = { Row = row, Model = model, Finish = seconds, Lift = lift, Done = nil }
			place(rival, line, row.GridAheadStuds)
			model.Parent = folder
			table.insert(made.Rivals, rival)
		end
	end
	field = made
	connection = RunService.PreRender:Connect(step)
	return true
end

function RivalRenderer.active(): boolean
	return field ~= nil
end

-- The player's distance along the whole race: a ring is searched whole and counts its laps by the wrap; a route that runs back past itself is searched near the last known spot.
function RivalRenderer.playerProgress(position: Vector3, lap: number): number?
	local current = field
	if not current then
		return nil
	end
	local line = current.Line
	if current.Closed then
		-- Lap 0 is a car still behind the line it starts on; a car past the last lap's finish stays on it.
		local here = RaceCourse.project(line, position, line.Total / 2, line.Total)
		if current.PlayerLocal - here > line.Total / 2 then
			if current.PlayerLap >= current.Laps then
				here = line.Total
			else
				current.PlayerLap += 1
			end
		elseif here - current.PlayerLocal > line.Total / 2 then
			current.PlayerLap = math.max(0, current.PlayerLap - 1)
		end
		current.PlayerLocal = here
	else
		current.PlayerLocal = RaceCourse.project(line, position, current.PlayerLocal, Races.ProgressWindowStuds)
		current.PlayerLap = lap
	end
	current.Player = (current.PlayerLap - 1) * line.Total + current.PlayerLocal
	return current.Player
end

-- The player's place among the four cars by distance along the route.
function RivalRenderer.place(position: Vector3, lap: number): (number, number)
	local current = field
	if not current then
		return 1, 1
	end
	local mine = RivalRenderer.playerProgress(position, lap) or 0
	local elapsed = math.max(0, serverNow() - current.GoAt)
	local place = 1
	for _, rival in current.Rivals do
		local distance, rivalLap, done = RaceCourse.rivalDistance(current.Line, current.Laps, rival.Row.GridAheadStuds, elapsed, rival.Finish)
		local total = if done then current.Laps * current.Line.Total else (rivalLap - 1) * current.Line.Total + distance
		if total > mine then
			place += 1
		end
	end
	return place, #current.Rivals + 1
end

local function registerCommands()
	ClientTestBus.register("rivals", function()
		local current = field
		local list = {}
		for _, model in CollectionService:GetTagged(TAG) do
			local root = (model :: Model).PrimaryPart
			local anyCollide, anyQuery, anyTouch = false, false, false
			for _, item in model:GetDescendants() do
				if item:IsA("BasePart") then
					anyCollide = anyCollide or item.CanCollide
					anyQuery = anyQuery or item.CanQuery
					anyTouch = anyTouch or item.CanTouch
				end
			end
			local size = (model :: Model):GetExtentsSize()
			table.insert(list, {
				Id = model:GetAttribute("Rival"),
				At = if root then { root.Position.X, root.Position.Y, root.Position.Z } else nil,
				Look = if root then { root.CFrame.LookVector.X, root.CFrame.LookVector.Y, root.CFrame.LookVector.Z } else nil,
				Size = { size.X, size.Y, size.Z },
				Collide = anyCollide,
				Query = anyQuery,
				Touch = anyTouch,
				Transparency = root and root.Transparency,
			})
		end
		return {
			Count = #list,
			Rivals = list,
			Route = current and current.Route,
			Player = current and current.Player,
			Total = current and current.Line.Total,
			Finishes = current and (function()
				local out = {}
				for _, rival in current.Rivals do
					out[rival.Row.Id] = rival.Finish
				end
				return out
			end)(),
		}
	end)
end

function RivalRenderer.init()
	registerCommands()
end

function RivalRenderer.start()
	local made = Instance.new("Folder")
	made.Name = "Rivals"
	made.Parent = workspace
	folder = made
end

function RivalRenderer.stop()
	RivalRenderer.clear()
	if folder then
		folder:Destroy()
		folder = nil
	end
end

return RivalRenderer
