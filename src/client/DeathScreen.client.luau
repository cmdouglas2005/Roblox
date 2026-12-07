-- DeathScreen: when you get eaten in a match, shows who got you and counts
-- down to your respawn. BACK TO LOBBY takes you to the lobby instead, where
-- the Store (B) and Loadout (L) work. While a match is on, PLAY (or the P
-- key) in the lobby puts you back in the fight.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local UiKit = require(script.Parent:WaitForChild("UiKit"))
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

local panel = UiKit.frame({
	Size = UDim2.fromOffset(460, 214),
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.62),
	BackgroundTransparency = 0.08,
	Visible = false,
	Parent = gui,
})
UiKit.corner(panel, 14)
UiKit.stroke(panel, UiKit.Bad, 3)
UiKit.freeMouse(panel) -- so you can click the button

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
local countdown = UiKit.text({
	Size = UDim2.new(1, 0, 0, 22),
	Position = UDim2.fromOffset(0, 88),
	TextSize = 17,
	TextTransparency = 0.15,
	Text = "",
	Parent = panel,
})
local lobbyButton = UiKit.button({
	Size = UDim2.fromOffset(250, 50),
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 120),
	Text = "BACK TO LOBBY",
	TextSize = 25,
	TextColor3 = DARK_TEXT,
	Parent = panel,
})
UiKit.text({
	Size = UDim2.new(1, -20, 0, 20),
	Position = UDim2.fromOffset(10, 180),
	TextSize = 14,
	TextTransparency = 0.3,
	Text = "Shop or change your loadout, then press PLAY to jump back in",
	Parent = panel,
})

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

killFeed.OnClientEvent:Connect(function(killerName: string?, victimName: string, weaponName: string?)
	if victimName ~= player.Name then
		return
	end
	lastKiller = killerName
	lastWeapon = weaponName
	lastKillAt = os.clock()
	if panel.Visible then
		showKiller()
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
	lobbyButton.Text = "BACK TO LOBBY"
	lobbyButton.Active = true
	panel.Visible = true
	-- Count down to the respawn (Roblox brings you back after RespawnTime)
	task.spawn(function()
		while deathToken == token do
			local left = math.ceil(GameConfig.RespawnTime - (os.clock() - diedAt))
			countdown.Text = if left > 0 then string.format("Back in the fight in %d...", left) else "Here you go!"
			task.wait(0.1)
		end
	end)
end

local function watchCharacter(character: Model)
	hidePanel()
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

UserInputService.InputBegan:Connect(function(input, gameProcessed)
	if not gameProcessed and input.KeyCode == Enum.KeyCode.P then
		play()
	end
end)
