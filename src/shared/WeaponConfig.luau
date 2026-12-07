-- WeaponConfig: every food weapon in the game, plus the rules for
-- rarities, factions (restaurant "manufacturers") and status effects.
--
-- Each weapon has:
--   Icon      an emoji shown in the kill feed
--   Slot      which loadout slot it goes in: "Primary", "Secondary", "Melee" or
--             "Throwable". Throwables are abilities: everyone picks three in the
--             Loadout menu for free (one each on Q, E and X), and each recharges
--             after its AbilityCooldown seconds.
--   Class     e.g. "Assault Rifle", "Shotgun" (shown in the store). The class
--             decides which page of the Loadout and Store it's on (see Pages)
--   Faction   which restaurant makes it (gives a small bonus, see Factions below)
--   Kind      how it works:
--               "hitscan"    hits instantly where you aim (guns)
--               "projectile" flies through the air and explodes (rockets, grenades)
--               "thrown"     thrown by hand: flies with a little drop and hurts
--                            whoever it hits directly (fries, nuggets, kebab).
--                            Speed, GravityScale (drop), Lifetime and
--                            ProjectileRadius (how close counts as a hit)
--               "melee"      a close-range swing
--               "trap"       placed on the floor, goes off when an enemy walks near
--   Price     cost in the store (0 = a starter: everyone owns it from the start)
--   AbilityCooldown  (throwables) seconds before you can throw it again
--   Effect    (optional) a status effect it puts on whoever it hits, see Effects below
--   FalloffStart, FalloffEnd, FalloffMin  (optional, guns) damage drops after
--             FalloffStart studs, down to FalloffMin (0.5 = half) at FalloffEnd studs
--   Zoom      (snipers) right-click brings up a scope. Shots only get the
--             scope's accuracy once it's all the way up
--   ScopeSpeed (snipers) how fast the scope comes up (lower = slower)
--
-- Balance: players have GameConfig.MaxHealth health (200). To make every
-- weapon stronger or weaker at once, change GameConfig.DamageMultiplier.
--
-- How each weapon is used (the hand move, what flies out) is in
-- shared/WeaponUse.luau.
--
-- To add a weapon: copy a block with the same Kind, give it a new name,
-- and change the numbers. It shows up in the store automatically.

local GameConfig = require(script.Parent.GameConfig)

local WeaponConfig = {}

-- Rarities. Buying a weapon gives you Common. Upgrading moves it up a step.
-- Damage and MagSize multiply the weapon's numbers.
WeaponConfig.Rarities = {
	{ Name = "Common", Color = Color3.fromRGB(200, 200, 200), Price = 0, Damage = 1.0, MagSize = 1.0 },
	{ Name = "Uncommon", Color = Color3.fromRGB(90, 200, 90), Price = 100, Damage = 1.06, MagSize = 1.0 },
	{ Name = "Rare", Color = Color3.fromRGB(70, 150, 255), Price = 200, Damage = 1.12, MagSize = 1.1 },
	{ Name = "Epic", Color = Color3.fromRGB(180, 90, 255), Price = 350, Damage = 1.18, MagSize = 1.1 },
	{ Name = "Legendary", Color = Color3.fromRGB(255, 160, 30), Price = 550, Damage = 1.25, MagSize = 1.2 },
	{ Name = "Mythic", Color = Color3.fromRGB(255, 215, 60), Price = 800, Damage = 1.33, MagSize = 1.25 },
}

-- Factions: each restaurant's weapons get a small bonus.
-- Bonus numbers multiply the weapon's stats (Cooldown 0.92 = 8% faster).
WeaponConfig.Factions = {
	["Pizzeria"] = { Specialty = "Fast handling", Color = Color3.fromRGB(220, 60, 50), Bonus = { Cooldown = 0.95 } },
	["Burger Joint"] = { Specialty = "Reliable, balanced weapons", Color = Color3.fromRGB(150, 90, 50), Bonus = { Spread = 0.85 } },
	["Mexican Grill"] = { Specialty = "Explosive and fire damage", Color = Color3.fromRGB(240, 140, 30), Bonus = { Radius = 1.15 } },
	["Chinese Takeout"] = { Specialty = "Burst fire and big magazines", Color = Color3.fromRGB(200, 40, 40), Bonus = { MagSize = 1.2 } },
	["Sushi Bar"] = { Specialty = "Precision and critical hits", Color = Color3.fromRGB(40, 140, 200), Bonus = { HeadshotMultiplier = 1.2 } },
	["Pretzel Stand"] = { Specialty = "Heavy damage", Color = Color3.fromRGB(180, 110, 60), Bonus = { Damage = 1.08 } },
	["Boba Shop"] = { Specialty = "Extreme fire rates", Color = Color3.fromRGB(150, 80, 200), Bonus = { Cooldown = 0.92 } },
	["Ice Cream Parlor"] = { Specialty = "Freezing and slowing", Color = Color3.fromRGB(150, 220, 255), Bonus = { EffectDuration = 1.25 } },
	["Fried Chicken Stand"] = { Specialty = "Close-range power", Color = Color3.fromRGB(230, 170, 60), Bonus = { Damage = 1.1, Range = 0.85 } },
	["Bakery"] = { Specialty = "High-powered single shots", Color = Color3.fromRGB(214, 160, 90), Bonus = { Damage = 1.08, Cooldown = 1.05 } },
	["Candy Shop"] = { Specialty = "Traps and tricks", Color = Color3.fromRGB(240, 120, 180), Bonus = { EffectDuration = 1.15 } },
}

-- Status effects (used by a weapon's Effect):
--   { Type = "Burn",  Damage = 4, Ticks = 4, Interval = 0.5 }  spicy damage over time
--   { Type = "Slow",  Amount = 0.5, Duration = 3 }              frozen: move at 50% speed
--   { Type = "Root",  Duration = 2 }                            sticky: can't move
--   { Type = "Slip",  Duration = 1.2 }                          greasy: fall over and slide
WeaponConfig.EffectColors = {
	Burn = Color3.fromRGB(255, 110, 30),
	Slow = Color3.fromRGB(120, 200, 255),
	Root = Color3.fromRGB(255, 120, 200),
	Slip = Color3.fromRGB(255, 230, 80),
}

-- Loadout slots. You pick one weapon (or ability) for each in the Loadout menu.
WeaponConfig.Slots = { "Primary", "Secondary", "Melee", "Throwable" }

-- What each slot is called on screen
WeaponConfig.SlotNames = { Primary = "Primary", Secondary = "Secondary", Melee = "Melee", Throwable = "Ability" }

-- The slots the store sells (abilities are free, so they aren't in it)
WeaponConfig.StoreSlots = { "Primary", "Secondary", "Melee" }

-- The slots that go in your hotbar (keys 1, 2, 3). Abilities aren't in
-- the hotbar: you use them with Q, E and X, and the screen shows when each
-- one is ready.
WeaponConfig.HotbarSlots = { "Primary", "Secondary", "Melee" }

-- Your three abilities (grenades and traps), one on each of these keys.
-- Ability 1 is on Q, 2 on E and 3 on X.
WeaponConfig.AbilityKeys = { "Q", "E", "X" }
WeaponConfig.DefaultAbilities = { "Banana Peel", "Meatball", "Slushie" }

-- Pages: the Loadout and Store show each slot's weapons one page at a time.
-- A page holds weapons of these classes, and each page has a free starter
-- (a weapon with Price = 0).
WeaponConfig.Pages = {
	Primary = {
		{ Name = "Assault Rifles", Classes = { "Assault Rifle" } },
		{ Name = "SMGs", Classes = { "SMG" } },
		{ Name = "Shotguns", Classes = { "Shotgun" } },
		{ Name = "Snipers", Classes = { "Sniper Rifle" } },
	},
	Secondary = {
		{ Name = "Pistols", Classes = { "Pistol", "Burst Pistol", "Heavy Pistol", "Hand Cannon", "Machine Pistol", "Auto Pistol", "Sawed-Off Shotgun", "Pocket Shotgun" } },
		{ Name = "LMGs", Classes = { "LMG" } },
		{ Name = "Rocket Launchers", Classes = { "Rocket Launcher" } },
	},
	Melee = {
		{ Name = "Melee", Classes = {} }, -- every melee weapon
	},
	Throwable = {
		{ Name = "Grenades", Classes = { "Grenade", "Freeze Grenade", "Heavy Grenade", "Fire Grenade", "Smoke Grenade", "Impact Grenade", "Flashbang", "Sticky Grenade", "Gas Grenade", "Slippery Grenade" } },
		{ Name = "Traps", Classes = { "Trap", "Mine", "Puddle", "Alarm" } },
	},
}

-- Guns held in one hand (pistols and little shotguns). Everything else in
-- the Secondary slot (LMGs, rocket launchers) is held like a Primary.
WeaponConfig.OneHanded = {
	["Pistol"] = true,
	["Burst Pistol"] = true,
	["Heavy Pistol"] = true,
	["Hand Cannon"] = true,
	["Machine Pistol"] = true,
	["Auto Pistol"] = true,
	["Sawed-Off Shotgun"] = true,
	["Pocket Shotgun"] = true,
}

-- What everyone has equipped until they choose something else (abilities
-- are in DefaultAbilities above)
WeaponConfig.DefaultLoadout = {
	Primary = "Cheeseburger",
	Secondary = "Mustard Bottle",
	Melee = "Baguette",
}

WeaponConfig.Weapons = {
	---------------------------------------------------------------- Primary
	["Cheeseburger"] = {
		Icon = "🍔",
		Slot = "Primary", Class = "Assault Rifle", Faction = "Burger Joint", Kind = "hitscan",
		Price = 0, -- starter: everyone has it
		Description = "Fires pickle slices. Solid all-rounder.",
		Damage = 18, HeadshotMultiplier = 1.5, Cooldown = 0.1, Automatic = true,
		Range = 300, Spread = 0.022, FalloffStart = 60, FalloffEnd = 160, FalloffMin = 0.7, MagSize = 30, ReloadTime = 1.8,
		Look = { Shape = "Block", Size = Vector3.new(1.4, 1.1, 2.2), Color = Color3.fromRGB(190, 120, 50), Accent = Color3.fromRGB(255, 200, 40) },
		ProjectileColor = Color3.fromRGB(110, 170, 60),
		Sound = "rbxasset://sounds/paintball.wav",
	},
	["Ketchup Bottle"] = {
		Icon = "🍅",
		Slot = "Primary", Class = "SMG", Faction = "Burger Joint", Kind = "hitscan",
		Price = 0, -- starter: everyone has it
		Description = "Squeeze the bottle for a non-stop stream of ketchup.",
		Damage = 12, HeadshotMultiplier = 1.4, Cooldown = 0.075, Automatic = true,
		Range = 200, Spread = 0.04, FalloffStart = 35, FalloffEnd = 100, FalloffMin = 0.55, MagSize = 35, ReloadTime = 1.6,
		Look = { Shape = "Block", Size = Vector3.new(0.9, 0.9, 2.2), Color = Color3.fromRGB(200, 20, 20), Accent = Color3.fromRGB(250, 250, 250) },
		ProjectileColor = Color3.fromRGB(190, 20, 15),
		Sound = "rbxasset://sounds/paintball.wav",
	},
	["Boba Tea"] = {
		Icon = "🧋",
		Slot = "Primary", Class = "SMG", Faction = "Boba Shop", Kind = "hitscan",
		Price = 250,
		Description = "Shoots tapioca pearls out of the straw, really fast.",
		Damage = 11, HeadshotMultiplier = 1.4, Cooldown = 0.065, Automatic = true,
		Range = 180, Spread = 0.045, FalloffStart = 35, FalloffEnd = 100, FalloffMin = 0.55, MagSize = 40, ReloadTime = 1.7,
		Look = { Shape = "Cylinder", Size = Vector3.new(2.2, 1.1, 1.1), Color = Color3.fromRGB(220, 190, 150), Accent = Color3.fromRGB(40, 30, 30) },
		ProjectileColor = Color3.fromRGB(40, 30, 30),
		Sound = "rbxasset://sounds/paintball.wav",
	},
	["Footlong Hot Dog"] = {
		Icon = "🌭",
		Slot = "Primary", Class = "Sniper Rifle", Faction = "Bakery", Kind = "hitscan",
		Price = 0, -- starter: everyone has it
		Description = "A precision shot: a headshot plus any hit finishes someone. Scope in (right-click) to be accurate.",
		-- Starter: 3 body shots, or a headshot and one more. Shoots wide
		-- without the scope, and the scope takes a moment to come up.
		Damage = 72, HeadshotMultiplier = 2.3, Cooldown = 1.6, Automatic = false,
		Range = 700, Spread = 0.07, Zoom = true, ScopeSpeed = 8, MagSize = 4, ReloadTime = 2.6,
		Look = { Shape = "Block", Size = Vector3.new(0.8, 0.8, 4.5), Color = Color3.fromRGB(230, 180, 110), Accent = Color3.fromRGB(180, 70, 50) },
		ProjectileColor = Color3.fromRGB(255, 220, 60),
		Sound = "rbxasset://sounds/Rocket shot.wav",
	},
	["Popcorn Bucket"] = {
		Icon = "🍿",
		Slot = "Primary", Class = "Shotgun", Faction = "Candy Shop", Kind = "hitscan",
		Price = 0, -- starter: everyone has it
		Description = "A wide spread of popcorn. Deadly up close.",
		Damage = 15, Pellets = 8, HeadshotMultiplier = 1.2, Cooldown = 0.85, Automatic = false,
		Range = 90, Spread = 0.11, FalloffStart = 12, FalloffEnd = 45, FalloffMin = 0.3, MagSize = 6, ReloadTime = 2.2,
		Look = { Shape = "Block", Size = Vector3.new(1.6, 1.8, 1.6), Color = Color3.fromRGB(230, 40, 40), Accent = Color3.fromRGB(255, 250, 220) },
		ProjectileColor = Color3.fromRGB(255, 250, 220),
		Sound = "rbxasset://sounds/Rocket shot.wav",
	},

	["Pepperoni Pizza"] = {
		Icon = "🍕",
		Slot = "Primary", Class = "Assault Rifle", Faction = "Pizzeria", Kind = "hitscan",
		Price = 350,
		Description = "Fires pepperoni discs. Hits harder than the Cheeseburger, but fires slower.",
		Damage = 23, HeadshotMultiplier = 1.5, Cooldown = 0.13, Automatic = true,
		Range = 300, Spread = 0.018, FalloffStart = 70, FalloffEnd = 180, FalloffMin = 0.7, MagSize = 25, ReloadTime = 2,
		Look = { Shape = "Block", Size = Vector3.new(1.4, 0.3, 2.2), Color = Color3.fromRGB(250, 200, 80), Accent = Color3.fromRGB(190, 50, 40) },
		ProjectileColor = Color3.fromRGB(190, 50, 40),
		Sound = "rbxasset://sounds/paintball.wav",
	},
	["Taco"] = {
		Icon = "🌮",
		Slot = "Primary", Class = "Assault Rifle", Faction = "Mexican Grill", Kind = "hitscan",
		Price = 450,
		Description = "Fires bursts of taco fillings, three at a time. Hold to keep bursting.",
		Damage = 19, HeadshotMultiplier = 1.5, Cooldown = 0.34, Automatic = true,
		Burst = 3, BurstDelay = 0.07,
		Range = 300, Spread = 0.018, FalloffStart = 60, FalloffEnd = 170, FalloffMin = 0.7, MagSize = 27, ReloadTime = 2,
		Look = { Shape = "Block", Size = Vector3.new(0.8, 1.2, 2), Color = Color3.fromRGB(240, 200, 90), Accent = Color3.fromRGB(110, 190, 60) },
		ProjectileColor = Color3.fromRGB(110, 190, 60),
		Sound = "rbxasset://sounds/paintball.wav",
	},
	["Orange Chicken"] = {
		Icon = "🍊",
		Slot = "Primary", Class = "Assault Rifle", Faction = "Chinese Takeout", Kind = "hitscan",
		Price = 550,
		Description = "Fires sticky chicken pieces that slow down whoever you hit. Big magazine.",
		Damage = 16, HeadshotMultiplier = 1.5, Cooldown = 0.095, Automatic = true,
		Range = 280, Spread = 0.024, FalloffStart = 55, FalloffEnd = 150, FalloffMin = 0.7, MagSize = 32, ReloadTime = 2.1,
		Effect = { Type = "Slow", Amount = 0.8, Duration = 1 },
		Look = { Shape = "Block", Size = Vector3.new(1.2, 1, 1.6), Color = Color3.fromRGB(245, 245, 240), Accent = Color3.fromRGB(240, 120, 30) },
		ProjectileColor = Color3.fromRGB(240, 120, 30),
		Sound = "rbxasset://sounds/paintball.wav",
	},
	["French Fry Carton"] = {
		Icon = "🍟",
		Slot = "Primary", Class = "SMG", Faction = "Fried Chicken Stand", Kind = "thrown",
		Price = 350,
		Description = "Throw fries like knives. They spin through the air and stick in walls. They take a moment to get there, so lead your throws.",
		Damage = 34, HeadshotMultiplier = 1.6, Cooldown = 0.2, Automatic = true,
		Range = 300, Spread = 0.012, MagSize = 12, ReloadTime = 1.4,
		Speed = 170, GravityScale = 0.15, Lifetime = 1.6, ProjectileRadius = 0.35,
		Look = { Shape = "Block", Size = Vector3.new(1, 1.2, 1.4), Color = Color3.fromRGB(220, 40, 40), Accent = Color3.fromRGB(255, 210, 80) },
		ProjectileColor = Color3.fromRGB(255, 210, 80),
		Sound = "rbxasset://sounds/swordlunge.wav",
	},
	["Chicken Nugget Box"] = {
		Icon = "🐔",
		Slot = "Primary", Class = "SMG", Faction = "Fried Chicken Stand", Kind = "thrown",
		Price = 450,
		Description = "Throw nuggets like rocks. They hit hard, arc down and bounce away. Aim a little high for far targets.",
		Damage = 48, HeadshotMultiplier = 1.5, Cooldown = 0.34, Automatic = true,
		Range = 300, Spread = 0.015, MagSize = 8, ReloadTime = 1.5,
		Speed = 125, GravityScale = 0.45, Lifetime = 2.2, ProjectileRadius = 0.45,
		Look = { Shape = "Block", Size = Vector3.new(1.1, 0.9, 1.5), Color = Color3.fromRGB(240, 190, 60), Accent = Color3.fromRGB(200, 130, 50) },
		ProjectileColor = Color3.fromRGB(215, 150, 60),
		Sound = "rbxasset://sounds/swordlunge.wav",
	},
	["Hard-Shell Taco"] = {
		Icon = "🌮",
		Slot = "Primary", Class = "Shotgun", Faction = "Mexican Grill", Kind = "hitscan",
		Price = 400,
		Description = "Blasts tortilla fragments that leave a spicy burn.",
		Damage = 13, Pellets = 7, HeadshotMultiplier = 1.2, Cooldown = 0.75, Automatic = false,
		Range = 90, Spread = 0.1, FalloffStart = 12, FalloffEnd = 45, FalloffMin = 0.3, MagSize = 6, ReloadTime = 2.1,
		Effect = { Type = "Burn", Damage = 3, Ticks = 3, Interval = 0.5 },
		Look = { Shape = "Block", Size = Vector3.new(0.7, 1.3, 1.8), Color = Color3.fromRGB(235, 185, 70), Accent = Color3.fromRGB(110, 190, 60) },
		ProjectileColor = Color3.fromRGB(235, 185, 70),
		Sound = "rbxasset://sounds/Rocket shot.wav",
	},
	["Fortune Cookie"] = {
		Icon = "🥠",
		Slot = "Primary", Class = "Shotgun", Faction = "Chinese Takeout", Kind = "hitscan",
		Price = 450,
		Description = "Shatters into lots of little pieces. Wide and wild.",
		Damage = 10, Pellets = 11, HeadshotMultiplier = 1.2, Cooldown = 0.8, Automatic = false,
		Range = 85, Spread = 0.13, FalloffStart = 12, FalloffEnd = 45, FalloffMin = 0.3, MagSize = 6, ReloadTime = 2.2,
		Look = { Shape = "Ball", Size = Vector3.new(1.4, 1, 1), Color = Color3.fromRGB(235, 190, 110), Accent = Color3.fromRGB(255, 255, 255) },
		ProjectileColor = Color3.fromRGB(235, 190, 110),
		Sound = "rbxasset://sounds/Rocket shot.wav",
	},
	["Waffle Cone"] = {
		Icon = "🍦",
		Slot = "Primary", Class = "Shotgun", Faction = "Ice Cream Parlor", Kind = "hitscan",
		Price = 550,
		Description = "Fires a spread of ice cream that slows people down.",
		Damage = 14, Pellets = 7, HeadshotMultiplier = 1.2, Cooldown = 0.85, Automatic = false,
		Range = 90, Spread = 0.1, FalloffStart = 12, FalloffEnd = 45, FalloffMin = 0.3, MagSize = 5, ReloadTime = 2.2,
		Effect = { Type = "Slow", Amount = 0.65, Duration = 1.4 },
		Look = { Shape = "Block", Size = Vector3.new(1, 1, 2), Color = Color3.fromRGB(215, 160, 90), Accent = Color3.fromRGB(255, 180, 200) },
		ProjectileColor = Color3.fromRGB(255, 200, 220),
		Sound = "rbxasset://sounds/Rocket shot.wav",
	},
	["Double-Barrel Corn Dog"] = {
		Icon = "🌭",
		Slot = "Primary", Class = "Shotgun", Faction = "Fried Chicken Stand", Kind = "hitscan",
		Price = 650,
		Description = "Two huge blasts back to back, then a long reload.",
		Damage = 19, Pellets = 8, HeadshotMultiplier = 1.2, Cooldown = 0.3, Automatic = false,
		Range = 80, Spread = 0.1, FalloffStart = 10, FalloffEnd = 40, FalloffMin = 0.3, MagSize = 2, ReloadTime = 2.4,
		Look = { Shape = "Block", Size = Vector3.new(1, 0.6, 2.6), Color = Color3.fromRGB(200, 130, 50), Accent = Color3.fromRGB(190, 70, 50) },
		ProjectileColor = Color3.fromRGB(230, 170, 70),
		Sound = "rbxasset://sounds/Rocket shot.wav",
	},
	["Churro"] = {
		Icon = "🍩",
		Slot = "Primary", Class = "Sniper Rifle", Faction = "Bakery", Kind = "hitscan",
		Price = 450,
		Description = "A quick-firing marksman churro of cinnamon sugar. Right-click for the scope.",
		Damage = 55, HeadshotMultiplier = 1.8, Cooldown = 0.42, Automatic = false,
		Range = 600, Spread = 0.045, Zoom = true, ScopeSpeed = 11, MagSize = 8, ReloadTime = 2.2,
		Look = { Shape = "Block", Size = Vector3.new(0.6, 0.6, 4), Color = Color3.fromRGB(200, 130, 60), Accent = Color3.fromRGB(240, 200, 150) },
		ProjectileColor = Color3.fromRGB(240, 200, 150),
		Sound = "rbxasset://sounds/Rocket shot.wav",
	},
	["Shish Kebab"] = {
		Icon = "🍢",
		Slot = "Primary", Class = "Sniper Rifle", Faction = "Pretzel Stand", Kind = "thrown",
		Price = 650,
		Description = "Throw the skewer like a spear. It flies fast, drops a little and sticks where it lands. One body hit plus any hit finishes someone. Right-click to aim.",
		Damage = 130, HeadshotMultiplier = 2, Cooldown = 1.5, Automatic = false,
		Range = 800, Spread = 0.08, Zoom = true, ScopeSpeed = 7, MagSize = 3, ReloadTime = 2.4,
		Speed = 280, GravityScale = 0.18, Lifetime = 3, ProjectileRadius = 0.35,
		Look = { Shape = "Block", Size = Vector3.new(0.5, 0.5, 4.5), Color = Color3.fromRGB(150, 90, 60), Accent = Color3.fromRGB(80, 160, 60) },
		ProjectileColor = Color3.fromRGB(255, 160, 60),
		Sound = "rbxasset://sounds/swordlunge.wav",
	},

	---------------------------------------------------------------- Secondary
	["Mustard Bottle"] = {
		Icon = "🧴",
		Slot = "Secondary", Class = "Pistol", Faction = "Burger Joint", Kind = "hitscan",
		Price = 0, -- starter: everyone has it
		Description = "Semi-automatic and dependable.",
		Damage = 30, HeadshotMultiplier = 1.5, Cooldown = 0.2, Automatic = false,
		Range = 220, Spread = 0.012, FalloffStart = 50, FalloffEnd = 130, FalloffMin = 0.65, MagSize = 12, ReloadTime = 1.3,
		Look = { Shape = "Block", Size = Vector3.new(0.7, 0.7, 1.6), Color = Color3.fromRGB(250, 210, 30), Accent = Color3.fromRGB(250, 250, 250) },
		ProjectileColor = Color3.fromRGB(250, 210, 30),
		Sound = "rbxasset://sounds/paintball.wav",
	},
	["Hot Sauce Bottle"] = {
		Icon = "🌶️",
		Slot = "Secondary", Class = "Pistol", Faction = "Mexican Grill", Kind = "hitscan",
		Price = 200,
		Description = "Every hit sets them burning.",
		Damage = 22, HeadshotMultiplier = 1.4, Cooldown = 0.22, Automatic = false,
		Range = 200, Spread = 0.015, FalloffStart = 50, FalloffEnd = 130, FalloffMin = 0.65, MagSize = 10, ReloadTime = 1.4,
		Effect = { Type = "Burn", Damage = 5, Ticks = 4, Interval = 0.5 },
		Look = { Shape = "Block", Size = Vector3.new(0.6, 0.6, 1.5), Color = Color3.fromRGB(230, 60, 20), Accent = Color3.fromRGB(40, 140, 60) },
		ProjectileColor = Color3.fromRGB(255, 90, 20),
		Sound = "rbxasset://sounds/paintball.wav",
	},
	["Juice Box"] = {
		Icon = "🧃",
		Slot = "Secondary", Class = "Burst Pistol", Faction = "Boba Shop", Kind = "hitscan",
		Price = 250,
		Description = "Three-round bursts.",
		Damage = 18, HeadshotMultiplier = 1.4, Cooldown = 0.45, Automatic = false,
		Burst = 3, BurstDelay = 0.06,
		Range = 200, Spread = 0.02, FalloffStart = 50, FalloffEnd = 130, FalloffMin = 0.65, MagSize = 18, ReloadTime = 1.5,
		Look = { Shape = "Block", Size = Vector3.new(1, 1.3, 0.7), Color = Color3.fromRGB(250, 150, 40), Accent = Color3.fromRGB(255, 255, 255) },
		ProjectileColor = Color3.fromRGB(250, 150, 40),
		Sound = "rbxasset://sounds/paintball.wav",
	},

	["Bucket of Chicken"] = {
		Icon = "🍗",
		Slot = "Secondary", Class = "LMG", Faction = "Fried Chicken Stand", Kind = "hitscan",
		Price = 0, -- starter: everyone has it
		Description = "A sustained barrage of chicken pieces. Huge magazine, slow reload.",
		Damage = 16, HeadshotMultiplier = 1.3, Cooldown = 0.09, Automatic = true,
		Range = 260, Spread = 0.05, FalloffStart = 70, FalloffEnd = 180, FalloffMin = 0.7, MagSize = 80, ReloadTime = 4,
		Look = { Shape = "Cylinder", Size = Vector3.new(2, 1.8, 1.8), Color = Color3.fromRGB(220, 40, 40), Accent = Color3.fromRGB(250, 250, 250) },
		ProjectileColor = Color3.fromRGB(210, 140, 50),
		Sound = "rbxasset://sounds/paintball.wav",
	},
	["Oversized Burrito"] = {
		Icon = "🌯",
		Slot = "Secondary", Class = "Rocket Launcher", Faction = "Mexican Grill", Kind = "projectile",
		Price = 0, -- starter: everyone has it
		Description = "Launches explosive burritos that leave you burning.",
		Damage = 140, Radius = 12, Cooldown = 1, Automatic = false,
		Range = 300, Speed = 90, GravityScale = 0.1, Lifetime = 4, MagSize = 1, ReloadTime = 2.2,
		Effect = { Type = "Burn", Damage = 5, Ticks = 4, Interval = 0.5 },
		Look = { Shape = "Cylinder", Size = Vector3.new(3, 1.4, 1.4), Color = Color3.fromRGB(235, 210, 160), Accent = Color3.fromRGB(150, 90, 50) },
		ProjectileColor = Color3.fromRGB(235, 210, 160), ProjectileSize = 1.6,
		Sound = "rbxasset://sounds/Rocket shot.wav",
	},
	["Soy Sauce Dispenser"] = {
		Icon = "🍶",
		Slot = "Secondary", Class = "Pistol", Faction = "Sushi Bar", Kind = "hitscan",
		Price = 300,
		Description = "Very accurate, and headshots hurt.",
		Damage = 27, HeadshotMultiplier = 1.7, Cooldown = 0.24, Automatic = false,
		Range = 260, Spread = 0.006, FalloffStart = 70, FalloffEnd = 170, FalloffMin = 0.7, MagSize = 12, ReloadTime = 1.4,
		Look = { Shape = "Block", Size = Vector3.new(0.7, 1, 0.7), Color = Color3.fromRGB(240, 240, 235), Accent = Color3.fromRGB(200, 40, 40) },
		ProjectileColor = Color3.fromRGB(70, 40, 25),
		Sound = "rbxasset://sounds/paintball.wav",
	},
	["Wasabi Tube"] = {
		Icon = "🍣",
		Slot = "Secondary", Class = "Heavy Pistol", Faction = "Sushi Bar", Kind = "hitscan",
		Price = 400,
		Description = "Big damage, small tube.",
		Damage = 46, HeadshotMultiplier = 1.6, Cooldown = 0.42, Automatic = false,
		Range = 230, Spread = 0.012, FalloffStart = 50, FalloffEnd = 140, FalloffMin = 0.65, MagSize = 6, ReloadTime = 1.7,
		Look = { Shape = "Block", Size = Vector3.new(0.5, 0.5, 1.6), Color = Color3.fromRGB(120, 190, 70), Accent = Color3.fromRGB(240, 240, 240) },
		ProjectileColor = Color3.fromRGB(120, 200, 70),
		Sound = "rbxasset://sounds/paintball.wav",
	},
	["Coffee Cup"] = {
		Icon = "☕",
		Slot = "Secondary", Class = "Hand Cannon", Faction = "Bakery", Kind = "hitscan",
		Price = 500,
		Description = "Piping-hot single shots. Slow, but they hit hard.",
		Damage = 62, HeadshotMultiplier = 1.5, Cooldown = 0.7, Automatic = false,
		Range = 250, Spread = 0.01, FalloffStart = 60, FalloffEnd = 150, FalloffMin = 0.7, MagSize = 5, ReloadTime = 2,
		Look = { Shape = "Cylinder", Size = Vector3.new(1.2, 0.8, 0.8), Color = Color3.fromRGB(245, 240, 230), Accent = Color3.fromRGB(110, 70, 40) },
		ProjectileColor = Color3.fromRGB(120, 80, 50),
		Sound = "rbxasset://sounds/Rocket shot.wav",
	},
	["Candy Dispenser"] = {
		Icon = "🍬",
		Slot = "Secondary", Class = "Machine Pistol", Faction = "Candy Shop", Kind = "hitscan",
		Price = 450,
		Description = "Sprays candy at an extreme fire rate.",
		Damage = 9, HeadshotMultiplier = 1.3, Cooldown = 0.05, Automatic = true,
		Range = 150, Spread = 0.05, FalloffStart = 25, FalloffEnd = 80, FalloffMin = 0.5, MagSize = 30, ReloadTime = 1.5,
		Look = { Shape = "Block", Size = Vector3.new(0.4, 1.4, 0.5), Color = Color3.fromRGB(80, 170, 255), Accent = Color3.fromRGB(255, 120, 200) },
		ProjectileColor = Color3.fromRGB(255, 120, 200),
		Sound = "rbxasset://sounds/paintball.wav",
	},
	["Whipped Cream Can"] = {
		Icon = "🍨",
		Slot = "Secondary", Class = "Auto Pistol", Faction = "Ice Cream Parlor", Kind = "hitscan",
		Price = 400,
		Description = "A continuous spray that slightly slows whoever it hits.",
		Damage = 11, HeadshotMultiplier = 1.3, Cooldown = 0.085, Automatic = true,
		Range = 160, Spread = 0.04, FalloffStart = 30, FalloffEnd = 90, FalloffMin = 0.5, MagSize = 24, ReloadTime = 1.6,
		Effect = { Type = "Slow", Amount = 0.85, Duration = 0.8 },
		Look = { Shape = "Cylinder", Size = Vector3.new(1.6, 0.6, 0.6), Color = Color3.fromRGB(220, 225, 235), Accent = Color3.fromRGB(255, 255, 255) },
		ProjectileColor = Color3.fromRGB(255, 255, 255),
		Sound = "rbxasset://sounds/paintball.wav",
	},
	["Mini Corn Dog"] = {
		Icon = "🌭",
		Slot = "Secondary", Class = "Sawed-Off Shotgun", Faction = "Fried Chicken Stand", Kind = "hitscan",
		Price = 450,
		Description = "Two close-range blasts, then reload.",
		Damage = 14, Pellets = 6, HeadshotMultiplier = 1.2, Cooldown = 0.35, Automatic = false,
		Range = 60, Spread = 0.12, FalloffStart = 8, FalloffEnd = 30, FalloffMin = 0.3, MagSize = 2, ReloadTime = 1.9,
		Look = { Shape = "Block", Size = Vector3.new(0.5, 0.5, 1.4), Color = Color3.fromRGB(200, 130, 50), Accent = Color3.fromRGB(190, 70, 50) },
		ProjectileColor = Color3.fromRGB(230, 170, 70),
		Sound = "rbxasset://sounds/Rocket shot.wav",
	},
	["Salt Shaker"] = {
		Icon = "🧂",
		Slot = "Secondary", Class = "Pocket Shotgun", Faction = "Pretzel Stand", Kind = "hitscan",
		Price = 350,
		Description = "A pocket-sized spread of salt for close calls.",
		Damage = 11, Pellets = 5, HeadshotMultiplier = 1.2, Cooldown = 0.45, Automatic = false,
		Range = 60, Spread = 0.1, FalloffStart = 8, FalloffEnd = 30, FalloffMin = 0.3, MagSize = 4, ReloadTime = 1.8,
		Look = { Shape = "Block", Size = Vector3.new(0.6, 1, 0.6), Color = Color3.fromRGB(235, 240, 245), Accent = Color3.fromRGB(190, 195, 200) },
		ProjectileColor = Color3.fromRGB(250, 250, 250),
		Sound = "rbxasset://sounds/paintball.wav",
	},
	["Whole Pizza"] = {
		Icon = "🍕",
		Slot = "Secondary", Class = "LMG", Faction = "Pizzeria", Kind = "hitscan",
		Price = 450,
		Description = "A rotating disc magazine of pizza. Handles faster than other LMGs.",
		Damage = 15, HeadshotMultiplier = 1.3, Cooldown = 0.085, Automatic = true,
		Range = 260, Spread = 0.05, FalloffStart = 70, FalloffEnd = 180, FalloffMin = 0.7, MagSize = 70, ReloadTime = 3.6,
		Look = { Shape = "Cylinder", Size = Vector3.new(0.4, 2.2, 2.2), Color = Color3.fromRGB(250, 200, 80), Accent = Color3.fromRGB(190, 50, 40) },
		ProjectileColor = Color3.fromRGB(190, 50, 40),
		Sound = "rbxasset://sounds/paintball.wav",
	},
	["Loaded Nachos"] = {
		Icon = "🧀",
		Slot = "Secondary", Class = "LMG", Faction = "Mexican Grill", Kind = "hitscan",
		Price = 550,
		Description = "A high-capacity chip launcher with a little spice.",
		Damage = 14, HeadshotMultiplier = 1.3, Cooldown = 0.08, Automatic = true,
		Range = 250, Spread = 0.055, FalloffStart = 60, FalloffEnd = 170, FalloffMin = 0.65, MagSize = 100, ReloadTime = 4.5,
		Effect = { Type = "Burn", Damage = 2, Ticks = 2, Interval = 0.5 },
		Look = { Shape = "Block", Size = Vector3.new(1.6, 0.8, 1.6), Color = Color3.fromRGB(240, 200, 90), Accent = Color3.fromRGB(255, 170, 30) },
		ProjectileColor = Color3.fromRGB(240, 200, 90),
		Sound = "rbxasset://sounds/paintball.wav",
	},
	["Takeout Box"] = {
		Icon = "🥡",
		Slot = "Secondary", Class = "LMG", Faction = "Chinese Takeout", Kind = "hitscan",
		Price = 650,
		Description = "A continuous stream of fried rice. Enormous magazine.",
		Damage = 12, HeadshotMultiplier = 1.3, Cooldown = 0.06, Automatic = true,
		Range = 220, Spread = 0.06, FalloffStart = 50, FalloffEnd = 150, FalloffMin = 0.65, MagSize = 100, ReloadTime = 4.2,
		Look = { Shape = "Block", Size = Vector3.new(1.3, 1.5, 1.3), Color = Color3.fromRGB(245, 245, 240), Accent = Color3.fromRGB(200, 40, 40) },
		ProjectileColor = Color3.fromRGB(250, 240, 200),
		Sound = "rbxasset://sounds/paintball.wav",
	},
	["Giant Soda Cup"] = {
		Icon = "🥤",
		Slot = "Secondary", Class = "Rocket Launcher", Faction = "Burger Joint", Kind = "projectile",
		Price = 500,
		Description = "Pressurized soda blasts that send people flying. Holds 2.",
		Damage = 95, Radius = 14, Knockback = 95, Cooldown = 0.9, Automatic = false,
		Range = 300, Speed = 100, GravityScale = 0.15, Lifetime = 4, MagSize = 2, ReloadTime = 2.4,
		Look = { Shape = "Cylinder", Size = Vector3.new(2.6, 1.3, 1.3), Color = Color3.fromRGB(230, 50, 50), Accent = Color3.fromRGB(255, 255, 255) },
		ProjectileColor = Color3.fromRGB(110, 60, 40), ProjectileSize = 1.4, SplashColor = Color3.fromRGB(150, 90, 60),
		Sound = "rbxasset://sounds/Rocket shot.wav",
	},
	["Sub Sandwich"] = {
		Icon = "🥪",
		Slot = "Secondary", Class = "Rocket Launcher", Faction = "Bakery", Kind = "projectile",
		Price = 600,
		Description = "Launches an entire sandwich. A big, slow boom.",
		Damage = 150, Radius = 11, Cooldown = 1, Automatic = false,
		Range = 300, Speed = 75, GravityScale = 0.2, Lifetime = 4.5, MagSize = 1, ReloadTime = 2.4,
		Look = { Shape = "Cylinder", Size = Vector3.new(3, 1.2, 1.2), Color = Color3.fromRGB(225, 175, 100), Accent = Color3.fromRGB(110, 190, 60) },
		ProjectileColor = Color3.fromRGB(225, 175, 100), ProjectileSize = 1.8,
		Sound = "rbxasset://sounds/Rocket shot.wav",
	},
	["Giant Smoothie"] = {
		Icon = "🍓",
		Slot = "Secondary", Class = "Rocket Launcher", Faction = "Ice Cream Parlor", Kind = "projectile",
		Price = 650,
		Description = "Big splashing fruit blasts that slow everyone caught in them.",
		Damage = 100, Radius = 15, Cooldown = 1, Automatic = false,
		Range = 300, Speed = 85, GravityScale = 0.25, Lifetime = 4, MagSize = 1, ReloadTime = 2.3,
		Effect = { Type = "Slow", Amount = 0.5, Duration = 2.5 },
		Look = { Shape = "Cylinder", Size = Vector3.new(2.4, 1.4, 1.4), Color = Color3.fromRGB(240, 90, 130), Accent = Color3.fromRGB(255, 255, 255) },
		ProjectileColor = Color3.fromRGB(240, 90, 130), ProjectileSize = 1.6, SplashColor = Color3.fromRGB(255, 120, 160),
		Sound = "rbxasset://sounds/Rocket shot.wav",
	},
	["Stuffed Calzone"] = {
		Icon = "🥟",
		Slot = "Secondary", Class = "Rocket Launcher", Faction = "Pizzeria", Kind = "projectile",
		Price = 700,
		Description = "Bursts into molten cheese that keeps burning.",
		Damage = 120, Radius = 12, Cooldown = 1, Automatic = false,
		Range = 300, Speed = 85, GravityScale = 0.15, Lifetime = 4, MagSize = 1, ReloadTime = 2.3,
		Effect = { Type = "Burn", Damage = 6, Ticks = 5, Interval = 0.5 },
		Look = { Shape = "Ball", Size = Vector3.new(1.6, 1, 2.4), Color = Color3.fromRGB(230, 170, 80), Accent = Color3.fromRGB(255, 220, 90) },
		ProjectileColor = Color3.fromRGB(230, 170, 80), ProjectileSize = 1.6, SplashColor = Color3.fromRGB(255, 220, 90),
		Sound = "rbxasset://sounds/Rocket shot.wav",
	},

	---------------------------------------------------------------- Melee
	["Baguette"] = {
		Icon = "🥖",
		Slot = "Melee", Class = "Bat", Faction = "Bakery", Kind = "melee",
		Price = 0, -- starter: everyone has it
		Description = "Bonk people up close and knock them back.",
		Damage = 70, Cooldown = 0.6, Automatic = false, Range = 9, Knockback = 70,
		Look = { Shape = "Block", Size = Vector3.new(0.7, 0.7, 5), Color = Color3.fromRGB(214, 160, 90), Accent = Color3.fromRGB(240, 210, 150) },
		Sound = "rbxasset://sounds/swordslash.wav",
	},
	["Pizza Cutter"] = {
		Icon = "🍕",
		Slot = "Melee", Class = "Knife", Faction = "Pizzeria", Kind = "melee",
		Price = 200,
		Description = "Quick slices. Faster than the Baguette but shorter.",
		Damage = 50, Cooldown = 0.35, Automatic = false, Range = 7, Knockback = 20,
		Look = { Shape = "Cylinder", Size = Vector3.new(0.3, 2, 2), Color = Color3.fromRGB(200, 205, 210), Accent = Color3.fromRGB(220, 60, 50) },
		Sound = "rbxasset://sounds/swordslash.wav",
	},

	---------------------------------------------------------------- Throwable
	["Meatball"] = {
		Icon = "🧆",
		Slot = "Throwable", Class = "Grenade", Faction = "Pizzeria", Kind = "projectile",
		Price = 0, AbilityCooldown = 12,
		Description = "A standard explosive meatball grenade.",
		Damage = 130, Radius = 12, Cooldown = 0.8, Automatic = false,
		Range = 200, Speed = 70, GravityScale = 1, Lifetime = 3,
		Look = { Shape = "Ball", Size = Vector3.new(1.2, 1.2, 1.2), Color = Color3.fromRGB(120, 60, 40), Accent = Color3.fromRGB(200, 40, 30) },
		ProjectileColor = Color3.fromRGB(120, 60, 40), ProjectileSize = 1.2,
		Sound = "rbxasset://sounds/swordlunge.wav",
	},
	["Slushie"] = {
		Icon = "🥤",
		Slot = "Throwable", Class = "Freeze Grenade", Faction = "Ice Cream Parlor", Kind = "projectile",
		Price = 0, AbilityCooldown = 15,
		Description = "Freezes everyone in the splash so they move slowly.",
		Damage = 35, Radius = 14, Cooldown = 0.8, Automatic = false,
		Range = 200, Speed = 70, GravityScale = 1, Lifetime = 3,
		Effect = { Type = "Slow", Amount = 0.4, Duration = 3 },
		Look = { Shape = "Cylinder", Size = Vector3.new(1.6, 1, 1), Color = Color3.fromRGB(60, 150, 255), Accent = Color3.fromRGB(255, 80, 120) },
		ProjectileColor = Color3.fromRGB(120, 200, 255), ProjectileSize = 1.2,
		Sound = "rbxasset://sounds/swordlunge.wav",
	},
	["Watermelon"] = {
		Icon = "🍉",
		Slot = "Throwable", Class = "Heavy Grenade", Faction = "Pretzel Stand", Kind = "projectile",
		Price = 0, AbilityCooldown = 20,
		Description = "Heavy and short-range, but a huge splash.",
		Damage = 160, Radius = 16, Cooldown = 0.8, Automatic = false,
		Range = 200, Speed = 55, GravityScale = 1.3, Lifetime = 3,
		Look = { Shape = "Ball", Size = Vector3.new(2, 2, 2), Color = Color3.fromRGB(60, 160, 60), Accent = Color3.fromRGB(30, 100, 40) },
		ProjectileColor = Color3.fromRGB(60, 160, 60), ProjectileSize = 2, SplashColor = Color3.fromRGB(240, 60, 80),
		Sound = "rbxasset://sounds/swordlunge.wav",
	},
	["Banana Peel"] = {
		Icon = "🍌",
		Slot = "Throwable", Class = "Trap", Faction = "Candy Shop", Kind = "trap",
		Price = 0, AbilityCooldown = 14,
		Description = "Drop it on the floor. Enemies who step on it slip and fall.",
		Damage = 25, Cooldown = 0.5, Automatic = false, TriggerRadius = 3.5, TrapLifetime = 60,
		Effect = { Type = "Slip", Duration = 1.5 },
		Look = { Shape = "Block", Size = Vector3.new(1.4, 0.3, 1.8), Color = Color3.fromRGB(255, 225, 60), Accent = Color3.fromRGB(120, 90, 30) },
		Sound = "rbxasset://sounds/swordlunge.wav",
	},
	["Bubble Gum"] = {
		Icon = "🍬",
		Slot = "Throwable", Class = "Trap", Faction = "Candy Shop", Kind = "trap",
		Price = 0, AbilityCooldown = 16,
		Description = "A sticky patch. Enemies who walk in get stuck.",
		Damage = 15, Cooldown = 0.5, Automatic = false, TriggerRadius = 4, TrapLifetime = 60,
		Effect = { Type = "Root", Duration = 2.5 },
		Look = { Shape = "Cylinder", Size = Vector3.new(0.3, 3, 3), Color = Color3.fromRGB(255, 130, 200), Accent = Color3.fromRGB(255, 180, 230) },
		Sound = "rbxasset://sounds/swordlunge.wav",
	},
}

-- Attribute names can only have letters, numbers and _, so "Ketchup Bottle"
-- is stored as "KetchupBottle"
function WeaponConfig.attributeName(weaponName: string): string
	return (string.gsub(weaponName, "[^%w_]", ""))
end

-- How much of a gun's damage is left at a distance (1 = full damage)
function WeaponConfig.falloff(stats, distance: number): number
	if not stats.FalloffStart or not stats.FalloffEnd or distance <= stats.FalloffStart then
		return 1
	end
	local t = math.clamp((distance - stats.FalloffStart) / (stats.FalloffEnd - stats.FalloffStart), 0, 1)
	return 1 + ((stats.FalloffMin or 1) - 1) * t
end

-- Random spread around an aim direction. The shooter's computer and the
-- server use the same seed for "rng", so they agree on where every pellet goes.
function WeaponConfig.spreadDirection(origin: Vector3, direction: Vector3, spread: number, rng: Random): Vector3
	if spread <= 0 then
		return direction
	end
	local x = (rng:NextNumber() - 0.5) * 2 * spread
	local y = (rng:NextNumber() - 0.5) * 2 * spread
	return (CFrame.lookAt(origin, origin + direction) * CFrame.Angles(x, y, 0)).LookVector
end

-- Right-click to aim down sights. Each class zooms in a different amount:
--   Fov      how wide you see while aiming (normal is GameConfig.FieldOfView;
--            smaller = more zoom)
--   Spread   shots get this much tighter (0.5 = half the spread)
-- A weapon can set its own AimFov / AimSpread to override its class.
-- Weapons with Zoom = true (the sniper) show a scope instead.
-- Melee weapons and throwables don't aim.
WeaponConfig.AimByClass = {
	["Assault Rifle"] = { Fov = 55, Spread = 0.45 },
	["SMG"] = { Fov = 62, Spread = 0.6 },
	["LMG"] = { Fov = 58, Spread = 0.55 },
	["Sniper Rifle"] = { Fov = 30, Spread = 0.04 }, -- wild from the hip, dead on through the scope
	["Shotgun"] = { Fov = 68, Spread = 0.8 },
	["Rocket Launcher"] = { Fov = 60, Spread = 1 },
	["Pistol"] = { Fov = 64, Spread = 0.5 },
	["Burst Pistol"] = { Fov = 64, Spread = 0.5 },
	["Heavy Pistol"] = { Fov = 62, Spread = 0.5 },
	["Hand Cannon"] = { Fov = 60, Spread = 0.5 },
	["Machine Pistol"] = { Fov = 66, Spread = 0.6 },
	["Auto Pistol"] = { Fov = 66, Spread = 0.6 },
	["Sawed-Off Shotgun"] = { Fov = 70, Spread = 0.85 },
	["Pocket Shotgun"] = { Fov = 70, Spread = 0.85 },
}

-- Final numbers for a weapon at a rarity (1 = Common), with the faction
-- bonus included. Everything that uses weapon numbers goes through this.
function WeaponConfig.getStats(weaponName: string, rarity: number?)
	local base = WeaponConfig.Weapons[weaponName]
	if not base then
		return nil
	end
	local stats = table.clone(base)
	stats.Name = weaponName

	local faction = WeaponConfig.Factions[base.Faction or ""]
	local bonus = if faction then faction.Bonus else {}
	for key, multiplier in bonus do
		if key == "EffectDuration" then
			if stats.Effect and stats.Effect.Duration then
				stats.Effect = table.clone(stats.Effect)
				stats.Effect.Duration *= multiplier
			end
		elseif type(stats[key]) == "number" then
			stats[key] *= multiplier
		end
	end

	-- Abilities (throwables) have no rarity: they're the same for everyone
	local level = if base.Slot == "Throwable" then 1 else rarity or 1
	local tier = WeaponConfig.Rarities[math.clamp(level, 1, #WeaponConfig.Rarities)]
	local multiplier = GameConfig.DamageMultiplier or 1
	stats.Damage = (stats.Damage or 0) * tier.Damage * multiplier
	if stats.Effect and stats.Effect.Damage then
		stats.Effect = table.clone(stats.Effect)
		stats.Effect.Damage *= multiplier
	end
	if stats.MagSize then
		stats.MagSize = math.floor(stats.MagSize * tier.MagSize + 0.5)
	end
	stats.RarityName = tier.Name
	stats.RarityColor = tier.Color

	-- Aiming down sights
	local aim = WeaponConfig.AimByClass[stats.Class or ""]
	if aim and stats.Slot ~= "Melee" and stats.Slot ~= "Throwable" then
		stats.AimFov = stats.AimFov or (if stats.Zoom then stats.ZoomFov else nil) or aim.Fov
		stats.AimSpread = stats.AimSpread or aim.Spread
	end
	return stats
end

-- How spread out a weapon's shots are, hip-firing or aiming down sights.
-- Your computer and the server both use this, so they agree.
function WeaponConfig.shotSpread(stats, aiming: boolean?): number
	local spread = stats.Spread or 0
	if aiming and stats.AimFov then
		spread *= stats.AimSpread or 1
	end
	return spread
end

-- Thrown food (Kind "thrown") leaves your hand a little in front of your
-- eyes. The server and every computer use this, so they all fly it the
-- same way. Returns where it starts and how fast it goes.
function WeaponConfig.throwStart(stats, origin: Vector3, direction: Vector3): (Vector3, Vector3)
	local start = origin + direction * 1.5
	local velocity = direction * (stats.Speed or 150)
	return start, velocity
end

-- Weapon names in store order: by slot, then price
function WeaponConfig.sortedNames(): { string }
	local slotOrder = {}
	for i, slot in WeaponConfig.Slots do
		slotOrder[slot] = i
	end
	local names = {}
	for name in WeaponConfig.Weapons do
		table.insert(names, name)
	end
	table.sort(names, function(a, b)
		local wa, wb = WeaponConfig.Weapons[a], WeaponConfig.Weapons[b]
		if wa.Slot ~= wb.Slot then
			return (slotOrder[wa.Slot] or 99) < (slotOrder[wb.Slot] or 99)
		end
		if wa.Price ~= wb.Price then
			return wa.Price < wb.Price
		end
		return a < b
	end)
	return names
end

-- Which page of its slot a weapon is on (an index into WeaponConfig.Pages)
function WeaponConfig.pageOf(weaponName: string): number
	local weapon = WeaponConfig.Weapons[weaponName]
	local pages = weapon and WeaponConfig.Pages[weapon.Slot]
	if not pages then
		return 1
	end
	for i, page in pages do
		if #page.Classes == 0 or table.find(page.Classes, weapon.Class) then
			return i
		end
	end
	return 1
end

-- The weapons on one page of a slot, in store order (the starter first)
function WeaponConfig.namesOnPage(slot: string, pageIndex: number): { string }
	local names = {}
	for _, name in WeaponConfig.sortedNames() do
		if WeaponConfig.Weapons[name].Slot == slot and WeaponConfig.pageOf(name) == pageIndex then
			table.insert(names, name)
		end
	end
	return names
end

-- How a weapon is held and how big it's drawn: two-handed guns in the
-- Secondary slot (LMGs, rocket launchers) are held like a Primary
function WeaponConfig.holdSlot(stats): string
	if stats.Slot == "Secondary" and not WeaponConfig.OneHanded[stats.Class or ""] then
		return "Primary"
	end
	return stats.Slot
end

return WeaponConfig
