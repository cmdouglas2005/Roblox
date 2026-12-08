-- ClientVfx: draws effects on your own screen: shots of food and sauce,
-- muzzle flashes, food splats, explosions, thrown and flying food and
-- damage numbers.
-- The server tells every computer what to draw (see server/Vfx), and your
-- own shots are drawn the instant you click.

local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local WeaponConfig = require(Shared:WaitForChild("WeaponConfig"))
local WeaponLooks = require(Shared:WaitForChild("WeaponLooks"))
local WeaponUse = require(Shared:WaitForChild("WeaponUse"))
local CameraFx = require(script.Parent:WaitForChild("CameraFx"))
local Prefs = require(script.Parent:WaitForChild("Prefs"))

local ClientVfx = {}

local folder = Instance.new("Folder")
folder.Name = "ClientEffects"
folder.Parent = workspace
ClientVfx.folder = folder

local SPARKLE = "rbxasset://textures/particles/sparkles_main.dds"
local SMOKE = "rbxasset://textures/particles/smoke_main.dds"
local MAX_SPLATS = 80

local function newPart(size: Vector3, cframe: CFrame, color: Color3, material: Enum.Material?): Part
	local part = Instance.new("Part")
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Size = size
	part.CFrame = cframe
	part.Color = color
	part.Material = material or Enum.Material.Neon
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Parent = folder
	return part
end

local function tween(instance: Instance, seconds: number, goal: { [string]: any }, style: Enum.EasingStyle?)
	local info = TweenInfo.new(seconds, style or Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	TweenService:Create(instance, info, goal):Play()
end

-- A point in the world to hang particles and sounds on
local function anchorAt(position: Vector3, lifetime: number): Attachment
	local attachment = Instance.new("Attachment")
	attachment.WorldPosition = position
	attachment.Parent = workspace.Terrain
	Debris:AddItem(attachment, lifetime)
	return attachment
end

local function burst(position: Vector3, color: Color3, count: number, speed: number, size: number, texture: string?)
	local emitter = Instance.new("ParticleEmitter")
	emitter.Texture = texture or SPARKLE
	emitter.Color = ColorSequence.new(color)
	emitter.LightEmission = 0.4
	emitter.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, size), NumberSequenceKeypoint.new(1, 0) })
	emitter.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 1) })
	emitter.Lifetime = NumberRange.new(0.25, 0.5)
	emitter.Speed = NumberRange.new(speed * 0.5, speed)
	emitter.SpreadAngle = Vector2.new(180, 180)
	emitter.Acceleration = Vector3.new(0, -40, 0)
	emitter.Drag = 3
	emitter.Rate = 0
	emitter.Enabled = false
	emitter.Parent = anchorAt(position, 1)
	emitter:Emit(count)
end

-- Play a sound. With a position it comes from that spot; without one it
-- plays straight in your ears.
function ClientVfx.sound(soundId: string?, position: Vector3?, volume: number?, speed: number?)
	if not soundId then
		return
	end
	local sound = Instance.new("Sound")
	sound.SoundId = soundId
	sound.Volume = volume or 0.5
	sound.PlaybackSpeed = speed or 1
	if position then
		sound.RollOffMinDistance = 10
		sound.RollOffMaxDistance = 250
		sound.Parent = anchorAt(position, 4)
	else
		sound.Parent = SoundService
		Debris:AddItem(sound, 4)
	end
	sound:Play()
end

-- A bright streak from the weapon to where the shot landed
function ClientVfx.tracer(from: Vector3, to: Vector3, color: Color3, width: number?)
	local distance = (to - from).Magnitude
	if distance < 0.5 then
		return
	end
	local w = width or 0.12
	local part = newPart(Vector3.new(w, w, distance), CFrame.lookAt(from, to) * CFrame.new(0, 0, -distance / 2), color)
	part.Transparency = 0.15
	tween(part, 0.12, { Transparency = 1, Size = Vector3.new(w * 0.2, w * 0.2, distance) })
	Debris:AddItem(part, 0.15)
end

---------------------------------------------------------------- Food shots

-- Shots you can see fly: squirts of sauce and pieces of food (see
-- shared/WeaponUse). They go from the weapon to where the shot landed (sauce
-- droops a little on the way). One loop moves them all.
type FlyingShot = {
	Parts: { BasePart },
	Offsets: { CFrame },
	From: Vector3,
	To: Vector3,
	Start: number,
	Time: number,
	Droop: number,
	Spin: string,
	SpinSpeed: number,
	Turn: CFrame,
}
local liveShots: { FlyingShot } = {}
local shotParts = 0
local MAX_SHOT_PARTS = 300 -- never more flying pieces than this at once

-- A streak that follows a moving part (it faces the camera)
local function addTrail(part: BasePart, width: number, color: Color3, lifetime: number, transparency: number)
	local a0 = Instance.new("Attachment")
	a0.Position = Vector3.new(0, width / 2, 0)
	a0.Parent = part
	local a1 = Instance.new("Attachment")
	a1.Position = Vector3.new(0, -width / 2, 0)
	a1.Parent = part
	local trail = Instance.new("Trail")
	trail.Attachment0 = a0
	trail.Attachment1 = a1
	trail.FaceCamera = true
	trail.Color = ColorSequence.new(color)
	trail.Lifetime = lifetime
	trail.MinLength = 0
	trail.LightInfluence = 0.6
	trail.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, transparency), NumberSequenceKeypoint.new(1, 1) })
	trail.WidthScale = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 0.35) })
	trail.Parent = part
end

local function randomTurn(): CFrame
	return CFrame.Angles(math.random() * 6.28, math.random() * 6.28, math.random() * 6.28)
end

-- Draw one shot of a weapon, from its tip to where it landed
function ClientVfx.shot(weaponName: string, from: Vector3, to: Vector3)
	local distance = (to - from).Magnitude
	if distance < 0.5 then
		return
	end
	local shot = WeaponUse.get(weaponName).Shot
	if not shot then
		local stats = WeaponConfig.getStats(weaponName, 1)
		ClientVfx.tracer(from, to, (stats and stats.ProjectileColor) or Color3.new(1, 1, 1), if stats and stats.Pellets then 0.06 else 0.1)
		return
	end
	if shotParts > MAX_SHOT_PARTS then
		return
	end
	local now = os.clock()
	if shot.Style == "Stream" then
		-- A blob of sauce with a streak behind it. Fired fast, the streaks
		-- join into one stream.
		local width = shot.Width or 0.2
		local blob = newPart(Vector3.one * width * 1.2, CFrame.new(from), shot.Color, Enum.Material.SmoothPlastic)
		blob.Shape = Enum.PartType.Ball
		addTrail(blob, width, shot.Color, 0.1, 0)
		shotParts += 1
		table.insert(liveShots, {
			Parts = { blob },
			Offsets = { CFrame.identity },
			From = from,
			To = to,
			Start = now,
			Time = math.clamp(distance / 380, 0.03, 0.13),
			Droop = math.min(distance * 0.02, 1.6),
			Spin = "None",
			SpinSpeed = 0,
			Turn = CFrame.identity,
		})
		return
	end
	-- Pieces of food
	local count = shot.Count or 1
	local travel = math.clamp(distance / 450, 0.03, 0.13)
	local direction = (to - from).Unit
	local side = direction:Cross(Vector3.yAxis)
	side = if side.Magnitude > 0.01 then side.Unit else Vector3.xAxis
	local up = side:Cross(direction)
	for i = 1, count do
		local parts, offsets = WeaponUse.buildPiece(shot)
		for _, part in parts do
			part.CFrame = CFrame.new(from)
			part.Parent = folder
		end
		shotParts += #parts
		local first = parts[1]
		addTrail(first, math.max(shot.Size.Y, shot.Size.Z, 0.12) * 0.6, first.Color:Lerp(Color3.new(1, 1, 1), 0.35), 0.06, 0.45)
		-- Several pieces (salt, rice) spread out a little
		local jitter = if count > 1 then (side * (math.random() - 0.5) + up * (math.random() - 0.5)) * 0.6 else Vector3.zero
		local tumbles = shot.Shape == "Ball" or shot.Shape == "Chunk" or shot.Shape == "Grain"
		table.insert(liveShots, {
			Parts = parts,
			Offsets = offsets,
			From = from + jitter * 0.2,
			To = to + jitter,
			Start = now + (i - 1) * 0.008,
			Time = travel,
			Droop = 0,
			Spin = shot.Spin or "None",
			SpinSpeed = 20 + math.random() * 14,
			Turn = if tumbles then randomTurn() else CFrame.identity,
		})
	end
end

---------------------------------------------------------------- Thrown food

-- Fries, nuggets and kebabs thrown by hand (Kind "thrown" in WeaponConfig).
-- Every computer flies its own copy along the same path the server checks.
-- Fries and kebabs stick where they land, even in people. Nuggets bounce.
type Thrown = {
	Parts: { BasePart },
	Offsets: { CFrame },
	Position: Vector3,
	Velocity: Vector3,
	Gravity: Vector3,
	Age: number,
	Lifetime: number,
	Spin: string,
	SpinAngle: number,
	Stick: boolean,
	Bounces: number,
	Thrower: Model?,
	HandOffset: Vector3,
	Turn: CFrame,
	Radius: number,
}
local thrownPieces: { Thrown } = {}
local thrownParams = RaycastParams.new()
thrownParams.FilterType = Enum.RaycastFilterType.Exclude

local function fadeAway(parts: { BasePart }, after: number)
	task.delay(after, function()
		for _, part in parts do
			if part.Parent then
				tween(part, 0.6, { Transparency = 1 })
				Debris:AddItem(part, 0.7)
			end
		end
	end)
end

-- start, velocity: the real path (from the thrower's eyes). handStart: where
-- your own hand is on your screen, so your throw comes out of your hand and
-- then joins the real path.
function ClientVfx.thrown(weaponName: string, start: Vector3, velocity: Vector3, thrower: Model?, handStart: Vector3?)
	local stats = WeaponConfig.getStats(weaponName, 1)
	local use = WeaponUse.get(weaponName)
	local shot = use.Shot
	if not stats or not shot then
		return
	end
	local parts, offsets = WeaponUse.buildPiece(shot)
	for _, part in parts do
		part.CFrame = CFrame.new(start)
		part.Parent = folder
	end
	local first = parts[1]
	addTrail(first, math.max(shot.Size.X, shot.Size.Y) * 0.7, first.Color:Lerp(Color3.new(1, 1, 1), 0.4), 0.08, 0.55)
	table.insert(thrownPieces, {
		Parts = parts,
		Offsets = offsets,
		Position = start,
		Velocity = velocity,
		Gravity = Vector3.new(0, -workspace.Gravity * (stats.GravityScale or 1), 0),
		Age = 0,
		Lifetime = stats.Lifetime or 2,
		Spin = shot.Spin or "None",
		SpinAngle = math.random() * 6.28,
		Stick = use.Stick == true,
		Bounces = use.Bounce or 0,
		Thrower = thrower,
		HandOffset = if handStart then handStart - start else Vector3.zero,
		Turn = if shot.Shape == "Ball" or shot.Shape == "Chunk" then randomTurn() else CFrame.identity,
		Radius = stats.ProjectileRadius or 0.3, -- the same ball the server checks with
	})
end

local function characterOf(part: Instance): Model?
	local model = part:FindFirstAncestorOfClass("Model")
	while model do
		if model:FindFirstChildOfClass("Humanoid") then
			return model
		end
		model = model:FindFirstAncestorOfClass("Model")
	end
	return nil
end

-- A thrown piece landed: stick in (fries, kebabs) or bounce (nuggets)
local function landThrown(piece: Thrown, result: RaycastResult): boolean
	local hitCharacter = characterOf(result.Instance)
	local speed = piece.Velocity.Magnitude
	if piece.Stick then
		-- Point it the way it was flying, sunk in a little
		local direction = if speed > 0.1 then piece.Velocity / speed else Vector3.zAxis
		local length = 0
		for _, part in piece.Parts do
			length = math.max(length, part.Size.Z)
		end
		local position = result.Position + direction * (length * 0.3)
		local cf = CFrame.lookAt(position - direction * (length / 2), position + direction)
		for k, part in piece.Parts do
			part.CFrame = cf * piece.Offsets[k]
		end
		if hitCharacter then
			-- Stuck in someone: it moves with them
			local hitPart = result.Instance :: BasePart
			for _, part in piece.Parts do
				part.Anchored = false
				local weld = Instance.new("WeldConstraint")
				weld.Part0 = hitPart
				weld.Part1 = part
				weld.Parent = part
			end
			fadeAway(piece.Parts, 2)
		else
			fadeAway(piece.Parts, 4)
			burst(result.Position, piece.Parts[1].Color, 4, 8, 0.25)
		end
		ClientVfx.sound("rbxasset://sounds/paintball.wav", result.Position, 0.35, 0.55)
		return true
	end
	-- Bounce off, a bit slower each time
	if piece.Bounces > 0 and speed > 8 then
		piece.Bounces -= 1
		local normal = result.Normal
		piece.Velocity = (piece.Velocity - 2 * piece.Velocity:Dot(normal) * normal) * 0.45
		piece.Position = result.Position + normal * 0.25
		ClientVfx.sound("rbxasset://sounds/paintball.wav", result.Position, 0.3, if hitCharacter then 0.5 else 0.75)
		return false
	end
	-- Done bouncing: it rests where it landed for a moment
	for k, part in piece.Parts do
		part.CFrame = CFrame.new(result.Position + result.Normal * 0.2) * piece.Turn * piece.Offsets[k]
	end
	fadeAway(piece.Parts, 1.2)
	return true
end

RunService.RenderStepped:Connect(function(dt: number)
	local now = os.clock()
	-- Shots
	local moveParts: { BasePart } = {}
	local moveTo: { CFrame } = {}
	for i = #liveShots, 1, -1 do
		local s = liveShots[i]
		local t = (now - s.Start) / s.Time
		if t >= 1 then
			for _, part in s.Parts do
				part:Destroy()
			end
			shotParts -= #s.Parts
			liveShots[i] = liveShots[#liveShots]
			liveShots[#liveShots] = nil
		elseif t >= 0 then
			local position = s.From:Lerp(s.To, t) - Vector3.new(0, s.Droop * 4 * t * (1 - t), 0)
			local look = CFrame.lookAt(position, position + (s.To - s.From))
			local angle = (now - s.Start) * s.SpinSpeed
			local turn = if s.Spin == "Tumble" then CFrame.Angles(angle, 0, 0)
				elseif s.Spin == "Flat" then CFrame.Angles(0, angle, 0)
				else CFrame.identity
			local cf = look * turn * s.Turn
			for k, part in s.Parts do
				table.insert(moveParts, part)
				table.insert(moveTo, cf * s.Offsets[k])
			end
		end
	end

	-- Thrown food
	dt = math.min(dt, 0.1)
	for i = #thrownPieces, 1, -1 do
		local piece = thrownPieces[i]
		local finished = false
		piece.Age += dt
		if piece.Age > piece.Lifetime + 0.5 then
			for _, part in piece.Parts do
				part:Destroy()
			end
			finished = true
		else
			local ignore: { Instance } = { folder }
			local serverEffects = workspace:FindFirstChild("Effects")
			if serverEffects then
				table.insert(ignore, serverEffects)
			end
			if piece.Thrower then
				table.insert(ignore, piece.Thrower)
			end
			thrownParams.FilterDescendantsInstances = ignore
			local step = piece.Velocity * dt
			local result = workspace:Spherecast(piece.Position, piece.Radius, step, thrownParams)
			if result then
				finished = landThrown(piece, result)
			else
				piece.Position += step
				piece.Velocity += piece.Gravity * dt
			end
			if not finished then
				-- Your own throw starts at your hand, then joins the real path
				local blend = math.max(0, 1 - piece.Age / 0.15)
				local position = piece.Position + piece.HandOffset * blend
				local velocity = piece.Velocity
				local look = if velocity.Magnitude > 0.1 then CFrame.lookAt(position, position + velocity) else CFrame.new(position)
				piece.SpinAngle += dt * (if piece.Stick then 24 else 13)
				local turn = if piece.Spin == "Tumble" then CFrame.Angles(-piece.SpinAngle, 0, 0)
					elseif piece.Spin == "Flat" then CFrame.Angles(0, piece.SpinAngle, 0)
					else CFrame.identity
				local cf = look * turn * piece.Turn
				for k, part in piece.Parts do
					table.insert(moveParts, part)
					table.insert(moveTo, cf * piece.Offsets[k])
				end
			end
		end
		if finished then
			thrownPieces[i] = thrownPieces[#thrownPieces]
			thrownPieces[#thrownPieces] = nil
		end
	end
	if #moveParts > 0 then
		workspace:BulkMoveTo(moveParts, moveTo, Enum.BulkMoveMode.FireCFrameChanged)
	end
end)

-- A quick flash at the end of the weapon. scale < 1 for your own
-- (closer to the camera) weapon.
function ClientVfx.muzzleFlash(position: Vector3, color: Color3, scale: number?)
	local s = scale or 1
	local flashes = Prefs.flashScale() -- the Flashes setting dims it
	local bright = color:Lerp(Color3.new(1, 1, 0.85), 0.55)
	local ball = newPart(Vector3.new(0.7, 0.7, 0.7) * s, CFrame.new(position), bright)
	ball.Shape = Enum.PartType.Ball
	ball.Transparency = 1 - 0.9 * flashes
	tween(ball, 0.07, { Size = Vector3.new(1.3, 1.3, 1.3) * s, Transparency = 1 })
	Debris:AddItem(ball, 0.08)
	for i = 1, 2 do
		local spike = newPart(
			Vector3.new(0.12, 0.12, 1.1) * s,
			CFrame.new(position) * CFrame.Angles(math.random() * 6.28, math.random() * 6.28, i),
			bright
		)
		spike.Transparency = 0.2
		tween(spike, 0.06, { Transparency = 1 })
		Debris:AddItem(spike, 0.07)
	end
	local light = Instance.new("PointLight")
	light.Color = bright
	light.Range = 10
	light.Brightness = 3 * flashes
	light.Parent = ball
end

-- A shot hitting someone: a splash of juice
function ClientVfx.impact(position: Vector3, color: Color3)
	burst(position, color, 10, 16, 0.5)
	local flash = newPart(Vector3.new(0.6, 0.6, 0.6), CFrame.new(position), color:Lerp(Color3.new(1, 1, 1), 0.3))
	flash.Shape = Enum.PartType.Ball
	flash.Transparency = 0.2
	tween(flash, 0.12, { Size = Vector3.new(1.6, 1.6, 1.6), Transparency = 1 })
	Debris:AddItem(flash, 0.15)
end

-- Food splats stuck to walls and floors (the oldest disappear first)
local splats: { BasePart } = {}
function ClientVfx.splat(position: Vector3, normal: Vector3, color: Color3, size: number)
	local up = if math.abs(normal.Y) < 0.9 then Vector3.yAxis else Vector3.xAxis
	local side = normal:Cross(up).Unit
	local base = CFrame.fromMatrix(position + normal * 0.03, normal, side) * CFrame.Angles(math.random() * 6.28, 0, 0)
	local blobs = {
		{ Size = size, Offset = Vector3.zero },
		{ Size = size * 0.45, Offset = Vector3.new(0, size * 0.55, size * 0.25) },
		{ Size = size * 0.3, Offset = Vector3.new(0, -size * 0.35, size * 0.6) },
	}
	for i, blob in blobs do
		local part = newPart(
			Vector3.new(0.05, blob.Size, blob.Size),
			base * CFrame.new(blob.Offset + Vector3.new(i * 0.004, 0, 0)),
			color,
			Enum.Material.SmoothPlastic
		)
		part.Shape = Enum.PartType.Cylinder
		table.insert(splats, part)
		task.delay(6, function()
			if part.Parent then
				tween(part, 1.5, { Transparency = 1 })
				Debris:AddItem(part, 1.6)
			end
		end)
	end
	while #splats > MAX_SPLATS do
		local oldest = table.remove(splats, 1)
		if oldest then
			oldest:Destroy()
		end
	end
	burst(position + normal * 0.2, color, 5, 10, 0.35)
end

-- Chunks of food that fly out and bounce. We move them ourselves (instead
-- of real physics) so they can never bump into you.
type Chunk = { Part: BasePart, Velocity: Vector3, Spin: Vector3, Age: number, Size: number }
local liveChunks: { Chunk } = {}
local chunkParams = RaycastParams.new()
chunkParams.FilterType = Enum.RaycastFilterType.Exclude
chunkParams.FilterDescendantsInstances = { folder }

local function chunks(position: Vector3, color: Color3, count: number, speed: number)
	for _ = 1, count do
		local size = 0.3 + math.random() * 0.4
		local chunk = newPart(Vector3.new(size, size, size), CFrame.new(position), color, Enum.Material.SmoothPlastic)
		chunk.Shape = if math.random() < 0.5 then Enum.PartType.Ball else Enum.PartType.Block
		local direction = Vector3.new(math.random() - 0.5, math.random() * 0.8 + 0.3, math.random() - 0.5).Unit
		table.insert(liveChunks, {
			Part = chunk,
			Velocity = direction * speed * (0.6 + math.random() * 0.6),
			Spin = Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 20,
			Age = 0,
			Size = size,
		})
	end
end

RunService.RenderStepped:Connect(function(dt)
	for i = #liveChunks, 1, -1 do
		local chunk = liveChunks[i]
		chunk.Age += dt
		local part = chunk.Part
		if chunk.Age > 1.2 or not part.Parent then
			part:Destroy()
			table.remove(liveChunks, i)
			continue
		end
		local position = part.Position
		local step = chunk.Velocity * dt
		local hit = workspace:Raycast(position, step, chunkParams)
		if hit then
			-- Bounce (and lose most of the speed)
			local v = chunk.Velocity
			chunk.Velocity = (v - 2 * v:Dot(hit.Normal) * hit.Normal) * 0.35
			position = hit.Position + hit.Normal * 0.15
		else
			position += step
		end
		chunk.Velocity += Vector3.new(0, -workspace.Gravity * dt, 0)
		local spin = chunk.Spin * dt
		if chunk.Age > 0.9 then
			part.Size = Vector3.one * chunk.Size * math.max(0.05, 1 - (chunk.Age - 0.9) / 0.3)
		end
		part.CFrame = CFrame.new(position) * part.CFrame.Rotation * CFrame.Angles(spin.X, spin.Y, spin.Z)
	end
end)

function ClientVfx.explosion(position: Vector3, radius: number, color: Color3, splashColor: Color3?)
	local splash = splashColor or color
	local flashes = Prefs.flashScale() -- the Flashes setting dims the bright core
	local core = newPart(Vector3.one * 2, CFrame.new(position), Color3.fromRGB(255, 250, 220))
	core.Shape = Enum.PartType.Ball
	core.Transparency = 1 - 0.95 * flashes
	tween(core, 0.14, { Size = Vector3.one * radius * 0.9, Transparency = 1 })
	Debris:AddItem(core, 0.16)

	local ball = newPart(Vector3.one * 2, CFrame.new(position), splash)
	ball.Shape = Enum.PartType.Ball
	ball.Transparency = 0.2
	tween(ball, 0.3, { Size = Vector3.one * radius * 2.1, Transparency = 1 }, Enum.EasingStyle.Quart)
	Debris:AddItem(ball, 0.32)

	local ring = newPart(Vector3.new(0.3, 2, 2), CFrame.new(position) * CFrame.Angles(0, 0, math.rad(90)), splash:Lerp(Color3.new(1, 1, 1), 0.4))
	ring.Shape = Enum.PartType.Cylinder
	ring.Transparency = 0.3
	tween(ring, 0.4, { Size = Vector3.new(0.1, radius * 3.2, radius * 3.2), Transparency = 1 }, Enum.EasingStyle.Quart)
	Debris:AddItem(ring, 0.42)

	local light = Instance.new("PointLight")
	light.Color = splash
	light.Range = math.min(radius * 2.5, 60)
	light.Brightness = 5 * flashes
	light.Parent = ball
	tween(light, 0.3, { Brightness = 0 })

	burst(position, splash, 30, 45, 1.4)
	burst(position, Color3.fromRGB(230, 230, 230), 8, 12, 3, SMOKE)
	chunks(position, color, 8, 45)

	-- A big splat on the floor under it
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { folder }
	local floor = workspace:Raycast(position + Vector3.new(0, 1, 0), Vector3.new(0, -8, 0), params)
	if floor then
		ClientVfx.splat(floor.Position, floor.Normal, splash, radius * 0.55)
	end

	ClientVfx.sound("rbxasset://sounds/Rocket shot.wav", position, 1, 0.55)
	local camera = workspace.CurrentCamera
	if camera then
		local distance = (camera.CFrame.Position - position).Magnitude
		local closeness = math.clamp(1 - distance / (radius * 5), 0, 1)
		if closeness > 0 then
			CameraFx.shake(0.06 * closeness)
		end
	end
end

-- A melee hit or a trap going off
function ClientVfx.bonk(position: Vector3)
	local ring = newPart(Vector3.new(0.2, 1, 1), CFrame.new(position) * CFrame.Angles(0, 0, math.rad(90)), Color3.new(1, 1, 1))
	ring.Shape = Enum.PartType.Cylinder
	ring.Transparency = 0.2
	tween(ring, 0.25, { Size = Vector3.new(0.05, 7, 7), Transparency = 1 })
	Debris:AddItem(ring, 0.27)
	burst(position, Color3.fromRGB(255, 240, 150), 14, 20, 0.7)
	ClientVfx.sound("rbxasset://sounds/swordslash.wav", position, 0.6, 1.4)
end

-- Flying food (rockets and grenades). Your computer moves its own copy along
-- the same path the server uses.
local flying: { [number]: { Model: Model, Parts: { [BasePart]: CFrame } } } = {}

local function buildProjectile(weaponName: string): (Model?, { [BasePart]: CFrame })
	local stats = WeaponConfig.getStats(weaponName, 1)
	if not stats then
		return nil, {}
	end
	if stats.Slot == "Throwable" then
		return WeaponLooks.build(weaponName, true, stats.Look)
	end
	-- Rockets with their own flying food (a soda blast, a whole sub...)
	local shot = WeaponUse.get(weaponName).Shot
	if shot and shot.Style == "Bits" then
		local pieceModel = Instance.new("Model")
		local pieceOffsets: { [BasePart]: CFrame } = {}
		local parts, offsets = WeaponUse.buildPiece(shot)
		for k, part in parts do
			part.Parent = pieceModel
			pieceOffsets[part] = offsets[k]
		end
		pieceModel.PrimaryPart = parts[1]
		return pieceModel, pieceOffsets
	end
	-- Rockets: a little flying version of the food (like a burrito)
	local size = stats.ProjectileSize or 1.4
	local color = stats.ProjectileColor or Color3.new(1, 1, 1)
	local model = Instance.new("Model")
	local offsets: { [BasePart]: CFrame } = {}
	local body = newPart(Vector3.new(size * 1.6, size * 0.8, size * 0.8), CFrame.new(), color, Enum.Material.SmoothPlastic)
	body.Shape = Enum.PartType.Cylinder
	body.Parent = model
	offsets[body] = CFrame.Angles(0, math.rad(90), 0)
	for _, x in { -0.5, 0.5 } do
		local cap = newPart(Vector3.one * size * 0.8, CFrame.new(), color:Lerp(Color3.new(0.6, 0.4, 0.2), 0.3), Enum.Material.SmoothPlastic)
		cap.Shape = Enum.PartType.Ball
		cap.Parent = model
		offsets[cap] = CFrame.new(0, 0, x * size * 1.6)
	end
	local band = newPart(Vector3.new(size * 0.4, size * 0.84, size * 0.84), CFrame.new(), Color3.fromRGB(150, 90, 50), Enum.Material.SmoothPlastic)
	band.Shape = Enum.PartType.Cylinder
	band.Parent = model
	offsets[band] = CFrame.Angles(0, math.rad(90), 0)
	model.PrimaryPart = body
	return model, offsets
end

function ClientVfx.projectileStart(id: number, position: Vector3, velocity: Vector3, gravityScale: number, weaponName: string, lifetime: number)
	local model, offsets = buildProjectile(weaponName)
	if not model or not model.PrimaryPart then
		return
	end
	local stats = WeaponConfig.getStats(weaponName, 1)
	local color = (stats and stats.ProjectileColor) or Color3.new(1, 1, 1)
	local isThrown = stats ~= nil and stats.Slot == "Throwable"
	for part in offsets do
		part.CanCollide = false
		part.CanQuery = false
		part.CastShadow = false
	end
	model.Parent = folder

	-- A trail behind it
	local root = model.PrimaryPart :: BasePart
	local a0 = Instance.new("Attachment")
	a0.Position = Vector3.new(0, 0.3, 0)
	a0.Parent = root
	local a1 = Instance.new("Attachment")
	a1.Position = Vector3.new(0, -0.3, 0)
	a1.Parent = root
	local trail = Instance.new("Trail")
	trail.Attachment0 = a0
	trail.Attachment1 = a1
	trail.Color = ColorSequence.new(color:Lerp(Color3.new(1, 1, 1), 0.3))
	trail.LightEmission = 0.5
	trail.Lifetime = 0.25
	trail.Transparency = NumberSequence.new(0.2, 1)
	trail.FaceCamera = true
	trail.Parent = root
	if not isThrown then
		local smoke = Instance.new("ParticleEmitter")
		smoke.Texture = SMOKE
		smoke.Color = ColorSequence.new(Color3.fromRGB(240, 220, 200))
		smoke.Size = NumberSequence.new(0.6, 1.6)
		smoke.Transparency = NumberSequence.new(0.4, 1)
		smoke.Lifetime = NumberRange.new(0.3, 0.5)
		smoke.Rate = 40
		smoke.Speed = NumberRange.new(0, 1)
		smoke.Parent = a0
	end

	local gravity = Vector3.new(0, -workspace.Gravity * gravityScale, 0)
	local entry = { Model = model, Parts = offsets }
	flying[id] = entry
	local age = 0
	local spin = 0
	local connection
	connection = RunService.RenderStepped:Connect(function(dt)
		age += dt
		if flying[id] ~= entry or age > lifetime + 0.5 then
			connection:Disconnect()
			model:Destroy()
			if flying[id] == entry then
				flying[id] = nil
			end
			return
		end
		position += velocity * dt
		velocity += gravity * dt
		spin += dt * 12
		local cf
		if isThrown then
			cf = CFrame.new(position) * CFrame.Angles(spin, spin * 0.6, 0)
		else
			cf = CFrame.lookAt(position, position + velocity) * CFrame.Angles(0, 0, spin)
		end
		for part, offset in offsets do
			part.CFrame = cf * offset
		end
	end)
end

function ClientVfx.projectileEnd(id: number, _position: Vector3)
	local entry = flying[id]
	if entry then
		flying[id] = nil
		entry.Model:Destroy()
	end
end

-- A number that pops out of whoever you hit
function ClientVfx.damageNumber(position: Vector3, amount: number, headshot: boolean, killed: boolean)
	local holder = newPart(Vector3.new(0.1, 0.1, 0.1), CFrame.new(position), Color3.new(1, 1, 1))
	holder.Transparency = 1
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(140, 50)
	gui.AlwaysOnTop = true
	gui.LightInfluence = 0
	gui.StudsOffsetWorldSpace = Vector3.new((math.random() - 0.5) * 1.5, 1.2, 0)
	gui.Parent = holder
	local text = Instance.new("TextLabel")
	text.Size = UDim2.fromScale(1, 1)
	text.BackgroundTransparency = 1
	text.Font = Enum.Font.FredokaOne
	text.Text = tostring(math.floor(amount + 0.5))
	text.TextScaled = true
	text.TextColor3 = if killed then Color3.fromRGB(255, 70, 70)
		elseif headshot then Color3.fromRGB(255, 215, 60)
		else Color3.new(1, 1, 1)
	text.TextStrokeTransparency = 0
	text.TextStrokeColor3 = Color3.fromRGB(30, 20, 20)
	text.Parent = gui
	local pop = Instance.new("UIScale")
	pop.Scale = if headshot or killed then 1.6 else 1.25
	pop.Parent = text
	tween(pop, 0.15, { Scale = if headshot or killed then 1.15 else 0.85 }, Enum.EasingStyle.Back)
	tween(gui, 0.8, { StudsOffsetWorldSpace = gui.StudsOffsetWorldSpace + Vector3.new(0, 2.5, 0) })
	task.delay(0.45, function()
		tween(text, 0.35, { TextTransparency = 1, TextStrokeTransparency = 1 })
	end)
	Debris:AddItem(holder, 0.85)
end

return ClientVfx
