-- Prefs: your comfort settings from the Settings menu, for the scripts that
-- draw effects. Screen shake can be Full, Low or Off; flashes Full or
-- Reduced. They're saved as player attributes (Setting_ScreenShake,
-- Setting_Flashes) by the server.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Crosshairs = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Crosshairs"))

local Prefs = {}

local SHAKE = { Full = 1, Low = 0.35, Off = 0 }
local FLASH = { Full = 1, Reduced = 0.3 }

local function get(key: string): string
	local value = Players.LocalPlayer:GetAttribute("Setting_" .. key)
	return if typeof(value) == "string" then value else Crosshairs.Settings[key].Default
end

-- How much of the screen shake to keep: 1 = all of it, 0 = none
function Prefs.shakeScale(): number
	return SHAKE[get("ScreenShake")] or 1
end

-- How bright flashes are: 1 = full, smaller = dimmer
function Prefs.flashScale(): number
	return FLASH[get("Flashes")] or 1
end

return Prefs
