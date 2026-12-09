--!strict
-- The admin's own tools: who may open the Admin screen, the debug lines it turns on, and the fireworks everyone sees.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Stats = game:GetService("Stats")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local Copy = require(Shared.Copy)
local Format = require(Shared.Format)
local Net = require(Shared.Net)
local Admin = require(Shared.Config.Admin) :: any
local Game = require(Shared.Config.Game) :: any
local Text = require(Shared.Config.Text) :: any
local VfxConfig = require(Shared.Config.Vfx) :: any
local UI = script.Parent.Parent:WaitForChild("UI")
local Layers = require(UI.Layers)
local Make = require(UI.Make)
local Sfx = require(UI.Sfx)
local Theme = require(UI.Theme)
local Vfx = require(UI.Vfx)
local ClientTestBus = require(script.Parent.ClientTestBus)
local StateController = require(script.Parent.StateController)

local AdminTools = {}

local L = Text.AdminScreen.Lines
local FILL = "Paper"
local OVERLAYS = { "economy_overlay", "show_zones", "streaming_stats" }
local FIREWORKS = VfxConfig.Fireworks

local shown: { [string]: boolean } = {}
local box: Frame? = nil
local lines: { [string]: { TextLabel } } = {}
local ticker: thread? = nil
local frames = 0
local frameClock = os.clock()
local fps = 0
local stepped: RBXScriptConnection? = nil

function AdminTools.isAdmin(): boolean
	return RunService:IsStudio() or table.find(Game.AdminUserIds, Players.LocalPlayer.UserId) ~= nil
end

local function number(value: any): string
	return Format.number(if type(value) == "number" then value else 0)
end

local function content(name: string): { string }
	if name == "economy_overlay" then
		local boosts: { string } = {}
		for id, on in StateController.getWorld("Boosts") or {} do
			if on == true then
				table.insert(boosts, id)
			end
		end
		table.sort(boosts)
		return {
			Copy.named(L.Income, { rate = Format.cash(StateController.get({ "Session", "Income" }) or 0) }),
			Copy.named(L.Wallet, { cash = Format.cash(StateController.get("Cash") or 0), gems = number(StateController.get("Gems")) }),
			Copy.named(L.Tokens, { boss = number(StateController.get("BossTokens")), festival = number(StateController.get("FestivalTokens")) }),
			Copy.named(L.Boosts, { boosts = if #boosts > 0 then table.concat(boosts, ", ") else L.None }),
		}
	elseif name == "show_zones" then
		local character = Players.LocalPlayer.Character
		local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		local at = if root then root.Position else Vector3.zero
		return {
			Copy.named(L.Zone, { zone = tostring(StateController.get({ "Session", "Zone" }) or L.None) }),
			Copy.named(L.Position, { x = tostring(math.round(at.X)), y = tostring(math.round(at.Y)), z = tostring(math.round(at.Z)) }),
		}
	end
	return {
		Copy.named(L.Frames, { fps = number(math.round(fps)), ping = number(math.round(Players.LocalPlayer:GetNetworkPing() * 1000)) }),
		Copy.named(L.Memory, { memory = number(math.round(Stats:GetTotalMemoryUsageMb())), instances = number(Stats.InstanceCount) }),
		Copy.named(L.Streaming, { streaming = if workspace.StreamingEnabled then L.On else L.Off }),
	}
end

local function refresh()
	local frame = box
	if not frame then
		return
	end
	local order = 0
	for _, name in OVERLAYS do
		local texts = if shown[name] then content(name) else {}
		local labels = lines[name] or {}
		lines[name] = labels
		for index, text in texts do
			order += 1
			local label = labels[index]
			if not label then
				label = Make.label("", { Size = "Body", Font = "Body", Text = "Ink", On = FILL }, { Name = name .. index }, frame)
				labels[index] = label
			end
			label.Text = text
			label.LayoutOrder = order
		end
		for index = #labels, #texts + 1, -1 do
			labels[index]:Destroy()
			labels[index] = nil
		end
	end
	frame.Visible = order > 0
end

local function ensureBox(): Frame
	if box then
		return box
	end
	local frame = Make.fill(FILL, {
		Name = "AdminLines",
		-- Above the quick buttons: at the left middle it covered the wallet.
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, Theme.Space.L, 1, -Theme.Component.AdminOverlayBottom),
		Size = UDim2.fromOffset(Theme.Component.AdminOverlayWidth, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		Visible = false,
	}, Layers.root("Toasts"))
	Make.corner(frame, "Medium")
	Make.stroke(frame, "Thin", "Ink")
	Make.padding(frame, Theme.Space.M)
	Make.list(frame, "V", Theme.Space.XS)
	box = frame
	return frame
end

function AdminTools.setOverlay(name: string, on: boolean)
	if not table.find(OVERLAYS, name) then
		return
	end
	shown[name] = on
	ensureBox()
	local any = false
	for _, other in OVERLAYS do
		any = any or shown[other] == true
	end
	if any and not ticker then
		stepped = RunService.RenderStepped:Connect(function()
			frames += 1
			local now = os.clock()
			if now - frameClock >= 1 then
				fps = frames / (now - frameClock)
				frames = 0
				frameClock = now
			end
		end)
		ticker = task.spawn(function()
			while true do
				refresh()
				task.wait(Admin.OverlayRefreshSeconds)
			end
		end)
	elseif not any and ticker then
		task.cancel(ticker)
		ticker = nil
		if stepped then
			stepped:Disconnect()
			stepped = nil
		end
	end
	refresh()
end

function AdminTools.overlay(name: string): boolean
	return shown[name] == true
end

local function fireworks(at: Vector3)
	Sfx.play(FIREWORKS.Pop)
	for index = 1, FIREWORKS.Shells do
		local angle = math.random() * 2 * math.pi
		local out = math.random() * FIREWORKS.SpreadStuds / 2
		local rise = FIREWORKS.RiseStuds[1] + math.random() * (FIREWORKS.RiseStuds[2] - FIREWORKS.RiseStuds[1])
		local color = Theme.color(FIREWORKS.Colors[(index - 1) % #FIREWORKS.Colors + 1])
		Vfx.shell(at + Vector3.new(math.cos(angle) * out, rise, math.sin(angle) * out), color)
		task.wait(FIREWORKS.EverySeconds)
	end
end

function AdminTools.init()
	ClientTestBus.register("adminOverlay", function(arguments: ClientTestBus.Arguments)
		AdminTools.setOverlay(tostring(arguments.Name), arguments.On == true)
		local texts = {}
		for _, label in (box and box:GetChildren() or {}) :: { Instance } do
			if label:IsA("TextLabel") then
				table.insert(texts, label.Text)
			end
		end
		return texts
	end)
end

function AdminTools.start()
	Net.listen("Fireworks", function(at: any)
		if typeof(at) == "Vector3" then
			task.spawn(fireworks, at)
		end
	end)
end

function AdminTools.stop()
	for _, name in OVERLAYS do
		shown[name] = false
	end
	if ticker then
		task.cancel(ticker)
		ticker = nil
	end
	if stepped then
		stepped:Disconnect()
		stepped = nil
	end
end

return AdminTools
