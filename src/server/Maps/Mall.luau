-- Mall: a huge two-floor shopping mall, the biggest map. A long main hall
-- with an open atrium and two escalators runs from the entrance hall
-- (west) to the food court (east). Stores line both sides on both floors:
-- duck inside, hide behind shelves and racks, and slip out the back door
-- into the service hallways to sneak up on people. Stairs in the entrance
-- hall and the food court lead upstairs too.
--
-- Ground floor, seen from above (+Z, north, is up):
--
--     X: -170     -120                                        80         170
--   Z: 67 +--------+------------ service hallway --------------+----------+
--         |        |       (back door into every store)        |  stalls  |
--      55 | stairs +--------+--------+--------+--------+--------+          |
--         |        | Stitch | Page   | Gizmo  | Toy    | Pixel  |  tables, |
--         |        | & Seam |Turners | Garage |Tornado | Plaza  |  planter |
--      15 |fountain+--------+--------+--------+--------+--------+          |
--         | doors  | main hall: escalators, kiosks, planters    |  stairs  |
--     -15 |        +--------+--------+-----------------+--------+  up to   |
--         |        | Kick   | Paws & |  Bargain Barn   | Gym    | balconies|
--         |        |Kingdom | Claws  | (department st.)| Jam    |          |
--     -55 | stairs +--------+--------+-----------------+--------+          |
--         |        |            service hallway                |  stalls  |
--     -67 +--------+-------------------------------------------+----------+
--
-- Upstairs: walkways on both sides of the atrium (two bridges cross it),
-- more stores, a balcony over the entrance hall and balconies all the way
-- around the food court.
--
-- Change store names, colors or what's inside them in the STORES list.

local MapKit = require(script.Parent.MapKit)

local V = Vector3.new

local FLOOR_Y = MapKit.FLOOR_Y -- top of the ground floor
local UP_Y = FLOOR_Y + 20 -- top of the upper floor
local CEILING = UP_Y - 1 -- ceiling of the ground floor (bottom of the upper floor)
local ROOF_Y = UP_Y + 19 -- ceiling of the upper floor
local HALF_X = 170 -- the mall runs from X = -170 (entrance) to 170 (food court)
local HALF_Z = 67 -- and from Z = -67 to 67
local HALL_Z = 15 -- the main hall: Z from -15 to 15
local BACK_Z = 55 -- ground floor stores end here; the service hallway is behind them
local SHOPS_X0, SHOPS_X1 = -120, 80 -- the rows of stores
local VOID_Z = 7 -- the opening in the upper floor over the main hall: Z from -7 to 7...
local VOID_X0, VOID_X1 = -100, 60 -- ...and X from -100 to 60
local MEZZ_X = -132 -- balcony over the entrance hall: X from -132 to -120
local COURT_X0, COURT_X1, COURT_Z = 94, 156, 53 -- the food court's open middle

-- Colors
local WHITE = Color3.fromRGB(250, 250, 248)
local CREAM = Color3.fromRGB(244, 236, 222)
local FLOOR = Color3.fromRGB(192, 197, 210) -- light grey (the clean arena palette, see Graphics)
local NAVY = Color3.fromRGB(58, 68, 100)
local NAVY_DARK = Color3.fromRGB(42, 48, 72)
local YELLOW = Color3.fromRGB(250, 190, 55)
local DARK = Color3.fromRGB(45, 45, 52)
local CHROME = Color3.fromRGB(205, 210, 218)
local GLASS = Color3.fromRGB(190, 225, 240)
local CONCRETE = Color3.fromRGB(165, 165, 170)
local WOOD = Color3.fromRGB(170, 120, 75)
local LEAF = Color3.fromRGB(70, 150, 70)
local SERVICE_GRAY = Color3.fromRGB(150, 152, 158) -- bare concrete in the service hallways
local SHELF_METAL = Color3.fromRGB(120, 122, 132)
local SHELF_BASE = Color3.fromRGB(70, 72, 80)
local PRODUCT_HEIGHTS = { 0.9, 1.25, 0.7, 1.1, 0.8 }
local PRODUCTS = {
	Color3.fromRGB(230, 70, 60),
	Color3.fromRGB(60, 140, 230),
	Color3.fromRGB(250, 200, 50),
	Color3.fromRGB(90, 190, 90),
	Color3.fromRGB(200, 90, 200),
	Color3.fromRGB(250, 140, 50),
}

local Mall = {
	Name = "Mall",
	Description = "Huge two-floor mall: stores, escalators, back halls",
	Image = "rbxassetid://134407373160751", -- vote menu picture (a screenshot of the map)
	Fighters = 10, -- bots fill the match up to this many (it's a big map)
	Lighting = {
		ClockTime = 12.5,
		Ambient = Color3.fromRGB(155, 160, 178), -- a little brighter indoors
		ExposureCompensation = -0.15,
	},
}

-- Kinds of store insides:
--   rows       long shelves front to back (great for hiding)
--   racks      clothes racks, mannequins, fitting rooms at the back
--   tables     display tables and a TV wall
--   arcade     rows of arcade machines
--   furniture  sofas, beds and wardrobes
--   pets       fish tanks and pet cages
--   sports     treadmills, weights and a basketball hoop
--   department racks on one side, shelves on the other
-- Floor = "Ground" or "Upper", Side = "North" (Z > 0) or "South", X0..X1 = where along the hall.
-- A store with Closed = true has a metal gate down.
local STORES = {
	-- Ground floor, north side
	{ Name = "Stitch & Seam", Kind = "racks", Color = Color3.fromRGB(225, 90, 130), Floor = "Ground", Side = "North", X0 = -120, X1 = -80 },
	{ Name = "Page Turners", Kind = "rows", Color = Color3.fromRGB(130, 85, 55), Floor = "Ground", Side = "North", X0 = -80, X1 = -40 },
	{ Name = "Gizmo Garage", Kind = "tables", Color = Color3.fromRGB(40, 120, 220), Floor = "Ground", Side = "North", X0 = -40, X1 = 0 },
	{ Name = "Toy Tornado", Kind = "rows", Color = Color3.fromRGB(250, 165, 40), Floor = "Ground", Side = "North", X0 = 0, X1 = 40 },
	{ Name = "Pixel Plaza", Kind = "arcade", Color = Color3.fromRGB(130, 60, 210), Floor = "Ground", Side = "North", X0 = 40, X1 = 80 },
	-- Ground floor, south side
	{ Name = "Kick Kingdom", Kind = "racks", Color = Color3.fromRGB(230, 60, 50), Floor = "Ground", Side = "South", X0 = -120, X1 = -80 },
	{ Name = "Paws & Claws", Kind = "pets", Color = Color3.fromRGB(50, 170, 130), Floor = "Ground", Side = "South", X0 = -80, X1 = -40 },
	{ Name = "Bargain Barn", Kind = "department", Color = Color3.fromRGB(200, 40, 60), Floor = "Ground", Side = "South", X0 = -40, X1 = 40 },
	{ Name = "Gym Jam", Kind = "sports", Color = Color3.fromRGB(40, 160, 80), Floor = "Ground", Side = "South", X0 = 40, X1 = 80 },
	-- Upper floor, north side
	{ Name = "Coming Soon", Closed = true, Color = Color3.fromRGB(150, 150, 160), Floor = "Upper", Side = "North", X0 = -120, X1 = -80 },
	{ Name = "Comfy Corner", Kind = "furniture", Color = Color3.fromRGB(165, 120, 85), Floor = "Upper", Side = "North", X0 = -80, X1 = -40 },
	{ Name = "Coming Soon", Closed = true, Color = Color3.fromRGB(150, 150, 160), Floor = "Upper", Side = "North", X0 = -40, X1 = 0 },
	{ Name = "Tune Town", Kind = "rows", Color = Color3.fromRGB(70, 70, 90), Floor = "Upper", Side = "North", X0 = 0, X1 = 40 },
	{ Name = "Sugar Rush", Kind = "tables", Color = Color3.fromRGB(240, 100, 170), Floor = "Upper", Side = "North", X0 = 40, X1 = 80 },
	-- Upper floor, south side
	{ Name = "Shine Beauty", Kind = "racks", Color = Color3.fromRGB(250, 150, 200), Floor = "Upper", Side = "South", X0 = -120, X1 = -80 },
	{ Name = "Coming Soon", Closed = true, Color = Color3.fromRGB(150, 150, 160), Floor = "Upper", Side = "South", X0 = -80, X1 = -40 },
	{ Name = "Bargain Barn", Kind = "department", Color = Color3.fromRGB(200, 40, 60), Floor = "Upper", Side = "South", X0 = -40, X1 = 40 },
	{ Name = "Coming Soon", Closed = true, Color = Color3.fromRGB(150, 150, 160), Floor = "Upper", Side = "South", X0 = 40, X1 = 80 },
}

---------------------------------------------------------------- Building helpers

-- A box between two corners (in any order). Extra Part properties in "props".
local function span(parent: Instance, name: string, a: Vector3, b: Vector3, color: Color3, material: Enum.Material?, props: { [string]: any }?): Part
	local low = a:Min(b)
	local high = a:Max(b)
	local settings: { [string]: any } = {
		Name = name,
		Size = (high - low):Max(V(0.05, 0.05, 0.05)),
		Position = (low + high) / 2,
		Color = color,
		Material = material or Enum.Material.SmoothPlastic,
	}
	if props then
		for key, value in props do
			settings[key] = value
		end
	end
	return MapKit.part(parent, settings)
end

-- A light that doesn't cast shadows (cheaper, and there are many)
local function addLight(part: BasePart, range: number, brightness: number, color: Color3?)
	local light = Instance.new("PointLight")
	light.Range = range
	light.Brightness = brightness
	light.Color = color or Color3.fromRGB(255, 244, 225)
	light.Shadows = false
	light.Parent = part
end

-- Glass railings with a metal top, along X or along Z, on a floor at y
local function railX(parent: Instance, x0: number, x1: number, z: number, y: number)
	span(parent, "RailGlass", V(x0, y, z - 0.2), V(x1, y + 2.8, z + 0.2), GLASS, Enum.Material.Glass, { Transparency = 0.6, CastShadow = false })
	span(parent, "Rail", V(x0, y + 2.8, z - 0.3), V(x1, y + 3.3, z + 0.3), CHROME, Enum.Material.Metal)
end
local function railZ(parent: Instance, z0: number, z1: number, x: number, y: number)
	span(parent, "RailGlass", V(x - 0.2, y, z0), V(x + 0.2, y + 2.8, z1), GLASS, Enum.Material.Glass, { Transparency = 0.6, CastShadow = false })
	span(parent, "Rail", V(x - 0.3, y + 2.8, z0), V(x + 0.3, y + 3.3, z1), CHROME, Enum.Material.Metal)
end

local function column(parent: Instance, x: number, z: number, y0: number, y1: number)
	span(parent, "Column", V(x - 1, y0, z - 1), V(x + 1, y1, z + 1), NAVY_DARK, Enum.Material.Concrete)
end

-- Escalator (or stairs): a slope from x0 on the lower floor up to x1 on the
-- upper floor, between z0 and z1, with side panels and handrails
local function escalator(parent: Instance, x0: number, x1: number, z0: number, z1: number, stairs: boolean?)
	local length = math.abs(x1 - x0)
	local rise = UP_Y - FLOOR_Y
	local width = z1 - z0
	local center = V((x0 + x1) / 2, (FLOOR_Y + UP_Y) / 2, (z0 + z1) / 2)
	local facing = CFrame.lookAt(center, center + V(if x1 > x0 then 1 else -1, 0, 0))
	MapKit.ramp(
		parent,
		V(width, rise, length),
		facing,
		if stairs then YELLOW else Color3.fromRGB(95, 95, 105),
		if stairs then Enum.Material.Concrete else Enum.Material.DiamondPlate
	)
	local slope = math.atan2(rise, length)
	local slant = math.sqrt(length * length + rise * rise)
	for _, side in { -1, 1 } do
		-- facing's X axis is along Z here, so "side" picks the two edges
		local edge = facing * CFrame.new(side * (width / 2 + 0.3), 0, 0)
		MapKit.ramp(parent, V(0.6, rise, length), edge, if stairs then CREAM else CHROME, Enum.Material.Metal)
		local along = edge * CFrame.Angles(slope, 0, 0)
		MapKit.part(parent, {
			Name = "SidePanel",
			Size = V(0.4, 2.8, slant),
			CFrame = along * CFrame.new(0, 1.4, 0),
			Color = GLASS,
			Material = Enum.Material.Glass,
			Transparency = 0.6,
			CastShadow = false,
		})
		MapKit.part(parent, {
			Name = "Handrail",
			Size = V(0.6, 0.5, slant),
			CFrame = along * CFrame.new(0, 3.05, 0),
			Color = if stairs then CHROME else DARK,
			Material = if stairs then Enum.Material.Metal else Enum.Material.Rubber,
		})
	end
end

local function planter(parent: Instance, x: number, z: number, y: number, size: number)
	span(parent, "Planter", V(x - size / 2, y, z - size / 2), V(x + size / 2, y + 2.5, z + size / 2), NAVY, Enum.Material.Brick)
	span(parent, "Soil", V(x - size / 2 + 0.4, y + 2.5, z - size / 2 + 0.4), V(x + size / 2 - 0.4, y + 2.6, z + size / 2 - 0.4), Color3.fromRGB(90, 65, 45), Enum.Material.Ground)
	span(parent, "Trunk", V(x - 0.4, y + 2.5, z - 0.4), V(x + 0.4, y + 8, z + 0.4), Color3.fromRGB(110, 80, 50), Enum.Material.Wood)
	MapKit.part(parent, {
		Name = "Leaves",
		Shape = Enum.PartType.Ball,
		Size = V(size + 1, size + 1, size + 1),
		Position = V(x, y + 8.5, z),
		Color = LEAF,
		Material = Enum.Material.Grass,
	})
end

local function bench(parent: Instance, x: number, z: number, y: number, alongX: boolean)
	local half = if alongX then V(4, 0, 1) else V(1, 0, 4)
	local base = if alongX then V(3.4, 0, 0.6) else V(0.6, 0, 3.4)
	span(parent, "BenchBase", V(x, y, z) - base, V(x, y + 1.6, z) + base, DARK, Enum.Material.Metal)
	span(parent, "Bench", V(x, y + 1.6, z) - half, V(x, y + 2.1, z) + half, WOOD, Enum.Material.Wood)
end

-- A kiosk in the middle of the hall: a counter all around and a roof
local function kiosk(parent: Instance, x: number, z: number, name: string, color: Color3, pickups: { Vector3 })
	local y = FLOOR_Y
	span(parent, "KioskCounter", V(x - 5, y, z - 3), V(x + 5, y + 3.6, z + 3), color)
	span(parent, "KioskTop", V(x - 5.3, y + 3.6, z - 3.3), V(x + 5.3, y + 4, z + 3.3), WHITE, Enum.Material.Marble)
	for _, corner in { V(-4.6, 0, -2.6), V(4.6, 0, -2.6), V(-4.6, 0, 2.6), V(4.6, 0, 2.6) } do
		span(parent, "KioskPost", V(x + corner.X - 0.25, y + 4, z + corner.Z - 0.25), V(x + corner.X + 0.25, y + 9, z + corner.Z + 0.25), CHROME, Enum.Material.Metal)
	end
	local roof = span(parent, "KioskRoof", V(x - 5.6, y + 9, z - 3.6), V(x + 5.6, y + 10.8, z + 3.6), color)
	MapKit.sign(roof, Enum.NormalId.Front, name)
	MapKit.sign(roof, Enum.NormalId.Back, name)
	addLight(roof, 16, 0.8, color:Lerp(WHITE, 0.6))
	table.insert(pickups, V(x + 2.5, y + 4, z))
end

local function crates(parent: Instance, x: number, z: number, y: number, high: boolean)
	local crate = YELLOW
	span(parent, "Crate", V(x - 2, y, z - 2), V(x + 2, y + 4, z + 2), crate, Enum.Material.WoodPlanks)
	span(parent, "Crate", V(x + 2.2, y, z - 1.5), V(x + 5.2, y + 3, z + 1.5), crate:Lerp(DARK, 0.15), Enum.Material.WoodPlanks)
	if high then
		span(parent, "Crate", V(x - 1.5, y + 4, z - 1.5), V(x + 1.5, y + 7, z + 1.5), crate:Lerp(WHITE, 0.1), Enum.Material.WoodPlanks)
	end
end

---------------------------------------------------------------- Stores

type Store = {
	Name: string,
	Kind: string?,
	Color: Color3,
	Floor: string,
	Side: string,
	X0: number,
	X1: number,
	Closed: boolean?,
}

-- Build one store. Store coordinates: u = along the hall (X), d = how far
-- in from the front wall, y = height above the store's floor.
local function buildStore(parent: Instance, info: Store, pickups: { Vector3 }, spawns: { Vector3 })
	local model = Instance.new("Model")
	model.Name = info.Name
	model.Parent = parent

	local upper = info.Floor == "Upper"
	local dir = if info.Side == "North" then 1 else -1
	local front = HALL_Z * dir
	local depth = if upper then HALF_Z - HALL_Z else BACK_Z - HALL_Z
	local floorY = if upper then UP_Y else FLOOR_Y
	local height = (if upper then ROOF_Y else CEILING) - floorY
	local x0, x1 = info.X0, info.X1
	local mid = (x0 + x1) / 2
	local width = x1 - x0
	local color = info.Color
	local wallColor = color:Lerp(WHITE, 0.6)

	local function at(u: number, d: number, y: number): Vector3
		return V(u, floorY + y, front + d * dir)
	end
	local function box(name: string, u0: number, u1: number, d0: number, d1: number, y0: number, y1: number, boxColor: Color3, material: Enum.Material?, props: { [string]: any }?): Part
		return span(model, name, at(u0, d0, y0), at(u1, d1, y1), boxColor, material, props)
	end
	local function ball(name: string, u: number, d: number, y: number, size: number, ballColor: Color3, material: Enum.Material?)
		MapKit.part(model, {
			Name = name,
			Shape = Enum.PartType.Ball,
			Size = V(size, size, size),
			Position = at(u, d, y),
			Color = ballColor,
			Material = material or Enum.Material.SmoothPlastic,
		})
	end

	-- Side walls: half as thick on each side, so two stores make one wall
	box("SideWall", x0, x0 + 0.5, 0, depth, 0, height, wallColor)
	box("SideWall", x1 - 0.5, x1, 0, depth, 0, height, wallColor)

	-- Closed stores: a metal gate down across the front, nothing inside
	if info.Closed then
		box("Gate", x0 + 0.5, x1 - 0.5, 0.2, 1, 0, height, Color3.fromRGB(150, 152, 160), Enum.Material.Metal)
		for y = 2, height - 2, 2.5 do
			box("GateSlat", x0 + 0.5, x1 - 0.5, -0.1, 0.2, y, y + 0.4, Color3.fromRGB(110, 112, 120), Enum.Material.Metal)
		end
		local sign = box("Sign", mid - 10, mid + 10, -0.6, -0.1, height - 6, height - 2, DARK)
		MapKit.sign(sign, if dir == 1 then Enum.NormalId.Front else Enum.NormalId.Back, "COMING SOON", Color3.fromRGB(255, 220, 120))
		return
	end

	-- Back wall, with a door out to the service hallway downstairs
	if upper then
		box("BackWall", x0, x1, depth - 1, depth, 0, height, wallColor)
	else
		local door = x0 + 6
		box("BackWall", x0, door, depth - 1, depth, 0, height, wallColor)
		box("BackWall", door + 6, x1, depth - 1, depth, 0, height, wallColor)
		box("BackWall", door, door + 6, depth - 1, depth, 10, height, wallColor)
		box("DoorFrame", door - 0.5, door, depth - 1.3, depth + 0.3, 0, 10.5, DARK, Enum.Material.Metal)
		box("DoorFrame", door + 6, door + 6.5, depth - 1.3, depth + 0.3, 0, 10.5, DARK, Enum.Material.Metal)
		box("DoorFrame", door - 0.5, door + 6.5, depth - 1.3, depth + 0.3, 10, 10.5, DARK, Enum.Material.Metal)
		-- Plain gray concrete on the service hallway side
		box("ServiceWall", x0, door, depth, depth + 0.15, 0, height, SERVICE_GRAY, Enum.Material.Concrete)
		box("ServiceWall", door + 6, x1, depth, depth + 0.15, 0, height, SERVICE_GRAY, Enum.Material.Concrete)
		box("ServiceWall", door, door + 6, depth, depth + 0.15, 10, height, SERVICE_GRAY, Enum.Material.Concrete)
	end

	-- Storefront: pillars, a big entrance, low walls under open display
	-- windows (crouch behind them, shoot over them) and the sign
	local doorWidth = if width >= 60 then 24 else 16
	local e0, e1 = mid - doorWidth / 2, mid + doorWidth / 2
	box("Pillar", x0, x0 + 2, 0, 1, 0, height, color)
	box("Pillar", x1 - 2, x1, 0, 1, 0, height, color)
	box("Header", x0 + 2, x1 - 2, 0, 1, 12, height, color:Lerp(WHITE, 0.15))
	box("WindowWall", x0 + 2, e0, 0, 1, 0, 3.5, color)
	box("WindowWall", e1, x1 - 2, 0, 1, 0, 3.5, color)
	box("DoorPost", e0 - 0.6, e0, -0.1, 1.1, 0, 12, DARK, Enum.Material.Metal)
	box("DoorPost", e1, e1 + 0.6, -0.1, 1.1, 0, 12, DARK, Enum.Material.Metal)
	for _, window in { { x0 + 2, e0 }, { e1, x1 - 2 } } do
		for u = window[1] + 5, window[2] - 2, 5 do
			box("WindowFrame", u - 0.2, u + 0.2, 0.3, 0.7, 3.5, 12, DARK, Enum.Material.Metal)
		end
	end
	local sign = box("Sign", mid - width * 0.32, mid + width * 0.32, -0.6, 0, 13, 17.5, color:Lerp(DARK, 0.15))
	MapKit.sign(sign, if dir == 1 then Enum.NormalId.Front else Enum.NormalId.Back, info.Name)
	addLight(sign, 14, 0.9, color:Lerp(WHITE, 0.5))

	-- Floor, ceiling light, checkout counter
	box("StoreFloor", x0 + 0.5, x1 - 0.5, 1, depth - 1, 0, 0.1, color:Lerp(WHITE, 0.88), Enum.Material.Fabric)
	local lamp = box("CeilingLight", mid - 6, mid + 6, depth / 2 - 4, depth / 2 + 4, height - 0.4, height - 0.1, WHITE, Enum.Material.Neon, { CanCollide = false, CastShadow = false })
	addLight(lamp, 38, 0.75)
	box("Counter", x0 + 3, x0 + 12, 5, 7.5, 0, 4, color:Lerp(DARK, 0.25))
	box("CounterTop", x0 + 2.8, x0 + 12.2, 4.8, 7.7, 4, 4.3, WHITE, Enum.Material.Marble)
	box("Register", x0 + 4, x0 + 5.5, 5.5, 6.8, 4.3, 5.5, DARK)
	table.insert(pickups, at(x0 + 9, 6.25, 4.3))
	table.insert(spawns, at(mid + 5, 8, 0))

	-- What's inside. The first 10 studs past the front stay clear.
	local inside0, inside1 = 11, depth - 5
	-- A row of boxed-up products on a shelf board (u0..u1 deep, d0..d1 long)
	local function products(u0: number, u1: number, d0: number, d1: number, y: number, seed: number)
		local count = math.max(1, math.floor((d1 - d0) / 6 + 0.5))
		local step = (d1 - d0) / count
		for k = 0, count - 1 do
			local tall = PRODUCT_HEIGHTS[(seed + k) % #PRODUCT_HEIGHTS + 1]
			local productColor = PRODUCTS[(seed * 5 + k * 2) % #PRODUCTS + 1]
			box("Products", u0, u1, d0 + k * step + 0.15, d0 + (k + 1) * step - 0.15, y, y + tall, productColor)
		end
	end
	-- Shelving you can see through between the products: a base, a middle
	-- panel, three boards stocked on both sides, end panels in the store's color
	local function shelf(u: number, d0: number, d1: number, tall: number, index: number)
		box("ShelfBase", u - 1.2, u + 1.2, d0, d1, 0, 0.5, SHELF_BASE)
		box("ShelfBack", u - 0.12, u + 0.12, d0, d1, 0.5, tall, SHELF_METAL, Enum.Material.Metal)
		box("ShelfEnd", u - 1.3, u + 1.3, d0 - 0.3, d0, 0, tall + 0.4, color)
		box("ShelfEnd", u - 1.3, u + 1.3, d1, d1 + 0.3, 0, tall + 0.4, color)
		for level = 1, 3 do
			local y = level * tall / 4
			box("ShelfBoard", u - 1.2, u + 1.2, d0, d1, y - 0.15, y, SHELF_METAL, Enum.Material.Metal)
			products(u - 1.05, u - 0.2, d0 + 0.2, d1 - 0.2, y, index * 7 + level)
			products(u + 0.2, u + 1.05, d0 + 0.2, d1 - 0.2, y, index * 7 + level + 3)
		end
	end
	-- The same against a side wall, stocked on the room side
	local function wallShelf(side: number, tall: number)
		local wall = if side < 0 then x0 + 0.5 else x1 - 0.5
		local inward = -side
		box("ShelfBase", wall, wall + inward * 2, inside0, inside1, 0, 0.5, SHELF_BASE)
		box("ShelfBack", wall, wall + inward * 0.3, inside0, inside1, 0.5, tall, SHELF_METAL, Enum.Material.Metal)
		for level = 1, 3 do
			local y = level * tall / 4
			box("ShelfBoard", wall, wall + inward * 2, inside0, inside1, y - 0.15, y, SHELF_METAL, Enum.Material.Metal)
			products(wall + inward * 0.45, wall + inward * 1.85, inside0 + 0.2, inside1 - 0.2, y, level * 5 + side + 7)
		end
	end
	local function rack(u: number, d: number, index: number)
		box("RackPost", u - 3.2, u - 2.9, d - 0.15, d + 0.15, 0, 5.3, CHROME, Enum.Material.Metal)
		box("RackPost", u + 2.9, u + 3.2, d - 0.15, d + 0.15, 0, 5.3, CHROME, Enum.Material.Metal)
		box("RackBar", u - 3.2, u + 3.2, d - 0.15, d + 0.15, 5, 5.3, CHROME, Enum.Material.Metal)
		box("Clothes", u - 2.8, u + 2.8, d - 0.7, d + 0.7, 1.2, 5, PRODUCTS[index % #PRODUCTS + 1], Enum.Material.Fabric)
	end
	local function mannequin(u: number, d: number, index: number)
		box("MannequinLegs", u - 0.6, u + 0.6, d - 0.4, d + 0.4, 0, 3, DARK)
		box("MannequinBody", u - 0.9, u + 0.9, d - 0.5, d + 0.5, 3, 5.4, PRODUCTS[index % #PRODUCTS + 1], Enum.Material.Fabric)
		ball("MannequinHead", u, d, 6, 1.1, WHITE)
	end
	local function displayTable(u: number, d: number, index: number)
		box("DisplayTable", u - 4, u + 4, d - 2, d + 2, 0, 3, Color3.fromRGB(240, 238, 232))
		for k = -1, 1 do
			box("Item", u + k * 2.5 - 0.8, u + k * 2.5 + 0.8, d - 0.8, d + 0.8, 3, 3.5, PRODUCTS[(index + k + 2) % #PRODUCTS + 1])
		end
	end

	local kind = info.Kind or "rows"
	if kind == "rows" then
		-- Long shelves from front to back
		local index = 0
		for u = x0 + 8, x1 - 7, 8 do
			index += 1
			shelf(u, inside0 + 1, inside1, 7, index)
		end
	elseif kind == "racks" then
		-- Clothes racks in a zigzag, mannequins in the windows and fitting
		-- rooms at the back with curtains you can hide behind
		local index = 0
		for d = inside0 + 2, inside1 - 10, 7 do
			local shift = if (d // 7) % 2 == 0 then 0 else 5
			for u = x0 + 8 + shift, x1 - 8, 11 do
				index += 1
				rack(u, d, index)
			end
		end
		mannequin(x0 + 6, 2.5, 1)
		mannequin(x1 - 6, 2.5, 3)
		wallShelf(1, 6)
		local booth = 5
		for k = 0, 2 do
			local u = x1 - 4 - booth * (k + 1)
			box("BoothWall", u - 0.25, u + 0.25, depth - 7, depth - 1, 0, 8, wallColor)
			box("Curtain", u, u + booth, depth - 7.2, depth - 6.8, 1, 8, PRODUCTS[k + 1], Enum.Material.Fabric, { CanCollide = false, CanQuery = false })
		end
		box("BoothWall", x1 - 4.25, x1 - 3.75, depth - 7, depth - 1, 0, 8, wallColor)
	elseif kind == "tables" then
		-- Display tables in a grid, shelves on the side, a wall of screens
		local index = 0
		for d = inside0 + 3, inside1 - 8, 8 do
			for u = x0 + 10, x1 - 9, 11 do
				index += 1
				displayTable(u, d, index)
			end
		end
		wallShelf(-1, 7)
		wallShelf(1, 7)
		for k = -1, 1 do
			local screen = box("Screen", mid + k * 9 - 4, mid + k * 9 + 4, depth - 1.4, depth - 1, 4, 9, Color3.fromRGB(20, 25, 35), Enum.Material.Glass)
			box("ScreenGlow", mid + k * 9 - 3.6, mid + k * 9 + 3.6, depth - 1.5, depth - 1.4, 4.4, 8.6, PRODUCTS[k + 2], Enum.Material.Neon, { CanCollide = false })
			screen.Name = "Screen"
		end
	elseif kind == "arcade" then
		-- Two long rows of arcade machines facing each other, a prize counter
		local index = 0
		for _, row in { { mid - 7, 1 }, { mid + 7, -1 } } do
			for d = inside0 + 2, inside1 - 8, 4 do
				index += 1
				local u = row[1]
				box("Arcade", u - 1.5, u + 1.5, d - 1.5, d + 1.5, 0, 7, PRODUCTS[index % #PRODUCTS + 1])
				local faceU = u + row[2] * 1.5
				box("ArcadeScreen", math.min(faceU, faceU + row[2] * 0.1), math.max(faceU, faceU + row[2] * 0.1), d - 1.1, d + 1.1, 3.6, 5.8, Color3.fromRGB(120, 230, 255), Enum.Material.Neon, { CanCollide = false })
			end
		end
		box("PrizeCounter", mid - 6, mid + 10, depth - 6, depth - 4, 0, 4, color)
		box("PrizeShelf", mid - 5, mid + 11, depth - 2, depth - 1, 0, 9, Color3.fromRGB(235, 232, 225))
		ball("GiantPrize", mid + 8, depth - 3, 10.5, 3, Color3.fromRGB(255, 200, 220))
	elseif kind == "furniture" then
		-- Sofas and beds to crouch behind, tall wardrobes to hide behind
		local index = 0
		for d = inside0 + 3, inside1 - 6, 10 do
			for u = x0 + 9, x1 - 8, 13 do
				index += 1
				local fabric = PRODUCTS[index % #PRODUCTS + 1]:Lerp(WHITE, 0.35)
				if index % 3 == 0 then
					box("Bed", u - 3.5, u + 3.5, d - 4, d + 4, 0, 2.6, WHITE, Enum.Material.Fabric)
					box("Blanket", u - 3.6, u + 3.6, d - 1, d + 4.1, 1.8, 2.8, fabric, Enum.Material.Fabric)
					box("Headboard", u - 3.6, u + 3.6, d - 4.6, d - 4, 0, 5, WOOD, Enum.Material.Wood)
				else
					box("Sofa", u - 4, u + 4, d - 1.5, d + 1.5, 0, 2.2, fabric, Enum.Material.Fabric)
					box("SofaBack", u - 4, u + 4, d + 1.5, d + 2.5, 0, 4, fabric, Enum.Material.Fabric)
					box("SofaArm", u - 4.6, u - 4, d - 1.5, d + 2.5, 0, 3, fabric, Enum.Material.Fabric)
					box("SofaArm", u + 4, u + 4.6, d - 1.5, d + 2.5, 0, 3, fabric, Enum.Material.Fabric)
				end
			end
		end
		for k = 0, 3 do
			local u = x0 + 4 + k * 8
			box("Wardrobe", u - 2.5, u + 2.5, depth - 4, depth - 1, 0, 9, WOOD:Lerp(WHITE, 0.2), Enum.Material.Wood)
		end
	elseif kind == "pets" then
		-- Fish tanks along one wall, cages in rows
		for d = inside0, inside1 - 6, 7 do
			box("TankStand", x0 + 0.5, x0 + 4, d, d + 6, 0, 3, DARK)
			box("FishTank", x0 + 0.5, x0 + 4, d, d + 6, 3, 7, Color3.fromRGB(80, 170, 230), Enum.Material.Glass, { Transparency = 0.45 })
		end
		local index = 0
		for u = x0 + 12, x1 - 6, 9 do
			for d = inside0 + 2, inside1 - 4, 9 do
				index += 1
				box("Cage", u - 2.5, u + 2.5, d - 2.5, d + 2.5, 0, 5, Color3.fromRGB(210, 205, 195))
				box("CageBars", u - 2.6, u + 2.6, d - 2.6, d + 2.6, 4.6, 5, DARK, Enum.Material.Metal)
				if index % 2 == 0 then
					ball("Puppy", u + 1, (d - 2.6) - 0.5, 0.9, 1.8, Color3.fromRGB(200, 150, 90))
				end
			end
		end
	elseif kind == "sports" then
		-- Treadmills, a weights bench, shelves and a basketball hoop
		for k = 0, 2 do
			local u = x0 + 7 + k * 6
			box("Treadmill", u - 1.6, u + 1.6, inside0 + 2, inside0 + 8, 0, 1, DARK)
			box("TreadmillArm", u - 1.6, u + 1.6, inside0 + 1.6, inside0 + 2.2, 0, 4.5, CHROME, Enum.Material.Metal)
		end
		box("WeightRack", x1 - 14, x1 - 4, inside0 + 2, inside0 + 4, 0, 4.5, DARK, Enum.Material.Metal)
		for k = 0, 1 do
			shelf(x0 + 10 + k * 10, inside0 + 12, inside1 - 2, 6, k + 2)
		end
		box("Mat", x1 - 16, x1 - 3, inside0 + 10, inside1 - 2, 0, 0.3, Color3.fromRGB(60, 120, 200), Enum.Material.Fabric)
		box("Backboard", x1 - 12, x1 - 6, depth - 1.6, depth - 1.2, 11, 15, WHITE)
		MapKit.part(model, {
			Name = "Hoop",
			Shape = Enum.PartType.Cylinder,
			Size = V(0.3, 2.6, 2.6),
			CFrame = CFrame.new(at(x1 - 9, depth - 3, 11)) * CFrame.Angles(0, 0, math.rad(90)),
			Color = Color3.fromRGB(240, 110, 30),
			Material = Enum.Material.Metal,
		})
		ball("Basketball", x1 - 5, inside0 + 9, 0.9, 1.8, Color3.fromRGB(240, 120, 40))
	elseif kind == "department" then
		-- A big store: perfume counters up front, clothes on one side,
		-- shelves on the other
		box("PerfumeCounter", mid - 14, mid - 6, inside0 + 1, inside0 + 4, 0, 3.8, Color3.fromRGB(240, 235, 230))
		box("PerfumeCounter", mid + 6, mid + 14, inside0 + 1, inside0 + 4, 0, 3.8, Color3.fromRGB(240, 235, 230))
		box("PerfumeGlass", mid - 14, mid - 6, inside0 + 1, inside0 + 4, 3.8, 5, GLASS, Enum.Material.Glass, { Transparency = 0.6 })
		box("PerfumeGlass", mid + 6, mid + 14, inside0 + 1, inside0 + 4, 3.8, 5, GLASS, Enum.Material.Glass, { Transparency = 0.6 })
		local index = 0
		for d = inside0 + 9, inside1 - 3, 7 do
			for u = x0 + 8 + (if (d // 7) % 2 == 0 then 0 else 4), mid - 8, 10 do
				index += 1
				rack(u, d, index)
			end
		end
		for u = mid + 8, x1 - 6, 8 do
			index += 1
			shelf(u, inside0 + 9, inside1, 7, index)
		end
		for k = 0, 1 do
			mannequin(x0 + 6 + k * 4, 2.5, k + 2)
			mannequin(x1 - 6 - k * 4, 2.5, k + 4)
		end
	end
end

---------------------------------------------------------------- The map

function Mall.build(parent: Instance)
	local pickups: { Vector3 } = {}
	local spawns: { Vector3 } = {}

	------------------------------------------------ Shell: floor, walls, roof
	MapKit.part(parent, {
		Name = "Floor",
		Size = V(HALF_X * 2 + 4, 1, HALF_Z * 2 + 4),
		Position = V(0, FLOOR_Y - 0.5, 0),
		Color = FLOOR,
		Material = Enum.Material.Marble,
	})
	-- A darker stripe down the main hall
	span(parent, "HallStripe", V(-HALF_X, FLOOR_Y, -4.5), V(SHOPS_X1, FLOOR_Y + 0.05, 4.5), Color3.fromRGB(165, 172, 190), Enum.Material.Marble)
	MapKit.walls(parent, HALF_X, HALF_Z, ROOF_Y - FLOOR_Y + 2, NAVY)

	-- Roof: solid over the stores, glass over the main hall, the entrance
	-- hall and the food court, so daylight comes in
	local roofColor = Color3.fromRGB(210, 205, 198)
	local function roof(x0: number, z0: number, x1: number, z1: number, glass: boolean)
		span(parent, if glass then "Skylight" else "Roof", V(x0, ROOF_Y, z0), V(x1, ROOF_Y + 1, z1), if glass then GLASS else roofColor, if glass then Enum.Material.Glass else Enum.Material.Concrete, if glass then { Transparency = 0.65, CastShadow = false } else nil)
	end
	roof(SHOPS_X0, HALL_Z, SHOPS_X1, HALF_Z, false)
	roof(SHOPS_X0, -HALF_Z, SHOPS_X1, -HALL_Z, false)
	roof(SHOPS_X0, -HALL_Z, SHOPS_X1, HALL_Z, true)
	roof(-HALF_X, 20, SHOPS_X0, HALF_Z, false)
	roof(-HALF_X, -HALF_Z, SHOPS_X0, -20, false)
	roof(-HALF_X, -20, SHOPS_X0, 20, true)
	roof(SHOPS_X1, -HALF_Z, COURT_X0, HALF_Z, false)
	roof(COURT_X1, -HALF_Z, HALF_X, HALF_Z, false)
	roof(COURT_X0, COURT_Z, COURT_X1, HALF_Z, false)
	roof(COURT_X0, -HALF_Z, COURT_X1, -COURT_Z, false)
	roof(COURT_X0, -COURT_Z, COURT_X1, COURT_Z, true)
	for x = SHOPS_X0 + 10, SHOPS_X1 - 10, 20 do
		span(parent, "RoofBeam", V(x - 0.6, ROOF_Y - 1.2, -HALL_Z), V(x + 0.6, ROOF_Y, HALL_Z), CHROME, Enum.Material.Metal)
	end
	for z = -COURT_Z + 13, COURT_Z - 13, 18 do
		span(parent, "RoofBeam", V(COURT_X0, ROOF_Y - 1.2, z - 0.6), V(COURT_X1, ROOF_Y, z + 0.6), CHROME, Enum.Material.Metal)
	end

	------------------------------------------------ Upper floor
	local slabColor = Color3.fromRGB(200, 205, 216)
	local function slab(x0: number, z0: number, x1: number, z1: number)
		span(parent, "UpperFloor", V(x0, CEILING, z0), V(x1, UP_Y, z1), slabColor, Enum.Material.Marble)
	end
	slab(SHOPS_X0, HALL_Z, SHOPS_X1, HALF_Z) -- over the north stores
	slab(SHOPS_X0, -HALF_Z, SHOPS_X1, -HALL_Z) -- over the south stores
	slab(SHOPS_X0, VOID_Z, SHOPS_X1, HALL_Z) -- north walkway
	slab(SHOPS_X0, -HALL_Z, SHOPS_X1, -VOID_Z) -- south walkway
	slab(SHOPS_X0, -VOID_Z, VOID_X0, VOID_Z) -- west end of the atrium
	slab(VOID_X1, -VOID_Z, SHOPS_X1, VOID_Z) -- east end of the atrium
	slab(-56, -VOID_Z, -44, VOID_Z) -- west bridge
	slab(4, -VOID_Z, 16, VOID_Z) -- east bridge
	slab(MEZZ_X, -BACK_Z, SHOPS_X0, BACK_Z) -- balcony over the entrance hall
	slab(SHOPS_X1, -HALF_Z, COURT_X0, HALF_Z) -- food court: west balcony
	slab(COURT_X1, -HALF_Z, HALF_X, HALF_Z) -- east balcony
	slab(COURT_X0, COURT_Z, COURT_X1, HALF_Z) -- north balcony
	slab(COURT_X0, -HALF_Z, COURT_X1, -COURT_Z) -- south balcony

	------------------------------------------------ Main hall
	-- Columns under the edges of the atrium
	for x = VOID_X0, VOID_X1, 20 do
		column(parent, x, VOID_Z, FLOOR_Y, CEILING)
		column(parent, x, -VOID_Z, FLOOR_Y, CEILING)
	end
	-- Escalators up to the two bridges
	escalator(parent, -96, -56, -4, 4)
	escalator(parent, 56, 16, -4, 4)
	-- Railings around the atrium (gaps where the escalators arrive)
	for _, side in { -1, 1 } do
		local z = VOID_Z * side
		railX(parent, VOID_X0, -56, z, UP_Y)
		railX(parent, -44, 4, z, UP_Y)
		railX(parent, 16, VOID_X1, z, UP_Y)
	end
	railZ(parent, -VOID_Z, VOID_Z, VOID_X0, UP_Y)
	railZ(parent, -VOID_Z, VOID_Z, VOID_X1, UP_Y)
	railZ(parent, -VOID_Z, -4, -56, UP_Y)
	railZ(parent, 4, VOID_Z, -56, UP_Y)
	railZ(parent, -VOID_Z, VOID_Z, -44, UP_Y)
	railZ(parent, -VOID_Z, VOID_Z, 4, UP_Y)
	railZ(parent, -VOID_Z, -4, 16, UP_Y)
	railZ(parent, 4, VOID_Z, 16, UP_Y)
	-- Glowing strips under the walkways and lights in the shade beneath them
	for _, side in { -1, 1 } do
		span(parent, "GlowStrip", V(VOID_X0, CEILING - 0.3, VOID_Z * side - 0.3), V(VOID_X1, CEILING, VOID_Z * side + 0.3), Color3.fromRGB(255, 240, 210), Enum.Material.Neon, { CanCollide = false, CastShadow = false })
		for x = SHOPS_X0 + 20, SHOPS_X1 - 20, 40 do
			local lamp = span(parent, "HallLight", V(x - 3, CEILING - 0.3, side * 11 - 1.5), V(x + 3, CEILING, side * 11 + 1.5), WHITE, Enum.Material.Neon, { CanCollide = false, CastShadow = false })
			addLight(lamp, 30, 0.65)
		end
	end
	-- Kiosks, planters and benches to hide behind
	kiosk(parent, -110, 0, "Case Craze", Color3.fromRGB(60, 160, 220), pickups)
	kiosk(parent, -20, 0, "Pretzel Twist", Color3.fromRGB(200, 130, 60), pickups)
	kiosk(parent, 70, 0, "Shade Shack", Color3.fromRGB(240, 90, 80), pickups)
	planter(parent, -40, 0, FLOOR_Y, 6)
	planter(parent, 0, 0, FLOOR_Y, 6)
	for _, x in { -80, -40, 0, 40 } do
		bench(parent, x, 12.5, FLOOR_Y, true)
		if x ~= 0 then
			bench(parent, x, -12.5, FLOOR_Y, true) -- (not in front of Bargain Barn's doors)
		end
	end
	for _, x in { -80, 40 } do
		bench(parent, x, 13, UP_Y, true)
		bench(parent, x, -13, UP_Y, true)
	end
	-- A banner over the atrium
	local banner = span(parent, "Banner", V(-30, UP_Y + 8, -0.2), V(-10, UP_Y + 14, 0.2), Color3.fromRGB(230, 60, 50))
	MapKit.sign(banner, Enum.NormalId.Front, "FOOD FIGHT MALL")
	MapKit.sign(banner, Enum.NormalId.Back, "FOOD FIGHT MALL")
	for _, x in { -29, -11 } do
		span(parent, "BannerRope", V(x - 0.1, UP_Y + 14, -0.1), V(x + 0.1, ROOF_Y - 1.2, 0.1), DARK)
	end
	-- Sign over the way into the food court
	local courtSign = span(parent, "FoodCourtSign", V(78.6, CEILING - 5, -9), V(79.2, CEILING - 1, 9), Color3.fromRGB(250, 180, 40))
	MapKit.sign(courtSign, Enum.NormalId.Left, "FOOD COURT", DARK)
	addLight(courtSign, 14, 0.8, Color3.fromRGB(255, 210, 120))

	------------------------------------------------ Stores
	for _, info in STORES do
		buildStore(parent, info :: any, pickups, spawns)
	end

	------------------------------------------------ Service hallways (behind the stores)
	for _, side in { -1, 1 } do
		local zIn, zOut = BACK_Z * side, HALF_Z * side
		span(parent, "ServiceFloor", V(SHOPS_X0, FLOOR_Y, zIn), V(SHOPS_X1, FLOOR_Y + 0.08, zOut), CONCRETE, Enum.Material.Concrete)
		span(parent, "ServiceWall", V(SHOPS_X0, FLOOR_Y, zOut - side * 0.15), V(SHOPS_X1, CEILING, zOut), SERVICE_GRAY, Enum.Material.Concrete)
		local mid = (zIn + zOut) / 2
		-- Dim, cold strip lights: it's a back corridor, not the shop floor
		for x = SHOPS_X0 + 20, SHOPS_X1 - 10, 40 do
			local strip = span(parent, "ServiceLight", V(x - 6, CEILING - 0.3, mid - 0.4), V(x + 6, CEILING, mid + 0.4), Color3.fromRGB(215, 230, 255), Enum.Material.Neon, { CanCollide = false, CastShadow = false })
			addLight(strip, 24, 0.5, Color3.fromRGB(200, 220, 255))
		end
		-- Crates and dumpsters along the outer wall
		local outer = zOut - side * 4.5
		for i, x in { -110, -88, -60, -24, 2, 30, 66 } do
			if i % 3 == 0 then
				span(parent, "Dumpster", V(x - 4, FLOOR_Y, outer - 2.5), V(x + 4, FLOOR_Y + 5, outer + 2.5), Color3.fromRGB(50, 110, 70), Enum.Material.Metal)
			else
				crates(parent, x, outer, FLOOR_Y, i % 2 == 0)
			end
		end
		local staff = span(parent, "StaffSign", V(SHOPS_X0 + 0.2, CEILING - 2.6, mid - 3.5), V(SHOPS_X0 + 0.6, CEILING - 0.4, mid + 3.5), DARK)
		MapKit.sign(staff, Enum.NormalId.Left, "STAFF ONLY", Color3.fromRGB(255, 220, 120))
		table.insert(spawns, V(-100, FLOOR_Y, mid))
		table.insert(spawns, V(50, FLOOR_Y, mid))
	end

	------------------------------------------------ Entrance hall (west end)
	-- Front doors
	for _, z in { -6, 6 } do
		span(parent, "Door", V(-HALF_X + 0.1, FLOOR_Y, z - 5.8), V(-HALF_X + 0.6, FLOOR_Y + 12, z + 5.8), GLASS, Enum.Material.Glass, { Transparency = 0.35 })
	end
	span(parent, "DoorFrame", V(-HALF_X + 0.1, FLOOR_Y + 12, -12.5), V(-HALF_X + 0.8, FLOOR_Y + 13, 12.5), DARK, Enum.Material.Metal)
	for _, z in { -12, 0, 12 } do
		span(parent, "DoorFrame", V(-HALF_X + 0.1, FLOOR_Y, z - 0.5), V(-HALF_X + 0.8, FLOOR_Y + 12, z + 0.5), DARK, Enum.Material.Metal)
	end
	local mallSign = span(parent, "MallSign", V(-HALF_X + 0.1, FLOOR_Y + 26, -20), V(-HALF_X + 0.8, FLOOR_Y + 33, 20), Color3.fromRGB(230, 60, 50))
	MapKit.sign(mallSign, Enum.NormalId.Right, "FOOD FIGHT MALL")
	addLight(mallSign, 20, 1, Color3.fromRGB(255, 200, 180))
	-- Fountain
	local fx = -148
	MapKit.cylinder(parent, "FountainRing", 2.5, 20, V(fx, FLOOR_Y, 0), Color3.fromRGB(225, 220, 210), Enum.Material.Marble)
	MapKit.cylinder(parent, "FountainWater", 0.2, 18, V(fx, FLOOR_Y + 2.5, 0), Color3.fromRGB(90, 180, 240), Enum.Material.Glass).Transparency = 0.3
	MapKit.cylinder(parent, "FountainPillar", 6, 3, V(fx, FLOOR_Y + 2.5, 0), Color3.fromRGB(225, 220, 210), Enum.Material.Marble)
	local bowl = MapKit.cylinder(parent, "FountainBowl", 1, 7, V(fx, FLOOR_Y + 8.5, 0), Color3.fromRGB(225, 220, 210), Enum.Material.Marble)
	local spray = Instance.new("ParticleEmitter")
	spray.Color = ColorSequence.new(Color3.fromRGB(200, 235, 255))
	spray.Size = NumberSequence.new(0.5, 0.1)
	spray.Transparency = NumberSequence.new(0.3, 1)
	spray.Lifetime = NumberRange.new(0.8, 1.2)
	spray.Rate = 60
	spray.Speed = NumberRange.new(10, 14)
	spray.SpreadAngle = Vector2.new(18, 18)
	spray.Acceleration = V(0, -30, 0)
	spray.EmissionDirection = Enum.NormalId.Right -- the cylinder lies on its side, so "Right" is up
	spray.Parent = bowl
	for _, spot in { V(-160, 0, 26), V(-136, 0, 26), V(-160, 0, -26), V(-136, 0, -26) } do
		planter(parent, spot.X, spot.Z, FLOOR_Y, 5)
	end
	for _, z in { -14, 14 } do
		bench(parent, fx, z, FLOOR_Y, true)
	end
	-- Mall directory
	local directory = span(parent, "Directory", V(-126, FLOOR_Y, -10), V(-125, FLOOR_Y + 8, -4), DARK)
	MapKit.sign(directory, Enum.NormalId.Left, "MALL MAP", Color3.fromRGB(255, 220, 120))
	-- Stairs up to the balcony, which joins the upstairs walkways
	escalator(parent, -168, MEZZ_X, 40, 50, true)
	escalator(parent, -168, MEZZ_X, -50, -40, true)
	railZ(parent, -BACK_Z, -50, MEZZ_X, UP_Y)
	railZ(parent, -40, 40, MEZZ_X, UP_Y)
	railZ(parent, 50, BACK_Z, MEZZ_X, UP_Y)
	railX(parent, MEZZ_X, SHOPS_X0, BACK_Z, UP_Y)
	railX(parent, MEZZ_X, SHOPS_X0, -BACK_Z, UP_Y)
	for _, z in { -30, -10, 10, 30 } do
		column(parent, MEZZ_X + 1, z, FLOOR_Y, CEILING)
	end
	table.insert(spawns, V(-160, FLOOR_Y, 36))
	table.insert(spawns, V(-160, FLOOR_Y, -36))
	table.insert(spawns, V(-126, UP_Y, 0))
	table.insert(spawns, V(-110, UP_Y, 11))
	table.insert(spawns, V(70, UP_Y, -11))

	------------------------------------------------ Food court (east end)
	span(parent, "CourtFloor", V(SHOPS_X1, FLOOR_Y, -HALF_Z), V(HALF_X, FLOOR_Y + 0.05, HALF_Z), Color3.fromRGB(205, 210, 222), Enum.Material.Slate)
	MapKit.foodStall(parent, CFrame.lookAt(V(110, FLOOR_Y, 60), V(110, FLOOR_Y, 0)), "Slice Station", Color3.fromRGB(220, 60, 50))
	MapKit.foodStall(parent, CFrame.lookAt(V(142, FLOOR_Y, 60), V(142, FLOOR_Y, 0)), "Burger Bunker", Color3.fromRGB(150, 90, 50))
	MapKit.foodStall(parent, CFrame.lookAt(V(110, FLOOR_Y, -60), V(110, FLOOR_Y, 0)), "Taco Tornado", Color3.fromRGB(240, 160, 30))
	MapKit.foodStall(parent, CFrame.lookAt(V(142, FLOOR_Y, -60), V(142, FLOOR_Y, 0)), "Noodle Nook", Color3.fromRGB(230, 200, 60))
	MapKit.foodStall(parent, CFrame.lookAt(V(163, FLOOR_Y, 0), V(0, FLOOR_Y, 0)), "Donut Dome", Color3.fromRGB(240, 120, 180))
	-- Big planter in the middle
	MapKit.cylinder(parent, "Planter", 3.5, 18, V(126, FLOOR_Y, 0), Color3.fromRGB(185, 170, 150), Enum.Material.Brick)
	MapKit.cylinder(parent, "Grass", 0.2, 16, V(126, FLOOR_Y + 3.5, 0), Color3.fromRGB(80, 160, 60), Enum.Material.Grass)
	span(parent, "Trunk", V(124.5, FLOOR_Y + 3.5, -1.5), V(127.5, FLOOR_Y + 22, 1.5), Color3.fromRGB(110, 75, 45), Enum.Material.Wood)
	MapKit.part(parent, {
		Name = "Leaves",
		Shape = Enum.PartType.Ball,
		Size = V(16, 16, 16),
		Position = V(126, FLOOR_Y + 25, 0),
		Color = Color3.fromRGB(60, 140, 60),
		Material = Enum.Material.Grass,
	})
	-- Tables
	local tableSpots = {
		V(104, 0, -45), V(124, 0, -45), V(144, 0, -45),
		V(104, 0, -16), V(144, 0, -16),
		V(104, 0, 16), V(144, 0, 16),
		V(104, 0, 45), V(124, 0, 45), V(144, 0, 45),
	}
	for i, spot in tableSpots do
		local top = MapKit.diningTable(parent, V(spot.X, FLOOR_Y, spot.Z))
		if i % 2 == 1 then
			table.insert(pickups, top.Position + V(0, 0.25, 0))
		end
	end
	for _, spot in { V(110, 0, 60), V(140, 0, 60), V(110, 0, -60), V(140, 0, -60) } do
		MapKit.diningTable(parent, V(spot.X, UP_Y, spot.Z))
	end
	-- Stairs up to the east balcony, and the balcony railings
	escalator(parent, 116, COURT_X1, 28, 38, true)
	escalator(parent, 116, COURT_X1, -38, -28, true)
	railZ(parent, -COURT_Z, COURT_Z, COURT_X0, UP_Y)
	railZ(parent, -COURT_Z, -38, COURT_X1, UP_Y)
	railZ(parent, -28, 28, COURT_X1, UP_Y)
	railZ(parent, 38, COURT_Z, COURT_X1, UP_Y)
	railX(parent, COURT_X0, COURT_X1, COURT_Z, UP_Y)
	railX(parent, COURT_X0, COURT_X1, -COURT_Z, UP_Y)
	for _, z in { -COURT_Z, -45, -20, 20, 45, COURT_Z } do
		column(parent, COURT_X0 + 1, z, FLOOR_Y, CEILING)
		column(parent, COURT_X1 - 1, z, FLOOR_Y, CEILING) -- (none where the stairs come up)
	end
	column(parent, COURT_X0 + 1, 0, FLOOR_Y, CEILING)
	column(parent, 126, COURT_Z, FLOOR_Y, CEILING)
	column(parent, 126, -COURT_Z, FLOOR_Y, CEILING)
	table.insert(spawns, V(112, FLOOR_Y, 0))
	table.insert(spawns, V(87, FLOOR_Y, 40))
	table.insert(spawns, V(87, FLOOR_Y, -40))
	table.insert(spawns, V(163, UP_Y, 50))
	table.insert(spawns, V(163, UP_Y, -50))
	table.insert(spawns, V(125, UP_Y, 60))

	-- Not every counter gets a soda: every other one is plenty
	local sodas: { Vector3 } = {}
	for i, spot in pickups do
		if i % 2 == 1 then
			table.insert(sodas, spot)
		end
	end

	return {
		Spawns = spawns,
		Pickups = sodas,
	}
end

return Mall
