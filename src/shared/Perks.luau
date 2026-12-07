-- Perks: passive abilities. Everyone picks 2 in the Loadout (they're free),
-- and they work all the time. Each one changes a number:
--   MaxHealth   extra health
--   Reload      reload time multiplier (0.75 = 25% faster)
--   Speed       walk speed multiplier
--   Ability     ability (E) recharge time multiplier
--   Sugar       sugar packet (H) recharge time multiplier
--   KillHeal    health you get back for each kill
--   RegenDelay  seconds before health starts coming back (normally 5)
--   Melee       melee damage multiplier
--   Blast       damage you take from explosions (0.75 = 25% less)
--   Mag         magazine size multiplier
--   DoubleJump  you can jump again in the air (Space)
--   Dash        you can dash (Shift)

local Perks = {}

Perks.SlotCount = 2

Perks.List = {
	["Extra Cheese"] = { Icon = "🧀", Order = 1, Description = "+25 max health.", MaxHealth = 25 },
	["Espresso Shot"] = { Icon = "☕", Order = 2, Description = "Reload 25% faster.", Reload = 0.75 },
	["Fast Food"] = { Icon = "🍟", Order = 3, Description = "Run 8% faster.", Speed = 1.08 },
	["Second Helping"] = { Icon = "🍽️", Order = 4, Description = "Your ability (E) recharges 30% faster.", Ability = 0.7 },
	["Sugar Rush"] = { Icon = "🍭", Order = 5, Description = "Your sugar packet (H) recharges 35% faster.", Sugar = 0.65 },
	["Leftovers"] = { Icon = "🥡", Order = 6, Description = "Get 40 health back for every kill.", KillHeal = 40 },
	["Hot Plate"] = { Icon = "♨️", Order = 7, Description = "Health starts coming back after 2.5 seconds instead of 5.", RegenDelay = 2.5 },
	["Tenderizer"] = { Icon = "🔨", Order = 8, Description = "Melee hits (and F) do 30% more damage.", Melee = 1.3 },
	["Thick Crust"] = { Icon = "🍕", Order = 9, Description = "Take 25% less damage from explosions.", Blast = 0.75 },
	["Doggy Bag"] = { Icon = "🛍️", Order = 10, Description = "30% bigger magazines.", Mag = 1.3 },
	["Jumping Beans"] = { Icon = "🥫", Order = 11, Description = "Double jump: press Space again in the air.", DoubleJump = true },
	["Hot Sauce"] = { Icon = "🌶️", Order = 12, Description = "Dash: press Shift for a quick burst of speed (works in the air).", Dash = true },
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
	Dash: boolean,
}

-- All the perks' numbers added together
function Perks.combine(names: { string }): Totals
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
		Dash = false,
	}
	for _, name in names do
		local perk = Perks.List[name]
		if perk then
			totals.MaxHealth += perk.MaxHealth or 0
			totals.Reload *= perk.Reload or 1
			totals.Speed *= perk.Speed or 1
			totals.Ability *= perk.Ability or 1
			totals.Sugar *= perk.Sugar or 1
			totals.KillHeal += perk.KillHeal or 0
			if perk.RegenDelay then
				totals.RegenDelay = math.min(totals.RegenDelay or math.huge, perk.RegenDelay)
			end
			totals.Melee *= perk.Melee or 1
			totals.Blast *= perk.Blast or 1
			totals.Mag *= perk.Mag or 1
			totals.DoubleJump = totals.DoubleJump or perk.DoubleJump == true
			totals.Dash = totals.Dash or perk.Dash == true
		end
	end
	return totals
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
	Dash = "PerkDash",
}

return Perks
