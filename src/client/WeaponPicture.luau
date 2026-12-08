-- WeaponPicture: shows a weapon's real 3D model inside a ViewportFrame
-- (the hotbar, the loadout menu and the ability box use it). Your own
-- Studio models show up too, because it uses the same WeaponLooks.build.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local WeaponConfig = require(Shared:WaitForChild("WeaponConfig"))
local WeaponLooks = require(Shared:WaitForChild("WeaponLooks"))

local WeaponPicture = {}

-- The camera looks at the weapon's right side, a bit from above
local VIEW_DIRECTION = Vector3.new(1, 0.4, -0.3).Unit

-- Give a ViewportFrame soft, even light so the food reads well
function WeaponPicture.setup(view: ViewportFrame)
	view.BackgroundTransparency = 1
	view.Ambient = Color3.fromRGB(165, 160, 170)
	view.LightColor = Color3.new(1, 1, 1)
	view.LightDirection = Vector3.new(-0.4, -1, -0.5)
end

-- Put a weapon in the picture (nil clears it), framed to fit.
-- zoom: above 1 fills more of the picture
function WeaponPicture.show(view: ViewportFrame, weaponName: string?, rarity: number?, zoom: number?)
	for _, child in view:GetChildren() do
		child:Destroy()
	end
	(view :: any).CurrentCamera = nil
	if not weaponName then
		return
	end
	local stats = WeaponConfig.getStats(weaponName, rarity or 1)
	local model, offsets = WeaponLooks.build(weaponName, true, stats and stats.Look)
	if not model then
		return
	end
	-- Lay it out around the grip, pointing forward, and find its size
	local low = Vector3.one * math.huge
	local high = -low
	for part, offset in offsets do
		part.CFrame = offset
		for x = -0.5, 0.5 do
			for y = -0.5, 0.5 do
				for z = -0.5, 0.5 do
					local corner = offset * (part.Size * Vector3.new(x, y, z))
					low = low:Min(corner)
					high = high:Max(corner)
				end
			end
		end
	end
	if low.X == math.huge then
		model:Destroy()
		return
	end
	model.Parent = view

	local center = (low + high) / 2
	local radius = math.max((high - low).Magnitude / 2, 0.2)
	local camera = Instance.new("Camera")
	camera.FieldOfView = 30
	local distance = radius / math.tan(math.rad(15)) * 0.78 / (zoom or 1)
	camera.CFrame = CFrame.lookAt(center + VIEW_DIRECTION * distance, center)
	camera.Parent = view
	view.CurrentCamera = camera
end

return WeaponPicture
