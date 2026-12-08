-- Hud: everything drawn on the screen.
--   Middle: hit markers, kill banner, sniper scope, status warnings, sugar
--           pouring bar, assist popups (the crosshair is Crosshair.client.luau)
--   Edges:  red flash when you're hit, arrows pointing at who hit you
--   Corners: health, coins, level and XP, ammo, round timer, kill feed,
--            controls list (first 12 s); a LEVEL UP banner with the perk you rolled
--   Bottom: the sugar packet ability (H) and your three abilities (Q, E
--           and X: grenades and traps), with their cooldowns, and medals
--           for great plays above them
--   Left:   the killstreak meter
--   Top:    Rivals-style team score panels and timer (the faces under it
--           are TopTen.client.lua), kill feed top right, key hints right

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local TweenService = game:GetService("TweenService")
local HttpService = game:GetService("HttpService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local WeaponConfig = require(Shared:WaitForChild("WeaponConfig"))
local Perks = require(Shared:WaitForChild("Perks"))
local Medals = require(Shared:WaitForChild("Medals"))
local FpsState = require(script.Parent:WaitForChild("FpsState"))
local ClientVfx = require(script.Parent:WaitForChild("ClientVfx"))
local Prefs = require(script.Parent:WaitForChild("Prefs"))
local WeaponPicture = require(script.Parent:WaitForChild("WeaponPicture"))

local remotes = ReplicatedStorage:WaitForChild("Remotes")
local hitConfirm = remotes:WaitForChild("HitConfirm") :: RemoteEvent
local killFeed = remotes:WaitForChild("KillFeed") :: RemoteEvent
local damaged = remotes:WaitForChild("Damaged") :: RemoteEvent
local assistRemote = remotes:WaitForChild("Assist") :: RemoteEvent
local xpGained = remotes:WaitForChild("XpGained") :: RemoteEvent
local levelUp = remotes:WaitForChild("LevelUp") :: RemoteEvent
local medalRemote = remotes:WaitForChild("Medal") :: RemoteEvent

local player = Players.LocalPlayer

-- We draw our own health bar, so hide the Roblox one
pcall(function()
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Health, false)
end)

local FONT = Enum.Font.FredokaOne
local WHITE = Color3.new(1, 1, 1)
local RED = Color3.fromRGB(255, 70, 70)
local GOLD = Color3.fromRGB(255, 215, 60)
local SUGAR_PINK = Color3.fromRGB(255, 140, 190)
local HIT_SOUND = "rbxasset://sounds/electronicpingshort.wav"

local gui = Instance.new("ScreenGui")
gui.Name = "Hud"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.Parent = player:WaitForChild("PlayerGui")

local function label(props: { [string]: any }): TextLabel
	local text = Instance.new("TextLabel")
	text.BackgroundTransparency = 1
	text.Font = FONT
	text.TextColor3 = WHITE
	text.TextStrokeTransparency = 0.3
	for key, value in props do
		if key ~= "Parent" then
			(text :: any)[key] = value
		end
	end
	text.Parent = props.Parent or gui
	return text
end

local function box(props: { [string]: any }): Frame
	local frame = Instance.new("Frame")
	frame.BorderSizePixel = 0
	for key, value in props do
		if key ~= "Parent" then
			(frame :: any)[key] = value
		end
	end
	frame.Parent = props.Parent or gui
	return frame
end

local function corner(parent: GuiObject, radius: UDim?)
	local c = Instance.new("UICorner")
	c.CornerRadius = radius or UDim.new(0, 6)
	c.Parent = parent
end

local function outlineStroke(parent: GuiObject, thickness: number?, color: Color3?)
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = thickness or 1
	stroke.Color = color or Color3.fromRGB(20, 15, 15)
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Parent = parent
	return stroke
end

local function tween(instance: Instance, seconds: number, goal: { [string]: any }, style: Enum.EasingStyle?)
	TweenService:Create(instance, TweenInfo.new(seconds, style or Enum.EasingStyle.Quad, Enum.EasingDirection.Out), goal):Play()
end

local cachedTool: Tool? = nil
local cachedStats: any = nil
local function myStats()
	local tool = FpsState.tool
	if tool ~= cachedTool then
		cachedTool = tool
		cachedStats = if tool then WeaponConfig.getStats(tool.Name, (tool:GetAttribute("Rarity") :: number?) or 1) else nil
	end
	return cachedStats
end

---------------------------------------------------------------- Screen edges (damage flash, status tint)

local edges: { Frame } = {}
for _, info in {
	{ Rotation = 0, Size = UDim2.fromScale(0.22, 1), Position = UDim2.fromScale(0, 0), Anchor = Vector2.new(0, 0) },
	{ Rotation = 180, Size = UDim2.fromScale(0.22, 1), Position = UDim2.fromScale(1, 0), Anchor = Vector2.new(1, 0) },
	{ Rotation = 90, Size = UDim2.fromScale(1, 0.22), Position = UDim2.fromScale(0, 0), Anchor = Vector2.new(0, 0) },
	{ Rotation = -90, Size = UDim2.fromScale(1, 0.22), Position = UDim2.fromScale(0, 1), Anchor = Vector2.new(0, 1) },
} do
	local frame = box({
		Size = info.Size,
		Position = info.Position,
		AnchorPoint = info.Anchor,
		BackgroundColor3 = RED,
		BackgroundTransparency = 1,
	})
	local gradient = Instance.new("UIGradient")
	gradient.Rotation = info.Rotation
	gradient.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 1) })
	gradient.Parent = frame
	table.insert(edges, frame)
end
local damageFlash = 0

---------------------------------------------------------------- Sniper scope

local scope = box({ Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false })
local lens = box({
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	BackgroundTransparency = 1,
	Parent = scope,
})
corner(lens, UDim.new(0.5, 0))
outlineStroke(lens, 700, Color3.new(0, 0, 0))
local leftBar = box({ BackgroundColor3 = Color3.new(0, 0, 0), Parent = scope })
local rightBar = box({ BackgroundColor3 = Color3.new(0, 0, 0), AnchorPoint = Vector2.new(1, 0), Parent = scope })
box({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, 0, 0, 2), BackgroundColor3 = Color3.new(0, 0, 0), Parent = lens })
box({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(0, 2, 1, 0), BackgroundColor3 = Color3.new(0, 0, 0), Parent = lens })
local scopeDot = box({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(6, 6), BackgroundColor3 = RED, Parent = lens })
corner(scopeDot, UDim.new(0.5, 0))

---------------------------------------------------------------- Hit markers, damage numbers, kill banner

local hitMarker = box({ Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(0, 0), BackgroundTransparency = 1 })
local hitScale = Instance.new("UIScale")
hitScale.Parent = hitMarker
local hitLines: { Frame } = {}
for _, info in { { -1, -1, 45 }, { 1, -1, -45 }, { -1, 1, -45 }, { 1, 1, 45 } } do
	local line = box({
		Size = UDim2.fromOffset(3, 11),
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(info[1] * 10, info[2] * 10),
		Rotation = info[3],
		BackgroundColor3 = WHITE,
		BackgroundTransparency = 1,
		Parent = hitMarker,
	})
	table.insert(hitLines, line)
end
local hitShownAt = -math.huge

local killBanner = label({
	Size = UDim2.fromOffset(600, 40),
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.63),
	TextSize = 30,
	TextColor3 = RED,
	TextStrokeTransparency = 0,
	TextTransparency = 1,
})
local killScale = Instance.new("UIScale")
killScale.Parent = killBanner
local killToken = 0

hitConfirm.OnClientEvent:Connect(function(killed: boolean, headshot: boolean, amount: number?, position: Vector3?, victimName: string?)
	-- Hit marker: white, gold for headshots, red for kills
	local color = if killed then RED elseif headshot then GOLD else WHITE
	for _, line in hitLines do
		line.BackgroundColor3 = color
		line.BackgroundTransparency = 0
	end
	hitScale.Scale = if killed or headshot then 1.6 else 1.3
	tween(hitScale, 0.12, { Scale = 1 })
	hitShownAt = os.clock()

	if typeof(amount) == "number" and typeof(position) == "Vector3" then
		ClientVfx.damageNumber(position, amount, headshot, killed)
	end
	if killed then
		ClientVfx.sound(HIT_SOUND, nil, 0.6, 1.15)
		ClientVfx.sound("rbxasset://sounds/swordlunge.wav", nil, 0.25, 1.6)
		killToken += 1
		local token = killToken
		killBanner.Text = "ELIMINATED  " .. string.upper(victimName or "")
		killBanner.TextTransparency = 0
		killBanner.TextStrokeTransparency = 0
		killScale.Scale = 1.5
		tween(killScale, 0.18, { Scale = 1 }, Enum.EasingStyle.Back)
		task.delay(1.6, function()
			if killToken == token then
				tween(killBanner, 0.4, { TextTransparency = 1, TextStrokeTransparency = 1 })
			end
		end)
	else
		ClientVfx.sound(HIT_SOUND, nil, if headshot then 0.45 else 0.3, if headshot then 2.6 else 2)
	end
end)

-- Assist: you hurt someone a lot and a teammate (or anyone) finished them
local assistLabel = label({
	Size = UDim2.fromOffset(600, 30),
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.67),
	TextSize = 24,
	TextColor3 = Color3.fromRGB(120, 220, 255),
	TextStrokeTransparency = 0,
	TextTransparency = 1,
})
local assistScale = Instance.new("UIScale")
assistScale.Parent = assistLabel
local assistToken = 0
assistRemote.OnClientEvent:Connect(function(victimName: string?, coins: number?)
	assistToken += 1
	local token = assistToken
	assistLabel.Text = string.format("ASSIST  %s   +%d %s", string.upper(victimName or ""), coins or 0, string.lower(GameConfig.CurrencyName))
	assistLabel.TextTransparency = 0
	assistLabel.TextStrokeTransparency = 0
	assistScale.Scale = 1.4
	tween(assistScale, 0.18, { Scale = 1 }, Enum.EasingStyle.Back)
	ClientVfx.sound(HIT_SOUND, nil, 0.35, 1.5)
	task.delay(1.8, function()
		if assistToken == token then
			tween(assistLabel, 0.4, { TextTransparency = 1, TextStrokeTransparency = 1 })
		end
	end)
end)

---------------------------------------------------------------- Medals (bottom middle, above the weapons)

-- Badges for great plays (shared/Medals.luau). The server sends the ones
-- each kill earned; they pop in one after another, then fade away.
local medalRow = box({
	Size = UDim2.fromOffset(760, 100),
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, -124),
	BackgroundTransparency = 1,
})
local medalLayout = Instance.new("UIListLayout")
medalLayout.FillDirection = Enum.FillDirection.Horizontal
medalLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
medalLayout.VerticalAlignment = Enum.VerticalAlignment.Bottom
medalLayout.SortOrder = Enum.SortOrder.LayoutOrder
medalLayout.Padding = UDim.new(0, 8)
medalLayout.Parent = medalRow
local medalToken = 0

local function medalBadge(id: string, order: number): (Frame?, UIScale?)
	local medal = Medals.List[id]
	if not medal then
		return nil, nil
	end
	local holder = box({
		Size = UDim2.fromOffset(92, 98),
		BackgroundTransparency = 1,
		LayoutOrder = order,
		Parent = medalRow,
	})
	local scale = Instance.new("UIScale")
	scale.Scale = 0
	scale.Parent = holder
	local badge = box({
		Size = UDim2.fromOffset(60, 60),
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 2),
		BackgroundColor3 = medal.Color,
		Parent = holder,
	})
	corner(badge, UDim.new(0.5, 0))
	outlineStroke(badge, 3, WHITE)
	-- A little shine across the top
	local shine = Instance.new("UIGradient")
	shine.Rotation = 90
	shine.Color = ColorSequence.new(medal.Color:Lerp(WHITE, 0.45), medal.Color:Lerp(Color3.new(0, 0, 0), 0.15))
	shine.Parent = badge
	label({
		Size = UDim2.fromScale(1, 1),
		Text = medal.Icon,
		TextSize = 32,
		TextStrokeTransparency = 1,
		Parent = badge,
	})
	label({
		Size = UDim2.new(1, 0, 0, 34),
		Position = UDim2.fromOffset(0, 64),
		Text = string.upper(medal.Name),
		TextSize = 14,
		TextWrapped = true,
		TextColor3 = medal.Color:Lerp(WHITE, 0.55),
		TextStrokeTransparency = 0.1,
		Parent = holder,
	})
	return holder, scale
end

medalRemote.OnClientEvent:Connect(function(ids: any)
	if typeof(ids) ~= "table" then
		return
	end
	medalToken += 1
	local token = medalToken
	for _, child in medalRow:GetChildren() do
		if child:IsA("Frame") then
			child:Destroy()
		end
	end
	local shown = 0
	for _, id in ids do
		if typeof(id) == "string" and shown < 6 then
			local holder, scale = medalBadge(id, shown)
			if holder and scale then
				local delay = shown * 0.13
				shown += 1
				local pitch = 1 + shown * 0.12
				task.delay(delay, function()
					if medalToken == token and scale.Parent then
						tween(scale, 0.28, { Scale = 1 }, Enum.EasingStyle.Back)
						ClientVfx.sound(HIT_SOUND, nil, 0.35, pitch)
					end
				end)
			end
		end
	end
	task.delay(2.6 + shown * 0.13, function()
		if medalToken ~= token then
			return
		end
		for _, holder in medalRow:GetChildren() do
			local scale = holder:FindFirstChildOfClass("UIScale")
			if scale then
				tween(scale, 0.3, { Scale = 0 }, Enum.EasingStyle.Back)
			end
		end
		task.wait(0.35)
		if medalToken == token then
			for _, child in medalRow:GetChildren() do
				if child:IsA("Frame") then
					child:Destroy()
				end
			end
		end
	end)
end)

---------------------------------------------------------------- Killstreak meter (left side, above the level)

-- How many kills you have since you were last eaten (attribute Streak,
-- set by the server). The bar fills toward the streak medals at 5, 10
-- and 15, which are shown beside it.
local STREAK_TOP = Medals.StreakSteps[#Medals.StreakSteps]
local streakMeter = box({
	Size = UDim2.fromOffset(110, 168),
	AnchorPoint = Vector2.new(0, 1),
	Position = UDim2.new(0, 20, 1, -176),
	BackgroundTransparency = 1,
	Visible = false,
})
local streakGroup = Instance.new("CanvasGroup")
streakGroup.Size = UDim2.fromScale(1, 1)
streakGroup.BackgroundTransparency = 1
streakGroup.GroupTransparency = 1
streakGroup.Parent = streakMeter
local streakNumber = label({
	Size = UDim2.fromOffset(52, 34),
	Position = UDim2.fromOffset(0, 0),
	Text = "0",
	TextSize = 30,
	TextColor3 = GOLD,
	TextStrokeTransparency = 0,
	Parent = streakGroup,
})
local streakNumberScale = Instance.new("UIScale")
streakNumberScale.Parent = streakNumber
label({
	Size = UDim2.fromOffset(52, 14),
	Position = UDim2.fromOffset(0, 32),
	Text = "STREAK",
	TextSize = 12,
	TextStrokeTransparency = 0.2,
	Parent = streakGroup,
})
local BAR_HEIGHT = 112
local streakBar = box({
	Size = UDim2.fromOffset(16, BAR_HEIGHT),
	Position = UDim2.fromOffset(18, 52),
	BackgroundColor3 = Color3.fromRGB(30, 26, 34),
	BackgroundTransparency = 0.2,
	Parent = streakGroup,
})
corner(streakBar, UDim.new(0.5, 0))
outlineStroke(streakBar, 1.5, Color3.fromRGB(15, 12, 18))
local streakFill = box({
	Size = UDim2.fromScale(1, 0),
	AnchorPoint = Vector2.new(0, 1),
	Position = UDim2.fromScale(0, 1),
	BackgroundColor3 = WHITE,
	Parent = streakBar,
})
corner(streakFill, UDim.new(0.5, 0))
local fillColors = Instance.new("UIGradient")
fillColors.Rotation = -90 -- yellow at the bottom, red at the top
fillColors.Color = ColorSequence.new(Color3.fromRGB(255, 220, 80), Color3.fromRGB(255, 70, 50))
fillColors.Parent = streakFill
type StreakStep = { Kills: number, Icon: TextLabel, Count: TextLabel }
local streakSteps: { StreakStep } = {}
for _, kills in Medals.StreakSteps do
	local y = 52 + BAR_HEIGHT * (1 - kills / STREAK_TOP)
	box({
		Size = UDim2.fromOffset(16, 2),
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.fromOffset(18, y),
		BackgroundColor3 = WHITE,
		BackgroundTransparency = 0.3,
		ZIndex = 2,
		Parent = streakGroup,
	})
	local medalId = Medals.forStreak(kills)
	local medal = if medalId then Medals.List[medalId] else nil
	local icon = label({
		Size = UDim2.fromOffset(26, 26),
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.fromOffset(40, y),
		Text = if medal then medal.Icon else "",
		TextSize = 20,
		TextStrokeTransparency = 1,
		Parent = streakGroup,
	})
	local count = label({
		Size = UDim2.fromOffset(30, 18),
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.fromOffset(68, y),
		Text = tostring(kills),
		TextSize = 14,
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = streakGroup,
	})
	table.insert(streakSteps, { Kills = kills, Icon = icon, Count = count })
end

local shownStreak = 0
local function updateStreak()
	local value = player:GetAttribute("Streak")
	local streakNow = if typeof(value) == "number" then value else 0
	local inMatch = ReplicatedStorage:GetAttribute("RoundState") == "Playing" and not player:GetAttribute("InLobby")
	local show = inMatch and streakNow > 0
	if show then
		streakMeter.Visible = true
		tween(streakGroup, 0.25, { GroupTransparency = 0 })
	else
		tween(streakGroup, 0.4, { GroupTransparency = 1 })
	end
	streakNumber.Text = tostring(streakNow)
	if streakNow > shownStreak then
		streakNumberScale.Scale = 1.5
		tween(streakNumberScale, 0.25, { Scale = 1 }, Enum.EasingStyle.Back)
	end
	shownStreak = streakNow
	tween(streakFill, 0.3, { Size = UDim2.fromScale(1, math.clamp(streakNow / STREAK_TOP, 0, 1)) })
	for _, step in streakSteps do
		local reached = streakNow >= step.Kills
		step.Icon.TextTransparency = if reached then 0 else 0.55
		step.Count.TextColor3 = if reached then GOLD else Color3.fromRGB(200, 200, 210)
	end
end
player:GetAttributeChangedSignal("Streak"):Connect(updateStreak)
player:GetAttributeChangedSignal("InLobby"):Connect(updateStreak)
ReplicatedStorage:GetAttributeChangedSignal("RoundState"):Connect(updateStreak)
updateStreak()

---------------------------------------------------------------- Getting hit: red flash and direction arrows

type Indicator = { Frame: Frame, Source: Vector3, Start: number }
local indicators: { Indicator } = {}
local INDICATOR_TIME = 1.3

damaged.OnClientEvent:Connect(function(source: any, amount: any)
	local hit = if typeof(amount) == "number" then amount else 20
	-- The Flashes setting (Reduced) keeps the red edges softer
	damageFlash = math.max(damageFlash, math.clamp(hit / 50, 0.35, 0.9) * (0.4 + 0.6 * Prefs.flashScale()))
	local camera = workspace.CurrentCamera
	if typeof(source) ~= "Vector3" or not camera or (camera.CFrame.Position - source).Magnitude < 3 then
		return
	end
	-- Reuse an arrow if it's the same attacker
	for _, indicator in indicators do
		if (indicator.Source - source).Magnitude < 6 then
			indicator.Source = source
			indicator.Start = os.clock()
			return
		end
	end
	local frame = box({
		Size = UDim2.fromOffset(70, 10),
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundColor3 = RED,
	})
	corner(frame, UDim.new(0.5, 0))
	outlineStroke(frame, 1.5, Color3.fromRGB(255, 230, 230))
	table.insert(indicators, { Frame = frame, Source = source, Start = os.clock() })
end)

---------------------------------------------------------------- Status warnings and sugar pouring

local statusLabel = label({
	Size = UDim2.fromOffset(400, 30),
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.7),
	TextSize = 24,
	TextStrokeTransparency = 0,
	Text = "",
})
local STATUSES = {
	{ Attribute = "BurnUntil", Text = "ON FIRE!", Color = WeaponConfig.EffectColors.Burn },
	{ Attribute = "RootUntil", Text = "STUCK IN GUM!", Color = WeaponConfig.EffectColors.Root },
	{ Attribute = "SlowUntil", Text = "FROZEN!", Color = WeaponConfig.EffectColors.Slow },
	{ Attribute = "SlipUntil", Text = "SLIPPED!", Color = WeaponConfig.EffectColors.Slip },
}

local pourBar = box({
	Size = UDim2.fromOffset(200, 12),
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.66),
	BackgroundColor3 = Color3.fromRGB(30, 25, 30),
	BackgroundTransparency = 0.3,
	Visible = false,
})
corner(pourBar, UDim.new(0.5, 0))
local pourFill = box({ Size = UDim2.fromScale(0, 1), BackgroundColor3 = SUGAR_PINK, Parent = pourBar })
corner(pourFill, UDim.new(0.5, 0))
label({
	Size = UDim2.new(1, 0, 0, 22),
	Position = UDim2.fromOffset(0, -26),
	Text = "Pouring sugar...",
	TextSize = 18,
	Parent = pourBar,
})

---------------------------------------------------------------- Health and coins (bottom left)

-- Rivals style: a long, slim green bar along the bottom-left, with the
-- number just past its end
local HEALTH_GREEN = Color3.fromRGB(110, 230, 80)
local healthBack = box({
	Size = UDim2.fromOffset(300, 16),
	Position = UDim2.new(0, 20, 1, -34),
	BackgroundColor3 = Color3.fromRGB(25, 30, 45),
	BackgroundTransparency = 0.3,
})
corner(healthBack, UDim.new(0.5, 0))
outlineStroke(healthBack, 2, Color3.fromRGB(15, 18, 30))
local healthTrail = box({ Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(255, 225, 225), Parent = healthBack })
corner(healthTrail, UDim.new(0.5, 0))
local healthFill = box({ Size = UDim2.fromScale(1, 1), BackgroundColor3 = HEALTH_GREEN, Parent = healthBack })
corner(healthFill, UDim.new(0.5, 0))
-- A light top half makes the bar look rounded and glossy
local healthShine = Instance.new("UIGradient")
healthShine.Rotation = 90
healthShine.Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(185, 185, 185))
healthShine.Parent = healthFill
local healthText = label({
	Size = UDim2.fromOffset(60, 24),
	AnchorPoint = Vector2.new(0, 0.5),
	Position = UDim2.new(1, 10, 0.5, 0),
	TextXAlignment = Enum.TextXAlignment.Left,
	Text = "",
	TextSize = 22,
	TextStrokeTransparency = 0.2,
	ZIndex = 2,
	Parent = healthBack,
})
local trailFraction = 1

local function myHumanoid(): Humanoid?
	local character = player.Character
	return character and character:FindFirstChildOfClass("Humanoid")
end

local coinsLabel = label({
	Size = UDim2.fromOffset(260, 26),
	Position = UDim2.new(0, 20, 1, -80),
	TextSize = 22,
	TextXAlignment = Enum.TextXAlignment.Left,
	TextColor3 = Color3.fromRGB(255, 215, 80),
	Text = "",
})
task.spawn(function()
	local leaderstats = player:WaitForChild("leaderstats")
	local coins = leaderstats:WaitForChild(GameConfig.CurrencyName) :: IntValue
	local last = coins.Value
	local function update()
		coinsLabel.Text = coins.Value .. " " .. GameConfig.CurrencyName
		local gained = coins.Value - last
		last = coins.Value
		if gained > 0 then
			-- Little "+10" that floats up
			local pop = label({
				Size = UDim2.fromOffset(120, 26),
				Position = UDim2.new(0, 170, 1, -80),
				TextSize = 22,
				TextColor3 = Color3.fromRGB(255, 230, 120),
				Text = "+" .. gained,
			})
			tween(pop, 1, { Position = UDim2.new(0, 170, 1, -120), TextTransparency = 1, TextStrokeTransparency = 1 })
			task.delay(1, function()
				pop:Destroy()
			end)
		end
	end
	coins.Changed:Connect(update)
	update()
end)

---------------------------------------------------------------- Level and XP (bottom left, above coins)

local XP_BLUE = Color3.fromRGB(90, 200, 255)
local levelBadge = box({
	Size = UDim2.fromOffset(58, 28),
	Position = UDim2.new(0, 20, 1, -152),
	BackgroundColor3 = Color3.fromRGB(30, 30, 35),
	BackgroundTransparency = 0.2,
})
corner(levelBadge, UDim.new(0, 8))
outlineStroke(levelBadge, 2, GOLD)
local levelText = label({
	Size = UDim2.fromScale(1, 1),
	TextSize = 18,
	TextColor3 = GOLD,
	Text = "LV 1",
	Parent = levelBadge,
})
local xpBack = box({
	Size = UDim2.fromOffset(190, 10),
	Position = UDim2.new(0, 86, 1, -136),
	BackgroundColor3 = Color3.fromRGB(30, 30, 35),
	BackgroundTransparency = 0.25,
})
corner(xpBack, UDim.new(0.5, 0))
outlineStroke(xpBack, 1.5)
local xpFill = box({ Size = UDim2.fromScale(0, 1), BackgroundColor3 = XP_BLUE, Parent = xpBack })
corner(xpFill, UDim.new(0.5, 0))
local xpText = label({
	Size = UDim2.fromOffset(190, 18),
	Position = UDim2.new(0, 86, 1, -156),
	TextSize = 14,
	TextXAlignment = Enum.TextXAlignment.Left,
	TextColor3 = Color3.fromRGB(200, 235, 255),
	Text = "",
})

local function updateLevel()
	local level = player:GetAttribute("Level")
	local xp = player:GetAttribute("XP")
	local needed = player:GetAttribute("XPNeeded")
	if typeof(level) ~= "number" or typeof(xp) ~= "number" or typeof(needed) ~= "number" or needed <= 0 then
		return
	end
	levelText.Text = "LV " .. level
	xpText.Text = string.format("%d / %d XP", xp, needed)
	tween(xpFill, 0.35, { Size = UDim2.fromScale(math.clamp(xp / needed, 0, 1), 1) })
end
for _, name in { "Level", "XP", "XPNeeded" } do
	player:GetAttributeChangedSignal(name):Connect(updateLevel)
end
updateLevel()

-- "+100 XP" that floats up beside the bar
xpGained.OnClientEvent:Connect(function(amount: any, reason: any)
	if typeof(amount) ~= "number" then
		return
	end
	local words = if reason == "Win" then " WIN" elseif reason == "Match" then " MATCH" else ""
	local pop = label({
		Size = UDim2.fromOffset(160, 22),
		Position = UDim2.new(0, 286, 1, -142),
		TextSize = 18,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = XP_BLUE,
		Text = string.format("+%d XP%s", amount, words),
	})
	tween(pop, 1.2, { Position = UDim2.new(0, 286, 1, -182), TextTransparency = 1, TextStrokeTransparency = 1 })
	task.delay(1.2, function()
		pop:Destroy()
	end)
end)

-- LEVEL UP: a banner with the perk you rolled
local levelBanner = label({
	Size = UDim2.fromOffset(700, 54),
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.24),
	TextSize = 46,
	TextColor3 = GOLD,
	TextStrokeTransparency = 0,
	TextTransparency = 1,
	Text = "",
})
local levelScale = Instance.new("UIScale")
levelScale.Parent = levelBanner
local perkLine = label({
	Size = UDim2.fromOffset(760, 30),
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.24),
	TextSize = 26,
	TextStrokeTransparency = 0,
	TextTransparency = 1,
	Text = "",
})
perkLine.Position = UDim2.new(0.5, 0, 0.24, 44)
local noteLine = label({
	Size = UDim2.fromOffset(760, 22),
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.new(0.5, 0, 0.24, 74),
	TextSize = 17,
	TextColor3 = Color3.fromRGB(230, 230, 240),
	TextStrokeTransparency = 0.2,
	TextTransparency = 1,
	Text = "",
})
local levelToken = 0
levelUp.OnClientEvent:Connect(function(level: any, perkName: any, rarity: any, upgraded: any, coins: any)
	if typeof(level) ~= "number" or typeof(perkName) ~= "string" or typeof(rarity) ~= "number" then
		return
	end
	levelToken += 1
	local token = levelToken
	local perk = Perks.List[perkName]
	local icon = if perk then perk.Icon .. " " else ""
	local rarityName = Perks.RarityNames[rarity] or "Common"
	levelBanner.Text = "LEVEL UP!  LV " .. level
	if upgraded then
		perkLine.Text = string.format("%s%s is now %s!", icon, perkName, string.upper(rarityName))
		perkLine.TextColor3 = Perks.RarityColors[rarity] or WHITE
		noteLine.Text = "Rarer perks are stronger. It works from your next spawn."
	else
		perkLine.Text = string.format("%s%s rolled %s", icon, perkName, rarityName)
		perkLine.TextColor3 = Color3.fromRGB(220, 220, 230)
		noteLine.Text = string.format("You already have that or better: +%d %s", if typeof(coins) == "number" then coins else 0, string.lower(GameConfig.CurrencyName))
	end
	for _, item in { levelBanner, perkLine, noteLine } do
		item.TextTransparency = 0
		item.TextStrokeTransparency = if item == noteLine then 0.2 else 0
	end
	levelScale.Scale = 1.6
	tween(levelScale, 0.35, { Scale = 1 }, Enum.EasingStyle.Back)
	ClientVfx.sound(HIT_SOUND, nil, 0.5, 1.2)
	task.delay(0.15, function()
		ClientVfx.sound(HIT_SOUND, nil, 0.5, 1.6)
	end)
	task.delay(3.5, function()
		if levelToken == token then
			for _, item in { levelBanner, perkLine, noteLine } do
				tween(item, 0.5, { TextTransparency = 1, TextStrokeTransparency = 1 })
			end
		end
	end)
end)

---------------------------------------------------------------- Sugar ability (bottom, left of the weapons)

local sugarBox = box({
	Size = UDim2.fromOffset(74, 74),
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, -201, 1, -26), -- left of the weapon pictures (Hotbar)
	BackgroundColor3 = Color3.fromRGB(255, 245, 250),
	BackgroundTransparency = 0,
})
corner(sugarBox, UDim.new(0, 10))
local sugarStroke = outlineStroke(sugarBox, 3, SUGAR_PINK)
local sugarIcon = box({
	Size = UDim2.fromOffset(30, 40),
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.42),
	BackgroundColor3 = WHITE,
	Rotation = -12,
	Parent = sugarBox,
})
corner(sugarIcon, UDim.new(0, 3))
outlineStroke(sugarIcon, 2, Color3.fromRGB(200, 90, 140))
box({ Size = UDim2.new(1, 0, 0, 10), Position = UDim2.fromScale(0, 0.3), BackgroundColor3 = SUGAR_PINK, Parent = sugarIcon })
label({
	Size = UDim2.new(1, 0, 0, 16),
	Position = UDim2.new(0, 0, 1, -18),
	Text = "SUGAR",
	TextSize = 14,
	TextColor3 = Color3.fromRGB(200, 70, 130),
	TextStrokeTransparency = 1,
	Parent = sugarBox,
})
label({
	Size = UDim2.fromOffset(30, 20),
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 1, 2),
	Text = "H",
	TextSize = 18,
	TextStrokeTransparency = 0.2,
	ZIndex = 3,
	Parent = sugarBox,
})
local sugarShade = box({
	Size = UDim2.fromScale(1, 0),
	BackgroundColor3 = Color3.fromRGB(20, 15, 25),
	BackgroundTransparency = 0.35,
	ZIndex = 2,
	Parent = sugarBox,
})
corner(sugarShade, UDim.new(0, 10))
local sugarTime = label({
	Size = UDim2.fromScale(1, 1),
	Text = "",
	TextSize = 30,
	TextStrokeTransparency = 0,
	ZIndex = 3,
	Parent = sugarBox,
})
local sugarWasReady = true

---------------------------------------------------------------- Abilities (bottom middle, right of the weapons)

-- Three boxes, one for each ability key (Q, E, X): a picture of it, and a
-- shade that drains while it recharges
-- Rivals style: glossy cyan squares with a dark blue rim, the key under each
local GRENADE_ORANGE = Color3.fromRGB(20, 60, 135) -- rim while ready (name kept for the code below)
local ABILITY_TOP = Color3.fromRGB(120, 225, 255)
local ABILITY_BOTTOM = Color3.fromRGB(25, 135, 235)
type AbilityBox = {
	Box: Frame,
	Stroke: UIStroke,
	Icon: ViewportFrame,
	Name: TextLabel,
	Shade: Frame,
	Time: TextLabel,
	Shown: string?,
	WasReady: boolean,
}
local abilityBoxes: { AbilityBox } = {}
for slot, key in WeaponConfig.AbilityKeys do
	local abilityBox = box({
		Size = UDim2.fromOffset(74, 74),
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 201 + (slot - 1) * 82, 1, -26), -- right of the weapon pictures (Hotbar)
		BackgroundColor3 = WHITE,
		BackgroundTransparency = 0,
	})
	corner(abilityBox, UDim.new(0, 10))
	local stroke = outlineStroke(abilityBox, 3, GRENADE_ORANGE)
	local gloss = Instance.new("UIGradient")
	gloss.Rotation = 90
	gloss.Color = ColorSequence.new(ABILITY_TOP, ABILITY_BOTTOM)
	gloss.Parent = abilityBox
	-- Thin light rim just inside the dark one
	local innerRim = box({
		Size = UDim2.new(1, -6, 1, -6),
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		BackgroundTransparency = 1,
		Parent = abilityBox,
	})
	corner(innerRim, UDim.new(0, 8))
	outlineStroke(innerRim, 1.5, Color3.fromRGB(215, 245, 255)).Transparency = 0.3
	local icon = Instance.new("ViewportFrame")
	icon.Size = UDim2.fromOffset(52, 46)
	icon.AnchorPoint = Vector2.new(0.5, 0.5)
	icon.Position = UDim2.fromScale(0.5, 0.4)
	WeaponPicture.setup(icon)
	icon.Parent = abilityBox
	local nameLabel = label({
		Size = UDim2.new(1, -4, 0, 16),
		Position = UDim2.new(0, 2, 1, -18),
		Text = "",
		TextSize = 13,
		TextScaled = true,
		TextColor3 = WHITE,
		TextStrokeTransparency = 1,
		Visible = false, -- Rivals shows just the picture; the name is in the loadout
		Parent = abilityBox,
	})
	label({
		Size = UDim2.fromOffset(30, 20),
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 1, 2),
		Text = key,
		TextSize = 18,
		TextStrokeTransparency = 0.2,
		ZIndex = 3,
		Parent = abilityBox,
	})
	local shade = box({
		Size = UDim2.fromScale(1, 0),
		BackgroundColor3 = Color3.fromRGB(10, 20, 45),
		BackgroundTransparency = 0.35,
		ZIndex = 2,
		Parent = abilityBox,
	})
	corner(shade, UDim.new(0, 10))
	local timeLabel = label({
		Size = UDim2.fromScale(1, 1),
		Text = "",
		TextSize = 30,
		TextStrokeTransparency = 0,
		ZIndex = 3,
		Parent = abilityBox,
	})
	table.insert(abilityBoxes, {
		Box = abilityBox,
		Stroke = stroke,
		Icon = icon,
		Name = nameLabel,
		Shade = shade,
		Time = timeLabel,
		Shown = nil,
		WasReady = true,
	})
end

---------------------------------------------------------------- Weapon and ammo (bottom right)

local weaponLabel = label({
	Size = UDim2.fromOffset(360, 26),
	AnchorPoint = Vector2.new(1, 1),
	Position = UDim2.new(1, -20, 1, -150),
	TextSize = 22,
	TextXAlignment = Enum.TextXAlignment.Right,
	Text = "",
})
local ammoLabel = label({
	Size = UDim2.fromOffset(360, 44),
	AnchorPoint = Vector2.new(1, 1),
	Position = UDim2.new(1, -20, 1, -106),
	TextSize = 40,
	TextXAlignment = Enum.TextXAlignment.Right,
	Text = "",
})

-- Controls help (left side): the list shows for a few seconds after you
-- join, then fades away (or click its X). Every key is listed in the lobby
-- under SETTINGS > CONTROLS.
local HELP_SECONDS = 12
local helpUntil = os.clock() + HELP_SECONDS
local helpPanel = Instance.new("CanvasGroup")
helpPanel.Size = UDim2.fromOffset(590, 96)
helpPanel.AnchorPoint = Vector2.new(0, 0.5)
helpPanel.Position = UDim2.new(0, 20, 0.5, 30)
helpPanel.BackgroundColor3 = Color3.fromRGB(20, 18, 26)
helpPanel.BackgroundTransparency = 0.35
helpPanel.BorderSizePixel = 0
helpPanel.Parent = gui
corner(helpPanel, UDim.new(0, 10))
label({
	Size = UDim2.new(1, -54, 1, -8),
	Position = UDim2.fromOffset(12, 4),
	TextSize = 15,
	TextXAlignment = Enum.TextXAlignment.Left,
	TextTransparency = 0.1,
	Text = "Click: fire   Right-click: aim   R: reload   1-3 or scroll: weapons   F: quick melee\n"
		.. "Q, E, X: abilities   H: sugar heal   Tab: scoreboard   Perks: Shift dash, double jump\n"
		.. "C/Ctrl: tap to crouch (slide when running), hold to lie down   G: emotes\n"
		.. "Lobby: B store, L loadout, V vote, P play.   All the keys: SETTINGS > CONTROLS",
	Parent = helpPanel,
})
local helpClose = Instance.new("TextButton")
helpClose.Size = UDim2.fromOffset(30, 30)
helpClose.AnchorPoint = Vector2.new(1, 0)
helpClose.Position = UDim2.new(1, -8, 0, 8)
helpClose.BackgroundColor3 = Color3.fromRGB(220, 80, 70)
helpClose.BorderSizePixel = 0
helpClose.Font = FONT
helpClose.Text = "X"
helpClose.TextSize = 18
helpClose.TextColor3 = WHITE
helpClose.Parent = helpPanel
corner(helpClose, UDim.new(0, 8))

helpClose.MouseButton1Click:Connect(function()
	helpUntil = 0
end)

---------------------------------------------------------------- Every frame

local function updateFrame(dt: number)
	local camera = workspace.CurrentCamera
	if not camera then
		return
	end
	local now = os.clock()
	local serverNow = workspace:GetServerTimeNow()
	local viewport = camera.ViewportSize
	local humanoid = myHumanoid()
	local character = player.Character
	local alive = humanoid ~= nil and humanoid.Health > 0
	local stats = myStats()

	-- Snipers get the scope once they're aimed in (the crosshair is drawn
	-- by Crosshair.client.luau)
	local scoped = FpsState.aiming and stats ~= nil and stats.Zoom == true and FpsState.aimAmount > 0.85
	scope.Visible = scoped and alive
	if scoped then
		local size = viewport.Y * 0.92
		lens.Size = UDim2.fromOffset(size, size)
		local barWidth = (viewport.X - size) / 2 + 2
		leftBar.Size = UDim2.fromOffset(barWidth, viewport.Y)
		rightBar.Size = UDim2.fromOffset(barWidth, viewport.Y)
		rightBar.Position = UDim2.fromScale(1, 0)
	end

	-- Hit marker fades out
	local hitAge = now - hitShownAt
	local hitAlpha = math.clamp((hitAge - 0.08) / 0.2, 0, 1)
	for _, line in hitLines do
		line.BackgroundTransparency = hitAlpha
	end

	-- Edges: red when hit, pulsing when low, tinted by status effects
	damageFlash = math.max(0, damageFlash - dt * 1.4)
	local edgeAlpha = damageFlash
	local edgeColor = RED
	local calm = Prefs.flashScale() < 1 -- Flashes: Reduced means no pulsing edges
	local statusText, statusColor = "", WHITE
	if character and alive then
		for _, status in STATUSES do
			local untilTime = character:GetAttribute(status.Attribute)
			if typeof(untilTime) == "number" and untilTime > serverNow then
				statusText, statusColor = status.Text, status.Color
				break
			end
		end
		local healing = (character:GetAttribute("SugarHealUntil") or 0) > serverNow
		if statusText ~= "" and damageFlash < 0.25 then
			edgeColor = statusColor
			edgeAlpha = math.max(edgeAlpha, 0.3 + (if calm then 0 else 0.08 * math.sin(now * 8)))
		elseif healing and damageFlash < 0.2 then
			edgeColor = SUGAR_PINK
			edgeAlpha = math.max(edgeAlpha, 0.18)
			statusText, statusColor = "SUGAR RUSH: HEALING", SUGAR_PINK
		end
		if humanoid and humanoid.Health / humanoid.MaxHealth < 0.3 then
			edgeAlpha = math.max(edgeAlpha, 0.3 + (if calm then 0 else 0.12 * math.sin(now * 6)))
		end
	end
	for _, edge in edges do
		edge.BackgroundColor3 = edgeColor
		edge.BackgroundTransparency = 1 - math.clamp(edgeAlpha, 0, 0.85)
	end
	statusLabel.Text = statusText
	statusLabel.TextColor3 = statusColor

	-- Arrows pointing at whoever hit you
	for i = #indicators, 1, -1 do
		local indicator = indicators[i]
		local age = now - indicator.Start
		if age > INDICATOR_TIME or not alive then
			indicator.Frame:Destroy()
			table.remove(indicators, i)
		else
			local relative = camera.CFrame:PointToObjectSpace(indicator.Source)
			local angle = math.atan2(relative.X, -relative.Z)
			local radius = math.min(viewport.X, viewport.Y) * 0.16
			indicator.Frame.Position = UDim2.new(0.5, math.sin(angle) * radius, 0.5, -math.cos(angle) * radius)
			indicator.Frame.Rotation = math.deg(angle)
			indicator.Frame.BackgroundTransparency = math.clamp((age - 0.6) / (INDICATOR_TIME - 0.6), 0, 1)
		end
	end

	-- Health bar, with a light trail that catches up after damage
	if humanoid then
		local fraction = math.clamp(humanoid.Health / math.max(humanoid.MaxHealth, 1), 0, 1)
		trailFraction = if trailFraction > fraction then trailFraction - dt * 0.6 else fraction
		trailFraction = math.max(trailFraction, fraction)
		healthFill.Size = UDim2.fromScale(fraction, 1)
		healthTrail.Size = UDim2.fromScale(trailFraction, 1)
		local healing = character ~= nil and (character:GetAttribute("SugarHealUntil") or 0) > serverNow
		healthFill.BackgroundColor3 = if healing
			then SUGAR_PINK
			elseif fraction > 0.5 then HEALTH_GREEN
			else Color3.fromRGB(235, 60, 55):Lerp(HEALTH_GREEN, fraction * 2)
		healthText.Text = tostring(math.ceil(humanoid.Health))
	end

	-- Lobby: the vote menu sits at the bottom, so the ability boxes hide
	local inLobby = ReplicatedStorage:GetAttribute("RoundState") == "Intermission" or player:GetAttribute("InLobby") == true
	sugarBox.Visible = alive and not inLobby
	-- Controls list: fades out over its last second
	local helpLeft = helpUntil - now
	helpPanel.Visible = helpLeft > 0
	helpPanel.GroupTransparency = if helpLeft < 1 then 1 - math.max(helpLeft, 0) else 0

	-- Sugar ability: cooldown shade and seconds
	local readyAt = if character then character:GetAttribute("SugarReadyAt") or 0 else 0
	local left = math.max(0, readyAt - serverNow)
	local ready = left <= 0
	-- (the Sugar Rush perk makes the whole wait shorter)
	local sugarTotal = if character then (character:GetAttribute("SugarCooldownTotal") :: number?) else nil
	sugarShade.Size = UDim2.fromScale(1, if ready then 0 else math.clamp(left / (sugarTotal or GameConfig.Sugar.Cooldown), 0, 1))
	sugarTime.Text = if ready then "" else tostring(math.ceil(left))
	sugarStroke.Color = if ready then SUGAR_PINK else Color3.fromRGB(90, 80, 95)
	if ready and not sugarWasReady then
		-- Ready again: a little pop
		local pop = Instance.new("UIScale")
		pop.Scale = 1.25
		pop.Parent = sugarBox
		tween(pop, 0.25, { Scale = 1 }, Enum.EasingStyle.Back)
		task.delay(0.3, function()
			pop:Destroy()
		end)
	end
	sugarWasReady = ready

	pourBar.Visible = FpsState.pouring
	if FpsState.pouring then
		pourFill.Size = UDim2.fromScale(math.clamp((now - FpsState.pourStarted) / GameConfig.Sugar.PourTime, 0, 1), 1)
	end

	-- Abilities (Q, E, X): each one's picture, and a shade that drains while it recharges
	for slot, ability in abilityBoxes do
		local abilityName = if character then character:GetAttribute("Ability" .. slot .. "Name") else nil
		ability.Box.Visible = alive and not inLobby and typeof(abilityName) == "string"
		if ability.Box.Visible then
			local name = abilityName :: string
			if ability.Shown ~= name then
				ability.Shown = name
				WeaponPicture.show(ability.Icon, name, 1, 1.15)
			end
			ability.Name.Text = string.upper(name)
			local weapon = WeaponConfig.Weapons[name]
			local abilityReadyAt = (character :: Model):GetAttribute("Ability" .. slot .. "ReadyAt") or 0
			local abilityLeft = math.max(0, abilityReadyAt - serverNow)
			local abilityReady = abilityLeft <= 0
			-- (the Second Helping perk makes the whole wait shorter)
			local total = ((character :: Model):GetAttribute("Ability" .. slot .. "Total") :: number?) or (weapon and weapon.AbilityCooldown) or 12
			ability.Shade.Size = UDim2.fromScale(1, if abilityReady then 0 else math.clamp(abilityLeft / total, 0, 1))
			ability.Time.Text = if abilityReady then "" else tostring(math.ceil(abilityLeft))
			ability.Stroke.Color = if abilityReady then GRENADE_ORANGE else Color3.fromRGB(60, 66, 84)
			if abilityReady and not ability.WasReady then
				-- Ready again: a little pop
				local pop = Instance.new("UIScale")
				pop.Scale = 1.25
				pop.Parent = ability.Box
				tween(pop, 0.25, { Scale = 1 }, Enum.EasingStyle.Back)
				task.delay(0.3, function()
					pop:Destroy()
				end)
			end
			ability.WasReady = abilityReady
		end
	end

	-- Weapon name and ammo
	local tool = FpsState.tool
	if not tool or not stats then
		weaponLabel.Text = ""
		ammoLabel.Text = ""
	else
		weaponLabel.Text = stats.RarityName .. " " .. tool.Name
		weaponLabel.TextColor3 = stats.RarityColor
		local ammo = if FpsState.ammo ~= nil then FpsState.ammo else tool:GetAttribute("Ammo")
		if tool:GetAttribute("Reloading") then
			ammoLabel.Text = "Reloading..."
			ammoLabel.TextColor3 = Color3.fromRGB(255, 220, 120)
		elseif ammo ~= nil then
			ammoLabel.Text = ammo .. " | " .. (tool:GetAttribute("MagSize") or ammo)
			ammoLabel.TextColor3 = if ammo == 0 then Color3.fromRGB(255, 90, 80) else WHITE
		else
			ammoLabel.Text = ""
		end
	end
end
RunService.RenderStepped:Connect(updateFrame)

player.CharacterAdded:Connect(function()
	damageFlash = 0
	trailFraction = 1
end)

---------------------------------------------------------------- Round info (top middle)

local roundLabel = label({
	Size = UDim2.fromOffset(760, 40),
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 10),
	TextSize = 28,
	RichText = true,
})

local TEAM_COLORS: { [string]: Color3 } = {}
for _, info in GameConfig.Teams do
	TEAM_COLORS[info.Name] = info.Color
end
local function hex(color: Color3): string
	return string.format("#%02X%02X%02X", math.floor(color.R * 255), math.floor(color.G * 255), math.floor(color.B * 255))
end
local function teamText(name: string): string
	return string.format('<font color="%s">%s</font>', hex(TEAM_COLORS[name] or WHITE), string.upper(name))
end

-- "TEAM DEATHMATCH / You're on Team Ketchup" for a few seconds when a match starts
local startBanner = label({
	Size = UDim2.fromOffset(800, 110),
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.28),
	TextSize = 44,
	RichText = true,
	TextColor3 = Color3.fromRGB(255, 220, 90),
	Visible = false,
})
local startToken = 0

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

-- Rivals-style score panels during a match: [ blue score ][ timer ][ red score ]
-- as slanted glossy panels, with "First to 10!" on the left and the mode
-- name on the right. Team Deathmatch shows the two teams; Free-for-All
-- shows your kills (left) against the leader's (right).
local SLANT = 14 -- degrees the panel edges lean
local SCORE_SIZE = Vector2.new(150, 46)
local TIMER_SIZE = Vector2.new(132, 46)
local PANEL_DARK = Color3.fromRGB(14, 18, 34)
local FFA_YOU = Color3.fromRGB(45, 140, 255)
local FFA_LEADER = Color3.fromRGB(235, 45, 85)

local scoreBar = box({
	Name = "ScoreBar",
	Size = UDim2.fromOffset(SCORE_SIZE.X * 2 + TIMER_SIZE.X + 8, SCORE_SIZE.Y + 6),
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 8),
	BackgroundTransparency = 1,
	Visible = false,
})

-- A parallelogram: a tall rotated bar, cut to the panel's height by a
-- clipping frame (a CanvasGroup doesn't cut rotated children)
local function slantedPanel(size: Vector2, x: number, zIndex: number): UIGradient
	local group = Instance.new("Frame")
	group.BackgroundTransparency = 1
	group.BorderSizePixel = 0
	group.ClipsDescendants = true
	group.Size = UDim2.fromOffset(size.X, size.Y)
	group.AnchorPoint = Vector2.new(0.5, 0.5)
	group.Position = UDim2.new(0.5, x, 0.5, 0)
	group.ZIndex = zIndex
	group.Parent = scoreBar
	local angle = math.rad(SLANT)
	local width = (size.X - size.Y * math.tan(angle)) * math.cos(angle)
	local fill = box({
		Size = UDim2.fromOffset(width, size.Y * 3),
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Rotation = SLANT,
		BackgroundColor3 = WHITE,
		Parent = group,
	})
	local gradient = Instance.new("UIGradient")
	gradient.Rotation = 90 - SLANT -- straight down the screen
	gradient.Parent = fill
	return gradient
end

-- Each panel is a dark outline panel with the colored one just inside it
local function scorePanel(size: Vector2, x: number): UIGradient
	slantedPanel(size + Vector2.new(6, 6), x, 1).Color = ColorSequence.new(PANEL_DARK)
	return slantedPanel(size, x, 2)
end
local function panelShade(color: Color3): ColorSequence
	local light = color:Lerp(WHITE, 0.25)
	local dark = color:Lerp(Color3.new(0, 0, 0), 0.25)
	return ColorSequence.new({
		ColorSequenceKeypoint.new(0, light),
		ColorSequenceKeypoint.new(0.5, color),
		ColorSequenceKeypoint.new(1, dark),
	})
end

local leftX = -(SCORE_SIZE.X + TIMER_SIZE.X) / 2 - 2
local rightX = -leftX
local leftPanel = scorePanel(SCORE_SIZE, leftX)
local timerPanel = scorePanel(TIMER_SIZE, 0)
timerPanel.Color = ColorSequence.new(Color3.fromRGB(48, 56, 84), Color3.fromRGB(26, 32, 54))
local rightPanel = scorePanel(SCORE_SIZE, rightX)

local function panelText(x: number, width: number, size: number): TextLabel
	return label({
		Size = UDim2.fromOffset(width, SCORE_SIZE.Y),
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, x, 0.5, 0),
		TextSize = size,
		TextStrokeTransparency = 0.4,
		Text = "",
		ZIndex = 3,
		Parent = scoreBar,
	})
end
local leftScore = panelText(leftX, SCORE_SIZE.X - 20, 32)
local timerText = panelText(0, TIMER_SIZE.X - 16, 30)
local rightScore = panelText(rightX, SCORE_SIZE.X - 20, 32)
-- Small names inside the panels' outer ends (team names, or YOU / LEADER)
local function cornerCaption(x: number, align: Enum.TextXAlignment): TextLabel
	return label({
		Size = UDim2.fromOffset(SCORE_SIZE.X - 40, 14),
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, x, 1, -2),
		TextSize = 12,
		TextXAlignment = align,
		TextTransparency = 0.15,
		TextStrokeTransparency = 0.6,
		Text = "",
		ZIndex = 3,
		Parent = scoreBar,
	})
end
local leftCaption = cornerCaption(leftX, Enum.TextXAlignment.Left)
local rightCaption = cornerCaption(rightX, Enum.TextXAlignment.Right)

local SIDE_TEXT = Color3.fromRGB(232, 236, 245)
local goalText = label({
	Size = UDim2.fromOffset(220, 30),
	AnchorPoint = Vector2.new(1, 0.5),
	Position = UDim2.new(0, -12, 0.5, 0),
	TextSize = 24,
	TextXAlignment = Enum.TextXAlignment.Right,
	TextColor3 = SIDE_TEXT,
	TextStrokeTransparency = 0.5,
	Text = "",
	Parent = scoreBar,
})
local modeText = label({
	Size = UDim2.fromOffset(240, 30),
	AnchorPoint = Vector2.new(0, 0.5),
	Position = UDim2.new(1, 12, 0.5, 0),
	TextSize = 24,
	TextXAlignment = Enum.TextXAlignment.Left,
	TextColor3 = SIDE_TEXT,
	TextStrokeTransparency = 0.5,
	Text = "",
	Parent = scoreBar,
})

-- The best kill count of anyone but you (from the scoreboard list)
local function leaderKills(): number
	local raw = ReplicatedStorage:GetAttribute("Scoreboard")
	if typeof(raw) ~= "string" then
		return 0
	end
	local ok, list = pcall(function()
		return HttpService:JSONDecode(raw)
	end)
	local best = 0
	if ok and typeof(list) == "table" then
		for _, entry in list do
			if typeof(entry) == "table" and entry.Name ~= player.Name and typeof(entry.Kills) == "number" then
				best = math.max(best, entry.Kills)
			end
		end
	end
	return best
end

local function updateScoreBar(timeLeft: number)
	local raw = ReplicatedStorage:GetAttribute("TeamScores")
	local modeName = ReplicatedStorage:GetAttribute("ModeName") or "Free-for-All"
	timerText.Text = formatTime(timeLeft)
	timerText.TextColor3 = if timeLeft <= 30 then Color3.fromRGB(255, 110, 100) else WHITE
	modeText.Text = modeName
	if typeof(raw) == "string" then
		local ok, scores = pcall(function()
			return HttpService:JSONDecode(raw)
		end)
		scores = if ok and typeof(scores) == "table" then scores else {}
		local first, second = GameConfig.Teams[1], GameConfig.Teams[2]
		leftPanel.Color = panelShade(first.Color)
		rightPanel.Color = panelShade(second.Color)
		leftScore.Text = tostring(scores[first.Name] or 0)
		rightScore.Text = tostring(scores[second.Name] or 0)
		leftCaption.Text = string.upper(first.Name)
		rightCaption.Text = string.upper(second.Name)
		goalText.Text = string.format("First to %d!", GameConfig.TeamKillsToWin)
	else
		leftPanel.Color = panelShade(FFA_YOU)
		rightPanel.Color = panelShade(FFA_LEADER)
		leftScore.Text = tostring(myKills())
		rightScore.Text = tostring(leaderKills())
		leftCaption.Text = "YOU"
		rightCaption.Text = "LEADER"
		goalText.Text = string.format("First to %d!", GameConfig.KillsToWin)
	end
end

local function teamScoreText(): string?
	local raw = ReplicatedStorage:GetAttribute("TeamScores")
	if typeof(raw) ~= "string" then
		return nil
	end
	local scores = HttpService:JSONDecode(raw)
	local first, second = GameConfig.Teams[1].Name, GameConfig.Teams[2].Name
	return string.format("%s %d : %d %s", teamText(first), scores[first] or 0, scores[second] or 0, teamText(second))
end

local function updateRound()
	local state = ReplicatedStorage:GetAttribute("RoundState")
	local timeLeft = ReplicatedStorage:GetAttribute("TimeLeft") or 0
	local message = ReplicatedStorage:GetAttribute("Message") or ""
	-- (the label uses rich text, so "&" in a map name like "Bar & Diner" is escaped)
	local mapName = string.gsub(ReplicatedStorage:GetAttribute("MapName") or "Random", "&", "&amp;")
	scoreBar.Visible = state == "Playing" or state == "RoundOver"
	roundLabel.Visible = not scoreBar.Visible
	if state == "Playing" then
		updateScoreBar(timeLeft)
		banner.Visible = false
	elseif state == "RoundOver" then
		updateScoreBar(0)
		timerText.Text = "END"
		banner.Text = message
		banner.Visible = true
	else
		if message ~= "" then
			roundLabel.Text = "Lobby: " .. message -- waiting for someone to be ready
		else
			roundLabel.Text = string.format("Lobby: next match in %d   (B: store, L: loadout)", timeLeft)
		end
		banner.Visible = false
	end
end

local function showStartBanner()
	startToken += 1
	local token = startToken
	task.wait(0.6) -- let your team arrive first
	if startToken ~= token or ReplicatedStorage:GetAttribute("RoundState") ~= "Playing" then
		return
	end
	local modeName = string.upper(ReplicatedStorage:GetAttribute("ModeName") or "Free-for-All")
	if player.Team then
		startBanner.Text = modeName .. '\n<font size="30">You\'re on Team ' .. teamText(player.Team.Name) .. "</font>"
	else
		startBanner.Text = modeName .. '\n<font size="30">First to ' .. GameConfig.KillsToWin .. " kills wins</font>"
	end
	startBanner.Visible = true
	task.wait(3.5)
	if startToken == token then
		startBanner.Visible = false
	end
end
ReplicatedStorage:GetAttributeChangedSignal("RoundState"):Connect(function()
	if ReplicatedStorage:GetAttribute("RoundState") == "Playing" then
		task.spawn(showStartBanner)
	else
		startToken += 1
		startBanner.Visible = false
	end
end)
ReplicatedStorage:GetAttributeChangedSignal("TeamScores"):Connect(updateRound)
ReplicatedStorage:GetAttributeChangedSignal("TimeLeft"):Connect(updateRound)
ReplicatedStorage:GetAttributeChangedSignal("RoundState"):Connect(updateRound)
ReplicatedStorage:GetAttributeChangedSignal("Message"):Connect(updateRound)
ReplicatedStorage:GetAttributeChangedSignal("MapName"):Connect(updateRound)
updateRound()

---------------------------------------------------------------- Kill feed (top right)

-- Rivals style: one dark row per kill, "killer [weapon picture] victim",
-- newest on top. Your own kills get a gold edge, your deaths a red one.
local FEED_ROW = Color3.fromRGB(16, 20, 36)
local FEED_KILLER = Color3.fromRGB(110, 200, 255)
local FEED_VICTIM = Color3.fromRGB(255, 105, 105)
local feed = box({
	Name = "KillFeed",
	Size = UDim2.fromOffset(420, 190),
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -16, 0, 66),
	BackgroundTransparency = 1,
})
local layout = Instance.new("UIListLayout")
layout.SortOrder = Enum.SortOrder.LayoutOrder
layout.HorizontalAlignment = Enum.HorizontalAlignment.Right
layout.Padding = UDim.new(0, 4)
layout.Parent = feed

local function feedName(parent: Instance, text: string, color: Color3, order: number): TextLabel
	return label({
		Size = UDim2.fromOffset(0, 26),
		AutomaticSize = Enum.AutomaticSize.X,
		Text = text,
		TextSize = 17,
		TextColor3 = color,
		TextStrokeTransparency = 0.6,
		LayoutOrder = order,
		Parent = parent,
	})
end

local feedCount = 0
killFeed.OnClientEvent:Connect(function(killerName: string?, victimName: string, weaponName: string?)
	feedCount += 1
	local row = box({
		Size = UDim2.fromOffset(0, 30),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundColor3 = FEED_ROW,
		BackgroundTransparency = 0.2,
		LayoutOrder = -feedCount, -- newest on top
		Parent = feed,
	})
	corner(row, UDim.new(0, 6))
	local edge = if killerName == player.Name then GOLD elseif victimName == player.Name then RED else nil
	if edge then
		outlineStroke(row, 2, edge)
	end
	local padding = Instance.new("UIPadding")
	padding.PaddingLeft = UDim.new(0, 10)
	padding.PaddingRight = UDim.new(0, 10)
	padding.PaddingTop = UDim.new(0, 2)
	padding.Parent = row
	local rowLayout = Instance.new("UIListLayout")
	rowLayout.FillDirection = Enum.FillDirection.Horizontal
	rowLayout.VerticalAlignment = Enum.VerticalAlignment.Center
	rowLayout.SortOrder = Enum.SortOrder.LayoutOrder
	rowLayout.Padding = UDim.new(0, 8)
	rowLayout.Parent = row

	local picture: ViewportFrame? = nil
	if killerName then
		feedName(row, killerName, if killerName == player.Name then GOLD else FEED_KILLER, 1)
		local weapon = weaponName and WeaponConfig.Weapons[weaponName]
		if weapon then
			-- A little picture of the weapon, like the reference game's feed
			local view = Instance.new("ViewportFrame")
			view.Size = UDim2.fromOffset(56, 26)
			view.LayoutOrder = 2
			WeaponPicture.setup(view)
			view.BackgroundTransparency = 1
			view.Parent = row
			WeaponPicture.show(view, weaponName, 1, 1.1)
			picture = view
		else
			feedName(row, "🍴", WHITE, 2)
		end
		feedName(row, victimName, if victimName == player.Name then RED else FEED_VICTIM, 3)
	else
		feedName(row, victimName, if victimName == player.Name then RED else FEED_VICTIM, 1)
		feedName(row, "got eaten", SIDE_TEXT, 2)
	end

	-- Only keep the 5 newest rows
	local rows = {}
	for _, child in feed:GetChildren() do
		if child:IsA("Frame") then
			table.insert(rows, child)
		end
	end
	if #rows > 5 then
		table.sort(rows, function(a, b)
			return a.LayoutOrder < b.LayoutOrder
		end)
		for i = 6, #rows do
			rows[i]:Destroy()
		end
	end
	task.delay(6, function()
		if row.Parent then
			tween(row, 0.5, { BackgroundTransparency = 1 })
			for _, child in row:GetChildren() do
				if child:IsA("TextLabel") then
					tween(child, 0.5, { TextTransparency = 1, TextStrokeTransparency = 1 })
				elseif child:IsA("UIStroke") then
					tween(child, 0.5, { Transparency = 1 })
				end
			end
			if picture then
				tween(picture, 0.5, { ImageTransparency = 1 })
			end
			task.wait(0.5)
			row:Destroy()
		end
	end)
end)

---------------------------------------------------------------- Key hints (right side)

-- Like the reference game's "Settings K / Slide C / Inspect V" list: a few
-- handy keys down the right edge during a match (not on touch screens)
local UserInputService = game:GetService("UserInputService")
local KEY_HINTS = {
	{ "Emotes", "G" },
	{ "Slide", "C" },
	{ "Sugar Heal", "H" },
	{ "Quick Melee", "F" },
	{ "Scoreboard", "Tab" },
}
local hints = box({
	Name = "KeyHints",
	Size = UDim2.fromOffset(200, #KEY_HINTS * 26),
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -16, 0, 270),
	BackgroundTransparency = 1,
	Visible = false,
})
local hintLayout = Instance.new("UIListLayout")
hintLayout.SortOrder = Enum.SortOrder.LayoutOrder
hintLayout.HorizontalAlignment = Enum.HorizontalAlignment.Right
hintLayout.Padding = UDim.new(0, 4)
hintLayout.Parent = hints
for order, hint in KEY_HINTS do
	local row = box({
		Size = UDim2.fromOffset(200, 22),
		BackgroundTransparency = 1,
		LayoutOrder = order,
		Parent = hints,
	})
	local keyWidth = math.max(22, 10 + 9 * #hint[2])
	local keyBox = label({
		Size = UDim2.fromOffset(keyWidth, 22),
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.fromScale(1, 0),
		BackgroundTransparency = 0.15,
		BackgroundColor3 = FEED_ROW,
		Text = hint[2],
		TextSize = 14,
		TextStrokeTransparency = 1,
		Parent = row,
	})
	corner(keyBox, UDim.new(0, 5))
	label({
		Size = UDim2.new(1, -keyWidth - 8, 1, 0),
		Text = hint[1],
		TextSize = 17,
		TextXAlignment = Enum.TextXAlignment.Right,
		TextColor3 = SIDE_TEXT,
		TextStrokeTransparency = 0.45,
		Parent = row,
	})
end
local function updateHints()
	hints.Visible = ReplicatedStorage:GetAttribute("RoundState") == "Playing"
		and player:GetAttribute("InLobby") ~= true
		and not (UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled)
end
ReplicatedStorage:GetAttributeChangedSignal("RoundState"):Connect(updateHints)
player:GetAttributeChangedSignal("InLobby"):Connect(updateHints)
updateHints()
