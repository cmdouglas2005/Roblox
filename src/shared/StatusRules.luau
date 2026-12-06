-- StatusRules: reads status effects off a character (used by the player's
-- Movement script and by bots). The server sets these attributes in
-- StatusEffects.luau. Each holds the server time when the effect ends.

local StatusRules = {}

-- How fast this character may move right now (1 = normal, 0 = can't move)
function StatusRules.speedMultiplier(character: Model): number
	local t = workspace:GetServerTimeNow()
	if (character:GetAttribute("RootUntil") or 0) > t or (character:GetAttribute("SlipUntil") or 0) > t then
		return 0
	end
	if (character:GetAttribute("SlowUntil") or 0) > t then
		return character:GetAttribute("SlowAmount") or 0.5
	end
	return 1
end

function StatusRules.isSlipping(character: Model): boolean
	return (character:GetAttribute("SlipUntil") or 0) > workspace:GetServerTimeNow()
end

return StatusRules
