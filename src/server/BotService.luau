-- BotService: computer players that fill matches when there aren't enough
-- real players. Each bot gets a random loadout, a random skill level and a
-- random Roblox outfit (see BotOutfits), and moves with the normal Roblox
-- walk, run, jump and fall animations.
--
-- Skill (0 to 1) changes how a bot plays:
--   aim       how close its shots land to where it's aiming
--   reaction  how long it waits after spotting you before shooting
--   movement  how much it strafes, jumps and throws grenades

local Debris = game:GetService("Debris")
local PathfindingService = game:GetService("PathfindingService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local GameConfig = require(game:GetService("ReplicatedStorage").Shared.GameConfig)
local WeaponConfig = require(game:GetService("ReplicatedStorage").Shared.WeaponConfig)
local StatusRules = require(game:GetService("ReplicatedStorage").Shared.StatusRules)
local CombatService = require(script.Parent.CombatService)
local WeaponFactory = require(script.Parent.WeaponFactory)
local BotOutfits = require(script.Parent.BotOutfits)
local Lobby = require(script.Parent.Lobby)

local BotService = {}

local RoundService -- set in init
local botsFolder: Folder
local active: { [string]: boolean } = {} -- bot names currently in the match

local BOT_NAMES = {
	"Nugget", "Pickles", "Taco Tina", "Sir Fries", "Captain Crust", "Meatball Mo", "Sushi Sam",
	"Churro Chad", "Lady Latte", "Waffles", "Biscuit", "Dumpling", "Pretzel Pete", "Sprinkles",
	"Noodle Ned", "Gravy Gus", "Muffin", "Saucy Sue", "Burrito Bob", "Kimchi Kim",
}

type BotInfo = {
	Name: string,
	Skill: number,
	Loadout: { { Name: string, Rarity: number } },
	Outfit: HumanoidDescription?, -- picked the first time the bot spawns
}

local botInfo: { [string]: BotInfo } = {}
local stashes: { [Model]: Folder } = {}
local stashFolder: Folder

-- One random weapon for each slot: Primary, Secondary, Melee and a throwable
local function randomLoadout(): { { Name: string, Rarity: number } }
	local bySlot: { [string]: { string } } = {}
	for name, weapon in WeaponConfig.Weapons do
		bySlot[weapon.Slot] = bySlot[weapon.Slot] or {}
		table.insert(bySlot[weapon.Slot], name)
	end
	local loadout = {}
	for _, slot in WeaponConfig.Slots do
		local options = bySlot[slot]
		if options and #options > 0 then
			table.sort(options) -- same order every time, so random picks are fair
			table.insert(loadout, { Name = options[math.random(1, #options)], Rarity = math.random(1, 3) })
		end
	end
	return loadout
end

local function unusedName(): string
	local options = {}
	for _, name in BOT_NAMES do
		local full = "Bot " .. name
		if not botInfo[full] then
			table.insert(options, full)
		end
	end
	if #options == 0 then
		return "Bot " .. math.random(100, 999)
	end
	return options[math.random(1, #options)]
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

-- The standard Roblox R15 animations (the same ones players use)
local ANIMATIONS = {
	Idle = "rbxassetid://507766666",
	Walk = "rbxassetid://507777826",
	Run = "rbxassetid://507767714",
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

	local throwableName = model:GetAttribute("ThrowableName")
	local throwable = if typeof(throwableName) == "string" then WeaponConfig.Weapons[throwableName] else nil
	local nextThrowCheck = 0

	local target: Model? = nil
	local seenSince = 0
	local strafeSign = 1
	local nextStrafe = 0
	local path: { PathWaypoint } = {}
	local pathIndex = 1
	local nextPath = 0
	local reaction = 0.15 + (1 - skill) * 0.6
	local aimError = 0.4 + (1 - skill) * 4 -- studs of miss at 50 studs
	local baseSpeed = GameConfig.Movement.WalkSpeed * (0.8 + skill * 0.2)

	while model.Parent and humanoid.Health > 0 and RoundService.isMatchActive() do
		local now = os.clock()
		humanoid.WalkSpeed = baseSpeed * StatusRules.speedMultiplier(model)
		humanoid.PlatformStand = StatusRules.isSlipping(model)

		-- Pick the closest target we can see (or just the closest one)
		local bestVisible, bestVisibleDist = nil, math.huge
		local bestAny, bestAnyDist = nil, math.huge
		for _, other in CombatService.allTargets() do
			if other ~= model then
				local otherRoot = other:FindFirstChild("HumanoidRootPart") :: BasePart?
				local otherHumanoid = other:FindFirstChildOfClass("Humanoid")
				if otherRoot and otherHumanoid and otherHumanoid.Health > 0 and (otherRoot.Position - Lobby.Origin).Magnitude > 100 then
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
			-- onto them
			if throwable and now >= nextThrowCheck and (model:GetAttribute("Throwables") or 0) > 0 and now - seenSince >= reaction then
				nextThrowCheck = now + 1
				local inRange = if throwable.Kind == "trap" then distance < 15 else distance > 20 and distance < 60
				if inRange and math.random() < 0.12 + skill * 0.25 then
					local flightTime = distance / (throwable.Speed or 70)
					local gravity = workspace.Gravity * (throwable.GravityScale or 1)
					local drop = math.max(0, 0.5 * gravity * flightTime * flightTime - 12 * flightTime)
					local miss = aimError * (distance / 50)
					local lob = targetRoot.Position
						+ Vector3.new(0, drop, 0)
						+ Vector3.new(math.random() - 0.5, 0, math.random() - 0.5) * 2 * miss
					CombatService.throw(attacker, lob)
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
			if tool and now - seenSince >= reaction then
				local aimPart = if targetHead and math.random() < skill * 0.5 then targetHead else targetRoot
				local miss = aimError * (distance / 50)
				local aimPoint = aimPart.Position
					+ targetRoot.AssemblyLinearVelocity * (distance / 400) * skill
					+ Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 2 * miss
				local fired = CombatService.fire(attacker, tool, aimPoint)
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
	-- Hotbar weapons wait in the stash; grenades are carried (thrown with CombatService.throw)
	for _, item in info.Loadout do
		local weapon = WeaponConfig.Weapons[item.Name]
		if weapon and weapon.Slot == "Throwable" then
			CombatService.giveThrowables(model, item.Name, item.Rarity)
		else
			local tool = WeaponFactory.build(item.Name, item.Rarity)
			if tool then
				tool.Parent = stash
			end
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
		local info: BotInfo = {
			Name = unusedName(),
			Skill = GameConfig.BotSkill.Min + math.random() * (GameConfig.BotSkill.Max - GameConfig.BotSkill.Min),
			Loadout = randomLoadout(),
			Outfit = nil,
		}
		botInfo[info.Name] = info
		active[info.Name] = true
		task.spawn(spawnBot, info)
	end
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
