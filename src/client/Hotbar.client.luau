-- Hotbar: the row of weapon pictures at the bottom of the screen (Primary,
-- Secondary, Melee). It replaces Roblox's own backpack bar, which only
-- showed names. Each picture is the weapon's real 3D model (the same one
-- you hold), so your own Studio models show up here too.
--
-- Press 1-3, or click or tap a picture, to hold that weapon. The scroll
-- wheel and controller bumpers also switch weapons (see WeaponClient).
-- The weapon in your hands is raised and outlined in its rarity color.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local WeaponConfig = require(Shared:WaitForChild("WeaponConfig"))
local WeaponLooks = require(Shared:WaitForChild("WeaponLooks"))
local UiKit = require(script.Parent:WaitForChild("UiKit"))

local player = Players.LocalPlayer

local SLOT_SIZE = Vector2.new(96, 72)
local GAP = 8
local RAISE = 8 -- how far the weapon in your hands sticks up
local VIEW_DIRECTION = Vector3.new(1, 0.4, -0.3).Unit -- the camera looks at the weapon's right side, a bit from above
local KEYS = {
	[Enum.KeyCode.One] = 1,
	[Enum.KeyCode.Two] = 2,
	[Enum.KeyCode.Three] = 3,
	[Enum.KeyCode.KeypadOne] = 1,
	[Enum.KeyCode.KeypadTwo] = 2,
	[Enum.KeyCode.KeypadThree] = 3,
}

-- Hide Roblox's own backpack bar (it can take a moment to be ready)
task.spawn(function()
	for _ = 1, 20 do
		if pcall(StarterGui.SetCoreGuiEnabled, StarterGui, Enum.CoreGuiType.Backpack, false) then
			return
		end
		task.wait(0.5)
	end
end)

local gui = Instance.new("ScreenGui")
gui.Name = "Hotbar"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.Parent = player:WaitForChild("PlayerGui")

local bar = UiKit.frame({
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, -20),
	Size = UDim2.fromOffset(SLOT_SIZE.X * 3 + GAP * 2, SLOT_SIZE.Y + RAISE),
	BackgroundTransparency = 1,
	Visible = false,
	Parent = gui,
})

type Slot = {
	Index: number,
	Button: TextButton,
	View: ViewportFrame,
	Stroke: UIStroke,
	Key: TextLabel,
	Tool: Tool?,
	Shown: string?, -- which weapon (and rarity) the picture shows
}
local slots: { Slot } = {}

local function myHumanoid(): Humanoid?
	local character = player.Character
	return character and character:FindFirstChildOfClass("Humanoid")
end

local function equipSlot(index: number)
	local slot = slots[index]
	local tool = slot and slot.Tool
	local humanoid = myHumanoid()
	if tool and humanoid and humanoid.Health > 0 and tool.Parent ~= player.Character then
		humanoid:EquipTool(tool)
	end
end

for index = 1, #WeaponConfig.HotbarSlots do
	local button = Instance.new("TextButton")
	button.Name = WeaponConfig.HotbarSlots[index]
	button.Text = ""
	button.AutoButtonColor = false
	button.BorderSizePixel = 0
	button.AnchorPoint = Vector2.new(0, 1)
	button.Size = UDim2.fromOffset(SLOT_SIZE.X, SLOT_SIZE.Y)
	button.Position = UDim2.new(0, (index - 1) * (SLOT_SIZE.X + GAP), 1, 0)
	button.BackgroundColor3 = UiKit.Panel
	button.BackgroundTransparency = 0.35
	button.Parent = bar
	UiKit.corner(button, 12)
	local stroke = UiKit.stroke(button, Color3.fromRGB(20, 18, 24), 2)

	local view = Instance.new("ViewportFrame")
	view.Size = UDim2.new(1, -6, 1, -6)
	view.Position = UDim2.fromOffset(3, 3)
	view.BackgroundTransparency = 1
	view.Ambient = Color3.fromRGB(165, 160, 170)
	view.LightColor = Color3.new(1, 1, 1)
	view.LightDirection = Vector3.new(-0.4, -1, -0.5)
	view.Parent = button

	local key = UiKit.text({
		Text = tostring(index),
		TextSize = 15,
		Size = UDim2.fromOffset(16, 16),
		Position = UDim2.fromOffset(6, 4),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextStrokeTransparency = 0.4,
		ZIndex = 2,
		Parent = button,
	})

	button.Activated:Connect(function()
		equipSlot(index)
	end)
	slots[index] = { Index = index, Button = button, View = view, Stroke = stroke, Key = key, Tool = nil, Shown = nil }
end

-- Put a weapon's 3D model in a slot's picture, framed to fit
local function showWeapon(slot: Slot, tool: Tool?)
	for _, child in slot.View:GetChildren() do
		child:Destroy()
	end
	(slot.View :: any).CurrentCamera = nil
	if not tool then
		return
	end
	local stats = WeaponConfig.getStats(tool.Name, (tool:GetAttribute("Rarity") :: number?) or 1)
	local model, offsets = WeaponLooks.build(tool.Name, true, stats and stats.Look)
	if not model then
		return
	end
	-- Lay it out around the grip, pointing forward, and find its size
	local low = Vector3.one * math.huge
	local high = -low
	for part, offset in offsets do
		part.CFrame = offset
		for x = -0.5, 0.5 do
			for y = -0.5, 0.5 do
				for z = -0.5, 0.5 do
					local corner = offset * (part.Size * Vector3.new(x, y, z))
					low = low:Min(corner)
					high = high:Max(corner)
				end
			end
		end
	end
	if low.X == math.huge then
		model:Destroy()
		return
	end
	model.Parent = slot.View

	local center = (low + high) / 2
	local radius = math.max((high - low).Magnitude / 2, 0.2)
	local camera = Instance.new("Camera")
	camera.FieldOfView = 30
	local distance = radius / math.tan(math.rad(15)) * 0.78
	camera.CFrame = CFrame.lookAt(center + VIEW_DIRECTION * distance, center)
	camera.Parent = slot.View
	slot.View.CurrentCamera = camera
end

local function findTools(): { [string]: Tool }
	local found: { [string]: Tool } = {}
	local containers: { Instance? } = { player.Character, player:FindFirstChildOfClass("Backpack") }
	for _, container in containers do
		if container then
			for _, child in container:GetChildren() do
				local slotName = child:GetAttribute("Slot")
				if child:IsA("Tool") and typeof(slotName) == "string" and not found[slotName] then
					found[slotName] = child
				end
			end
		end
	end
	return found
end

local function refresh()
	local tools = findTools()
	local character = player.Character
	local humanoid = myHumanoid()
	local anyTool = false
	for index, slotName in WeaponConfig.HotbarSlots do
		local slot = slots[index]
		local tool = tools[slotName]
		slot.Tool = tool
		local rarity = if tool then (tool:GetAttribute("Rarity") :: number?) or 1 else 1
		local shown = if tool then tool.Name .. "#" .. rarity else nil
		if shown ~= slot.Shown then
			slot.Shown = shown
			showWeapon(slot, tool)
		end
		slot.Button.Visible = tool ~= nil
		anyTool = anyTool or tool ~= nil

		-- The weapon in your hands: raised, bright, outlined
		local equipped = tool ~= nil and tool.Parent == character
		local stats = if tool then WeaponConfig.getStats(tool.Name, rarity) else nil
		local rarityColor = if stats and rarity >= 2 then stats.RarityColor else nil
		slot.Button.Position = UDim2.new(0, (index - 1) * (SLOT_SIZE.X + GAP), 1, if equipped then -RAISE else 0)
		slot.Button.BackgroundColor3 = if equipped then Color3.fromRGB(255, 250, 240) else UiKit.Panel
		slot.Button.BackgroundTransparency = if equipped then 0.08 else 0.35
		slot.Stroke.Color = rarityColor or (if equipped then UiKit.Accent else Color3.fromRGB(20, 18, 24))
		slot.Stroke.Thickness = if equipped then 3 else 2
		slot.View.ImageTransparency = if equipped then 0 else 0.25
		slot.Key.TextColor3 = if equipped then Color3.fromRGB(40, 35, 45) else Color3.new(1, 1, 1)
		slot.Key.TextStrokeTransparency = if equipped then 1 else 0.4
	end
	bar.Visible = anyTool and humanoid ~= nil and humanoid.Health > 0
end

-- Refresh once after a burst of changes (equipping moves a tool twice)
local refreshQueued = false
local function queueRefresh()
	if refreshQueued then
		return
	end
	refreshQueued = true
	task.defer(function()
		refreshQueued = false
		refresh()
	end)
end

local function watch(container: Instance)
	container.ChildAdded:Connect(queueRefresh)
	container.ChildRemoved:Connect(queueRefresh)
end

local function onCharacterAdded(character: Model)
	watch(character)
	local humanoid = character:WaitForChild("Humanoid", 10)
	if humanoid and humanoid:IsA("Humanoid") then
		humanoid.Died:Connect(queueRefresh)
	end
	queueRefresh()
end

player.CharacterAdded:Connect(onCharacterAdded)
if player.Character then
	task.spawn(onCharacterAdded, player.Character)
end

-- You get a new Backpack each time you spawn
player.ChildAdded:Connect(function(child)
	if child:IsA("Backpack") then
		watch(child)
		queueRefresh()
	end
end)
local backpack = player:FindFirstChildOfClass("Backpack")
if backpack then
	watch(backpack)
end

-- Rarity can change when you buy an upgrade in the store
player.AttributeChanged:Connect(queueRefresh)

UserInputService.InputBegan:Connect(function(input, gameProcessed)
	if gameProcessed then
		return
	end
	local index = KEYS[input.KeyCode]
	if index then
		equipSlot(index)
	end
end)

queueRefresh()
