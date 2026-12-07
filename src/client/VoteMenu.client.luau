-- VoteMenu: the pop-up menu in the lobby where you vote for the next map.
-- Everyone gets one vote; clicking another map moves it. The game mode is
-- picked at random each match (see GameConfig.Modes).
-- It opens by itself between matches. Keeping it open means you're ready:
-- you go into the next match. Close it with X (or V) to stay in the lobby
-- (you can join the match later with PLAY), and bring it back with the
-- PLAY NEXT MATCH button (or V).

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local UiKit = require(script.Parent:WaitForChild("UiKit"))
local GameConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("GameConfig"))
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local castVote = remotes:WaitForChild("CastVote") :: RemoteEvent
local setReady = remotes:WaitForChild("SetReady") :: RemoteEvent

local player = Players.LocalPlayer

local gui = Instance.new("ScreenGui")
gui.Name = "VoteMenu"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 5
gui.Parent = player:WaitForChild("PlayerGui")

local panel = UiKit.frame({
	Size = UDim2.fromOffset(700, 214),
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, -30),
	BackgroundTransparency = 0.08,
	Visible = false,
	Parent = gui,
})
UiKit.corner(panel, 14)
UiKit.stroke(panel, UiKit.Accent, 3)

UiKit.freeMouse(panel) -- frees the mouse from first person while it's open

local title = UiKit.text({
	Size = UDim2.new(1, -20, 0, 40),
	Position = UDim2.fromOffset(10, 6),
	TextSize = 28,
	TextColor3 = UiKit.Accent,
	Text = "VOTE FOR THE NEXT MAP",
	Parent = panel,
})
local timerLabel = UiKit.text({
	Size = UDim2.fromOffset(160, 40),
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -62, 0, 6),
	TextSize = 22,
	TextXAlignment = Enum.TextXAlignment.Right,
	Text = "",
	Parent = panel,
})
local closeButton = UiKit.button({
	Size = UDim2.fromOffset(38, 38),
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -12, 0, 8),
	BackgroundColor3 = UiKit.Bad,
	Text = "X",
	TextSize = 22,
	Parent = panel,
})

local modeNames = {}
for _, mode in GameConfig.Modes do
	table.insert(modeNames, mode.Name)
end
UiKit.text({
	Size = UDim2.new(1, -20, 0, 20),
	Position = UDim2.fromOffset(10, 154),
	TextSize = 16,
	TextColor3 = UiKit.Accent,
	Text = "Mode: random each match (" .. table.concat(modeNames, " or ") .. ")",
	Parent = panel,
})
UiKit.text({
	Size = UDim2.new(1, -20, 0, 20),
	AnchorPoint = Vector2.new(0, 1),
	Position = UDim2.new(0, 10, 1, -8),
	TextSize = 14,
	TextTransparency = 0.3,
	Text = "Keep this open to play the next match. Close it (X or V) to stay in the lobby.   B: Store   L: Loadout",
	Parent = panel,
})

-- Brings the menu back after you close it
local openButton = UiKit.button({
	Size = UDim2.fromOffset(250, 44),
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, -30),
	Text = "PLAY NEXT MATCH (V)",
	TextSize = 22,
	TextColor3 = Color3.fromRGB(40, 30, 20),
	Visible = false,
	Parent = gui,
})

local mapRow = UiKit.frame({
	Size = UDim2.new(1, -28, 0, 96),
	Position = UDim2.fromOffset(14, 52),
	BackgroundTransparency = 1,
	Parent = panel,
})
local rowLayout = Instance.new("UIListLayout")
rowLayout.FillDirection = Enum.FillDirection.Horizontal
rowLayout.Padding = UDim.new(0, 10)
rowLayout.Parent = mapRow

local myVote: string? = nil
local cards: { [string]: { Button: TextButton, Votes: TextLabel, Stroke: UIStroke } } = {}

local function refreshSelection()
	for name, card in cards do
		local selected = myVote == name
		card.Stroke.Color = if selected then UiKit.Accent else Color3.fromRGB(80, 70, 90)
		card.Stroke.Thickness = if selected then 4 else 2
	end
end

local function makeCard(option, count: number)
	local width = math.floor((mapRow.AbsoluteSize.X - 10 * (count - 1)) / math.max(count, 1))
	width = math.clamp(width, 140, 300)
	local button = UiKit.button({
		Size = UDim2.fromOffset(width, 96),
		BackgroundColor3 = UiKit.Card,
		Text = "",
		Parent = mapRow,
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
		myVote = option.Name
		castVote:FireServer("Map", option.Name)
		refreshSelection()
	end)
	cards[option.Name] = { Button = button, Votes = votes, Stroke = stroke }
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
		makeCard(option, #options.Maps)
	end
	refreshSelection()
end

local function refreshCounts()
	local raw = ReplicatedStorage:GetAttribute("VoteCounts")
	if not raw then
		return
	end
	local counts = HttpService:JSONDecode(raw)
	for name, card in cards do
		local n = (counts.Maps or {})[name] or 0
		card.Votes.Text = n .. (if n == 1 then " vote" else " votes")
	end
end

local closedByPlayer = false
local function refreshVisible()
	local state = ReplicatedStorage:GetAttribute("RoundState")
	local isVoting = state == "Intermission"
	if not isVoting then
		closedByPlayer = false
		myVote = nil
		refreshSelection()
	end
	panel.Visible = isVoting and not closedByPlayer
	openButton.Visible = isVoting and closedByPlayer
	local waiting = (ReplicatedStorage:GetAttribute("Message") or "") ~= ""
	timerLabel.Text = if not isVoting then "" elseif waiting then "Starting soon" else ("Starts in " .. (ReplicatedStorage:GetAttribute("TimeLeft") or 0))
end

-- Tell the server whether we're playing the next match (menu open) or
-- staying in the lobby (menu closed)
local function sendReady()
	if ReplicatedStorage:GetAttribute("RoundState") == "Intermission" then
		setReady:FireServer(not closedByPlayer)
	end
end

local function setClosed(closed: boolean)
	if ReplicatedStorage:GetAttribute("RoundState") == "Intermission" then
		closedByPlayer = closed
		refreshVisible()
		sendReady()
	end
end

ReplicatedStorage:GetAttributeChangedSignal("VoteOptions"):Connect(buildOptions)
ReplicatedStorage:GetAttributeChangedSignal("VoteCounts"):Connect(refreshCounts)
ReplicatedStorage:GetAttributeChangedSignal("RoundState"):Connect(function()
	refreshVisible()
	sendReady() -- the menu opens again for each new lobby
end)
ReplicatedStorage:GetAttributeChangedSignal("TimeLeft"):Connect(refreshVisible)
ReplicatedStorage:GetAttributeChangedSignal("Message"):Connect(refreshVisible)

closeButton.MouseButton1Click:Connect(function()
	setClosed(true)
end)
openButton.MouseButton1Click:Connect(function()
	setClosed(false)
end)
UserInputService.InputBegan:Connect(function(input, gameProcessed)
	if not gameProcessed and input.KeyCode == Enum.KeyCode.V then
		setClosed(not closedByPlayer)
	end
end)

-- Card widths depend on the panel size, so build once it has a size
panel.Visible = true
task.wait()
buildOptions()
refreshCounts()
refreshVisible()
title.Text = "VOTE FOR THE NEXT MAP"
