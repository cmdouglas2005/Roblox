-- WeaponConfig: every food weapon in the game.
--
-- Kinds of weapon:
--   "hitscan"    hits instantly where you aim (like a normal gun)
--   "projectile" throws something that flies, drops, and splashes in an area
--   "melee"      a close-range swing
--
-- To add a weapon: copy one of the blocks below, give it a new name,
-- change the numbers and colors, and add its name to the Order list.

local WeaponConfig = {}

-- The order weapons appear in your hotbar (keys 1, 2, 3, 4).
WeaponConfig.Order = {
	"Ketchup Blaster",
	"Corn Cob Sniper",
	"Melon Lobber",
	"Baguette Bat",
}

WeaponConfig.Weapons = {
	["Ketchup Blaster"] = {
		Kind = "hitscan",
		Description = "Hold to spray fast ketchup shots.",
		Damage = 9,
		HeadshotMultiplier = 1.5,
		Cooldown = 0.11, -- seconds between shots
		Automatic = true, -- keep firing while the mouse is held
		Range = 250,
		Spread = 0.035, -- how wobbly the aim is (0 = perfect)
		Color = Color3.fromRGB(200, 20, 20),
		Sound = "rbxasset://sounds/paintball.wav",
	},

	["Corn Cob Sniper"] = {
		Kind = "hitscan",
		Description = "Slow, powerful, accurate. Right-click to zoom.",
		Damage = 70,
		HeadshotMultiplier = 1.5,
		Cooldown = 1.4,
		Automatic = false,
		Range = 600,
		Spread = 0,
		Zoom = true,
		Color = Color3.fromRGB(255, 210, 40),
		Sound = "rbxasset://sounds/Rocket shot.wav",
	},

	["Melon Lobber"] = {
		Kind = "projectile",
		Description = "Lob a watermelon that splatters everyone nearby.",
		Damage = 75, -- damage right in the middle of the splash
		Radius = 12, -- size of the splash
		SelfDamageMultiplier = 0.4, -- you take less from your own melon
		Cooldown = 1.3,
		Automatic = false,
		Range = 300,
		Speed = 110, -- how fast it is thrown
		GravityScale = 0.6, -- how fast it drops (1 = normal gravity)
		Lifetime = 4, -- seconds before it pops by itself
		Color = Color3.fromRGB(60, 160, 60),
		SplashColor = Color3.fromRGB(240, 60, 80),
		Sound = "rbxasset://sounds/swordlunge.wav",
		SplashSound = "rbxasset://sounds/collide.wav",
	},

	["Baguette Bat"] = {
		Kind = "melee",
		Description = "Bonk people up close and knock them back.",
		Damage = 45,
		Cooldown = 0.6,
		Automatic = false,
		Range = 9, -- how far the swing reaches
		Knockback = 70, -- how hard it pushes people away
		Color = Color3.fromRGB(214, 160, 90),
		Sound = "rbxasset://sounds/swordslash.wav",
	},
}

return WeaponConfig
