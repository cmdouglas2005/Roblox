-- Rooftop Diner: an open roof at sunset. A raised deck in the middle with
-- ramps, umbrella tables, AC units and a water tower. Lots of height to
-- dash and double jump around.

local MapKit = require(script.Parent.MapKit)

local FLOOR_Y = MapKit.FLOOR_Y
local HALF = 70
local DECK_HEIGHT = 8

local Rooftop = {
	Name = "Rooftop Diner",
	Description = "Open sky, high ground in the middle",
	Image = "rbxassetid://80082782577486", -- vote menu picture (a screenshot of the map)
	Lighting = { ClockTime = 15 }, -- bright afternoon
}

local function umbrellaTable(parent: Instance, position: Vector3, color: Color3): BasePart
	local top = MapKit.diningTable(parent, position, color)
	MapKit.part(parent, {
		Name = "UmbrellaPole",
		Size = Vector3.new(0.4, 8, 0.4),
		Position = position + Vector3.new(0, 4, 0),
		Color = Color3.fromRGB(240, 240, 240),
		CanCollide = false,
	})
	MapKit.cylinder(parent, "Umbrella", 0.4, 12, position + Vector3.new(0, 8, 0), color)
	return top
end

function Rooftop.build(parent: Instance)
	MapKit.part(parent, {
		Name = "Roof",
		Size = Vector3.new(HALF * 2 + 4, 1, HALF * 2 + 4),
		Position = Vector3.new(0, FLOOR_Y - 0.5, 0),
		Color = Color3.fromRGB(192, 197, 210),
		Material = Enum.Material.Concrete,
	})
	-- Low railing you can see over, plus invisible walls so nobody falls off
	MapKit.walls(parent, HALF, HALF, 3.5, Color3.fromRGB(58, 68, 100))
	MapKit.walls(parent, HALF, HALF, 60, Color3.new(1, 1, 1), true)

	-- Big diner sign on the north edge
	for _, x in { -18, 18 } do
		MapKit.part(parent, {
			Name = "SignPost",
			Size = Vector3.new(1.5, 24, 1.5),
			Position = Vector3.new(x, FLOOR_Y + 12, -HALF + 1),
			Color = Color3.fromRGB(80, 80, 90),
			Material = Enum.Material.Metal,
		})
	end
	local sign = MapKit.part(parent, {
		Name = "DinerSign",
		Size = Vector3.new(44, 9, 1),
		Position = Vector3.new(0, FLOOR_Y + 22, -HALF + 1),
		Color = Color3.fromRGB(230, 50, 90),
		Material = Enum.Material.Neon,
	})
	MapKit.sign(sign, Enum.NormalId.Back, "ROOFTOP DINER", Color3.new(1, 1, 1))

	-- Raised deck in the middle with a ramp on each side
	MapKit.part(parent, {
		Name = "Deck",
		Size = Vector3.new(30, DECK_HEIGHT, 30),
		Position = Vector3.new(0, FLOOR_Y + DECK_HEIGHT / 2, 0),
		Color = Color3.fromRGB(250, 190, 55),
		Material = Enum.Material.WoodPlanks,
	})
	for _, dir in { Vector3.new(0, 0, -1), Vector3.new(0, 0, 1), Vector3.new(-1, 0, 0), Vector3.new(1, 0, 0) } do
		local center = Vector3.new(0, FLOOR_Y + DECK_HEIGHT / 2, 0) + dir * 23
		MapKit.ramp(parent, Vector3.new(10, DECK_HEIGHT, 16), CFrame.lookAt(center, center - dir), Color3.fromRGB(250, 190, 55), Enum.Material.WoodPlanks)
	end
	-- Cover on top of the deck
	for _, p in { Vector3.new(-8, 0, -8), Vector3.new(8, 0, 8) } do
		MapKit.part(parent, {
			Name = "Planter",
			Size = Vector3.new(6, 3, 6),
			Position = Vector3.new(p.X, FLOOR_Y + DECK_HEIGHT + 1.5, p.Z),
			Color = Color3.fromRGB(70, 140, 60),
			Material = Enum.Material.Grass,
		})
	end

	-- Umbrella tables
	local pickups = { Vector3.new(0, FLOOR_Y + DECK_HEIGHT, 0) }
	local umbrellaColors = { Color3.fromRGB(240, 80, 70), Color3.fromRGB(60, 160, 220), Color3.fromRGB(250, 200, 50), Color3.fromRGB(90, 190, 110) }
	local tableSpots = {
		Vector3.new(-40, 0, -40), Vector3.new(40, 0, -40), Vector3.new(-40, 0, 40), Vector3.new(40, 0, 40),
		Vector3.new(-48, 0, 0), Vector3.new(48, 0, 0), Vector3.new(0, 0, -46), Vector3.new(0, 0, 46),
	}
	for i, spot in tableSpots do
		local top = umbrellaTable(parent, Vector3.new(spot.X, FLOOR_Y, spot.Z), umbrellaColors[(i - 1) % #umbrellaColors + 1])
		if i <= 4 then
			table.insert(pickups, top.Position + Vector3.new(0, 0.25, 0))
		end
	end

	-- AC units (big metal boxes with fans on top)
	for _, p in { Vector3.new(-25, 0, 55), Vector3.new(25, 0, -55), Vector3.new(58, 0, 25), Vector3.new(-58, 0, -22) } do
		MapKit.part(parent, {
			Name = "ACUnit",
			Size = Vector3.new(10, 7, 8),
			Position = Vector3.new(p.X, FLOOR_Y + 3.5, p.Z),
			Color = Color3.fromRGB(190, 195, 200),
			Material = Enum.Material.Metal,
		})
		MapKit.cylinder(parent, "Fan", 0.5, 6, Vector3.new(p.X, FLOOR_Y + 7, p.Z), Color3.fromRGB(60, 60, 65), Enum.Material.DiamondPlate)
	end

	-- Water tower on legs, with crates to climb up next to it
	local towerX, towerZ = -55, -55
	for _, offset in { Vector3.new(-4, 0, -4), Vector3.new(4, 0, -4), Vector3.new(-4, 0, 4), Vector3.new(4, 0, 4) } do
		MapKit.part(parent, {
			Name = "TowerLeg",
			Size = Vector3.new(1, 14, 1),
			Position = Vector3.new(towerX + offset.X, FLOOR_Y + 7, towerZ + offset.Z),
			Color = Color3.fromRGB(42, 48, 72),
			Material = Enum.Material.Wood,
		})
	end
	MapKit.cylinder(parent, "WaterTank", 10, 12, Vector3.new(towerX, FLOOR_Y + 14, towerZ), Color3.fromRGB(220, 85, 70), Enum.Material.WoodPlanks)
	for i, p in { Vector3.new(50, 0, 55), Vector3.new(56, 0, 50), Vector3.new(56, 0, 56) } do
		local height = 4 * i
		MapKit.part(parent, {
			Name = "Crate",
			Size = Vector3.new(5, height, 5),
			Position = Vector3.new(p.X, FLOOR_Y + height / 2, p.Z),
			Color = Color3.fromRGB(248, 182, 50),
			Material = Enum.Material.WoodPlanks,
		})
	end

	return {
		Spawns = {
			Vector3.new(-62, FLOOR_Y, -40), Vector3.new(62, FLOOR_Y, -40), Vector3.new(-62, FLOOR_Y, 40), Vector3.new(62, FLOOR_Y, 40),
			Vector3.new(0, FLOOR_Y, -60), Vector3.new(0, FLOOR_Y, 60), Vector3.new(-40, FLOOR_Y, -22), Vector3.new(40, FLOOR_Y, 22),
		},
		Pickups = pickups,
	}
end

return Rooftop
