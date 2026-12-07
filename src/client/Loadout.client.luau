-- Loadout: pick what you take into a match: a Primary, a Secondary, a
-- Melee weapon, 3 Abilities (grenades or traps you use with Q, E and X,
-- which recharge) and 2 Perks (passive bonuses, like double jump or faster
-- reloads). Open it with the Loadout button, the L key, or the lockers by
-- the lobby entrance (press E), while you're in the lobby
-- (between matches, or after going back to the lobby when you're eaten).
-- Weapons are sorted into pages (Assault Rifles, SMGs, ...). Each page has a
-- free starter; buy the rest in the Store (B). Abilities and perks are free.
-- Presets (along the top): a few saved loadouts. Click one (or press 1-5)
-- to switch; whatever you change goes into the one you're using, and the
-- pencil renames it.

local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local UiKit = require(script.Parent:WaitForChild("UiKit"))
local WeaponPicture = require(script.Parent:WaitForChild("WeaponPicture"))
local PresetData = require(script.Parent:WaitForChild("PresetData"))
local Shared = ReplicatedStorage:WaitForChild("Shared")
local WeaponConfig = require(Shared:WaitForChild("WeaponConfig"))
local Perks = require(Shared:WaitForChild("Perks"))
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local storeAction = remotes:WaitForChild("StoreAction") :: RemoteFunction

local player = Players.LocalPlayer

local LOCKED = Color3.fromRGB(110, 100, 115)
local SLOT_STROKE = Color3.fromRGB(80, 70, 90)
local DARK_TEXT = Color3.fromRGB(40, 30, 20)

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
	Size = UDim2.fromOffset(900, 560),
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Visible = false,
	Parent = gui,
})
UiKit.corner(panel, 14)
UiKit.stroke(panel, UiKit.Accent, 3)
-- Small screens (phones): shrink the whole menu to fit
local panelScale = Instance.new("UIScale")
panelScale.Parent = panel

UiKit.freeMouse(panel) -- frees the mouse from first person while it's open

UiKit.text({
	Size = UDim2.fromOffset(236, 44),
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
	Text = "Click something to equip it (yours from your next spawn). It saves in the preset you're using.",
	Parent = panel,
})
local function say(text: string, color: Color3?)
	messageLabel.Text = text
	messageLabel.TextColor3 = color or Color3.new(1, 1, 1)
end

---------------------------------------------------------------- Presets (along the top)

local presetBar = UiKit.frame({
	Size = UDim2.fromOffset(528, 40),
	Position = UDim2.fromOffset(262, 10),
	BackgroundTransparency = 1,
	Parent = panel,
})
local presetLayout = Instance.new("UIListLayout")
presetLayout.FillDirection = Enum.FillDirection.Horizontal
presetLayout.Padding = UDim.new(0, 6)
presetLayout.SortOrder = Enum.SortOrder.LayoutOrder
presetLayout.Parent = presetBar

type PresetButton = { Button: TextButton, Stroke: UIStroke, Number: TextLabel, Name: TextLabel }
local presetButtons: { PresetButton } = {}

-- What's in a preset, in one line (shown when you point at it)
local function describePreset(index: number): string
	local preset = PresetData.list()[index]
	if not preset then
		return ""
	end
	local weapons = {}
	for _, slot in WeaponConfig.HotbarSlots do
		table.insert(weapons, preset.Loadout[slot] or "-")
	end
	return string.format("%s:  %s  |  %s  |  %s", preset.Name, table.concat(weapons, ", "), table.concat(preset.Abilities, ", "), table.concat(preset.Perks, ", "))
end

local function switchPreset(index: number)
	if index == PresetData.active() then
		return
	end
	local ok, message = PresetData.select(index)
	if message ~= "" then
		say(message, if ok then UiKit.Good else UiKit.Bad)
	end
end

for i = 1, PresetData.Count do
	local button = UiKit.button({
		Size = UDim2.fromOffset(100, 40),
		BackgroundColor3 = UiKit.Card,
		Text = "",
		LayoutOrder = i,
		Parent = presetBar,
	})
	local stroke = UiKit.stroke(button, SLOT_STROKE, 2)
	local number = UiKit.text({
		Size = UDim2.new(0, 18, 1, 0),
		Position = UDim2.fromOffset(5, 0),
		TextSize = 18,
		TextColor3 = UiKit.Accent,
		Text = tostring(i),
		Parent = button,
	})
	local name = UiKit.text({
		Size = UDim2.new(1, -30, 1, -8),
		Position = UDim2.fromOffset(25, 4),
		TextScaled = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Text = "",
		Parent = button,
	})
	local fit = Instance.new("UITextSizeConstraint")
	fit.MaxTextSize = 15
	fit.Parent = name
	button.MouseButton1Click:Connect(function()
		switchPreset(i)
	end)
	button.MouseEnter:Connect(function()
		say(describePreset(i))
	end)
	table.insert(presetButtons, { Button = button, Stroke = stroke, Number = number, Name = name })
end

-- Renaming: the pencil opens a box over the preset you're using
local renameButton = UiKit.button({
	Size = UDim2.fromOffset(40, 40),
	Position = UDim2.fromOffset(796, 10),
	BackgroundColor3 = UiKit.Card,
	Text = "✏️",
	TextSize = 20,
	Parent = panel,
})
UiKit.stroke(renameButton, SLOT_STROKE, 2)
local renameBox = Instance.new("TextBox")
renameBox.Size = UDim2.fromOffset(150, 40)
renameBox.BackgroundColor3 = Color3.fromRGB(250, 245, 235)
renameBox.TextColor3 = DARK_TEXT
renameBox.PlaceholderText = "Name this preset"
renameBox.PlaceholderColor3 = Color3.fromRGB(150, 140, 130)
renameBox.Font = UiKit.Font
renameBox.TextSize = 17
renameBox.ClearTextOnFocus = false
renameBox.Text = ""
renameBox.ZIndex = 5
renameBox.Visible = false
renameBox.Parent = panel
UiKit.corner(renameBox, 8)
UiKit.stroke(renameBox, UiKit.Accent, 3)

renameButton.MouseButton1Click:Connect(function()
	local index = PresetData.active()
	local preset = PresetData.list()[index]
	renameBox.Position = UDim2.fromOffset(math.min(262 + (index - 1) * 106, 836 - 150), 10)
	renameBox.Text = if preset then preset.Name else ""
	renameBox.Visible = true
	renameBox:CaptureFocus()
	say("Type a name and press Enter.")
end)
-- Not longer than the server allows
renameBox:GetPropertyChangedSignal("Text"):Connect(function()
	local maxLength = GameConfig.LoadoutPresets.NameLength
	local length = utf8.len(renameBox.Text)
	if length and length > maxLength then
		renameBox.Text = string.sub(renameBox.Text, 1, (utf8.offset(renameBox.Text, maxLength + 1) or (#renameBox.Text + 1)) - 1)
	end
end)
renameBox.FocusLost:Connect(function(enterPressed: boolean)
	renameBox.Visible = false
	if enterPressed then
		local ok, message = PresetData.rename(PresetData.active(), renameBox.Text)
		if message ~= "" then
			say(message, if ok then UiKit.Good else UiKit.Bad)
		end
	end
end)

local function refreshPresets()
	local presets = PresetData.list()
	local active = PresetData.active()
	for i, entry in presetButtons do
		local preset = presets[i]
		local isActive = i == active
		entry.Name.Text = if preset then preset.Name else "Loadout " .. i
		entry.Button.BackgroundColor3 = if isActive then UiKit.Accent else UiKit.Card
		entry.Name.TextColor3 = if isActive then DARK_TEXT else Color3.new(1, 1, 1)
		entry.Number.TextColor3 = if isActive then DARK_TEXT else UiKit.Accent
		entry.Stroke.Color = if isActive then Color3.fromRGB(255, 240, 200) else SLOT_STROKE
		entry.Stroke.Thickness = if isActive then 3 else 2
	end
end
PresetData.onChanged(refreshPresets)
refreshPresets()

-- Left: your slots. Right: page tabs, then what you can put in the chosen slot.
local slotColumn = UiKit.frame({
	Size = UDim2.fromOffset(250, 460),
	Position = UDim2.fromOffset(16, 56),
	BackgroundTransparency = 1,
	Parent = panel,
})
local slotLayout = Instance.new("UIListLayout")
slotLayout.Padding = UDim.new(0, 5)
slotLayout.SortOrder = Enum.SortOrder.LayoutOrder
slotLayout.Parent = slotColumn

local tabRow = UiKit.frame({
	Size = UDim2.new(1, -298, 0, 34),
	Position = UDim2.fromOffset(282, 58),
	BackgroundTransparency = 1,
	Parent = panel,
})
local tabLayout = Instance.new("UIListLayout")
tabLayout.FillDirection = Enum.FillDirection.Horizontal
tabLayout.Padding = UDim.new(0, 6)
tabLayout.SortOrder = Enum.SortOrder.LayoutOrder
tabLayout.Parent = tabRow

local optionList = Instance.new("ScrollingFrame")
optionList.Size = UDim2.new(1, -298, 0, 412)
optionList.Position = UDim2.fromOffset(282, 100)
optionList.BackgroundTransparency = 1
optionList.BorderSizePixel = 0
optionList.ScrollBarThickness = 8
optionList.AutomaticCanvasSize = Enum.AutomaticSize.Y
optionList.CanvasSize = UDim2.new()
optionList.Parent = panel
local grid = Instance.new("UIGridLayout")
grid.CellSize = UDim2.fromOffset(186, 160)
grid.CellPadding = UDim2.fromOffset(10, 10)
grid.SortOrder = Enum.SortOrder.LayoutOrder
grid.Parent = optionList

-- The slots: the 3 hotbar slots, the ability keys ("Ability1" is Q,
-- "Ability2" E and "Ability3" X), then the perk slots ("Perk1", "Perk2")
local SLOTS: { string } = table.clone(WeaponConfig.HotbarSlots)
for i = 1, #WeaponConfig.AbilityKeys do
	table.insert(SLOTS, "Ability" .. i)
end
for i = 1, Perks.SlotCount do
	table.insert(SLOTS, "Perk" .. i)
end
local function perkNumber(slot: string): number?
	return tonumber(string.match(slot, "^Perk(%d+)$"))
end
local function abilityNumber(slot: string): number?
	return tonumber(string.match(slot, "^Ability(%d+)$"))
end
-- The WeaponConfig slot a loadout slot's options come from
local function weaponSlotOf(slot: string): string
	return if abilityNumber(slot) then "Throwable" else slot
end

local currentSlot = "Primary"
local currentPage: { [string]: number } = {} -- page shown for each weapon slot

local function ownedRarity(name: string): number
	return player:GetAttribute("Rarity_" .. WeaponConfig.attributeName(name)) or 0
end

-- A perk's rarity (1 = Common). Every level up can make one rarer.
local function perkRarity(name: string): number
	local rarity = player:GetAttribute(Perks.rarityAttribute(name))
	return if typeof(rarity) == "number" then math.clamp(rarity, 1, #Perks.RarityNames) else 1
end

local function equipped(slot: string): string?
	local number = perkNumber(slot)
	local ability = abilityNumber(slot)
	local name = if number then player:GetAttribute("Perk_" .. number)
		elseif ability then player:GetAttribute("Ability_" .. ability)
		else player:GetAttribute("Loadout_" .. slot)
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

---------------------------------------------------------------- Slot buttons (left)

type SlotButton = {
	Button: TextButton,
	View: ViewportFrame?,
	Icon: TextLabel?,
	Name: TextLabel,
	Stroke: UIStroke,
	Shown: string?,
}
local slotButtons: { [string]: SlotButton } = {}
local refresh -- defined below

for order, slot in SLOTS do
	local number = perkNumber(slot)
	local ability = abilityNumber(slot)
	local button = UiKit.button({
		Size = UDim2.fromOffset(250, 52),
		BackgroundColor3 = UiKit.Card,
		Text = "",
		LayoutOrder = order,
		Parent = slotColumn,
	})
	local stroke = UiKit.stroke(button, SLOT_STROKE, 2)
	local view, icon = nil, nil
	if number then
		icon = UiKit.text({
			Size = UDim2.fromOffset(62, 46),
			Position = UDim2.fromOffset(5, 3),
			TextSize = 30,
			Text = "",
			Parent = button,
		})
	else
		view = picture(button, UDim2.fromOffset(62, 46), UDim2.fromOffset(5, 3))
	end
	local title = if number then "PERK " .. number
		elseif ability then "ABILITY (" .. WeaponConfig.AbilityKeys[ability] .. ")"
		else string.upper(WeaponConfig.SlotNames[slot] or slot)
	UiKit.text({
		Size = UDim2.fromOffset(170, 20),
		Position = UDim2.fromOffset(74, 4),
		TextSize = 17,
		TextColor3 = UiKit.Accent,
		TextXAlignment = Enum.TextXAlignment.Left,
		Text = title,
		Parent = button,
	})
	local nameLabel = UiKit.text({
		Size = UDim2.fromOffset(170, 24),
		Position = UDim2.fromOffset(74, 25),
		TextSize = 15,
		TextWrapped = true,
		TextTruncate = Enum.TextTruncate.AtEnd,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top,
		Text = "",
		Parent = button,
	})
	button.MouseButton1Click:Connect(function()
		currentSlot = slot
		refresh()
	end)
	slotButtons[slot] = { Button = button, View = view, Icon = icon, Name = nameLabel, Stroke = stroke, Shown = nil }
end

---------------------------------------------------------------- Equipping

local busy = false
local function ask(action: string, name: string, slotNumber: number?)
	if busy then
		return
	end
	busy = true
	local ok, result, message = pcall(function()
		return storeAction:InvokeServer(action, name, slotNumber)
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

---------------------------------------------------------------- Option cards (right)

local function clearOptions()
	for _, child in optionList:GetChildren() do
		if child:IsA("GuiButton") then
			child:Destroy()
		end
	end
end

-- One weapon or ability you can pick: its picture, name and what it does.
-- Weapons you don't own yet show their price (buy them in the Store).
-- abilityKey is which ability slot is open (1 = Q, 2 = E, 3 = X).
local function makeWeaponOption(name: string, order: number, abilityKey: number?)
	local weapon = WeaponConfig.Weapons[name]
	local isAbility = weapon.Slot == "Throwable"
	local owned = isAbility or ownedRarity(name) > 0
	local rarity = if isAbility then 1 else math.max(ownedRarity(name), 1)
	local stats = WeaponConfig.getStats(name, rarity)
	local isEquipped = if abilityKey then equipped("Ability" .. abilityKey) == name else equipped(weapon.Slot) == name
	-- An ability already on another key gets swapped
	local otherKey: number? = nil
	if abilityKey then
		for i = 1, #WeaponConfig.AbilityKeys do
			if i ~= abilityKey and equipped("Ability" .. i) == name then
				otherKey = i
			end
		end
	end

	local card = UiKit.button({
		BackgroundColor3 = if owned then UiKit.Card else Color3.fromRGB(45, 40, 50),
		Text = "",
		LayoutOrder = order,
		Parent = optionList,
	})
	local strokeColor = if isEquipped then UiKit.Good
		elseif not owned then LOCKED
		elseif otherKey then UiKit.Accent
		elseif isAbility then SLOT_STROKE
		else stats.RarityColor
	UiKit.stroke(card, strokeColor, if isEquipped then 4 else 2)
	local view = picture(card, UDim2.new(1, -12, 0, 92), UDim2.fromOffset(6, 4))
	view.ImageTransparency = if owned then 0 else 0.45
	WeaponPicture.show(view, name, rarity)
	UiKit.text({
		Size = UDim2.new(1, -10, 0, 22),
		Position = UDim2.fromOffset(5, 96),
		TextSize = 17,
		TextScaled = true,
		Text = name,
		TextColor3 = if not owned then Color3.fromRGB(190, 180, 195) elseif isAbility then Color3.new(1, 1, 1) else stats.RarityColor,
		Parent = card,
	})
	local detail = if isAbility
		then string.format("%s  ·  recharges in %ds", weapon.Class, weapon.AbilityCooldown or 12)
		elseif owned then string.format("%s  ·  %s", stats.RarityName, weapon.Class)
		else weapon.Class
	UiKit.text({
		Size = UDim2.new(1, -10, 0, 16),
		Position = UDim2.fromOffset(5, 118),
		TextSize = 13,
		TextTransparency = 0.2,
		Text = detail,
		Parent = card,
	})
	local status = if isEquipped then "EQUIPPED"
		elseif otherKey then "On " .. WeaponConfig.AbilityKeys[otherKey] .. ": click to swap"
		elseif owned then "Click to equip"
		else string.format("🔒 %d %s in the Store (B)", weapon.Price or 0, string.lower(GameConfig.CurrencyName))
	UiKit.text({
		Size = UDim2.new(1, -10, 0, 18),
		Position = UDim2.fromOffset(5, 136),
		TextSize = 14,
		TextScaled = true,
		TextColor3 = if isEquipped then UiKit.Good elseif owned then UiKit.Accent else Color3.fromRGB(190, 180, 195),
		Text = status,
		Parent = card,
	})
	card.MouseButton1Click:Connect(function()
		if not owned then
			messageLabel.Text = name .. " costs " .. (weapon.Price or 0) .. " " .. string.lower(GameConfig.CurrencyName) .. ". Buy it in the Store (B)."
			messageLabel.TextColor3 = UiKit.Accent
		elseif not isEquipped then
			ask("Equip", name, abilityKey)
		end
	end)
end

-- One perk you can pick: its icon, name, rarity and what it does
local function makePerkOption(name: string, order: number, slotNumber: number)
	local perk = Perks.List[name]
	local rarity = perkRarity(name)
	local rarityColor = Perks.RarityColors[rarity]
	local inThisSlot = equipped("Perk" .. slotNumber) == name
	local otherSlot: number? = nil
	for i = 1, Perks.SlotCount do
		if i ~= slotNumber and equipped("Perk" .. i) == name then
			otherSlot = i
		end
	end

	local card = UiKit.button({
		BackgroundColor3 = UiKit.Card,
		Text = "",
		LayoutOrder = order,
		Parent = optionList,
	})
	UiKit.stroke(card, if inThisSlot then UiKit.Good elseif otherSlot then UiKit.Accent else SLOT_STROKE, if inThisSlot then 4 else 2)
	UiKit.text({
		Size = UDim2.new(1, 0, 0, 52),
		Position = UDim2.fromOffset(0, 6),
		TextSize = 40,
		Text = perk.Icon,
		Parent = card,
	})
	-- Rarity: a colored tag in the corner (rarer perks are stronger)
	local tag = UiKit.text({
		Size = UDim2.fromOffset(84, 18),
		Position = UDim2.new(1, -88, 0, 4),
		TextSize = 13,
		TextXAlignment = Enum.TextXAlignment.Right,
		TextColor3 = rarityColor,
		TextStrokeTransparency = 0.4,
		Text = string.upper(Perks.RarityNames[rarity]),
		Parent = card,
	})
	tag.ZIndex = 2
	UiKit.text({
		Size = UDim2.new(1, -10, 0, 22),
		Position = UDim2.fromOffset(5, 60),
		TextSize = 18,
		TextColor3 = if rarity > 1 then rarityColor else UiKit.Accent,
		Text = name,
		Parent = card,
	})
	local description = UiKit.text({
		Size = UDim2.new(1, -14, 0, 52),
		Position = UDim2.fromOffset(7, 84),
		TextScaled = true, -- rarer perks say more: shrink to fit
		TextWrapped = true,
		TextYAlignment = Enum.TextYAlignment.Top,
		Text = Perks.describe(name, rarity),
		Parent = card,
	})
	local fit = Instance.new("UITextSizeConstraint")
	fit.MaxTextSize = 14
	fit.MinTextSize = 10
	fit.Parent = description
	UiKit.text({
		Size = UDim2.new(1, -10, 0, 18),
		Position = UDim2.fromOffset(5, 138),
		TextSize = 14,
		TextColor3 = if inThisSlot then UiKit.Good else UiKit.Accent,
		Text = if inThisSlot then "EQUIPPED" elseif otherSlot then ("In Perk " .. otherSlot .. ": click to swap") else "Click to equip",
		Parent = card,
	})
	card.MouseButton1Click:Connect(function()
		if not inThisSlot then
			ask("Perk", name, slotNumber)
		end
	end)
end

---------------------------------------------------------------- Page tabs

local tabButtons: { TextButton } = {}
local function rebuildTabs()
	for _, tab in tabButtons do
		tab:Destroy()
	end
	table.clear(tabButtons)
	local pages = WeaponConfig.Pages[weaponSlotOf(currentSlot)]
	if perkNumber(currentSlot) then
		local info = UiKit.text({
			Size = UDim2.new(1, 0, 1, 0),
			TextSize = 17,
			TextXAlignment = Enum.TextXAlignment.Left,
			Text = "Perks always work. Pick 2 (free). Level up to make them rarer and stronger.",
			Parent = tabRow,
		})
		table.insert(tabButtons, info :: any)
		return
	end
	if not pages or #pages < 2 then
		return
	end
	local page = currentPage[currentSlot] or 1
	for i, info in pages do
		local selected = i == page
		local tab = UiKit.button({
			Size = UDim2.fromOffset(math.max(96, #info.Name * 11 + 24), 34),
			BackgroundColor3 = if selected then UiKit.Accent else UiKit.Card,
			TextColor3 = if selected then Color3.fromRGB(40, 30, 20) else Color3.new(1, 1, 1),
			Text = info.Name,
			TextSize = 17,
			LayoutOrder = i,
			Parent = tabRow,
		})
		tab.MouseButton1Click:Connect(function()
			currentPage[currentSlot] = i
			refresh()
		end)
		table.insert(tabButtons, tab)
	end
end

---------------------------------------------------------------- Refresh

refresh = function()
	-- The slot buttons show what's equipped
	for slot, entry in slotButtons do
		local name = equipped(slot)
		local number = perkNumber(slot)
		if number then
			local perk = name and Perks.List[name]
			if entry.Icon then
				entry.Icon.Text = if perk then perk.Icon else ""
			end
			local rarity = if perk and name then perkRarity(name) else 1
			entry.Name.TextColor3 = if rarity > 1 then Perks.RarityColors[rarity] else Color3.new(1, 1, 1)
		else
			local rarity = if name and not abilityNumber(slot) then math.max(ownedRarity(name), 1) else 1
			local shown = if name then name .. "#" .. rarity else nil
			if entry.View and shown ~= entry.Shown and panel.Visible then
				entry.Shown = shown
				WeaponPicture.show(entry.View, name, rarity)
			end
		end
		entry.Name.Text = name or "Nothing"
		local selected = slot == currentSlot
		entry.Button.BackgroundColor3 = if selected then Color3.fromRGB(85, 74, 96) else UiKit.Card
		entry.Stroke.Color = if selected then UiKit.Accent else SLOT_STROKE
		entry.Stroke.Thickness = if selected then 3 else 2
	end
	if not panel.Visible then
		return
	end
	rebuildTabs()
	clearOptions()
	local number = perkNumber(currentSlot)
	if number then
		for i, name in Perks.sortedNames() do
			makePerkOption(name, i, number)
		end
		return
	end
	-- Open the page of whatever is equipped the first time
	if not currentPage[currentSlot] then
		local name = equipped(currentSlot)
		currentPage[currentSlot] = if name then WeaponConfig.pageOf(name) else 1
	end
	for i, name in WeaponConfig.namesOnPage(weaponSlotOf(currentSlot), currentPage[currentSlot]) do
		makeWeaponOption(name, i, abilityNumber(currentSlot))
	end
end

---------------------------------------------------------------- Opening and closing

-- Only in the lobby
local function inLobby(): boolean
	return ReplicatedStorage:GetAttribute("RoundState") == "Intermission" or player:GetAttribute("InLobby") == true
end

local function fitToScreen()
	local camera = workspace.CurrentCamera
	if camera then
		local size = camera.ViewportSize
		panelScale.Scale = math.min(1, (size.X - 20) / 900, (size.Y - 20) / 560)
	end
end

local function setOpen(open: boolean)
	panel.Visible = open and inLobby()
	if not panel.Visible then
		renameBox.Visible = false
	end
	if panel.Visible then
		fitToScreen()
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
-- The lockers in the lobby have a "Change loadout" prompt (see server/Lobby)
ProximityPromptService.PromptTriggered:Connect(function(prompt: ProximityPrompt)
	if prompt:GetAttribute("Opens") == "Loadout" then
		setOpen(true)
	end
end)
local NUMBER_KEYS = {
	[Enum.KeyCode.One] = 1,
	[Enum.KeyCode.Two] = 2,
	[Enum.KeyCode.Three] = 3,
	[Enum.KeyCode.Four] = 4,
	[Enum.KeyCode.Five] = 5,
}
UserInputService.InputBegan:Connect(function(input, gameProcessed)
	if gameProcessed then
		return
	end
	if input.KeyCode == Enum.KeyCode.L then
		setOpen(not panel.Visible)
	elseif panel.Visible and NUMBER_KEYS[input.KeyCode] and NUMBER_KEYS[input.KeyCode] <= PresetData.Count then
		switchPreset(NUMBER_KEYS[input.KeyCode]) -- 1-5 switch presets while it's open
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
