-- StatusEffects: spicy burns, freezing, sticky gum and slipping.
--
-- Effects are stored as attributes on the character, holding the server
-- time when they end. The player's own Movement script reads them, bots
-- read them too, and every player's screen tints the character's outline
-- while one is active (see client/Outlines):
--   BurnUntil                on fire (damage over time)
--   SlowUntil + SlowAmount   move at SlowAmount speed (0.4 = 40%)
--   RootUntil                can't move or jump
--   SlipUntil                fallen over

local StatusEffects = {}

local function now(): number
	return workspace:GetServerTimeNow()
end

-- dealDamage(humanoid, amount) is passed in by CombatService so burn
-- damage counts as a kill for whoever set you on fire.
function StatusEffects.apply(humanoid: Humanoid, effect, dealDamage: (Humanoid, number) -> ())
	local character = humanoid.Parent :: Model?
	if not character or humanoid.Health <= 0 or character:FindFirstChildOfClass("ForceField") then
		return
	end

	if effect.Type == "Burn" then
		local ticks = effect.Ticks or 4
		local interval = effect.Interval or 0.5
		character:SetAttribute("BurnUntil", now() + ticks * interval)
		task.spawn(function()
			for _ = 1, ticks do
				task.wait(interval)
				if humanoid.Health <= 0 or humanoid.Parent == nil then
					return
				end
				dealDamage(humanoid, effect.Damage or 3)
			end
		end)
	elseif effect.Type == "Slow" then
		character:SetAttribute("SlowAmount", effect.Amount or 0.5)
		character:SetAttribute("SlowUntil", now() + (effect.Duration or 3))
	elseif effect.Type == "Root" then
		character:SetAttribute("RootUntil", now() + (effect.Duration or 2))
	elseif effect.Type == "Slip" then
		character:SetAttribute("SlipUntil", now() + (effect.Duration or 1.2))
	end
end

return StatusEffects
