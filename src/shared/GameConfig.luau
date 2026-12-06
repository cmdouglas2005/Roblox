-- GameConfig: the main game rules. Change the numbers here to tune the game.

local GameConfig = {
	RoundLength = 180, -- seconds in one round (3 minutes)
	IntermissionLength = 12, -- seconds between rounds
	RoundOverLength = 8, -- seconds the winner banner shows
	KillsToWin = 15, -- first player to this many kills wins the round early

	MaxHealth = 100,
	RespawnTime = 3, -- seconds before you come back after being eaten
	SpawnShieldTime = 3, -- seconds of protection right after spawning

	SodaHeal = 35, -- health from a soda pickup
	SodaRespawnTime = 15, -- seconds before a soda comes back
}

return GameConfig
