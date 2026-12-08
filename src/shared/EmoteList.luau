-- EmoteList: the emotes players can pick from the emote menu (G).
-- Animation = the animation's name in Shared.AnimationIds.
-- Looped emotes keep playing until the player moves, jumps, shoots or picks
-- another one.
-- To add an emote: upload its animation, add its id to AnimationIds, and
-- add a row here.

return {
	{ Id = "EatDonut", Label = "Eat Donut", Icon = "🍩", Animation = "EmoteEatDonut", Looped = false },
	{ Id = "ChefsKiss", Label = "Chef's Kiss", Icon = "👌", Animation = "EmoteChefsKiss", Looped = false },
	{ Id = "VictoryDance", Label = "Victory Dance", Icon = "🎉", Animation = "EmoteVictoryDance", Looped = true },
}
