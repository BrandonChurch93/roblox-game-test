--!strict
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local Net = require(Shared.Net)
local InputConfig = require(Shared.Config.Input) :: any
local ThemeConfig = require(Shared.Config.Theme) :: any
local Client = script.Parent.Parent
local UI = Client:WaitForChild("UI")
local Glyph = require(UI.Glyph)
local Layers = require(UI.Layers)
local Make = require(UI.Make)
local Motion = require(UI.Motion)
local Theme = require(UI.Theme)
local UiSound = require(UI.UiSound)
local IconButton = require(UI.Components.IconButton)
local Controllers = script.Parent
local InputController = require(Controllers.InputController)
local UIController = require(Controllers.UIController)
local ClientTestBus = require(Controllers.ClientTestBus)

local ReactionController = {}

local LOOK = ThemeConfig.Reaction
local REACTIONS: { string } = ThemeConfig.Reactions
local BUBBLE_NAME = "ReactionBubble"

type Wheel = { Root: Frame, Buttons: { IconButton.IconButton } }

local wheel: Wheel? = nil
local connections: { any } = {}
local bubbles: { [number]: { Gui: BillboardGui, Ticket: number, Id: string } } = {}
local ticket = 0

local function closeWheel()
	local current = wheel
	if not current then
		return
	end
	wheel = nil
	for _, button in current.Buttons do
		button:Destroy()
	end
	current.Root:Destroy()
	if GuiService.SelectedObject and not GuiService.SelectedObject:IsDescendantOf(game) then
		GuiService.SelectedObject = nil
	end
end

local function pick(id: string)
	closeWheel()
	Net.send("React", id)
end

local function openEmotes()
	closeWheel()
	-- Roblox's own menu; it may refuse when the place turns emotes off, and nothing else depends on it.
	pcall(function()
		GuiService:SetEmotesMenuOpen(true)
	end)
end

local function openWheel()
	if wheel or UIController.current() ~= nil then
		return
	end
	pcall(function()
		if GuiService:GetEmotesMenuOpen() then
			GuiService:SetEmotesMenuOpen(false)
		end
	end)
	local size = LOOK.WheelRadius * 2 + LOOK.ButtonSize
	local root = Make.frame({
		Name = "ReactionWheel",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(size, size),
	}, Layers.root("Overlays"))
	local scale = Make.scale(root, if Motion.isReduced() then 1 else 0.6)
	local backdrop = Make.fill(LOOK.BackdropFill, {
		Name = "Backdrop",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(size + 2 * LOOK.BackdropPadding, size + 2 * LOOK.BackdropPadding),
		BackgroundTransparency = LOOK.BackdropTransparency,
		ZIndex = 0,
	}, root)
	Make.corner(backdrop, "Full")
	local buttons: { IconButton.IconButton } = {}
	local count = #REACTIONS
	for index, id in REACTIONS do
		local angle = (index - 1) / count * 2 * math.pi
		local button = IconButton.new({
			Glyph = id,
			Fill = LOOK.Fill,
			Size = LOOK.ButtonSize,
			Name = id,
			Parent = root,
			OnActivated = function()
				pick(id)
			end,
		})
		button.Instance.AnchorPoint = Vector2.new(0.5, 0.5)
		button.Instance.Position = UDim2.new(0.5, math.sin(angle) * LOOK.WheelRadius, 0.5, -math.cos(angle) * LOOK.WheelRadius)
		table.insert(buttons, button)
	end
	local center = IconButton.new({
		Glyph = LOOK.EmotesGlyph,
		Fill = LOOK.CenterFill,
		Size = LOOK.CenterSize,
		Name = "Emotes",
		Parent = root,
		OnActivated = openEmotes,
	})
	center.Instance.AnchorPoint = Vector2.new(0.5, 0.5)
	center.Instance.Position = UDim2.fromScale(0.5, 0.5)
	table.insert(buttons, center)
	wheel = { Root = root, Buttons = buttons }
	UiSound.play("open")
	if not Motion.isReduced() then
		Motion.tween(scale, LOOK.WheelSeconds, { Scale = 1 }, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
	end
	if InputController.device() == "Gamepad" then
		GuiService.SelectedObject = buttons[1].Hit
	end
end

local lastToggle = 0

local function toggleWheel()
	-- The key can arrive twice in one press: once from the engine's own emote binding, once from the input actions.
	local now = os.clock()
	if now - lastToggle < LOOK.ToggleDebounceSeconds then
		return
	end
	lastToggle = now
	if wheel then
		UiSound.play("close")
		closeWheel()
	else
		openWheel()
	end
end

local WHEEL_KEYS: { [Enum.KeyCode]: boolean } = {}
for _, action in InputConfig.Actions do
	if action.Name == "Reactions" then
		for _, key in action.Keys do
			WHEEL_KEYS[(Enum.KeyCode :: any)[key]] = true
		end
	end
end

-- Roblox's emote menu takes the same key and marks it processed, so the input action never fires: the wheel opens
-- here and the engine's menu is shut a frame later. The wheel's middle button still opens that menu.
local function onKey(input: InputObject)
	if not WHEEL_KEYS[input.KeyCode] or UserInputService:GetFocusedTextBox() then
		return
	end
	toggleWheel()
	-- The engine opens its menu a frame or two after the key and has no signal for it, so watch a short window.
	local started = os.clock()
	local watch: RBXScriptConnection? = nil
	watch = RunService.Heartbeat:Connect(function()
		local ok, open = pcall(function()
			return GuiService:GetEmotesMenuOpen()
		end)
		if ok and open then
			pcall(function()
				GuiService:SetEmotesMenuOpen(false)
			end)
		end
		if (ok and open) or os.clock() - started > LOOK.EngineMenuWatchSeconds then
			(watch :: RBXScriptConnection):Disconnect()
		end
	end)
end

local function headOf(userId: number): BasePart?
	local player = Players:GetPlayerByUserId(userId)
	local character = player and player.Character
	local head = character and character:FindFirstChild("Head")
	return if head and head:IsA("BasePart") then head else nil
end

local function show(userId: number, id: string)
	if type(userId) ~= "number" or type(id) ~= "string" or not table.find(REACTIONS, id) then
		return
	end
	local head = headOf(userId)
	if not head then
		return
	end
	local old = bubbles[userId]
	if old then
		old.Gui:Destroy()
	end
	ticket += 1
	local mine = ticket
	local px = LOOK.BubblePx
	local gui = Make.new("BillboardGui", {
		Name = BUBBLE_NAME,
		Adornee = head,
		Size = UDim2.fromOffset(px, px),
		StudsOffsetWorldSpace = Vector3.new(0, head.Size.Y / 2 + LOOK.LiftStuds, 0),
		MaxDistance = LOOK.MaxDistanceStuds,
		LightInfluence = 0,
		-- An AlwaysOnTop billboard never drew in Studio play (probe 2026-12-08); the bubble sits clear of the head anyway.
		AlwaysOnTop = false,
	}, head)
	local group = Make.new("CanvasGroup", {
		Name = "Group",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
	}, gui)
	local disc = Make.fill(LOOK.Fill, {
		Name = "Disc",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.new(1, -2 * Theme.Stroke.Heavy, 1, -2 * Theme.Stroke.Heavy),
	}, group)
	Make.corner(disc, "Full")
	Make.stroke(disc, "Heavy", LOOK.Stroke)
	local glyph = Glyph.new(id, math.floor(px * LOOK.GlyphShare), Theme.textOn(LOOK.Fill))
	glyph.AnchorPoint = Vector2.new(0.5, 0.5)
	glyph.Position = UDim2.fromScale(0.5, 0.5)
	glyph.Parent = disc
	local scale = Make.scale(disc, if Motion.isReduced() then 1 else 0.4)
	if not Motion.isReduced() then
		Motion.tween(scale, LOOK.PopSeconds, { Scale = 1 }, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
	end
	bubbles[userId] = { Gui = gui, Ticket = mine, Id = id }
	task.delay(ThemeConfig.ReactionSeconds, function()
		local entry = bubbles[userId]
		if not entry or entry.Ticket ~= mine then
			return
		end
		Motion.tween(group, LOOK.FadeSeconds, { GroupTransparency = 1 })
		task.delay(LOOK.FadeSeconds, function()
			local now = bubbles[userId]
			if now and now.Ticket == mine then
				bubbles[userId] = nil
			end
			gui:Destroy()
		end)
	end)
end

function ReactionController.isOpen(): boolean
	return wheel ~= nil
end

function ReactionController.open()
	openWheel()
end

function ReactionController.close()
	closeWheel()
end

function ReactionController.pick(id: string)
	pick(id)
end

function ReactionController.bubble(userId: number): string?
	local entry = bubbles[userId]
	if not entry or not entry.Gui.Parent then
		return nil
	end
	return entry.Id
end

function ReactionController.init()
	ClientTestBus.register("reactions", function(arguments: any)
		local action = type(arguments) == "table" and arguments.Action or nil
		if action == "open" then
			openWheel()
		elseif action == "close" then
			closeWheel()
		elseif action == "pick" and type(arguments.Id) == "string" then
			pick(arguments.Id)
		end
		local current = wheel
		local slots = {}
		if current then
			for _, button in current.Buttons do
				table.insert(slots, button.Instance.Name)
			end
		end
		return { Open = current ~= nil, Slots = slots, Mine = ReactionController.bubble(Players.LocalPlayer.UserId) }
	end)
end

function ReactionController.start()
	table.insert(connections, InputController.on("Reactions", toggleWheel))
	table.insert(connections, UserInputService.InputBegan:Connect(onKey))
	table.insert(connections, InputController.on("Close", closeWheel))
	table.insert(connections, Net.listen("Reacted", show))
	table.insert(connections, Players.PlayerRemoving:Connect(function(player: Player)
		local entry = bubbles[player.UserId]
		if entry then
			entry.Gui:Destroy()
			bubbles[player.UserId] = nil
		end
	end))
end

return ReactionController
