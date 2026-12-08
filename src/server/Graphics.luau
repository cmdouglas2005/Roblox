-- Graphics: the game's look, matched to the reference game (Rivals):
-- bright, cool daylight with soft shadows, a clear blue sky with puffy
-- clouds, almost no haze, punchy colors and a glow on bright things.
--
-- CLEAN_STYLE also smooths every map (and the lobby) as it's built: gritty
-- materials (brick, wood grain, marble, concrete, carpet...) become smooth
-- plastic in the same color, floors and walls get thin grid lines, and
-- blocks, counters and cover get soft "rounded" tiles. Set it to false to
-- get the maps' own materials back.
--
-- Maps can change any Lighting setting with a "Lighting" table.
--
-- For the best look, set Lighting > Technology to "Future" in Studio
-- (a script can't always change it).

local Lighting = game:GetService("Lighting")

local Graphics = {}

local CLEAN_STYLE = true
-- Roblox's 3D clouds look great but cost a lot (in a playtest they took the
-- match from ~53 FPS to ~33 FPS), so they're off. true turns them back on.
local VOLUMETRIC_CLOUDS = false

local DEFAULT = {
	ClockTime = 14.2,
	Brightness = 2.6,
	ExposureCompensation = -0.15,
	Ambient = Color3.fromRGB(150, 156, 176), -- bright and a little cool: shadows stay light
	OutdoorAmbient = Color3.fromRGB(165, 172, 192),
	EnvironmentDiffuseScale = 1,
	EnvironmentSpecularScale = 1, -- glossy plastic highlights
	ShadowSoftness = 0.55,
	GlobalShadows = true,
}

-- Textures for the clean style (white on transparent, tinted dark)
local GRID_LINES = "rbxassetid://78067910413887" -- thin line around each tile
local GRID_BEVEL = "rbxassetid://129267617234134" -- soft rounded edge around each tile
local FLOOR_TILE = 8 -- studs per grid tile on floors and walls
local BLOCK_TILE = 4 -- studs per rounded tile on blocks and cover
local MIN_FACE = 3 -- faces smaller than this (studs) get no texture

-- Materials that get smoothed (Neon, Glass, ForceField and plastic stay)
local GRITTY = {
	[Enum.Material.Brick] = true,
	[Enum.Material.Wood] = true,
	[Enum.Material.WoodPlanks] = true,
	[Enum.Material.Marble] = true,
	[Enum.Material.Concrete] = true,
	[Enum.Material.Slate] = true,
	[Enum.Material.Granite] = true,
	[Enum.Material.Cobblestone] = true,
	[Enum.Material.Fabric] = true,
	[Enum.Material.Metal] = true,
	[Enum.Material.DiamondPlate] = true,
	[Enum.Material.CorrodedMetal] = true,
	[Enum.Material.Pebble] = true,
	[Enum.Material.Sand] = true,
	[Enum.Material.Ice] = true,
	[Enum.Material.Rubber] = true,
	[Enum.Material.Plastic] = true,
	[Enum.Material.Cardboard] = true,
}

local function ensure(className: string, name: string, parent: Instance?): Instance
	local home = parent or Lighting
	local existing = home:FindFirstChild(name)
	if existing and existing.ClassName == className then
		return existing
	end
	if existing then
		existing:Destroy()
	end
	local effect = Instance.new(className)
	effect.Name = name
	effect.Parent = home
	return effect
end

---------------------------------------------------------------- Clean style

local FACES = {
	{ Enum.NormalId.Top, "X", "Z" },
	{ Enum.NormalId.Front, "X", "Y" },
	{ Enum.NormalId.Back, "X", "Y" },
	{ Enum.NormalId.Left, "Z", "Y" },
	{ Enum.NormalId.Right, "Z", "Y" },
}

local function addTexture(part: BasePart, face: Enum.NormalId, image: string, tile: number, transparency: number)
	local texture = Instance.new("Texture")
	texture.Name = "CleanGrid"
	texture.Face = face
	texture.Texture = image
	texture.StudsPerTileU = tile
	texture.StudsPerTileV = tile
	texture.Color3 = Color3.new(0, 0, 0)
	texture.Transparency = transparency
	texture.Parent = part
end

local function stylePart(part: BasePart)
	if part:GetAttribute("CleanStyled") then
		return
	end
	part:SetAttribute("CleanStyled", true)
	if GRITTY[part.Material] then
		part.Material = Enum.Material.SmoothPlastic
	end
	-- Meshes (props) and see-through, glowing, decorative or labeled parts keep their own surface
	if part:IsA("MeshPart") or not part:IsA("Part") or part.Shape ~= Enum.PartType.Block then
		return
	end
	if part.Material ~= Enum.Material.SmoothPlastic or part.Transparency > 0.3 or not part.CanCollide then
		return
	end
	if part:FindFirstChildWhichIsA("SurfaceGui") or part:FindFirstChildWhichIsA("Texture") or part:FindFirstChildWhichIsA("Decal") then
		return
	end
	local size = part.Size
	-- Big flat pieces (floors, walls, roofs, balconies) get grid lines;
	-- smaller blocks (counters, crates, cover, columns) get rounded tiles
	local big = math.max(size.X, size.Z) >= 24 or size.Y >= 14
	for _, info in FACES do
		local u = (size :: any)[info[2]]
		local v = (size :: any)[info[3]]
		if u >= MIN_FACE and v >= MIN_FACE then
			if big then
				addTexture(part, info[1], GRID_LINES, FLOOR_TILE, 0.55)
			else
				addTexture(part, info[1], GRID_BEVEL, BLOCK_TILE, 0.6)
			end
		end
	end
end

-- Smooths everything already inside "root" and everything added later
function Graphics.styleFolder(root: Instance)
	if not CLEAN_STYLE then
		return
	end
	for _, descendant in root:GetDescendants() do
		if descendant:IsA("BasePart") then
			stylePart(descendant)
		end
	end
	root.DescendantAdded:Connect(function(descendant)
		if descendant:IsA("BasePart") then
			-- Wait a moment so the builder has finished setting it up
			task.defer(stylePart, descendant)
		end
	end)
end

---------------------------------------------------------------- Setup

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

	-- Clear air: just enough to make the sky a bright, clean blue
	local atmosphere = ensure("Atmosphere", "FoodFightAtmosphere") :: Atmosphere
	atmosphere.Density = 0.06
	atmosphere.Offset = 0
	atmosphere.Haze = 0
	atmosphere.Glare = 0
	atmosphere.Color = Color3.fromRGB(205, 228, 255)
	atmosphere.Decay = Color3.fromRGB(110, 170, 245)

	-- Glow around bright things (sparkles, tracers, neon signs)
	local bloom = ensure("BloomEffect", "FoodFightBloom") :: BloomEffect
	bloom.Intensity = 0.4
	bloom.Size = 30
	bloom.Threshold = 1.7

	-- Punchy, clean colors with a slightly cool tint
	local color = ensure("ColorCorrectionEffect", "FoodFightColor") :: ColorCorrectionEffect
	color.Saturation = 0.22
	color.Contrast = 0.16
	color.Brightness = 0
	color.TintColor = Color3.fromRGB(246, 250, 255)

	local rays = ensure("SunRaysEffect", "FoodFightSunRays") :: SunRaysEffect
	rays.Intensity = 0
	rays.Spread = 0.5

	-- Big puffy white clouds in a blue sky
	local clouds = ensure("Clouds", "FoodFightClouds", workspace.Terrain) :: Clouds
	clouds.Cover = 0.55
	clouds.Density = 0.6
	clouds.Color = Color3.fromRGB(255, 255, 255)
	clouds.Enabled = VOLUMETRIC_CLOUDS

	-- Smooth every map and the lobby as they're built
	if CLEAN_STYLE then
		local function watch(child: Instance)
			if child.Name == "Arena" or child.Name == "Lobby" then
				Graphics.styleFolder(child)
			end
		end
		for _, child in workspace:GetChildren() do
			watch(child)
		end
		workspace.ChildAdded:Connect(watch)
	end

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
