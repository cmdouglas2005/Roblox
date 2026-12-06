-- VoteMenu: the pop-up menu in the lobby where you vote for the next map
-- and game mode. It opens by itself between matches. Press V to hide it.

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local UiKit = require(script.Parent:WaitForChild("UiKit"))
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local castVote = remotes:WaitForChild("CastVote") :: RemoteEvent

local player = Players.LocalPlayer

local gui = Instance.new("ScreenGui")
gui.Name = "VoteMenu"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 5
gui.Parent = player:WaitForChild("PlayerGui")

local panel = UiKit.frame({
	Size = UDim2.fromOffset(700, 330),
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, -30),
	BackgroundTransparency = 0.08,
	Visible = false,
	Parent = gui,
})
UiKit.corner(panel, 14)
UiKit.stroke(panel, UiKit.Accent, 3)

-- A "modal" button frees the mouse from first-person while the menu is open
local modal = Instance.new("TextButton")
modal.Modal = true
modal.BackgroundTransparency = 1
modal.Text = ""
modal.Size = UDim2.fromOffset(0, 0)
modal.Parent = panel

local title = UiKit.text({
	Size = UDim2.new(1, -20, 0, 40),
	Position = UDim2.fromOffset(10, 6),
	TextSize = 28,
	TextColor3 = UiKit.Accent,
	Text = "VOTE FOR THE NEXT MATCH",
	Parent = panel,
})
local timerLabel = UiKit.text({
	Size = UDim2.fromOffset(200, 40),
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -14, 0, 6),
	TextSize = 22,
	TextXAlignment = Enum.TextXAlignment.Right,
	Text = "",
	Parent = panel,
})
UiKit.text({
	Size = UDim2.new(1, -20, 0, 20),
	AnchorPoint = Vector2.new(0, 1),
	Position = UDim2.new(0, 10, 1, -6),
	TextSize = 14,
	TextTransparency = 0.3,
	Text = "Click to vote. Press V to hide or show this menu. Press B for the Store.",
	Parent = panel,
})

local function makeRow(labelText: string, y: number): Frame
	UiKit.text({
		Size = UDim2.new(1, -20, 0, 24),
		Position = UDim2.fromOffset(14, y),
		TextSize = 20,
		TextXAlignment = Enum.TextXAlignment.Left,
		Text = labelText,
		Parent = panel,
	})
	local row = UiKit.frame({
		Size = UDim2.new(1, -28, 0, 96),
		Position = UDim2.fromOffset(14, y + 28),
		BackgroundTransparency = 1,
		Parent = panel,
	})
	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.Padding = UDim.new(0, 10)
	layout.Parent = row
	return row
end

local mapRow = makeRow("Map", 50)
local modeRow = makeRow("Mode", 176)

local myVote = { Map = nil :: string?, Mode = nil :: string? }
local cards: { [string]: { Button: TextButton, Votes: TextLabel, Stroke: UIStroke, Kind: string, Name: string } } = {}

local function refreshSelection()
	for _, card in cards do
		local selected = myVote[card.Kind] == card.Name
		card.Stroke.Color = if selected then UiKit.Accent else Color3.fromRGB(80, 70, 90)
		card.Stroke.Thickness = if selected then 4 else 2
	end
end

local function makeCard(row: Frame, kind: string, option, count: number)
	local width = math.floor((row.AbsoluteSize.X - 10 * (count - 1)) / math.max(count, 1))
	width = math.clamp(width, 150, 300)
	local button = UiKit.button({
		Size = UDim2.fromOffset(width, 96),
		BackgroundColor3 = UiKit.Card,
		Text = "",
		Parent = row,
	})
	local stroke = UiKit.stroke(button, Color3.fromRGB(80, 70, 90), 2)
	UiKit.text({
		Size = UDim2.new(1, -12, 0, 30),
		Position = UDim2.fromOffset(6, 6),
		TextSize = 22,
		Text = option.Name,
		TextScaled = true,
		Parent = button,
	})
	UiKit.text({
		Size = UDim2.new(1, -12, 0, 32),
		Position = UDim2.fromOffset(6, 36),
		TextSize = 14,
		TextWrapped = true,
		TextTransparency = 0.25,
		Text = option.Description,
		Parent = button,
	})
	local votes = UiKit.text({
		Size = UDim2.new(1, -12, 0, 22),
		Position = UDim2.fromOffset(6, 70),
		TextSize = 16,
		TextColor3 = UiKit.Accent,
		Text = "0 votes",
		Parent = button,
	})
	button.MouseButton1Click:Connect(function()
		myVote[kind] = option.Name
		castVote:FireServer(kind, option.Name)
		refreshSelection()
	end)
	cards[kind .. ":" .. option.Name] = { Button = button, Votes = votes, Stroke = stroke, Kind = kind, Name = option.Name }
end

local function buildOptions()
	for _, card in cards do
		card.Button:Destroy()
	end
	table.clear(cards)
	local raw = ReplicatedStorage:GetAttribute("VoteOptions")
	if not raw then
		return
	end
	local options = HttpService:JSONDecode(raw)
	for _, option in options.Maps do
		makeCard(mapRow, "Map", option, #options.Maps)
	end
	for _, option in options.Modes do
		makeCard(modeRow, "Mode", option, #options.Modes)
	end
	refreshSelection()
end

local function refreshCounts()
	local raw = ReplicatedStorage:GetAttribute("VoteCounts")
	if not raw then
		return
	end
	local counts = HttpService:JSONDecode(raw)
	for _, card in cards do
		local list = if card.Kind == "Map" then counts.Maps else counts.Modes
		local n = list[card.Name] or 0
		card.Votes.Text = n .. (if n == 1 then " vote" else " votes")
	end
end

local hiddenByPlayer = false
local function refreshVisible()
	local state = ReplicatedStorage:GetAttribute("RoundState")
	local isVoting = state == "Intermission"
	if not isVoting then
		hiddenByPlayer = false
		myVote.Map = nil
		myVote.Mode = nil
		refreshSelection()
	end
	panel.Visible = isVoting and not hiddenByPlayer
	timerLabel.Text = if isVoting then ("Starts in " .. (ReplicatedStorage:GetAttribute("TimeLeft") or 0)) else ""
end

ReplicatedStorage:GetAttributeChangedSignal("VoteOptions"):Connect(buildOptions)
ReplicatedStorage:GetAttributeChangedSignal("VoteCounts"):Connect(refreshCounts)
ReplicatedStorage:GetAttributeChangedSignal("RoundState"):Connect(refreshVisible)
ReplicatedStorage:GetAttributeChangedSignal("TimeLeft"):Connect(refreshVisible)

UserInputService.InputBegan:Connect(function(input, gameProcessed)
	if not gameProcessed and input.KeyCode == Enum.KeyCode.V then
		if ReplicatedStorage:GetAttribute("RoundState") == "Intermission" then
			hiddenByPlayer = not hiddenByPlayer
			refreshVisible()
		end
	end
end)

-- Card widths depend on the panel size, so build once it has a size
panel.Visible = true
task.wait()
buildOptions()
refreshCounts()
refreshVisible()
title.Text = "VOTE FOR THE NEXT MATCH"
