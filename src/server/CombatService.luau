-- CombatService: handles shooting, throwing and swinging on the server.
-- The player's computer says "I fired this weapon at this spot", and the
-- server checks it is allowed, works out who got hit, and deals damage.

local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local WeaponConfig = require(game:GetService("ReplicatedStorage").Shared.WeaponConfig)

local CombatService = {}

local remotes: any -- the RemoteEvents folder made in Main
local effectsFolder: Folder
local lastFired: { [Player]: { [string]: number } } = {}

-- Find the Humanoid that owns a part (if the part belongs to a character)
local function getHumanoid(part: Instance): Humanoid?
	local model = part:FindFirstAncestorOfClass("Model")
	while model do
		local humanoid = model:FindFirstChildOfClass("Humanoid")
		if humanoid then
			return humanoid
		end
		model = model:FindFirstAncestorOfClass("Model")
	end
	return nil
end

local function playSound(parent: Instance, soundId: string?, volume: number?)
	if not soundId then
		return
	end
	local sound = Instance.new("Sound")
	sound.SoundId = soundId
	sound.Volume = volume or 0.6
	sound.Parent = parent
	sound:Play()
	Debris:AddItem(sound, 3)
end

local function dealDamage(attacker: Player, humanoid: Humanoid, amount: number, weaponName: string, headshot: boolean?)
	if humanoid.Health <= 0 then
		return
	end
	local victim = Players:GetPlayerFromCharacter(humanoid.Parent)
	if victim ~= attacker then
		-- Remember who hit them so the right person gets the kill
		humanoid:SetAttribute("LastAttackerId", attacker.UserId)
		humanoid:SetAttribute("LastWeapon", weaponName)
		humanoid:SetAttribute("LastHitTime", os.clock())
	end
	humanoid:TakeDamage(amount)
	if victim ~= attacker then
		remotes.HitConfirm:FireClient(attacker, humanoid.Health <= 0, headshot == true)
	end
end

local function makeEffectPart(props: { [string]: any }): Part
	local part = Instance.new("Part")
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Material = Enum.Material.SmoothPlastic
	for key, value in props do
		(part :: any)[key] = value
	end
	part.Parent = effectsFolder
	return part
end

-- A flat blob of sauce stuck to a wall or floor
local function makeSplat(position: Vector3, normal: Vector3, color: Color3, size: number)
	local splat = makeEffectPart({
		Name = "Splat",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.05, size, size),
		CFrame = CFrame.lookAt(position, position + normal) * CFrame.Angles(0, math.rad(90), 0),
		Color = color,
	})
	Debris:AddItem(splat, 6)
end

local function rayParamsFor(character: Model): RaycastParams
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { character, effectsFolder }
	return params
end

local function fireHitscan(player: Player, character: Model, tool: Tool, config, origin: Vector3, direction: Vector3)
	-- Add a little random wobble
	local spread = config.Spread or 0
	if spread > 0 then
		local aim = CFrame.lookAt(origin, origin + direction)
			* CFrame.Angles((math.random() - 0.5) * 2 * spread, (math.random() - 0.5) * 2 * spread, 0)
		direction = aim.LookVector
	end

	local result = workspace:Raycast(origin, direction * config.Range, rayParamsFor(character))
	local hitPosition = if result then result.Position else origin + direction * config.Range

	-- Tracer line from the weapon to where it hit
	local handle = tool:FindFirstChild("Handle") :: BasePart?
	local start = if handle then handle.Position else origin
	local length = (hitPosition - start).Magnitude
	local tracer = makeEffectPart({
		Name = "Tracer",
		Size = Vector3.new(0.15, 0.15, length),
		CFrame = CFrame.lookAt(start, hitPosition) * CFrame.new(0, 0, -length / 2),
		Color = config.Color,
		Material = Enum.Material.Neon,
	})
	Debris:AddItem(tracer, 0.06)

	if result then
		local humanoid = getHumanoid(result.Instance)
		if humanoid then
			local headshot = result.Instance.Name == "Head"
			local damage = config.Damage * (if headshot then (config.HeadshotMultiplier or 1) else 1)
			dealDamage(player, humanoid, damage, tool.Name, headshot)
		else
			makeSplat(result.Position, result.Normal, config.Color, 1.2)
		end
	end
end

local function splash(player: Player, position: Vector3, config, weaponName: string)
	-- Expanding juice ball
	local burst = makeEffectPart({
		Name = "Splash",
		Shape = Enum.PartType.Ball,
		Size = Vector3.new(2, 2, 2),
		Position = position,
		Color = config.SplashColor or config.Color,
		Material = Enum.Material.Neon,
		Transparency = 0.2,
	})
	local diameter = config.Radius * 2
	TweenService:Create(burst, TweenInfo.new(0.3), {
		Size = Vector3.new(diameter, diameter, diameter),
		Transparency = 1,
	}):Play()
	Debris:AddItem(burst, 0.35)
	playSound(burst, config.SplashSound, 1)

	-- Melon chunks flying out
	for _ = 1, 6 do
		local chunk = Instance.new("Part")
		chunk.Size = Vector3.new(0.8, 0.8, 0.8)
		chunk.Color = if math.random() < 0.5 then config.Color else config.SplashColor or config.Color
		chunk.CanCollide = false
		chunk.CanQuery = false
		chunk.CanTouch = false
		chunk.Position = position
		chunk.AssemblyLinearVelocity = Vector3.new(math.random(-30, 30), math.random(20, 45), math.random(-30, 30))
		chunk.Parent = effectsFolder
		Debris:AddItem(chunk, 1.5)
	end

	-- Hurt everyone inside the splash (more damage closer to the middle)
	for _, other in Players:GetPlayers() do
		local character = other.Character
		local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if root and humanoid then
			local distance = (root.Position - position).Magnitude
			if distance <= config.Radius then
				local damage = config.Damage * (1 - 0.6 * (distance / config.Radius))
				if other == player then
					damage *= config.SelfDamageMultiplier or 1
				end
				dealDamage(player, humanoid, damage, weaponName)
				local push = (root.Position - position)
				if push.Magnitude < 0.1 then
					push = Vector3.new(0, 1, 0)
				end
				remotes.Knockback:FireClient(other, (push.Unit + Vector3.new(0, 0.6, 0)) * 45)
			end
		end
	end
end

local function fireProjectile(player: Player, character: Model, tool: Tool, config, origin: Vector3, direction: Vector3)
	local position = origin + direction * 2.5
	local velocity = direction * config.Speed
	local gravity = Vector3.new(0, -workspace.Gravity * (config.GravityScale or 1), 0)
	local params = rayParamsFor(character)

	local ball = makeEffectPart({
		Name = "Projectile",
		Shape = Enum.PartType.Ball,
		Size = Vector3.new(2, 2, 2),
		Position = position,
		Color = config.Color,
	})

	-- Move the projectile ourselves each frame and check if it hit anything
	local age = 0
	local connection
	connection = RunService.Heartbeat:Connect(function(dt)
		age += dt
		local step = velocity * dt
		local result = workspace:Raycast(position, step, params)
		if result or age > config.Lifetime then
			connection:Disconnect()
			local hitAt = if result then result.Position else position
			ball:Destroy()
			if result and not getHumanoid(result.Instance) then
				makeSplat(result.Position, result.Normal, config.SplashColor or config.Color, 5)
			end
			splash(player, hitAt, config, tool.Name)
			return
		end
		position += step
		velocity += gravity * dt
		ball.CFrame = CFrame.new(position)
	end)
end

local function swingMelee(player: Player, character: Model, tool: Tool, config, origin: Vector3, direction: Vector3)
	-- Quick swing animation by tilting the grip
	local originalGrip = tool.Grip
	tool.Grip = originalGrip * CFrame.Angles(math.rad(-70), 0, 0)
	task.delay(0.15, function()
		if tool.Parent then
			tool.Grip = originalGrip
		end
	end)

	-- Find the closest player in front of us
	local bestHumanoid, bestRoot, bestDistance = nil, nil, math.huge
	for _, other in Players:GetPlayers() do
		local otherCharacter = other.Character
		if other ~= player and otherCharacter then
			local root = otherCharacter:FindFirstChild("HumanoidRootPart") :: BasePart?
			local humanoid = otherCharacter:FindFirstChildOfClass("Humanoid")
			if root and humanoid and humanoid.Health > 0 then
				local offset = root.Position - origin
				local distance = offset.Magnitude
				if distance <= config.Range and distance < bestDistance and offset.Unit:Dot(direction) > 0.4 then
					bestHumanoid, bestRoot, bestDistance = humanoid, root, distance
				end
			end
		end
	end

	if bestHumanoid and bestRoot then
		dealDamage(player, bestHumanoid, config.Damage, tool.Name)
		local victim = Players:GetPlayerFromCharacter(bestHumanoid.Parent)
		if victim then
			local flat = Vector3.new(direction.X, 0, direction.Z)
			if flat.Magnitude < 0.1 then
				flat = Vector3.new(0, 0, -1)
			end
			remotes.Knockback:FireClient(victim, flat.Unit * config.Knockback + Vector3.new(0, 30, 0))
		end
	end
end

local fireByKind = {
	hitscan = fireHitscan,
	projectile = fireProjectile,
	melee = swingMelee,
}

local function onFire(player: Player, weaponName: any, aimPoint: any)
	-- Never trust what the client sends: check everything
	if typeof(weaponName) ~= "string" or typeof(aimPoint) ~= "Vector3" then
		return
	end
	local config = WeaponConfig.Weapons[weaponName]
	if not config then
		return
	end
	local character = player.Character
	if not character then
		return
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local head = character:FindFirstChild("Head") :: BasePart?
	local tool = character:FindFirstChild(weaponName)
	if not humanoid or humanoid.Health <= 0 or not head or not tool or not tool:IsA("Tool") then
		return
	end

	-- Fire rate check
	local now = os.clock()
	lastFired[player] = lastFired[player] or {}
	local last = lastFired[player][weaponName] or 0
	if now - last < config.Cooldown * 0.8 then
		return
	end
	lastFired[player][weaponName] = now

	local origin = head.Position
	local offset = aimPoint - origin
	if offset.Magnitude < 0.1 then
		return
	end

	local handle = tool:FindFirstChild("Handle")
	local fireSound = handle and handle:FindFirstChild("FireSound")
	if fireSound and fireSound:IsA("Sound") then
		fireSound:Play()
	end

	local fire = fireByKind[config.Kind]
	if fire then
		fire(player, character, tool, config, origin, offset.Unit)
	end
end

function CombatService.init(remoteFolder: Folder)
	remotes = remoteFolder

	effectsFolder = Instance.new("Folder")
	effectsFolder.Name = "Effects"
	effectsFolder.Parent = workspace

	remotes.FireWeapon.OnServerEvent:Connect(onFire)
	Players.PlayerRemoving:Connect(function(player)
		lastFired[player] = nil
	end)
end

return CombatService
