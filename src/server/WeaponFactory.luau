-- WeaponFactory: makes a weapon Tool from its "Look" in WeaponConfig.
-- Every weapon is a cartoon food shape (the Handle) with a colored stripe.
-- Bigger "Look.Size" = bigger food in your hand.

local WeaponConfig = require(game:GetService("ReplicatedStorage").Shared.WeaponConfig)

local WeaponFactory = {}

local SHAPES = {
	Block = Enum.PartType.Block,
	Ball = Enum.PartType.Ball,
	Cylinder = Enum.PartType.Cylinder,
}

local function newPart(name: string, look, size: Vector3, color: Color3): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Shape = SHAPES[look.Shape or "Block"] or Enum.PartType.Block
	part.Size = size
	part.Color = color
	part.Material = Enum.Material.SmoothPlastic
	part.CanCollide = false
	part.CanQuery = false
	part.Massless = true
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	return part
end

-- Builds a Tool for a weapon at a rarity (1 = Common)
function WeaponFactory.build(weaponName: string, rarity: number): Tool?
	local stats = WeaponConfig.getStats(weaponName, rarity)
	if not stats then
		return nil
	end
	local look = stats.Look or { Shape = "Block", Size = Vector3.new(0.8, 0.8, 2), Color = Color3.new(1, 1, 1) }

	local tool = Instance.new("Tool")
	tool.Name = weaponName
	tool.ToolTip = stats.RarityName .. " " .. stats.Class
	tool.CanBeDropped = false
	tool.RequiresHandle = true
	tool:SetAttribute("Rarity", rarity)
	tool:SetAttribute("Slot", stats.Slot)
	if stats.MagSize then
		tool:SetAttribute("Ammo", stats.MagSize)
		tool:SetAttribute("MagSize", stats.MagSize)
	end

	local handle = newPart("Handle", look, look.Size, look.Color)
	handle.CFrame = CFrame.new()
	handle.Parent = tool

	-- A stripe in the accent color so each food is easy to recognize
	if look.Accent then
		local stripeSize = look.Size * Vector3.new(1.05, 0.35, 1.05)
		if look.Shape == "Cylinder" then
			stripeSize = look.Size * Vector3.new(0.3, 1.05, 1.05)
		elseif look.Shape == "Ball" then
			stripeSize = look.Size * 1.03
		end
		local stripe = newPart("Stripe", look, stripeSize, look.Accent)
		if look.Shape == "Ball" then
			stripe.Transparency = 0.6
		end
		stripe.CFrame = handle.CFrame * CFrame.new(0, if look.Shape == "Block" then look.Size.Y * 0.25 else 0, 0)
		local weld = Instance.new("WeldConstraint")
		weld.Part0 = handle
		weld.Part1 = stripe
		weld.Parent = stripe
		stripe.Parent = tool
	end

	-- Rarity glow for Epic and up
	if rarity >= 4 then
		local sparkle = Instance.new("PointLight")
		sparkle.Color = stats.RarityColor
		sparkle.Range = 4
		sparkle.Brightness = 2
		sparkle.Parent = handle
	end

	-- Hold it by the back end
	local length = if look.Shape == "Cylinder" then look.Size.X else look.Size.Z
	tool.Grip = CFrame.new(0, 0, length * 0.3)
	if look.Shape == "Cylinder" then
		-- Cylinders are long along X; turn them to point forward
		tool.Grip = CFrame.Angles(0, math.rad(90), 0) * CFrame.new(length * 0.3, 0, 0)
	end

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
