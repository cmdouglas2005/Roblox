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
	Brightness = 2.2,
	ExposureCompensation = -0.2,
	Ambient = Color3.fromRGB(92, 88, 100),
	OutdoorAmbient = Color3.fromRGB(128, 124, 138),
	EnvironmentDiffuseScale = 0.5,
	EnvironmentSpecularScale = 0.5,
	ShadowSoftness = 0.2,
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

	-- A new place comes with Studio's own Atmosphere, Bloom, SunRays and
	-- DepthOfField. On top of ours they wash the picture out, so only ours stay.
	for _, child in Lighting:GetChildren() do
		if (child:IsA("PostEffect") or child:IsA("Atmosphere")) and string.sub(child.Name, 1, 9) ~= "FoodFight" then
			child:Destroy()
		end
	end

	-- Light haze so far things fade a little, without hiding enemies
	local atmosphere = ensure("Atmosphere", "FoodFightAtmosphere") :: Atmosphere
	atmosphere.Density = 0.18
	atmosphere.Offset = 0.1
	atmosphere.Haze = 0.3
	atmosphere.Glare = 0
	atmosphere.Color = Color3.fromRGB(255, 240, 225)
	atmosphere.Decay = Color3.fromRGB(140, 165, 210)

	-- Glow around bright things (neon tracers, explosions, signs)
	local bloom = ensure("BloomEffect", "FoodFightBloom") :: BloomEffect
	bloom.Intensity = 0.45
	bloom.Size = 24
	bloom.Threshold = 1.6

	-- Punchy, saturated cartoon colors
	local color = ensure("ColorCorrectionEffect", "FoodFightColor") :: ColorCorrectionEffect
	color.Saturation = 0.25
	color.Contrast = 0.18
	color.Brightness = 0
	color.TintColor = Color3.fromRGB(255, 252, 246)

	local rays = ensure("SunRaysEffect", "FoodFightSunRays") :: SunRaysEffect
	rays.Intensity = 0.02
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
