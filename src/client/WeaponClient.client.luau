-- WeaponClient: runs on each player's computer.
-- Locks the camera to first person, aims from the middle of the screen,
-- and tells the server when you fire.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local WeaponConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("WeaponConfig"))
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local fireWeapon = remotes:WaitForChild("FireWeapon") :: RemoteEvent
local knockback = remotes:WaitForChild("Knockback") :: RemoteEvent
local reloadRemote = remotes:WaitForChild("Reload") :: RemoteEvent

local player = Players.LocalPlayer
player.CameraMode = Enum.CameraMode.LockFirstPerson

local NORMAL_FOV = 70
local ZOOM_FOV = 30

local equippedTool: Tool? = nil
local holdingFire = false
local lastFired: { [string]: number } = {}

-- Where is the middle of the screen pointing?
local function getAimPoint(range: number): Vector3
	local camera = workspace.CurrentCamera
	local viewport = camera.ViewportSize
	local ray = camera:ViewportPointToRay(viewport.X / 2, viewport.Y / 2)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local ignore = { player.Character :: Instance }
	local effects = workspace:FindFirstChild("Effects")
	if effects then
		table.insert(ignore, effects)
	end
	params.FilterDescendantsInstances = ignore
	local result = workspace:Raycast(ray.Origin, ray.Direction * range, params)
	if result then
		return result.Position
	end
	return ray.Origin + ray.Direction * range
end

local function statsOf(tool: Tool)
	return WeaponConfig.getStats(tool.Name, tool:GetAttribute("Rarity") or 1)
end

local function tryFire(tool: Tool)
	local config = statsOf(tool)
	if not config or tool:GetAttribute("Reloading") then
		return
	end
	local ammo = tool:GetAttribute("Ammo")
	if ammo ~= nil and ammo <= 0 then
		reloadRemote:FireServer() -- empty: reload automatically
		return
	end
	local now = os.clock()
	if now - (lastFired[tool.Name] or 0) < config.Cooldown then
		return
	end
	lastFired[tool.Name] = now
	fireWeapon:FireServer(tool.Name, getAimPoint(config.Range or 300))
end

local function setZoom(on: boolean)
	workspace.CurrentCamera.FieldOfView = if on then ZOOM_FOV else NORMAL_FOV
end

local function onToolEquipped(tool: Tool)
	local config = statsOf(tool)
	if not config then
		return
	end
	equippedTool = tool
	local connections = {}

	table.insert(connections, tool.Activated:Connect(function()
		if config.Automatic then
			holdingFire = true
			while holdingFire and equippedTool == tool do
				tryFire(tool)
				task.wait()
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
		if equippedTool == tool then
			equippedTool = nil
		end
		setZoom(false)
		for _, connection in connections do
			connection:Disconnect()
		end
	end))
end

local function onCharacterAdded(character: Model)
	holdingFire = false
	equippedTool = nil
	setZoom(false)
	character.ChildAdded:Connect(function(child)
		if child:IsA("Tool") then
			onToolEquipped(child)
		end
	end)
end

player.CharacterAdded:Connect(onCharacterAdded)
if player.Character then
	onCharacterAdded(player.Character)
end

-- Right mouse button zooms with weapons that allow it (the Corn Cob Sniper)
UserInputService.InputBegan:Connect(function(input, gameProcessed)
	if gameProcessed then
		return
	end
	if input.UserInputType == Enum.UserInputType.MouseButton2 and equippedTool then
		local config = statsOf(equippedTool)
		if config and config.Zoom then
			setZoom(true)
		end
	end
end)

-- R reloads
UserInputService.InputBegan:Connect(function(input, gameProcessed)
	if not gameProcessed and input.KeyCode == Enum.KeyCode.R then
		reloadRemote:FireServer()
	end
end)

UserInputService.InputEnded:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton2 then
		setZoom(false)
	end
end)

-- The server asks us to push our own character (from explosions, bonks and slips)
knockback.OnClientEvent:Connect(function(velocity: Vector3)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if root then
		root.AssemblyLinearVelocity += velocity
	end
end)
