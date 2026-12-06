-- Hud: everything drawn on the screen. Crosshair, health bar, round timer,
-- kill feed, and the end-of-round banner. The scoreboard is Roblox's
-- player list (top right), which shows Kills and Deaths.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")
local TweenService = game:GetService("TweenService")

local GameConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("GameConfig"))
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local hitConfirm = remotes:WaitForChild("HitConfirm") :: RemoteEvent
local killFeed = remotes:WaitForChild("KillFeed") :: RemoteEvent

local player = Players.LocalPlayer

-- We draw our own health bar, so hide the Roblox one
pcall(function()
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Health, false)
end)

local FONT = Enum.Font.FredokaOne

local gui = Instance.new("ScreenGui")
gui.Name = "Hud"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.Parent = player:WaitForChild("PlayerGui")

local function label(props: { [string]: any }): TextLabel
	local text = Instance.new("TextLabel")
	text.BackgroundTransparency = 1
	text.Font = FONT
	text.TextColor3 = Color3.new(1, 1, 1)
	text.TextStrokeTransparency = 0.3
	for key, value in props do
		(text :: any)[key] = value
	end
	text.Parent = props.Parent or gui
	return text
end

-- Crosshair: four little lines around the middle of the screen
local crosshair = Instance.new("Frame")
crosshair.Size = UDim2.fromOffset(30, 30)
crosshair.AnchorPoint = Vector2.new(0.5, 0.5)
crosshair.Position = UDim2.fromScale(0.5, 0.5)
crosshair.BackgroundTransparency = 1
crosshair.Parent = gui
for _, info in {
	{ UDim2.fromOffset(2, 8), UDim2.new(0.5, -1, 0, 0) },
	{ UDim2.fromOffset(2, 8), UDim2.new(0.5, -1, 1, -8) },
	{ UDim2.fromOffset(8, 2), UDim2.new(0, 0, 0.5, -1) },
	{ UDim2.fromOffset(8, 2), UDim2.new(1, -8, 0.5, -1) },
} do
	local line = Instance.new("Frame")
	line.Size = info[1]
	line.Position = info[2]
	line.BackgroundColor3 = Color3.new(1, 1, 1)
	line.BorderSizePixel = 0
	line.Parent = crosshair
end

-- Hit marker: an X that flashes when you hit someone
local hitMarker = Instance.new("Frame")
hitMarker.Size = UDim2.fromOffset(24, 24)
hitMarker.AnchorPoint = Vector2.new(0.5, 0.5)
hitMarker.Position = UDim2.fromScale(0.5, 0.5)
hitMarker.BackgroundTransparency = 1
hitMarker.Visible = false
hitMarker.Parent = gui
local hitLines = {}
for _, rotation in { 45, -45 } do
	local line = Instance.new("Frame")
	line.Size = UDim2.fromOffset(3, 24)
	line.AnchorPoint = Vector2.new(0.5, 0.5)
	line.Position = UDim2.fromScale(0.5, 0.5)
	line.Rotation = rotation
	line.BorderSizePixel = 0
	line.Parent = hitMarker
	table.insert(hitLines, line)
end

local hitToken = 0
hitConfirm.OnClientEvent:Connect(function(killed: boolean, headshot: boolean)
	local color = if killed then Color3.fromRGB(255, 60, 60)
		elseif headshot then Color3.fromRGB(255, 210, 60)
		else Color3.new(1, 1, 1)
	for _, line in hitLines do
		line.BackgroundColor3 = color
	end
	hitMarker.Visible = true
	hitToken += 1
	local myToken = hitToken
	task.delay(0.15, function()
		if hitToken == myToken then
			hitMarker.Visible = false
		end
	end)
end)

-- Health bar (bottom left)
local healthBack = Instance.new("Frame")
healthBack.Size = UDim2.fromOffset(260, 26)
healthBack.Position = UDim2.new(0, 20, 1, -46)
healthBack.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
healthBack.BackgroundTransparency = 0.3
healthBack.BorderSizePixel = 0
healthBack.Parent = gui
local healthFill = Instance.new("Frame")
healthFill.Size = UDim2.fromScale(1, 1)
healthFill.BackgroundColor3 = Color3.fromRGB(90, 220, 90)
healthFill.BorderSizePixel = 0
healthFill.Parent = healthBack
local healthText = label({
	Size = UDim2.fromScale(1, 1),
	Text = "100",
	TextSize = 20,
	ZIndex = 2,
	Parent = healthBack,
})

local function watchHealth(character: Model)
	local humanoid = character:WaitForChild("Humanoid") :: Humanoid
	local function update()
		local fraction = math.clamp(humanoid.Health / humanoid.MaxHealth, 0, 1)
		healthFill.Size = UDim2.fromScale(fraction, 1)
		healthFill.BackgroundColor3 = Color3.fromRGB(230, 60, 60):Lerp(Color3.fromRGB(90, 220, 90), fraction)
		healthText.Text = "HP " .. math.ceil(humanoid.Health)
	end
	humanoid.HealthChanged:Connect(update)
	update()
end
player.CharacterAdded:Connect(watchHealth)
if player.Character then
	task.spawn(watchHealth, player.Character)
end

-- Round info (top middle)
local roundLabel = label({
	Size = UDim2.fromOffset(700, 40),
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 10),
	TextSize = 28,
})

local banner = label({
	Size = UDim2.fromOffset(800, 80),
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.3),
	TextSize = 48,
	TextColor3 = Color3.fromRGB(255, 220, 90),
	Visible = false,
})

local function formatTime(seconds: number): string
	return string.format("%d:%02d", seconds // 60, seconds % 60)
end

local function myKills(): number
	local leaderstats = player:FindFirstChild("leaderstats")
	local kills = leaderstats and leaderstats:FindFirstChild("Kills")
	return if kills and kills:IsA("IntValue") then kills.Value else 0
end

local function updateRound()
	local state = ReplicatedStorage:GetAttribute("RoundState")
	local timeLeft = ReplicatedStorage:GetAttribute("TimeLeft") or 0
	local message = ReplicatedStorage:GetAttribute("Message") or ""
	local mapName = ReplicatedStorage:GetAttribute("MapName") or "Random"
	if state == "Playing" then
		roundLabel.Text = string.format("%s   |   %s   |   Your kills: %d / %d", formatTime(timeLeft), mapName, myKills(), GameConfig.KillsToWin)
		banner.Visible = false
	elseif state == "RoundOver" then
		roundLabel.Text = "Match over"
		banner.Text = message
		banner.Visible = true
	else
		roundLabel.Text = string.format("Lobby: stand on a pad to vote. Next map: %s (%d)", mapName, timeLeft)
		banner.Visible = false
	end
end
ReplicatedStorage:GetAttributeChangedSignal("TimeLeft"):Connect(updateRound)
ReplicatedStorage:GetAttributeChangedSignal("RoundState"):Connect(updateRound)
ReplicatedStorage:GetAttributeChangedSignal("Message"):Connect(updateRound)
ReplicatedStorage:GetAttributeChangedSignal("MapName"):Connect(updateRound)
updateRound()

-- Controls help (bottom right)
label({
	Size = UDim2.fromOffset(420, 80),
	AnchorPoint = Vector2.new(1, 1),
	Position = UDim2.new(1, -20, 1, -90),
	TextSize = 16,
	TextXAlignment = Enum.TextXAlignment.Right,
	TextTransparency = 0.2,
	Text = "1-4: pick food   Click: fire   Right-click: zoom\nShift: dash   C: slide   Space in air: double jump\nTab: scoreboard",
})

-- Kill feed (left side)
local feed = Instance.new("Frame")
feed.Size = UDim2.fromOffset(380, 160)
feed.Position = UDim2.fromOffset(20, 60)
feed.BackgroundTransparency = 1
feed.Parent = gui
local layout = Instance.new("UIListLayout")
layout.SortOrder = Enum.SortOrder.LayoutOrder
layout.Padding = UDim.new(0, 4)
layout.Parent = feed

local feedCount = 0
killFeed.OnClientEvent:Connect(function(killerName: string?, victimName: string, weaponName: string?)
	feedCount += 1
	local text
	if killerName then
		text = string.format("%s  [%s]  %s", killerName, weaponName or "food", victimName)
	else
		text = victimName .. " got eaten"
	end
	local line = label({
		Size = UDim2.new(1, 0, 0, 24),
		Text = text,
		TextSize = 18,
		TextXAlignment = Enum.TextXAlignment.Left,
		LayoutOrder = -feedCount, -- newest on top
		TextColor3 = if killerName == player.Name then Color3.fromRGB(255, 220, 90) else Color3.new(1, 1, 1),
		Parent = feed,
	})
	-- Only keep the 5 newest lines
	local lines = {}
	for _, child in feed:GetChildren() do
		if child:IsA("TextLabel") then
			table.insert(lines, child)
		end
	end
	if #lines > 5 then
		table.sort(lines, function(a, b)
			return a.LayoutOrder < b.LayoutOrder
		end)
		for i = 6, #lines do
			lines[i]:Destroy()
		end
	end
	task.delay(5, function()
		if line.Parent then
			local fade = TweenService:Create(line, TweenInfo.new(0.5), { TextTransparency = 1, TextStrokeTransparency = 1 })
			fade:Play()
			fade.Completed:Wait()
			line:Destroy()
		end
	end)
end)
