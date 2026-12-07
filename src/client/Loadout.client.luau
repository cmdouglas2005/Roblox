-- Loadout: pick what you take into a match: a Primary, a Secondary, a
-- Melee weapon and an Ability (a grenade or trap you use with G, which
-- recharges). Open it with the Loadout button or the L key in the lobby
-- (between matches, or after going back to the lobby when you're eaten).
-- Weapons you own show up here; buy more in the Store (B). Abilities are free.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local UiKit = require(script.Parent:WaitForChild("UiKit"))
local WeaponPicture = require(script.Parent:WaitForChild("WeaponPicture"))
local Shared = ReplicatedStorage:WaitForChild("Shared")
local WeaponConfig = require(Shared:WaitForChild("WeaponConfig"))
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local storeAction = remotes:WaitForChild("StoreAction") :: RemoteFunction

local player = Players.LocalPlayer

local gui = Instance.new("ScreenGui")
gui.Name = "Loadout"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 11
gui.Parent = player:WaitForChild("PlayerGui")

-- Button to open it (top left, under the Store button)
local openButton = UiKit.button({
	Size = UDim2.fromOffset(130, 40),
	Position = UDim2.fromOffset(20, 112),
	Text = "LOADOUT (L)",
	TextSize = 19,
	TextColor3 = Color3.fromRGB(40, 30, 20),
	Parent = gui,
})

local panel = UiKit.frame({
	Size = UDim2.fromOffset(860, 540),
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Visible = false,
	Parent = gui,
})
UiKit.corner(panel, 14)
UiKit.stroke(panel, UiKit.Accent, 3)

UiKit.freeMouse(panel) -- frees the mouse from first person while it's open

UiKit.text({
	Size = UDim2.fromOffset(400, 44),
	Position = UDim2.fromOffset(16, 8),
	TextSize = 32,
	TextColor3 = UiKit.Accent,
	TextXAlignment = Enum.TextXAlignment.Left,
	Text = "YOUR LOADOUT",
	Parent = panel,
})
local closeButton = UiKit.button({
	Size = UDim2.fromOffset(40, 40),
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -14, 0, 10),
	BackgroundColor3 = UiKit.Bad,
	Text = "X",
	TextSize = 22,
	Parent = panel,
})
local messageLabel = UiKit.text({
	Size = UDim2.new(1, -32, 0, 24),
	AnchorPoint = Vector2.new(0, 1),
	Position = UDim2.new(0, 16, 1, -8),
	TextSize = 17,
	TextXAlignment = Enum.TextXAlignment.Left,
	Text = "Click something to equip it. It's yours from your next spawn. Buy more weapons in the Store (B).",
	Parent = panel,
})

-- Left: your four slots. Right: what you can put in the chosen slot.
local slotColumn = UiKit.frame({
	Size = UDim2.fromOffset(240, 452),
	Position = UDim2.fromOffset(16, 56),
	BackgroundTransparency = 1,
	Parent = panel,
})
local slotLayout = Instance.new("UIListLayout")
slotLayout.Padding = UDim.new(0, 8)
slotLayout.SortOrder = Enum.SortOrder.LayoutOrder
slotLayout.Parent = slotColumn

local optionList = Instance.new("ScrollingFrame")
optionList.Size = UDim2.new(1, -288, 0, 446)
optionList.Position = UDim2.fromOffset(272, 58)
optionList.BackgroundTransparency = 1
optionList.BorderSizePixel = 0
optionList.ScrollBarThickness = 8
optionList.AutomaticCanvasSize = Enum.AutomaticSize.Y
optionList.CanvasSize = UDim2.new()
optionList.Parent = panel
local grid = Instance.new("UIGridLayout")
grid.CellSize = UDim2.fromOffset(176, 160)
grid.CellPadding = UDim2.fromOffset(10, 10)
grid.SortOrder = Enum.SortOrder.LayoutOrder
grid.Parent = optionList

local currentSlot = "Primary"

local function ownedRarity(name: string): number
	return player:GetAttribute("Rarity_" .. WeaponConfig.attributeName(name)) or 0
end

local function equipped(slot: string): string?
	local name = player:GetAttribute("Loadout_" .. slot)
	return if typeof(name) == "string" then name else nil
end

local function picture(parent: GuiObject, size: UDim2, position: UDim2): ViewportFrame
	local view = Instance.new("ViewportFrame")
	view.Size = size
	view.Position = position
	WeaponPicture.setup(view)
	view.Parent = parent
	return view
end

-- The four slot buttons
type SlotButton = { Button: TextButton, View: ViewportFrame, Name: TextLabel, Stroke: UIStroke, Shown: string? }
local slotButtons: { [string]: SlotButton } = {}
local refresh -- defined below

for order, slot in WeaponConfig.Slots do
	local button = UiKit.button({
		Size = UDim2.fromOffset(240, 106),
		BackgroundColor3 = UiKit.Card,
		Text = "",
		LayoutOrder = order,
		Parent = slotColumn,
	})
	local stroke = UiKit.stroke(button, Color3.fromRGB(80, 70, 90), 2)
	local view = picture(button, UDim2.fromOffset(110, 90), UDim2.fromOffset(6, 8))
	UiKit.text({
		Size = UDim2.fromOffset(118, 24),
		Position = UDim2.fromOffset(118, 14),
		TextSize = 20,
		TextColor3 = UiKit.Accent,
		TextXAlignment = Enum.TextXAlignment.Left,
		Text = string.upper(WeaponConfig.SlotNames[slot] or slot) .. (if slot == "Throwable" then " (G)" else ""),
		Parent = button,
	})
	local nameLabel = UiKit.text({
		Size = UDim2.fromOffset(118, 44),
		Position = UDim2.fromOffset(118, 42),
		TextSize = 16,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top,
		Text = "",
		Parent = button,
	})
	button.MouseButton1Click:Connect(function()
		currentSlot = slot
		refresh()
	end)
	slotButtons[slot] = { Button = button, View = view, Name = nameLabel, Stroke = stroke, Shown = nil }
end

local busy = false
local function equip(name: string)
	if busy then
		return
	end
	busy = true
	local ok, result, message = pcall(function()
		return storeAction:InvokeServer("Equip", name)
	end)
	busy = false
	if ok then
		messageLabel.Text = message or ""
		messageLabel.TextColor3 = if result then UiKit.Good else UiKit.Bad
	else
		messageLabel.Text = "The server didn't answer. Try again."
		messageLabel.TextColor3 = UiKit.Bad
	end
	refresh()
end

-- One thing you can pick: its picture, name and what it does
local function makeOption(name: string, order: number)
	local weapon = WeaponConfig.Weapons[name]
	local isAbility = weapon.Slot == "Throwable"
	local rarity = if isAbility then 1 else math.max(ownedRarity(name), 1)
	local stats = WeaponConfig.getStats(name, rarity)
	local isEquipped = equipped(weapon.Slot) == name

	local card = UiKit.button({
		BackgroundColor3 = UiKit.Card,
		Text = "",
		LayoutOrder = order,
		Parent = optionList,
	})
	UiKit.stroke(card, if isEquipped then UiKit.Good else (if isAbility then Color3.fromRGB(80, 70, 90) else stats.RarityColor), if isEquipped then 4 else 2)
	local view = picture(card, UDim2.new(1, -12, 0, 92), UDim2.fromOffset(6, 4))
	WeaponPicture.show(view, name, rarity)
	UiKit.text({
		Size = UDim2.new(1, -10, 0, 22),
		Position = UDim2.fromOffset(5, 96),
		TextSize = 17,
		TextScaled = true,
		Text = name,
		TextColor3 = if isAbility then Color3.new(1, 1, 1) else stats.RarityColor,
		Parent = card,
	})
	local detail = if isAbility
		then string.format("%s  ·  recharges in %ds", weapon.Class, weapon.AbilityCooldown or 12)
		else string.format("%s  ·  %s", stats.RarityName, weapon.Class)
	UiKit.text({
		Size = UDim2.new(1, -10, 0, 16),
		Position = UDim2.fromOffset(5, 118),
		TextSize = 13,
		TextTransparency = 0.2,
		Text = detail,
		Parent = card,
	})
	UiKit.text({
		Size = UDim2.new(1, -10, 0, 18),
		Position = UDim2.fromOffset(5, 136),
		TextSize = 14,
		TextColor3 = if isEquipped then UiKit.Good else UiKit.Accent,
		Text = if isEquipped then "EQUIPPED" else "Click to equip",
		Parent = card,
	})
	card.MouseButton1Click:Connect(function()
		if not isEquipped then
			equip(name)
		end
	end)
end

refresh = function()
	-- The slot buttons show what's equipped
	for slot, entry in slotButtons do
		local name = equipped(slot)
		local rarity = if name and slot ~= "Throwable" then math.max(ownedRarity(name), 1) else 1
		local shown = if name then name .. "#" .. rarity else nil
		if shown ~= entry.Shown and panel.Visible then
			entry.Shown = shown
			WeaponPicture.show(entry.View, name, rarity)
		end
		entry.Name.Text = name or "Nothing"
		local selected = slot == currentSlot
		entry.Button.BackgroundColor3 = if selected then Color3.fromRGB(85, 74, 96) else UiKit.Card
		entry.Stroke.Color = if selected then UiKit.Accent else Color3.fromRGB(80, 70, 90)
		entry.Stroke.Thickness = if selected then 3 else 2
	end
	if not panel.Visible then
		return
	end
	-- The options for the chosen slot: weapons you own, or every ability
	for _, child in optionList:GetChildren() do
		if child:IsA("GuiButton") then
			child:Destroy()
		end
	end
	for i, name in WeaponConfig.sortedNames() do
		local weapon = WeaponConfig.Weapons[name]
		if weapon.Slot == currentSlot and (weapon.Slot == "Throwable" or ownedRarity(name) > 0) then
			makeOption(name, i)
		end
	end
end

-- Only in the lobby
local function inLobby(): boolean
	return ReplicatedStorage:GetAttribute("RoundState") == "Intermission" or player:GetAttribute("InLobby") == true
end

local function setOpen(open: boolean)
	panel.Visible = open and inLobby()
	if panel.Visible then
		for _, entry in slotButtons do
			entry.Shown = nil -- draw the pictures fresh
		end
	end
	refresh()
end

local function onLobbyChanged()
	openButton.Visible = inLobby()
	if not inLobby() and panel.Visible then
		setOpen(false)
	end
end
ReplicatedStorage:GetAttributeChangedSignal("RoundState"):Connect(onLobbyChanged)
player:GetAttributeChangedSignal("InLobby"):Connect(onLobbyChanged)
onLobbyChanged()

openButton.MouseButton1Click:Connect(function()
	setOpen(not panel.Visible)
end)
closeButton.MouseButton1Click:Connect(function()
	setOpen(false)
end)
UserInputService.InputBegan:Connect(function(input, gameProcessed)
	if not gameProcessed and input.KeyCode == Enum.KeyCode.L then
		setOpen(not panel.Visible)
	end
end)

-- Keep it up to date when you buy, upgrade or equip something
local pending = false
player.AttributeChanged:Connect(function()
	if pending then
		return
	end
	pending = true
	task.defer(function()
		pending = false
		refresh()
	end)
end)
refresh()
