-- GameConfig: the main game rules. Change the numbers here to tune the game.

local GameConfig = {
	RoundLength = 150, -- seconds in one match (2.5 minutes)
	IntermissionLength = 20, -- seconds in the lobby (the vote menu is open during this time)
	RoundOverLength = 6, -- seconds the winner banner shows before going back to the lobby
	KillsToWin = 15, -- Free-for-All: the first player to this many kills wins the match early
	TeamKillsToWin = 40, -- Team Deathmatch: the first team to this many kills wins early

	-- Health and damage balance
	MaxHealth = 200, -- everyone's health
	DamageMultiplier = 1, -- makes every weapon stronger (above 1) or weaker (below 1)
	RegenDelay = 5, -- seconds without taking damage before health starts coming back
	RegenPerSecond = 20, -- health per second while regenerating (0 = no regeneration)
	FieldOfView = 80, -- how wide you can see (Roblox's default is 70)
	RespawnTime = 3, -- seconds before you come back after being eaten (time to press "Back to Lobby")
	SpawnShieldTime = 2, -- seconds of protection right after spawning
	QuickMeleeTime = 0.45, -- seconds a quick melee swing (F) takes before you can shoot again

	-- Coins (spent in the store, press B or click the Store button)
	CurrencyName = "Coins",
	-- Assists: hurt someone for over AssistDamage of their health (0.25 = 25%)
	-- in the AssistWindow seconds before someone else finishes them, and you
	-- get AssistShare of the kill coins (0.25 = 25%)
	AssistDamage = 0.25,
	AssistShare = 0.25,
	AssistWindow = 15,
	KillReward = 10, -- coins for each kill
	PlayReward = 15, -- coins for finishing a match
	WinReward = 50, -- extra coins for winning a match
	SaveData = true, -- save coins and weapons between visits (needs API access, see README)

	-- Bots join matches when there aren't enough real players.
	-- The game adds bots until there are this many fighters in total (0 = no bots).
	FillWithBotsTo = 6,
	-- Each bot is easy, medium or hard (Chance = how often), with a random
	-- skill between Min and Max (1 = best: aims well and reacts fast)
	BotSkill = {
		{ Name = "Easy", Chance = 0.5, Min = 0.05, Max = 0.3 },
		{ Name = "Medium", Chance = 0.35, Min = 0.3, Max = 0.6 },
		{ Name = "Hard", Chance = 0.15, Min = 0.6, Max = 0.85 },
	},

	-- Game modes. Players vote only for the map (one vote each), and each
	-- match is one of these modes, picked at random.
	Modes = {
		{ Name = "Free-for-All", Description = "Every player for themselves" },
		{ Name = "Team Deathmatch", Description = "Two teams. Most team kills wins", Teams = true },
	},
	-- The two teams in team modes (Color is for the screen, BrickColor for Roblox's player list)
	Teams = {
		{ Name = "Ketchup", Color = Color3.fromRGB(235, 70, 60), BrickColor = "Bright red" },
		{ Name = "Mustard", Color = Color3.fromRGB(250, 200, 40), BrickColor = "Bright yellow" },
	},

	-- Loadout presets: saved loadouts (weapons, abilities and perks) you
	-- switch between in the Loadout menu (L). Each one can have a name.
	LoadoutPresets = {
		Count = 5, -- how many each player has (the menus have room for 5, on keys 1-5)
		NameLength = 16, -- longest name (letters)
		-- false: you switch presets in the lobby only (Christopher's pick).
		-- true: you can also pick your next preset on the "You got eaten"
		-- screen during a match (keys 1-5). Changing what's IN a preset
		-- always only works in the lobby.
		SwitchWhenEaten = false,
	},

	SodaHeal = 35, -- health from a soda pickup
	SodaRespawnTime = 15, -- seconds before a soda comes back

	-- Where the lobby (a giant 80s food court) is in the world. Anyone closer
	-- than Radius studs to Origin is in the lobby room.
	Lobby = {
		Origin = Vector3.new(0, 0, 600),
		Radius = 150,
	},

	-- How players move. Bigger numbers = faster.
	Movement = {
		WalkSpeed = 22, -- normal running speed (Roblox's default is 16)
		JumpPower = 50,

		SlideSpeed = 62, -- speed at the start of a slide (C or Ctrl while running)
		SlideEndSpeed = 12, -- it slows down smoothly to this speed
		SlideTime = 0.9, -- how long a slide lasts
		SlideCooldown = 0.5,

		ProneHoldTime = 0.45, -- hold C or Ctrl this long (seconds) to lie down

		DashSpeed = 90, -- speed of a dash (Shift, with the Hot Sauce perk)
		DashTime = 0.16, -- how long a dash lasts
		DashCooldown = 1.5,

		DoubleJumpPower = 48, -- upward speed of the second jump (Space in the air, with the Jumping Beans perk)

		CrouchSpeed = 0.55, -- walking speed while crouched (tap C or Ctrl), 0.55 = 55%
		ProneSpeed = 0.22, -- crawling speed while lying down (hold C or Ctrl): a slow army crawl
		AimSpeed = 0.7, -- walking speed while aiming down sights (hold right-click)
	},

	-- Sugar packet ability: press H to pour one into your mouth and heal
	Sugar = {
		Heal = 80, -- total health it gives back
		HealTime = 1.2, -- seconds the healing takes (it starts after pouring; fast, so it feels like a rush)
		PourTime = 1.2, -- seconds of pouring (you can't shoot while pouring)
		Cooldown = 18, -- seconds before you can use it again
		PourWalkSpeed = 0.6, -- walking speed while pouring (0.6 = 60%)
	},
}

return GameConfig
