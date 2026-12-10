--!strict
local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local Copy = require(Shared.Copy)
local Format = require(Shared.Format)
local Log = require(Shared.Log)
local Config = require(Shared.Config.Vfx) :: any
local Callouts = require(Shared.Config.Callouts) :: any
local Rarities = require(Shared.Config.Rarities) :: any
local Text = require(Shared.Config.Text) :: any
local Glyph = require(script.Parent.Glyph)
local Layers = require(script.Parent.Layers)
local Make = require(script.Parent.Make)
local Motion = require(script.Parent.Motion)
local Theme = require(script.Parent.Theme)

local Vfx = {}

local TAG = "Vfx"
local TAU = 2 * math.pi
local CONFETTI_ORDER: number = Rarities.ById[Config.Hatch.ConfettiFromRarity].Order
local BEAM_ORDER: number = Rarities.ById[Config.SkyBeam.FromRarity].Order

local played: { [string]: number } = {}
local warned: { [string]: boolean } = {}

local function count(name: string)
	played[name] = (played[name] or 0) + 1
end

local function template(name: string): Instance?
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local folder = assets and assets:FindFirstChild(Config.Folder)
	local found = folder and folder:FindFirstChild(name)
	if not found and not warned[name] then
		warned[name] = true
		Log.warn(TAG, "No effect template %s", name)
	end
	return found
end

local function reduced(amount: number): number
	return if Motion.isReduced() then math.ceil(amount / 2) else amount
end

-- Emits from a copy of an attachment template at a point and cleans it up after its longest particle.
-- The amount is shared among the holder's emitters: confetti has one emitter per color.
local function emitAt(name: string, at: Vector3, amount: number, color: (Color3 | ColorSequence)?, size: NumberSequence?): boolean
	local source = template(name)
	if not source then
		return false
	end
	local holder = source:Clone() :: Attachment
	holder.Parent = workspace.Terrain
	holder.WorldPosition = at
	local emitters: { ParticleEmitter } = {}
	for _, child in holder:GetChildren() do
		if child:IsA("ParticleEmitter") then
			table.insert(emitters, child)
		end
	end
	local share = math.ceil(amount / math.max(#emitters, 1))
	local longest = 0
	for _, child in emitters do
		if typeof(color) == "Color3" then
			child.Color = ColorSequence.new(color)
		elseif typeof(color) == "ColorSequence" then
			child.Color = color
		end
		if size then
			child.Size = size
		end
		child:Emit(share)
		longest = math.max(longest, child.Lifetime.Max)
	end
	Debris:AddItem(holder, longest + 0.5)
	return true
end

local function tier(list: { number }, order: number): number
	return list[math.clamp(order, 1, #list)]
end

local function between(range: { number }): number
	return range[1] + math.random() * (range[2] - range[1])
end

-- A ball that grows from its template size and fades; `light` also fades a PointLight inside it.
local function swell(name: string, at: Vector3, color: Color3, toStuds: number, fromTransparency: number, seconds: number, light: { Range: number, Brightness: number, Seconds: number }?)
	local source = template(name)
	if not source then
		return
	end
	local ball = source:Clone() :: BasePart
	ball.Color = color
	ball.CFrame = CFrame.new(at)
	ball.Transparency = fromTransparency
	ball.Parent = workspace.Terrain
	local life = seconds
	local glow = ball:FindFirstChildOfClass("PointLight")
	if glow and light then
		glow.Color = color
		glow.Range = light.Range
		glow.Brightness = light.Brightness
		life = math.max(life, light.Seconds)
		TweenService:Create(glow, TweenInfo.new(light.Seconds, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Brightness = 0 }):Play()
	end
	if Motion.isReduced() then
		ball.Size = Vector3.one * toStuds
	end
	TweenService:Create(ball, TweenInfo.new(seconds, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = Vector3.one * toStuds,
		Transparency = 1,
	}):Play()
	Debris:AddItem(ball, life + 0.1)
end

type Toss = {
	OutSpeed: { number },
	UpSpeed: { number },
	Gravity: number,
	FallSpeed: number,
	Drag: number,
	SpinDegPerSecond: { number },
	LifeSeconds: { number },
	FadeShare: number,
	Scale: { number }?,
	Flat: CFrame,
}

-- Pieces thrown out from a point that tumble down, land flat on `floorY` and fade. A Model piece moves its parts
-- together, all built about one centre. `paint` colors a piece by its index; `dress` adds to each piece once.
local function toss(name: string, amount: number, point: Vector3, floorY: number, motion: Toss, paint: ((number) -> Color3)?, dress: ((Instance) -> ())?)
	local source = template(name)
	if not source then
		return
	end
	local parts: { BasePart } = {}
	local owner: { number } = {}
	local state = {}
	local longest = 0
	for index = 1, amount do
		local piece = source:Clone()
		local own: { BasePart } = {}
		if piece:IsA("BasePart") then
			table.insert(own, piece)
		else
			for _, child in piece:GetChildren() do
				if child:IsA("BasePart") then
					table.insert(own, child)
				end
			end
		end
		local scale = if motion.Scale then between(motion.Scale) else 1
		for _, part in own do
			part.Size *= scale
			if paint then
				part.Color = paint(index)
			end
			table.insert(parts, part)
			table.insert(owner, index)
		end
		if dress then
			dress(piece)
		end
		piece.Parent = workspace.Terrain
		local angle = math.random() * TAU
		local out = between(motion.OutSpeed)
		local life = between(motion.LifeSeconds)
		longest = math.max(longest, life)
		state[index] = {
			piece = piece,
			at = point,
			velocity = Vector3.new(math.cos(angle) * out, between(motion.UpSpeed), math.sin(angle) * out),
			turn = CFrame.Angles(math.random() * TAU, math.random() * TAU, 0),
			spin = Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5).Unit * math.rad(between(motion.SpinDegPerSecond)),
			life = life,
			landed = false,
		}
	end
	local started = os.clock()
	local last = started
	local connection: RBXScriptConnection
	connection = RunService.RenderStepped:Connect(function()
		local now = os.clock()
		local step = math.min(now - last, 0.1)
		last = now
		local elapsed = now - started
		if elapsed >= longest then
			connection:Disconnect()
			for _, s in state do
				s.piece:Destroy()
			end
			return
		end
		for _, s in state do
			if not s.landed then
				local v = s.velocity
				local flat = Vector3.new(v.X, 0, v.Z) * math.exp(-motion.Drag * step)
				local down = math.max(v.Y - motion.Gravity * step, -motion.FallSpeed)
				s.velocity = Vector3.new(flat.X, down, flat.Z)
				s.at += s.velocity * step
				s.turn = CFrame.fromAxisAngle(s.spin.Unit, s.spin.Magnitude * step) * s.turn
				if s.at.Y <= floorY then
					s.at = Vector3.new(s.at.X, floorY, s.at.Z)
					s.turn = CFrame.Angles(0, math.random() * TAU, 0) * motion.Flat
					s.landed = true
				end
			end
			local fadeFrom = s.life * (1 - motion.FadeShare)
			s.shown = math.clamp((elapsed - fadeFrom) / (s.life - fadeFrom), 0, 1)
			s.frame = CFrame.new(s.at) * s.turn
		end
		local frames = table.create(#parts)
		for index, part in parts do
			local s = state[owner[index]]
			frames[index] = s.frame
			part.Transparency = s.shown
		end
		workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
	end)
end

local function confetti(point: Vector3, floorY: number)
	count("confetti")
	local hatch = Config.Hatch
	toss("ConfettiPiece", reduced(hatch.ConfettiCount), point, floorY, {
		OutSpeed = hatch.ConfettiOutSpeed,
		UpSpeed = hatch.ConfettiUpSpeed,
		Gravity = hatch.ConfettiGravity,
		FallSpeed = hatch.ConfettiFallSpeed,
		Drag = hatch.ConfettiDrag,
		SpinDegPerSecond = hatch.ConfettiSpinDegPerSecond,
		LifeSeconds = hatch.ConfettiLifeSeconds,
		FadeShare = hatch.ConfettiFadeShare,
		Scale = hatch.ConfettiScale,
		Flat = CFrame.identity,
	}, function(index: number): Color3
		return Theme.color(hatch.ConfettiColors[(index - 1) % #hatch.ConfettiColors + 1])
	end)
end

-- Glyph stars on billboards that fly out from the burst, spinning, and shrink away.
local function starBurst(point: Vector3, color: Color3, order: number)
	local hatch = Config.Hatch
	local rim = Theme.color(hatch.StarRim)
	local accent = Theme.color(hatch.StarAccent)
	local heroes = tier(hatch.StarHeroCount, order)
	local anchors: { BasePart } = {}
	local stars = {}
	local longest = 0
	local total = reduced(tier(hatch.StarCount, order))
	local view = workspace.CurrentCamera.CFrame
	local offset = math.random() * TAU
	for index = 1, total do
		local studs = tier(hatch.StarStuds, order) * (if index <= heroes then hatch.StarHeroScale else 1)
		local fill = if index > heroes and math.random() < hatch.StarAccentShare then accent else color
		local anchor = Instance.new("Part")
		anchor.Anchored = true
		anchor.CanCollide = false
		anchor.CanQuery = false
		anchor.CanTouch = false
		anchor.Transparency = 1
		anchor.Size = Vector3.one * 0.1
		anchor.CFrame = CFrame.new(point)
		local board = Make.new("BillboardGui", {
			Size = UDim2.fromScale(0, 0),
			AlwaysOnTop = false,
			LightInfluence = 0,
		}, anchor)
		Make.new("ImageLabel", {
			BackgroundTransparency = 1,
			Image = Config.SparkTexture,
			ImageColor3 = Theme.color(hatch.StarGlow),
			ImageTransparency = hatch.StarGlowTransparency,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(hatch.StarGlowShare, hatch.StarGlowShare),
		}, board)
		local turn = Make.frame({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1) }, board)
		for _, layer in { { rim, 1 }, { fill, hatch.StarFillShare } } do
			local glyph = Glyph.new(hatch.StarGlyph, 64, layer[1])
			glyph.Size = UDim2.fromScale(layer[2], layer[2])
			glyph.AnchorPoint = Vector2.new(0.5, 0.5)
			glyph.Position = UDim2.fromScale(0.5, 0.5)
			glyph.Parent = turn
		end
		anchor.Parent = workspace.Terrain
		local angle = offset + (index - 1) / total * TAU + math.rad((math.random() * 2 - 1) * hatch.StarJitterDeg)
		local direction = (view.RightVector * math.cos(angle) + Vector3.yAxis * math.sin(angle) * hatch.StarRiseShare - view.LookVector * between(hatch.StarForward)).Unit
		local life = between(hatch.StarLifeSeconds)
		longest = math.max(longest, life)
		table.insert(anchors, anchor)
		table.insert(stars, {
			board = board,
			turn = turn,
			at = point,
			velocity = direction * between(hatch.StarSpeed),
			studs = studs,
			life = life,
			spin = (math.random() * 2 - 1) * hatch.StarSpinDegPerSecond,
		})
	end
	local started = os.clock()
	local last = started
	local connection: RBXScriptConnection
	connection = RunService.RenderStepped:Connect(function()
		local now = os.clock()
		local step = math.min(now - last, 0.1)
		last = now
		local elapsed = now - started
		if elapsed >= longest then
			connection:Disconnect()
			for _, anchor in anchors do
				anchor:Destroy()
			end
			return
		end
		local frames = table.create(#anchors)
		for index, star in stars do
			star.velocity = star.velocity * math.exp(-hatch.StarDrag * step) - Vector3.new(0, hatch.StarGravity * step, 0)
			star.at += star.velocity * step
			frames[index] = CFrame.new(star.at)
			local grow = math.clamp(elapsed / hatch.StarGrowSeconds, 0, 1)
			local shrinkFrom = star.life * (1 - hatch.StarShrinkShare)
			local shrink = 1 - math.clamp((elapsed - shrinkFrom) / (star.life - shrinkFrom), 0, 1)
			local size = star.studs * math.min(grow, shrink)
			star.board.Size = UDim2.fromScale(size, size)
			star.turn.Rotation = elapsed * star.spin
		end
		workspace:BulkMoveTo(anchors, frames, Enum.BulkMoveMode.FireCFrameChanged)
	end)
end

-- A ring of segments that runs out along the floor from under the burst and fades.
local function wave(center: Vector3, color: Color3, toStuds: number, thick: number?)
	local source = template("WaveSegment")
	if not source or Motion.isReduced() then
		return
	end
	local hatch = Config.Hatch
	local scale = thick or 1
	local segments: { BasePart } = {}
	for _ = 1, hatch.WaveSegments do
		local segment = source:Clone() :: BasePart
		segment.Size = Vector3.new(segment.Size.X * scale, segment.Size.Y * scale, segment.Size.Z)
		segment.Color = color
		segment.Parent = workspace.Terrain
		table.insert(segments, segment)
	end
	local started = os.clock()
	local connection: RBXScriptConnection
	connection = RunService.RenderStepped:Connect(function()
		local share = math.clamp((os.clock() - started) / hatch.WaveSeconds, 0, 1)
		if share >= 1 then
			connection:Disconnect()
			for _, segment in segments do
				segment:Destroy()
			end
			return
		end
		local eased = 1 - (1 - share) ^ 2
		local radius = hatch.WaveFromStuds + (toStuds - hatch.WaveFromStuds) * eased
		local chord = TAU * radius / #segments
		local frames = table.create(#segments)
		for index, segment in segments do
			local angle = (index - 1) / #segments * TAU
			segment.Size = Vector3.new(segment.Size.X, segment.Size.Y, chord * hatch.WaveChordShare)
			segment.Transparency = share
			frames[index] = CFrame.new(center + Vector3.new(math.cos(angle) * radius, 0, math.sin(angle) * radius)) * CFrame.Angles(0, -angle, 0)
		end
		workspace:BulkMoveTo(segments, frames, Enum.BulkMoveMode.FireCFrameChanged)
	end)
end

function Vfx.hatch(at: Vector3, rarityId: string)
	count("hatch")
	local row = Rarities.ById[rarityId]
	local order: number = if row then row.Order else 1
	local hatch = Config.Hatch
	local color = Theme.rarityFill(rarityId)
	local point = at + Vector3.new(0, hatch.LiftStuds, 0)
	local grow = 1 + hatch.SparkGrowthPerTier * (order - 1)
	local size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, hatch.SparkSize[2] * hatch.SparkBirthShare * grow),
		NumberSequenceKeypoint.new(hatch.SparkPeakAt, hatch.SparkSize[2] * grow),
		NumberSequenceKeypoint.new(1, hatch.SparkSize[1] * 0.4 * grow),
	})
	swell("HatchFlash", point, color, tier(hatch.FlashStuds, order), 0, hatch.FlashSeconds, {
		Range = tier(hatch.LightRangeStuds, order),
		Brightness = tier(hatch.LightBrightness, order),
		Seconds = hatch.LightSeconds,
	})
	if not Motion.isReduced() then
		swell("HatchRing", point, color, tier(hatch.RingToStuds, order), hatch.RingFromTransparency, hatch.RingSeconds)
	end
	emitAt("HatchSparks", point, reduced(tier(hatch.SparkCount, order)), color, size)
	starBurst(point, color, order)
	emitAt("HatchRays", point, reduced(tier(hatch.RayCount, order)), ColorSequence.new({
		ColorSequenceKeypoint.new(0, Theme.color(hatch.RayHotColor)),
		ColorSequenceKeypoint.new(0.35, color),
		ColorSequenceKeypoint.new(1, color),
	}))
	local floorY = at.Y - hatch.ConfettiFloorDropStuds
	wave(Vector3.new(at.X, floorY + hatch.WaveLiftStuds, at.Z), color, tier(hatch.WaveToStuds, order), hatch.WaveThickScale)
	if order >= CONFETTI_ORDER then
		confetti(point, floorY)
	end
end

-- One firework shell: a flash and a burst of sparks in the sky.
function Vfx.shell(at: Vector3, color: Color3)
	count("shell")
	local look = Config.SpeedGate
	swell("HatchFlash", at, color, look.ShellFlashStuds, 0, look.ShellFlashSeconds)
	emitAt("HatchSparks", at, reduced(look.ShellSparks), color, NumberSequence.new(look.ShellSparkStuds[1], look.ShellSparkStuds[2]))
end

function Vfx.coinBurst(at: Vector3)
	count("coinBurst")
	local coin = Config.Coin
	local point = at + Vector3.new(0, coin.LiftStuds, 0)
	emitAt("Coin", point, reduced(coin.Count))
	toss("CoinPiece", reduced(coin.Pieces), point, at.Y - coin.PieceFloorDropStuds, {
		OutSpeed = coin.PieceOutSpeed,
		UpSpeed = coin.PieceUpSpeed,
		Gravity = coin.PieceGravity,
		FallSpeed = coin.PieceFallSpeed,
		Drag = coin.PieceDrag,
		SpinDegPerSecond = coin.PieceSpinDegPerSecond,
		LifeSeconds = coin.PieceLifeSeconds,
		FadeShare = coin.PieceFadeShare,
		Flat = CFrame.Angles(0, 0, math.pi / 2),
	}, nil, function(piece: Instance)
		local face = piece:FindFirstChild("Face")
		if not face then
			return
		end
		for _, side in { Enum.NormalId.Left, Enum.NormalId.Right } do
			local surface = Make.new("SurfaceGui", {
				Face = side,
				CanvasSize = Vector2.new(coin.PieceMarkPx, coin.PieceMarkPx),
				LightInfluence = 1,
			}, face)
			Glyph.new(coin.PieceMark, coin.PieceMarkPx, Theme.color(coin.PieceMarkColor)).Parent = surface
		end
	end)
end

function Vfx.wantsBeam(rarityId: string): boolean
	local row = Rarities.ById[rarityId]
	return row ~= nil and row.Order >= BEAM_ORDER
end

function Vfx.skyBeam(at: Vector3, rarityId: string)
	local source = template("SkyBeam")
	if not source then
		return
	end
	count("skyBeam")
	local config = Config.SkyBeam
	local model = source:Clone() :: Model
	model:PivotTo(CFrame.new(at))
	local rarity = Theme.rarityFill(rarityId)
	local beams: { Beam } = {}
	local motes: ParticleEmitter? = nil
	local light: PointLight? = nil
	for _, item in model:GetDescendants() do
		if item:IsA("Beam") then
			local paint = item:GetAttribute("Paint")
			item.Color = ColorSequence.new(if type(paint) == "string" and paint ~= "" then Theme.color(paint) else rarity)
			item.Enabled = true
			table.insert(beams, item)
		elseif item:IsA("ParticleEmitter") then
			item.Color = ColorSequence.new(rarity, Theme.color("Paper"))
			item.Rate = if Motion.isReduced() then config.MoteRate / 2 else config.MoteRate
			motes = item
		elseif item:IsA("PointLight") then
			item.Color = rarity
			light = item
		end
	end
	model.Parent = workspace.Terrain
	local crown = at + Vector3.new(0, config.RingLiftStuds, 0)
	task.spawn(function()
		local stop = os.clock() + config.Seconds - config.FadeSeconds
		while os.clock() < stop and model.Parent do
			wave(crown, rarity, config.RingStuds, config.RingThickScale)
			task.wait(config.RingEverySeconds)
		end
	end)
	local started = os.clock()
	local connection: RBXScriptConnection
	connection = RunService.RenderStepped:Connect(function()
		local elapsed = os.clock() - started
		if elapsed >= config.Seconds then
			connection:Disconnect()
			model:Destroy()
			return
		end
		local fadeIn = math.clamp(elapsed / config.FadeSeconds, 0, 1)
		local fadeOut = math.clamp((config.Seconds - elapsed) / config.FadeSeconds, 0, 1)
		local hide = 1 - math.min(fadeIn, fadeOut)
		local pulse = if Motion.isReduced() then 0 else math.sin(elapsed * config.PulseHz * TAU) * config.PulseShare
		for _, beam in beams do
			local own = beam:GetAttribute("Shown")
			local shown = math.clamp((if type(own) == "number" then own else 0) + pulse, 0, 1)
			local foot = shown + (1 - shown) * hide
			beam.Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 1),
				NumberSequenceKeypoint.new(config.FootFadeShare, foot),
				NumberSequenceKeypoint.new(config.MidFadeAt, foot + (1 - foot) * config.MidFadeShare),
				NumberSequenceKeypoint.new(1, 1),
			})
		end
		if light then
			light.Brightness = config.LightBrightness * (1 - hide)
		end
		if motes and elapsed >= config.Seconds - config.FadeSeconds then
			motes.Rate = 0
		end
	end)
end

-- Stars that circle above a bonked character's head until the stun ends.
function Vfx.stars(character: Instance, seconds: number)
	local head = if character:IsA("BasePart") then character else character:FindFirstChild("Head")
	local source = template("BonkStars")
	if not (head and head:IsA("BasePart") and source) then
		return
	end
	count("stars")
	local config = Config.BonkStars
	local model = source:Clone() :: Model
	local parts: { BasePart } = {}
	for _, item in model:GetChildren() do
		if item:IsA("BasePart") then
			item.Transparency = 1
			local board = Make.new("BillboardGui", {
				Size = UDim2.fromScale(config.StarStuds, config.StarStuds),
				LightInfluence = 0,
				MaxDistance = config.MaxDistanceStuds,
			}, item)
			for _, layer in { { config.Rim, 1 }, { config.Color, config.FillShare } } do
				local star = Glyph.new(config.Glyph, config.GlyphPx, Theme.color(layer[1]))
				star.Size = UDim2.fromScale(layer[2], layer[2])
				star.AnchorPoint = Vector2.new(0.5, 0.5)
				star.Position = UDim2.fromScale(0.5, 0.5)
				star.Parent = board
			end
			table.insert(parts, item)
		end
	end
	model.Parent = workspace.Terrain
	local started = os.clock()
	local connection: RBXScriptConnection
	connection = RunService.RenderStepped:Connect(function()
		local elapsed = os.clock() - started
		if elapsed >= seconds or not head.Parent then
			connection:Disconnect()
			model:Destroy()
			return
		end
		local top = head.Position + Vector3.new(0, head.Size.Y / 2 + config.AboveHeadStuds, 0)
		local turn = if Motion.isReduced() then 0 else elapsed * config.TurnsPerSecond * TAU
		for index, part in parts do
			local angle = turn + (index - 1) / #parts * TAU
			local bob = math.sin(angle * 2) * config.BobStuds
			part.CFrame = CFrame.new(top + Vector3.new(math.cos(angle) * config.RadiusStuds, bob, math.sin(angle) * config.RadiusStuds))
		end
	end)
end

function Vfx.grabSparkle(at: Vector3)
	count("grabSparkle")
	local config = Config.GrabSparkle
	emitAt("HatchSparks", at, reduced(config.Count), Theme.color(config.Color), NumberSequence.new(config.SizeStuds[1], config.SizeStuds[2]))
end

-- A burst between the bonked player and the guardian, at the height of the hit.
-- `hold` stretches the pop for a still: one capture lands seconds after its call. With `follow` the pop rides the
-- bonked player's slide: left at the hit, it hung in the air away from the player (G6.1 grab round 5).
function Vfx.bonkHit(target: Vector3, from: Vector3, hold: number?, follow: BasePart?)
	count("bonkHit")
	local config = Config.BonkHit
	local at = target:Lerp(Vector3.new(from.X, target.Y, from.Z), config.AheadShare)
	local hit = at + Vector3.new(0, config.LiftStuds, 0)
	emitAt("HatchSparks", hit, reduced(config.Count), Theme.color(config.Color), NumberSequence.new(config.SizeStuds[1], config.SizeStuds[2]))
	local pop = Config.BonkPop
	local above = hit + Vector3.new(0, pop.RiseStuds, 0)
	local anchor = Instance.new("Attachment")
	anchor.Name = "BonkPop"
	anchor.Parent = workspace.Terrain
	anchor.WorldPosition = above
	-- Not AlwaysOnTop: in play an AlwaysOnTop billboard drew nothing, while the same one without it drew.
	local board = Make.new("BillboardGui", {
		Size = UDim2.fromOffset(pop.SizePx, pop.SizePx),
		AlwaysOnTop = false,
		LightInfluence = 0,
		MaxDistance = pop.MaxDistanceStuds,
	}, anchor)
	board.Adornee = anchor
	local group = Make.frame({
		Name = "Pop",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(1, 1),
	}, board)
	-- The Ink star a little larger than the Sun one gives the Sun star its outline.
	for _, layer in {
		{ pop.Back, pop.BackShare, pop.BackTurnDeg },
		{ pop.Rim, 1, 0 },
		{ pop.Fill, pop.FillShare, 0 },
	} do
		local star = Glyph.new(pop.Glyph, math.floor(pop.SizePx * layer[2]), Theme.color(layer[1]))
		-- By scale, so the star follows the group's squash.
		star.Size = UDim2.fromScale(layer[2], layer[2])
		star.AnchorPoint = Vector2.new(0.5, 0.5)
		star.Position = UDim2.fromScale(0.5, 0.5)
		star.Rotation = layer[3]
		star.Parent = group
	end
	local scale = Make.scale(group, if Motion.isReduced() then 1 else pop.FromScale)
	if not Motion.isReduced() then
		TweenService:Create(scale, TweenInfo.new(pop.GrowSeconds, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
		group.Size = UDim2.fromScale(pop.SquashFrom[1], pop.SquashFrom[2])
		TweenService:Create(group, TweenInfo.new(pop.SquashSeconds, Enum.EasingStyle.Elastic, Enum.EasingDirection.Out), { Size = UDim2.fromScale(1, 1) }):Play()
	end
	local holdSeconds = hold or pop.HoldSeconds
	task.delay(pop.GrowSeconds + holdSeconds, function()
		if Motion.isReduced() then
			board.Enabled = false
		else
			TweenService:Create(scale, TweenInfo.new(pop.ShrinkSeconds, Enum.EasingStyle.Back, Enum.EasingDirection.In), { Scale = 0 }):Play()
		end
	end)
	local life = pop.GrowSeconds + holdSeconds + pop.ShrinkSeconds + 0.1
	Debris:AddItem(anchor, life)
	if follow then
		local offset = above - follow.Position
		local connection: RBXScriptConnection
		connection = RunService.RenderStepped:Connect(function()
			if not anchor.Parent or not follow.Parent then
				connection:Disconnect()
				return
			end
			anchor.WorldPosition = follow.Position + offset
		end)
		task.delay(life, function()
			connection:Disconnect()
		end)
	end
end

function Vfx.dust(parent: BasePart): ParticleEmitter?
	local source = template("Dust")
	if not source then
		return nil
	end
	local holder = source:Clone() :: Attachment
	holder.Parent = parent
	return holder:FindFirstChildOfClass("ParticleEmitter")
end

function Vfx.puff(at: Vector3, amount: number)
	count("puff")
	emitAt("Dust", at, reduced(amount))
end

function Vfx.setDust(emitter: ParticleEmitter, running: boolean)
	emitter.Rate = if running and not Motion.isReduced() then Config.Dust.Rate else 0
end

--------------------------------------------------------------------------------
-- The fire call
--------------------------------------------------------------------------------

local FIRE = Config.CallFire

local function fireColor(name: string): Color3
	return Color3.fromHex(Callouts.Kinds.fire.Colors[name])
end

export type Flame = { Model: Model, Blobs: { { Part: BasePart, Layer: number, Blob: number } }, Embers: ParticleEmitter?, Lick: Fire? }

-- A copy of the flame template inside parent, hidden until posed.
function Vfx.callFlame(parent: Instance): Flame?
	local source = template("CallFlame")
	if not source then
		return nil
	end
	count("callFlame")
	local model = source:Clone() :: Model
	local blobs = {}
	for _, child in model:GetChildren() do
		if child:IsA("BasePart") then
			child.Transparency = 1
			table.insert(blobs, { Part = child, Layer = child:GetAttribute("Layer") :: number, Blob = child:GetAttribute("Blob") :: number })
		end
	end
	model.Parent = parent
	local core = model.PrimaryPart
	return {
		Model = model,
		Blobs = blobs,
		Embers = core and core:FindFirstChildOfClass("ParticleEmitter"),
		Lick = core and core:FindFirstChildOfClass("Fire"),
	}
end

-- Poses a flame standing on foot, `outer` studs tall at full flicker. Hidden when not shown.
function Vfx.poseFlame(flame: Flame, foot: Vector3, outer: number, heat: number, seed: number, shown: boolean)
	local reduced = Motion.isReduced()
	local now = os.clock()
	local hz = if reduced then FIRE.ReducedFlickerHz else FIRE.FlickerHz
	local parts, frames = {}, {}
	for _, item in flame.Blobs do
		local layer = FIRE.FlameLayers[item.Layer]
		local shape = FIRE.FlameBlobs[item.Blob]
		item.Part.Transparency = if shown then layer.Transparency else 1
		if shown then
			local phase = seed * 1.7 + item.Layer * 0.9 + item.Blob * 2.3
			local flicker = 1 + math.sin(now * TAU * hz + phase) * FIRE.FlickerShare
			local height = outer * layer.Share * flicker
			local width = height * FIRE.FlameWidthShare * shape.Width
			local sway = if reduced then 0 else math.sin(now * TAU * FIRE.WobbleHz + phase) * FIRE.WobbleShare * height * shape.Lift
			item.Part.Size = Vector3.new(width, height * shape.Height, width)
			table.insert(parts, item.Part)
			table.insert(frames, CFrame.new(foot + Vector3.new(sway, height * shape.Lift - FIRE.SinkStuds, sway * 0.5)))
		end
	end
	if #parts > 0 then
		workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
	end
	if flame.Embers then
		flame.Embers.Rate = if shown and not reduced then FIRE.EmberRate * heat else 0
	end
	if flame.Lick then
		flame.Lick.Enabled = shown
		if shown then
			flame.Lick.Size = math.max(FIRE.LickMinStuds, outer * FIRE.LickShare)
		end
	end
end

local function holderIn(name: string, parent: Instance): ParticleEmitter?
	local source = template(name)
	if not source then
		return nil
	end
	local holder = source:Clone() :: Attachment
	holder.Parent = parent
	return holder:FindFirstChildOfClass("ParticleEmitter")
end

-- The smoke column, rising from parent. Its rate follows the share of flames still lit.
function Vfx.callSmoke(parent: BasePart): ParticleEmitter?
	count("callSmoke")
	return holderIn("CallSmoke", parent)
end

function Vfx.setCallSmoke(emitter: ParticleEmitter, litShare: number)
	emitter.Rate = FIRE.SmokeRate * litShare
end

function Vfx.callSplash(parent: BasePart): ParticleEmitter?
	return holderIn("CallSplash", parent)
end

function Vfx.setCallSplash(emitter: ParticleEmitter, on: boolean)
	emitter.Rate = if on then FIRE.SplashRate else 0
end

-- The stream from a nozzle to a flame.
function Vfx.callWater(from: Attachment, to: Attachment, parent: Instance): Beam?
	local source = template("CallWater")
	if not source then
		return nil
	end
	count("callWater")
	local beam = source:Clone() :: Beam
	beam.Attachment0 = from
	beam.Attachment1 = to
	beam.Parent = parent
	return beam
end

-- The hose from the tank on the back to the held nozzle.
function Vfx.callHose(from: Attachment, to: Attachment, parent: Instance): Beam?
	local source = template("CallHose")
	if not source then
		return nil
	end
	local beam = source:Clone() :: Beam
	beam.Attachment0 = from
	beam.Attachment1 = to
	beam.Parent = parent
	return beam
end

-- A nozzle welded into a hand, running on along the arm: its tip (+X) points where the raised arm points.
function Vfx.heldNozzle(hand: BasePart): BasePart?
	local source = template("CallNozzle")
	if not source then
		return nil
	end
	local nozzle = source:Clone() :: BasePart
	nozzle.CFrame = hand.CFrame * CFrame.new(0, -hand.Size.Y / 2 - nozzle.Size.X / 4, 0) * CFrame.Angles(0, 0, -math.pi / 2)
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = hand
	weld.Part1 = nozzle
	weld.Parent = nozzle
	nozzle.Parent = hand
	return nozzle
end

-- A puff of steam where a flame went out.
function Vfx.steamPuff(at: Vector3)
	count("steamPuff")
	emitAt("CallSteam", at, reduced(FIRE.SteamBurst))
end

-- The last flame out: a ring of steam runs out over the ground and the core color sparkles.
function Vfx.fireOut(center: Vector3)
	count("fireOut")
	emitAt("CallSteam", center + Vector3.new(0, FIRE.OutRingLiftStuds, 0), reduced(FIRE.OutSteamBurst))
	wave(center + Vector3.new(0, FIRE.OutRingLiftStuds, 0), fireColor("Steam"), FIRE.OutRingStuds, FIRE.OutRingThick)
	emitAt("HatchSparks", center + Vector3.new(0, FIRE.OutSparkLiftStuds, 0), reduced(FIRE.OutSparkCount), fireColor("Core"), NumberSequence.new(FIRE.OutSparkSize[1], FIRE.OutSparkSize[2]))
end

local function coinDisc(size: number, parent: Instance): Frame
	local disc = Make.fill("Sun", {
		Name = "Coin",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromOffset(size, size),
	}, parent)
	Make.corner(disc, "Full")
	Make.stroke(disc, "Thin", "SunDeep")
	local glyph = Glyph.new("coin", math.floor(size * 0.7), Theme.color("Ink"))
	glyph.AnchorPoint = Vector2.new(0.5, 0.5)
	glyph.Position = UDim2.fromScale(0.5, 0.5)
	glyph.Parent = disc
	return disc
end

-- Coins that fly from a point in the world to a HUD element, one after another along an arc.
function Vfx.coinStream(fromWorld: Vector3, target: GuiObject)
	count("coinStream")
	local camera = workspace.CurrentCamera
	if not camera then
		return
	end
	local config = Config.CoinStream
	local screen, onScreen = camera:WorldToViewportPoint(fromWorld)
	local root = Layers.root("Overlays")
	local scale = Layers.scale()
	local inset = root.AbsolutePosition
	local from = if onScreen then Vector2.new(screen.X, screen.Y) - inset else root.AbsoluteSize / 2
	local goal = target.AbsolutePosition + target.AbsoluteSize / 2 - inset
	local amount = reduced(config.Count)
	for index = 1, amount do
		task.delay((index - 1) * config.GapSeconds, function()
			local coin = coinDisc(math.floor(config.SizePx * scale), root)
			coin.Position = UDim2.fromOffset(from.X, from.Y)
			local started = os.clock()
			local lift = config.ArcPx * scale
			local connection: RBXScriptConnection
			connection = RunService.RenderStepped:Connect(function()
				local share = math.clamp((os.clock() - started) / config.Seconds, 0, 1)
				local eased = share * share * (3 - 2 * share)
				local point = from:Lerp(goal, eased) - Vector2.new(0, math.sin(share * math.pi) * lift)
				coin.Position = UDim2.fromOffset(point.X, point.Y)
				if share >= 1 then
					connection:Disconnect()
					coin:Destroy()
				end
			end)
		end)
	end
end

-- A small "+cash" tag that rises over a stand and fades.
function Vfx.cashTick(adornee: Instance, amount: number)
	count("cashTick")
	local config = Config.StandTick
	local billboard = Make.new("BillboardGui", {
		Name = "CashTick",
		Adornee = adornee,
		Size = UDim2.fromOffset(config.WidthPx * config.Scale, config.HeightPx * config.Scale),
		StudsOffsetWorldSpace = Vector3.new(0, config.LiftStuds, 0),
		StudsOffset = Vector3.new(0, 0, config.TowardCameraStuds),
		AlwaysOnTop = false,
		LightInfluence = 0,
		MaxDistance = config.RangeStuds,
		ResetOnSpawn = false,
	}, Layers.gui("Overlays"))
	local group = Make.new("CanvasGroup", {
		Name = "Group",
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
	}, billboard)
	local row = Make.frame({
		Name = "Row",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(1 / config.Scale, 1 / config.Scale),
	}, group)
	local pop = Make.new("UIScale", { Scale = if Motion.isReduced() then config.Scale else config.Scale * config.PopFromShare }, row)
	if not Motion.isReduced() then
		TweenService:Create(pop, TweenInfo.new(config.PopSeconds, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = config.Scale }):Play()
	end
	Make.list(row, "H", Theme.Space.S, { HorizontalAlignment = Enum.HorizontalAlignment.Center })
	local disc = coinDisc(math.floor(config.HeightPx * 0.62), row)
	disc.LayoutOrder = 1
	local label = Make.label(Copy.named(Text.Hud.CashTick, { cash = Format.cash(amount) }), { Size = "Title", Font = "Numbers", Text = "TextOnDark", On = "Ink" }, { LayoutOrder = 2 }, row)
	Make.new("UIStroke", { Color = Theme.color("Ink"), Thickness = Theme.Stroke.Regular }, label)
	local rise = if Motion.isReduced() then 0 else config.RiseStuds
	local info = TweenInfo.new(config.LifeSeconds, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	TweenService:Create(billboard, info, { StudsOffsetWorldSpace = Vector3.new(0, config.LiftStuds + rise, 0) }):Play()
	local fade = TweenService:Create(group, TweenInfo.new(config.LifeSeconds * 0.4, Enum.EasingStyle.Linear, Enum.EasingDirection.In, 0, false, config.LifeSeconds * 0.6), { GroupTransparency = 1 })
	fade.Completed:Once(function()
		billboard:Destroy()
	end)
	fade:Play()
end

function Vfx.counts(): { [string]: number }
	return table.clone(played)
end

return Vfx
