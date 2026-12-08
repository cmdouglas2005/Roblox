-- Pizza Kitchen: the cramped back kitchen. Rows of steel counters make
-- lanes, pizza ovens line the back wall, and there's a walk-in fridge.

local MapKit = require(script.Parent.MapKit)

local FLOOR_Y = MapKit.FLOOR_Y
local HALF_X = 60
local HALF_Z = 45
local WALL_HEIGHT = 20

local Kitchen = {
	Name = "Pizza Kitchen",
	Description = "Tight lanes between counters",
	Image = "rbxassetid://121195588608315", -- vote menu picture (a screenshot of the map)
}

local STEEL = Color3.fromRGB(175, 180, 185)

local function counter(parent: Instance, center: Vector3, size: Vector3)
	MapKit.part(parent, {
		Name = "PrepCounter",
		Size = size,
		Position = center + Vector3.new(0, size.Y / 2, 0),
		Color = STEEL,
		Material = Enum.Material.Metal,
	})
end

function Kitchen.build(parent: Instance)
	-- Floor: red kitchen tiles
	MapKit.part(parent, {
		Name = "Floor",
		Size = Vector3.new(HALF_X * 2 + 4, 1, HALF_Z * 2 + 4),
		Position = Vector3.new(0, FLOOR_Y - 0.5, 0),
		Color = Color3.fromRGB(192, 197, 210), -- light grey floor (the clean arena palette, see Graphics)
		Material = Enum.Material.Slate,
	})
	MapKit.checkerboard(parent, HALF_X, HALF_Z, 6, Color3.fromRGB(165, 172, 190))
	MapKit.walls(parent, HALF_X, HALF_Z, WALL_HEIGHT, Color3.fromRGB(58, 68, 100)) -- navy walls

	-- Hanging light beams
	for x = -40, 40, 20 do
		local beam = MapKit.part(parent, {
			Name = "LightBeam",
			Size = Vector3.new(1.5, 1, HALF_Z * 2),
			Position = Vector3.new(x, FLOOR_Y + WALL_HEIGHT - 2, 0),
			Color = Color3.fromRGB(255, 245, 210),
			Material = Enum.Material.Neon,
		})
		local light = Instance.new("SurfaceLight")
		light.Face = Enum.NormalId.Bottom
		light.Range = 22
		light.Brightness = 1.5
		light.Parent = beam
	end

	-- Pizza ovens on the back wall
	for _, x in { -35, 0, 35 } do
		MapKit.part(parent, {
			Name = "Oven",
			Size = Vector3.new(14, 10, 8),
			Position = Vector3.new(x, FLOOR_Y + 5, -HALF_Z + 4),
			Color = Color3.fromRGB(205, 75, 60),
			Material = Enum.Material.Brick,
		})
		local fire = MapKit.part(parent, {
			Name = "OvenFire",
			Size = Vector3.new(7, 3.5, 0.3),
			Position = Vector3.new(x, FLOOR_Y + 4, -HALF_Z + 8.1),
			Color = Color3.fromRGB(255, 130, 30),
			Material = Enum.Material.Neon,
		})
		local light = Instance.new("PointLight")
		light.Color = Color3.fromRGB(255, 150, 60)
		light.Range = 16
		light.Parent = fire
	end
	local sign = MapKit.part(parent, {
		Name = "Sign",
		Size = Vector3.new(30, 4, 0.5),
		Position = Vector3.new(0, FLOOR_Y + 14, -HALF_Z + 0.3),
		Color = Color3.fromRGB(40, 40, 40),
	})
	MapKit.sign(sign, Enum.NormalId.Back, "PIZZA KITCHEN", Color3.fromRGB(255, 200, 80))

	-- Three rows of prep counters (gaps in the middle and at the ends)
	local pickups = {}
	for _, z in { -18, 0, 18 } do
		for _, x in { -26, 26 } do
			counter(parent, Vector3.new(x, FLOOR_Y, z), Vector3.new(40, 4, 4))
			-- Stacks of pizza boxes to hide behind
			MapKit.part(parent, {
				Name = "PizzaBoxes",
				Size = Vector3.new(3, 3, 3),
				Position = Vector3.new(x + (if x < 0 then 12 else -12), FLOOR_Y + 5.5, z),
				Color = Color3.fromRGB(200, 170, 120),
				Material = Enum.Material.Cardboard,
			})
		end
		table.insert(pickups, Vector3.new(if z == 0 then 26 else -26, FLOOR_Y + 4, z))
	end

	-- Tall shelves near the side walls
	for _, x in { -53, 53 } do
		for _, z in { -9, 9 } do
			MapKit.part(parent, {
				Name = "Shelf",
				Size = Vector3.new(3, 10, 10),
				Position = Vector3.new(x, FLOOR_Y + 5, z),
				Color = Color3.fromRGB(42, 48, 72),
				Material = Enum.Material.DiamondPlate,
			})
		end
	end

	-- Walk-in fridge in the corner (two doorways)
	local fridgeColor = Color3.fromRGB(200, 230, 245)
	local fridgeHeight = 12
	local fy = FLOOR_Y + fridgeHeight / 2
	MapKit.part(parent, { Name = "FridgeWall", Size = Vector3.new(1, fridgeHeight, 5), Position = Vector3.new(30, fy, 32.5), Color = fridgeColor })
	MapKit.part(parent, { Name = "FridgeWall", Size = Vector3.new(1, fridgeHeight, 5), Position = Vector3.new(30, fy, 42.5), Color = fridgeColor })
	MapKit.part(parent, { Name = "FridgeWall", Size = Vector3.new(10, fridgeHeight, 1), Position = Vector3.new(35, fy, 30), Color = fridgeColor })
	MapKit.part(parent, { Name = "FridgeWall", Size = Vector3.new(14, fridgeHeight, 1), Position = Vector3.new(53, fy, 30), Color = fridgeColor })
	MapKit.part(parent, {
		Name = "FridgeRoof",
		Size = Vector3.new(31, 1, 16),
		Position = Vector3.new(45.5, FLOOR_Y + fridgeHeight + 0.5, 37.5),
		Color = fridgeColor,
	})
	MapKit.part(parent, {
		Name = "FridgeFloor",
		Size = Vector3.new(30, 0.2, 15),
		Position = Vector3.new(45, FLOOR_Y + 0.1, 37.5),
		Color = Color3.fromRGB(180, 220, 240),
		Material = Enum.Material.Ice,
	})
	local fridgeLight = MapKit.part(parent, {
		Name = "FridgeLight",
		Size = Vector3.new(10, 0.3, 1),
		Position = Vector3.new(45, FLOOR_Y + fridgeHeight - 0.2, 37.5),
		Color = Color3.fromRGB(180, 230, 255),
		Material = Enum.Material.Neon,
	})
	local cold = Instance.new("PointLight")
	cold.Color = Color3.fromRGB(150, 210, 255)
	cold.Range = 18
	cold.Parent = fridgeLight
	MapKit.sign(
		MapKit.part(parent, {
			Name = "FridgeSign",
			Size = Vector3.new(8, 2, 0.3),
			Position = Vector3.new(35, FLOOR_Y + 10, 29.4),
			Color = Color3.fromRGB(30, 80, 140),
		}),
		Enum.NormalId.Front,
		"WALK-IN"
	)
	for _, p in { Vector3.new(50, 0, 41), Vector3.new(56, 0, 35), Vector3.new(40, 0, 42) } do
		MapKit.part(parent, {
			Name = "Crate",
			Size = Vector3.new(4, 4, 4),
			Position = Vector3.new(p.X, FLOOR_Y + 2, p.Z),
			Color = Color3.fromRGB(248, 182, 50), -- yellow cover
			Material = Enum.Material.WoodPlanks,
		})
	end
	table.insert(pickups, Vector3.new(45, FLOOR_Y, 36))

	-- Dish pit in the other corner: sinks and stacks of plates
	counter(parent, Vector3.new(-45, FLOOR_Y, 42), Vector3.new(24, 4, 4))
	for i = 0, 3 do
		MapKit.cylinder(parent, "Plates", 2 + i % 2, 2.2, Vector3.new(-54 + i * 6, FLOOR_Y + 4, 42), Color3.fromRGB(245, 245, 245))
	end
	MapKit.part(parent, {
		Name = "DishRack",
		Size = Vector3.new(8, 7, 3),
		Position = Vector3.new(-30, FLOOR_Y + 3.5, 32),
		Color = Color3.fromRGB(42, 48, 72),
		Material = Enum.Material.DiamondPlate,
	})

	return {
		Spawns = {
			Vector3.new(-54, FLOOR_Y, -30), Vector3.new(54, FLOOR_Y, -30), Vector3.new(-54, FLOOR_Y, 26), Vector3.new(54, FLOOR_Y, 24),
			Vector3.new(0, FLOOR_Y, -30), Vector3.new(0, FLOOR_Y, 38), Vector3.new(-20, FLOOR_Y, 9), Vector3.new(20, FLOOR_Y, -9),
		},
		Pickups = pickups,
	}
end

return Kitchen
