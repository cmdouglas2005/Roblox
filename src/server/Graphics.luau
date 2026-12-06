-- Graphics: lighting and post-processing that make everything look nicer.
-- Soft sky haze, a little glow on bright things, warmer colors and sun rays.
-- Maps can change any Lighting setting with a "Lighting" table.

local Lighting = game:GetService("Lighting")

local Graphics = {}

local DEFAULT = {
	ClockTime = 14,
	Brightness = 2.5,
	Ambient = Color3.fromRGB(95, 90, 90),
	OutdoorAmbient = Color3.fromRGB(150, 140, 135),
	EnvironmentDiffuseScale = 1,
	EnvironmentSpecularScale = 1,
	ShadowSoftness = 0.3,
}

local function ensure(className: string, name: string): Instance
	local existing = Lighting:FindFirstChild(name)
	if existing and existing.ClassName == className then
		return existing
	end
	if existing then
		existing:Destroy()
	end
	local effect = Instance.new(className)
	effect.Name = name
	effect.Parent = Lighting
	return effect
end

function Graphics.setup()
	pcall(function()
		-- Future lighting gives real shadows from the stall lights. Some
		-- older Studio versions don't allow setting it from a script.
		(Lighting :: any).Technology = Enum.Technology.Future
	end)

	local atmosphere = ensure("Atmosphere", "FoodFightAtmosphere") :: Atmosphere
	atmosphere.Density = 0.3
	atmosphere.Haze = 1
	atmosphere.Glare = 0.3
	atmosphere.Color = Color3.fromRGB(255, 235, 210)
	atmosphere.Decay = Color3.fromRGB(110, 120, 150)

	local bloom = ensure("BloomEffect", "FoodFightBloom") :: BloomEffect
	bloom.Intensity = 0.6
	bloom.Size = 24
	bloom.Threshold = 1.6

	local color = ensure("ColorCorrectionEffect", "FoodFightColor") :: ColorCorrectionEffect
	color.Saturation = 0.18
	color.Contrast = 0.08
	color.Brightness = 0.02
	color.TintColor = Color3.fromRGB(255, 250, 240)

	local rays = ensure("SunRaysEffect", "FoodFightSunRays") :: SunRaysEffect
	rays.Intensity = 0.06
	rays.Spread = 0.6

	Graphics.applyLighting(nil)
end

-- Reset lighting to the defaults, then apply a map's changes
function Graphics.applyLighting(overrides: { [string]: any }?)
	for key, value in DEFAULT do
		(Lighting :: any)[key] = value
	end
	if overrides then
		for key, value in overrides do
			(Lighting :: any)[key] = value
		end
	end
end

return Graphics
