-- Store: buy food weapons, upgrade their rarity, and equip them.
-- Open it with the Store button, the B key, or by walking up to a
-- restaurant in the lobby and pressing E, while you're in the lobby
-- (between matches, or after going back to the lobby when you're eaten).
-- Weapons are sorted into tabs (Primary, Secondary, Melee) and pages
-- (Assault Rifles, SMGs, ...). Each page has a free starter.
-- Changes apply on your next life. Abilities and perks are free: pick them
-- in the Loadout menu (L).

local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local UiKit = require(script.Parent:WaitForChild("UiKit"))
local WeaponPicture = require(script.Parent:WaitForChild("WeaponPicture"))
local Shared = ReplicatedStorage:WaitForChild("Shared")
local WeaponConfig = require(Shared:WaitForChild("WeaponConfig"))
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local storeAction = remotes:WaitForChild("StoreAction") :: RemoteFunction

local player = Players.LocalPlayer
local CURRENCY = GameConfig.CurrencyName

local gui = Instance.new("ScreenGui")
gui.Name = "Store"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 10
gui.Parent = player:WaitForChild("PlayerGui")

-- Button to open the store (top left, under the Roblox menu buttons)
local openButton = UiKit.button({
	Size = UDim2.fromOffset(130, 40),
	Position = UDim2.fromOffset(20, 64),
	Text = "STORE (B)",
	TextSize = 20,
	TextColor3 = Color3.fromRGB(40, 30, 20),
	Parent = gui,
})

local panel = UiKit.frame({
	Size = UDim2.fromOffset(840, 560),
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
	Size = UDim2.fromOffset(300, 44),
	Position = UDim2.fromOffset(16, 8),
	TextSize = 32,
	TextColor3 = UiKit.Accent,
	TextXAlignment = Enum.TextXAlignment.Left,
	Text = "FOOD COURT STORE",
	Parent = panel,
})
local coinsLabel = UiKit.text({
	Size = UDim2.fromOffset(260, 44),
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -70, 0, 8),
	TextSize = 24,
	TextXAlignment = Enum.TextXAlignment.Right,
	Text = "",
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
	TextSize = 18,
	TextXAlignment = Enum.TextXAlignment.Left,
	Text = "Buy a weapon, then Equip it. Upgrades make it hit harder and hold more ammo. Abilities and perks are in your Loadout (L).",
	Parent = panel,
})

-- Tabs for each loadout slot
local tabs = UiKit.frame({
	Size = UDim2.new(1, -32, 0, 40),
	Position = UDim2.fromOffset(16, 58),
	BackgroundTransparency = 1,
	Parent = panel,
})
local tabLayout = Instance.new("UIListLayout")
tabLayout.FillDirection = Enum.FillDirection.Horizontal
tabLayout.Padding = UDim.new(0, 8)
tabLayout.Parent = tabs

-- Pages inside each tab (Assault Rifles, SMGs, ...)
local pageTabs = UiKit.frame({
	Size = UDim2.new(1, -32, 0, 30),
	Position = UDim2.fromOffset(16, 104),
	BackgroundTransparency = 1,
	Parent = panel,
})
local pageLayout = Instance.new("UIListLayout")
pageLayout.FillDirection = Enum.FillDirection.Horizontal
pageLayout.Padding = UDim.new(0, 6)
pageLayout.SortOrder = Enum.SortOrder.LayoutOrder
pageLayout.Parent = pageTabs

local list = Instance.new("ScrollingFrame")
list.Size = UDim2.new(1, -32, 1, -186)
list.Position = UDim2.fromOffset(16, 142)
list.BackgroundTransparency = 1
list.BorderSizePixel = 0
list.ScrollBarThickness = 8
list.AutomaticCanvasSize = Enum.AutomaticSize.Y
list.CanvasSize = UDim2.new()
list.Parent = panel
local listLayout = Instance.new("UIListLayout")
listLayout.Padding = UDim.new(0, 8)
listLayout.SortOrder = Enum.SortOrder.LayoutOrder
listLayout.Parent = list

local currentSlot = "Primary"
local currentPage: { [string]: number } = {} -- page shown in each tab
local tabButtons: { [string]: TextButton } = {}
local pageButtons: { TextButton } = {}

local function coins(): number
	local leaderstats = player:FindFirstChild("leaderstats")
	local value = leaderstats and leaderstats:FindFirstChild(CURRENCY)
	return if value and value:IsA("IntValue") then value.Value else 0
end

local function ownedRarity(name: string): number
	return player:GetAttribute("Rarity_" .. WeaponConfig.attributeName(name)) or 0
end

local function statLine(stats): string
	local parts = {}
	if stats.Kind == "hitscan" then
		local perShot = math.floor(stats.Damage + 0.5)
		table.insert(parts, "Damage " .. (if stats.Pellets then perShot .. " x" .. stats.Pellets else tostring(perShot)))
		table.insert(parts, string.format("Fire rate %.1f/s", 1 / stats.Cooldown * (stats.Burst or 1)))
	elseif stats.Kind == "thrown" then
		table.insert(parts, "Damage " .. math.floor(stats.Damage + 0.5))
		table.insert(parts, string.format("Throws %.1f/s", 1 / stats.Cooldown))
	elseif stats.Kind == "projectile" then
		table.insert(parts, "Damage " .. math.floor(stats.Damage + 0.5))
		table.insert(parts, "Splash " .. math.floor(stats.Radius) .. " studs")
	elseif stats.Kind == "melee" then
		table.insert(parts, "Damage " .. math.floor(stats.Damage + 0.5))
		table.insert(parts, string.format("Swing %.1f/s", 1 / stats.Cooldown))
	elseif stats.Kind == "trap" then
		table.insert(parts, "Damage " .. math.floor(stats.Damage + 0.5))
	end
	if stats.MagSize then
		table.insert(parts, "Mag " .. stats.MagSize)
	end
	if stats.Effect then
		table.insert(parts, "Effect: " .. stats.Effect.Type)
	end
	return table.concat(parts, "   ")
end

local busy = false
local function doAction(action: string, name: string)
	if busy then
		return
	end
	busy = true
	local ok, result, message = pcall(function()
		return storeAction:InvokeServer(action, name)
	end)
	busy = false
	if ok then
		messageLabel.Text = message or ""
		messageLabel.TextColor3 = if result then UiKit.Good else UiKit.Bad
	else
		messageLabel.Text = "The store didn't answer. Try again."
		messageLabel.TextColor3 = UiKit.Bad
	end
end

local refresh -- defined below

local function makeCard(name: string, order: number)
	local weapon = WeaponConfig.Weapons[name]
	local owned = ownedRarity(name)
	local stats = WeaponConfig.getStats(name, math.max(owned, 1))
	local faction = WeaponConfig.Factions[weapon.Faction] or { Specialty = "", Color = Color3.new(1, 1, 1) }
	local equipped = player:GetAttribute("Loadout_" .. weapon.Slot) == name

	local card = UiKit.frame({
		Size = UDim2.new(1, -12, 0, 92),
		BackgroundColor3 = UiKit.Card,
		LayoutOrder = order,
		Parent = list,
	})
	UiKit.corner(card, 10)
	UiKit.stroke(card, if equipped then UiKit.Good else (if owned > 0 then stats.RarityColor else Color3.fromRGB(80, 70, 90)), if equipped then 3 else 2)

	-- A 3D picture of the food
	local view = Instance.new("ViewportFrame")
	view.Size = UDim2.fromOffset(76, 76)
	view.Position = UDim2.fromOffset(6, 8)
	WeaponPicture.setup(view)
	view.Parent = card
	WeaponPicture.show(view, name, math.max(owned, 1), 1.1)

	UiKit.text({
		Size = UDim2.fromOffset(330, 28),
		Position = UDim2.fromOffset(88, 6),
		TextSize = 22,
		TextXAlignment = Enum.TextXAlignment.Left,
		Text = name .. (if owned > 0 then "  ·  " .. stats.RarityName else "") .. (if (weapon.Price or 0) == 0 then "  ·  FREE STARTER" else ""),
		TextColor3 = if owned > 0 then stats.RarityColor else Color3.new(1, 1, 1),
		Parent = card,
	})
	UiKit.text({
		Size = UDim2.fromOffset(470, 18),
		Position = UDim2.fromOffset(88, 32),
		TextSize = 15,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = faction.Color:Lerp(Color3.new(1, 1, 1), 0.4),
		Text = weapon.Class .. "  ·  " .. weapon.Faction .. " (" .. faction.Specialty .. ")",
		Parent = card,
	})
	UiKit.text({
		Size = UDim2.fromOffset(470, 18),
		Position = UDim2.fromOffset(88, 50),
		TextSize = 14,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTransparency = 0.2,
		Text = weapon.Description,
		Parent = card,
	})
	UiKit.text({
		Size = UDim2.fromOffset(470, 18),
		Position = UDim2.fromOffset(88, 68),
		TextSize = 14,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = UiKit.Accent,
		Text = statLine(stats),
		Parent = card,
	})

	-- Buttons on the right
	local function sideButton(text: string, color: Color3, y: number, onClick: () -> ())
		local button = UiKit.button({
			Size = UDim2.fromOffset(170, 34),
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -12, 0, y),
			BackgroundColor3 = color,
			Text = text,
			TextSize = 16,
			Parent = card,
		})
		button.MouseButton1Click:Connect(function()
			onClick()
			refresh()
		end)
	end

	if owned == 0 then
		sideButton("Buy  " .. weapon.Price .. " " .. CURRENCY, if coins() >= weapon.Price then UiKit.Good else Color3.fromRGB(90, 90, 90), 29, function()
			doAction("Buy", name)
		end)
	else
		if equipped then
			sideButton("Equipped", Color3.fromRGB(70, 110, 70), 8, function() end)
		else
			sideButton("Equip", UiKit.Good, 8, function()
				doAction("Equip", name)
			end)
		end
		local nextRarity = WeaponConfig.Rarities[owned + 1]
		if nextRarity then
			sideButton("To " .. nextRarity.Name .. "  " .. nextRarity.Price, if coins() >= nextRarity.Price then nextRarity.Color:Lerp(Color3.new(0, 0, 0), 0.25) else Color3.fromRGB(90, 90, 90), 48, function()
				doAction("Upgrade", name)
			end)
		else
			sideButton("MAX (Mythic)", WeaponConfig.Rarities[#WeaponConfig.Rarities].Color:Lerp(Color3.new(0, 0, 0), 0.3), 48, function() end)
		end
	end
end

-- The page buttons for the tab that's open
local function rebuildPages()
	for _, button in pageButtons do
		button:Destroy()
	end
	table.clear(pageButtons)
	local pages = WeaponConfig.Pages[currentSlot]
	if not pages or #pages < 2 then
		return
	end
	for i, info in pages do
		local selected = i == (currentPage[currentSlot] or 1)
		local button = UiKit.button({
			Size = UDim2.fromOffset(math.max(96, #info.Name * 10 + 24), 30),
			BackgroundColor3 = if selected then UiKit.Accent:Lerp(Color3.new(1, 1, 1), 0.2) else Color3.fromRGB(70, 62, 78),
			TextColor3 = if selected then Color3.fromRGB(40, 30, 20) else Color3.new(1, 1, 1),
			Text = info.Name,
			TextSize = 16,
			LayoutOrder = i,
			Parent = pageTabs,
		})
		button.MouseButton1Click:Connect(function()
			currentPage[currentSlot] = i
			refresh()
		end)
		table.insert(pageButtons, button)
	end
end

refresh = function()
	coinsLabel.Text = coins() .. " " .. CURRENCY
	for slot, button in tabButtons do
		button.BackgroundColor3 = if slot == currentSlot then UiKit.Accent else UiKit.Card
		button.TextColor3 = if slot == currentSlot then Color3.fromRGB(40, 30, 20) else Color3.new(1, 1, 1)
	end
	if not panel.Visible then
		return
	end
	rebuildPages()
	for _, child in list:GetChildren() do
		if child:IsA("Frame") then
			child:Destroy()
		end
	end
	for i, name in WeaponConfig.namesOnPage(currentSlot, currentPage[currentSlot] or 1) do
		makeCard(name, i)
	end
end

for _, slot in WeaponConfig.StoreSlots do
	local button = UiKit.button({
		Size = UDim2.fromOffset(150, 36),
		BackgroundColor3 = UiKit.Card,
		Text = slot,
		TextSize = 18,
		Parent = tabs,
	})
	tabButtons[slot] = button
	button.MouseButton1Click:Connect(function()
		currentSlot = slot
		refresh()
	end)
end

-- The store only opens in the lobby (between matches, or after going back
-- to the lobby during a match)
local function inLobby(): boolean
	return ReplicatedStorage:GetAttribute("RoundState") == "Intermission" or player:GetAttribute("InLobby") == true
end

local toast = UiKit.text({
	Size = UDim2.fromOffset(420, 34),
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.42),
	TextSize = 24,
	TextColor3 = UiKit.Accent,
	TextStrokeTransparency = 0.2,
	Text = "The store opens in the lobby",
	Visible = false,
	Parent = gui,
})
local toastToken = 0
local function showToast()
	toastToken += 1
	local token = toastToken
	toast.Visible = true
	task.delay(1.8, function()
		if toastToken == token then
			toast.Visible = false
		end
	end)
end

local function setOpen(open: boolean)
	if open and not inLobby() then
		showToast()
		open = false
	end
	panel.Visible = open
	if open then
		local camera = workspace.CurrentCamera
		if camera then
			local size = camera.ViewportSize
			panelScale.Scale = math.min(1, (size.X - 20) / 840, (size.Y - 20) / 560)
		end
	end
	refresh()
end

local function onRoundState()
	openButton.Visible = inLobby()
	if not inLobby() and panel.Visible then
		setOpen(false)
	end
end
ReplicatedStorage:GetAttributeChangedSignal("RoundState"):Connect(onRoundState)
player:GetAttributeChangedSignal("InLobby"):Connect(onRoundState)
onRoundState()

openButton.MouseButton1Click:Connect(function()
	setOpen(not panel.Visible)
end)
closeButton.MouseButton1Click:Connect(function()
	setOpen(false)
end)
-- The restaurants in the lobby have a "Shop for weapons" prompt (see server/Lobby)
ProximityPromptService.PromptTriggered:Connect(function(prompt: ProximityPrompt)
	if prompt:GetAttribute("Opens") == "Store" then
		setOpen(true)
	end
end)
UserInputService.InputBegan:Connect(function(input, gameProcessed)
	if not gameProcessed and input.KeyCode == Enum.KeyCode.B then
		setOpen(not panel.Visible)
	end
end)

-- Keep it up to date when coins or owned weapons change
player.AttributeChanged:Connect(function()
	refresh()
end)
task.spawn(function()
	local leaderstats = player:WaitForChild("leaderstats")
	local value = leaderstats:WaitForChild(CURRENCY) :: IntValue
	value.Changed:Connect(function()
		refresh()
	end)
	refresh()
end)
refresh()
