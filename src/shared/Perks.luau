-- Perks: passive abilities. Everyone picks 2 in the Loadout (they're free),
-- and they work all the time. Each one changes a number:
--   MaxHealth   extra health
--   Reload      reload time multiplier (0.75 = 25% faster)
--   Speed       walk speed multiplier
--   Ability     ability (Q, E, X) recharge time multiplier
--   Sugar       sugar packet (H) recharge time multiplier
--   KillHeal    health you get back for each kill
--   RegenDelay  seconds before health starts coming back (normally 5)
--   Melee       melee damage multiplier
--   Blast       damage you take from explosions (0.75 = 25% less)
--   Mag         magazine size multiplier
--   DoubleJump  you can jump again in the air (Space); higher rarities jump higher
--   Dash        you can dash (Shift); higher rarities recharge faster
-- Rarer perks are stronger (see RarityPower below).

local GameConfig = require(script.Parent:WaitForChild("GameConfig"))

local Perks = {}

Perks.SlotCount = 2

-- Rarities: every perk starts at Common. Each level up rolls a random perk
-- at a random rarity (see shared/Levels.luau): a better rarity than the one
-- you have upgrades it. Names and colors are the same as weapon rarities.
Perks.RarityNames = { "Common", "Uncommon", "Rare", "Epic", "Legendary", "Mythic" }
Perks.RarityColors = {
	Color3.fromRGB(200, 200, 200),
	Color3.fromRGB(90, 200, 90),
	Color3.fromRGB(70, 150, 255),
	Color3.fromRGB(180, 90, 255),
	Color3.fromRGB(255, 160, 30),
	Color3.fromRGB(255, 215, 60),
}
-- Chance of each rarity on a level-up roll, in percent (adds up to 100)
Perks.RarityChances = { 40, 30, 17, 9, 3.5, 0.5 }
-- How strong a perk is at each rarity: its bonus times this
-- (Mythic Extra Cheese = 25 x 1.75 = +44 health)
Perks.RarityPower = { 1, 1.15, 1.3, 1.45, 1.6, 1.75 }

-- Pick a random rarity using RarityChances
function Perks.rollRarity(random: Random?): number
	local roll = (random or Random.new()):NextNumber() * 100
	for rarity, chance in Perks.RarityChances do
		if roll < chance then
			return rarity
		end
		roll -= chance
	end
	return 1
end

local function percent(x: number): number
	return math.floor(x * 100 + 0.5)
end

-- Each perk's numbers at Common, and Text: what it does (t = its numbers at
-- the rarity you have, from Perks.combine)
Perks.List = {
	["Extra Cheese"] = {
		Icon = "🧀", Order = 1, MaxHealth = 25,
		Text = function(t) return string.format("+%d max health.", t.MaxHealth) end,
	},
	["Espresso Shot"] = {
		Icon = "☕", Order = 2, Reload = 0.75,
		Text = function(t) return string.format("Reload %d%% faster.", percent(1 - t.Reload)) end,
	},
	["Fast Food"] = {
		Icon = "🍟", Order = 3, Speed = 1.08,
		Text = function(t) return string.format("Run %d%% faster.", percent(t.Speed - 1)) end,
	},
	["Second Helping"] = {
		Icon = "🍽️", Order = 4, Ability = 0.7,
		Text = function(t) return string.format("Your abilities (Q, E, X) recharge %d%% faster.", percent(1 - t.Ability)) end,
	},
	["Sugar Rush"] = {
		Icon = "🍭", Order = 5, Sugar = 0.65,
		Text = function(t) return string.format("Your sugar packet (H) recharges %d%% faster.", percent(1 - t.Sugar)) end,
	},
	["Leftovers"] = {
		Icon = "🥡", Order = 6, KillHeal = 40,
		Text = function(t) return string.format("Get %d health back for every kill.", t.KillHeal) end,
	},
	["Hot Plate"] = {
		Icon = "♨️", Order = 7, RegenDelay = 2.5,
		Text = function(t)
			local seconds = string.gsub(string.format("%.1f", t.RegenDelay or GameConfig.RegenDelay), "%.0$", "")
			return string.format("Health starts coming back after %s seconds instead of %d.", seconds, GameConfig.RegenDelay)
		end,
	},
	["Tenderizer"] = {
		Icon = "🔨", Order = 8, Melee = 1.3,
		Text = function(t) return string.format("Melee hits (and F) do %d%% more damage.", percent(t.Melee - 1)) end,
	},
	["Thick Crust"] = {
		Icon = "🍕", Order = 9, Blast = 0.75,
		Text = function(t) return string.format("Take %d%% less damage from explosions.", percent(1 - t.Blast)) end,
	},
	["Doggy Bag"] = {
		Icon = "🛍️", Order = 10, Mag = 1.3,
		Text = function(t) return string.format("%d%% bigger magazines.", percent(t.Mag - 1)) end,
	},
	["Jumping Beans"] = {
		Icon = "🥫", Order = 11, DoubleJump = true,
		Text = function(t)
			local text = "Double jump: press Space again in the air."
			if t.JumpBoost > 1.001 then
				text ..= string.format(" Jumps %d%% higher.", percent(t.JumpBoost - 1))
			end
			return text
		end,
	},
	["Hot Sauce"] = {
		Icon = "🌶️", Order = 12, Dash = true,
		Text = function(t)
			local text = "Dash: press Shift for a burst of speed (works in the air)."
			if t.DashRecharge < 0.999 then
				text ..= string.format(" Recharges %d%% faster.", percent(1 - t.DashRecharge))
			end
			return text
		end,
	},
}

-- What everyone has until they pick something else
Perks.Default = { "Fast Food", "Espresso Shot" }

-- Perk names in menu order
function Perks.sortedNames(): { string }
	local names = {}
	for name in Perks.List do
		table.insert(names, name)
	end
	table.sort(names, function(a, b)
		return Perks.List[a].Order < Perks.List[b].Order
	end)
	return names
end

export type Totals = {
	MaxHealth: number,
	Reload: number,
	Speed: number,
	Ability: number,
	Sugar: number,
	KillHeal: number,
	RegenDelay: number?,
	Melee: number,
	Blast: number,
	Mag: number,
	DoubleJump: boolean,
	JumpBoost: number,
	Dash: boolean,
	DashRecharge: number,
}

-- All the perks' numbers added together. rarities: each perk's rarity
-- (1 = Common, the default)
function Perks.combine(names: { string }, rarities: { [string]: number }?): Totals
	local totals: Totals = {
		MaxHealth = 0,
		Reload = 1,
		Speed = 1,
		Ability = 1,
		Sugar = 1,
		KillHeal = 0,
		RegenDelay = nil,
		Melee = 1,
		Blast = 1,
		Mag = 1,
		DoubleJump = false,
		JumpBoost = 1,
		Dash = false,
		DashRecharge = 1,
	}
	for _, name in names do
		local perk = Perks.List[name]
		if perk then
			local rarity = math.clamp(math.floor((rarities and rarities[name]) or 1), 1, #Perks.RarityPower)
			local power = Perks.RarityPower[rarity]
			-- A bonus grows with rarity: "25 more" becomes "25 x power more",
			-- "25% faster" becomes "25% x power faster"
			local function more(value: number?): number
				return if value then 1 + (value - 1) * power else 1
			end
			totals.MaxHealth += math.floor((perk.MaxHealth or 0) * power + 0.5)
			totals.Reload *= more(perk.Reload)
			totals.Speed *= more(perk.Speed)
			totals.Ability *= more(perk.Ability)
			totals.Sugar *= more(perk.Sugar)
			totals.KillHeal += math.floor((perk.KillHeal or 0) * power + 0.5)
			if perk.RegenDelay then
				-- Each rarity cuts the wait a bit more (Mythic: 1.5 seconds)
				local base = GameConfig.RegenDelay
				local delay = base * (perk.RegenDelay / base) ^ power
				totals.RegenDelay = math.min(totals.RegenDelay or math.huge, delay)
			end
			totals.Melee *= more(perk.Melee)
			totals.Blast *= more(perk.Blast)
			totals.Mag *= more(perk.Mag)
			if perk.DoubleJump then
				totals.DoubleJump = true
				totals.JumpBoost = math.max(totals.JumpBoost, 1 + (power - 1) * 0.4) -- Mythic: 30% higher
			end
			if perk.Dash then
				totals.Dash = true
				totals.DashRecharge = math.min(totals.DashRecharge, 1 / power) -- Mythic: 43% faster
			end
		end
	end
	return totals
end

-- What a perk does at a rarity, in words
function Perks.describe(name: string, rarity: number?): string
	local perk = Perks.List[name]
	if not perk then
		return ""
	end
	return perk.Text(Perks.combine({ name }, { [name] = rarity or 1 }))
end

-- The player attribute that holds a perk's rarity ("PerkRarity_ExtraCheese")
function Perks.rarityAttribute(name: string): string
	return "PerkRarity_" .. string.gsub(name, "[^%w]", "")
end

-- The character attributes the game reads (set by the server at spawn)
Perks.Attributes = {
	Reload = "PerkReload",
	Speed = "PerkSpeed",
	Ability = "PerkAbility",
	Sugar = "PerkSugar",
	KillHeal = "PerkKillHeal",
	RegenDelay = "PerkRegenDelay",
	Melee = "PerkMelee",
	Blast = "PerkBlast",
	Mag = "PerkMag",
	DoubleJump = "PerkDoubleJump",
	JumpBoost = "PerkJumpBoost",
	Dash = "PerkDash",
	DashRecharge = "PerkDashRecharge",
}

return Perks
