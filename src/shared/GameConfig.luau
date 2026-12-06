-- GameConfig: the main game rules. Change the numbers here to tune the game.

local GameConfig = {
	RoundLength = 150, -- seconds in one match (2.5 minutes)
	IntermissionLength = 20, -- seconds in the lobby (the vote menu is open during this time)
	RoundOverLength = 6, -- seconds the winner banner shows before going back to the lobby
	KillsToWin = 15, -- first player to this many kills wins the match early

	MaxHealth = 100,
	RespawnTime = 2, -- seconds before you come back after being eaten
	SpawnShieldTime = 2, -- seconds of protection right after spawning

	-- Coins (spent in the store, press B or click the Store button)
	CurrencyName = "Coins",
	KillReward = 10, -- coins for each kill
	PlayReward = 15, -- coins for finishing a match
	WinReward = 50, -- extra coins for winning a match
	SaveData = true, -- save coins and weapons between visits (needs API access, see README)

	-- Bots join matches when there aren't enough real players.
	-- The game adds bots until there are this many fighters in total (0 = no bots).
	FillWithBotsTo = 6,
	BotSkill = { Min = 0.25, Max = 0.9 }, -- each bot gets a random skill between these (1 = best)

	-- Game modes players can vote for. (Only Free-for-All is built so far.)
	Modes = {
		{ Name = "Free-for-All", Description = "Every player for themselves" },
	},

	SodaHeal = 35, -- health from a soda pickup
	SodaRespawnTime = 15, -- seconds before a soda comes back

	-- How players move. Bigger numbers = faster.
	Movement = {
		WalkSpeed = 22, -- normal running speed (Roblox's default is 16)
		JumpPower = 50,

		SlideSpeed = 60, -- speed at the start of a slide (C or Ctrl while running)
		SlideTime = 0.7, -- how long a slide lasts
		SlideCooldown = 0.6,

		DashSpeed = 90, -- speed of a dash (Shift)
		DashTime = 0.16, -- how long a dash lasts
		DashCooldown = 1.5,

		DoubleJumpPower = 48, -- upward speed of the second jump (Space in the air)
	},
}

return GameConfig
