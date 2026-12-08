-- Spring: a springy value that bounces toward a target. Used for weapon
-- sway, recoil and camera kick, so motion feels smooth instead of robotic.
--   speed   how fast it moves (higher = snappier)
--   damper  how bouncy (1 = no bounce, lower = more wobble)

local Spring = {}
Spring.__index = Spring

export type Spring = typeof(setmetatable(
	{} :: { Position: Vector3, Velocity: Vector3, Target: Vector3, Speed: number, Damper: number },
	Spring
))

function Spring.new(speed: number?, damper: number?): Spring
	return setmetatable({
		Position = Vector3.zero,
		Velocity = Vector3.zero,
		Target = Vector3.zero,
		Speed = speed or 15,
		Damper = damper or 0.8,
	}, Spring)
end

-- Push it so it peaks at roughly "amount" away from where it is
function Spring.kick(self: Spring, amount: Vector3)
	self.Velocity += amount * self.Speed * 2.72
end

function Spring.update(self: Spring, dt: number): Vector3
	dt = math.min(dt, 0.1)
	local steps = math.max(1, math.ceil(dt / (1 / 120)))
	local h = dt / steps
	local stiffness = self.Speed * self.Speed
	local friction = 2 * self.Speed * self.Damper
	for _ = 1, steps do
		local acceleration = (self.Target - self.Position) * stiffness - self.Velocity * friction
		self.Velocity += acceleration * h
		self.Position += self.Velocity * h
	end
	return self.Position
end

function Spring.reset(self: Spring, position: Vector3?)
	self.Position = position or Vector3.zero
	self.Velocity = Vector3.zero
end

return Spring
