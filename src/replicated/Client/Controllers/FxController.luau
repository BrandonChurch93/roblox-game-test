--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local Net = require(Shared.Net)
local Config = require(Shared.Config.Vfx) :: any
local UI = script.Parent.Parent:WaitForChild("UI")
local Preview = require(UI.Preview)
local Vfx = require(UI.Vfx)
local ClientTestBus = require(script.Parent.ClientTestBus)
local HudController = require(script.Parent.HudController)
local RevealController = require(script.Parent.RevealController)
local StateController = require(script.Parent.StateController)

local FxController = {}

local HOMES_FOLDER = "Homes"
local INCUBATOR = "Incubator"
local STAND = "Stand"
local SHOWCASE = "showcase"
local SALE_NOTICES = { ["Eggs.Sold"] = true, ["Eggs.OverflowSold"] = true, ["Pets.Sold"] = true, ["Pets.SoldOne"] = true }

local player = Players.LocalPlayer
local connections: { any } = {}
local running = false
local ticks = 0

local function homeOf(userId: number): Model?
	local plot = StateController.getPublic(userId, { "Plot" })
	local runtime = workspace:FindFirstChild("Runtime")
	local homes = runtime and runtime:FindFirstChild(HOMES_FOLDER)
	local found = type(plot) == "number" and homes and homes:FindFirstChild(string.format("Plot%02d", plot))
	return if found and found:IsA("Model") then found else nil
end

local function slotModel(home: Model, name: string, slot: number): Model?
	for _, item in home:GetDescendants() do
		if item.Name == name and item:IsA("Model") and item:GetAttribute("Slot") == slot then
			return item
		end
	end
	return nil
end

local function incubatorAt(userId: number, slot: number?): Vector3?
	local home = homeOf(userId)
	local model = home and type(slot) == "number" and slotModel(home, INCUBATOR, slot)
	return if model then model:GetPivot().Position else nil
end

local function rootPosition(): Vector3?
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return if root and root:IsA("BasePart") then root.Position else nil
end

local function onHatchClosed(hatch: RevealController.Hatch)
	if hatch.From then
		return
	end
	local at = incubatorAt(player.UserId, hatch.Incubator)
	if at then
		Vfx.hatch(at, Preview.rarity(hatch.Pet))
	end
end

local function onSkyBeam(userId: any, slot: any, rarityId: any)
	if type(userId) ~= "number" or type(rarityId) ~= "string" or not Vfx.wantsBeam(rarityId) then
		return
	end
	local at = incubatorAt(userId, if type(slot) == "number" then slot else nil)
	if at then
		Vfx.skyBeam(at, rarityId)
	end
end

local function onNotice(key: any)
	if type(key) ~= "string" or not SALE_NOTICES[key] then
		return
	end
	local from = rootPosition()
	if not from then
		return
	end
	Vfx.coinBurst(from)
	local wallet = HudController.regions().Wallet
	if wallet and wallet.Visible then
		Vfx.coinStream(from, wallet)
	end
end

-- Showcase pets near the player show what they earned since the last tick.
local function standTick(): number
	local home = homeOf(player.UserId)
	local from = rootPosition()
	if not (home and from) then
		return 0
	end
	local config = Config.StandTick
	local pets = StateController.get("Pets") or {}
	local reach = StateController.get("Reach") or 1
	local multiplier = StateController.get({ "Session", "Multiplier" }) or 1
	local shown = 0
	-- The public slots leave out a pet that is being carried away, so its empty stand earns no tick (loop pass 1: a "+$30" on a robbed stand).
	local onStands = StateController.getPublic(player.UserId, { "Slots" }) or {}
	local standing: { [string]: boolean } = {}
	for _, row in onStands do
		if type(row) == "table" and row.Uid then
			standing[row.Uid] = true
		end
	end
	for uid, record in pets do
		if shown >= config.MaxPerTick then
			break
		end
		local slot = type(record) == "table" and record.Slot
		if slot and slot.Kind == SHOWCASE and standing[uid] then
			local stand = slotModel(home, STAND, slot.Index)
			local point = stand and stand:FindFirstChild("PetPoint", true)
			if point and point:IsA("Attachment") and (point.WorldPosition - from).Magnitude <= config.RangeStuds then
				local amount = Preview.income(record, reach, multiplier) * config.Seconds
				if amount > 0 then
					task.delay(shown * config.StaggerSeconds, Vfx.cashTick, point, amount)
					shown += 1
				end
			end
		end
	end
	return shown
end

function FxController.init()
	ClientTestBus.register("vfx", function(arguments: ClientTestBus.Arguments)
		local effect = arguments.Effect
		local at = rootPosition() or Vector3.zero
		if effect == "coins" then
			onNotice("Eggs.Sold")
		elseif effect == "hatch" then
			local spot = incubatorAt(player.UserId, arguments.Incubator or 1) or at
			Vfx.hatch(spot, arguments.Rarity or "Common")
		elseif effect == "beam" then
			onSkyBeam(player.UserId, arguments.Incubator or 1, arguments.Rarity or "Mythic")
		elseif effect == "stars" then
			local character = player.Character
			if character then
				Vfx.stars(character, arguments.Seconds or 3)
			end
		elseif effect == "bonk" then
			local character = player.Character
			local follow = if arguments.Follow and character then character:FindFirstChild("HumanoidRootPart") :: BasePart? else nil
			-- The bus carries points as { x, y, z } lists.
			local function point(list: any): Vector3
				return if type(list) == "table" then Vector3.new(list[1], list[2], list[3]) else at
			end
			Vfx.bonkHit(point(arguments.At), point(arguments.From), arguments.Hold, follow)
		elseif effect == "tick" then
			return { Shown = standTick(), Counts = Vfx.counts() }
		end
		return { Counts = Vfx.counts(), Ticks = ticks }
	end)
end

function FxController.start()
	running = true
	table.insert(connections, RevealController.Closed:Connect(onHatchClosed))
	table.insert(connections, Net.listen("SkyBeam", onSkyBeam))
	table.insert(connections, Net.listen("Notice", onNotice))
	task.spawn(function()
		while running do
			task.wait(Config.StandTick.Seconds)
			if running then
				ticks += standTick()
			end
		end
	end)
end

function FxController.stop()
	running = false
	for _, connection in connections do
		connection:Disconnect()
	end
	table.clear(connections)
end

return FxController
