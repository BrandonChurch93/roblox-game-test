--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local Format = require(Shared.Format)

local Countdown = {}
Countdown.__index = Countdown

export type Props = {
	Label: TextLabel,
	EndsAt: number,
	Now: (() -> number)?,
	Write: ((clock: string, seconds: number) -> string)?,
	OnTick: ((secondsLeft: number) -> ())?,
	OnDone: (() -> ())?,
}

export type Countdown = typeof(setmetatable({} :: {
	_label: TextLabel,
	_sizer: TextLabel,
	_endsAt: number,
	_now: () -> number,
	_write: ((clock: string, seconds: number) -> string)?,
	_onTick: ((secondsLeft: number) -> ())?,
	_onDone: (() -> ())?,
	_shown: number,
	_done: boolean,
}, Countdown))

local UNSET = -1
local SIZER = "Sizer"
local WIDEST_DIGIT = "0"

local live: { [Countdown]: boolean } = {}
local liveCount = 0
local driver: RBXScriptConnection? = nil

local function serverNow(): number
	return workspace:GetServerTimeNow()
end

local function forget(countdown: Countdown)
	if live[countdown] then
		live[countdown] = nil
		liveCount -= 1
		if liveCount <= 0 and driver then
			liveCount = 0
			driver:Disconnect()
			driver = nil
		end
	end
end

local function refresh(self: Countdown)
	if self._label.Parent == nil then
		forget(self)
		return
	end
	local left = math.max(0, self._endsAt - self._now())
	local whole = math.ceil(left)
	if whole ~= self._shown then
		self._shown = whole
		local clock = Format.clock(whole)
		local text = if self._write then self._write(clock, whole) else clock
		self._label.Text = text
		self._sizer.Text = (string.gsub(text, "%d", WIDEST_DIGIT))
	end
	if self._onTick then
		self._onTick(left)
	end
	if left <= 0 and not self._done then
		self._done = true
		forget(self)
		if self._onDone then
			task.spawn(self._onDone)
		end
	end
end

local function step()
	for countdown in live do
		refresh(countdown)
	end
end

-- Digits differ in width, so a counting label would change size every second. An automatic
-- label is at least as wide as its children: this hidden copy holds the widest digit in every place.
local function sizerFor(label: TextLabel): TextLabel
	local existing = label:FindFirstChild(SIZER)
	if existing and existing:IsA("TextLabel") then
		return existing
	end
	local sizer = Instance.new("TextLabel")
	sizer.Name = SIZER
	sizer.BackgroundTransparency = 1
	sizer.BorderSizePixel = 0
	sizer.TextTransparency = 1
	sizer.AutomaticSize = Enum.AutomaticSize.XY
	sizer.FontFace = label.FontFace
	sizer.TextSize = label.TextSize
	sizer.Text = ""
	sizer.Parent = label
	return sizer
end

-- The end time is a server time, so a countdown reads the same after a rejoin and never restarts.
function Countdown.new(props: Props): Countdown
	local self = setmetatable({
		_label = props.Label,
		_sizer = sizerFor(props.Label),
		_endsAt = props.EndsAt,
		_now = props.Now or serverNow,
		_write = props.Write,
		_onTick = props.OnTick,
		_onDone = props.OnDone,
		_shown = UNSET,
		_done = false,
	}, Countdown)
	live[self] = true
	liveCount += 1
	if not driver then
		driver = RunService.Heartbeat:Connect(step)
	end
	refresh(self)
	return self
end

function Countdown.setEnd(self: Countdown, endsAt: number)
	self._endsAt = endsAt
	self._done = false
	if not live[self] then
		live[self] = true
		liveCount += 1
		if not driver then
			driver = RunService.Heartbeat:Connect(step)
		end
	end
	refresh(self)
end

function Countdown.secondsLeft(self: Countdown): number
	return math.max(0, self._endsAt - self._now())
end

function Countdown.Destroy(self: Countdown)
	forget(self)
end

function Countdown.liveCount(): number
	return liveCount
end

return Countdown
