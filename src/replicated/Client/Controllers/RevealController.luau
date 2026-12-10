--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local Format = require(Shared.Format)
local Net = require(Shared.Net)
local Signal = require(Shared.Signal)
local Audio = require(Shared.Config.Audio) :: any
local Balance = require(Shared.Config.Balance) :: any
local Finishes = require(Shared.Config.Finishes) :: any
local Rarities = require(Shared.Config.Rarities) :: any
local Text = require(Shared.Config.Text) :: any
local UI = script.Parent.Parent:WaitForChild("UI")
local Glyph = require(UI.Glyph)
local Layers = require(UI.Layers)
local Make = require(UI.Make)
local Motion = require(UI.Motion)
local Preview = require(UI.Preview)
local Theme = require(UI.Theme)
local Sfx = require(UI.Sfx)
local Chip = require(UI.Components.Chip)
local ClientTestBus = require(script.Parent.ClientTestBus)
local HudController = require(script.Parent.HudController)

local RevealController = {}

export type Hatch = { Uid: string?, Pet: string, Finish: string, Size: string, New: boolean, Egg: string?, Income: number, Incubator: number?, From: string? }

RevealController.Closed = Signal.new() :: Signal.Signal<Hatch>

local COMPONENT = Theme.Component
local FILL = "Paper"
local LONG_ORDER: number = Rarities.ById[Balance.HatchRevealLongFromRarity].Order
local TAU = 2 * math.pi
local GLOW_EGG_SHARE: number = COMPONENT.RevealGlowEggShare
local START_ANGLE = math.rad(COMPONENT.ViewportStartAngle)
local TILT = math.rad(COMPONENT.ViewportTiltDegrees)
local TIERS: { { Rays: number, RayLength: number, RayWidth: number, Glow: number, Rings: number, Sparks: number, Rim: boolean, Spill: boolean, WideBanner: boolean, Scrim: number } } =
	COMPONENT.RevealTiers
local ROOM: number = COMPONENT.RevealViewportRoom
local MAX_GLOW = 0
for _, row in TIERS do
	MAX_GLOW = math.max(MAX_GLOW, row.Glow)
end
local HUD_KEY = "Reveal"

local queue: { Hatch } = {}
local showing: { Hatch: Hatch, Root: Frame, Close: () -> (), StartedAt: number, Seconds: number }? = nil
local shown = 0
local connections: { any } = {}

local function seconds(petId: string): number
	return if Preview.rarityOrder(petId) >= LONG_ORDER then Balance.HatchRevealLongSeconds else Balance.HatchRevealSeconds
end

-- Only what can be seen counts: the hidden root sits at the feet, so a hovering pet framed by its full box sat high in the disc.
local function visibleBox(model: Model): (Vector3, Vector3)
	local pivot = model:GetPivot()
	local low = Vector3.one * math.huge
	local high = -low
	for _, item in model:GetDescendants() do
		if item:IsA("BasePart") and item.Transparency < 1 then
			for _, corner in { Vector3.new(-1, -1, -1), Vector3.new(-1, -1, 1), Vector3.new(-1, 1, -1), Vector3.new(-1, 1, 1), Vector3.new(1, -1, -1), Vector3.new(1, -1, 1), Vector3.new(1, 1, -1), Vector3.new(1, 1, 1) } do
				local point = pivot:PointToObjectSpace(item.CFrame:PointToWorldSpace(corner * item.Size / 2))
				low = low:Min(point)
				high = high:Max(point)
			end
		end
	end
	if low.X > high.X then
		local box, extents = model:GetBoundingBox()
		return box.Position, extents
	end
	return pivot:PointToWorldSpace((low + high) / 2), high - low
end

local function stageModel(world: WorldModel, camera: Camera, model: Model): (CFrame, Vector3)
	model.Parent = world
	local center, extents = visibleBox(model)
	-- Sized by what the camera sees from its start view, so a long pet seen head on still fills its disc; the sway may carry it past the rim for a moment.
	local width = math.abs(math.cos(START_ANGLE)) * extents.X + math.abs(math.sin(START_ANGLE)) * extents.Z
	local radius = math.max(width, extents.Y) / 2
	local distance = radius * ROOM / math.sin(math.rad(COMPONENT.ViewportFieldOfView / 2))
	local facing = model:GetPivot().Rotation
	-- A wide pet framed by its width floated high above the card; aiming above it by the spare height sets every pet's feet on the same line.
	local lift = radius - extents.Y / 2
	camera.CFrame = CFrame.new(center + Vector3.yAxis * lift) * facing * CFrame.Angles(0, START_ANGLE, 0) * CFrame.Angles(TILT, 0, 0) * CFrame.new(0, 0, distance)
	return model:GetPivot(), center
end

local function softDiscs(parent: Instance, color: Color3, config: any, zIndex: number): { Frame }
	local discs: { Frame } = {}
	local steps: number = config.Steps
	for index = 1, steps do
		local share = (index - 1) / math.max(steps - 1, 1)
		local scale = config.To + (config.From - config.To) * share
		local disc = Make.new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(scale, scale),
			BackgroundColor3 = color,
			BackgroundTransparency = config.Transparency,
			BorderSizePixel = 0,
			ZIndex = zIndex,
		}, parent)
		Make.corner(disc, "Full")
		table.insert(discs, disc)
	end
	return discs
end

local function hideAvatar(hidden: boolean)
	local character = Players.LocalPlayer.Character
	if not character then
		return
	end
	for _, item in character:GetDescendants() do
		if item:IsA("BasePart") or item:IsA("Decal") then
			item.LocalTransparencyModifier = if hidden then 1 else 0
		end
	end
end

-- The blur does not reach signs and labels in the world, so they stay sharp beside the pet unless hidden.
local hiddenGuis: { LayerCollector } = {}
local function hideWorldGuis(hidden: boolean)
	if not hidden then
		for _, gui in hiddenGuis do
			gui.Enabled = true
		end
		table.clear(hiddenGuis)
		return
	end
	for _, item in workspace:GetDescendants() do
		if item:IsA("SurfaceGui") or item:IsA("BillboardGui") then
			local gui = item :: LayerCollector
			if gui.Enabled then
				gui.Enabled = false
				table.insert(hiddenGuis, gui)
			end
		end
	end
end

local heldScreens = false

-- A still ViewportFrame does not redraw when its screen is shown again, so each camera moves a hair and back.
local function releaseScreens()
	local screens = Layers.root("Screens")
	screens.Visible = true
	for _, item in screens:GetDescendants() do
		if item:IsA("ViewportFrame") and item.CurrentCamera then
			local camera = item.CurrentCamera
			local was = camera.CFrame
			camera.CFrame = was * CFrame.new(0, 0, 1e-3)
			task.defer(function()
				camera.CFrame = was
			end)
		end
	end
end

local function showNext()
	if showing or #queue == 0 then
		return
	end
	local hatch = table.remove(queue, 1) :: Hatch
	local rarity = Preview.rarity(hatch.Pet)
	local pillColor = Theme.rarityFill(rarity)
	-- Secret's ink pill made its rays, halo and rim gray, duller than Legendary; the light of a reveal may differ from its pill.
	local glowRole = COMPONENT.RevealGlowRoles[rarity]
	local rarityColor = if glowRole then Theme.color(glowRole) else pillColor
	local total = seconds(hatch.Pet)
	local reduced = Motion.isReduced()
	shown += 1

	local root = Make.frame({ Name = "Reveal", Size = UDim2.fromScale(1, 1), ZIndex = 5 }, Layers.root("Overlays"))
	local scrim = Make.fill("Scrim", { Name = "Scrim", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, root)
	local vignette: CanvasGroup = Make.new("CanvasGroup", { Name = "Vignette", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, GroupTransparency = 1 }, root)
	local edge: number = COMPONENT.RevealVignette.Edge
	local reach: number = COMPONENT.RevealVignette.Reach
	for _, rotation in { 0, 90 } do
		local band = Make.fill("Scrim", { Size = UDim2.fromScale(1, 1) }, vignette)
		Make.new("UIGradient", {
			Rotation = rotation,
			Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, edge),
				NumberSequenceKeypoint.new(reach, 1),
				NumberSequenceKeypoint.new(1 - reach, 1),
				NumberSequenceKeypoint.new(1, edge),
			}),
		}, band)
	end
	-- An auto hatch can land while a screen is open: the screen waits hidden under the reveal and comes back as it was.
	local screens = Layers.root("Screens")
	if screens.Visible and #screens:GetChildren() > 0 then
		screens.Visible = false
		heldScreens = true
	end
	local tier = TIERS[math.clamp(Preview.rarityOrder(hatch.Pet), 1, #TIERS)]
	Motion.tween(scrim, Theme.Motion.Base, { BackgroundTransparency = tier.Scrim })
	Motion.tween(vignette, Theme.Motion.Base, { GroupTransparency = 0 })
	HudController.setHidden(HUD_KEY, true)
	Sfx.duck(HUD_KEY, true)
	hideAvatar(true)
	hideWorldGuis(true)
	local blur = Instance.new("BlurEffect")
	blur.Name = "RevealBlur"
	blur.Size = 0
	blur.Parent = workspace.CurrentCamera
	Motion.tween(blur, Theme.Motion.Base, { Size = COMPONENT.RevealBlurSize })
	local tap = Make.hit({ Name = "Tap", Size = UDim2.fromScale(1, 1), Selectable = false }, root)
	local tappable = false
	local column = Make.frame({
		Name = "Column",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		AutomaticSize = Enum.AutomaticSize.XY,
	}, root)
	Make.list(column, "V", COMPONENT.RevealStageGap, { HorizontalAlignment = Enum.HorizontalAlignment.Center })

	local fieldSize: number = COMPONENT.RevealGlowSize
	local stageSize: number = fieldSize * tier.Glow * COMPONENT.RevealModelDiscShare
	-- The layout box holds the largest tier's field and halo, so the card sits in the same place for every tier; only the long rays pass behind it.
	local stageSide = fieldSize * MAX_GLOW + 2 * COMPONENT.RevealStagePad
	local stage = Make.frame({
		Name = "Stage",
		Size = UDim2.fromOffset(stageSide, stageSide),
		LayoutOrder = 1,
	}, column)
	local stageScale = Make.scale(stage)
	local field = Make.frame({
		Name = "Field",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(fieldSize, fieldSize),
	}, stage)
	-- Faint rarity color over the scrimmed world mixes to a dull brown, so the outer glow leans toward Paper and reads as light.
	local haloColor = rarityColor:Lerp(Theme.color("Paper"), COMPONENT.RevealHaloLift)
	-- The top tiers spill a soft glow across the whole screen, so they read as a bigger event than the field alone.
	local spill = Make.frame({
		Name = "Spill",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0, 0),
		Visible = false,
		ZIndex = 0,
	}, field)
	if tier.Spill then
		local spillConfig = COMPONENT.RevealSpill
		softDiscs(spill, haloColor, { From = 1 / spillConfig.Steps, To = 1, Steps = spillConfig.Steps, Transparency = spillConfig.Transparency }, 0)
	end
	local halo = Make.frame({
		Name = "Halo",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0, 0),
		ZIndex = 0,
	}, field)
	if tier.Rim then
		softDiscs(halo, haloColor, COMPONENT.RevealHalo, 0)
	end
	local glow = Make.frame({
		Name = "Glow",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0, 0),
	}, field)
	local cores = softDiscs(glow, rarityColor:Lerp(Theme.color("Paper"), COMPONENT.RevealCoreLift), COMPONENT.RevealCore, 1)
	local rays = Make.frame({ Name = "Rays", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), Visible = false }, field)
	local rayCount: number = tier.Rays
	local rayLength: number = tier.RayLength
	local inner = fieldSize / 2 * tier.Glow + COMPONENT.RevealRayClear
	local softEdges = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0), NumberSequenceKeypoint.new(1, 1) })
	local rayFill: number = COMPONENT.RevealRayTransparency
	-- Only a tier with many long rays lights a ring at their bases; a short ray faded at both ends read as a loose dash.
	local baseFade: number = if rayCount >= COMPONENT.RevealRayBaseFadeFrom then COMPONENT.RevealRayBaseFade else 0
	local baseFadeTop = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1 - baseFade, rayFill), NumberSequenceKeypoint.new(1, 1) })
	local baseFadeBottom = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(baseFade, rayFill), NumberSequenceKeypoint.new(1, 1) })
	local rayPieces = {
		{ Width = 1, Transparency = COMPONENT.RevealRayBaseTransparency },
		{ Width = COMPONENT.RevealRayCoreWidth / COMPONENT.RevealRayWidth, Transparency = 0 },
	}
	local prism: { string }? = COMPONENT.RevealPrismRoles[rarity]
	for index = 1, rayCount do
		-- Secret's violet light alone read close to Epic's; its rays run through the palette so it outranks every tier.
		local rayColor = if prism then Theme.color(prism[(index - 1) % #prism + 1]) else rarityColor
		local alternate = COMPONENT.RevealRayAlternate
		local short = rayCount >= alternate.From and index % 2 == 0
		local length = if short then rayLength * alternate.Length else rayLength
		local holder = Make.frame({
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromOffset(COMPONENT.RevealRayWidth * tier.RayWidth * (if short then alternate.Width else 1), (inner + length) * 2),
			Rotation = (index - 1) * 180 / rayCount,
		}, rays)
		for _, top in { true, false } do
			-- A faint wide glow under a narrow core, faded toward the tip as one group, reads as a beam of light; rounded caps read as sticks.
			local beam: CanvasGroup = Make.new("CanvasGroup", {
				AnchorPoint = Vector2.new(0.5, if top then 0 else 1),
				Position = UDim2.fromScale(0.5, if top then 0 else 1),
				Size = UDim2.new(1, 0, 0, length),
				BackgroundTransparency = 1,
			}, holder)
			-- The beam fades in at its base too: sixteen wide bases starting at one radius lit a ring there, and the clear middle read as a dark disc with a hard rim (UI, loop pass 2).
			Make.new("UIGradient", {
				Rotation = 90,
				Transparency = if top then baseFadeTop else baseFadeBottom,
			}, beam)
			for _, piece in rayPieces do
				local strip = Make.new("Frame", {
					AnchorPoint = Vector2.new(0.5, if top then 1 else 0),
					Position = UDim2.fromScale(0.5, if top then 1 else 0),
					Size = UDim2.fromScale(piece.Width, 1),
					BackgroundColor3 = rayColor,
					BackgroundTransparency = piece.Transparency,
					BorderSizePixel = 0,
				}, beam)
				Make.new("UIGradient", { Transparency = softEdges }, strip)
			end
		end
	end
	local contact = COMPONENT.RevealContactShadow
	-- The camera frames every pet's feet at half the stage below its aim, so the shadow sits there for every pet.
	local shadow = Make.frame({
		Name = "Shadow",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0.5, stageSize / 2 - COMPONENT.RevealModelRaise + contact.Drop),
		Size = UDim2.fromOffset(stageSize * contact.Width, stageSize * contact.Height),
	}, field)
	softDiscs(shadow, Theme.color("Scrim"), { From = 1 / contact.Steps, To = 1, Steps = contact.Steps, Transparency = contact.Transparency }, 1)
	local viewport: ViewportFrame = Make.new("ViewportFrame", {
		Name = "Model",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0.5, -COMPONENT.RevealModelRaise),
		Size = UDim2.fromOffset(stageSize * ROOM, stageSize * ROOM),
		BackgroundTransparency = 1,
		Ambient = Theme.color("Mist"),
		LightColor = Theme.color("Paper"),
		LightDirection = Vector3.new(table.unpack(COMPONENT.ViewportLight)),
		ZIndex = 2,
	}, field)
	local camera: Camera = Make.new("Camera", { FieldOfView = COMPONENT.ViewportFieldOfView }, viewport)
	viewport.CurrentCamera = camera
	local world: WorldModel = Make.new("WorldModel", nil, viewport)

	local cardGroup: CanvasGroup = Make.new("CanvasGroup", {
		Name = "Card",
		Size = UDim2.fromOffset(COMPONENT.RevealCardWidth + 2 * Theme.Space.S, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		GroupTransparency = 1,
		LayoutOrder = 2,
		ZIndex = 3,
	}, column)
	local cardScale = Make.scale(cardGroup, Theme.Motion.PopFrom)
	Make.padding(cardGroup, Theme.Space.S, Theme.Space.S + COMPONENT.RevealNewRoom, Theme.Space.S, Theme.Space.S + Theme.Shadow.OffsetY)
	local card = Make.fill(FILL, { Name = "Face", Size = UDim2.fromScale(1, 0), AutomaticSize = Enum.AutomaticSize.Y }, cardGroup)
	Make.corner(card, "Large")
	local rim = Make.stroke(card, "Heavy", "Ink")
	rim.Color = rarityColor
	Make.shadow(card)
	-- The card's top takes the tier's color: a plain Paper card read the same at every tier (loop pass 4, Reveal 6).
	local wash = COMPONENT.RevealCardWash
	local paper = Theme.color(FILL)
	card.BackgroundColor3 = Theme.gradientBase()
	Make.new("UIGradient", {
		Rotation = 90,
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, paper:Lerp(rarityColor, wash.Share)),
			ColorSequenceKeypoint.new(wash.Until, paper),
			ColorSequenceKeypoint.new(1, paper),
		}),
	}, card)
	Make.padding(card, Theme.Space.XL)
	Make.list(card, "V", Theme.Space.S, { HorizontalAlignment = Enum.HorizontalAlignment.Center })

	local heading = Make.frame({
		Name = "Heading",
		Size = if tier.WideBanner then UDim2.fromScale(1, 0) else UDim2.new(),
		AutomaticSize = if tier.WideBanner then Enum.AutomaticSize.Y else Enum.AutomaticSize.XY,
		LayoutOrder = 0,
	}, card)
	Make.list(heading, "H", Theme.Space.S, { VerticalAlignment = Enum.VerticalAlignment.Center, HorizontalAlignment = Enum.HorizontalAlignment.Center })
	local banner = Make.new("Frame", {
		Name = "Banner",
		Size = if tier.WideBanner then UDim2.fromOffset(0, COMPONENT.RevealWideBannerHeight) else UDim2.fromOffset(COMPONENT.RevealBannerWidth * tier.Glow, COMPONENT.RevealBannerHeight),
		BackgroundColor3 = pillColor,
		BorderSizePixel = 0,
		LayoutOrder = 1,
	}, heading)
	if tier.WideBanner then
		Make.flex(banner)
	end
	Make.corner(banner, "Pill")
	Make.stroke(banner, "Regular", "Ink")
	local bannerInk = Theme.rarityTextOn(rarity)
	Make.label(string.upper(rarity), { Size = if tier.WideBanner then "Headline" else "Title", Font = "Display", Color = bannerInk }, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
	}, banner)
	if tier.WideBanner and not reduced then
		local shimmer = COMPONENT.RevealShimmer
		local bright = pillColor:Lerp(Theme.color("Paper"), shimmer.Lift)
		banner.BackgroundColor3 = Theme.gradientBase()
		local band = Make.new("UIGradient", {
			Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, pillColor),
				ColorSequenceKeypoint.new(0.5 - shimmer.Width, pillColor),
				ColorSequenceKeypoint.new(0.5, bright),
				ColorSequenceKeypoint.new(0.5 + shimmer.Width, pillColor),
				ColorSequenceKeypoint.new(1, pillColor),
			}),
			Rotation = shimmer.Rotation,
			Offset = Vector2.new(-1, 0),
		}, banner)
		TweenService:Create(band, TweenInfo.new(shimmer.Seconds, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, false, shimmer.Pause), { Offset = Vector2.new(1, 0) }):Play()
	end
	if tier.WideBanner then
		for _, side in { 0, 1 } do
			local star = Glyph.new(COMPONENT.RevealBannerGlyph, COMPONENT.GlyphSize.Medium, bannerInk)
			star.AnchorPoint = Vector2.new(side, 0.5)
			star.Position = UDim2.new(side, if side == 0 then Theme.Space.XL else -Theme.Space.XL, 0.5, 0)
			star.Parent = banner
		end
	end

	local chips: { any } = {}
	Make.label(Preview.petName(hatch.Pet), { Size = "Display", Font = "Display", Text = "Ink", On = FILL }, { Name = "PetName", LayoutOrder = 1 }, card)
	local tags = Make.frame({ Name = "Tags", AutomaticSize = Enum.AutomaticSize.XY, LayoutOrder = 2 }, card)
	Make.list(tags, "H", Theme.Space.S)
	-- New is a sticker on the banner's corner, out of the row, so the banner stays centered and the card reads straight from name to income.
	local newChip: Chip.Chip? = nil
	if hatch.New then
		local chip = Chip.new({ Text = Text.Common.New, Fill = "Coral", Outline = true, Size = COMPONENT.RevealNewSize, Parent = banner, Name = "New" })
		chip.Instance.AnchorPoint = COMPONENT.RevealNewAnchor
		-- At the card's corner on every tier: on the banner's own corner it moved in with a narrow banner (loop pass 2).
		local cardInner = COMPONENT.RevealCardWidth - 2 * Theme.Space.XL
		local bannerWidth = if tier.WideBanner then cardInner else COMPONENT.RevealBannerWidth * tier.Glow
		chip.Instance.Position = UDim2.fromOffset(-(cardInner - bannerWidth) / 2, -COMPONENT.RevealNewLift)
		chip.Instance.Rotation = COMPONENT.RevealNewTilt
		chip.Instance.ZIndex = banner.ZIndex + 2
		chip.Instance.Visible = false
		table.insert(chips, chip)
		newChip = chip
	end
	if hatch.Finish ~= "Normal" then
		table.insert(chips, Chip.new({ Text = hatch.Finish, Fill = COMPONENT.FinishChipFill[hatch.Finish] or COMPONENT.SizeChipFill, Outline = true, Size = "Medium", Parent = tags, LayoutOrder = 1, Name = "Finish" }))
	end
	if hatch.Size ~= "Regular" then
		table.insert(chips, Chip.new({ Text = hatch.Size, Fill = COMPONENT.SizeChipFill, Outline = true, Size = "Medium", Parent = tags, LayoutOrder = 2, Name = "Size" }))
	end
	tags.Visible = hatch.Finish ~= "Normal" or hatch.Size ~= "Regular"
	local income = Make.frame({ Name = "Income", AutomaticSize = Enum.AutomaticSize.XY, LayoutOrder = 3 }, card)
	Make.list(income, "H", Theme.Space.S)
	local coin = Glyph.new("coin", COMPONENT.GlyphSize.Medium, Theme.text("TextGood", FILL))
	coin.LayoutOrder = 1
	coin.Parent = income
	Make.label(Format.cashRate(hatch.Income), { Size = "Headline", Font = "Numbers", Text = "TextGood", On = FILL }, { LayoutOrder = 2 }, income)
	local touch = UserInputService:GetLastInputType() == Enum.UserInputType.Touch
	local continueLine = Make.label(if touch then Text.Reveal.Continue else Text.Reveal.ContinueClick, { Size = "Label", Font = "Body", Text = "InkSoft", On = FILL }, {
		Name = "Continue",
		LayoutOrder = 4,
		TextTransparency = 1,
	}, card)
	local columnScale = Make.scale(column)
	task.spawn(function()
		RunService.RenderStepped:Wait()
		local cardHeight = cardGroup.AbsoluteSize.Y / math.max(Layers.scale() * cardScale.Scale, 1e-3)
		local needed = stageSide + COMPONENT.RevealStageGap + cardHeight
		columnScale.Scale = math.min(1, Layers.designSize().Y * COMPONENT.RevealFitShare / needed)
	end)

	local eggModel = if hatch.Egg and not hatch.From then Preview.egg(hatch.Egg) else nil
	local eggBase: CFrame? = nil
	if eggModel then
		eggBase = stageModel(world, camera, eggModel)
	end
	-- A fuse shows its source pets swirling into one where a hatch shows the egg.
	local sources: { { Model: Model, Base: CFrame } } = {}
	local swirlRadius = 0
	local from = hatch.From
	if from then
		for _ = 1, Finishes.FuseCount do
			local model = Preview.pet(hatch.Pet, from, hatch.Size)
			if model then
				local base, center = stageModel(world, camera, model)
				local _, extents = visibleBox(model)
				swirlRadius = math.max(extents.X, extents.Y) * COMPONENT.RevealFuseRadiusShare
				model:ScaleTo(model:GetScale() * COMPONENT.RevealFuseScale)
				local shrunk = visibleBox(model)
				base += center - shrunk
				model:PivotTo(base)
				table.insert(sources, { Model = model, Base = base })
			end
		end
	end
	local petModel: Model? = nil
	local petBase: CFrame? = nil
	local petCenter: Vector3? = nil
	local startedAt = os.clock()
	local eggEnd = total * COMPONENT.RevealEggShare
	local burstEnd = eggEnd + total * COMPONENT.RevealBurstShare
	local phase = "egg"
	local closing = false
	local stepConnection: RBXScriptConnection? = nil

	local function close()
		if closing then
			return
		end
		closing = true
		if stepConnection then
			stepConnection:Disconnect()
			stepConnection = nil
		end
		local fade = Motion.tween(cardGroup, Theme.Motion.Fast, { GroupTransparency = 1 })
		for _, disc in cores do
			Motion.tween(disc, Theme.Motion.Fast, { BackgroundTransparency = 1 })
		end
		Motion.tween(scrim, Theme.Motion.Fast, { BackgroundTransparency = 1 })
		Motion.tween(vignette, Theme.Motion.Fast, { GroupTransparency = 1 })
		Motion.tween(blur, Theme.Motion.Fast, { Size = 0 })
		rays.Visible = false
		halo.Visible = false
		spill.Visible = false
		viewport.Visible = false
		shadow.Visible = false
		if newChip then
			newChip.Instance.Visible = false
		end
		fade.Completed:Once(function()
			for _, chip in chips do
				chip:Destroy()
			end
			blur:Destroy()
			root:Destroy()
			showing = nil
			RevealController.Closed:Fire(hatch)
			if #queue == 0 then
				HudController.setHidden(HUD_KEY, false)
				Sfx.duck(HUD_KEY, false)
				hideAvatar(false)
				hideWorldGuis(false)
				if heldScreens then
					heldScreens = false
					releaseScreens()
				end
			end
			showNext()
		end)
	end

	local function burst()
		phase = "pet"
		if eggModel then
			eggModel:Destroy()
			eggModel = nil
		end
		for _, source in sources do
			source.Model:Destroy()
		end
		table.clear(sources)
		local model = Preview.pet(hatch.Pet, hatch.Finish, hatch.Size)
		if model then
			petModel = model
			petBase, petCenter = stageModel(world, camera, model)
		end
		rays.Visible = true
		if tier.Spill then
			spill.Visible = true
			local spillScale: number = COMPONENT.RevealSpill.Scale
			Motion.tween(spill, Theme.Motion.Slow, { Size = UDim2.fromScale(spillScale, spillScale) }, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
		end
		Motion.tween(glow, Theme.Motion.Slow, { Size = UDim2.fromScale(tier.Glow, tier.Glow) }, Enum.EasingStyle.Back)
		Motion.tween(halo, Theme.Motion.Slow, { Size = UDim2.fromScale(tier.Glow, tier.Glow) }, Enum.EasingStyle.Back)
		if not reduced then
			for index = 1, tier.Rings do
				task.delay((index - 1) * COMPONENT.RevealRingGapSeconds, function()
					if closing then
						return
					end
					local ring = Make.frame({
						Name = "Ring",
						AnchorPoint = Vector2.new(0.5, 0.5),
						Position = UDim2.fromScale(0.5, 0.5),
						Size = UDim2.fromScale(COMPONENT.RevealRingFrom, COMPONENT.RevealRingFrom),
					}, field)
					Make.corner(ring, "Full")
					local stroke = Make.new("UIStroke", { Color = rarityColor, Thickness = COMPONENT.RevealRingStroke }, ring)
					local grow = COMPONENT.RevealRingTo
					Motion.tween(ring, COMPONENT.RevealRingSeconds, { Size = UDim2.fromScale(grow, grow) }, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
					Motion.tween(stroke, COMPONENT.RevealRingSeconds, { Transparency = 1 }).Completed:Once(function()
						ring:Destroy()
					end)
				end)
			end
			local reach: number = COMPONENT.RevealSparkReach
			local sparkSize: number = COMPONENT.RevealSparkSize
			for index = 1, tier.Sparks do
				local angle = (index - 1) / tier.Sparks * TAU + math.random() * TAU / tier.Sparks
				local distance = reach * (0.6 + 0.4 * math.random())
				local spark = Glyph.new(COMPONENT.RevealSparkGlyph, sparkSize, if index % 2 == 0 then Theme.color("Paper") else rarityColor)
				spark.Name = "Spark"
				spark.AnchorPoint = Vector2.new(0.5, 0.5)
				spark.Position = UDim2.fromScale(0.5, 0.5)
				-- Behind the pet: in front they read as decals stuck on its face (loop pass 4, Reveal 6).
				spark.ZIndex = 1
				spark.Parent = field
				local sparkScale = Make.scale(spark)
				Motion.tween(spark, COMPONENT.RevealSparkSeconds, {
					Position = UDim2.fromScale(0.5 + math.cos(angle) * distance, 0.5 + math.sin(angle) * distance),
				}, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
				Motion.tween(sparkScale, COMPONENT.RevealSparkSeconds, { Scale = 0 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In).Completed:Once(function()
					spark:Destroy()
				end)
			end
		end
		Motion.pop(stageScale)
		Motion.pop(cardScale)
		if newChip then
			newChip.Instance.Visible = true
			Motion.pop(Make.scale(newChip.Instance, Theme.Motion.PopFrom))
		end
		Motion.tween(cardGroup, Theme.Motion.Base, { GroupTransparency = 0 })
		local order = math.clamp(Preview.rarityOrder(hatch.Pet), 1, #Audio.Reveal)
		Sfx.duck(HUD_KEY, true, if order >= Audio.DeepDuck.FromOrder then Audio.DeepDuck.Share else Audio.DuckShare)
		if not hatch.From then
			Sfx.play(Audio.Events.crack, nil, "Ui")
		end
		task.delay(Audio.RevealStingDelaySeconds, Sfx.play, Audio.Reveal[order], nil, "Ui")
	end

	stepConnection = RunService.RenderStepped:Connect(function()
		local elapsed = os.clock() - startedAt
		if phase == "egg" then
			local share = math.clamp(elapsed / math.max(eggEnd, 1e-3), 0, 1)
			if eggModel and eggBase and not reduced then
				local swing = math.sin(elapsed * COMPONENT.RevealWobbleHz * TAU) * math.rad(COMPONENT.RevealWobbleDegrees) * share
				eggModel:PivotTo(eggBase * CFrame.Angles(0, 0, swing))
			end
			if #sources > 0 and not reduced then
				local right, up = camera.CFrame.RightVector, camera.CFrame.UpVector
				local eased = share * share
				for index, source in sources do
					local angle = (index - 1) / #sources * TAU + eased * TAU * COMPONENT.RevealFuseTurns
					local offset = (right * math.cos(angle) + up * math.sin(angle)) * swirlRadius * (1 - eased)
					source.Model:PivotTo(source.Base + offset)
				end
			end
			glow.Size = UDim2.fromScale(share * GLOW_EGG_SHARE, share * GLOW_EGG_SHARE)
			halo.Size = glow.Size
			if elapsed >= eggEnd then
				burst()
			end
		else
			if petModel and petBase and petCenter and not reduced then
				-- Turn about the box center the camera frames, not the pivot, so a long pet never swings off the disc.
				local yaw = math.sin((elapsed - burstEnd) * COMPONENT.RevealSwayHz * TAU) * math.rad(COMPONENT.RevealSwayDegrees)
				petModel:PivotTo(CFrame.new(petCenter) * CFrame.Angles(0, yaw, 0) * CFrame.new(-petCenter) * petBase)
			end
			if not reduced then
				rays.Rotation = (elapsed - burstEnd) * COMPONENT.RevealRayTurnDegrees
			end
		end
		if elapsed >= COMPONENT.RevealContinueSeconds and not tappable then
			tappable = true
			Motion.tween(continueLine, Theme.Motion.Base, { TextTransparency = 0 })
		end
		if showing and elapsed >= showing.Seconds then
			close()
		end
	end)
	tap.Activated:Connect(function()
		if tappable then
			close()
		end
	end)
	showing = { Hatch = hatch, Root = root, Close = close, StartedAt = startedAt, Seconds = total }
end

function RevealController.show(hatch: Hatch)
	table.insert(queue, hatch)
	showNext()
end

function RevealController.init()
	ClientTestBus.register("reveal", function(arguments: ClientTestBus.Arguments)
		RevealController.show({
			Pet = arguments.Pet,
			Finish = arguments.Finish or "Normal",
			Size = arguments.Size or "Regular",
			New = arguments.New ~= false and arguments.From == nil,
			Egg = if arguments.From then nil else arguments.Egg or "green_egg",
			Income = arguments.Income or 1,
			Incubator = arguments.Incubator,
			From = arguments.From,
		})
		return true
	end)
	ClientTestBus.register("revealState", function()
		local current = showing
		return {
			Showing = if current then current.Hatch.Pet else nil,
			Elapsed = if current then os.clock() - current.StartedAt else nil,
			Seconds = if current then current.Seconds else nil,
			Queued = #queue,
			Shown = shown,
		}
	end)
	ClientTestBus.register("revealHold", function()
		local current = showing
		if current then
			current.Seconds = math.huge
		end
		return current ~= nil
	end)
end

function RevealController.start()
	table.insert(connections, Net.listen("Hatched", function(hatch: any)
		if type(hatch) == "table" and type(hatch.Pet) == "string" then
			RevealController.show(hatch)
		end
	end))
end

function RevealController.stop()
	for _, connection in connections do
		connection:Disconnect()
	end
	table.clear(connections)
	if showing then
		showing.Close()
	end
end

return RevealController
