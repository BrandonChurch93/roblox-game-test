--!strict
local UI = script.Parent.Parent:WaitForChild("UI")
local Layers = require(UI.Layers)
local Make = require(UI.Make)
local Motion = require(UI.Motion)
local Theme = require(UI.Theme)
local Banner = require(UI.Components.Banner)
local Toast = require(UI.Components.Toast)
local ClientTestBus = require(script.Parent.ClientTestBus)
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Source"):WaitForChild("Shared")
local Copy = require(Shared.Copy)
local Format = require(Shared.Format)
local Net = require(Shared.Net)
local JobRules = require(Shared.Config.JobRules) :: any
local Text = require(Shared.Config.Text) :: any

local NotificationController = {}

local COMPONENT = Theme.Component
local NOTICE_TONES: { [string]: Toast.Tone } = {
	["Eggs.Delivered"] = "good",
	["Eggs.DeliveredMany"] = "good",
	["Eggs.OverflowSold"] = "cash",
	["Eggs.Sold"] = "cash",
	["Eggs.Returned"] = "bad",
	["Guardian.Bonked"] = "bad",
	["Guardian.BonkedOne"] = "bad",
	["Gate.TurnedBack"] = "bad",
	["Gate.TurnedBackRank"] = "bad",
	["Sprint.LevelUp"] = "good",
	["WelcomeBack.Claimed"] = "cash",
	["Eggs.GoldenNest"] = "good",
	["Eggs.GoldenSoon"] = "info",
	["Eggs.DropLocked"] = "bad",
	["Showcase.Scored"] = "good",
	["Showcase.Saved"] = "good",
	["Showcase.Bounty"] = "cash",
	["Showcase.Returned"] = "good",
	["Showcase.LockOn"] = "good",
	["Showcase.Carrying"] = "info",
	["Showcase.LockRecharge"] = "info",
	["Showcase.OwnerLeft"] = "info",
	["Showcase.Lost"] = "bad",
	["Showcase.BonkedCarrier"] = "bad",
	["Showcase.ResidentCaught"] = "bad",
	["Showcase.EggKnocked"] = "bad",
	["Showcase.LeftLoop"] = "bad",
	["Showcase.StorageFullHome"] = "bad",
	["Showcase.OnFoot"] = "bad",
	["Showcase.HandsFull"] = "bad",
	["Showcase.Cooldown"] = "bad",
	["Showcase.Revisit"] = "bad",
	["Showcase.TooFar"] = "bad",
	["Showcase.MovedAway"] = "bad",
	["Showcase.LockedOut"] = "bad",
	["Showcase.LockOffPlot"] = "bad",
	["Showcase.CarrierOnFoot"] = "bad",
	["Showcase.GoHomeEggs"] = "bad",
	["Showcase.GoHomeBusy"] = "bad",
	["Travel.Arrived"] = "good",
	["Travel.Locked"] = "bad",
	["Travel.Here"] = "info",
	["Vehicle.HotEgg"] = "bad",
	["Vehicle.Driving"] = "bad",
	["Roles.Switched"] = "good",
	["Roles.Mastered"] = "good",
	["Roles.Cooldown"] = "bad",
	["Roles.Busy"] = "bad",
	["Roles.CarForRole"] = "bad",
	["Jobs.Paid"] = "cash",
	["Jobs.Loop"] = "cash",
	["Jobs.FreeEgg"] = "good",
	["Calls.Result.SneakCaught"] = "cash",
	["Calls.Result.SneakHelped"] = "cash",
	["Calls.Result.FireOut"] = "cash",
	["Calls.Result.PetHome"] = "cash",
	["Calls.Result.SneakGone"] = "bad",
	["Calls.Result.FireGone"] = "bad",
	["Calls.Result.PetGone"] = "bad",
	["Daily.Claimed"] = "good",
	["Home.Styled"] = "good",
	["Daily.VipClaimed"] = "good",
	["Playtime.Claimed"] = "good",
	["Codes.Redeemed"] = "good",
	["Codes.Used"] = "bad",
	["Codes.Unknown"] = "bad",
	["Potion.Used"] = "good",
	["Potion.Bought"] = "good",
	["Potion.None"] = "bad",
	["Potion.Gems"] = "bad",
	["Group.Pet"] = "good",
	["Quests.Done"] = "good",
	["Quests.Claimed"] = "good",
	["Titles.Gained"] = "good",
	["Season.Claimed"] = "good",
	["Season.Tier"] = "good",
	["Season.Premium"] = "good",
	["Rank.Up"] = "good",
	["Rank.UpGems"] = "good",
	["Rank.Busy"] = "bad",
	["Trade.Done"] = "good",
	["Trade.NoRoom"] = "bad",
	["Pets.Sold"] = "cash",
	["Pets.SoldOne"] = "cash",
	["Pets.Favorite"] = "bad",
	["Pets.Bonded"] = "bad",
	["Pets.FuseMismatch"] = "bad",
	["Pets.FuseTop"] = "bad",
	["Pets.FavoritesFull"] = "bad",
	["Shop.Cash"] = "cash",
	["Shop.Eggs"] = "good",
	["Shop.Boost"] = "good",
	["Shop.HatchNow"] = "good",
	["Shop.Sprint"] = "good",
	["Shop.Lockdown"] = "good",
	["Shop.Stand"] = "good",
	["Shop.Storage"] = "good",
	["Shop.Starter"] = "good",
	["Shop.Gifted"] = "good",
	["Shop.GiftReceived"] = "good",
	["Shop.Thanked"] = "good",
	["Shop.MemberOn"] = "good",
	["KeyChest.Claimed"] = "cash",
}
local NOTICE_PREFIX_TONES: { [string]: Toast.Tone } = {
	["Showcase.Refused."] = "bad",
	["Calls.Reasons."] = "bad",
	["Trade.Refused."] = "bad",
	["Trade.Pet."] = "bad",
}
-- Job notices that are not pay, a start or a free egg are refusals.
local JOB_INFO: { [string]: boolean } = { ["Jobs.Started"] = true, ["Jobs.Quit"] = true }
local JOB_PREFIX = "Jobs."
-- A bonk is a comic beat, not an error: it wears the pop's star, not the warning triangle (G6.1 grab round 7).
local NOTICE_GLYPHS: { [string]: string } = {
	["Guardian.Bonked"] = "star",
	["Guardian.BonkedOne"] = "star",
	["Showcase.BonkedCarrier"] = "star",
	["Showcase.ResidentCaught"] = "star",
	["Showcase.EggKnocked"] = "star",
	["Showcase.Saved"] = "mallet",
	["Showcase.Scored"] = "paw",
	["Showcase.Carrying"] = "paw",
	["Showcase.Lost"] = "paw",
	["Showcase.Returned"] = "paw",
	["Showcase.LockOn"] = "lock",
	["Showcase.LockRecharge"] = "lock",
	["Travel.Arrived"] = "pin",
	["Home.Styled"] = "home",
	["Eggs.GoldenNest"] = "egg",
	["Eggs.GoldenSoon"] = "egg",
	["Roles.Switched"] = "people",
	["Roles.Cooldown"] = "clock",
	["Roles.Mastered"] = "trophy",
	["Roles.MasteryWaits"] = "paw",
	["Jobs.Paid"] = "coin",
	["Jobs.Loop"] = "badge",
	["Jobs.FreeEgg"] = "egg",
	["Jobs.Ran"] = "paw",
	["Calls.Result.SneakCaught"] = "eye",
	["Calls.Result.SneakHelped"] = "eye",
	["Calls.Result.SneakGone"] = "eye",
	["Calls.Result.FireOut"] = "flame",
	["Calls.Result.FireGone"] = "flame",
	["Calls.Result.PetHome"] = "search",
	["Calls.Result.PetGone"] = "search",
	["Calls.Reasons.NotFirefighter"] = "flame",
	["Calls.Reasons.CarryingLostPet"] = "search",
	["Daily.Claimed"] = "calendar",
	["Daily.VipClaimed"] = "crown",
	["Daily.Waits"] = "clock",
	["Playtime.Claimed"] = "gift",
	["Playtime.Waits"] = "clock",
	["Codes.Redeemed"] = "gift",
	["Potion.Used"] = "potion",
	["Potion.Bought"] = "potion",
	["Potion.None"] = "potion",
	["Group.Pet"] = "paw",
	["Quests.Done"] = "scroll",
	["Quests.Claimed"] = "gem",
	["Titles.Gained"] = "badge",
	["Season.Claimed"] = "star",
	["Season.Tier"] = "star",
	["Season.Premium"] = "crown",
	["Rank.Up"] = "trophy",
	["Rank.UpGems"] = "trophy",
	["Trade.Asked"] = "swap",
	["Trade.Opened"] = "swap",
	["Trade.Done"] = "swap",
	["Trade.Changed"] = "swap",
	["Pets.FavoritesFull"] = "star",
	["Shop.Cash"] = "coin",
	["Shop.Eggs"] = "egg",
	["Shop.Boost"] = "bolt",
	["Shop.HatchNow"] = "egg",
	["Shop.Sprint"] = "shoe",
	["Shop.Lockdown"] = "lock",
	["Shop.Stand"] = "paw",
	["Shop.Storage"] = "paw",
	["Shop.Starter"] = "gift",
	["Shop.Gifted"] = "gift",
	["Shop.GiftReceived"] = "gift",
	["Shop.Thanked"] = "heart",
	["Shop.MemberOn"] = "key",
	["Shop.MemberEnded"] = "key",
	["KeyChest.Claimed"] = "key",
}
-- These notices name one job; they wear that job's glyph.
local JOB_GLYPH_NOTICES: { [string]: boolean } = { ["Jobs.Started"] = true, ["Jobs.Quit"] = true }

local function glyphOf(key: string, values: { [string]: any }?): string?
	if JOB_GLYPH_NOTICES[key] and values and type(values.id) == "string" then
		return JobRules.Glyphs[values.id]
	end
	return NOTICE_GLYPHS[key]
end

local function toneOf(key: string): Toast.Tone
	local tone = NOTICE_TONES[key]
	if tone then
		return tone
	end
	for prefix, prefixTone in NOTICE_PREFIX_TONES do
		if string.sub(key, 1, #prefix) == prefix then
			return prefixTone
		end
	end
	if string.sub(key, 1, #JOB_PREFIX) == JOB_PREFIX and not JOB_INFO[key] then
		return "bad"
	end
	return "info"
end

local stack: Frame? = nil
local bannerHolder: Frame? = nil
local toasts: { Toast.Toast } = {}
local banner: Banner.Banner? = nil
local bannerToken = 0
local order = 0
local shown = 0

local function drop(toast: Toast.Toast)
	local index = table.find(toasts, toast)
	if index then
		table.remove(toasts, index)
		toast:dismiss()
	end
end

function NotificationController.toast(text: string, tone: Toast.Tone?, glyph: string?)
	order += 1
	shown += 1
	local toast = Toast.new({ Text = text, Tone = tone, Glyph = glyph, Parent = stack, LayoutOrder = order })
	table.insert(toasts, toast)
	while #toasts > Theme.ToastMaxVisible do
		drop(toasts[1])
	end
	task.delay(Theme.ToastSeconds, drop, toast)
end

function NotificationController.banner(text: string, tone: Banner.Tone?, seconds: number?, glyph: (string | false)?): Banner.Banner
	NotificationController.clearBanner()
	bannerToken += 1
	local mine = bannerToken
	local made = Banner.new({ Text = text, Tone = tone, Glyph = glyph, Parent = bannerHolder })
	banner = made
	local life = seconds or COMPONENT.BannerSeconds
	if life > 0 then
		task.delay(life, function()
			if bannerToken == mine then
				NotificationController.clearBanner()
			end
		end)
	end
	return made
end

function NotificationController.current(): Banner.Banner?
	return banner
end

function NotificationController.clearBanner()
	if banner then
		banner:dismiss()
		banner = nil
	end
end

function NotificationController.setBottomOffset(offset: number)
	if stack and stack.Position.Y.Offset ~= -offset then
		Motion.tween(stack, Theme.Motion.Fast, { Position = UDim2.new(0.5, 0, 1, -offset) })
	end
end

-- A card that sits under the banner and moves with it, such as a trade ask.
function NotificationController.attachTop(instance: GuiObject, order: number)
	instance.LayoutOrder = order
	instance.Parent = bannerHolder
end

function NotificationController.setTopOffset(offset: number)
	if bannerHolder then
		bannerHolder.Position = UDim2.new(0.5, 0, 0, offset)
	end
end

function NotificationController.counts(): { Visible: number, Shown: number, Banner: boolean }
	return { Visible = #toasts, Shown = shown, Banner = banner ~= nil }
end

function NotificationController.init()
	local root = Layers.root("Toasts")
	local created = Make.frame({
		Name = "Stack",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -COMPONENT.ToastBottomOffset),
		AutomaticSize = Enum.AutomaticSize.XY,
	}, root)
	Make.list(created, "V", Theme.Space.S, {
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		VerticalAlignment = Enum.VerticalAlignment.Bottom,
	})
	stack = created
	local holder = Make.frame({
		Name = "Banner",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, COMPONENT.BannerTopOffset),
		AutomaticSize = Enum.AutomaticSize.XY,
	}, root)
	Make.list(holder, "V", 0, { HorizontalAlignment = Enum.HorizontalAlignment.Center })
	bannerHolder = holder

	ClientTestBus.register("toast", function(arguments: ClientTestBus.Arguments)
		NotificationController.toast(arguments.Text, arguments.Tone, arguments.Glyph)
		return NotificationController.counts()
	end)
	ClientTestBus.register("banner", function(arguments: ClientTestBus.Arguments)
		if arguments.Text == nil then
			NotificationController.clearBanner()
		else
			NotificationController.banner(arguments.Text, arguments.Tone, arguments.Seconds, arguments.Glyph)
		end
		return NotificationController.counts()
	end)
end

function NotificationController.text(key: string, values: { [string]: any }?): string?
	local node: any = Text
	for _, part in string.split(key, ".") do
		if type(node) ~= "table" then
			return nil
		end
		node = node[part]
	end
	if type(node) ~= "string" then
		return nil
	end
	local filled: { [string]: string } = {}
	for name, value in values or {} do
		if (name == "price" or name == "amount") and type(value) == "number" then
			filled[name] = Format.cash(value)
		elseif type(value) == "number" then
			filled[name] = Format.number(value)
		else
			filled[name] = tostring(value)
		end
	end
	return Copy.named(node, filled)
end

function NotificationController.start()
	Net.listen("Notice", function(key: string, values: { [string]: any }?)
		local text = NotificationController.text(key, values)
		if text then
			NotificationController.toast(text, toneOf(key), glyphOf(key, values))
		end
	end)
end

return NotificationController
