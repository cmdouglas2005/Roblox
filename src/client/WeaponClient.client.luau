-- WeaponClient: runs on each player's computer.
-- Uses first person in matches (third person in the lobby), aims from the
-- middle of the screen, draws your shots the instant you click, and tells
-- the server you fired.
--   Click            fire
--   Right-click      aim down sights (hold). How far it zooms depends on the
--                    weapon (WeaponConfig.AimByClass); the sniper uses its scope.
--   1-3 or scroll    switch weapons (Primary, Secondary, Melee)
--   R                reload
--   F                quick melee: swing your melee weapon without switching
--   E                use your ability (throw a grenade or drop a trap)
--   H                pour a sugar packet into your mouth to heal

local ContextActionService = game:GetService("ContextActionService")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local WeaponConfig = require(Shared:WaitForChild("WeaponConfig"))
local WeaponUse = require(Shared:WaitForChild("WeaponUse"))
local FpsState = require(script.Parent:WaitForChild("FpsState"))
local CameraFx = require(script.Parent:WaitForChild("CameraFx"))
local ClientVfx = require(script.Parent:WaitForChild("ClientVfx"))
local Viewmodel = require(script.Parent:WaitForChild("Viewmodel"))
local UiKit = require(script.Parent:WaitForChild("UiKit"))

local remotes = ReplicatedStorage:WaitForChild("Remotes")
local fireWeapon = remotes:WaitForChild("FireWeapon") :: RemoteEvent
local knockback = remotes:WaitForChild("Knockback") :: RemoteEvent
local reloadRemote = remotes:WaitForChild("Reload") :: RemoteEvent
local useSugar = remotes:WaitForChild("UseSugar") :: RemoteEvent
local throwGrenade = remotes:WaitForChild("ThrowGrenade") :: RemoteEvent
local quickMeleeRemote = remotes:WaitForChild("QuickMelee") :: RemoteEvent

local player = Players.LocalPlayer

---------------------------------------------------------------- Camera

-- First person in the arena, third person in the lobby (look around at
-- your character, the vote pads and the store)
local function inArena(): boolean
	local state = ReplicatedStorage:GetAttribute("RoundState")
	return (state == "Playing" or state == "RoundOver") and not player:GetAttribute("InLobby")
end

local firstPerson: boolean? = nil
local function updateCameraMode()
	local wanted = inArena()
	if wanted == firstPerson then
		return
	end
	firstPerson = wanted
	if wanted then
		player.CameraMinZoomDistance = 0.5
		player.CameraMode = Enum.CameraMode.LockFirstPerson
	else
		player.CameraMode = Enum.CameraMode.Classic
		-- Pull the camera back out behind you, then let you zoom freely
		player.CameraMinZoomDistance = 12
		task.delay(0.2, function()
			if firstPerson == false then
				player.CameraMinZoomDistance = 0.5
			end
		end)
	end
end
ReplicatedStorage:GetAttributeChangedSignal("RoundState"):Connect(updateCameraMode)
player:GetAttributeChangedSignal("InLobby"):Connect(updateCameraMode)
player.CharacterAdded:Connect(function()
	task.defer(updateCameraMode)
end)
updateCameraMode()

local Sugar = GameConfig.Sugar
local QUICK_MELEE_TIME = GameConfig.QuickMeleeTime
local THROW_TIME = 0.5 -- how long the throw takes (you can't shoot meanwhile)
local THROW_RELEASE = 0.22 -- seconds after pressing Q, E or X that the food leaves your hand

local holdingFire = false
local currentStats: any = nil -- numbers for the weapon in your hands
local lastFired: { [Tool]: number } = setmetatable({}, { __mode = "k" }) :: any
local predictedAmmo: { [Tool]: number } = setmetatable({}, { __mode = "k" }) :: any
local seedMaker = Random.new()

local function statsOf(tool: Tool)
	return WeaponConfig.getStats(tool.Name, (tool:GetAttribute("Rarity") :: number?) or 1)
end

local function ignoreList(): { Instance }
	local list: { Instance } = {}
	if player.Character then
		table.insert(list, player.Character)
	end
	for _, name in { "Effects", "ClientEffects" } do
		local folder = workspace:FindFirstChild(name)
		if folder then
			table.insert(list, folder)
		end
	end
	if workspace.CurrentCamera then
		table.insert(list, workspace.CurrentCamera)
	end
	return list
end

-- Where is the middle of the screen pointing?
local function getAimPoint(range: number): Vector3
	local camera = workspace.CurrentCamera
	local viewport = camera.ViewportSize
	local ray = camera:ViewportPointToRay(viewport.X / 2, viewport.Y / 2)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = ignoreList()
	local result = workspace:Raycast(ray.Origin, ray.Direction * range, params)
	if result then
		return result.Position
	end
	return ray.Origin + ray.Direction * range
end

local function isCharacterPart(part: Instance): boolean
	local model = part:FindFirstAncestorOfClass("Model")
	while model do
		if model:FindFirstChildOfClass("Humanoid") then
			return true
		end
		model = model:FindFirstAncestorOfClass("Model")
	end
	return false
end

---------------------------------------------------------------- Sugar packet

local function cancelSugar()
	if FpsState.pouring then
		FpsState.pouring = false
		useSugar:FireServer("Cancel")
	end
end
FpsState.cancelSugar = cancelSugar

local function startSugar()
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not character or not humanoid or humanoid.Health <= 0 then
		return
	end
	if FpsState.pouring then
		cancelSugar() -- press H again to stop
		return
	end
	if workspace:GetServerTimeNow() < (character:GetAttribute("SugarReadyAt") or 0) then
		return -- still on cooldown (the screen shows how long)
	end
	holdingFire = false
	FpsState.pouring = true
	local started = os.clock()
	FpsState.pourStarted = started
	useSugar:FireServer("Start")
	ClientVfx.sound("rbxasset://sounds/action_swim.mp3", nil, 0.35, 1.6)
	task.delay(Sugar.PourTime, function()
		if FpsState.pouring and FpsState.pourStarted == started then
			FpsState.pouring = false
			ClientVfx.sound("rbxasset://sounds/electronicpingshort.wav", nil, 0.4, 1.3)
		end
	end)
end

---------------------------------------------------------------- Firing

-- True if you're using a mouse and the left button isn't down
local function fireButtonReleased(): boolean
	local last = UserInputService:GetLastInputType()
	local usingMouse = last == Enum.UserInputType.Keyboard or string.sub(last.Name, 1, 5) == "Mouse"
	return usingMouse and not UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton1)
end

local function shotParams(): RaycastParams
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = ignoreList()
	return params
end

-- Draw one shot right away. The server uses the same seed, so these are
-- the same pellets it checks for hits.
local function drawHitscan(stats, origin: Vector3, direction: Vector3, seed: number, aiming: boolean)
	local rng = Random.new(seed)
	local params = shotParams()
	local spread = WeaponConfig.shotSpread(stats, aiming)
	local color = stats.ProjectileColor or Color3.new(1, 1, 1)
	local muzzle = Viewmodel.muzzlePosition() or (origin + direction * 1.5 - Vector3.new(0, 0.4, 0))
	if WeaponUse.get(stats.Name).Flash ~= false then
		ClientVfx.muzzleFlash(muzzle, color, 0.6)
	end
	for _ = 1, stats.Pellets or 1 do
		local dir = WeaponConfig.spreadDirection(origin, direction, spread, rng)
		local result = workspace:Raycast(origin, dir * stats.Range, params)
		local hitPosition = if result then result.Position else origin + dir * stats.Range
		ClientVfx.shot(stats.Name, muzzle, hitPosition)
		if result then
			if isCharacterPart(result.Instance) then
				ClientVfx.impact(result.Position, color)
			else
				ClientVfx.splat(result.Position, result.Normal, color, if stats.Pellets then 0.6 else 1.1)
			end
		end
	end
end

local function feelShot(stats)
	local weight = math.clamp((stats.Damage or 10) * (stats.Pellets or 1) / 100, 0.08, 1.2)
	Viewmodel.onFire(stats)
	if stats.Kind == "hitscan" or stats.Kind == "thrown" or (stats.Kind == "projectile" and stats.Slot ~= "Throwable") then
		local steady = if FpsState.aiming then 0.6 else 1 -- less kick while aiming down sights
		-- Squeezing a bottle or throwing kicks less than a launcher (WeaponUse Kick)
		steady *= WeaponUse.get(stats.Name).Kick or 1
		CameraFx.kick((0.35 + 2.6 * weight) * steady, (math.random() - 0.5) * 1.2 * weight * steady)
		FpsState.bloom = math.min(1, FpsState.bloom + (0.15 + 0.5 * weight) * steady)
	end
end

local function fire(tool: Tool, stats)
	local character = player.Character
	local head = character and character:FindFirstChild("Head") :: BasePart?
	if not character or not head then
		return
	end
	local origin = head.Position
	local aimPoint = getAimPoint(stats.Range or 300)
	local offset = aimPoint - origin
	if offset.Magnitude < 0.1 then
		return
	end
	local direction = offset.Unit
	local seed = seedMaker:NextInteger(1, 2 ^ 30)
	-- Snipers only get the scope's accuracy once the scope is all the way up
	local aiming = FpsState.aiming and (not stats.Zoom or FpsState.aimAmount > 0.85)
	fireWeapon:FireServer(tool.Name, aimPoint, seed, aiming)

	FpsState.lastShot = os.clock()
	feelShot(stats)
	ClientVfx.sound(stats.Sound, nil, 0.5, 0.95 + math.random() * 0.1)

	if stats.Kind == "hitscan" then
		drawHitscan(stats, origin, direction, seed, aiming)
		for k = 2, stats.Burst or 1 do
			task.delay((k - 1) * (stats.BurstDelay or 0.06), function()
				local burstHead = character:FindFirstChild("Head") :: BasePart?
				if FpsState.tool ~= tool or not burstHead then
					return
				end
				drawHitscan(stats, burstHead.Position, direction, seed + k - 1, aiming)
				feelShot(stats)
				ClientVfx.sound(stats.Sound, nil, 0.5, 1)
			end)
		end
	elseif stats.Kind == "thrown" then
		-- Thrown food: draw our own copy right away, flying out of our hand
		local dir = WeaponConfig.spreadDirection(origin, direction, WeaponConfig.shotSpread(stats, aiming), Random.new(seed))
		local start, velocity = WeaponConfig.throwStart(stats, origin, dir)
		ClientVfx.thrown(stats.Name, start, velocity, character, Viewmodel.throwPosition())
	elseif stats.Kind == "projectile" and stats.Slot ~= "Throwable" then
		local muzzle = Viewmodel.muzzlePosition()
		if muzzle and WeaponUse.get(stats.Name).Flash ~= false then
			ClientVfx.muzzleFlash(muzzle, stats.ProjectileColor or Color3.new(1, 1, 1), 0.8)
		end
	end
end

local function ammoOf(tool: Tool): number?
	local predicted = predictedAmmo[tool]
	if predicted ~= nil then
		return predicted
	end
	return tool:GetAttribute("Ammo") :: number?
end

local function requestReload(tool: Tool)
	local stats = statsOf(tool)
	if not stats or not stats.ReloadTime or tool:GetAttribute("Reloading") then
		return
	end
	local ammo = ammoOf(tool)
	-- The tool's MagSize includes perks (Doggy Bag)
	local magSize = (tool:GetAttribute("MagSize") :: number?) or stats.MagSize
	if ammo ~= nil and magSize and ammo >= magSize then
		return
	end
	reloadRemote:FireServer()
end

local function tryFire(tool: Tool)
	local stats = statsOf(tool)
	if not stats or tool:GetAttribute("Reloading") then
		return
	end
	if os.clock() < FpsState.throwingUntil or os.clock() < FpsState.quickMeleeUntil then
		return -- your hands are busy throwing or swinging
	end
	if FpsState.pouring then
		cancelSugar() -- shooting stops the pour
	end
	local ammo = ammoOf(tool)
	if ammo ~= nil and ammo <= 0 then
		requestReload(tool) -- empty: reload automatically
		return
	end
	local now = os.clock()
	if now - (lastFired[tool] or 0) < stats.Cooldown then
		return
	end
	lastFired[tool] = now
	if ammo ~= nil then
		predictedAmmo[tool] = math.max(0, ammo - (stats.Burst or 1))
		FpsState.ammo = predictedAmmo[tool]
	end
	fire(tool, stats)
	if predictedAmmo[tool] == 0 and stats.ReloadTime then
		task.delay(0.25, function()
			if FpsState.tool == tool then
				requestReload(tool)
			end
		end)
	end
end

---------------------------------------------------------------- Aiming down sights

-- You aim while the button is held, with a weapon that can aim, unless your
-- hands are busy (reloading, throwing, pouring sugar)
local function canAim(): boolean
	local tool = FpsState.tool
	local stats = currentStats
	if not tool or not stats or not stats.AimFov then
		return false
	end
	if FpsState.pouring or os.clock() < FpsState.throwingUntil or os.clock() < FpsState.quickMeleeUntil or tool:GetAttribute("Reloading") then
		return false
	end
	local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	return humanoid ~= nil and humanoid.Health > 0
end

local baseFovTan = math.tan(math.rad(GameConfig.FieldOfView / 2))
RunService.RenderStepped:Connect(function()
	local aiming = FpsState.aimHeld and canAim()
	FpsState.aiming = aiming
	if aiming then
		FpsState.aimFov = currentStats.AimFov
	end
	-- Turning slows down as you zoom in, so aiming feels the same
	UserInputService.MouseDeltaSensitivity = if aiming
		then math.tan(math.rad(FpsState.aimFov / 2)) / baseFovTan
		else 1
	-- No mouse pointer while it's locked to the middle (the crosshair is
	-- there). Menus free the mouse, and then the pointer shows again.
	UserInputService.MouseIconEnabled = UserInputService.MouseBehavior ~= Enum.MouseBehavior.LockCenter
		or UiKit.mouseFreed()
		or GuiService.MenuIsOpen
end)

local function setAimHeld(held: boolean)
	FpsState.aimHeld = held
end

---------------------------------------------------------------- Abilities (Q, E, X)

local lastThrow = 0
-- Use ability number slot (1 = Q, 2 = E, 3 = X)
local function throw(slot: number)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not character or not humanoid or humanoid.Health <= 0 then
		return
	end
	local name = character:GetAttribute("Ability" .. slot .. "Name")
	local readyAt = (character:GetAttribute("Ability" .. slot .. "ReadyAt") :: number?) or 0
	if typeof(name) ~= "string" or workspace:GetServerTimeNow() < readyAt then
		ClientVfx.sound("rbxasset://sounds/electronicpingshort.wav", nil, 0.25, 0.5) -- still recharging
		return
	end
	local stats = WeaponConfig.getStats(name, 1)
	if not stats then
		return
	end
	local now = os.clock()
	if now - lastThrow < math.max(stats.Cooldown or 0.8, THROW_TIME) or now < FpsState.throwingUntil then
		return
	end
	lastThrow = now
	cancelSugar()
	FpsState.throwingUntil = now + THROW_TIME
	Viewmodel.throwFood(stats, THROW_TIME, THROW_RELEASE)
	task.delay(THROW_RELEASE, function()
		local stillAlive = humanoid.Health > 0 and humanoid:IsDescendantOf(workspace)
		if stillAlive then
			throwGrenade:FireServer(getAimPoint(stats.Range or 200), slot)
			ClientVfx.sound(stats.Sound, nil, 0.5, 1)
			CameraFx.kick(0.6, 0)
		end
	end)
end

---------------------------------------------------------------- Quick melee (F)

-- Your melee weapon, in your hands or in your backpack
local function meleeTool(): Tool?
	local containers: { Instance? } = { player.Character, player:FindFirstChildOfClass("Backpack") }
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

local function quickMelee()
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not character or not humanoid or humanoid.Health <= 0 or not inArena() then
		return
	end
	local tool = meleeTool()
	local stats = tool and statsOf(tool)
	if not tool or not stats then
		return
	end
	if tool == FpsState.tool then
		tryFire(tool) -- already holding it: a normal swing
		return
	end
	local now = os.clock()
	if now < FpsState.throwingUntil or now < FpsState.quickMeleeUntil then
		return
	end
	if now - (lastFired[tool] or 0) < math.max(stats.Cooldown, QUICK_MELEE_TIME) then
		return
	end
	lastFired[tool] = now
	cancelSugar()
	holdingFire = false
	FpsState.quickMeleeUntil = now + QUICK_MELEE_TIME
	quickMeleeRemote:FireServer(getAimPoint(stats.Range or 10))
	Viewmodel.quickMelee(tool, stats, QUICK_MELEE_TIME)
	ClientVfx.sound(stats.Sound, nil, 0.5, 1)
	CameraFx.kick(0.4, 0)
end

---------------------------------------------------------------- Equipping

local function onToolEquipped(tool: Tool)
	local stats = statsOf(tool)
	if not stats or FpsState.tool == tool then
		return
	end
	cancelSugar()
	FpsState.tool = tool
	currentStats = stats
	Viewmodel.setTool(tool)

	-- We play our own fire sound instantly, so mute the one from the server
	local handle = tool:FindFirstChild("Handle")
	local serverSound = handle and handle:FindFirstChild("FireSound")
	if serverSound and serverSound:IsA("Sound") then
		serverSound.Volume = 0
	end

	-- Count ammo here so the number changes the moment you shoot
	local lastAmmo = tool:GetAttribute("Ammo") :: number?
	predictedAmmo[tool] = lastAmmo
	FpsState.ammo = lastAmmo
	local connections: { RBXScriptConnection } = {}
	table.insert(connections, tool:GetAttributeChangedSignal("Ammo"):Connect(function()
		local ammo = tool:GetAttribute("Ammo") :: number?
		if ammo ~= nil then
			if lastAmmo == nil or ammo > lastAmmo or predictedAmmo[tool] == nil then
				predictedAmmo[tool] = ammo -- refilled
			else
				predictedAmmo[tool] = math.min(predictedAmmo[tool], ammo)
			end
			if FpsState.tool == tool then
				FpsState.ammo = predictedAmmo[tool]
			end
		end
		lastAmmo = ammo
	end))

	table.insert(connections, tool.Activated:Connect(function()
		if stats.Automatic then
			holdingFire = true
			while holdingFire and FpsState.tool == tool do
				tryFire(tool)
				task.wait()
				if fireButtonReleased() then
					holdingFire = false -- the "let go" got lost (it happens over menus)
				end
			end
		else
			tryFire(tool)
		end
	end))

	table.insert(connections, tool.Deactivated:Connect(function()
		holdingFire = false
	end))

	table.insert(connections, tool.Unequipped:Connect(function()
		holdingFire = false
		if FpsState.tool == tool then
			FpsState.tool = nil
			FpsState.ammo = nil
			currentStats = nil
			Viewmodel.setTool(nil)
		end
		cancelSugar()
		for _, connection in connections do
			connection:Disconnect()
		end
	end))
end

local function onCharacterAdded(character: Model)
	holdingFire = false
	FpsState.tool = nil
	FpsState.ammo = nil
	FpsState.pouring = false
	FpsState.throwingUntil = 0
	FpsState.quickMeleeUntil = 0
	currentStats = nil
	Viewmodel.setTool(nil)
	setAimHeld(false)
	character.ChildAdded:Connect(function(child)
		if child:IsA("Tool") then
			onToolEquipped(child)
		end
	end)
	-- The server may have put your Primary in your hands already
	for _, child in character:GetChildren() do
		if child:IsA("Tool") then
			onToolEquipped(child)
		end
	end
	local humanoid = character:WaitForChild("Humanoid") :: Humanoid
	humanoid.Died:Connect(function()
		holdingFire = false
		FpsState.pouring = false
		setAimHeld(false)
	end)
end

player.CharacterAdded:Connect(onCharacterAdded)
if player.Character then
	task.spawn(onCharacterAdded, player.Character)
end

---------------------------------------------------------------- Scroll wheel switching

local function slotIndex(tool: Tool): number
	local slot = tool:GetAttribute("Slot")
	return table.find(WeaponConfig.HotbarSlots, slot) or 99
end

local function myToolsInOrder(): { Tool }
	local tools: { Tool } = {}
	local containers: { Instance? } = { player.Character, player:FindFirstChildOfClass("Backpack") }
	for _, container in containers do
		if container then
			for _, child in container:GetChildren() do
				if child:IsA("Tool") then
					table.insert(tools, child)
				end
			end
		end
	end
	table.sort(tools, function(a, b)
		return slotIndex(a) < slotIndex(b)
	end)
	return tools
end

local lastScroll = 0
local function cycleWeapon(step: number)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.Health <= 0 then
		return
	end
	local tools = myToolsInOrder()
	if #tools == 0 then
		return
	end
	local current = if FpsState.tool then table.find(tools, FpsState.tool) else nil
	local index
	if current then
		index = ((current - 1 + step) % #tools) + 1
	else
		index = if step > 0 then 1 else #tools
	end
	humanoid:EquipTool(tools[index])
end

UserInputService.InputChanged:Connect(function(input, gameProcessed)
	if gameProcessed or input.UserInputType ~= Enum.UserInputType.MouseWheel then
		return
	end
	if os.clock() - lastScroll < 0.08 then
		return
	end
	lastScroll = os.clock()
	-- Scroll down = next weapon, scroll up = previous
	cycleWeapon(if input.Position.Z < 0 then 1 else -1)
end)

---------------------------------------------------------------- Keys

UserInputService.InputBegan:Connect(function(input, gameProcessed)
	if gameProcessed then
		return
	end
	-- Hold the right mouse button (or L2 on a controller) to aim down sights
	if input.UserInputType == Enum.UserInputType.MouseButton2 or input.KeyCode == Enum.KeyCode.ButtonL2 then
		setAimHeld(true)
	elseif input.KeyCode == Enum.KeyCode.R and FpsState.tool then
		requestReload(FpsState.tool)
	elseif input.KeyCode == Enum.KeyCode.ButtonR1 then
		cycleWeapon(1) -- controller bumpers switch weapons
	elseif input.KeyCode == Enum.KeyCode.ButtonL1 then
		cycleWeapon(-1)
	end
end)

UserInputService.InputEnded:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton2 or input.KeyCode == Enum.KeyCode.ButtonL2 then
		setAimHeld(false)
	end
end)

-- Phones: the Aim button switches aiming on and off
ContextActionService:BindAction("Aim", function(_, state: Enum.UserInputState, input: InputObject)
	if state == Enum.UserInputState.Begin and input.UserInputType == Enum.UserInputType.Touch then
		setAimHeld(not FpsState.aimHeld)
	end
	return Enum.ContextActionResult.Pass
end, true)
ContextActionService:SetTitle("Aim", "Aim")
ContextActionService:SetPosition("Aim", UDim2.new(1, -170, 1, -230))

-- H (or the Sugar button on phones, or D-pad up) pours a sugar packet
ContextActionService:BindAction("Sugar", function(_, state: Enum.UserInputState)
	if state == Enum.UserInputState.Begin then
		startSugar()
	end
	return Enum.ContextActionResult.Sink
end, true, Enum.KeyCode.H, Enum.KeyCode.DPadUp)
ContextActionService:SetTitle("Sugar", "Sugar")
ContextActionService:SetPosition("Sugar", UDim2.new(1, -240, 1, -90))

-- Q, E and X (or their buttons on phones, or the D-pad left, right and
-- down) use your three abilities. In the lobby they're left alone, so E
-- works on the walk-up prompts (Store and Loadout).
local ABILITY_BUTTONS = {
	{ Key = Enum.KeyCode.Q, Pad = Enum.KeyCode.DPadLeft, Position = UDim2.new(1, -310, 1, -195) },
	{ Key = Enum.KeyCode.E, Pad = Enum.KeyCode.DPadRight, Position = UDim2.new(1, -240, 1, -160) },
	{ Key = Enum.KeyCode.X, Pad = Enum.KeyCode.DPadDown, Position = UDim2.new(1, -240, 1, -230) },
}
for slot, button in ABILITY_BUTTONS do
	local action = "Ability" .. slot
	ContextActionService:BindAction(action, function(_, state: Enum.UserInputState)
		if not inArena() then
			return Enum.ContextActionResult.Pass
		end
		if state == Enum.UserInputState.Begin then
			throw(slot)
		end
		return Enum.ContextActionResult.Sink
	end, true, button.Key, button.Pad)
	ContextActionService:SetTitle(action, WeaponConfig.AbilityKeys[slot])
	ContextActionService:SetPosition(action, button.Position)
end

-- F (or the Melee button on phones, or the right stick click) swings your
-- melee weapon without switching to it
ContextActionService:BindAction("QuickMelee", function(_, state: Enum.UserInputState)
	if state == Enum.UserInputState.Begin then
		quickMelee()
	end
	return Enum.ContextActionResult.Sink
end, true, Enum.KeyCode.F, Enum.KeyCode.ButtonR3)
ContextActionService:SetTitle("QuickMelee", "Melee")
ContextActionService:SetPosition("QuickMelee", UDim2.new(1, -310, 1, -125))

-- The server asks us to push our own character (from explosions, bonks and slips)
knockback.OnClientEvent:Connect(function(velocity: Vector3)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if root then
		root.AssemblyLinearVelocity += velocity
	end
end)
