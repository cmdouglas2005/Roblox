-- Graphics: lighting and post-processing for a bright, colorful, cartoon
-- arena look: strong sun, crisp shadows, light haze, punchy colors and a
-- glow on bright things (neon tracers and explosions really pop).
-- Maps can change any Lighting setting with a "Lighting" table.
--
-- For the best look, set Lighting > Technology to "Future" in Studio
-- (a script can't always change it).

local Lighting = game:GetService("Lighting")

local Graphics = {}

local DEFAULT = {
	ClockTime = 13.5,
	Brightness = 3,
	ExposureCompensation = 0.1,
	Ambient = Color3.fromRGB(125, 120, 130),
	OutdoorAmbient = Color3.fromRGB(170, 165, 175),
	EnvironmentDiffuseScale = 1,
	EnvironmentSpecularScale = 0.6,
	ShadowSoftness = 0.12,
	GlobalShadows = true,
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

	-- Light haze so far things fade a little, without hiding enemies
	local atmosphere = ensure("Atmosphere", "FoodFightAtmosphere") :: Atmosphere
	atmosphere.Density = 0.22
	atmosphere.Offset = 0.1
	atmosphere.Haze = 0.5
	atmosphere.Glare = 0.15
	atmosphere.Color = Color3.fromRGB(255, 240, 225)
	atmosphere.Decay = Color3.fromRGB(140, 165, 210)

	-- Glow around bright things (neon tracers, explosions, signs)
	local bloom = ensure("BloomEffect", "FoodFightBloom") :: BloomEffect
	bloom.Intensity = 0.85
	bloom.Size = 28
	bloom.Threshold = 1.25

	-- Punchy, saturated cartoon colors
	local color = ensure("ColorCorrectionEffect", "FoodFightColor") :: ColorCorrectionEffect
	color.Saturation = 0.32
	color.Contrast = 0.14
	color.Brightness = 0.03
	color.TintColor = Color3.fromRGB(255, 252, 246)

	local rays = ensure("SunRaysEffect", "FoodFightSunRays") :: SunRaysEffect
	rays.Intensity = 0.04
	rays.Spread = 0.5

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
