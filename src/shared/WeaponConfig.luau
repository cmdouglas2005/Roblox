-- WeaponConfig: every food weapon in the game, plus the rules for
-- rarities, factions (restaurant "manufacturers") and status effects.
--
-- Each weapon has:
--   Icon      an emoji shown in the kill feed
--   Slot      which loadout slot it goes in: "Primary", "Secondary", "Melee" or
--             "Throwable". Throwables are abilities: everyone can pick one in the
--             Loadout menu for free, you throw it with G, and it recharges after
--             AbilityCooldown seconds.
--   Class     e.g. "Assault Rifle", "Shotgun" (shown in the store)
--   Faction   which restaurant makes it (gives a small bonus, see Factions below)
--   Kind      how it works:
--               "hitscan"    hits instantly where you aim (guns)
--               "projectile" flies through the air and explodes (rockets, grenades)
--               "melee"      a close-range swing
--               "trap"       placed on the floor, goes off when an enemy walks near
--   Price     cost in the store (0 = everyone owns it from the start)
--   AbilityCooldown  (throwables) seconds before you can throw it again
--   Effect    (optional) a status effect it puts on whoever it hits, see Effects below
--   FalloffStart, FalloffEnd, FalloffMin  (optional, guns) damage drops after
--             FalloffStart studs, down to FalloffMin (0.5 = half) at FalloffEnd studs
--
-- Balance: players have GameConfig.MaxHealth health (200). To make every
-- weapon stronger or weaker at once, change GameConfig.DamageMultiplier.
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

-- The slots that go in your hotbar (keys 1, 2, 3). Your ability isn't in
-- the hotbar: you throw it with G, and the screen shows when it's ready.
WeaponConfig.HotbarSlots = { "Primary", "Secondary", "Melee" }

-- What everyone has equipped until they choose something else
WeaponConfig.DefaultLoadout = {
	Primary = "Cheeseburger",
	Secondary = "Mustard Bottle",
	Melee = "Baguette",
	Throwable = "Meatball",
}

WeaponConfig.Weapons = {
	---------------------------------------------------------------- Primary
	["Cheeseburger"] = {
		Icon = "🍔",
		Slot = "Primary", Class = "Assault Rifle", Faction = "Burger Joint", Kind = "hitscan",
		Price = 0,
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
		Price = 150,
		Description = "Rapid condiment bursts.",
		Damage = 12, HeadshotMultiplier = 1.4, Cooldown = 0.075, Automatic = true,
		Range = 200, Spread = 0.04, FalloffStart = 35, FalloffEnd = 100, FalloffMin = 0.55, MagSize = 35, ReloadTime = 1.6,
		Look = { Shape = "Block", Size = Vector3.new(0.9, 0.9, 2.2), Color = Color3.fromRGB(200, 20, 20), Accent = Color3.fromRGB(250, 250, 250) },
		ProjectileColor = Color3.fromRGB(200, 20, 20),
		Sound = "rbxasset://sounds/paintball.wav",
	},
	["Boba Tea"] = {
		Icon = "🧋",
		Slot = "Primary", Class = "SMG", Faction = "Boba Shop", Kind = "hitscan",
		Price = 250,
		Description = "Rapidly fires tapioca pearls.",
		Damage = 11, HeadshotMultiplier = 1.4, Cooldown = 0.065, Automatic = true,
		Range = 180, Spread = 0.045, FalloffStart = 35, FalloffEnd = 100, FalloffMin = 0.55, MagSize = 40, ReloadTime = 1.7,
		Look = { Shape = "Cylinder", Size = Vector3.new(2.2, 1.1, 1.1), Color = Color3.fromRGB(220, 190, 150), Accent = Color3.fromRGB(40, 30, 30) },
		ProjectileColor = Color3.fromRGB(40, 30, 30),
		Sound = "rbxasset://sounds/paintball.wav",
	},
	["Bucket of Chicken"] = {
		Icon = "🍗",
		Slot = "Primary", Class = "LMG", Faction = "Fried Chicken Stand", Kind = "hitscan",
		Price = 400,
		Description = "A sustained barrage of chicken pieces. Huge magazine, slow reload.",
		Damage = 16, HeadshotMultiplier = 1.3, Cooldown = 0.09, Automatic = true,
		Range = 260, Spread = 0.05, FalloffStart = 70, FalloffEnd = 180, FalloffMin = 0.7, MagSize = 80, ReloadTime = 4,
		Look = { Shape = "Cylinder", Size = Vector3.new(2, 1.8, 1.8), Color = Color3.fromRGB(220, 40, 40), Accent = Color3.fromRGB(250, 250, 250) },
		ProjectileColor = Color3.fromRGB(210, 140, 50),
		Sound = "rbxasset://sounds/paintball.wav",
	},
	["Footlong Hot Dog"] = {
		Icon = "🌭",
		Slot = "Primary", Class = "Sniper Rifle", Faction = "Bakery", Kind = "hitscan",
		Price = 450,
		Description = "High-powered precision shot. Headshots are a one-hit kill. Right-click to use the scope.",
		Damage = 100, HeadshotMultiplier = 2, Cooldown = 1.3, Automatic = false,
		Range = 700, Spread = 0, Zoom = true, MagSize = 5, ReloadTime = 2.4,
		Look = { Shape = "Block", Size = Vector3.new(0.8, 0.8, 4.5), Color = Color3.fromRGB(230, 180, 110), Accent = Color3.fromRGB(180, 70, 50) },
		ProjectileColor = Color3.fromRGB(255, 220, 60),
		Sound = "rbxasset://sounds/Rocket shot.wav",
	},
	["Popcorn Bucket"] = {
		Icon = "🍿",
		Slot = "Primary", Class = "Shotgun", Faction = "Candy Shop", Kind = "hitscan",
		Price = 300,
		Description = "A wide spread of popcorn. Deadly up close.",
		Damage = 15, Pellets = 8, HeadshotMultiplier = 1.2, Cooldown = 0.85, Automatic = false,
		Range = 90, Spread = 0.11, FalloffStart = 12, FalloffEnd = 45, FalloffMin = 0.3, MagSize = 6, ReloadTime = 2.2,
		Look = { Shape = "Block", Size = Vector3.new(1.6, 1.8, 1.6), Color = Color3.fromRGB(230, 40, 40), Accent = Color3.fromRGB(255, 250, 220) },
		ProjectileColor = Color3.fromRGB(255, 250, 220),
		Sound = "rbxasset://sounds/Rocket shot.wav",
	},
	["Oversized Burrito"] = {
		Icon = "🌯",
		Slot = "Primary", Class = "Rocket Launcher", Faction = "Mexican Grill", Kind = "projectile",
		Price = 600,
		Description = "Launches explosive burritos that leave you burning.",
		Damage = 140, Radius = 12, Cooldown = 1, Automatic = false,
		Range = 300, Speed = 90, GravityScale = 0.1, Lifetime = 4, MagSize = 1, ReloadTime = 2.2,
		Effect = { Type = "Burn", Damage = 5, Ticks = 4, Interval = 0.5 },
		Look = { Shape = "Cylinder", Size = Vector3.new(3, 1.4, 1.4), Color = Color3.fromRGB(235, 210, 160), Accent = Color3.fromRGB(150, 90, 50) },
		ProjectileColor = Color3.fromRGB(235, 210, 160), ProjectileSize = 1.6,
		Sound = "rbxasset://sounds/Rocket shot.wav",
	},

	---------------------------------------------------------------- Secondary
	["Mustard Bottle"] = {
		Icon = "🧴",
		Slot = "Secondary", Class = "Pistol", Faction = "Burger Joint", Kind = "hitscan",
		Price = 0,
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

	---------------------------------------------------------------- Melee
	["Baguette"] = {
		Icon = "🥖",
		Slot = "Melee", Class = "Bat", Faction = "Bakery", Kind = "melee",
		Price = 0,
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
	["Sniper Rifle"] = { Fov = 30, Spread = 1 },
	["Shotgun"] = { Fov = 68, Spread = 0.8 },
	["Rocket Launcher"] = { Fov = 60, Spread = 1 },
	["Pistol"] = { Fov = 64, Spread = 0.5 },
	["Burst Pistol"] = { Fov = 64, Spread = 0.5 },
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

return WeaponConfig
