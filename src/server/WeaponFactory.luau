-- WeaponFactory: makes a weapon Tool. The food model comes from
-- WeaponLooks (shared/WeaponLooks.luau), so it looks the same in your hands,
-- in other players' hands, and when it's thrown.

local Shared = game:GetService("ReplicatedStorage").Shared
local WeaponConfig = require(Shared.WeaponConfig)
local WeaponLooks = require(Shared.WeaponLooks)
local Perks = require(Shared.Perks)

local WeaponFactory = {}

-- Builds a Tool for a weapon at a rarity (1 = Common). perks: the
-- holder's combined perks (Perks.combine), for bigger magazines and faster
-- reloads. The tool's MagSize and ReloadTime attributes include them.
function WeaponFactory.build(weaponName: string, rarity: number, perks: Perks.Totals?): Tool?
	local stats = WeaponConfig.getStats(weaponName, rarity)
	if not stats then
		return nil
	end

	local tool = Instance.new("Tool")
	tool.Name = weaponName
	tool.ToolTip = stats.RarityName .. " " .. stats.Class
	tool.CanBeDropped = false
	tool.RequiresHandle = true
	tool:SetAttribute("Rarity", rarity)
	tool:SetAttribute("Slot", stats.Slot)
	if stats.MagSize then
		-- Doggy Bag perk: bigger magazines (rounded down, so a 2-shot stays 2)
		local magSize = math.max(stats.MagSize, math.floor(stats.MagSize * (if perks then perks.Mag else 1)))
		tool:SetAttribute("Ammo", magSize)
		tool:SetAttribute("MagSize", magSize)
	end
	if stats.ReloadTime then
		-- Espresso Shot perk: faster reloads
		tool:SetAttribute("ReloadTime", stats.ReloadTime * (if perks then perks.Reload else 1))
	end

	local model, offsets = WeaponLooks.build(weaponName, false, stats.Look)
	if not model or not model.PrimaryPart then
		return nil
	end
	local handle = model.PrimaryPart
	for _, part in model:GetChildren() do
		part.Parent = tool
	end
	model:Destroy()

	-- Rarity glow for Epic and up
	if rarity >= 4 then
		local sparkle = Instance.new("PointLight")
		sparkle.Color = stats.RarityColor
		sparkle.Range = 4
		sparkle.Brightness = 2
		sparkle.Parent = handle
	end
	-- Twinkling star sparkles, more for rarer weapons (Commons have none)
	WeaponLooks.addSparkles(tool, rarity, stats.RarityColor, 1)

	-- The hand holds the model by its grip point (the model's origin)
	tool.Grip = (offsets[handle] or CFrame.new()):Inverse()

	if stats.Sound then
		local sound = Instance.new("Sound")
		sound.Name = "FireSound"
		sound.SoundId = stats.Sound
		sound.Volume = 0.5
		sound.Parent = handle
	end
	return tool
end

return WeaponFactory
