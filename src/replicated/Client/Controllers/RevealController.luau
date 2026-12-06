--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local Format = require(Shared.Format)
local Net = require(Shared.Net)
local Balance = require(Shared.Config.Balance) :: any
local Rarities = require(Shared.Config.Rarities) :: any
local Text = require(Shared.Config.Text) :: any
local UI = script.Parent.Parent:WaitForChild("UI")
local Glyph = require(UI.Glyph)
local Layers = require(UI.Layers)
local Make = require(UI.Make)
local Motion = require(UI.Motion)
local Preview = require(UI.Preview)
local Theme = require(UI.Theme)
local UiSound = require(UI.UiSound)
local Chip = require(UI.Components.Chip)
local ClientTestBus = require(script.Parent.ClientTestBus)
local HudController = require(script.Parent.HudController)

local RevealController = {}

export type Hatch = { Uid: string?, Pet: string, Finish: string, Size: string, New: boolean, Egg: string, Income: number }

local COMPONENT = Theme.Component
local FILL = "Paper"
local LONG_ORDER: number = Rarities.ById[Balance.HatchRevealLongFromRarity].Order
local TAU = 2 * math.pi
local GLOW_EGG_SHARE: number = COMPONENT.RevealGlowEggShare
local START_ANGLE = math.rad(COMPONENT.ViewportStartAngle)
local TILT = math.rad(COMPONENT.ViewportTiltDegrees)
local TIERS: { { Rays: number, Glow: number, Rings: number, Sparks: number, Model: number, Rim: boolean } } = COMPONENT.RevealTiers
local HUD_KEY = "Reveal"

local queue: { Hatch } = {}
local showing: { Hatch: Hatch, Root: Frame, Close: () -> (), StartedAt: number, Seconds: number }? = nil
local shown = 0
local connections: { any } = {}

local function seconds(petId: string): number
	return if Preview.rarityOrder(petId) >= LONG_ORDER then Balance.HatchRevealLongSeconds else Balance.HatchRevealSeconds
end

local function stageModel(world: WorldModel, camera: Camera, model: Model): (CFrame, number)
	model.Parent = world
	local pivot, extents = model:GetBoundingBox()
	local radius = extents.Magnitude / 2
	local distance = radius * COMPONENT.RevealModelFit / math.sin(math.rad(COMPONENT.ViewportFieldOfView / 2))
	local center = pivot.Position
	local facing = model:GetPivot().Rotation
	camera.CFrame = CFrame.new(center) * facing * CFrame.Angles(0, START_ANGLE, 0) * CFrame.Angles(TILT, 0, 0) * CFrame.new(0, 0, distance)
	return model:GetPivot(), center.Y
end

local function showNext()
	if showing or #queue == 0 then
		return
	end
	local hatch = table.remove(queue, 1) :: Hatch
	local rarity = Preview.rarity(hatch.Pet)
	local rarityColor = Theme.rarityFill(rarity)
	local total = seconds(hatch.Pet)
	local reduced = Motion.isReduced()
	shown += 1

	local root = Make.frame({ Name = "Reveal", Size = UDim2.fromScale(1, 1), ZIndex = 5 }, Layers.root("Overlays"))
	local scrim = Make.fill("Scrim", { Name = "Scrim", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, root)
	Motion.tween(scrim, Theme.Motion.Base, { BackgroundTransparency = COMPONENT.RevealScrimTransparency })
	HudController.setHidden(HUD_KEY, true)
	local tap = Make.hit({ Name = "Tap", Size = UDim2.fromScale(1, 1), Selectable = false }, root)
	local tappable = false
	local column = Make.frame({
		Name = "Column",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		AutomaticSize = Enum.AutomaticSize.XY,
	}, root)
	Make.list(column, "V", COMPONENT.RevealStageGap, { HorizontalAlignment = Enum.HorizontalAlignment.Center })

	local tier = TIERS[math.clamp(Preview.rarityOrder(hatch.Pet), 1, #TIERS)]
	local stageSize: number = COMPONENT.RevealModelSize * tier.Model
	local fieldSize: number = COMPONENT.RevealGlowSize
	-- The layout box holds the whole burst (rays and halo too), so nothing reaches under the card.
	local stageSide = fieldSize + 2 * COMPONENT.RevealStagePad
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
	local halo = Make.frame({
		Name = "Halo",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0, 0),
		ZIndex = 0,
	}, field)
	if tier.Rim then
		local step: number = COMPONENT.RevealHaloStepPx
		for index, transparency in COMPONENT.RevealHaloTransparency do
			local ring = Make.new("Frame", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.5),
				Size = UDim2.new(1, 2 * step * index, 1, 2 * step * index),
				BackgroundColor3 = rarityColor,
				BackgroundTransparency = transparency,
				BorderSizePixel = 0,
				ZIndex = 0,
			}, halo)
			Make.corner(ring, "Full")
		end
	end
	local glow = Make.new("Frame", {
		Name = "Glow",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0, 0),
		BackgroundColor3 = Theme.color(COMPONENT.RevealFieldFill):Lerp(rarityColor, COMPONENT.RevealFieldTint),
		BackgroundTransparency = COMPONENT.RevealFieldTransparency,
		BorderSizePixel = 0,
	}, field)
	Make.corner(glow, "Full")
	-- The pet sits on a calm dark field ringed in the rarity color, so a gold pet never melts into a gold disc.
	local glowRim = Make.new("UIStroke", { Color = rarityColor, Thickness = COMPONENT.RevealFieldRim }, glow)
	local cores: { Frame } = {}
	for _, core in COMPONENT.RevealCore do
		local disc = Make.new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(core.Scale, core.Scale),
			BackgroundColor3 = rarityColor,
			BackgroundTransparency = core.Transparency,
			BorderSizePixel = 0,
		}, glow)
		Make.corner(disc, "Full")
		table.insert(cores, disc)
	end
	local rays = Make.frame({ Name = "Rays", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), Visible = false }, field)
	local rayCount: number = tier.Rays
	local inner = fieldSize / 2 * tier.Glow + COMPONENT.RevealRayClear
	local longReach = inner + COMPONENT.RevealRayLength
	for index = 1, rayCount do
		local reach = if tier.Rim and index % 2 == 0 then inner + COMPONENT.RevealRayLength * COMPONENT.RevealShortRay else longReach
		local holder = Make.frame({
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromOffset(COMPONENT.RevealRayWidth, reach * 2),
			Rotation = (index - 1) * 180 / rayCount,
		}, rays)
		for _, top in { true, false } do
			local ray = Make.new("Frame", {
				AnchorPoint = Vector2.new(0.5, if top then 0 else 1),
				Position = UDim2.fromScale(0.5, if top then 0 else 1),
				Size = UDim2.new(1, 0, 0, reach - inner),
				BackgroundColor3 = rarityColor,
				BorderSizePixel = 0,
			}, holder)
			Make.corner(ray, "Full")
			-- Each ray is brightest at the field and fades toward its tip, so it reads as light rather than a stick.
			local faded = NumberSequence.new(1, COMPONENT.RevealRayTransparency)
			Make.new("UIGradient", {
				Rotation = 90,
				Transparency = if top then faded else NumberSequence.new(COMPONENT.RevealRayTransparency, 1),
			}, ray)
		end
	end
	local viewport: ViewportFrame = Make.new("ViewportFrame", {
		Name = "Model",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(stageSize, stageSize),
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
	Make.padding(cardGroup, Theme.Space.S, Theme.Space.S, Theme.Space.S, Theme.Space.S + Theme.Shadow.OffsetY)
	local card = Make.fill(FILL, { Name = "Face", Size = UDim2.fromScale(1, 0), AutomaticSize = Enum.AutomaticSize.Y }, cardGroup)
	Make.corner(card, "Large")
	local rim = Make.stroke(card, "Heavy", "Ink")
	rim.Color = rarityColor
	Make.shadow(card)
	Make.padding(card, Theme.Space.XL)
	Make.list(card, "V", Theme.Space.S, { HorizontalAlignment = Enum.HorizontalAlignment.Center })

	local heading = Make.frame({ Name = "Heading", AutomaticSize = Enum.AutomaticSize.XY, LayoutOrder = 0 }, card)
	Make.list(heading, "H", Theme.Space.S, { VerticalAlignment = Enum.VerticalAlignment.Center })
	local banner = Make.new("Frame", {
		Name = "Banner",
		Size = UDim2.fromOffset(COMPONENT.RevealBannerWidth, COMPONENT.RevealBannerHeight),
		BackgroundColor3 = rarityColor,
		BorderSizePixel = 0,
		LayoutOrder = 1,
	}, heading)
	Make.corner(banner, "Pill")
	Make.stroke(banner, "Regular", "Ink")
	Make.label(string.upper(rarity), { Size = "Title", Font = "Display", Color = Theme.rarityTextOn(rarity) }, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
	}, banner)

	local chips: { any } = {}
	if hatch.New then
		local new = Chip.new({ Text = Text.Common.New, Fill = "Coral", Outline = true, Size = "Medium", Parent = cardGroup, Name = "New" })
		new.Instance.Rotation = COMPONENT.RevealNewTilt
		new.Instance.ZIndex = 4
		table.insert(chips, new)
	end
	Make.label(Preview.petName(hatch.Pet), { Size = "Display", Font = "Display", Text = "Ink", On = FILL }, { Name = "PetName", LayoutOrder = 1 }, card)
	local tags = Make.frame({ Name = "Tags", AutomaticSize = Enum.AutomaticSize.XY, LayoutOrder = 2 }, card)
	Make.list(tags, "H", Theme.Space.S)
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

	local eggModel = Preview.egg(hatch.Egg)
	local eggBase: CFrame? = nil
	if eggModel then
		eggBase = stageModel(world, camera, eggModel)
	end
	local petModel: Model? = nil
	local petBase: CFrame? = nil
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
		Motion.tween(glow, Theme.Motion.Fast, { BackgroundTransparency = 1 })
		Motion.tween(glowRim, Theme.Motion.Fast, { Transparency = 1 })
		for _, disc in cores do
			Motion.tween(disc, Theme.Motion.Fast, { BackgroundTransparency = 1 })
		end
		Motion.tween(scrim, Theme.Motion.Fast, { BackgroundTransparency = 1 })
		rays.Visible = false
		halo.Visible = false
		viewport.Visible = false
		fade.Completed:Once(function()
			for _, chip in chips do
				chip:Destroy()
			end
			root:Destroy()
			showing = nil
			if #queue == 0 then
				HudController.setHidden(HUD_KEY, false)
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
		local model = Preview.pet(hatch.Pet, hatch.Finish, hatch.Size)
		if model then
			petModel = model
			petBase = stageModel(world, camera, model)
		end
		rays.Visible = true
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
				local spark = Make.new("Frame", {
					Name = "Spark",
					AnchorPoint = Vector2.new(0.5, 0.5),
					Position = UDim2.fromScale(0.5, 0.5),
					Size = UDim2.fromOffset(sparkSize, sparkSize),
					BackgroundColor3 = if index % 2 == 0 then Theme.color("Paper") else rarityColor,
					BorderSizePixel = 0,
				}, field)
				Make.corner(spark, "Full")
				Motion.tween(spark, COMPONENT.RevealSparkSeconds, {
					Position = UDim2.fromScale(0.5 + math.cos(angle) * distance, 0.5 + math.sin(angle) * distance),
					Size = UDim2.fromOffset(sparkSize / 2, sparkSize / 2),
					BackgroundTransparency = 1,
				}, Enum.EasingStyle.Quad, Enum.EasingDirection.Out).Completed:Once(function()
					spark:Destroy()
				end)
			end
		end
		Motion.pop(stageScale)
		Motion.pop(cardScale)
		Motion.tween(cardGroup, Theme.Motion.Base, { GroupTransparency = 0 })
		UiSound.play("success")
	end

	stepConnection = RunService.RenderStepped:Connect(function()
		local elapsed = os.clock() - startedAt
		if phase == "egg" then
			local share = math.clamp(elapsed / math.max(eggEnd, 1e-3), 0, 1)
			if eggModel and eggBase and not reduced then
				local swing = math.sin(elapsed * COMPONENT.RevealWobbleHz * TAU) * math.rad(COMPONENT.RevealWobbleDegrees) * share
				eggModel:PivotTo(eggBase * CFrame.Angles(0, 0, swing))
			end
			glow.Size = UDim2.fromScale(share * GLOW_EGG_SHARE, share * GLOW_EGG_SHARE)
			halo.Size = glow.Size
			if elapsed >= eggEnd then
				burst()
			end
		else
			if petModel and petBase and not reduced then
				petModel:PivotTo(petBase * CFrame.Angles(0, math.rad(Theme.Motion.TurnDegreesPerSecond) * (elapsed - burstEnd), 0))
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
			New = arguments.New ~= false,
			Egg = arguments.Egg or "green_egg",
			Income = arguments.Income or 1,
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
