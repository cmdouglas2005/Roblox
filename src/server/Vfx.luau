-- Vfx: splats, sparks, explosions and tracers. Server-made, so everyone sees them.

local Debris = game:GetService("Debris")
local TweenService = game:GetService("TweenService")

local Vfx = {}

local folder: Folder

local SPARKLE = "rbxasset://textures/particles/sparkles_main.dds"
local SMOKE = "rbxasset://textures/particles/smoke_main.dds"

function Vfx.init(): Folder
	folder = Instance.new("Folder")
	folder.Name = "Effects"
	folder.Parent = workspace
	return folder
end

function Vfx.folder(): Folder
	return folder
end

local function effectPart(props: { [string]: any }): Part
	local part = Instance.new("Part")
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Material = Enum.Material.SmoothPlastic
	if props.Shape then
		part.Shape = props.Shape
	end
	for key, value in props do
		if key ~= "Shape" then
			(part :: any)[key] = value
		end
	end
	part.Parent = folder
	return part
end

-- A burst of particles at a spot
local function burst(position: Vector3, color: Color3, count: number, speed: number, texture: string, size: number)
	local holder = effectPart({ Transparency = 1, Size = Vector3.new(0.2, 0.2, 0.2), Position = position })
	local emitter = Instance.new("ParticleEmitter")
	emitter.Texture = texture
	emitter.Color = ColorSequence.new(color)
	emitter.LightEmission = 0.3
	emitter.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, size), NumberSequenceKeypoint.new(1, 0) })
	emitter.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 1) })
	emitter.Lifetime = NumberRange.new(0.3, 0.7)
	emitter.Speed = NumberRange.new(speed * 0.5, speed)
	emitter.SpreadAngle = Vector2.new(180, 180)
	emitter.Acceleration = Vector3.new(0, -40, 0)
	emitter.Rate = 0
	emitter.Parent = holder
	emitter:Emit(count)
	Debris:AddItem(holder, 1)
end

-- A flat blob of sauce stuck to a wall or floor, that fades away
function Vfx.splat(position: Vector3, normal: Vector3, color: Color3, size: number)
	local splat = effectPart({
		Name = "Splat",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.05, size * (0.8 + math.random() * 0.4), size * (0.8 + math.random() * 0.4)),
		CFrame = CFrame.lookAt(position, position + normal) * CFrame.Angles(0, math.rad(90), 0) * CFrame.Angles(math.random() * 6.28, 0, 0),
		Color = color,
		Material = Enum.Material.Glass,
		Transparency = 0.1,
	})
	task.delay(5, function()
		if splat.Parent then
			TweenService:Create(splat, TweenInfo.new(1), { Transparency = 1 }):Play()
		end
	end)
	Debris:AddItem(splat, 6.2)
end

-- Sparks where a shot hits
function Vfx.impact(position: Vector3, color: Color3)
	burst(position, color, 6, 18, SPARKLE, 0.5)
end

-- A line from the weapon to where the shot landed
function Vfx.tracer(from: Vector3, to: Vector3, color: Color3, width: number?)
	local length = (to - from).Magnitude
	if length < 0.5 then
		return
	end
	local w = width or 0.15
	local tracer = effectPart({
		Name = "Tracer",
		Size = Vector3.new(w, w, length),
		CFrame = CFrame.lookAt(from, to) * CFrame.new(0, 0, -length / 2),
		Color = color,
		Material = Enum.Material.Neon,
	})
	TweenService:Create(tracer, TweenInfo.new(0.08), { Transparency = 1 }):Play()
	Debris:AddItem(tracer, 0.1)
end

-- A big juicy explosion
function Vfx.explosion(position: Vector3, radius: number, color: Color3, splashColor: Color3?)
	local ball = effectPart({
		Name = "Blast",
		Shape = Enum.PartType.Ball,
		Size = Vector3.new(2, 2, 2),
		Position = position,
		Color = splashColor or color,
		Material = Enum.Material.Neon,
		Transparency = 0.15,
	})
	local light = Instance.new("PointLight")
	light.Color = splashColor or color
	light.Range = radius * 2
	light.Brightness = 4
	light.Parent = ball
	local d = radius * 2
	TweenService:Create(ball, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = Vector3.new(d, d, d),
		Transparency = 1,
	}):Play()
	TweenService:Create(light, TweenInfo.new(0.35), { Brightness = 0 }):Play()
	Debris:AddItem(ball, 0.4)

	burst(position, splashColor or color, 30, 45, SPARKLE, 1.2)
	burst(position, Color3.fromRGB(230, 230, 230), 12, 12, SMOKE, 4)

	-- Food chunks flying out
	for _ = 1, 8 do
		local chunk = Instance.new("Part")
		chunk.Size = Vector3.new(0.7, 0.7, 0.7)
		chunk.Color = if math.random() < 0.5 then color else splashColor or color
		chunk.CanCollide = false
		chunk.CanQuery = false
		chunk.CanTouch = false
		chunk.Position = position
		chunk.AssemblyLinearVelocity = Vector3.new(math.random(-35, 35), math.random(20, 50), math.random(-35, 35))
		chunk.Parent = folder
		Debris:AddItem(chunk, 1.5)
	end
end

-- Little puff when a melee swing connects
function Vfx.bonk(position: Vector3)
	burst(position, Color3.fromRGB(255, 240, 200), 10, 15, SPARKLE, 0.8)
end

return Vfx
