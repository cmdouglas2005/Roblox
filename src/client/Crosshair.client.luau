-- Crosshair: the aim mark in the middle of the screen.
--
-- Each kind of weapon has its own (see shared/Crosshairs.luau): a cross for
-- assault rifles, a T for SMGs, a circle for shotguns, a ^ for rocket
-- launchers and so on. Players can pick one style and a color for every
-- weapon in Settings (player attributes Setting_Crosshair and
-- Setting_CrosshairColor).
--
-- The lines move apart to show how far shots can spread, and kick out a
-- little with each shot (FpsState.bloom). Aiming down sights leaves just the
-- dot, and snipers get the scope (drawn by the Hud) instead.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local WeaponConfig = require(Shared:WaitForChild("WeaponConfig"))
local Crosshairs = require(Shared:WaitForChild("Crosshairs"))
local FpsState = require(script.Parent:WaitForChild("FpsState"))
local UiKit = require(script.Parent:WaitForChild("UiKit"))
local CrosshairWidget = require(script.Parent:WaitForChild("CrosshairWidget"))

local player = Players.LocalPlayer

local gui = Instance.new("ScreenGui")
gui.Name = "Crosshair"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.Parent = player:WaitForChild("PlayerGui")

local widget = CrosshairWidget.new(gui)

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

-- How many pixels wide a spread angle looks on screen
local function spreadPixels(spread: number): number
	local camera = workspace.CurrentCamera
	local focal = (camera.ViewportSize.Y / 2) / math.tan(math.rad(camera.FieldOfView) / 2)
	return math.tan(spread) * focal
end

RunService.RenderStepped:Connect(function(dt)
	-- The kick from shooting settles down
	FpsState.bloom *= math.exp(-dt * 6)

	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local alive = humanoid ~= nil and humanoid.Health > 0
	local stats = myStats()
	local scoped = FpsState.aiming and stats ~= nil and stats.Zoom == true and FpsState.aimAmount > 0.85
	local visible = alive and stats ~= nil and not scoped and not UiKit.mouseFreed()
	widget.Root.Visible = visible
	if not visible then
		return
	end

	local style = Crosshairs.styleFor(stats, player:GetAttribute("Setting_Crosshair") :: string?)
	local color = Crosshairs.colorFor(player:GetAttribute("Setting_CrosshairColor") :: string?)
	local gun = stats.Kind == "hitscan" or stats.Kind == "thrown" or (stats.Kind == "projectile" and stats.Slot ~= "Throwable")
	local gap = if gun then 5 + spreadPixels(WeaponConfig.shotSpread(stats, FpsState.aiming)) + FpsState.bloom * 14 else 8
	widget.draw(style, color, gap, FpsState.aimAmount >= 0.5)
end)
