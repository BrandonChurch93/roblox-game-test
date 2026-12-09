--!strict
local DayCycle = {}

export type Values = { [string]: any }
export type Prepared = { Frames: { { Clock: number, Values: Values } } }
export type Targets = {
	Lighting: Lighting,
	Atmosphere: Atmosphere,
	Bloom: BloomEffect,
	ColorCorrection: ColorCorrectionEffect,
}

local HOURS_PER_DAY = 24
local SKIP = { ClockTime = true }

function DayCycle.clockTime(
	position: number,
	daySeconds: number,
	nightSeconds: number,
	dayStartClock: number,
	nightStartClock: number
): number
	local cycle = daySeconds + nightSeconds
	local at = position % cycle
	if at < daySeconds then
		return dayStartClock + at / daySeconds * (nightStartClock - dayStartClock)
	end
	local nightHours = HOURS_PER_DAY - nightStartClock + dayStartClock
	return (nightStartClock + (at - daySeconds) / nightSeconds * nightHours) % HOURS_PER_DAY
end

function DayCycle.nightNumber(position: number, daySeconds: number, nightSeconds: number): number
	return math.floor((position - daySeconds) / (daySeconds + nightSeconds))
end

function DayCycle.isNight(clock: number, dayStartClock: number, nightStartClock: number): boolean
	return clock < dayStartClock or clock >= nightStartClock
end

function DayCycle.prepare(lighting: any): Prepared
	local frames = {}
	for _, frame in lighting.Frames do
		local look = lighting.Looks[frame.Look]
		assert(look, "DayCycle: no look named " .. tostring(frame.Look))
		local values: Values = {}
		for key, value in look do
			if not SKIP[key] then
				values[key] = if type(value) == "string" then Color3.fromHex(value) else value
			end
		end
		table.insert(frames, { Clock = frame.Clock, Values = values })
	end
	table.sort(frames, function(a, b)
		return a.Clock < b.Clock
	end)
	return { Frames = frames }
end

function DayCycle.blend(prepared: Prepared, clock: number): Values
	local frames = prepared.Frames
	local count = #frames
	local at = clock % HOURS_PER_DAY
	local from, to = frames[count], frames[1]
	local fromClock, toClock = from.Clock - HOURS_PER_DAY, to.Clock
	for index = 1, count do
		local frame = frames[index]
		if frame.Clock <= at then
			from, fromClock = frame, frame.Clock
			local nextFrame = frames[index % count + 1]
			to = nextFrame
			toClock = if index == count then nextFrame.Clock + HOURS_PER_DAY else nextFrame.Clock
		end
	end
	local span = toClock - fromClock
	local share = if span > 0 then math.clamp((at - fromClock) / span, 0, 1) else 0
	local result: Values = {}
	for key, a in from.Values do
		local b = to.Values[key]
		if typeof(a) == "Color3" then
			result[key] = (a :: Color3):Lerp(b, share)
		else
			result[key] = a + (b - a) * share
		end
	end
	return result
end

function DayCycle.grade(values: Values, grade: any, share: number): Values
	if not grade or share <= 0 then
		return values
	end
	local result = table.clone(values)
	for key, change in grade do
		local base = result[key]
		if base == nil then
			continue
		end
		if type(change) == "string" then
			-- A zone's color multiplies the look's: replacing it turned the whole noon scene violet in Neon Arcade and warmed Ember's night.
			local from, by = base :: Color3, Color3.fromHex(change)
			result[key] = from:Lerp(Color3.new(from.R * by.R, from.G * by.G, from.B * by.B), share)
		else
			result[key] = base + change * share
		end
	end
	return result
end

function DayCycle.apply(values: Values, targets: Targets)
	local lighting = targets.Lighting
	lighting.Brightness = values.Brightness
	lighting.OutdoorAmbient = values.OutdoorAmbient
	lighting.ColorShift_Top = values.ColorShiftTop
	local atmosphere = targets.Atmosphere
	atmosphere.Color = values.AtmosphereColor
	atmosphere.Decay = values.AtmosphereDecay
	atmosphere.Density = values.Density
	atmosphere.Haze = values.Haze
	atmosphere.Glare = values.Glare
	local bloom = targets.Bloom
	bloom.Intensity = values.BloomIntensity
	bloom.Size = values.BloomSize
	bloom.Threshold = values.BloomThreshold
	local correction = targets.ColorCorrection
	correction.Contrast = values.Contrast
	correction.Saturation = values.Saturation
	correction.TintColor = values.Tint
end

return DayCycle
