-- DeathScreen: when you get eaten in a match, shows who got you (and how
-- much health they have left), and the camera follows them until you
-- respawn. BACK TO LOBBY takes you to the lobby instead, where the Store (B)
-- and Loadout (L) work. While a match is on, PLAY (or the P key) in the
-- lobby puts you back in the fight. If GameConfig.LoadoutPresets
-- .SwitchWhenEaten is on, your loadout presets are along the bottom: click
-- one (or press 1-5) to come back with it. (It's off: presets switch in the
-- lobby only.)

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local UiKit = require(script.Parent:WaitForChild("UiKit"))
local SpectateCam = require(script.Parent:WaitForChild("SpectateCam"))
local PresetData = require(script.Parent:WaitForChild("PresetData"))
local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local WeaponConfig = require(Shared:WaitForChild("WeaponConfig"))
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local killFeed = remotes:WaitForChild("KillFeed") :: RemoteEvent
local goToLobby = remotes:WaitForChild("GoToLobby") :: RemoteEvent
local deploy = remotes:WaitForChild("Deploy") :: RemoteEvent

local player = Players.LocalPlayer
local DARK_TEXT = Color3.fromRGB(40, 30, 20)

local gui = Instance.new("ScreenGui")
gui.Name = "DeathScreen"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 9
gui.Parent = player:WaitForChild("PlayerGui")

local function matchOn(): boolean
	return ReplicatedStorage:GetAttribute("RoundState") == "Playing"
end

---------------------------------------------------------------- You got eaten

local SHOW_PRESETS = GameConfig.LoadoutPresets.SwitchWhenEaten
local panel = UiKit.frame({
	Size = UDim2.fromOffset(460, if SHOW_PRESETS then 300 else 236),
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.72), -- low, so you can watch whoever got you
	BackgroundTransparency = 0.08,
	Visible = false,
	Parent = gui,
})
UiKit.corner(panel, 14)
UiKit.stroke(panel, UiKit.Bad, 3)
UiKit.freeMouse(panel) -- so you can click the button
-- Small screens (phones): shrink it so the bottom stays on screen
local panelScale = Instance.new("UIScale")
panelScale.Parent = panel
local function fitToScreen()
	local camera = workspace.CurrentCamera
	if camera then
		local size = camera.ViewportSize
		local half = panel.Size.Y.Offset / 2
		panelScale.Scale = math.clamp(math.min((size.X - 20) / panel.Size.X.Offset, (size.Y * 0.28 - 8) / half), 0.4, 1)
	end
end

UiKit.text({
	Size = UDim2.new(1, 0, 0, 46),
	Position = UDim2.fromOffset(0, 10),
	TextSize = 40,
	TextColor3 = UiKit.Bad,
	Text = "YOU GOT EATEN!",
	Parent = panel,
})
local byLabel = UiKit.text({
	Size = UDim2.new(1, -24, 0, 26),
	Position = UDim2.fromOffset(12, 58),
	TextSize = 21,
	RichText = true,
	Text = "",
	Parent = panel,
})
local healthLabel = UiKit.text({
	Size = UDim2.new(1, -24, 0, 22),
	Position = UDim2.fromOffset(12, 86),
	TextSize = 18,
	RichText = true,
	Text = "",
	Parent = panel,
})
local countdown = UiKit.text({
	Size = UDim2.new(1, 0, 0, 22),
	Position = UDim2.fromOffset(0, 110),
	TextSize = 17,
	TextTransparency = 0.15,
	Text = "",
	Parent = panel,
})
local lobbyButton = UiKit.button({
	Size = UDim2.fromOffset(250, 50),
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 142),
	Text = "BACK TO LOBBY",
	TextSize = 25,
	TextColor3 = DARK_TEXT,
	Parent = panel,
})
UiKit.text({
	Size = UDim2.new(1, -20, 0, 20),
	Position = UDim2.fromOffset(10, 202),
	TextSize = 14,
	TextTransparency = 0.3,
	Text = "Shop or change your loadout, then press PLAY to jump back in",
	Parent = panel,
})

-- Your loadout presets: pick the one you come back with
type PresetButton = { Button: TextButton, Stroke: UIStroke, Name: TextLabel }
local presetButtons: { PresetButton } = {}
local presetMessage: TextLabel? = nil
local function refreshPresets()
	local presets = PresetData.list()
	local active = PresetData.active()
	for i, entry in presetButtons do
		local preset = presets[i]
		local isActive = i == active
		entry.Name.Text = string.format("%d  %s", i, if preset then preset.Name else "Loadout " .. i)
		entry.Button.BackgroundColor3 = if isActive then UiKit.Accent else UiKit.Card
		entry.Name.TextColor3 = if isActive then DARK_TEXT else Color3.new(1, 1, 1)
		entry.Stroke.Color = if isActive then Color3.fromRGB(255, 240, 200) else Color3.fromRGB(80, 70, 90)
		entry.Stroke.Thickness = if isActive then 3 else 2
	end
end
local function pickPreset(index: number)
	if not panel.Visible or index > #presetButtons or index == PresetData.active() then
		return
	end
	local ok, message = PresetData.select(index)
	if presetMessage and (ok or message ~= "") then
		local preset = PresetData.list()[index]
		presetMessage.Text = if ok then "Coming back with " .. (if preset then preset.Name else "it") else message
		presetMessage.TextColor3 = if ok then UiKit.Good else UiKit.Bad
	end
end
if SHOW_PRESETS then
	presetMessage = UiKit.text({
		Size = UDim2.new(1, -20, 0, 20),
		Position = UDim2.fromOffset(10, 226),
		TextSize = 15,
		TextColor3 = UiKit.Accent,
		Text = "",
		Parent = panel,
	})
	local row = UiKit.frame({
		Size = UDim2.new(1, -16, 0, 44),
		Position = UDim2.fromOffset(8, 248),
		BackgroundTransparency = 1,
		Parent = panel,
	})
	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.Padding = UDim.new(0, 5)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = row
	local width = math.floor((444 - 5 * (PresetData.Count - 1)) / PresetData.Count)
	for i = 1, PresetData.Count do
		local button = UiKit.button({
			Size = UDim2.fromOffset(width, 44),
			BackgroundColor3 = UiKit.Card,
			Text = "",
			LayoutOrder = i,
			Parent = row,
		})
		local stroke = UiKit.stroke(button, Color3.fromRGB(80, 70, 90), 2)
		local name = UiKit.text({
			Size = UDim2.new(1, -10, 1, -10),
			Position = UDim2.fromOffset(5, 5),
			TextScaled = true,
			TextWrapped = true,
			Text = "",
			Parent = button,
		})
		local fit = Instance.new("UITextSizeConstraint")
		fit.MaxTextSize = 15
		fit.Parent = name
		button.MouseButton1Click:Connect(function()
			pickPreset(i)
		end)
		table.insert(presetButtons, { Button = button, Stroke = stroke, Name = name })
	end
	PresetData.onChanged(refreshPresets)
	refreshPresets()
end

-- Who got you (the kill feed says, a moment before or after you go down)
local lastKiller: string? = nil
local lastWeapon: string? = nil
local lastKillAt = -math.huge
local diedAt = -math.huge

local function hex(color: Color3): string
	return string.format("#%02X%02X%02X", math.floor(color.R * 255), math.floor(color.G * 255), math.floor(color.B * 255))
end

local function showKiller()
	if math.abs(lastKillAt - diedAt) > 3 or not lastKiller then
		byLabel.Text = "Watch your step out there!"
		return
	end
	local weapon = lastWeapon and WeaponConfig.Weapons[lastWeapon]
	local with = if weapon then string.format("  with %s %s", weapon.Icon or "", lastWeapon :: string) else ""
	byLabel.Text = string.format('by <font color="%s">%s</font>%s', hex(UiKit.Accent), lastKiller :: string, with)
end

-- Whoever got you: a player's character or a bot (nil if they're gone)
local function killerModel(): Model?
	if not lastKiller or math.abs(lastKillAt - diedAt) > 3 then
		return nil
	end
	local other = Players:FindFirstChild(lastKiller)
	if other and other:IsA("Player") then
		return other.Character
	end
	local bots = workspace:FindFirstChild("Bots")
	local bot = bots and bots:FindFirstChild(lastKiller)
	return if bot and bot:IsA("Model") then bot else nil
end

-- Watch them until you respawn (not if you ate yourself)
local function watchKiller()
	local model = killerModel()
	if model and model ~= player.Character and panel.Visible then
		SpectateCam.follow(model)
	end
end

local function showKillerHealth()
	local model = killerModel()
	local humanoid = model and model:FindFirstChildOfClass("Humanoid")
	if not humanoid or model == player.Character then
		healthLabel.Text = ""
	elseif humanoid.Health <= 0 then
		healthLabel.Text = "They got eaten too!"
	else
		healthLabel.Text = string.format('They have <font color="%s">%d health</font> left', hex(UiKit.Good), math.ceil(humanoid.Health))
	end
end

killFeed.OnClientEvent:Connect(function(killerName: string?, victimName: string, weaponName: string?)
	if victimName ~= player.Name then
		return
	end
	lastKiller = killerName
	lastWeapon = weaponName
	lastKillAt = os.clock()
	if panel.Visible then
		showKiller()
		if not SpectateCam.isActive() then
			watchKiller()
		end
	end
end)

local deathToken = 0
local function hidePanel()
	deathToken += 1
	panel.Visible = false
end

local function onDied()
	if not matchOn() or player:GetAttribute("InLobby") then
		return
	end
	deathToken += 1
	local token = deathToken
	diedAt = os.clock()
	showKiller()
	healthLabel.Text = ""
	lobbyButton.Text = "BACK TO LOBBY"
	lobbyButton.Active = true
	if presetMessage then
		presetMessage.Text = "Pick your loadout for when you come back (1-" .. #presetButtons .. ")"
		presetMessage.TextColor3 = UiKit.Accent
	end
	refreshPresets()
	fitToScreen()
	panel.Visible = true
	-- A moment to see yourself go down, then the camera follows whoever got you
	task.delay(0.6, function()
		if deathToken == token and not SpectateCam.isActive() then
			watchKiller()
		end
	end)
	-- Count down to the respawn (Roblox brings you back after RespawnTime)
	task.spawn(function()
		while deathToken == token do
			local left = math.ceil(GameConfig.RespawnTime - (os.clock() - diedAt))
			countdown.Text = if left > 0 then string.format("Back in the fight in %d...", left) else "Here you go!"
			showKillerHealth()
			task.wait(0.1)
		end
	end)
end

local function watchCharacter(character: Model)
	hidePanel()
	SpectateCam.stop() -- back in your own body
	local humanoid = character:WaitForChild("Humanoid", 10)
	if humanoid and humanoid:IsA("Humanoid") then
		humanoid.Died:Connect(onDied)
	end
end
player.CharacterAdded:Connect(watchCharacter)
if player.Character then
	task.spawn(watchCharacter, player.Character)
end

lobbyButton.MouseButton1Click:Connect(function()
	if not panel.Visible or not lobbyButton.Active then
		return
	end
	lobbyButton.Active = false
	lobbyButton.Text = "GOING..."
	goToLobby:FireServer()
end)

---------------------------------------------------------------- Play (from the lobby)

local playButton = UiKit.button({
	Size = UDim2.fromOffset(260, 62),
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, -40),
	BackgroundColor3 = UiKit.Good,
	Text = "PLAY (P)",
	TextSize = 32,
	Visible = false,
	Parent = gui,
})
UiKit.stroke(playButton, Color3.fromRGB(30, 70, 35), 3)
UiKit.text({
	Size = UDim2.new(1, 100, 0, 24),
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 0, -6),
	TextSize = 19,
	TextStrokeTransparency = 0.4,
	Text = "A match is on! Jump back in",
	Parent = playButton,
})

local deploying = false
local function play()
	if not playButton.Visible or deploying then
		return
	end
	deploying = true
	playButton.Text = "GOING..."
	deploy:FireServer()
	task.delay(2, function()
		deploying = false
		playButton.Text = "PLAY (P)"
	end)
end
playButton.MouseButton1Click:Connect(play)

local function updatePlay()
	playButton.Visible = matchOn() and player:GetAttribute("InLobby") == true
	if not matchOn() then
		hidePanel()
	end
end
ReplicatedStorage:GetAttributeChangedSignal("RoundState"):Connect(updatePlay)
player:GetAttributeChangedSignal("InLobby"):Connect(function()
	if player:GetAttribute("InLobby") then
		hidePanel()
	end
	updatePlay()
end)
updatePlay()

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
	if input.KeyCode == Enum.KeyCode.P then
		play()
	elseif NUMBER_KEYS[input.KeyCode] and panel.Visible then
		pickPreset(NUMBER_KEYS[input.KeyCode]) -- your next loadout
	end
end)
