-- StatusEffects: spicy burns, freezing, sticky gum and slipping.
--
-- Movement effects are stored as attributes on the character, holding the
-- server time when they end. The player's own Movement script reads them:
--   SlowUntil + SlowAmount   move at SlowAmount speed (0.4 = 40%)
--   RootUntil                can't move or jump
--   SlipUntil                fallen over
-- Bots read the same attributes.

local WeaponConfig = require(game:GetService("ReplicatedStorage").Shared.WeaponConfig)

local StatusEffects = {}

local function now(): number
	return workspace:GetServerTimeNow()
end

-- A colored outline on the character while an effect lasts
local function glow(character: Model, effectType: string, duration: number)
	local name = "Effect_" .. effectType
	local existing = character:FindFirstChild(name)
	if existing then
		existing:Destroy()
	end
	local highlight = Instance.new("Highlight")
	highlight.Name = name
	highlight.FillColor = WeaponConfig.EffectColors[effectType] or Color3.new(1, 1, 1)
	highlight.FillTransparency = 0.6
	highlight.OutlineColor = highlight.FillColor
	highlight.DepthMode = Enum.HighlightDepthMode.Occluded
	highlight.Parent = character
	task.delay(duration, function()
		if highlight.Parent then
			highlight:Destroy()
		end
	end)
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
		glow(character, "Burn", ticks * interval)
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
		glow(character, "Slow", effect.Duration or 3)
	elseif effect.Type == "Root" then
		character:SetAttribute("RootUntil", now() + (effect.Duration or 2))
		glow(character, "Root", effect.Duration or 2)
	elseif effect.Type == "Slip" then
		character:SetAttribute("SlipUntil", now() + (effect.Duration or 1.2))
		glow(character, "Slip", effect.Duration or 1.2)
	end
end

return StatusEffects
