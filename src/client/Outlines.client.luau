-- Outlines: a cartoon outline around every other fighter (players and bots),
-- which glows in color while they're on fire, frozen, stuck, slipping or
-- healing with sugar. In team matches your teammates get an outline in your
-- team's color that you can see through walls, so you never shoot a friend.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local WeaponConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("WeaponConfig"))
local GameConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("GameConfig"))

local TEAM_COLORS: { [string]: Color3 } = {}
for _, info in GameConfig.Teams do
	TEAM_COLORS[info.Name] = info.Color
end

-- Which team a fighter is on (players use Roblox teams, bots an attribute)
local function teamOf(model: Model): string?
	local owner = Players:GetPlayerFromCharacter(model)
	if owner then
		return if owner.Team then owner.Team.Name else nil
	end
	local team = model:GetAttribute("Team")
	return if typeof(team) == "string" then team else nil
end

local player = Players.LocalPlayer
local OUTLINE = Color3.fromRGB(20, 15, 15)
local SUGAR = Color3.fromRGB(255, 150, 200)

local EFFECTS = {
	{ Attribute = "BurnUntil", Color = WeaponConfig.EffectColors.Burn },
	{ Attribute = "SlowUntil", Color = WeaponConfig.EffectColors.Slow },
	{ Attribute = "RootUntil", Color = WeaponConfig.EffectColors.Root },
	{ Attribute = "SlipUntil", Color = WeaponConfig.EffectColors.Slip },
	{ Attribute = "SugarHealUntil", Color = SUGAR },
}

local function outlineOf(model: Model): Highlight
	local existing = model:FindFirstChild("ToonOutline")
	if existing and existing:IsA("Highlight") then
		return existing
	end
	local highlight = Instance.new("Highlight")
	highlight.Name = "ToonOutline"
	highlight.FillTransparency = 1
	highlight.OutlineColor = OUTLINE
	highlight.OutlineTransparency = 0.1
	highlight.DepthMode = Enum.HighlightDepthMode.Occluded
	highlight.Parent = model
	return highlight
end

local timer = 0
RunService.Heartbeat:Connect(function(dt)
	timer += dt
	if timer < 0.1 then
		return
	end
	timer = 0

	local fighters: { Model } = {}
	for _, other in Players:GetPlayers() do
		if other ~= player and other.Character then
			table.insert(fighters, other.Character)
		end
	end
	local bots = workspace:FindFirstChild("Bots")
	if bots then
		for _, bot in bots:GetChildren() do
			if bot:IsA("Model") then
				table.insert(fighters, bot)
			end
		end
	end

	local now = workspace:GetServerTimeNow()
	local pulse = 0.5 + 0.15 * math.sin(os.clock() * 10)
	local myTeam = if player.Team then player.Team.Name else nil
	for _, model in fighters do
		local highlight = outlineOf(model)
		local teammate = myTeam ~= nil and teamOf(model) == myTeam
		highlight.DepthMode = if teammate then Enum.HighlightDepthMode.AlwaysOnTop else Enum.HighlightDepthMode.Occluded
		local tint: Color3? = nil
		for _, effect in EFFECTS do
			local untilTime = model:GetAttribute(effect.Attribute)
			if typeof(untilTime) == "number" and untilTime > now then
				tint = effect.Color
				break
			end
		end
		if tint then
			highlight.FillColor = tint
			highlight.FillTransparency = pulse
			highlight.OutlineColor = tint
		else
			highlight.FillTransparency = 1
			highlight.OutlineColor = if teammate then TEAM_COLORS[myTeam :: string] or OUTLINE else OUTLINE
		end
	end
end)
