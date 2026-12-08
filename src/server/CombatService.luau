-- CombatService: shooting, throwing, swinging and traps, for players and bots.
--
-- A player's computer says "I fired this weapon at this spot". The server
-- checks it's allowed (right weapon, fire rate, ammo), works out who got
-- hit, and deals damage. Bots call CombatService.fire directly.
--
-- Effects (tracers, splats, explosions) are drawn by each player's computer:
-- the server just tells them what to draw (see Vfx). The shooter's own
-- computer draws its shot the instant they click, so it's skipped here.
--
-- The shooter's computer also sends a "seed" number so both sides pick the
-- same random spread, and the shots you see are the shots that count.
--
-- Grenades and traps are abilities, not in the hotbar: each character has
-- three, one on each of Q, E and X (attributes Ability1Name, Ability2Name,
-- Ability3Name), used with CombatService.throw. Then each one recharges on
-- its own: attribute Ability<n>ReadyAt is the server time
-- (workspace:GetServerTimeNow()) when it can be used again, and
-- Ability<n>Total is how long that wait was.
--
-- F swings your melee weapon without switching to it (CombatService.quickMelee).
--
-- Perks (shared/Perks.luau) are character attributes set at spawn, like
-- PerkMelee (melee damage) or PerkBlast (explosion damage you take).
--
-- Everyone's damage on each fighter is written down for a little while, so
-- whoever helped with a kill gets an assist (CombatService.recentDamage).

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Shared = game:GetService("ReplicatedStorage").Shared
local GameConfig = require(Shared.GameConfig)
local WeaponConfig = require(Shared.WeaponConfig)
local WeaponLooks = require(Shared.WeaponLooks)
local WeaponUse = require(Shared.WeaponUse)
local Perks = require(Shared.Perks)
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
local lastThrown: { [Model]: number } = setmetatable({}, { __mode = "k" }) :: any
local traps: { { Model: Model, Position: Vector3, Owner: Attacker, Stats: any } } = {}
local nextProjectileId = 0

local statsCache: { [string]: any } = {}

-- Who has hurt each fighter lately: damageLog[humanoid][attacker name]
type DamageEntry = { Damage: number, At: number }
local damageLog: { [Humanoid]: { [string]: DamageEntry } } = setmetatable({}, { __mode = "k" }) :: any
local function statsByName(weaponName: string, rarity: number)
	local key = weaponName .. "#" .. tostring(rarity)
	if statsCache[key] == nil then
		statsCache[key] = WeaponConfig.getStats(weaponName, rarity) or false
	end
	return statsCache[key] or nil
end

local function statsFor(tool: Tool)
	return statsByName(tool.Name, (tool:GetAttribute("Rarity") :: number?) or 1)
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

local function rootOf(model: Instance?): BasePart?
	if not model then
		return nil
	end
	return model:FindFirstChild("HumanoidRootPart") :: BasePart?
end

-- Which team a fighter is on (nil in Free-for-All). Players use Roblox
-- teams; bots have a "Team" attribute.
local function teamOf(model: Model, player: Player?): string?
	local owner = player or Players:GetPlayerFromCharacter(model)
	if owner and owner.Team then
		return owner.Team.Name
	end
	local team = model:GetAttribute("Team")
	return if typeof(team) == "string" then team else nil
end
CombatService.teamOf = teamOf

local function isTeammate(attacker: Attacker, target: Model): boolean
	local myTeam = teamOf(attacker.Character, attacker.Player)
	return myTeam ~= nil and myTeam == teamOf(target)
end

-- True if the target is the attacker themself (in any life, even after
-- respawning) or on their team. Traps never go off for these.
local function isFriendly(attacker: Attacker, target: Model): boolean
	if target == attacker.Character then
		return true
	end
	local targetPlayer = Players:GetPlayerFromCharacter(target)
	if attacker.Player then
		if targetPlayer == attacker.Player then
			return true
		end
	elseif targetPlayer == nil and target.Name == attacker.Name then
		return true -- the same bot after it respawned
	end
	return isTeammate(attacker, target)
end

local function dealDamage(attacker: Attacker, humanoid: Humanoid, amount: number, weaponName: string, headshot: boolean?, hitPosition: Vector3?)
	if humanoid.Health <= 0 or amount <= 0 then
		return
	end
	local victimModel = humanoid.Parent :: Model
	if victimModel:FindFirstChildOfClass("ForceField") then
		return -- spawn shield
	end
	local isSelf = victimModel == attacker.Character
	if not isSelf and isTeammate(attacker, victimModel) then
		return -- no damage to your own team
	end
	humanoid:SetAttribute("LastDamagedAt", os.clock()) -- pauses health regen
	if not isSelf then
		-- Remember who hit them so the right person gets the kill
		humanoid:SetAttribute("LastAttacker", attacker.Name)
		humanoid:SetAttribute("LastWeapon", weaponName)
		humanoid:SetAttribute("LastHeadshot", headshot == true) -- for the Extra Crispy medal
		humanoid:SetAttribute("LastHitTime", os.clock())
	end
	local before = humanoid.Health
	humanoid:TakeDamage(amount)
	local dealt = before - math.max(humanoid.Health, 0)
	if not isSelf and dealt > 0 then
		-- Write it down for assists
		local log = damageLog[humanoid]
		if not log then
			log = {}
			damageLog[humanoid] = log
		end
		local entry = log[attacker.Name]
		local now = os.clock()
		if entry and now - entry.At <= (GameConfig.AssistWindow or 15) then
			entry.Damage += dealt
			entry.At = now
		else
			log[attacker.Name] = { Damage = dealt, At = now }
		end
	end

	local victimRoot = rootOf(victimModel)
	local where = hitPosition or (victimRoot and victimRoot.Position) or Vector3.zero
	if not isSelf and attacker.Player then
		-- Hit marker, damage number and kill sound on the shooter's screen
		remotes.HitConfirm:FireClient(attacker.Player, humanoid.Health <= 0, headshot == true, amount, where, victimModel.Name)
	end
	local victimPlayer = Players:GetPlayerFromCharacter(victimModel)
	if victimPlayer then
		-- Red flash and an arrow pointing at whoever hit you
		local attackerRoot = rootOf(attacker.Character)
		remotes.Damaged:FireClient(victimPlayer, if attackerRoot then attackerRoot.Position else where, amount)
	end
end

local function applyEffect(attacker: Attacker, humanoid: Humanoid, stats)
	if stats.Effect and not isFriendly(attacker, humanoid.Parent :: Model) then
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
		local root = rootOf(target)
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

local spreadDirection = WeaponConfig.spreadDirection

-- Where shots leave the weapon (the tip of the food)
local function muzzleOf(tool: Tool, fallback: Vector3): Vector3
	local handle = tool:FindFirstChild("Handle") :: BasePart?
	if not handle then
		return fallback
	end
	local look = WeaponLooks.get(tool.Name)
	if look and look.Muzzle then
		-- The Grip turns the handle's position into the grip point
		return (handle.CFrame * tool.Grip):PointToWorldSpace(look.Muzzle)
	end
	return handle.Position
end

local function fireHitscanOnce(attacker: Attacker, tool: Tool, stats, origin: Vector3, direction: Vector3, rng: Random)
	local params = rayParamsFor(attacker.Character)
	local hits: { [Humanoid]: { Damage: number, Headshot: boolean, Position: Vector3 } } = {}
	local color = stats.ProjectileColor or Color3.new(1, 1, 1)
	local start = muzzleOf(tool, origin)
	local except = attacker.Player -- their computer already drew this shot

	if WeaponUse.get(tool.Name).Flash ~= false then
		Vfx.muzzleFlash(except, start, color)
	end
	for _ = 1, stats.Pellets or 1 do
		local dir = spreadDirection(origin, direction, stats.Spread or 0, rng)
		local result = workspace:Raycast(origin, dir * stats.Range, params)
		local hitPosition = if result then result.Position else origin + dir * stats.Range
		Vfx.shot(except, tool.Name, start, hitPosition)
		if result then
			local humanoid = getHumanoid(result.Instance)
			if humanoid then
				local headshot = result.Instance.Name == "Head"
				local distance = (result.Position - origin).Magnitude
				local damage = stats.Damage
					* (if headshot then (stats.HeadshotMultiplier or 1) else 1)
					* WeaponConfig.falloff(stats, distance)
				local entry = hits[humanoid] or { Damage = 0, Headshot = false, Position = result.Position }
				entry.Damage += damage
				entry.Headshot = entry.Headshot or headshot
				hits[humanoid] = entry
				Vfx.impact(except, result.Position, color)
			else
				Vfx.splat(except, result.Position, result.Normal, color, if stats.Pellets then 0.6 else 1.1)
			end
		end
	end

	for humanoid, entry in hits do
		dealDamage(attacker, humanoid, entry.Damage, tool.Name, entry.Headshot, entry.Position)
		applyEffect(attacker, humanoid, stats)
	end
end

local function fireHitscan(attacker: Attacker, tool: Tool, stats, origin: Vector3, direction: Vector3, seed: number)
	local burst = stats.Burst or 1
	fireHitscanOnce(attacker, tool, stats, origin, direction, Random.new(seed))
	for k = 2, burst do
		task.wait(stats.BurstDelay or 0.06)
		local head = attacker.Character:FindFirstChild("Head") :: BasePart?
		if not head or tool.Parent ~= attacker.Character then
			return
		end
		fireHitscanOnce(attacker, tool, stats, head.Position, direction, Random.new(seed + k - 1))
	end
end

local function explode(attacker: Attacker, position: Vector3, stats)
	local splash = stats.SplashColor or (stats.Effect and WeaponConfig.EffectColors[stats.Effect.Type])
	Vfx.explosion(position, stats.Radius, stats.ProjectileColor or stats.Look.Color, splash)

	for _, target in allTargets() do
		local root = rootOf(target)
		local humanoid = target:FindFirstChildOfClass("Humanoid")
		if root and humanoid and humanoid.Health > 0 then
			local offset = root.Position - position
			local distance = offset.Magnitude
			if distance <= stats.Radius then
				local damage = stats.Damage * (1 - 0.6 * (distance / stats.Radius))
				-- Your own grenades and rockets never hurt you (in any life:
				-- not even after you respawn). They still push you.
				local targetPlayer = Players:GetPlayerFromCharacter(target)
				local isSelf = target == attacker.Character
					or (attacker.Player ~= nil and targetPlayer == attacker.Player)
					or (attacker.Player == nil and targetPlayer == nil and target.Name == attacker.Name)
				if isSelf then
					damage = 0
				end
				damage *= (target:GetAttribute("PerkBlast") :: number?) or 1 -- Thick Crust perk
				if damage > 0 then
					dealDamage(attacker, humanoid, damage, stats.Name, false, root.Position)
				end
				applyEffect(attacker, humanoid, stats)
				local away = if distance < 0.1 then Vector3.new(0, 1, 0) else offset.Unit
				push(target, (away + Vector3.new(0, 0.6, 0)) * (stats.Knockback or 45))
			end
		end
	end
end

-- tool is nil for thrown food (grenades come from your hand, not a weapon)
local function fireProjectile(attacker: Attacker, tool: Tool?, stats, origin: Vector3, direction: Vector3)
	local position = origin + direction * 2.5
	local velocity = direction * stats.Speed + Vector3.new(0, if stats.Slot == "Throwable" then 12 else 0, 0)
	local gravityScale = stats.GravityScale or 1
	local gravity = Vector3.new(0, -workspace.Gravity * gravityScale, 0)
	local params = rayParamsFor(attacker.Character)

	nextProjectileId += 1
	local id = nextProjectileId
	if tool and stats.Slot ~= "Throwable" then
		Vfx.muzzleFlash(attacker.Player, muzzleOf(tool, origin), stats.ProjectileColor or Color3.new(1, 1, 1))
	end
	-- Every computer moves its own copy of the flying food; the server only
	-- checks what it hits
	Vfx.projectileStart(id, position, velocity, gravityScale, stats.Name, stats.Lifetime)

	local age = 0
	local connection
	connection = RunService.Heartbeat:Connect(function(dt)
		age += dt
		local step = velocity * dt
		local result = workspace:Raycast(position, step, params)
		if result or age > stats.Lifetime then
			connection:Disconnect()
			local hitAt = if result then result.Position else position
			Vfx.projectileEnd(id, hitAt)
			if result and not getHumanoid(result.Instance) then
				Vfx.splat(nil, result.Position, result.Normal, stats.SplashColor or stats.ProjectileColor or stats.Look.Color, 5)
			end
			explode(attacker, hitAt, stats)
			return
		end
		position += step
		velocity += gravity * dt
	end)
end

-- Food thrown by hand (fries like knives, nuggets like rocks, the kebab
-- like a spear): it flies with a little drop and hurts whoever it hits
-- directly. Every computer draws its own copy (the thrower's own computer
-- already did, the moment they clicked).
local function fireThrown(attacker: Attacker, tool: Tool, stats, origin: Vector3, direction: Vector3, seed: number)
	local dir = spreadDirection(origin, direction, stats.Spread or 0, Random.new(seed))
	local start, velocity = WeaponConfig.throwStart(stats, origin, dir)
	local position = start
	local gravity = Vector3.new(0, -workspace.Gravity * (stats.GravityScale or 1), 0)
	local radius = stats.ProjectileRadius or 0.3
	local params = rayParamsFor(attacker.Character)
	Vfx.thrown(attacker.Player, tool.Name, start, velocity, attacker.Character)

	local age = 0
	local connection
	connection = RunService.Heartbeat:Connect(function(dt)
		age += dt
		local step = velocity * dt
		-- A ball instead of a thin line, so a near miss still counts
		local result = workspace:Spherecast(position, radius, step, params)
		if not result then
			if age > (stats.Lifetime or 2) then
				connection:Disconnect()
			end
			position += step
			velocity += gravity * dt
			return
		end
		connection:Disconnect()
		local humanoid = getHumanoid(result.Instance)
		if humanoid then
			local headshot = result.Instance.Name == "Head"
			local damage = stats.Damage * (if headshot then (stats.HeadshotMultiplier or 1) else 1)
			dealDamage(attacker, humanoid, damage, tool.Name, headshot, result.Position)
			applyEffect(attacker, humanoid, stats)
			Vfx.impact(nil, result.Position, stats.ProjectileColor or Color3.new(1, 1, 1))
		end
	end)
end

local function swingMelee(attacker: Attacker, tool: Tool, stats, origin: Vector3, direction: Vector3)
	-- Quick swing for everyone else to see, by tilting the grip
	local originalGrip = tool.Grip
	tool.Grip = originalGrip * CFrame.Angles(math.rad(-70), 0, 0)
	task.delay(0.15, function()
		if tool.Parent then
			tool.Grip = originalGrip
		end
	end)

	-- Find the closest enemy in front of us
	local bestHumanoid, bestRoot, bestDistance = nil, nil, math.huge
	for _, target in allTargets() do
		if target ~= attacker.Character and not isTeammate(attacker, target) then
			local root = rootOf(target)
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
		local damage = stats.Damage * ((attacker.Character:GetAttribute("PerkMelee") :: number?) or 1) -- Tenderizer perk
		dealDamage(attacker, bestHumanoid, damage, tool.Name, false, bestRoot.Position)
		applyEffect(attacker, bestHumanoid, stats)
		Vfx.bonk(bestRoot.Position)
		local flat = Vector3.new(direction.X, 0, direction.Z)
		if flat.Magnitude < 0.1 then
			flat = Vector3.new(0, 0, -1)
		end
		push(bestHumanoid.Parent :: Model, flat.Unit * (stats.Knockback or 0) + Vector3.new(0, 25, 0))
	end
end

local function placeTrap(attacker: Attacker, stats, origin: Vector3, direction: Vector3)
	-- Drop it on the floor a few steps in front of us
	local flat = Vector3.new(direction.X, 0, direction.Z)
	flat = if flat.Magnitude > 0.1 then flat.Unit else Vector3.new(0, 0, -1)
	local params = rayParamsFor(attacker.Character)
	local result = workspace:Raycast(origin + flat * 5, Vector3.new(0, -20, 0), params)
	if not result then
		return
	end

	local model = WeaponLooks.build(stats.Name, true, stats.Look)
	if not model then
		return
	end
	model.Name = "Trap"
	local _, extents = model:GetBoundingBox()
	local cf = CFrame.new(result.Position + Vector3.new(0, extents.Y / 2, 0)) * CFrame.Angles(0, math.random() * math.pi * 2, 0)
	model:PivotTo(cf)
	model.Parent = workspace:FindFirstChild("Arena") or effectsFolder

	table.insert(traps, { Model = model, Position = result.Position, Owner = attacker, Stats = stats })
	task.delay(stats.TrapLifetime or 60, function()
		model:Destroy()
	end)
end

-- Check a few times a second whether anyone walked onto a trap
local function updateTraps()
	for i = #traps, 1, -1 do
		local entry = traps[i]
		if entry.Model.Parent == nil then
			table.remove(traps, i)
			continue
		end
		for _, target in allTargets() do
			-- Your own traps (and your team's) never go off on you
			if not isFriendly(entry.Owner, target) then
				local root = rootOf(target)
				local humanoid = target:FindFirstChildOfClass("Humanoid")
				if root and humanoid and humanoid.Health > 0 and (root.Position - entry.Position).Magnitude <= entry.Stats.TriggerRadius + 2.5 then
					dealDamage(entry.Owner, humanoid, entry.Stats.Damage or 0, entry.Stats.Name, false, root.Position)
					applyEffect(entry.Owner, humanoid, entry.Stats)
					if entry.Stats.Effect and entry.Stats.Effect.Type == "Slip" then
						local slide = root.AssemblyLinearVelocity * Vector3.new(1, 0, 1)
						if slide.Magnitude < 1 then
							slide = Vector3.new(math.random() - 0.5, 0, math.random() - 0.5)
						end
						push(target, slide.Unit * 30 + Vector3.new(0, 15, 0))
					end
					Vfx.bonk(entry.Position)
					entry.Model:Destroy()
					table.remove(traps, i)
					break
				end
			end
		end
	end
end

-- Health comes back after a few seconds without taking damage
local function updateRegen(dt: number)
	local perSecond = GameConfig.RegenPerSecond or 0
	if perSecond <= 0 then
		return
	end
	local now = os.clock()
	for _, target in allTargets() do
		local humanoid = target:FindFirstChildOfClass("Humanoid")
		if humanoid and humanoid.Health > 0 and humanoid.Health < humanoid.MaxHealth then
			local last = humanoid:GetAttribute("LastDamagedAt") or 0
			local delay = (target:GetAttribute("PerkRegenDelay") :: number?) or GameConfig.RegenDelay or 5 -- Hot Plate perk
			if now - last >= delay then
				humanoid.Health = math.min(humanoid.MaxHealth, humanoid.Health + perSecond * dt)
			end
		end
	end
end

-- Fire a weapon. Returns true if it fired.
-- seed: the shooter's random number for spread (bots leave it out)
-- aiming: aiming down sights (tighter spread)
function CombatService.fire(attacker: Attacker, tool: Tool, aimPoint: Vector3, seed: number?, aiming: boolean?): boolean
	local stats = statsFor(tool)
	if not stats then
		return false
	end
	if aiming and stats.AimFov then
		stats = table.clone(stats)
		stats.Spread = WeaponConfig.shotSpread(stats, true)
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
	if (character:GetAttribute("SugarPouringUntil") or 0) > workspace:GetServerTimeNow() then
		return false -- busy pouring a sugar packet
	end

	-- Fire rate check (a little forgiving for network lag)
	local now = os.clock()
	if now - (lastFired[tool] or 0) < stats.Cooldown * 0.8 then
		return false
	end

	local origin = head.Position
	local offset = aimPoint - origin
	if offset.Magnitude < 0.1 then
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

	local handle = tool:FindFirstChild("Handle")
	local fireSound = handle and handle:FindFirstChild("FireSound")
	if fireSound and fireSound:IsA("Sound") then
		fireSound:Play()
	end

	if stats.Kind == "hitscan" then
		task.spawn(fireHitscan, attacker, tool, stats, origin, offset.Unit, seed or math.random(1, 2 ^ 30))
	elseif stats.Kind == "projectile" then
		task.spawn(fireProjectile, attacker, tool, stats, origin, offset.Unit)
	elseif stats.Kind == "thrown" then
		task.spawn(fireThrown, attacker, tool, stats, origin, offset.Unit, seed or math.random(1, 2 ^ 30))
	elseif stats.Kind == "melee" then
		task.spawn(swingMelee, attacker, tool, stats, origin, offset.Unit)
	elseif stats.Kind == "trap" then
		task.spawn(placeTrap, attacker, stats, origin, offset.Unit)
	end
	return true
end

-- Give a character their abilities (grenades or traps) for this life, in
-- key order (Q, E, X). They're all ready to use straight away.
function CombatService.giveAbilities(character: Model, names: { string })
	for slot = 1, #WeaponConfig.AbilityKeys do
		local name = names[slot]
		local stats = if name then statsByName(name, 1) else nil
		if stats and stats.Slot == "Throwable" then
			character:SetAttribute("Ability" .. slot .. "Name", stats.Name)
			character:SetAttribute("Ability" .. slot .. "ReadyAt", 0)
		else
			character:SetAttribute("Ability" .. slot .. "Name", nil)
			character:SetAttribute("Ability" .. slot .. "ReadyAt", nil)
		end
		character:SetAttribute("Ability" .. slot .. "Total", nil)
	end
end

-- Use ability number slot (1 = Q, 2 = E, 3 = X): throw a grenade (or drop
-- a trap) toward aimPoint. Returns true if it went.
function CombatService.throw(attacker: Attacker, aimPoint: Vector3, slot: number): boolean
	local character = attacker.Character
	local name = character:GetAttribute("Ability" .. slot .. "Name")
	if typeof(name) ~= "string" then
		return false
	end
	-- Still recharging? (a little forgiving for network lag)
	local serverNow = workspace:GetServerTimeNow()
	if serverNow < ((character:GetAttribute("Ability" .. slot .. "ReadyAt") :: number?) or 0) - 0.3 then
		return false
	end
	local stats = statsByName(name, 1)
	if not stats then
		return false
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local head = character:FindFirstChild("Head") :: BasePart?
	if not humanoid or humanoid.Health <= 0 or not head then
		return false
	end
	if (character:GetAttribute("SugarPouringUntil") or 0) > workspace:GetServerTimeNow() then
		return false -- busy pouring a sugar packet
	end
	local now = os.clock()
	if now - (lastThrown[character] or 0) < (stats.Cooldown or 0.8) * 0.8 then
		return false
	end
	local offset = aimPoint - head.Position
	if offset.Magnitude < 0.1 then
		return false
	end
	lastThrown[character] = now
	-- Second Helping perk makes it recharge faster
	local recharge = (stats.AbilityCooldown or 12) * ((character:GetAttribute("PerkAbility") :: number?) or 1)
	character:SetAttribute("Ability" .. slot .. "Total", recharge)
	character:SetAttribute("Ability" .. slot .. "ReadyAt", serverNow + recharge)
	if stats.Sound then
		-- The thrower's computer plays its own sound
		Vfx.sound(attacker.Player, stats.Sound, head.Position, 0.6)
	end
	if stats.Kind == "trap" then
		task.spawn(placeTrap, attacker, stats, head.Position, offset.Unit)
	else
		task.spawn(fireProjectile, attacker, nil, stats, head.Position, offset.Unit)
	end
	return true
end

-- The melee weapon someone carries (in their hands or their backpack)
local function meleeToolOf(attacker: Attacker): Tool?
	local containers: { Instance? } = { attacker.Character }
	if attacker.Player then
		table.insert(containers, attacker.Player:FindFirstChildOfClass("Backpack"))
	end
	for _, container in containers do
		if container then
			for _, child in container:GetChildren() do
				if child:IsA("Tool") and child:GetAttribute("Slot") == "Melee" then
					return child
				end
			end
		end
	end
	return nil
end

-- Quick melee (F): swing your melee weapon without switching to it.
-- Returns true if it swung.
function CombatService.quickMelee(attacker: Attacker, aimPoint: Vector3): boolean
	local character = attacker.Character
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local head = character:FindFirstChild("Head") :: BasePart?
	if not humanoid or humanoid.Health <= 0 or not head then
		return false
	end
	if (character:GetAttribute("SugarPouringUntil") or 0) > workspace:GetServerTimeNow() then
		return false -- busy pouring a sugar packet
	end
	local tool = meleeToolOf(attacker)
	local stats = tool and statsFor(tool)
	if not tool or not stats or stats.Kind ~= "melee" then
		return false
	end
	local now = os.clock()
	if now - (lastFired[tool] or 0) < math.max(stats.Cooldown, GameConfig.QuickMeleeTime) * 0.8 then
		return false
	end
	local offset = aimPoint - head.Position
	if offset.Magnitude < 0.1 then
		return false
	end
	lastFired[tool] = now
	if stats.Sound then
		-- The swinger's computer plays its own sound
		Vfx.sound(attacker.Player, stats.Sound, head.Position, 0.6)
	end
	task.spawn(swingMelee, attacker, tool, stats, head.Position, offset.Unit)
	return true
end

-- Refill the magazine after the reload time. Throwables don't reload.
-- The tool's MagSize and ReloadTime attributes include perks (Doggy Bag,
-- Espresso Shot).
function CombatService.reload(tool: Tool)
	local stats = statsFor(tool)
	if not stats or not stats.ReloadTime or not stats.MagSize then
		return
	end
	local magSize = (tool:GetAttribute("MagSize") :: number?) or stats.MagSize
	local reloadTime = (tool:GetAttribute("ReloadTime") :: number?) or stats.ReloadTime
	if tool:GetAttribute("Reloading") or (tool:GetAttribute("Ammo") or 0) >= magSize then
		return
	end
	tool:SetAttribute("Reloading", true)
	task.delay(reloadTime, function()
		if tool.Parent then
			tool:SetAttribute("Ammo", magSize)
			tool:SetAttribute("Reloading", false)
		end
	end)
end

-- How much damage each attacker did to this fighter in the last few
-- seconds: { [attacker name] = damage }. Used for assists.
function CombatService.recentDamage(humanoid: Humanoid, window: number): { [string]: number }
	local result = {}
	local log = damageLog[humanoid]
	if log then
		local now = os.clock()
		for name, entry in log do
			if now - entry.At <= window then
				result[name] = entry.Damage
			end
		end
	end
	return result
end

-- Turn on a fighter's passive perks for this life (see shared/Perks.luau):
-- sets the Perk* attributes and their health. rarities: each perk's rarity
-- (Common if left out). Returns the perks' combined numbers, for building
-- their weapons (WeaponFactory.build).
function CombatService.applyPerks(character: Model, names: { string }, rarities: { [string]: number }?): Perks.Totals
	local totals = Perks.combine(names, rarities)
	for key, attribute in Perks.Attributes do
		local value = (totals :: any)[key]
		character:SetAttribute(attribute, if value == false then nil else value)
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.MaxHealth = GameConfig.MaxHealth + totals.MaxHealth -- Extra Cheese perk
		humanoid.Health = humanoid.MaxHealth
	end
	return totals
end

-- A fighter's character by name (players and bots), or nil
function CombatService.findFighter(name: string): Model?
	for _, model in allTargets() do
		if model.Name == name then
			return model
		end
	end
	return nil
end

function CombatService.clearTraps()
	for _, entry in traps do
		entry.Model:Destroy()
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
	effectsFolder = Vfx.init(remoteFolder)

	remotes.FireWeapon.OnServerEvent:Connect(function(player: Player, weaponName: any, aimPoint: any, seed: any, aiming: any)
		-- Never trust what the client sends: check everything
		if typeof(weaponName) ~= "string" or typeof(aimPoint) ~= "Vector3" then
			return
		end
		if aimPoint ~= aimPoint then
			return -- NaN
		end
		local cleanSeed: number? = nil
		if typeof(seed) == "number" and seed == seed then
			cleanSeed = math.floor(math.clamp(seed, 0, 2 ^ 30))
		end
		local attacker = playerAttacker(player)
		local tool = attacker and attacker.Character:FindFirstChild(weaponName)
		if attacker and tool and tool:IsA("Tool") then
			CombatService.fire(attacker, tool, aimPoint, cleanSeed, aiming == true)
		end
	end)

	remotes.ThrowGrenade.OnServerEvent:Connect(function(player: Player, aimPoint: any, slot: any)
		if typeof(aimPoint) ~= "Vector3" or aimPoint ~= aimPoint then
			return
		end
		if typeof(slot) ~= "number" or slot ~= math.floor(slot) or slot < 1 or slot > #WeaponConfig.AbilityKeys then
			return
		end
		local attacker = playerAttacker(player)
		if attacker then
			CombatService.throw(attacker, aimPoint, slot)
		end
	end)

	remotes.QuickMelee.OnServerEvent:Connect(function(player: Player, aimPoint: any)
		if typeof(aimPoint) ~= "Vector3" or aimPoint ~= aimPoint then
			return
		end
		local attacker = playerAttacker(player)
		if attacker then
			CombatService.quickMelee(attacker, aimPoint)
		end
	end)

	remotes.Reload.OnServerEvent:Connect(function(player: Player)
		local character = player.Character
		local tool = character and character:FindFirstChildOfClass("Tool")
		if tool then
			CombatService.reload(tool)
		end
	end)

	local trapTimer, regenTimer = 0, 0
	RunService.Heartbeat:Connect(function(dt)
		trapTimer += dt
		if trapTimer >= 0.1 then
			trapTimer = 0
			updateTraps()
		end
		regenTimer += dt
		if regenTimer >= 0.25 then
			updateRegen(regenTimer)
			regenTimer = 0
		end
	end)
end

return CombatService
