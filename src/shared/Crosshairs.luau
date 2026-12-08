-- Crosshairs: how the aim mark in the middle of the screen looks for each
-- kind of weapon, and the styles and colors players can pick in Settings.
-- (The crosshair itself is drawn by client/Crosshair.client.luau.)

local Crosshairs = {}

-- Styles. Lines move apart as the weapon's spread grows.
--   Lines      which of the 4 lines show (Top, Bottom, Left, Right)
--   Length     how long each line is (pixels), Thickness how thick
--   Dot        a dot in the middle (DotSize pixels)
--   Ring       a circle that grows with the spread (shotguns)
--   Chevron    a ^ shape with a drop mark under it (rocket launchers)
--   Slashes    4 short diagonal marks (melee)
Crosshairs.Styles = {
	Cross = { Lines = { Top = true, Bottom = true, Left = true, Right = true }, Length = 9, Thickness = 2, Dot = true },
	T = { Lines = { Bottom = true, Left = true, Right = true }, Length = 8, Thickness = 2, Dot = true },
	Heavy = { Lines = { Top = true, Bottom = true, Left = true, Right = true }, Length = 13, Thickness = 3 },
	Sides = { Lines = { Left = true, Right = true }, Length = 8, Thickness = 2, Dot = true },
	Circle = { Ring = true, Dot = true },
	Scope = { Ring = true, Dot = true, DotSize = 4 },
	Dot = { Dot = true, DotSize = 6 },
	Chevron = { Chevron = true },
	Slashes = { Slashes = true, Dot = true },
}

-- Which style each kind of weapon uses (when Settings says "Each weapon")
Crosshairs.ByClass = {
	["Assault Rifle"] = "Cross",
	["SMG"] = "T",
	["LMG"] = "Heavy",
	["Sniper Rifle"] = "Scope",
	["Shotgun"] = "Circle",
	["Rocket Launcher"] = "Chevron",
	["Pistol"] = "Sides",
	["Burst Pistol"] = "Sides",
	["Heavy Pistol"] = "Sides",
	["Hand Cannon"] = "Sides",
	["Machine Pistol"] = "T",
	["Auto Pistol"] = "T",
	["Sawed-Off Shotgun"] = "Circle",
	["Pocket Shotgun"] = "Circle",
}

-- What players can pick in Settings ("Weapon" = each weapon's own)
Crosshairs.Choices = { "Weapon", "Cross", "T", "Sides", "Circle", "Dot", "Heavy" }
Crosshairs.ChoiceNames = {
	Weapon = "Each weapon's own",
	Cross = "Cross",
	T = "T shape",
	Sides = "Side lines",
	Circle = "Circle",
	Dot = "Dot",
	Heavy = "Big cross",
}

Crosshairs.Colors = {
	{ Name = "White", Color = Color3.fromRGB(255, 255, 255) },
	{ Name = "Green", Color = Color3.fromRGB(90, 255, 120) },
	{ Name = "Yellow", Color = Color3.fromRGB(255, 230, 60) },
	{ Name = "Cyan", Color = Color3.fromRGB(80, 230, 255) },
	{ Name = "Pink", Color = Color3.fromRGB(255, 110, 200) },
	{ Name = "Red", Color = Color3.fromRGB(255, 70, 70) },
}

-- Every setting players can change in the Settings menu (the crosshair
-- ones and the comfort ones), with their allowed values and defaults.
-- They're saved with the player's data (server/DataService).
Crosshairs.Settings = {
	Crosshair = { Default = "Weapon", Valid = {} :: { [string]: boolean } },
	CrosshairColor = { Default = "White", Valid = {} :: { [string]: boolean } },
	-- Explosions shaking the screen, and the zoom punch when you dash or slide
	ScreenShake = { Default = "Full", Valid = { Full = true, Low = true, Off = true } :: { [string]: boolean } },
	-- Bright flashes: explosions, muzzle flashes and the red edges when you're hit
	Flashes = { Default = "Full", Valid = { Full = true, Reduced = true } :: { [string]: boolean } },
}

-- The order the comfort choices show up in Settings
Crosshairs.ShakeChoices = { "Full", "Low", "Off" }
Crosshairs.FlashChoices = { "Full", "Reduced" }
for _, choice in Crosshairs.Choices do
	Crosshairs.Settings.Crosshair.Valid[choice] = true
end
for _, color in Crosshairs.Colors do
	Crosshairs.Settings.CrosshairColor.Valid[color.Name] = true
end

-- The style name for a weapon (stats from WeaponConfig.getStats)
function Crosshairs.styleFor(stats: any, choice: string?): string
	if choice and choice ~= "Weapon" and Crosshairs.Styles[choice] then
		return choice
	end
	if stats.Kind == "melee" then
		return "Slashes"
	end
	if stats.Kind == "thrown" and not stats.Zoom then
		return "Chevron" -- thrown food drops, so show the drop marks
	end
	return Crosshairs.ByClass[stats.Class or ""] or "Cross"
end

function Crosshairs.colorFor(name: string?): Color3
	for _, color in Crosshairs.Colors do
		if color.Name == name then
			return color.Color
		end
	end
	return Crosshairs.Colors[1].Color
end

return Crosshairs
