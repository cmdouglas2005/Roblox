-- CombatService: shooting, throwing, swinging and traps, for players and bots.
--
-- A player's computer says "I fired this weapon at this spot". The server
-- checks it's allowed (right weapon, fire rate, ammo), works out who got
-- hit, and deals damage. Bots call CombatService.fire directly.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local WeaponConfig = require(game:GetService("ReplicatedStorage").Shared.WeaponConfig)
local StatusEffects = require(script.Parent.StatusEffects)
local Vfx = require(script.Parent.Vfx)

local CombatService = {}

-- Who is attacking: a real player or a bot
export type Attacker = {
	Player: Player?,
	Character: Model,
	Name: string,
}

local remotes: any -- the RemoteEvents folder made in Main
local effectsFolder: Folder
local lastFired: { [Tool]: number } = setmetatable({}, { __mode = "k" }) :: any
local traps: { { Part: BasePart, Owner: Attacker, Stats: any } } = {}

local statsCache: { [string]: any } = {}
local function statsFor(tool: Tool)
	local rarity = tool:GetAttribute("Rarity") or 1
	local key = tool.Name .. "#" .. tostring(rarity)
	if statsCache[key] == nil then
		statsCache[key] = WeaponConfig.getStats(tool.Name, rarity) or false
	end
	return statsCache[key] or nil
end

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

-- Everyone who can be hit: player characters and bots
local function allTargets(): { Model }
	local list = {}
	for _, player in Players:GetPlayers() do
		if player.Character then
			table.insert(list, player.Character)
		end
	end
	local bots = workspace:FindFirstChild("Bots")
	if bots then
		for _, bot in bots:GetChildren() do
			if bot:IsA("Model") then
				table.insert(list, bot)
			end
		end
	end
	return list
end
CombatService.allTargets = allTargets

local function dealDamage(attacker: Attacker, humanoid: Humanoid, amount: number, weaponName: string, headshot: boolean?)
	if humanoid.Health <= 0 then
		return
	end
	local victimModel = humanoid.Parent
	local isSelf = victimModel == attacker.Character
	if not isSelf then
		-- Remember who hit them so the right person gets the kill
		humanoid:SetAttribute("LastAttacker", attacker.Name)
		humanoid:SetAttribute("LastWeapon", weaponName)
		humanoid:SetAttribute("LastHitTime", os.clock())
	end
	humanoid:TakeDamage(amount)
	if not isSelf and attacker.Player then
		remotes.HitConfirm:FireClient(attacker.Player, humanoid.Health <= 0, headshot == true)
	end
end

local function applyEffect(attacker: Attacker, humanoid: Humanoid, stats)
	if stats.Effect and humanoid.Parent ~= attacker.Character then
		StatusEffects.apply(humanoid, stats.Effect, function(h, amount)
			dealDamage(attacker, h, amount, stats.Name)
		end)
	end
end

local function push(target: Model, velocity: Vector3)
	local player = Players:GetPlayerFromCharacter(target)
	if player then
		-- Players move their own characters, so ask their computer to push
		remotes.Knockback:FireClient(player, velocity)
	else
		local root = target:FindFirstChild("HumanoidRootPart") :: BasePart?
		if root then
			root.AssemblyLinearVelocity += velocity
		end
	end
end

local function rayParamsFor(character: Model): RaycastParams
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { character, effectsFolder }
	return params
end

local function aimWithSpread(origin: Vector3, direction: Vector3, spread: number): Vector3
	if spread <= 0 then
		return direction
	end
	local aim = CFrame.lookAt(origin, origin + direction)
		* CFrame.Angles((math.random() - 0.5) * 2 * spread, (math.random() - 0.5) * 2 * spread, 0)
	return aim.LookVector
end

local function muzzleOf(tool: Tool, fallback: Vector3): Vector3
	local handle = tool:FindFirstChild("Handle") :: BasePart?
	return if handle then handle.Position else fallback
end

local function fireHitscanOnce(attacker: Attacker, tool: Tool, stats, origin: Vector3, direction: Vector3)
	local params = rayParamsFor(attacker.Character)
	local hits: { [Humanoid]: { Damage: number, Headshot: boolean } } = {}
	local color = stats.ProjectileColor or Color3.new(1, 1, 1)
	local start = muzzleOf(tool, origin)

	for _ = 1, stats.Pellets or 1 do
		local dir = aimWithSpread(origin, direction, stats.Spread or 0)
		local result = workspace:Raycast(origin, dir * stats.Range, params)
		local hitPosition = if result then result.Position else origin + dir * stats.Range
		Vfx.tracer(start, hitPosition, color, if stats.Pellets then 0.08 else 0.15)
		if result then
			local humanoid = getHumanoid(result.Instance)
			if humanoid then
				local headshot = result.Instance.Name == "Head"
				local damage = stats.Damage * (if headshot then (stats.HeadshotMultiplier or 1) else 1)
				local entry = hits[humanoid] or { Damage = 0, Headshot = false }
				entry.Damage += damage
				entry.Headshot = entry.Headshot or headshot
				hits[humanoid] = entry
				Vfx.impact(result.Position, color)
			else
				Vfx.splat(result.Position, result.Normal, color, if stats.Pellets then 0.6 else 1.2)
			end
		end
	end

	for humanoid, entry in hits do
		dealDamage(attacker, humanoid, entry.Damage, tool.Name, entry.Headshot)
		applyEffect(attacker, humanoid, stats)
	end
end

local function fireHitscan(attacker: Attacker, tool: Tool, stats, origin: Vector3, direction: Vector3)
	local burst = stats.Burst or 1
	fireHitscanOnce(attacker, tool, stats, origin, direction)
	for _ = 2, burst do
		task.wait(stats.BurstDelay or 0.06)
		local head = attacker.Character:FindFirstChild("Head") :: BasePart?
		if not head or tool.Parent ~= attacker.Character then
			return
		end
		fireHitscanOnce(attacker, tool, stats, head.Position, direction)
	end
end

local function explode(attacker: Attacker, position: Vector3, stats)
	Vfx.explosion(position, stats.Radius, stats.ProjectileColor or stats.Look.Color, stats.SplashColor or (stats.Effect and WeaponConfig.EffectColors[stats.Effect.Type]))

	for _, target in allTargets() do
		local root = target:FindFirstChild("HumanoidRootPart") :: BasePart?
		local humanoid = target:FindFirstChildOfClass("Humanoid")
		if root and humanoid and humanoid.Health > 0 then
			local offset = root.Position - position
			local distance = offset.Magnitude
			if distance <= stats.Radius then
				local damage = stats.Damage * (1 - 0.6 * (distance / stats.Radius))
				if target == attacker.Character then
					damage *= stats.SelfDamageMultiplier or 1
				end
				if damage > 0 then
					dealDamage(attacker, humanoid, damage, stats.Name)
				end
				applyEffect(attacker, humanoid, stats)
				local away = if distance < 0.1 then Vector3.new(0, 1, 0) else offset.Unit
				push(target, (away + Vector3.new(0, 0.6, 0)) * 45)
			end
		end
	end
end

local function fireProjectile(attacker: Attacker, tool: Tool, stats, origin: Vector3, direction: Vector3)
	local position = origin + direction * 2.5
	local velocity = direction * stats.Speed + Vector3.new(0, if stats.Slot == "Throwable" then 12 else 0, 0)
	local gravity = Vector3.new(0, -workspace.Gravity * (stats.GravityScale or 1), 0)
	local params = rayParamsFor(attacker.Character)
	local size = stats.ProjectileSize or 1.5

	local ball = Instance.new("Part")
	ball.Name = "Projectile"
	ball.Shape = Enum.PartType.Ball
	ball.Size = Vector3.new(size, size, size)
	ball.Color = stats.ProjectileColor or stats.Look.Color
	ball.Anchored = true
	ball.CanCollide = false
	ball.CanQuery = false
	ball.CanTouch = false
	ball.Position = position
	ball.Parent = effectsFolder
	local trailA = Instance.new("Attachment")
	trailA.Position = Vector3.new(0, size * 0.3, 0)
	trailA.Parent = ball
	local trailB = Instance.new("Attachment")
	trailB.Position = Vector3.new(0, -size * 0.3, 0)
	trailB.Parent = ball
	local trail = Instance.new("Trail")
	trail.Attachment0 = trailA
	trail.Attachment1 = trailB
	trail.Color = ColorSequence.new(ball.Color)
	trail.Lifetime = 0.25
	trail.Transparency = NumberSequence.new(0.3, 1)
	trail.Parent = ball

	-- Move the projectile ourselves each frame and check if it hit anything
	local age = 0
	local spin = 0
	local connection
	connection = RunService.Heartbeat:Connect(function(dt)
		age += dt
		local step = velocity * dt
		local result = workspace:Raycast(position, step, params)
		if result or age > stats.Lifetime then
			connection:Disconnect()
			ball:Destroy()
			local hitAt = if result then result.Position else position
			if result and not getHumanoid(result.Instance) then
				Vfx.splat(result.Position, result.Normal, stats.SplashColor or ball.Color, 5)
			end
			explode(attacker, hitAt, stats)
			return
		end
		position += step
		velocity += gravity * dt
		spin += dt * 10
		ball.CFrame = CFrame.new(position) * CFrame.Angles(spin, spin * 0.7, 0)
	end)
end

local function swingMelee(attacker: Attacker, tool: Tool, stats, origin: Vector3, direction: Vector3)
	-- Quick swing animation by tilting the grip
	local originalGrip = tool.Grip
	tool.Grip = originalGrip * CFrame.Angles(math.rad(-70), 0, 0)
	task.delay(0.15, function()
		if tool.Parent then
			tool.Grip = originalGrip
		end
	end)

	-- Find the closest target in front of us
	local bestHumanoid, bestRoot, bestDistance = nil, nil, math.huge
	for _, target in allTargets() do
		if target ~= attacker.Character then
			local root = target:FindFirstChild("HumanoidRootPart") :: BasePart?
			local humanoid = target:FindFirstChildOfClass("Humanoid")
			if root and humanoid and humanoid.Health > 0 then
				local offset = root.Position - origin
				local distance = offset.Magnitude
				if distance <= stats.Range and distance < bestDistance and offset.Unit:Dot(direction) > 0.4 then
					bestHumanoid, bestRoot, bestDistance = humanoid, root, distance
				end
			end
		end
	end

	if bestHumanoid and bestRoot then
		dealDamage(attacker, bestHumanoid, stats.Damage, tool.Name)
		applyEffect(attacker, bestHumanoid, stats)
		Vfx.bonk(bestRoot.Position)
		local flat = Vector3.new(direction.X, 0, direction.Z)
		if flat.Magnitude < 0.1 then
			flat = Vector3.new(0, 0, -1)
		end
		push(bestHumanoid.Parent :: Model, flat.Unit * (stats.Knockback or 0) + Vector3.new(0, 25, 0))
	end
end

local function placeTrap(attacker: Attacker, tool: Tool, stats, origin: Vector3, direction: Vector3)
	-- Drop it on the floor a few steps in front of us
	local flat = Vector3.new(direction.X, 0, direction.Z)
	flat = if flat.Magnitude > 0.1 then flat.Unit else Vector3.new(0, 0, -1)
	local params = rayParamsFor(attacker.Character)
	local result = workspace:Raycast(origin + flat * 5, Vector3.new(0, -20, 0), params)
	if not result then
		return
	end

	local look = stats.Look
	local trap = Instance.new("Part")
	trap.Name = "Trap"
	trap.Shape = if look.Shape == "Cylinder" then Enum.PartType.Cylinder else Enum.PartType.Block
	trap.Size = look.Size
	trap.Color = look.Color
	trap.Material = Enum.Material.SmoothPlastic
	trap.Anchored = true
	trap.CanCollide = false
	trap.CanQuery = false
	local rotation = if look.Shape == "Cylinder" then CFrame.Angles(0, 0, math.rad(90)) else CFrame.Angles(0, math.random() * 6.28, 0)
	local height = if look.Shape == "Cylinder" then look.Size.X else look.Size.Y
	trap.CFrame = CFrame.new(result.Position + Vector3.new(0, height / 2, 0)) * rotation
	trap.Parent = workspace:FindFirstChild("Arena") or effectsFolder

	local entry = { Part = trap, Owner = attacker, Stats = stats }
	table.insert(traps, entry)
	task.delay(stats.TrapLifetime or 60, function()
		trap:Destroy()
	end)
end

-- Check every few frames whether anyone walked onto a trap
local function updateTraps()
	for i = #traps, 1, -1 do
		local entry = traps[i]
		if entry.Part.Parent == nil then
			table.remove(traps, i)
			continue
		end
		for _, target in allTargets() do
			if target ~= entry.Owner.Character then
				local root = target:FindFirstChild("HumanoidRootPart") :: BasePart?
				local humanoid = target:FindFirstChildOfClass("Humanoid")
				if root and humanoid and humanoid.Health > 0 and (root.Position - entry.Part.Position).Magnitude <= entry.Stats.TriggerRadius + 2.5 then
					dealDamage(entry.Owner, humanoid, entry.Stats.Damage or 0, entry.Stats.Name)
					applyEffect(entry.Owner, humanoid, entry.Stats)
					if entry.Stats.Effect and entry.Stats.Effect.Type == "Slip" then
						local slide = root.AssemblyLinearVelocity * Vector3.new(1, 0, 1)
						if slide.Magnitude < 1 then
							slide = Vector3.new(math.random() - 0.5, 0, math.random() - 0.5)
						end
						push(target, slide.Unit * 30 + Vector3.new(0, 15, 0))
					end
					Vfx.bonk(entry.Part.Position)
					entry.Part:Destroy()
					table.remove(traps, i)
					break
				end
			end
		end
	end
end

local fireByKind = {
	hitscan = fireHitscan,
	projectile = fireProjectile,
	melee = swingMelee,
	trap = placeTrap,
}

-- Fire a weapon. Returns true if it fired.
function CombatService.fire(attacker: Attacker, tool: Tool, aimPoint: Vector3): boolean
	local stats = statsFor(tool)
	if not stats then
		return false
	end
	local character = attacker.Character
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local head = character:FindFirstChild("Head") :: BasePart?
	if not humanoid or humanoid.Health <= 0 or not head or tool.Parent ~= character then
		return false
	end
	if tool:GetAttribute("Reloading") then
		return false
	end

	-- Fire rate check (a little forgiving for network lag)
	local now = os.clock()
	if now - (lastFired[tool] or 0) < stats.Cooldown * 0.8 then
		return false
	end

	-- Ammo check
	local ammo = tool:GetAttribute("Ammo")
	if ammo ~= nil then
		if ammo <= 0 then
			return false
		end
		tool:SetAttribute("Ammo", math.max(0, ammo - (stats.Burst or 1)))
	end
	lastFired[tool] = now

	local origin = head.Position
	local offset = aimPoint - origin
	if offset.Magnitude < 0.1 then
		return false
	end

	local handle = tool:FindFirstChild("Handle")
	local fireSound = handle and handle:FindFirstChild("FireSound")
	if fireSound and fireSound:IsA("Sound") then
		fireSound:Play()
	end

	local fire = fireByKind[stats.Kind]
	if fire then
		task.spawn(fire, attacker, tool, stats, origin, offset.Unit)
	end
	return true
end

-- Refill the magazine after the reload time. Throwables don't reload.
function CombatService.reload(tool: Tool)
	local stats = statsFor(tool)
	if not stats or not stats.ReloadTime or not stats.MagSize then
		return
	end
	if tool:GetAttribute("Reloading") or (tool:GetAttribute("Ammo") or 0) >= stats.MagSize then
		return
	end
	tool:SetAttribute("Reloading", true)
	task.delay(stats.ReloadTime, function()
		if tool.Parent then
			tool:SetAttribute("Ammo", stats.MagSize)
			tool:SetAttribute("Reloading", false)
		end
	end)
end

function CombatService.clearTraps()
	for _, entry in traps do
		entry.Part:Destroy()
	end
	table.clear(traps)
end

local function playerAttacker(player: Player): Attacker?
	local character = player.Character
	if not character then
		return nil
	end
	return { Player = player, Character = character, Name = player.Name }
end

function CombatService.init(remoteFolder: Folder)
	remotes = remoteFolder
	effectsFolder = Vfx.init()

	remotes.FireWeapon.OnServerEvent:Connect(function(player: Player, weaponName: any, aimPoint: any)
		-- Never trust what the client sends: check everything
		if typeof(weaponName) ~= "string" or typeof(aimPoint) ~= "Vector3" then
			return
		end
		local attacker = playerAttacker(player)
		local tool = attacker and attacker.Character:FindFirstChild(weaponName)
		if attacker and tool and tool:IsA("Tool") then
			CombatService.fire(attacker, tool, aimPoint)
		end
	end)

	remotes.Reload.OnServerEvent:Connect(function(player: Player)
		local character = player.Character
		local tool = character and character:FindFirstChildOfClass("Tool")
		if tool then
			CombatService.reload(tool)
		end
	end)

	local timer = 0
	RunService.Heartbeat:Connect(function(dt)
		timer += dt
		if timer >= 0.1 then
			timer = 0
			updateTraps()
		end
	end)
end

return CombatService
