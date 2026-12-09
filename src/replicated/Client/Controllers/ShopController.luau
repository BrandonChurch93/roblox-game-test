--!strict
-- The shop's quiet signs on the HUD: the Starter Pack's one time "New" on the Shop button, a chip per running boost,
-- and a server boost's announcement with its thank you. Nothing here opens a prompt or a screen by itself.
-- A station tap on the Map travels with the Fast Travel pass and opens the Shop at the pass without it.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local Copy = require(Shared.Copy)
local Net = require(Shared.Net)
local ShopRules = require(Shared.ShopRules)
local TutorialFlow = require(Shared.TutorialFlow)
local Monetization = require(Shared.Config.Monetization) :: any
local Text = require(Shared.Config.Text) :: any
local UI = script.Parent.Parent:WaitForChild("UI")
local ShopView = require(UI.ShopView)
local Theme = require(UI.Theme)
local ClientTestBus = require(script.Parent.ClientTestBus)
local HudController = require(script.Parent.HudController)
local MinimapController = require(script.Parent.MinimapController)
local StateController = require(script.Parent.StateController)

local ShopController = {}

local T = Text.ShopScreen
local HUD = Theme.Hud
local SHOP = "Shop"
local SERVER_BOOSTS = { "lucky_hour", "party_cash" }
local FAST_TRAVEL = "fast_travel"

local connections: { RBXScriptConnection } = {}
local releases: { () -> () } = {}
local shownWord: string? = nil
local lastAnnouncement: any = nil
local traveling = false

local function restricted(): boolean
	return StateController.get({ "Session", "Policy", "PaidRandomRestricted" }) ~= false
end

-- After the tutorial, until the first look at the Shop, while the pack is offered and not bought.
local function refreshWord()
	local word: string? = nil
	local tutorial = TutorialFlow.normalize(StateController.get("Tutorial"))
	if tutorial.Done and StateController.get({ "Purchases", "StarterTagSeen" }) ~= true then
		local item = ShopRules.item(Monetization.FeaturedItem)
		if item then
			local offer = ShopView.offer(item, ShopView.context(StateController))
			if not offer.Hidden and not offer.Owned then
				word = T.New
			end
		end
	end
	if word ~= shownWord then
		shownWord = word
		HudController.setRailWord(SHOP, word)
	end
end

function ShopController.boosts(): { any }
	local list = {}
	local now = StateController.serverNow()
	local hideLuck = restricted()
	for id, look in HUD.BoostLooks do
		if look.Luck and hideLuck then
			continue
		end
		local endsAt: number? = nil
		if table.find(SERVER_BOOSTS, id) then
			local ends = StateController.getWorld({ "BoostEnds", id })
			if StateController.getWorld({ "Boosts", id }) == true and type(ends) == "number" and ends > now then
				endsAt = ends
			end
		else
			local left = StateController.get({ "Boosts", id })
			if type(left) == "number" and left > 0 then
				endsAt = now + left
			end
		end
		if endsAt then
			table.insert(list, { Id = id, Glyph = look.Glyph, Fill = look.Fill, EndsAt = endsAt })
		end
	end
	table.sort(list, function(a, b)
		return a.EndsAt < b.EndsAt
	end)
	return list
end

local function refreshBoosts()
	HudController.setBoosts(ShopController.boosts() :: any)
end

-- `{player} started a Lucky Hour.` in the event strip; a restricted player hears nothing of a luck boost.
function ShopController.announce(payload: any)
	if type(payload) ~= "table" or type(payload.Id) ~= "string" then
		return
	end
	local look = HUD.BoostLooks[payload.Id]
	local line = Text.Shop.Started[payload.Id]
	if not line or (look and look.Luck and restricted()) then
		return
	end
	lastAnnouncement = payload
	local boostId = payload.Id
	HudController.strip():showBoost({
		Text = Copy.named(line, { player = tostring(payload.Buyer) }),
		Thanks = if payload.Mine then nil else T.Thanks,
		Sent = T.Thanked,
		OnThanks = if payload.Mine
			then nil
			else function()
				Net.send("ThankBoost", boostId)
			end,
	})
	refreshBoosts()
end

function ShopController.stationChosen(zone: string): boolean
	if not ShopView.hasPass(StateController, FAST_TRAVEL) then
		if ShopView.offered(StateController, FAST_TRAVEL) then
			ShopView.open(FAST_TRAVEL)
		end
		return false
	end
	if traveling then
		return false
	end
	traveling = true
	local ok = Net.request("FastTravel", zone)
	traveling = false
	if ok then
		local UIController = require(script.Parent.UIController) :: any
		UIController.close()
	end
	return ok == true
end

function ShopController.init() end

function ShopController.start()
	refreshWord()
	refreshBoosts()
	for _, path in { { "Tutorial" }, { "Purchases" }, { "Session", "Policy" }, { "Session", "Passes" } } do
		table.insert(releases, StateController.observe(path, refreshWord))
	end
	local boostSet = ShopView.runningBoosts(StateController)
	local function boostsChanged()
		local now = ShopView.runningBoosts(StateController)
		if now ~= boostSet then
			boostSet = now
			refreshBoosts()
		end
	end
	table.insert(releases, StateController.observe({ "Boosts" }, boostsChanged))
	table.insert(releases, StateController.observeWorld({ "Boosts" }, boostsChanged))
	table.insert(releases, StateController.observeWorld({ "BoostEnds" }, refreshBoosts))
	table.insert(releases, StateController.observe({ "Session", "Policy" }, refreshBoosts))
	table.insert(connections, Net.listen("ServerBoost", ShopController.announce))
	table.insert(connections, MinimapController.StationChosen:Connect(function(zone: string)
		task.spawn(ShopController.stationChosen, zone)
	end) :: any)
	ClientTestBus.register("station", function(arguments: any)
		return ShopController.stationChosen(arguments.Zone)
	end)
	ClientTestBus.register("shopHud", function()
		return { Word = shownWord, Boosts = ShopController.boosts(), Announcement = lastAnnouncement }
	end)
	ClientTestBus.register("shopAnnounce", function(arguments: any)
		ShopController.announce(arguments)
		return true
	end)
end

function ShopController.stop()
	for _, connection in connections do
		connection:Disconnect()
	end
	table.clear(connections)
	for _, release in releases do
		release()
	end
	table.clear(releases)
end

return ShopController
