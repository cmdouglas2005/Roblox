-- Levels: you earn XP in matches and level up. Every level up rolls a
-- random perk at a random rarity (chances in shared/Perks.luau): if it's
-- rarer than the one you have, that perk upgrades for good. If not, you get
-- coins instead.
--
-- What the client can see (player attributes, set by the server):
--   "Level"     your level (starts at 1)
--   "XP"        XP so far toward the next level
--   "XPNeeded"  XP the next level takes

local Levels = {}

-- XP for each thing you do
Levels.XP = {
	Kill = 100,
	Assist = 40,
	Match = 100, -- for playing a match to the end
	Win = 200, -- extra for winning it (or being on the winning team)
}

-- Coins when a level-up roll isn't better than the perk you have
Levels.RepeatCoins = 50

-- XP it takes to go from this level to the next: 400 at first, then 100
-- more each level, up to 3000
function Levels.xpToNext(level: number): number
	return math.min(400 + 100 * (math.max(level, 1) - 1), 3000)
end

return Levels
