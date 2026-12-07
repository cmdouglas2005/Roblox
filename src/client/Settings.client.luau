-- Settings: open it with the SETTINGS button in the lobby. Three pages:
--   CROSSHAIR  your crosshair style and color
--   COMFORT    screen shake (Full, Low, Off) and flashes (Full, Reduced)
--   CONTROLS   every key in the game
-- Your choices are saved (DataService) and show up as player attributes
-- like Setting_Crosshair, which the crosshair (Crosshair.client.luau) and
-- the effects (Prefs.luau) read.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local UiKit = require(script.Parent:WaitForChild("UiKit"))
local CrosshairWidget = require(script.Parent:WaitForChild("CrosshairWidget"))
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Crosshairs = require(Shared:WaitForChild("Crosshairs"))
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local changeSetting = remotes:WaitForChild("ChangeSetting") :: RemoteEvent

local player = Players.LocalPlayer

local gui = Instance.new("ScreenGui")
gui.Name = "Settings"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 11
gui.Parent = player:WaitForChild("PlayerGui")

-- Button to open it (top left, under the Loadout button)
local openButton = UiKit.button({
	Size = UDim2.fromOffset(130, 40),
	Position = UDim2.fromOffset(20, 160),
	Text = "SETTINGS",
	TextSize = 19,
	TextColor3 = Color3.fromRGB(40, 30, 20),
	Parent = gui,
})

local panel = UiKit.frame({
	Size = UDim2.fromOffset(600, 462),
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Visible = false,
	Parent = gui,
})
UiKit.corner(panel, 14)
UiKit.stroke(panel, UiKit.Accent, 3)
UiKit.freeMouse(panel) -- frees the mouse from first person while it's open

UiKit.text({
	Size = UDim2.fromOffset(300, 44),
	Position = UDim2.fromOffset(16, 8),
	TextSize = 32,
	TextColor3 = UiKit.Accent,
	TextXAlignment = Enum.TextXAlignment.Left,
	Text = "SETTINGS",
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

local panelScale = Instance.new("UIScale") -- shrinks it on small screens
panelScale.Parent = panel

-- Pages, with a tab for each along the top
local PAGE_NAMES = { "CROSSHAIR", "COMFORT", "CONTROLS" }
local pages: { [string]: Frame } = {}
local tabs: { [string]: { Button: TextButton, Stroke: UIStroke } } = {}
local currentPage = "CROSSHAIR"
for i, name in PAGE_NAMES do
	pages[name] = UiKit.frame({
		Size = UDim2.fromOffset(568, 352),
		Position = UDim2.fromOffset(16, 100),
		BackgroundTransparency = 1,
		Visible = name == currentPage,
		Parent = panel,
	})
	local tab = UiKit.button({
		Size = UDim2.fromOffset(150, 34),
		Position = UDim2.fromOffset(16 + (i - 1) * 158, 56),
		BackgroundColor3 = UiKit.Card,
		Text = name,
		TextSize = 17,
		Parent = panel,
	})
	tabs[name] = { Button = tab, Stroke = UiKit.stroke(tab, Color3.fromRGB(80, 70, 90), 2) }
end
local function showPage(name: string)
	currentPage = name
	for pageName, page in pages do
		page.Visible = pageName == name
		local tab = tabs[pageName]
		tab.Stroke.Color = if pageName == name then UiKit.Accent else Color3.fromRGB(80, 70, 90)
		tab.Stroke.Thickness = if pageName == name then 3 else 2
		tab.Button.TextColor3 = if pageName == name then UiKit.Accent else Color3.new(1, 1, 1)
	end
end
for name, tab in tabs do
	tab.Button.MouseButton1Click:Connect(function()
		showPage(name)
	end)
end
showPage(currentPage)

local function heading(parent: GuiObject, text: string, y: number)
	UiKit.text({
		Size = UDim2.fromOffset(400, 26),
		Position = UDim2.fromOffset(0, y),
		TextSize = 20,
		TextXAlignment = Enum.TextXAlignment.Left,
		Text = text,
		Parent = parent,
	})
end

local function current(key: string): string
	local value = player:GetAttribute("Setting_" .. key)
	return if typeof(value) == "string" then value else Crosshairs.Settings[key].Default
end

-- A dark box to show a crosshair in
local function previewBox(parent: GuiObject, size: UDim2, position: UDim2): Frame
	local frame = UiKit.frame({
		Size = size,
		Position = position,
		BackgroundColor3 = Color3.fromRGB(70, 90, 110),
		Parent = parent,
	})
	UiKit.corner(frame, 8)
	frame.ClipsDescendants = true
	return frame
end

---------------------------------------------------------------- Crosshair styles

local crosshairPage = pages.CROSSHAIR
heading(crosshairPage, "STYLE", 0)
local styleRow = UiKit.frame({
	Size = UDim2.fromOffset(568, 104),
	Position = UDim2.fromOffset(0, 30),
	BackgroundTransparency = 1,
	Parent = crosshairPage,
})
local styleLayout = Instance.new("UIListLayout")
styleLayout.FillDirection = Enum.FillDirection.Horizontal
styleLayout.Padding = UDim.new(0, 6)
styleLayout.SortOrder = Enum.SortOrder.LayoutOrder
styleLayout.Parent = styleRow

type Choice = { Button: TextButton, Stroke: UIStroke, Widget: CrosshairWidget.Widget?, Style: string }
local styleButtons: { [string]: Choice } = {}
for order, choice in Crosshairs.Choices do
	local button = UiKit.button({
		Size = UDim2.fromOffset(76, 104),
		BackgroundColor3 = UiKit.Card,
		Text = "",
		LayoutOrder = order,
		Parent = styleRow,
	})
	local stroke = UiKit.stroke(button, Color3.fromRGB(80, 70, 90), 2)
	local box = previewBox(button, UDim2.fromOffset(64, 56), UDim2.fromOffset(6, 6))
	local widget = if choice ~= "Weapon" then CrosshairWidget.new(box) else nil
	if choice == "Weapon" then
		UiKit.text({
			Size = UDim2.fromScale(1, 1),
			TextSize = 14,
			TextWrapped = true,
			Text = "Changes with your weapon",
			Parent = box,
		})
	end
	UiKit.text({
		Size = UDim2.new(1, -6, 0, 36),
		Position = UDim2.fromOffset(3, 64),
		TextSize = 14,
		TextWrapped = true,
		Text = Crosshairs.ChoiceNames[choice] or choice,
		Parent = button,
	})
	button.MouseButton1Click:Connect(function()
		changeSetting:FireServer("Crosshair", choice)
	end)
	styleButtons[choice] = { Button = button, Stroke = stroke, Widget = widget, Style = choice }
end

---------------------------------------------------------------- Colors

heading(crosshairPage, "COLOR", 146)
local colorRow = UiKit.frame({
	Size = UDim2.fromOffset(568, 48),
	Position = UDim2.fromOffset(0, 176),
	BackgroundTransparency = 1,
	Parent = crosshairPage,
})
local colorLayout = Instance.new("UIListLayout")
colorLayout.FillDirection = Enum.FillDirection.Horizontal
colorLayout.Padding = UDim.new(0, 10)
colorLayout.SortOrder = Enum.SortOrder.LayoutOrder
colorLayout.Parent = colorRow

local colorButtons: { [string]: { Button: TextButton, Stroke: UIStroke } } = {}
for order, color in Crosshairs.Colors do
	local button = UiKit.button({
		Size = UDim2.fromOffset(80, 44),
		BackgroundColor3 = color.Color,
		Text = color.Name,
		TextSize = 15,
		TextColor3 = Color3.fromRGB(30, 25, 30),
		LayoutOrder = order,
		Parent = colorRow,
	})
	local stroke = UiKit.stroke(button, Color3.fromRGB(80, 70, 90), 2)
	button.MouseButton1Click:Connect(function()
		changeSetting:FireServer("CrosshairColor", color.Name)
	end)
	colorButtons[color.Name] = { Button = button, Stroke = stroke }
end

---------------------------------------------------------------- Big preview

heading(crosshairPage, "PREVIEW", 236)
local bigBox = previewBox(crosshairPage, UDim2.fromOffset(568, 84), UDim2.fromOffset(0, 264))
local examples: { { Label: string, Class: string, Widget: CrosshairWidget.Widget } } = {}
for i, example in { { "Rifle", "Assault Rifle" }, { "Shotgun", "Shotgun" }, { "Pistol", "Pistol" }, { "Rocket", "Rocket Launcher" } } do
	local slot = UiKit.frame({
		Size = UDim2.new(0.25, 0, 1, 0),
		Position = UDim2.fromScale((i - 1) * 0.25, 0),
		BackgroundTransparency = 1,
		Parent = bigBox,
	})
	UiKit.text({
		Size = UDim2.new(1, 0, 0, 18),
		Position = UDim2.new(0, 0, 1, -20),
		TextSize = 14,
		TextTransparency = 0.2,
		Text = example[1],
		Parent = slot,
	})
	local holder = UiKit.frame({
		Size = UDim2.new(1, 0, 1, -18),
		BackgroundTransparency = 1,
		Parent = slot,
	})
	table.insert(examples, { Label = example[1], Class = example[2], Widget = CrosshairWidget.new(holder) })
end

---------------------------------------------------------------- Comfort: screen shake and flashes

local comfortPage = pages.COMFORT
type Option = { Button: TextButton, Stroke: UIStroke, Key: string, Value: string }
local options: { Option } = {}

local function optionRow(key: string, title: string, about: string, choices: { string }, y: number)
	heading(comfortPage, title, y)
	UiKit.text({
		Size = UDim2.fromOffset(568, 20),
		Position = UDim2.fromOffset(0, y + 26),
		TextSize = 15,
		TextTransparency = 0.25,
		TextXAlignment = Enum.TextXAlignment.Left,
		Text = about,
		Parent = comfortPage,
	})
	for i, value in choices do
		local button = UiKit.button({
			Size = UDim2.fromOffset(130, 44),
			Position = UDim2.fromOffset((i - 1) * 140, y + 54),
			BackgroundColor3 = UiKit.Card,
			Text = string.upper(value),
			TextSize = 18,
			Parent = comfortPage,
		})
		local stroke = UiKit.stroke(button, Color3.fromRGB(80, 70, 90), 2)
		button.MouseButton1Click:Connect(function()
			changeSetting:FireServer(key, value)
		end)
		table.insert(options, { Button = button, Stroke = stroke, Key = key, Value = value })
	end
end
optionRow("ScreenShake", "SCREEN SHAKE", "Explosions shaking the screen, and the zoom punch when you dash or slide", Crosshairs.ShakeChoices, 0)
optionRow("Flashes", "FLASHES", "Explosions, muzzle flashes, and the red edges when you get hit", Crosshairs.FlashChoices, 124)

---------------------------------------------------------------- Controls: every key

local controlsPage = pages.CONTROLS
local CONTROLS = {
	{ "Click", "Fire" },
	{ "Right-click", "Aim down sights" },
	{ "R", "Reload" },
	{ "1, 2, 3 or scroll", "Switch weapons" },
	{ "F", "Quick melee" },
	{ "Q, E, X", "Your three abilities" },
	{ "H / G", "Sugar packet (heal) / Emote menu" },
	{ "C or Ctrl", "Tap: crouch (slide when running). Hold: lie down" },
	{ "Space", "Jump (in the air: double jump, with Jumping Beans)" },
	{ "Shift", "Dash (with the Hot Sauce perk)" },
	{ "Tab (hold)", "Scoreboard" },
	{ "B / L", "Store / Loadout (in the lobby)" },
	{ "1-5", "Switch loadout presets (Loadout open, in the lobby)" },
	{ "V / P", "Vote menu / Play (in the lobby)" },
	{ "E (lobby)", "Restaurants open the Store, lockers the Loadout" },
}
local list = Instance.new("UIListLayout")
list.Padding = UDim.new(0, 2)
list.SortOrder = Enum.SortOrder.LayoutOrder
list.Parent = controlsPage
for order, row in CONTROLS do
	local line = UiKit.frame({
		Size = UDim2.new(1, 0, 0, 21),
		BackgroundTransparency = 1,
		LayoutOrder = order,
		Parent = controlsPage,
	})
	UiKit.text({
		Size = UDim2.fromOffset(170, 21),
		TextSize = 17,
		TextColor3 = UiKit.Accent,
		TextXAlignment = Enum.TextXAlignment.Left,
		Text = row[1],
		Parent = line,
	})
	UiKit.text({
		Size = UDim2.new(1, -176, 1, 0),
		Position = UDim2.fromOffset(176, 0),
		TextSize = 16,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Text = row[2],
		Parent = line,
	})
end

local function refresh()
	local style = current("Crosshair")
	local colorName = current("CrosshairColor")
	local color = Crosshairs.colorFor(colorName)
	for name, entry in styleButtons do
		local selected = name == style
		entry.Stroke.Color = if selected then UiKit.Accent else Color3.fromRGB(80, 70, 90)
		entry.Stroke.Thickness = if selected then 4 else 2
		if entry.Widget then
			entry.Widget.draw(entry.Style, color, 7, false)
		end
	end
	for name, entry in colorButtons do
		local selected = name == colorName
		entry.Stroke.Color = if selected then Color3.new(1, 1, 1) else Color3.fromRGB(80, 70, 90)
		entry.Stroke.Thickness = if selected then 4 else 2
	end
	for _, example in examples do
		local stats = { Kind = "hitscan", Class = example.Class }
		example.Widget.draw(Crosshairs.styleFor(stats, style), color, 9, false)
	end
	for _, option in options do
		local selected = current(option.Key) == option.Value
		option.Stroke.Color = if selected then UiKit.Accent else Color3.fromRGB(80, 70, 90)
		option.Stroke.Thickness = if selected then 4 else 2
		option.Button.TextColor3 = if selected then UiKit.Accent else Color3.new(1, 1, 1)
	end
end

---------------------------------------------------------------- Opening and closing

local function inLobby(): boolean
	return ReplicatedStorage:GetAttribute("RoundState") == "Intermission" or player:GetAttribute("InLobby") == true
end

local function setOpen(open: boolean)
	panel.Visible = open and inLobby()
	if panel.Visible then
		refresh()
		local camera = workspace.CurrentCamera
		if camera then
			panelScale.Scale = math.clamp((camera.ViewportSize.Y - 30) / panel.Size.Y.Offset, 0.5, 1)
		end
	end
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
for key in Crosshairs.Settings do
	player:GetAttributeChangedSignal("Setting_" .. key):Connect(refresh)
end
refresh()
