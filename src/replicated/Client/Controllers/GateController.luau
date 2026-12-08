--!strict
-- Each Speed Gate as this player sees it: the barrier is up and the sign shows their best car until the district is
-- theirs, then the barrier is down for them only. The server keeps locked players out; this is only what they see.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local Copy = require(Shared.Copy)
local Net = require(Shared.Net)
local SpeedGates = require(Shared.SpeedGates)
local Districts = require(Shared.Config.Districts) :: any
local Text = require(Shared.Config.Text) :: any
local VfxConfig = require(Shared.Config.Vfx) :: any
local World = require(Shared.Config.World) :: any
local UI = script.Parent.Parent:WaitForChild("UI")
local Motion = require(UI.Motion)
local Sfx = require(UI.Sfx)
local Theme = require(UI.Theme)
local Vfx = require(UI.Vfx)
local ClientTestBus = require(script.Parent.ClientTestBus)
local NotificationController = require(script.Parent.NotificationController)
local StateController = require(script.Parent.StateController)

local GateController = {}

type Gate = {
	Model: Model,
	District: string,
	Parts: { BasePart },
	Base: { [BasePart]: CFrame },
	Collide: { [BasePart]: boolean },
	Lights: { BasePart },
	LightColor: { [BasePart]: Color3 },
	Drop: number,
	Lowered: boolean,
	Playing: boolean,
}

local GATES = World.GateBuild
local LOOK = VfxConfig.SpeedGate
-- The unlock reaches the client as a state patch and as GateOpened, in either order; the patch waits this long so
-- the event can claim the gate for the celebration first.
local PATCH_WAIT_SECONDS = 0.5

local gates: { [Model]: Gate } = {}
local celebrate: { [string]: boolean } = {}
local played: { [string]: number } = {}
local connections: { any } = {}

local function isOpen(district: string): boolean
	return StateController.get({ "UnlockedDistricts", district }) == true
end

local function bestSpeed(): number
	return SpeedGates.bestSpeed(StateController.get({ "Vehicles", "Owned" }) or {})
end

local function bestLabel(model: Model): TextLabel?
	local sign = model:FindFirstChild("Sign")
	local gui = sign and sign:FindFirstChild(Enum.NormalId.Back.Name)
	local body = gui and gui:FindFirstChild("Body")
	local label = body and body:FindFirstChild("Best")
	return if label and label:IsA("TextLabel") then label else nil
end

local function setLights(gate: Gate, open: boolean)
	local green = Theme.color(LOOK.OpenLight)
	for _, light in gate.Lights do
		light.Color = if open then green else gate.LightColor[light]
	end
end

local function setBarrier(gate: Gate, lowered: boolean)
	gate.Lowered = lowered
	for _, part in gate.Parts do
		part.CFrame = if lowered then gate.Base[part] - Vector3.yAxis * gate.Drop else gate.Base[part]
		part.CanCollide = gate.Collide[part] and not lowered
		part.LocalTransparencyModifier = if lowered then 1 else 0
	end
end

local function refreshSign(gate: Gate)
	local label = bestLabel(gate.Model)
	if label then
		label.Text = Copy.named(Text.Gate.Best, { speed = Copy.fillNumber(bestSpeed()) })
		label.Visible = not isOpen(gate.District)
	end
end

local function play(gate: Gate)
	gate.Playing = true
	celebrate[gate.District] = nil
	played[gate.District] = (played[gate.District] or 0) + 1
	local model = gate.Model
	local color = Color3.fromHex(Districts.ById[gate.District].Palette.Primary)
	local center, size = model:GetBoundingBox()
	local reduced = Motion.isReduced()
	for _, part in gate.Parts do
		part.CanCollide = false
	end
	task.spawn(function()
		local scanners = {}
		for _, item in model:GetDescendants() do
			if item:IsA("BasePart") and item:HasTag(GATES.ScannerTag) then
				table.insert(scanners, { Part = item, Transparency = item.Transparency })
			end
		end
		for _ = 1, LOOK.ScanFlashes do
			for _, scanner in scanners do
				scanner.Part.Transparency = 1
			end
			task.wait(LOOK.ScanSeconds)
			for _, scanner in scanners do
				scanner.Part.Transparency = scanner.Transparency
			end
			task.wait(LOOK.ScanSeconds)
		end
		local green = Theme.color(LOOK.OpenLight)
		local ordered = table.clone(gate.Lights)
		table.sort(ordered, function(a: BasePart, b: BasePart)
			return (a:GetAttribute("Index") or 0) < (b:GetAttribute("Index") or 0)
		end)
		for _, light in ordered do
			light.Color = green
			task.wait(LOOK.SweepSeconds / math.max(#ordered, 1))
		end
	end)
	task.delay(LOOK.DropDelaySeconds, function()
		local info = TweenInfo.new(if reduced then 0 else LOOK.DropSeconds, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		for _, part in gate.Parts do
			TweenService:Create(part, info, { CFrame = gate.Base[part] - Vector3.yAxis * gate.Drop }):Play()
		end
		task.wait(if reduced then 0 else LOOK.DropSeconds)
		setBarrier(gate, true)
		gate.Playing = false
		refreshSign(gate)
	end)
	task.delay(LOOK.ShellDelaySeconds, function()
		local pop = model.PrimaryPart
		if pop then
			Sfx.play(LOOK.Pop, pop)
		end
		local top = center.Position.Y + size.Y / 2
		local half = size.X / 2 * LOOK.ShellSpreadShare
		for index = 1, LOOK.Shells do
			local across = -half + (index - 0.5) / LOOK.Shells * half * 2
			local rise = LOOK.ShellRiseStuds[1] + math.random() * (LOOK.ShellRiseStuds[2] - LOOK.ShellRiseStuds[1])
			local at = (center * CFrame.new(across, 0, 0)).Position
			Vfx.shell(Vector3.new(at.X, top + rise, at.Z), color)
			task.wait(LOOK.ShellEverySeconds)
		end
	end)
end

local function refresh(gate: Gate)
	if gate.Playing then
		return
	end
	local open = isOpen(gate.District)
	if open and celebrate[gate.District] and not gate.Lowered then
		play(gate)
		return
	end
	if open ~= gate.Lowered then
		setBarrier(gate, open)
	end
	setLights(gate, open)
	refreshSign(gate)
end

local function add(item: Instance)
	if not item:IsA("Model") or gates[item] then
		return
	end
	local district = item:GetAttribute("District")
	if type(district) ~= "string" then
		return
	end
	local barrier = item:FindFirstChild("Barrier")
	local gate: Gate = {
		Model = item,
		District = district,
		Parts = {},
		Base = {},
		Collide = {},
		Lights = {},
		LightColor = {},
		Drop = 0,
		Lowered = false,
		Playing = false,
	}
	if barrier and barrier:IsA("Model") then
		local _, size = barrier:GetBoundingBox()
		gate.Drop = size.Y + LOOK.SinkStuds
		for _, part in barrier:GetDescendants() do
			if part:IsA("BasePart") then
				table.insert(gate.Parts, part)
				gate.Base[part] = part.CFrame
				gate.Collide[part] = part.CanCollide
			end
		end
	end
	for _, part in item:GetDescendants() do
		if part:IsA("BasePart") and part:HasTag(GATES.LightTag) then
			table.insert(gate.Lights, part)
			gate.LightColor[part] = part.Color
		end
	end
	gates[item] = gate
	refresh(gate)
end

local function remove(item: Instance)
	gates[item :: Model] = nil
end

local function refreshAll()
	for _, gate in gates do
		refresh(gate)
	end
end

local function opened(district: string)
	local row = Districts.ById[district]
	if not row then
		return
	end
	celebrate[district] = true
	NotificationController.banner(Copy.named(Text.Gate.Opened, { district = row.Name }), "good", LOOK.BannerSeconds, LOOK.BannerGlyph)
	Sfx.play(LOOK.Sting, nil, "Ui")
	refreshAll()
end

local function describe(): { any }
	local list = {}
	for model, gate in gates do
		local label = bestLabel(model)
		table.insert(list, {
			District = gate.District,
			Lowered = gate.Lowered,
			Playing = gate.Playing,
			Collides = #gate.Parts > 0 and gate.Parts[1].CanCollide,
			Best = if label then label.Text else nil,
			BestShown = if label then label.Visible else nil,
			Light = if gate.Lights[1] then gate.Lights[1].Color:ToHex() else nil,
			Played = played[gate.District] or 0,
		})
	end
	return list
end

function GateController.init()
	ClientTestBus.register("gates", function()
		return { Gates = describe(), Pending = celebrate, Best = bestSpeed() }
	end)
end

function GateController.start()
	table.insert(connections, Net.listen("GateOpened", opened))
	table.insert(connections, StateController.observe("UnlockedDistricts", function()
		task.delay(PATCH_WAIT_SECONDS, refreshAll)
	end))
	table.insert(connections, StateController.observe({ "Vehicles", "Owned" }, function()
		for _, gate in gates do
			refreshSign(gate)
		end
	end))
	table.insert(connections, CollectionService:GetInstanceAddedSignal(GATES.Tag):Connect(add))
	table.insert(connections, CollectionService:GetInstanceRemovedSignal(GATES.Tag):Connect(remove))
	for _, item in CollectionService:GetTagged(GATES.Tag) do
		add(item)
	end
end

function GateController.stop()
	for _, connection in connections do
		if type(connection) == "function" then
			connection()
		elseif typeof(connection) == "RBXScriptConnection" then
			connection:Disconnect()
		elseif type(connection) == "table" and connection.Disconnect then
			connection:Disconnect()
		end
	end
	table.clear(connections)
	table.clear(gates)
end

return GateController
