-- WeaponFactory: makes the food weapon Tools out of parts.
-- Each weapon gets a "Handle" (the part your hand holds) plus extra
-- decoration parts welded to it.

local WeaponFactory = {}

local function addPart(tool: Tool, handle: BasePart, props: { [string]: any }, offset: CFrame)
	local part = Instance.new("Part")
	part.CanCollide = false
	part.Massless = true
	part.Anchored = false
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	for key, value in props do
		(part :: any)[key] = value
	end
	part.CFrame = handle.CFrame * offset
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = handle
	weld.Part1 = part
	weld.Parent = part
	part.Parent = tool
	return part
end

local function makeHandle(tool: Tool, size: Vector3, color: Color3, material: Enum.Material?): Part
	local handle = Instance.new("Part")
	handle.Name = "Handle"
	handle.Size = size
	handle.Color = color
	handle.Material = material or Enum.Material.SmoothPlastic
	handle.CanCollide = false
	handle.Massless = true
	handle.TopSurface = Enum.SurfaceType.Smooth
	handle.BottomSurface = Enum.SurfaceType.Smooth
	handle.CFrame = CFrame.new()
	handle.Parent = tool
	return handle
end

local builders = {}

builders["Ketchup Blaster"] = function(tool: Tool, config)
	-- A squeeze bottle held sideways
	local handle = makeHandle(tool, Vector3.new(0.9, 0.9, 2.2), config.Color)
	addPart(tool, handle, {
		Name = "Cap",
		Size = Vector3.new(0.6, 0.6, 0.6),
		Color = Color3.fromRGB(250, 250, 250),
	}, CFrame.new(0, 0, -1.4))
	addPart(tool, handle, {
		Name = "Nozzle",
		Size = Vector3.new(0.25, 0.25, 0.6),
		Color = Color3.fromRGB(250, 250, 250),
	}, CFrame.new(0, 0, -2))
	addPart(tool, handle, {
		Name = "Label",
		Size = Vector3.new(0.95, 0.5, 1),
		Color = Color3.fromRGB(255, 255, 255),
	}, CFrame.new(0, 0, 0.2))
	tool.Grip = CFrame.new(0, -0.2, 0.4)
end

builders["Corn Cob Sniper"] = function(tool: Tool, config)
	-- A long corn cob with green husk leaves
	local handle = makeHandle(tool, Vector3.new(0.8, 0.8, 4), config.Color, Enum.Material.Pebble)
	addPart(tool, handle, {
		Name = "Husk",
		Size = Vector3.new(1, 0.2, 2),
		Color = Color3.fromRGB(110, 170, 60),
	}, CFrame.new(0, 0.4, 1.4) * CFrame.Angles(math.rad(-10), 0, 0))
	addPart(tool, handle, {
		Name = "Husk",
		Size = Vector3.new(0.2, 1, 2),
		Color = Color3.fromRGB(110, 170, 60),
	}, CFrame.new(0.4, 0, 1.4) * CFrame.Angles(0, math.rad(10), 0))
	tool.Grip = CFrame.new(0, -0.2, 0.8)
end

builders["Melon Lobber"] = function(tool: Tool, config)
	-- A whole watermelon
	local handle = makeHandle(tool, Vector3.new(2, 2, 2), config.Color)
	handle.Shape = Enum.PartType.Ball
	addPart(tool, handle, {
		Name = "Stripes",
		Shape = Enum.PartType.Ball,
		Size = Vector3.new(2.05, 2.05, 2.05),
		Color = Color3.fromRGB(30, 100, 40),
		Transparency = 0.5,
	}, CFrame.new())
	tool.Grip = CFrame.new(0, 0, -0.6)
end

builders["Baguette Bat"] = function(tool: Tool, config)
	-- A long loaf of bread
	local handle = makeHandle(tool, Vector3.new(0.7, 0.7, 5), config.Color, Enum.Material.Sand)
	for i = -1, 1 do
		addPart(tool, handle, {
			Name = "Cut",
			Size = Vector3.new(0.75, 0.1, 0.4),
			Color = Color3.fromRGB(240, 210, 150),
		}, CFrame.new(0, 0.34, i * 1.3) * CFrame.Angles(0, math.rad(30), 0))
	end
	tool.Grip = CFrame.new(0, 0, 1.8)
end

-- Fallback look for any new weapon you add to WeaponConfig
local function defaultBuilder(tool: Tool, config)
	makeHandle(tool, Vector3.new(0.8, 0.8, 2), config.Color)
end

function WeaponFactory.build(name: string, config): Tool
	local tool = Instance.new("Tool")
	tool.Name = name
	tool.ToolTip = config.Description or name
	tool.CanBeDropped = false
	tool.RequiresHandle = true
	local builder = builders[name] or defaultBuilder
	builder(tool, config)

	local handle = tool:FindFirstChild("Handle")
	if handle and config.Sound then
		local sound = Instance.new("Sound")
		sound.Name = "FireSound"
		sound.SoundId = config.Sound
		sound.Volume = 0.6
		sound.Parent = handle
	end
	return tool
end

return WeaponFactory
