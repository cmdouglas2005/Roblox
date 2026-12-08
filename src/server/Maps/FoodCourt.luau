-- Food Court: the big mall food court. Stalls around the walls,
-- tables in the middle, a tree planter in the center.

local MapKit = require(script.Parent.MapKit)

local FLOOR_Y = MapKit.FLOOR_Y
local HALF_X = 90
local HALF_Z = 70
local WALL_HEIGHT = 30

local FoodCourt = {
	Name = "Food Court",
	Description = "Big and open, lots of tables",
	Image = "rbxassetid://90011914948454", -- vote menu picture (a screenshot of the map)
}

function FoodCourt.build(parent: Instance)
	-- Floor, tiles and walls
	MapKit.part(parent, {
		Name = "Floor",
		Size = Vector3.new(HALF_X * 2 + 4, 1, HALF_Z * 2 + 4),
		Position = Vector3.new(0, FLOOR_Y - 0.5, 0),
		Color = Color3.fromRGB(235, 230, 215),
		Material = Enum.Material.Marble,
	})
	MapKit.checkerboard(parent, HALF_X, HALF_Z, 12, Color3.fromRGB(70, 70, 80))
	MapKit.walls(parent, HALF_X, HALF_Z, WALL_HEIGHT, Color3.fromRGB(245, 225, 190))

	-- Roof beams (the roof is open so the sun lights the court)
	for x = -75, 75, 25 do
		MapKit.part(parent, {
			Name = "RoofBeam",
			Size = Vector3.new(2, 2, HALF_Z * 2 + 4),
			Position = Vector3.new(x, FLOOR_Y + WALL_HEIGHT, 0),
			Color = Color3.fromRGB(120, 120, 130),
			Material = Enum.Material.Metal,
		})
	end

	-- Food stalls around the walls: { name, color, middle of stall }
	local stalls = {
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
		local lookAt = if math.abs(position.X) > 80
			then Vector3.new(0, position.Y, position.Z)
			else Vector3.new(position.X, position.Y, 0)
		MapKit.foodStall(parent, CFrame.lookAt(position, lookAt), info[1], info[2])
	end

	-- Tree planter in the middle
	MapKit.cylinder(parent, "Planter", 4, 24, Vector3.new(0, FLOOR_Y, 0), Color3.fromRGB(160, 150, 140), Enum.Material.Brick)
	MapKit.cylinder(parent, "Grass", 0.2, 22, Vector3.new(0, FLOOR_Y + 4, 0), Color3.fromRGB(80, 160, 60), Enum.Material.Grass)
	MapKit.part(parent, {
		Name = "Trunk",
		Size = Vector3.new(3, 16, 3),
		Position = Vector3.new(0, FLOOR_Y + 12, 0),
		Color = Color3.fromRGB(110, 75, 45),
		Material = Enum.Material.Wood,
	})
	MapKit.part(parent, {
		Name = "Leaves",
		Shape = Enum.PartType.Ball,
		Size = Vector3.new(16, 16, 16),
		Position = Vector3.new(0, FLOOR_Y + 22, 0),
		Color = Color3.fromRGB(60, 140, 60),
		Material = Enum.Material.Grass,
	})

	-- Pillars with trash cans
	for _, p in { Vector3.new(-22, 0, -28), Vector3.new(22, 0, -28), Vector3.new(-22, 0, 28), Vector3.new(22, 0, 28) } do
		MapKit.part(parent, {
			Name = "Pillar",
			Size = Vector3.new(4, WALL_HEIGHT, 4),
			Position = Vector3.new(p.X, FLOOR_Y + WALL_HEIGHT / 2, p.Z),
			Color = Color3.fromRGB(200, 190, 175),
			Material = Enum.Material.Concrete,
		})
		MapKit.cylinder(parent, "TrashCan", 3.5, 2.5, Vector3.new(p.X + 3.5, FLOOR_Y, p.Z), Color3.fromRGB(50, 110, 60), Enum.Material.Metal)
	end

	-- Low benches to hide behind
	for _, p in { Vector3.new(0, 0, -46), Vector3.new(0, 0, 46), Vector3.new(-60, 0, 0), Vector3.new(60, 0, 0) } do
		local alongZ = math.abs(p.X) > 0
		MapKit.part(parent, {
			Name = "Bench",
			Size = if alongZ then Vector3.new(3, 3, 12) else Vector3.new(12, 3, 3),
			Position = Vector3.new(p.X, FLOOR_Y + 1.5, p.Z),
			Color = Color3.fromRGB(140, 95, 60),
			Material = Enum.Material.Wood,
		})
	end

	-- Tables
	local pickups = {}
	local tableSpots = {
		Vector3.new(-55, 0, -35), Vector3.new(-35, 0, -35), Vector3.new(35, 0, -35), Vector3.new(55, 0, -35),
		Vector3.new(-55, 0, -15), Vector3.new(-35, 0, -15), Vector3.new(35, 0, -15), Vector3.new(55, 0, -15),
		Vector3.new(-55, 0, 15), Vector3.new(-35, 0, 15), Vector3.new(35, 0, 15), Vector3.new(55, 0, 15),
		Vector3.new(-55, 0, 35), Vector3.new(-35, 0, 35), Vector3.new(35, 0, 35), Vector3.new(55, 0, 35),
		Vector3.new(-12, 0, -40), Vector3.new(12, 0, -40), Vector3.new(-12, 0, 40), Vector3.new(12, 0, 40),
	}
	for i, spot in tableSpots do
		local top = MapKit.diningTable(parent, Vector3.new(spot.X, FLOOR_Y, spot.Z))
		if i % 3 == 1 then
			table.insert(pickups, top.Position + Vector3.new(0, 0.25, 0))
		end
	end

	return {
		Spawns = {
			Vector3.new(-70, FLOOR_Y, -45), Vector3.new(70, FLOOR_Y, -45), Vector3.new(-70, FLOOR_Y, 45), Vector3.new(70, FLOOR_Y, 45),
			Vector3.new(-45, FLOOR_Y, 0), Vector3.new(45, FLOOR_Y, 0), Vector3.new(0, FLOOR_Y, -53), Vector3.new(0, FLOOR_Y, 53),
		},
		Pickups = pickups,
	}
end

return FoodCourt
