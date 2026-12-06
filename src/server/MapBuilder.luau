-- MapBuilder: builds the food court out of parts when the server starts.
-- Everything goes into a folder called "Map" in Workspace.
-- Move things around by changing the numbers in the build functions below.

local Lighting = game:GetService("Lighting")

local GameConfig = require(game:GetService("ReplicatedStorage").Shared.GameConfig)

local MapBuilder = {}

local FLOOR_Y = 1 -- the top of the floor
local HALF_X = 90 -- the food court is 180 studs wide
local HALF_Z = 70 -- and 140 studs deep
local WALL_HEIGHT = 30

local mapFolder: Folder

local function makePart(props: { [string]: any }): Part
	local part = Instance.new("Part")
	part.Anchored = true
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Material = Enum.Material.SmoothPlastic
	for key, value in props do
		if key ~= "Parent" then
			(part :: any)[key] = value
		end
	end
	part.Parent = props.Parent or mapFolder
	return part
end

local function addSign(part: BasePart, face: Enum.NormalId, text: string, textColor: Color3)
	local gui = Instance.new("SurfaceGui")
	gui.Face = face
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 40
	gui.LightInfluence = 0
	gui.Parent = part

	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Text = text
	label.TextScaled = true
	label.Font = Enum.Font.FredokaOne
	label.TextColor3 = textColor
	label.TextStrokeTransparency = 0.4
	label.Parent = gui
end

local function buildShell()
	-- Base floor
	makePart({
		Name = "Floor",
		Size = Vector3.new(HALF_X * 2 + 4, 1, HALF_Z * 2 + 4),
		Position = Vector3.new(0, FLOOR_Y - 0.5, 0),
		Color = Color3.fromRGB(235, 230, 215),
		Material = Enum.Material.Marble,
	})

	-- Checkerboard tiles on top of the floor
	local tiles = Instance.new("Folder")
	tiles.Name = "Tiles"
	tiles.Parent = mapFolder
	local tileSize = 12
	for ix = 0, (HALF_X * 2) / tileSize - 1 do
		for iz = 0, (HALF_Z * 2) / tileSize - 1 do
			if (ix + iz) % 2 == 0 then
				makePart({
					Name = "Tile",
					Size = Vector3.new(tileSize, 0.1, tileSize),
					Position = Vector3.new(-HALF_X + tileSize * (ix + 0.5), FLOOR_Y + 0.05, -HALF_Z + tileSize * (iz + 0.5)),
					Color = Color3.fromRGB(70, 70, 80),
					Material = Enum.Material.Marble,
					CanCollide = false,
					Parent = tiles,
				})
			end
		end
	end

	-- Outer walls
	local wallColor = Color3.fromRGB(245, 225, 190)
	local walls = {
		{ Vector3.new(HALF_X * 2 + 4, WALL_HEIGHT, 2), Vector3.new(0, FLOOR_Y + WALL_HEIGHT / 2, -HALF_Z - 1) },
		{ Vector3.new(HALF_X * 2 + 4, WALL_HEIGHT, 2), Vector3.new(0, FLOOR_Y + WALL_HEIGHT / 2, HALF_Z + 1) },
		{ Vector3.new(2, WALL_HEIGHT, HALF_Z * 2 + 4), Vector3.new(-HALF_X - 1, FLOOR_Y + WALL_HEIGHT / 2, 0) },
		{ Vector3.new(2, WALL_HEIGHT, HALF_Z * 2 + 4), Vector3.new(HALF_X + 1, FLOOR_Y + WALL_HEIGHT / 2, 0) },
	}
	for _, wall in walls do
		makePart({ Name = "Wall", Size = wall[1], Position = wall[2], Color = wallColor })
	end

	-- Roof beams (the roof is open so the sun lights the court)
	for x = -75, 75, 25 do
		makePart({
			Name = "RoofBeam",
			Size = Vector3.new(2, 2, HALF_Z * 2 + 4),
			Position = Vector3.new(x, FLOOR_Y + WALL_HEIGHT, 0),
			Color = Color3.fromRGB(120, 120, 130),
			Material = Enum.Material.Metal,
		})
	end
end

-- One food stall. "base" is a CFrame in the middle of the stall,
-- facing toward the middle of the food court.
local function buildStall(base: CFrame, name: string, color: Color3)
	local stall = Instance.new("Model")
	stall.Name = name
	stall.Parent = mapFolder

	local function piece(pieceName: string, size: Vector3, offset: Vector3, pieceColor: Color3, material: Enum.Material?)
		return makePart({
			Name = pieceName,
			Size = size,
			CFrame = base * CFrame.new(offset),
			Color = pieceColor,
			Material = material or Enum.Material.SmoothPlastic,
			Parent = stall,
		})
	end

	local dark = Color3.fromRGB(60, 60, 65)
	piece("BackWall", Vector3.new(28, 18, 1), Vector3.new(0, 9, 5.5), color:Lerp(Color3.new(1, 1, 1), 0.5))
	piece("SideWall", Vector3.new(1, 14, 12), Vector3.new(-14, 7, 0), color)
	piece("SideWall", Vector3.new(1, 14, 12), Vector3.new(14, 7, 0), color)
	piece("Counter", Vector3.new(26, 4, 2.5), Vector3.new(0, 2, -5), color)
	piece("CounterTop", Vector3.new(26.5, 0.4, 3), Vector3.new(0, 4.2, -5), Color3.fromRGB(240, 240, 240), Enum.Material.Marble)
	piece("Stove", Vector3.new(24, 4, 3), Vector3.new(0, 2, 3.5), dark, Enum.Material.DiamondPlate)
	piece("Awning", Vector3.new(28, 0.5, 6), Vector3.new(0, 13.5, -3), color)

	local sign = piece("Sign", Vector3.new(28, 4, 1), Vector3.new(0, 16, -5.5), color)
	addSign(sign, Enum.NormalId.Front, name, Color3.new(1, 1, 1))
	local light = Instance.new("PointLight")
	light.Range = 18
	light.Brightness = 1.2
	light.Color = color:Lerp(Color3.new(1, 1, 1), 0.6)
	light.Parent = sign

	local menu = piece("Menu", Vector3.new(10, 4, 0.3), Vector3.new(0, 10, 4.9), Color3.fromRGB(25, 25, 25))
	addSign(menu, Enum.NormalId.Front, "MENU", Color3.fromRGB(255, 230, 120))

	-- Pretend food on the counter
	local foodColors = { Color3.fromRGB(255, 200, 60), Color3.fromRGB(200, 70, 40), Color3.fromRGB(120, 190, 70) }
	for i, foodColor in foodColors do
		local food = piece("Food", Vector3.new(1.6, 1.6, 1.6), Vector3.new(-8 + i * 4, 5.2, -5), foodColor)
		food.Shape = Enum.PartType.Ball
	end
end

local function buildStalls()
	local stalls = {
		-- { name, color, position of stall middle }
		{ "Slice Station", Color3.fromRGB(220, 60, 50), Vector3.new(-60, FLOOR_Y, -64) },
		{ "Taco Tornado", Color3.fromRGB(240, 160, 30), Vector3.new(-20, FLOOR_Y, -64) },
		{ "Burger Bunker", Color3.fromRGB(150, 90, 50), Vector3.new(20, FLOOR_Y, -64) },
		{ "Noodle Nook", Color3.fromRGB(230, 200, 60), Vector3.new(60, FLOOR_Y, -64) },
		{ "Sushi Spin", Color3.fromRGB(40, 140, 200), Vector3.new(-60, FLOOR_Y, 64) },
		{ "Pretzel Palace", Color3.fromRGB(180, 110, 60), Vector3.new(-20, FLOOR_Y, 64) },
		{ "Donut Dome", Color3.fromRGB(240, 120, 180), Vector3.new(20, FLOOR_Y, 64) },
		{ "Hot Dog Hut", Color3.fromRGB(200, 40, 40), Vector3.new(60, FLOOR_Y, 64) },
		{ "Curry Corner", Color3.fromRGB(230, 140, 20), Vector3.new(-84, FLOOR_Y, -18) },
		{ "Smoothie Shack", Color3.fromRGB(150, 80, 200), Vector3.new(-84, FLOOR_Y, 18) },
		{ "Fry Factory", Color3.fromRGB(250, 210, 40), Vector3.new(84, FLOOR_Y, -18) },
		{ "Salad Spot", Color3.fromRGB(80, 180, 80), Vector3.new(84, FLOOR_Y, 18) },
	}
	for _, info in stalls do
		local position = info[3]
		-- Face the stall toward the middle of the room (same height)
		local lookAt = Vector3.new(0, position.Y, 0)
		if math.abs(position.X) > 80 then
			lookAt = Vector3.new(0, position.Y, position.Z)
		else
			lookAt = Vector3.new(position.X, position.Y, 0)
		end
		buildStall(CFrame.lookAt(position, lookAt), info[1], info[2])
	end
end

local function buildTable(position: Vector3)
	local model = Instance.new("Model")
	model.Name = "Table"
	model.Parent = mapFolder

	local top = makePart({
		Name = "TableTop",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.5, 7, 7),
		CFrame = CFrame.new(position + Vector3.new(0, 3.5, 0)) * CFrame.Angles(0, 0, math.rad(90)),
		Color = Color3.fromRGB(250, 250, 250),
		Parent = model,
	})
	makePart({
		Name = "Leg",
		Size = Vector3.new(0.6, 3.3, 0.6),
		Position = position + Vector3.new(0, 1.65, 0),
		Color = Color3.fromRGB(80, 80, 90),
		Material = Enum.Material.Metal,
		Parent = model,
	})
	for i = 0, 3 do
		local angle = math.rad(45 + i * 90)
		local chairPos = position + Vector3.new(math.cos(angle) * 5, 0, math.sin(angle) * 5)
		local facing = CFrame.lookAt(chairPos, Vector3.new(position.X, chairPos.Y, position.Z))
		makePart({
			Name = "Seat",
			Size = Vector3.new(2.2, 0.4, 2.2),
			CFrame = facing * CFrame.new(0, 2, 0),
			Color = Color3.fromRGB(230, 90, 60),
			Parent = model,
		})
		makePart({
			Name = "ChairBack",
			Size = Vector3.new(2.2, 2.4, 0.3),
			CFrame = facing * CFrame.new(0, 3.2, 1),
			Color = Color3.fromRGB(230, 90, 60),
			Parent = model,
		})
	end
	return top
end

local function buildCenter()
	-- Round planter with a tree in the middle of the food court
	makePart({
		Name = "Planter",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(4, 24, 24),
		CFrame = CFrame.new(0, FLOOR_Y + 2, 0) * CFrame.Angles(0, 0, math.rad(90)),
		Color = Color3.fromRGB(160, 150, 140),
		Material = Enum.Material.Brick,
	})
	makePart({
		Name = "Grass",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.2, 22, 22),
		CFrame = CFrame.new(0, FLOOR_Y + 4.1, 0) * CFrame.Angles(0, 0, math.rad(90)),
		Color = Color3.fromRGB(80, 160, 60),
		Material = Enum.Material.Grass,
	})
	makePart({
		Name = "Trunk",
		Size = Vector3.new(3, 16, 3),
		Position = Vector3.new(0, FLOOR_Y + 12, 0),
		Color = Color3.fromRGB(110, 75, 45),
		Material = Enum.Material.Wood,
	})
	local leaves = makePart({
		Name = "Leaves",
		Shape = Enum.PartType.Ball,
		Size = Vector3.new(16, 16, 16),
		Position = Vector3.new(0, FLOOR_Y + 22, 0),
		Color = Color3.fromRGB(60, 140, 60),
		Material = Enum.Material.Grass,
	})
	leaves.CastShadow = true

	-- Big pillars
	for _, p in { Vector3.new(-22, 0, -28), Vector3.new(22, 0, -28), Vector3.new(-22, 0, 28), Vector3.new(22, 0, 28) } do
		makePart({
			Name = "Pillar",
			Size = Vector3.new(4, WALL_HEIGHT, 4),
			Position = Vector3.new(p.X, FLOOR_Y + WALL_HEIGHT / 2, p.Z),
			Color = Color3.fromRGB(200, 190, 175),
			Material = Enum.Material.Concrete,
		})
		-- Trash can next to each pillar
		makePart({
			Name = "TrashCan",
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(3.5, 2.5, 2.5),
			CFrame = CFrame.new(p.X + 3.5, FLOOR_Y + 1.75, p.Z) * CFrame.Angles(0, 0, math.rad(90)),
			Color = Color3.fromRGB(50, 110, 60),
			Material = Enum.Material.Metal,
		})
	end

	-- Low benches you can hide behind
	for _, p in { Vector3.new(0, 0, -46), Vector3.new(0, 0, 46), Vector3.new(-60, 0, 0), Vector3.new(60, 0, 0) } do
		local alongZ = math.abs(p.X) > 0
		makePart({
			Name = "Bench",
			Size = if alongZ then Vector3.new(3, 3, 12) else Vector3.new(12, 3, 3),
			Position = Vector3.new(p.X, FLOOR_Y + 1.5, p.Z),
			Color = Color3.fromRGB(140, 95, 60),
			Material = Enum.Material.Wood,
		})
	end
end

local function buildTables(): { BasePart }
	local tableTops = {}
	local spots = {
		Vector3.new(-55, 0, -35), Vector3.new(-35, 0, -35), Vector3.new(35, 0, -35), Vector3.new(55, 0, -35),
		Vector3.new(-55, 0, -15), Vector3.new(-35, 0, -15), Vector3.new(35, 0, -15), Vector3.new(55, 0, -15),
		Vector3.new(-55, 0, 15), Vector3.new(-35, 0, 15), Vector3.new(35, 0, 15), Vector3.new(55, 0, 15),
		Vector3.new(-55, 0, 35), Vector3.new(-35, 0, 35), Vector3.new(35, 0, 35), Vector3.new(55, 0, 35),
		Vector3.new(-12, 0, -40), Vector3.new(12, 0, -40), Vector3.new(-12, 0, 40), Vector3.new(12, 0, 40),
	}
	for _, spot in spots do
		table.insert(tableTops, buildTable(Vector3.new(spot.X, FLOOR_Y, spot.Z)))
	end
	return tableTops
end

local function buildSpawns()
	local spots = {
		Vector3.new(-70, 0, -45), Vector3.new(70, 0, -45), Vector3.new(-70, 0, 45), Vector3.new(70, 0, 45),
		Vector3.new(-45, 0, 0), Vector3.new(45, 0, 0), Vector3.new(0, 0, -53), Vector3.new(0, 0, 53),
	}
	for _, spot in spots do
		local spawn = Instance.new("SpawnLocation")
		spawn.Name = "Spawn"
		spawn.Anchored = true
		spawn.Neutral = true
		spawn.Duration = GameConfig.SpawnShieldTime
		spawn.Size = Vector3.new(6, 0.4, 6)
		spawn.Position = Vector3.new(spot.X, FLOOR_Y + 0.2, spot.Z)
		spawn.Color = Color3.fromRGB(255, 200, 80)
		spawn.Material = Enum.Material.Neon
		spawn.Transparency = 0.4
		spawn.TopSurface = Enum.SurfaceType.Smooth
		spawn.Parent = mapFolder
	end
end

local function setupLighting()
	Lighting.ClockTime = 13
	Lighting.Brightness = 2
	Lighting.Ambient = Color3.fromRGB(110, 105, 100)
	Lighting.OutdoorAmbient = Color3.fromRGB(140, 135, 130)
end

-- Builds the whole map. Returns the table tops (used to place soda pickups).
function MapBuilder.build(): (Folder, { BasePart })
	local old = workspace:FindFirstChild("Map")
	if old then
		old:Destroy()
	end

	-- The Baseplate template has a spawn in the middle. Remove it so players
	-- only spawn on the food court spawn pads.
	for _, child in workspace:GetChildren() do
		if child:IsA("SpawnLocation") then
			child:Destroy()
		end
	end

	mapFolder = Instance.new("Folder")
	mapFolder.Name = "Map"
	mapFolder.Parent = workspace

	buildShell()
	buildStalls()
	buildCenter()
	local tableTops = buildTables()
	buildSpawns()
	setupLighting()

	return mapFolder, tableTops
end

return MapBuilder
