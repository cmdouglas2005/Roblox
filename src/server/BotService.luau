-- BotService: computer players that fill matches when there aren't enough
-- real players. Each bot gets a random loadout, a random skill level and a
-- random Roblox outfit (see BotOutfits), and moves with the normal Roblox
-- walk, run, jump and fall animations.
--
-- Each bot is easy, medium or hard (GameConfig.BotSkill), which sets its
-- skill (0 to 1). Skill changes how a bot plays:
--   aim       how close its shots land to where it's aiming
--   reaction  how long it waits after spotting you before shooting
--   trigger   easy bots stop to think between shots
--   movement  how much it strafes, jumps and throws grenades
-- In team matches, bots only go after the other team.

local Debris = game:GetService("Debris")
local PathfindingService = game:GetService("PathfindingService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local GameConfig = require(game:GetService("ReplicatedStorage").Shared.GameConfig)
local AnimationIds = require(game:GetService("ReplicatedStorage").Shared.AnimationIds)
local WeaponConfig = require(game:GetService("ReplicatedStorage").Shared.WeaponConfig)
local StatusRules = require(game:GetService("ReplicatedStorage").Shared.StatusRules)
local Perks = require(game:GetService("ReplicatedStorage").Shared.Perks)
local CombatService = require(script.Parent.CombatService)
local WeaponFactory = require(script.Parent.WeaponFactory)
local BotOutfits = require(script.Parent.BotOutfits)
local Lobby = require(script.Parent.Lobby)

local BotService = {}

local RoundService -- set in init
local botsFolder: Folder
local active: { [string]: boolean } = {} -- bot names currently in the match

-- Bots get made-up names that look like Roblox usernames, built from these
local NAME_WORDS = {
	"Shadow", "Blaze", "Pixel", "Turbo", "Frost", "Ninja", "Storm", "Cosmic", "Lucky", "Sneaky",
	"Epic", "Hyper", "Silent", "Rapid", "Golden", "Crazy", "Mega", "Toxic", "Swift", "Mystic",
}
local NAME_THINGS = {
	"Wolf", "Dragon", "Fox", "Panda", "Tiger", "Knight", "Gamer", "Ghost", "Shark", "Hawk",
	"Cookie", "Taco", "Pizza", "Bunny", "Racer", "Builder", "Blox", "Noob", "Slayer", "Cat",
}
local FIRST_NAMES = {
	"Jayden", "Emma", "Liam", "Ava", "Noah", "Mia", "Ethan", "Zoe", "Logan", "Chloe",
	"Mason", "Lily", "Aiden", "Ella", "Caleb", "Nora", "Owen", "Ruby", "Leo", "Maya",
}

type BotInfo = {
	Name: string,
	Skill: number,
	Team: string?, -- in team matches
	Loadout: { { Name: string, Rarity: number } },
	Abilities: { string }, -- three different random abilities (Q, E, X)
	Perks: { string }, -- two random passive perks
	PerkRarity: { [string]: number }, -- and their rarities
	Outfit: HumanoidDescription?, -- picked the first time the bot spawns
	Level: number, -- made up, for the scoreboard (Tab)
	Ping: number, -- made up too, in milliseconds
}

local botInfo: { [string]: BotInfo } = {}
local stashes: { [Model]: Folder } = {}
local stashFolder: Folder

-- Easy, medium or hard (see GameConfig.BotSkill): returns a skill from 0 to 1
local function randomSkill(): number
	local roll = math.random()
	for _, tier in GameConfig.BotSkill do
		roll -= tier.Chance
		if roll <= 0 then
			return tier.Min + math.random() * (tier.Max - tier.Min)
		end
	end
	local last = GameConfig.BotSkill[#GameConfig.BotSkill]
	return last.Min + math.random() * (last.Max - last.Min)
end

-- One random weapon for each hotbar slot: Primary, Secondary and Melee
local function randomLoadout(): { { Name: string, Rarity: number } }
	local bySlot: { [string]: { string } } = {}
	for name, weapon in WeaponConfig.Weapons do
		bySlot[weapon.Slot] = bySlot[weapon.Slot] or {}
		table.insert(bySlot[weapon.Slot], name)
	end
	local loadout = {}
	for _, slot in WeaponConfig.HotbarSlots do
		local options = bySlot[slot]
		if options and #options > 0 then
			table.sort(options) -- same order every time, so random picks are fair
			table.insert(loadout, { Name = options[math.random(1, #options)], Rarity = math.random(1, 3) })
		end
	end
	return loadout
end

-- Three different random abilities (grenades and traps)
local function randomAbilities(): { string }
	local options = {}
	for name, weapon in WeaponConfig.Weapons do
		if weapon.Slot == "Throwable" then
			table.insert(options, name)
		end
	end
	table.sort(options) -- same order every time, so random picks are fair
	local picked = {}
	for _ = 1, math.min(#WeaponConfig.AbilityKeys, #options) do
		table.insert(picked, table.remove(options, math.random(1, #options)) :: string)
	end
	return picked
end

-- Two different random perks
local function randomPerks(): { string }
	local names = Perks.sortedNames()
	local picked = {}
	for _ = 1, Perks.SlotCount do
		local index = math.random(1, #names)
		table.insert(picked, table.remove(names, index) :: string)
	end
	return picked
end

-- Random rarities for a bot's perks (rolled like a level up, a few times,
-- keeping the best)
local function randomPerkRarities(names: { string }): { [string]: number }
	local rarities = {}
	for _, name in names do
		local best = 1
		for _ = 1, math.random(1, 4) do
			best = math.max(best, Perks.rollRarity())
		end
		rarities[name] = best
	end
	return rarities
end

local function pick(list: { string }): string
	return list[math.random(1, #list)]
end

-- A made-up name in one of the styles people use on Roblox
local function randomName(): string
	local style = math.random(1, 7)
	local word, thing = pick(NAME_WORDS), pick(NAME_THINGS)
	if style == 1 then
		return word .. thing .. math.random(1, 999)
	elseif style == 2 then
		return string.lower(word) .. "_" .. string.lower(thing) .. math.random(10, 99)
	elseif style == 3 then
		return "xX" .. word .. thing .. "Xx"
	elseif style == 4 then
		return pick(FIRST_NAMES) .. "_" .. math.random(2008, 2016)
	elseif style == 5 then
		return string.lower(pick(FIRST_NAMES)) .. string.lower(thing) .. math.random(100, 9999)
	elseif style == 6 then
		return "itz" .. pick(FIRST_NAMES) .. math.random(1, 99)
	end
	return thing .. "Master" .. math.random(1, 999)
end

-- A name no bot or player in this server has
local function unusedName(): string
	for _ = 1, 20 do
		local name = randomName()
		if not botInfo[name] and not Players:FindFirstChild(name) and #name <= 20 then
			return name
		end
	end
	return "Player" .. math.random(10000, 99999)
end

-- A normal Roblox character wearing the bot's outfit
local function buildCharacter(info: BotInfo): Model
	if not info.Outfit then
		info.Outfit = BotOutfits.randomDescription()
	end
	local ok, result = pcall(function()
		return Players:CreateHumanoidModelFromDescription((info.Outfit :: HumanoidDescription):Clone(), Enum.HumanoidRigType.R15)
	end)
	local model: Model
	if ok then
		model = result
	else
		-- Roblox couldn't load the clothes (for example no internet in Studio)
		warn("A bot's outfit didn't load, so it gets plain clothes: " .. tostring(result))
		info.Outfit = BotOutfits.plainDescription()
		model = Players:CreateHumanoidModelFromDescription((info.Outfit :: HumanoidDescription):Clone(), Enum.HumanoidRigType.R15)
	end
	model.Name = info.Name

	-- The server animates bots (see animate below), so the usual player
	-- animation script isn't needed
	local animateScript = model:FindFirstChild("Animate")
	if animateScript then
		animateScript:Destroy()
	end

	-- Hats and hair shouldn't block shots
	for _, descendant in model:GetDescendants() do
		if descendant:IsA("BasePart") and descendant:FindFirstAncestorOfClass("Accessory") then
			descendant.CanQuery = false
			descendant.CanTouch = false
		end
	end
	return model
end

---------------------------------------------------------------- Animations

-- The standard Roblox R15 animations (the same ones players use), except
-- running: bots run with the game's own sprint, like players do (see
-- CharacterAnimations)
local ANIMATIONS = {
	Idle = "rbxassetid://507766666",
	Walk = "rbxassetid://507777826",
	Run = AnimationIds.get("Sprint"),
	Jump = "rbxassetid://507765000",
	Fall = "rbxassetid://507767968",
	Climb = "rbxassetid://507765644",
	Hold = "rbxassetid://507768375", -- right arm out, holding a weapon
}

-- Plays walk, run, jump and fall to match how the bot is moving. Animations
-- started on the server show up for every player.
local function animate(model: Model, humanoid: Humanoid)
	local animator = humanoid:FindFirstChildOfClass("Animator")
	if not animator then
		animator = Instance.new("Animator")
		animator.Parent = humanoid
	end
	local tracks: { [string]: AnimationTrack } = {}
	for name, id in ANIMATIONS do
		local animation = Instance.new("Animation")
		animation.AnimationId = id
		local ok, track = pcall(function()
			return (animator :: Animator):LoadAnimation(animation)
		end)
		if ok and track then
			track.Priority = if name == "Hold"
				then Enum.AnimationPriority.Action
				elseif name == "Idle" then Enum.AnimationPriority.Idle
				else Enum.AnimationPriority.Movement
			track.Looped = name ~= "Jump"
			tracks[name] = track
		end
	end

	local root = model:FindFirstChild("HumanoidRootPart") :: BasePart?
	local current: AnimationTrack? = nil
	local function play(name: string, fade: number, speed: number?)
		local track = tracks[name]
		if not track then
			return
		end
		if current ~= track then
			if current then
				current:Stop(fade)
			end
			track:Play(fade)
			current = track
		end
		if speed then
			track:AdjustSpeed(speed)
		end
	end

	local connection: RBXScriptConnection
	connection = RunService.Heartbeat:Connect(function()
		if not model.Parent or humanoid.Health <= 0 or not root then
			connection:Disconnect()
			for _, track in tracks do
				track:Stop(0.2)
			end
			return
		end
		local state = humanoid:GetState()
		local velocity = root.AssemblyLinearVelocity
		local speed = Vector3.new(velocity.X, 0, velocity.Z).Magnitude
		if state == Enum.HumanoidStateType.Jumping then
			play("Jump", 0.1)
		elseif state == Enum.HumanoidStateType.Freefall then
			play("Fall", 0.3)
		elseif state == Enum.HumanoidStateType.Climbing then
			play("Climb", 0.1, math.max(math.abs(velocity.Y) / 12, 0.1))
		elseif humanoid.PlatformStand then
			play("Idle", 0.2) -- slipped over
		elseif speed > 10 then
			play("Run", 0.2, math.clamp(speed / 16, 0.6, 1.6))
		elseif speed > 0.75 then
			play("Walk", 0.2, math.clamp(speed / 8, 0.5, 1.5))
		else
			play("Idle", 0.25)
		end

		-- Arm out while holding a weapon
		local hold = tracks.Hold
		if hold then
			local holding = model:FindFirstChildOfClass("Tool") ~= nil
			if holding and not hold.IsPlaying then
				hold:Play(0.1)
			elseif not holding and hold.IsPlaying then
				hold:Stop(0.1)
			end
		end
	end)
end

local function canSee(fromModel: Model, from: Vector3, target: Model, to: Vector3): boolean
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { fromModel, workspace:FindFirstChild("Effects") :: Instance }
	local result = workspace:Raycast(from, to - from, params)
	return result == nil or result.Instance:IsDescendantOf(target)
end

-- The brain: runs while the bot is alive
local function think(model: Model, info: BotInfo)
	local humanoid = model:FindFirstChildOfClass("Humanoid") :: Humanoid
	local root = model:FindFirstChild("HumanoidRootPart") :: BasePart
	local head = model:FindFirstChild("Head") :: BasePart
	local attacker = { Player = nil, Character = model, Name = info.Name }
	local skill = info.Skill

	-- Weapons wait in a stash folder (in ServerStorage, out of the world);
	-- the one being held sits in the character
	local stash = stashes[model] :: Folder
	local tools: { [string]: Tool } = {}
	for _, child in stash:GetChildren() do
		if child:IsA("Tool") then
			tools[child:GetAttribute("Slot") or ""] = child
		end
	end
	local function equip(slot: string): Tool?
		local tool = tools[slot]
		if tool and tool.Parent ~= model then
			for _, other in tools do
				if other.Parent == model then
					other.Parent = stash
				end
			end
			-- Putting a tool inside a character makes them hold it
			tool.Parent = model
		end
		return tool
	end
	equip("Primary")

	local nextThrowCheck = 0

	local target: Model? = nil
	local seenSince = 0
	local strafeSign = 1
	local nextStrafe = 0
	local path: { PathWaypoint } = {}
	local pathIndex = 1
	local nextPath = 0
	local reaction = 0.2 + (1 - skill) * 0.9
	local aimError = 0.5 + (1 - skill) * 6 -- studs of miss at 50 studs
	local triggerChance = 0.45 + skill * 0.55 -- easy bots don't shoot every chance they get
	local baseSpeed = GameConfig.Movement.WalkSpeed * (0.78 + skill * 0.22)
	local myTeam = info.Team

	while model.Parent and humanoid.Health > 0 and RoundService.isMatchActive() do
		local now = os.clock()
		humanoid.WalkSpeed = baseSpeed * StatusRules.speedMultiplier(model) * ((model:GetAttribute("PerkSpeed") :: number?) or 1)
		humanoid.PlatformStand = StatusRules.isSlipping(model)

		-- Pick the closest target we can see (or just the closest one)
		local bestVisible, bestVisibleDist = nil, math.huge
		local bestAny, bestAnyDist = nil, math.huge
		for _, other in CombatService.allTargets() do
			if other ~= model and (myTeam == nil or CombatService.teamOf(other) ~= myTeam) then
				local otherRoot = other:FindFirstChild("HumanoidRootPart") :: BasePart?
				local otherHumanoid = other:FindFirstChildOfClass("Humanoid")
				if otherRoot and otherHumanoid and otherHumanoid.Health > 0 and (otherRoot.Position - Lobby.Origin).Magnitude > Lobby.Radius then
					local distance = (otherRoot.Position - root.Position).Magnitude
					if distance < bestAnyDist then
						bestAny, bestAnyDist = other, distance
					end
					if distance < bestVisibleDist and distance < 250 and canSee(model, head.Position, other, otherRoot.Position) then
						bestVisible, bestVisibleDist = other, distance
					end
				end
			end
		end

		if bestVisible ~= target then
			target = bestVisible
			seenSince = now
		end

		if target then
			local targetRoot = target:FindFirstChild("HumanoidRootPart") :: BasePart
			local targetHead = target:FindFirstChild("Head") :: BasePart?
			local distance = bestVisibleDist

			-- Now and then throw a grenade at someone in the middle distance
			-- (or drop a trap when they get close), aiming high so it arcs
			-- onto them. Each of its three abilities recharges on its own.
			if now >= nextThrowCheck and now - seenSince >= reaction then
				nextThrowCheck = now + 1
				local serverNow = workspace:GetServerTimeNow()
				for slot = 1, #WeaponConfig.AbilityKeys do
					local abilityName = model:GetAttribute("Ability" .. slot .. "Name")
					local ability = if typeof(abilityName) == "string" then WeaponConfig.Weapons[abilityName] else nil
					local ready = serverNow >= ((model:GetAttribute("Ability" .. slot .. "ReadyAt") :: number?) or 0)
					local inRange = ability ~= nil
						and (if ability.Kind == "trap" then distance < 15 else distance > 20 and distance < 60)
					if ability and ready and inRange and math.random() < 0.12 + skill * 0.25 then
						local flightTime = distance / (ability.Speed or 70)
						local gravity = workspace.Gravity * (ability.GravityScale or 1)
						local drop = math.max(0, 0.5 * gravity * flightTime * flightTime - 12 * flightTime)
						local miss = aimError * (distance / 50)
						local lob = targetRoot.Position
							+ Vector3.new(0, drop, 0)
							+ Vector3.new(math.random() - 0.5, 0, math.random() - 0.5) * 2 * miss
						CombatService.throw(attacker, lob, slot)
						break -- one at a time
					end
				end
			end

			-- Choose a weapon for the distance
			local tool: Tool?
			if distance < 8 and tools.Melee then
				tool = equip("Melee")
			else
				local primary = tools.Primary
				local primaryEmpty = primary and (primary:GetAttribute("Ammo") or 1) <= 0
				if primaryEmpty and tools.Secondary and (tools.Secondary:GetAttribute("Ammo") or 1) > 0 then
					tool = equip("Secondary")
					if primary then
						CombatService.reload(primary)
					end
				else
					tool = equip("Primary")
				end
			end

			-- Move: strafe side to side, closer if far away
			if now > nextStrafe then
				strafeSign = if math.random() < 0.5 then -1 else 1
				nextStrafe = now + 0.6 + math.random() * (1.5 - skill)
				if math.random() < skill * 0.25 then
					humanoid.Jump = true
				end
			end
			local toTarget = (targetRoot.Position - root.Position) * Vector3.new(1, 0, 1)
			local forward = if toTarget.Magnitude > 0.1 then toTarget.Unit else Vector3.new(0, 0, -1)
			local side = Vector3.new(-forward.Z, 0, forward.X) * strafeSign
			local wantClose = if tool and tool:GetAttribute("Slot") == "Melee" then 0 else 25
			local approach = if distance > wantClose then forward else -forward * 0.3
			humanoid:MoveTo(root.Position + (approach + side * (0.4 + skill * 0.8)) * 10)

			-- Shoot once we've reacted
			if tool and now - seenSince >= reaction and math.random() < triggerChance then
				local aimPart = if targetHead and math.random() < skill * 0.5 then targetHead else targetRoot
				local miss = aimError * (distance / 50)
				local weapon = WeaponConfig.Weapons[tool.Name]
				-- Lead moving targets: thrown food and rockets take a while to
				-- get there and drop on the way, so better bots aim ahead and up
				local travel = distance / 400
				local drop = 0
				if weapon and (weapon.Kind == "thrown" or weapon.Kind == "projectile") and weapon.Speed then
					travel = distance / weapon.Speed
					drop = 0.5 * workspace.Gravity * (weapon.GravityScale or 1) * travel * travel
				end
				local aimPoint = aimPart.Position
					+ targetRoot.AssemblyLinearVelocity * Vector3.new(1, 0.3, 1) * travel * skill
					+ Vector3.new(0, drop * (0.6 + 0.4 * skill), 0)
					+ Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 2 * miss
				-- Bots with snipers always use the scope
				local fired = CombatService.fire(attacker, tool, aimPoint, nil, weapon ~= nil and weapon.Zoom == true)
				if not fired and (tool:GetAttribute("Ammo") or 1) <= 0 then
					CombatService.reload(tool)
				end
			end
		elseif bestAny then
			-- Nobody in sight: walk toward the closest enemy using pathfinding
			equip("Primary")
			if tools.Primary and (tools.Primary:GetAttribute("Ammo") or 1) < (tools.Primary:GetAttribute("MagSize") or 1) then
				CombatService.reload(tools.Primary)
			end
			local targetRoot = bestAny:FindFirstChild("HumanoidRootPart") :: BasePart
			if now > nextPath then
				nextPath = now + 1.5
				local newPath = PathfindingService:CreatePath({ AgentRadius = 2, AgentHeight = 5, AgentCanJump = true })
				local ok = pcall(function()
					newPath:ComputeAsync(root.Position, targetRoot.Position)
				end)
				if ok and newPath.Status == Enum.PathStatus.Success then
					path = newPath:GetWaypoints()
					pathIndex = 2
				else
					path = {}
				end
			end
			local waypoint = path[pathIndex]
			if waypoint then
				if waypoint.Action == Enum.PathWaypointAction.Jump then
					humanoid.Jump = true
				end
				humanoid:MoveTo(waypoint.Position)
				if (waypoint.Position - root.Position).Magnitude < 4 then
					pathIndex += 1
				end
			else
				humanoid:MoveTo(targetRoot.Position)
			end
		end

		task.wait(0.1 + (1 - skill) * 0.1)
	end
end

local function spawnBot(info: BotInfo)
	if not active[info.Name] or not RoundService.isMatchActive() then
		return
	end
	local model = buildCharacter(info)
	model:SetAttribute("Team", info.Team)
	local humanoid = model:FindFirstChildOfClass("Humanoid") :: Humanoid
	humanoid.MaxHealth = GameConfig.MaxHealth
	humanoid.Health = GameConfig.MaxHealth
	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.Viewer
	local rootPart = model:FindFirstChild("HumanoidRootPart") :: BasePart?
	if rootPart then
		rootPart.CanQuery = false -- shots only hit the visible body
	end
	model:PivotTo(RoundService.pickSpawn(model))
	model.Parent = botsFolder
	if rootPart then
		-- The server moves bots itself (smoother than handing them to a player)
		pcall(function()
			(rootPart :: BasePart):SetNetworkOwner(nil)
		end)
	end

	-- Weapons wait in a folder until the bot equips one
	local stash = Instance.new("Folder")
	stash.Name = info.Name
	stash.Parent = stashFolder
	stashes[model] = stash
	model.Destroying:Connect(function()
		stashes[model] = nil
		stash:Destroy()
	end)
	-- Hotbar weapons wait in the stash; abilities are carried (used with CombatService.throw)
	local perks = CombatService.applyPerks(model, info.Perks, info.PerkRarity)
	CombatService.giveAbilities(model, info.Abilities)
	for _, item in info.Loadout do
		local tool = WeaponFactory.build(item.Name, item.Rarity, perks)
		if tool then
			tool.Parent = stash
		end
	end

	local shield = Instance.new("ForceField")
	shield.Parent = model
	Debris:AddItem(shield, GameConfig.SpawnShieldTime)

	humanoid.Died:Connect(function()
		RoundService.onDeath(info.Name, humanoid, true)
		task.delay(GameConfig.RespawnTime, function()
			model:Destroy()
			spawnBot(info)
		end)
	end)

	animate(model, humanoid)
	task.spawn(think, model, info)
end

-- Add this many bots to the match
function BotService.fill(count: number)
	for _ = 1, count do
		local name = unusedName()
		local info: BotInfo = {
			Name = name,
			Skill = randomSkill(),
			Team = RoundService.pickTeam(name),
			Loadout = randomLoadout(),
			Abilities = randomAbilities(),
			Perks = randomPerks(),
			PerkRarity = {},
			Outfit = nil,
			-- Mostly low levels, a few high ones, like a real server
			Level = 1 + math.floor(math.random() ^ 1.8 * 35),
			Ping = math.random(28, 95),
		}
		info.PerkRarity = randomPerkRarities(info.Perks)
		botInfo[info.Name] = info
		active[info.Name] = true
		task.spawn(spawnBot, info)
	end
end

-- A bot's made-up level and ping for the scoreboard (nil if there's no such bot)
function BotService.profileOf(name: string): (number?, number?)
	local info = botInfo[name]
	if not info then
		return nil, nil
	end
	-- The ping wobbles a little, like a real connection
	return info.Level, math.max(12, info.Ping + math.random(-6, 6))
end

function BotService.removeAll()
	table.clear(active)
	table.clear(botInfo)
	botsFolder:ClearAllChildren()
	stashFolder:ClearAllChildren()
end

function BotService.init(roundService)
	RoundService = roundService
	botsFolder = Instance.new("Folder")
	botsFolder.Name = "Bots"
	botsFolder.Parent = workspace
	stashFolder = Instance.new("Folder")
	stashFolder.Name = "BotWeapons"
	stashFolder.Parent = game:GetService("ServerStorage")
end

return BotService
