-- EmoteMenu: press G (or the EMOTES button) to pick an emote. The server
-- plays it on your character so everyone sees it (see Server.Emotes).
-- Moving, jumping or shooting stops it. The list is Shared.EmoteList.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local UiKit = require(script.Parent:WaitForChild("UiKit"))
local EmoteList = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("EmoteList"))
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local playEmote = remotes:WaitForChild("PlayEmote") :: RemoteEvent

local player = Players.LocalPlayer

local CARD = 120 -- emote card size in pixels
local GAP = 12

local gui = Instance.new("ScreenGui")
gui.Name = "EmoteMenu"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 6
gui.Parent = player:WaitForChild("PlayerGui")

local count = #EmoteList
local panelWidth = count * CARD + (count - 1) * GAP + 28
local panel = UiKit.frame({
	Name = "Panel",
	Size = UDim2.fromOffset(panelWidth, CARD + 120),
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.55),
	BackgroundTransparency = 0.08,
	Visible = false,
	Parent = gui,
})
UiKit.corner(panel, 14)
UiKit.stroke(panel, UiKit.Accent, 3)
local sizeLimit = Instance.new("UISizeConstraint")
sizeLimit.MinSize = Vector2.new(300, 200)
sizeLimit.Parent = panel
UiKit.freeMouse(panel) -- frees the mouse from first person while it's open

UiKit.text({
	Size = UDim2.new(1, -70, 0, 40),
	Position = UDim2.fromOffset(14, 6),
	TextSize = 28,
	TextXAlignment = Enum.TextXAlignment.Left,
	TextColor3 = UiKit.Accent,
	Text = "EMOTES",
	Parent = panel,
})
local closeButton = UiKit.button({
	Name = "Close",
	Size = UDim2.fromOffset(38, 38),
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -12, 0, 8),
	BackgroundColor3 = UiKit.Bad,
	Text = "X",
	TextSize = 22,
	Parent = panel,
})

local row = UiKit.frame({
	Name = "Cards",
	Size = UDim2.new(1, -28, 0, CARD),
	Position = UDim2.fromOffset(14, 52),
	BackgroundTransparency = 1,
	Parent = panel,
})
local layout = Instance.new("UIListLayout")
layout.FillDirection = Enum.FillDirection.Horizontal
layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
layout.Padding = UDim.new(0, GAP)
layout.SortOrder = Enum.SortOrder.LayoutOrder
layout.Parent = row

UiKit.text({
	Size = UDim2.new(1, -20, 0, 20),
	AnchorPoint = Vector2.new(0, 1),
	Position = UDim2.new(0, 10, 1, -12),
	TextSize = 14,
	TextTransparency = 0.3,
	Text = "G: open / close   Move, jump or shoot to stop",
	Parent = panel,
})

local function setOpen(open: boolean)
	panel.Visible = open
end

for index, emote in EmoteList do
	local card = UiKit.button({
		Name = emote.Id,
		LayoutOrder = index,
		Size = UDim2.fromOffset(CARD, CARD),
		BackgroundColor3 = UiKit.Card,
		Text = "",
		Parent = row,
	})
	UiKit.stroke(card, Color3.fromRGB(80, 70, 90), 2)
	UiKit.text({
		Size = UDim2.new(1, 0, 0, 64),
		Position = UDim2.fromOffset(0, 10),
		TextSize = 48,
		Text = emote.Icon,
		Parent = card,
	})
	UiKit.text({
		Size = UDim2.new(1, -10, 0, 34),
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -8),
		TextSize = 18,
		TextWrapped = true,
		Text = emote.Label,
		Parent = card,
	})
	card.MouseButton1Click:Connect(function()
		playEmote:FireServer(emote.Id)
		setOpen(false)
	end)
end

-- Small button on the left edge so touch and mouse players can open it too.
-- It sits just under the key list that shows for a few seconds after you
-- join (Hud), so the two don't overlap.
local openButton = UiKit.button({
	Name = "OpenEmotes",
	Size = UDim2.fromOffset(110, 36),
	AnchorPoint = Vector2.new(0, 0.5),
	Position = UDim2.new(0, 20, 0.5, 102),
	Text = "EMOTES (G)",
	TextSize = 16,
	TextColor3 = Color3.fromRGB(40, 30, 20),
	Parent = gui,
})

closeButton.MouseButton1Click:Connect(function()
	setOpen(false)
end)
openButton.MouseButton1Click:Connect(function()
	setOpen(not panel.Visible)
end)
UserInputService.InputBegan:Connect(function(input, gameProcessed)
	if gameProcessed or UserInputService:GetFocusedTextBox() then
		return
	end
	if input.KeyCode == Enum.KeyCode.G then
		setOpen(not panel.Visible)
	end
end)

-- Respawning closes the menu
player.CharacterAdded:Connect(function()
	setOpen(false)
end)
