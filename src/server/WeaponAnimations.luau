-- WeaponAnimations: plays the game's weapon animations on every character
-- (players and bots), so other people see your body hold, shoot, reload and
-- throw. Matches are first person, so this is how everyone else sees you.
--
-- It only watches what already happens to each character, so the combat
-- code doesn't need to call it:
--   * a weapon Tool in the character  -> hold pose (two-handed or one-handed)
--   * the Tool's Ammo goes down        -> fire kick (one-handed) or throw
--   * aimed shots with two-handed guns -> brief aim-down-sights pose
--   * the Tool's Reloading turns on    -> reload, sped up to fit ReloadTime
--   * an ability starts recharging     -> throw
-- Melee weapons keep Roblox's normal tool pose. Lying down and sliding
-- (Shared.Stances) bend the arms their own way on top of these.
-- The animations are listed in Shared.AnimationIds.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AnimationIds = require(ReplicatedStorage.Shared.AnimationIds)
local WeaponConfig = require(ReplicatedStorage.Shared.WeaponConfig)

local WeaponAnimations = {}

-- Hold poses sit above Roblox's default tool pose and the bots' Hold track
-- (both Action); one-shots sit above the holds.
local HOLD_PRIORITY = Enum.AnimationPriority.Action2
local SHOT_PRIORITY = Enum.AnimationPriority.Action3

local HOLD_BY_SLOT = {
	Primary = "SniperHold", -- two-handed guns (incl. LMGs and rockets)
	Secondary = "DualBlasterHold", -- one-handed guns
}
local RELOAD_LENGTH = 1.5 -- seconds the Reload animation lasts at speed 1
local FIRE_GAP = 0.12 -- don't restart the fire kick faster than this
local THROW_GAP = 0.3 -- or the throw
local AIM_HOLD = 0.6 -- how long the aim pose stays after an aimed shot

type CharacterState = {
	Animator: Animator,
	Tracks: { [string]: AnimationTrack },
	Hold: AnimationTrack?,
	Tool: Tool?,
	ToolConnections: { RBXScriptConnection },
	Connections: { RBXScriptConnection },
	LastFire: number,
	LastThrow: number,
	AimUntil: number,
}

local states: { [Model]: CharacterState } = {}

local function track(state: CharacterState, name: string): AnimationTrack?
	local cached = state.Tracks[name]
	if cached then
		return cached
	end
	local animation = AnimationIds.animation(name)
	if not animation then
		return nil
	end
	local ok, loaded = pcall(function()
		return state.Animator:LoadAnimation(animation)
	end)
	if not ok or not loaded then
		return nil
	end
	state.Tracks[name] = loaded
	return loaded
end

local function playOnce(state: CharacterState, name: string, speed: number?)
	local oneShot = track(state, name)
	if not oneShot then
		return
	end
	oneShot.Priority = SHOT_PRIORITY
	oneShot.Looped = false
	oneShot:Play(0.05, 1, speed or 1)
end

local function statsOf(tool: Tool)
	return WeaponConfig.getStats(tool.Name, (tool:GetAttribute("Rarity") :: number?) or 1)
end

local function stopHold(state: CharacterState)
	for _, connection in state.ToolConnections do
		connection:Disconnect()
	end
	table.clear(state.ToolConnections)
	if state.Hold then
		state.Hold:Stop(0.15)
		state.Hold = nil
	end
	local aim = state.Tracks.SniperAim
	if aim and aim.IsPlaying then
		aim:Stop(0.1)
	end
	state.Tool = nil
end

local function onToolEquipped(state: CharacterState, tool: Tool)
	local stats = statsOf(tool)
	if not stats then
		return
	end
	stopHold(state)
	state.Tool = tool

	local holdSlot = WeaponConfig.holdSlot(stats)
	local holdName = HOLD_BY_SLOT[holdSlot]
	if holdName then
		local hold = track(state, holdName)
		if hold then
			hold.Priority = HOLD_PRIORITY
			hold.Looped = true
			hold:Play(0.15)
			state.Hold = hold
		end
	end

	-- Shots: Ammo goes down each time the server accepts a shot
	local lastAmmo = (tool:GetAttribute("Ammo") :: number?) or 0
	table.insert(state.ToolConnections, tool:GetAttributeChangedSignal("Ammo"):Connect(function()
		local ammo = (tool:GetAttribute("Ammo") :: number?) or 0
		local fired = ammo < lastAmmo
		lastAmmo = ammo
		if not fired then
			return -- reloaded
		end
		local now = os.clock()
		if stats.Kind == "thrown" then
			if now - state.LastThrow >= THROW_GAP then
				state.LastThrow = now
				playOnce(state, "KnifeThrow", 1.6)
			end
		elseif holdSlot == "Secondary" then
			if now - state.LastFire >= FIRE_GAP then
				state.LastFire = now
				playOnce(state, "DualBlasterFire")
			end
		end
	end))

	-- Reloads: the server turns Reloading on for ReloadTime seconds
	table.insert(state.ToolConnections, tool:GetAttributeChangedSignal("Reloading"):Connect(function()
		if tool:GetAttribute("Reloading") then
			local reloadTime = (tool:GetAttribute("ReloadTime") :: number?) or RELOAD_LENGTH
			playOnce(state, "Reload", RELOAD_LENGTH / math.max(reloadTime, 0.2))
		else
			local reload = state.Tracks.Reload
			if reload and reload.IsPlaying then
				reload:Stop(0.15) -- cut short (weapon swapped, etc.)
			end
		end
	end))
end

-- A player fired while aiming: raise a two-handed gun to the eye for a moment
local function onAimedShot(character: Model)
	local state = states[character]
	local tool = state and state.Tool
	if not state or not tool then
		return
	end
	local stats = statsOf(tool)
	if not stats or WeaponConfig.holdSlot(stats) ~= "Primary" then
		return
	end
	local aim = track(state, "SniperAim")
	if not aim then
		return
	end
	state.AimUntil = os.clock() + AIM_HOLD
	if not aim.IsPlaying then
		aim.Priority = SHOT_PRIORITY
		aim.Looped = true
		aim:Play(0.1)
	end
	task.delay(AIM_HOLD + 0.05, function()
		if os.clock() >= state.AimUntil and aim.IsPlaying then
			aim:Stop(0.2)
		end
	end)
end

local function watchCharacter(character: Model)
	if states[character] then
		return
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not humanoid then
		return
	end
	local animator = humanoid:FindFirstChildOfClass("Animator") or humanoid:WaitForChild("Animator", 5)
	if not animator or not animator:IsA("Animator") or not character.Parent or states[character] then
		return
	end

	local state: CharacterState = {
		Animator = animator,
		Tracks = {},
		Hold = nil,
		Tool = nil,
		ToolConnections = {},
		Connections = {},
		LastFire = 0,
		LastThrow = 0,
		AimUntil = 0,
	}
	states[character] = state

	local function check(child: Instance)
		if child:IsA("Tool") and child ~= state.Tool then
			onToolEquipped(state, child)
		end
	end
	for _, child in character:GetChildren() do
		check(child)
	end
	table.insert(state.Connections, character.ChildAdded:Connect(check))
	table.insert(state.Connections, character.ChildRemoved:Connect(function(child)
		if child == state.Tool then
			stopHold(state)
		end
	end))

	-- Abilities (throwables) start recharging when they're thrown
	table.insert(state.Connections, character.AttributeChanged:Connect(function(attribute)
		if not string.match(attribute, "^Ability%d+ReadyAt$") then
			return
		end
		local readyAt = (character:GetAttribute(attribute) :: number?) or 0
		if readyAt > workspace:GetServerTimeNow() + 0.2 then
			local now = os.clock()
			if now - state.LastThrow >= THROW_GAP then
				state.LastThrow = now
				playOnce(state, "KnifeThrow")
			end
		end
	end))

	-- Gone (eaten, or a bot removed): forget it
	table.insert(state.Connections, character.AncestryChanged:Connect(function()
		if character:IsDescendantOf(workspace) then
			return
		end
		stopHold(state)
		for _, connection in state.Connections do
			connection:Disconnect()
		end
		table.clear(state.Connections)
		if states[character] == state then
			states[character] = nil
		end
	end))
end

-- Bots and players both show up as characters in Workspace holding Tools
local function onDescendantAdded(descendant: Instance)
	if descendant:IsA("Humanoid") then
		local character = descendant.Parent
		if character and character:IsA("Model") then
			task.spawn(watchCharacter, character)
		end
	end
end

function WeaponAnimations.init(remotes: Folder)
	workspace.DescendantAdded:Connect(onDescendantAdded)
	for _, descendant in workspace:GetDescendants() do
		onDescendantAdded(descendant)
	end

	-- CombatService handles the shot; this only reads the "aiming" flag
	local fireWeapon = remotes:WaitForChild("FireWeapon") :: RemoteEvent
	fireWeapon.OnServerEvent:Connect(function(player: Player, _weaponName: any, _aimPoint: any, _seed: any, aiming: any)
		if aiming == true and player.Character then
			onAimedShot(player.Character)
		end
	end)
end

-- Used by Emotes: fade the weapon pose out while an emote plays
function WeaponAnimations.pauseHold(character: Model, paused: boolean)
	local state = states[character]
	local hold = state and state.Hold
	if hold then
		hold:AdjustWeight(if paused then 0.001 else 1, 0.15)
	end
end

return WeaponAnimations
