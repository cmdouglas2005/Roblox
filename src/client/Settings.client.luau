-- Settings: pick your crosshair style and color. Open it with the SETTINGS
-- button in the lobby. Your choices are saved (DataService) and show up as
-- player attributes Setting_Crosshair and Setting_CrosshairColor, which the
-- crosshair (Crosshair.client.luau) reads.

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
	Size = UDim2.fromOffset(600, 420),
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

local function heading(text: string, y: number)
	UiKit.text({
		Size = UDim2.fromOffset(360, 26),
		Position = UDim2.fromOffset(16, y),
		TextSize = 20,
		TextXAlignment = Enum.TextXAlignment.Left,
		Text = text,
		Parent = panel,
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

heading("CROSSHAIR", 58)
local styleRow = UiKit.frame({
	Size = UDim2.fromOffset(568, 104),
	Position = UDim2.fromOffset(16, 88),
	BackgroundTransparency = 1,
	Parent = panel,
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

heading("COLOR", 204)
local colorRow = UiKit.frame({
	Size = UDim2.fromOffset(568, 48),
	Position = UDim2.fromOffset(16, 234),
	BackgroundTransparency = 1,
	Parent = panel,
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

heading("PREVIEW", 294)
local bigBox = previewBox(panel, UDim2.fromOffset(568, 84), UDim2.fromOffset(16, 322))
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
end

---------------------------------------------------------------- Opening and closing

local function inLobby(): boolean
	return ReplicatedStorage:GetAttribute("RoundState") == "Intermission" or player:GetAttribute("InLobby") == true
end

local function setOpen(open: boolean)
	panel.Visible = open and inLobby()
	if panel.Visible then
		refresh()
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
player:GetAttributeChangedSignal("Setting_Crosshair"):Connect(refresh)
player:GetAttributeChangedSignal("Setting_CrosshairColor"):Connect(refresh)
refresh()
