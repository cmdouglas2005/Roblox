-- MapKit: small helpers the map builders share.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MapKit = {}

MapKit.FLOOR_Y = 1 -- the top of every map's floor

-- Make an anchored part. Pass any Part properties in "props".
function MapKit.part(parent: Instance, props: { [string]: any }): Part
	local part = Instance.new("Part")
	part.Anchored = true
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Material = Enum.Material.SmoothPlastic
	-- Shape first, because changing the shape can change the size
	if props.Shape then
		part.Shape = props.Shape
	end
	for key, value in props do
		if key ~= "Shape" then
			(part :: any)[key] = value
		end
	end
	part.Parent = parent
	return part
end

-- A ramp. "cframe" is the middle of the ramp; it rises toward its front (-Z).
function MapKit.ramp(parent: Instance, size: Vector3, cframe: CFrame, color: Color3, material: Enum.Material?): WedgePart
	local wedge = Instance.new("WedgePart")
	wedge.Anchored = true
	wedge.Size = size
	-- A wedge's high side is at its back (+Z), so turn it around
	wedge.CFrame = cframe * CFrame.Angles(0, math.rad(180), 0)
	wedge.Color = color
	wedge.Material = material or Enum.Material.SmoothPlastic
	wedge.TopSurface = Enum.SurfaceType.Smooth
	wedge.BottomSurface = Enum.SurfaceType.Smooth
	wedge.Parent = parent
	return wedge
end

-- A vertical cylinder standing on "bottom"
function MapKit.cylinder(parent: Instance, name: string, height: number, diameter: number, bottom: Vector3, color: Color3, material: Enum.Material?): Part
	return MapKit.part(parent, {
		Name = name,
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(height, diameter, diameter),
		CFrame = CFrame.new(bottom + Vector3.new(0, height / 2, 0)) * CFrame.Angles(0, 0, math.rad(90)),
		Color = color,
		Material = material or Enum.Material.SmoothPlastic,
	})
end

-- Text painted on one face of a part
function MapKit.sign(part: BasePart, face: Enum.NormalId, text: string, textColor: Color3?): TextLabel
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
	label.TextColor3 = textColor or Color3.new(1, 1, 1)
	label.TextStrokeTransparency = 0.4
	label.Parent = gui
	return label
end

-- Four walls around a rectangle. Set transparent = true for invisible walls.
function MapKit.walls(parent: Instance, halfX: number, halfZ: number, height: number, color: Color3, transparent: boolean?)
	local y = MapKit.FLOOR_Y + height / 2
	local list = {
		{ Vector3.new(halfX * 2 + 4, height, 2), Vector3.new(0, y, -halfZ - 1) },
		{ Vector3.new(halfX * 2 + 4, height, 2), Vector3.new(0, y, halfZ + 1) },
		{ Vector3.new(2, height, halfZ * 2 + 4), Vector3.new(-halfX - 1, y, 0) },
		{ Vector3.new(2, height, halfZ * 2 + 4), Vector3.new(halfX + 1, y, 0) },
	}
	for _, wall in list do
		MapKit.part(parent, {
			Name = "Wall",
			Size = wall[1],
			Position = wall[2],
			Color = color,
			Transparency = if transparent then 1 else 0,
		})
	end
end

-- A round table with four chairs. Returns the table top.
function MapKit.diningTable(parent: Instance, position: Vector3, chairColor: Color3?): BasePart
	local model = Instance.new("Model")
	model.Name = "Table"
	model.Parent = parent
	local seatColor = chairColor or Color3.fromRGB(230, 90, 60)

	local top = MapKit.part(model, {
		Name = "TableTop",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.5, 7, 7),
		CFrame = CFrame.new(position + Vector3.new(0, 3.5, 0)) * CFrame.Angles(0, 0, math.rad(90)),
		Color = Color3.fromRGB(250, 250, 250),
	})
	MapKit.part(model, {
		Name = "Leg",
		Size = Vector3.new(0.6, 3.3, 0.6),
		Position = position + Vector3.new(0, 1.65, 0),
		Color = Color3.fromRGB(80, 80, 90),
		Material = Enum.Material.Metal,
	})
	for i = 0, 3 do
		local angle = math.rad(45 + i * 90)
		local chairPos = position + Vector3.new(math.cos(angle) * 5, 0, math.sin(angle) * 5)
		local facing = CFrame.lookAt(chairPos, Vector3.new(position.X, chairPos.Y, position.Z))
		MapKit.part(model, {
			Name = "Seat",
			Size = Vector3.new(2.2, 0.4, 2.2),
			CFrame = facing * CFrame.new(0, 2, 0),
			Color = seatColor,
		})
		MapKit.part(model, {
			Name = "ChairBack",
			Size = Vector3.new(2.2, 2.4, 0.3),
			CFrame = facing * CFrame.new(0, 3.2, 1),
			Color = seatColor,
		})
	end
	return top
end

-- One food stall. "base" is a CFrame in the middle of the stall,
-- facing toward the middle of the food court.
function MapKit.foodStall(parent: Instance, base: CFrame, name: string, color: Color3)
	local stall = Instance.new("Model")
	stall.Name = name
	stall.Parent = parent

	local function piece(pieceName: string, size: Vector3, offset: Vector3, pieceColor: Color3, material: Enum.Material?)
		return MapKit.part(stall, {
			Name = pieceName,
			Size = size,
			CFrame = base * CFrame.new(offset),
			Color = pieceColor,
			Material = material or Enum.Material.SmoothPlastic,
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
	MapKit.sign(sign, Enum.NormalId.Front, name)
	local light = Instance.new("PointLight")
	light.Range = 18
	light.Brightness = 1.2
	light.Color = color:Lerp(Color3.new(1, 1, 1), 0.6)
	light.Parent = sign

	local menu = piece("Menu", Vector3.new(10, 4, 0.3), Vector3.new(0, 10, 4.9), Color3.fromRGB(25, 25, 25))
	MapKit.sign(menu, Enum.NormalId.Front, "MENU", Color3.fromRGB(255, 230, 120))

	-- Pretend food on the counter
	local foodColors = { Color3.fromRGB(255, 200, 60), Color3.fromRGB(200, 70, 40), Color3.fromRGB(120, 190, 70) }
	for i, foodColor in foodColors do
		local food = piece("Food", Vector3.new(1.6, 1.6, 1.6), Vector3.new(-8 + i * 4, 5.2, -5), foodColor)
		food.Shape = Enum.PartType.Ball
	end
end

-- A checkerboard of tiles on top of a floor
function MapKit.checkerboard(parent: Instance, halfX: number, halfZ: number, tileSize: number, color: Color3)
	local tiles = Instance.new("Folder")
	tiles.Name = "Tiles"
	tiles.Parent = parent
	for ix = 0, math.floor(halfX * 2 / tileSize) - 1 do
		for iz = 0, math.floor(halfZ * 2 / tileSize) - 1 do
			if (ix + iz) % 2 == 0 then
				MapKit.part(tiles, {
					Name = "Tile",
					Size = Vector3.new(tileSize, 0.1, tileSize),
					Position = Vector3.new(-halfX + tileSize * (ix + 0.5), MapKit.FLOOR_Y + 0.05, -halfZ + tileSize * (iz + 0.5)),
					Color = color,
					Material = Enum.Material.Marble,
					CanCollide = false,
				})
			end
		end
	end
end

-- Extra models for a map, made in Studio (by you or Ropilot) instead of in
-- code: everything in ReplicatedStorage > FoodFightModels > Maps > <map name>
-- is copied into the map each time it's built. Rojo never touches that
-- folder; save the place after changing it (Ctrl+S).
-- Place them around (0, 0, 0), where every map (and the lobby) is built.
-- Scripts inside are removed, and every part is anchored.
function MapKit.addExtras(parent: Instance, mapName: string)
	local root = ReplicatedStorage:FindFirstChild("FoodFightModels")
	local maps = root and root:FindFirstChild("Maps")
	local extras = maps and maps:FindFirstChild(mapName)
	if not extras then
		return
	end
	local copy = extras:Clone()
	for _, descendant in copy:GetDescendants() do
		if descendant:IsA("LuaSourceContainer") then
			descendant:Destroy()
		elseif descendant:IsA("BasePart") then
			descendant.Anchored = true
		end
	end
	copy.Name = "Extras"
	copy.Parent = parent
end

return MapKit
