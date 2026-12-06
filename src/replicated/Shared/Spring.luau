--!strict
local Spring = {}
Spring.__index = Spring

export type Spring = {
	Value: number,
	Velocity: number,
	Target: number,
	Frequency: number,
	Damping: number,
	step: (self: Spring, dt: number) -> number,
	impulse: (self: Spring, velocity: number) -> (),
	snap: (self: Spring, value: number) -> (),
	isResting: (self: Spring, epsilon: number?) -> boolean,
}

function Spring.new(initial: number, frequency: number, damping: number): Spring
	local self = setmetatable({
		Value = initial,
		Velocity = 0,
		Target = initial,
		Frequency = frequency,
		Damping = damping,
	}, Spring)
	return self :: any
end

function Spring.step(self: any, dt: number): number
	local omega = self.Frequency * 2 * math.pi
	local zeta = self.Damping
	local offset = self.Value - self.Target
	local velocity = self.Velocity
	local newOffset: number
	local newVelocity: number
	if zeta < 1 then
		local alpha = omega * math.sqrt(1 - zeta * zeta)
		local decay = math.exp(-zeta * omega * dt)
		local cosine = math.cos(alpha * dt)
		local sine = math.sin(alpha * dt)
		local c2 = (velocity + zeta * omega * offset) / alpha
		newOffset = decay * (offset * cosine + c2 * sine)
		newVelocity = decay * ((c2 * alpha - zeta * omega * offset) * cosine - (offset * alpha + zeta * omega * c2) * sine)
	else
		local decay = math.exp(-omega * dt)
		local c2 = velocity + omega * offset
		newOffset = decay * (offset + c2 * dt)
		newVelocity = decay * (c2 - omega * (offset + c2 * dt))
	end
	self.Value = self.Target + newOffset
	self.Velocity = newVelocity
	return self.Value
end

function Spring.impulse(self: any, velocity: number)
	self.Velocity += velocity
end

function Spring.snap(self: any, value: number)
	self.Value = value
	self.Target = value
	self.Velocity = 0
end

function Spring.isResting(self: any, epsilon: number?): boolean
	local limit = epsilon or 0.001
	return math.abs(self.Value - self.Target) < limit and math.abs(self.Velocity) < limit
end

return Spring
