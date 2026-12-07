-- Spectate: watch the match from the lobby. While a match is on, a WATCH
-- button shows next to PLAY. The camera follows one fighter at a time:
-- the arrows (or the Left and Right arrow keys) switch to the next one, and
-- STOP (or PLAY) ends it. It starts with whoever is in first place.

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local UiKit = require(script.Parent:WaitForChild("UiKit"))
local SpectateCam = require(script.Parent:WaitForChild("SpectateCam"))
local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("GameConfig"))

local player = Players.LocalPlayer
local DARK_TEXT = Color3.fromRGB(40, 30, 20)

local gui = Instance.new("ScreenGui")
gui.Name = "Spectate"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 9
gui.Parent = player:WaitForChild("PlayerGui")

local watchButton = UiKit.button({
	Size = UDim2.fromOffset(150, 50),
	AnchorPoint = Vector2.new(0, 1),
	Position = UDim2.new(0.5, 146, 1, -46), -- right of the PLAY button
	BackgroundColor3 = Color3.fromRGB(120, 200, 255),
	Text = "WATCH",
	TextSize = 26,
	TextColor3 = DARK_TEXT,
	Visible = false,
	Parent = gui,
})
UiKit.stroke(watchButton, Color3.fromRGB(30, 60, 90), 3)

-- The bar along the bottom while you're watching
local bar = UiKit.frame({
	Size = UDim2.fromOffset(560, 52),
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, -140), -- above the PLAY button
	BackgroundTransparency = 0.1,
	Visible = false,
	Parent = gui,
})
UiKit.corner(bar, 12)
UiKit.stroke(bar, Color3.fromRGB(120, 200, 255), 3)
local previousButton = UiKit.button({
	Size = UDim2.fromOffset(44, 40),
	Position = UDim2.fromOffset(6, 6),
	BackgroundColor3 = UiKit.Card,
	Text = "◀",
	TextSize = 22,
	Parent = bar,
})
local nameLabel = UiKit.text({
	Size = UDim2.new(1, -220, 1, 0),
	Position = UDim2.fromOffset(56, 0),
	TextSize = 22,
	RichText = true,
	TextTruncate = Enum.TextTruncate.AtEnd,
	Text = "",
	Parent = bar,
})
local nextButton = UiKit.button({
	Size = UDim2.fromOffset(44, 40),
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -112, 0, 6),
	BackgroundColor3 = UiKit.Card,
	Text = "▶",
	TextSize = 22,
	Parent = bar,
})
local stopButton = UiKit.button({
	Size = UDim2.fromOffset(96, 40),
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -8, 0, 6),
	BackgroundColor3 = UiKit.Bad,
	Text = "STOP",
	TextSize = 20,
	Parent = bar,
})

local watching = false

local function matchOn(): boolean
	return ReplicatedStorage:GetAttribute("RoundState") == "Playing"
end

local function inLobbyDuringMatch(): boolean
	return matchOn() and player:GetAttribute("InLobby") == true
end

local function alive(model: Model): boolean
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	local root = model:FindFirstChild("HumanoidRootPart")
	return humanoid ~= nil and humanoid.Health > 0 and root ~= nil and root:IsA("BasePart")
		and (root.Position - GameConfig.Lobby.Origin).Magnitude > GameConfig.Lobby.Radius
end

-- Everyone fighting in the match right now, best score first
local function fighters(): { Model }
	local list: { Model } = {}
	for _, other in Players:GetPlayers() do
		local character = other.Character
		if other ~= player and character and not other:GetAttribute("InLobby") and alive(character) then
			table.insert(list, character)
		end
	end
	local bots = workspace:FindFirstChild("Bots")
	if bots then
		for _, model in bots:GetChildren() do
			if model:IsA("Model") and alive(model) then
				table.insert(list, model)
			end
		end
	end
	local kills: { [string]: number } = {}
	local raw = ReplicatedStorage:GetAttribute("Scoreboard")
	if typeof(raw) == "string" then
		local ok, decoded = pcall(function()
			return HttpService:JSONDecode(raw)
		end)
		if ok and typeof(decoded) == "table" then
			for _, entry in decoded do
				kills[entry.Name] = entry.Kills or 0
			end
		end
	end
	table.sort(list, function(a, b)
		local ka, kb = kills[a.Name] or 0, kills[b.Name] or 0
		if ka ~= kb then
			return ka > kb
		end
		return a.Name < b.Name
	end)
	return list
end

local function showName(model: Model?)
	if not model then
		nameLabel.Text = "Nobody to watch right now"
		return
	end
	local teamName = model:GetAttribute("Team")
	local owner = Players:GetPlayerFromCharacter(model)
	if owner and owner.Team then
		teamName = owner.Team.Name
	end
	local color = Color3.new(1, 1, 1)
	for _, info in GameConfig.Teams do
		if info.Name == teamName then
			color = info.Color
		end
	end
	nameLabel.Text = string.format('WATCHING  <font color="#%s">%s</font>', color:ToHex(), model.Name)
end

-- Watch the next (step 1) or previous (step -1) fighter
local function switch(step: number)
	local list = fighters()
	if #list == 0 then
		showName(nil)
		return
	end
	local current = SpectateCam.target()
	local index = if current then table.find(list, current) or 0 else 0
	index = ((index - 1 + step) % #list) + 1
	SpectateCam.follow(list[index])
	showName(list[index])
end

local function stop()
	if not watching then
		return
	end
	watching = false
	bar.Visible = false
	SpectateCam.stop()
end

local function start()
	if watching or not inLobbyDuringMatch() then
		return
	end
	watching = true
	bar.Visible = true
	local list = fighters()
	if list[1] then
		SpectateCam.follow(list[1])
	end
	showName(list[1])
end

local function update()
	watchButton.Visible = inLobbyDuringMatch()
	watchButton.Text = if watching then "WATCHING" else "WATCH"
	if watching and not inLobbyDuringMatch() then
		stop()
	end
end

watchButton.MouseButton1Click:Connect(function()
	if watching then
		stop()
	else
		start()
	end
	update()
end)
previousButton.MouseButton1Click:Connect(function()
	switch(-1)
end)
nextButton.MouseButton1Click:Connect(function()
	switch(1)
end)
stopButton.MouseButton1Click:Connect(function()
	stop()
	update()
end)
UserInputService.InputBegan:Connect(function(input, gameProcessed)
	if gameProcessed or not watching then
		return
	end
	if input.KeyCode == Enum.KeyCode.Right then
		switch(1)
	elseif input.KeyCode == Enum.KeyCode.Left then
		switch(-1)
	end
end)

ReplicatedStorage:GetAttributeChangedSignal("RoundState"):Connect(update)
player:GetAttributeChangedSignal("InLobby"):Connect(update)
player.CharacterAdded:Connect(function()
	stop() -- you went back into the match
	update()
end)
update()

-- Whoever you're watching got eaten or left: move on to someone else
task.spawn(function()
	while true do
		task.wait(1)
		if watching then
			local target = SpectateCam.target()
			if not target or target.Parent == nil or not alive(target) then
				task.wait(1.5) -- see them go down first
				if watching then
					switch(1)
				end
			end
		end
	end
end)
