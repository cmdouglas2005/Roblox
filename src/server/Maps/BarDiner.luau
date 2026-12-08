-- Bar & Diner: a huge two-floor diner with a soda bar, sized for ~25
-- players. A big open hall under a glass roof, with balconies all the way
-- around upstairs, two bridges across, and four staircases.
-- (Built by Ropilot in Studio, then moved into the code.)
--
-- Ground floor, seen from above (+Z, north, is up):
--
--      X: -130          -45                 45               130
--   Z: 100 +-------------+---------------------+----------------+
--          |  KITCHEN    |  milkshake counter  |  back storage  |
--       70 +--door--win--+---------------------+----------------+
--          | diner       |                     |      S2 stairs |
--          | counter     |   =====bridge=====  |   pool tables  |
--          | booths      |                     |   arcade wall  |
--        0 | S3 stairs   |    ISLAND SODA BAR  |   S4 stairs    |
--          |             |                     |                |
--          | S1 stairs   |   =====bridge=====  |                |
--      -70 +-------------+---------------------+----------------+
--          | booths      |       STAGE         |  pool tables   |
--     -100 +-------------+---------------------+----------------+
--
-- Upstairs: 30-stud balconies on all four sides (booths, pool tables,
-- arcade games, crates) joined by the two bridges.
--
-- Furniture (booths, stools, pool tables, jukeboxes, arcade games, stoves,
-- fridges) are models made in Blender, copied from ServerStorage.BarDinerProps.
-- Soda machines and planters come from ServerStorage.FoodCourtProps. Those
-- folders live only in the place file (Rojo never touches ServerStorage), so
-- save the place after changing them (Ctrl+S). A missing prop is skipped.

local ServerStorage = game:GetService("ServerStorage")

local MapKit = require(script.Parent.MapKit)

local V = Vector3.new

local FLOOR_Y = MapKit.FLOOR_Y -- top of the ground floor
local UP_Y = FLOOR_Y + 18 -- top of the balconies
local CEILING = UP_Y - 1 -- bottom of the balconies
local ROOF_Y = UP_Y + 18 -- the roof
local HALF_X = 130
local HALF_Z = 100
local BAL = 30 -- balcony depth
local IN_X = HALF_X - BAL -- open hall: X from -100 to 100
local IN_Z = HALF_Z - BAL -- and Z from -70 to 70
local DINER_X = -45 -- diner is west of this, pool hall east of -DINER_X
local BRIDGE_Z0, BRIDGE_Z1 = 34, 42 -- the two bridges: Z 34..42 and -42..-34

-- Colors
local BRICK = Color3.fromRGB(58, 68, 100) -- navy walls (the clean arena palette, see Graphics)
local WAINSCOT = Color3.fromRGB(38, 42, 60)
local WOOD = Color3.fromRGB(250, 190, 55) -- stairs: bright yellow, like the cover blocks
local DARK_WOOD = Color3.fromRGB(42, 48, 72) -- dark navy structure (columns, railings, counters)
local PLANK = Color3.fromRGB(192, 197, 210) -- light grey floors and balconies
local CREAM = Color3.fromRGB(245, 238, 222)
local TILE_DARK = Color3.fromRGB(35, 35, 40)
local CHROME = Color3.fromRGB(210, 215, 222)
local STEEL = Color3.fromRGB(175, 180, 188)
local CARPET = Color3.fromRGB(78, 24, 34)
local MINT = Color3.fromRGB(120, 215, 205)
local DINER_RED = Color3.fromRGB(205, 40, 50)
local NEON_PINK = Color3.fromRGB(255, 80, 170)
local NEON_BLUE = Color3.fromRGB(60, 200, 255)
local NEON_ORANGE = Color3.fromRGB(255, 160, 40)
local GLASS = Color3.fromRGB(190, 225, 240)
local CRATE = Color3.fromRGB(248, 182, 50)
local SYRUPS = {
	Color3.fromRGB(230, 50, 60), -- cherry
	Color3.fromRGB(250, 170, 40), -- orange
	Color3.fromRGB(120, 210, 80), -- lime
	Color3.fromRGB(140, 70, 200), -- grape
	Color3.fromRGB(80, 160, 240), -- blue raspberry
	Color3.fromRGB(250, 220, 90), -- banana
	Color3.fromRGB(120, 70, 40), -- cola
}

local BarDiner = {
	Name = "Bar & Diner",
	Description = "Huge 2-floor diner: soda bar, pool hall, kitchen, balconies",
	Image = "rbxassetid://131726406862154", -- vote menu picture (a screenshot of the map)
	Fighters = 16, -- bots fill the match up to this many (the map fits ~25 players)
	Lighting = {
		Ambient = Color3.fromRGB(165, 168, 184), -- a bit brighter under the balconies
	},
}

---------------------------------------------------------------- Helpers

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

local function addLight(part: BasePart, range: number, brightness: number, color: Color3?)
	local light = Instance.new("PointLight")
	light.Range = range
	light.Brightness = brightness
	light.Color = color or Color3.fromRGB(255, 248, 238)
	light.Shadows = false
	light.Parent = part
end

-- Folders keep the Explorer tidy
local function folder(parent: Instance, name: string): Folder
	local f = Instance.new("Folder")
	f.Name = name
	f.Parent = parent
	return f
end

-- A copy of a Blender prop, standing on "position", its front turned
-- toward "facing" (degrees: 0 = +Z, 90 = +X, 180 = -Z, -90 = -X)
local function prop(parent: Instance, name: string, position: Vector3, facing: number?): Model?
	local templates = ServerStorage:FindFirstChild("BarDinerProps")
	local template = templates and templates:FindFirstChild(name)
	local turn = facing or 0
	if not template then
		-- Food Court props' pivots look toward their front (bar props' don't)
		local foodCourt = ServerStorage:FindFirstChild("FoodCourtProps")
		template = foodCourt and foodCourt:FindFirstChild(name)
		turn += 180
	end
	if not template or not template:IsA("Model") then
		return nil
	end
	local copy = template:Clone()
	for _, descendant in copy:GetDescendants() do
		if descendant:IsA("BasePart") then
			descendant.Anchored = true
		end
	end
	copy:PivotTo(CFrame.new(position) * CFrame.Angles(0, math.rad(turn), 0))
	copy.Parent = parent
	return copy
end

-- Wooden half-wall railing along X or Z on a floor at y (good cover upstairs)
local function railX(parent: Instance, x0: number, x1: number, z: number, y: number)
	span(parent, "Railing", V(x0, y, z - 0.35), V(x1, y + 2.9, z + 0.35), DARK_WOOD, Enum.Material.Wood)
	span(parent, "RailTop", V(x0, y + 2.9, z - 0.5), V(x1, y + 3.3, z + 0.5), CHROME, Enum.Material.Metal)
end
local function railZ(parent: Instance, z0: number, z1: number, x: number, y: number)
	span(parent, "Railing", V(x - 0.35, y, z0), V(x + 0.35, y + 2.9, z1), DARK_WOOD, Enum.Material.Wood)
	span(parent, "RailTop", V(x - 0.5, y + 2.9, z0), V(x + 0.5, y + 3.3, z1), CHROME, Enum.Material.Metal)
end
-- Railing from a to b along one axis, leaving the gaps open ({ {from, to}, ... })
local function railWithGaps(parent: Instance, alongX: boolean, a: number, b: number, fixed: number, y: number, gaps: { { number } })
	local cursor = a
	table.sort(gaps, function(g1, g2)
		return g1[1] < g2[1]
	end)
	for _, gap in gaps do
		if gap[1] > cursor then
			if alongX then
				railX(parent, cursor, gap[1], fixed, y)
			else
				railZ(parent, cursor, gap[1], fixed, y)
			end
		end
		cursor = math.max(cursor, gap[2])
	end
	if cursor < b then
		if alongX then
			railX(parent, cursor, b, fixed, y)
		else
			railZ(parent, cursor, b, fixed, y)
		end
	end
end

local function column(parent: Instance, x: number, z: number)
	span(parent, "Column", V(x - 1.25, FLOOR_Y, z - 1.25), V(x + 1.25, CEILING, z + 1.25), DARK_WOOD, Enum.Material.Wood)
	span(parent, "ColumnBand", V(x - 1.4, FLOOR_Y + 3.6, z - 1.4), V(x + 1.4, FLOOR_Y + 4.1, z + 1.4), CHROME, Enum.Material.Metal)
end

-- Stairs from (x0, z0) on the ground floor up to (x1, z1) on a balcony.
-- They run along X or along Z (one of the pairs is equal); width across.
local function stairs(parent: Instance, from: Vector3, to: Vector3, width: number)
	local rise = UP_Y - FLOOR_Y
	local flat = V(to.X - from.X, 0, to.Z - from.Z)
	local length = flat.Magnitude
	local center = V((from.X + to.X) / 2, (FLOOR_Y + UP_Y) / 2, (from.Z + to.Z) / 2)
	local facing = CFrame.lookAt(center, center + flat.Unit)
	MapKit.ramp(parent, V(width, rise, length), facing, WOOD, Enum.Material.WoodPlanks)
	-- Treads drawn on the slope so it reads as stairs (you walk on the ramp)
	local slope = math.atan2(rise, length)
	local slant = math.sqrt(length * length + rise * rise)
	local surface = facing * CFrame.Angles(slope, 0, 0)
	local steps = 18
	for i = 1, steps - 1 do
		local along = -slant / 2 + slant * i / steps
		MapKit.part(parent, {
			Name = "Tread",
			Size = V(width, 0.12, 0.35),
			CFrame = surface * CFrame.new(0, 0.02, -along),
			Color = CHROME,
			Material = Enum.Material.Metal,
			CanCollide = false,
			CanQuery = false,
			CastShadow = false,
		})
	end
	for _, side in { -1, 1 } do
		local edge = facing * CFrame.new(side * (width / 2 + 0.3), 0, 0)
		MapKit.ramp(parent, V(0.6, rise, length), edge, DARK_WOOD, Enum.Material.Wood)
		MapKit.part(parent, {
			Name = "Handrail",
			Size = V(0.5, 0.5, slant),
			CFrame = edge * CFrame.Angles(slope, 0, 0) * CFrame.new(0, 3, 0),
			Color = CHROME,
			Material = Enum.Material.Metal,
		})
	end
end

-- A stack of wooden crates (cover). high = a taller stack
local function crates(parent: Instance, x: number, z: number, y: number, high: boolean)
	local model = Instance.new("Model")
	model.Name = "Crates"
	model.Parent = parent
	span(model, "Crate", V(x - 2, y, z - 2), V(x + 2, y + 4, z + 2), CRATE, Enum.Material.WoodPlanks)
	span(model, "Crate", V(x + 2.05, y, z - 1.5), V(x + 5, y + 3, z + 1.5), CRATE:Lerp(DARK_WOOD, 0.3), Enum.Material.WoodPlanks)
	if high then
		span(model, "Crate", V(x - 1.5, y + 4, z - 1.5), V(x + 1.5, y + 7, z + 1.5), CRATE:Lerp(DARK_WOOD, 0.15), Enum.Material.WoodPlanks)
	end
end

-- A tall round table with two bar stools
local function highTop(parent: Instance, x: number, z: number)
	local model = Instance.new("Model")
	model.Name = "HighTop"
	model.Parent = parent
	MapKit.cylinder(model, "Foot", 0.2, 2.4, V(x, FLOOR_Y, z), CHROME, Enum.Material.Metal)
	MapKit.cylinder(model, "Pole", 3.6, 0.4, V(x, FLOOR_Y, z), CHROME, Enum.Material.Metal)
	MapKit.cylinder(model, "Top", 0.3, 4, V(x, FLOOR_Y + 3.6, z), MINT, Enum.Material.SmoothPlastic)
	prop(model, "BarStool", V(x + 2.8, FLOOR_Y, z), 0)
	prop(model, "BarStool", V(x - 2.8, FLOOR_Y, z), 0)
end

-- A painted sign on a thin board facing one way
local function signBoard(parent: Instance, a: Vector3, b: Vector3, face: Enum.NormalId, text: string, board: Color3, textColor: Color3, neon: boolean?)
	local part = span(parent, "Sign", a, b, board, if neon then Enum.Material.Neon else Enum.Material.SmoothPlastic, { CastShadow = false })
	local label = MapKit.sign(part, face, text, textColor)
	local gui = label.Parent :: SurfaceGui
	gui.PixelsPerStud = 20
	return part
end

---------------------------------------------------------------- Build

function BarDiner.build(parent: Instance)
	local pickups: { Vector3 } = {}
	local spawns: { Vector3 } = {}

	local shell = folder(parent, "Shell")
	local upper = folder(parent, "Upstairs")
	local diner = folder(parent, "Diner")
	local kitchen = folder(parent, "Kitchen")
	local bar = folder(parent, "SodaBar")
	local pool = folder(parent, "PoolHall")
	local lights = folder(parent, "Lights")

	------------------------------------------------ Floors, walls, roof
	span(shell, "DinerFloor", V(-HALF_X - 2, FLOOR_Y - 1, -HALF_Z - 2), V(DINER_X, FLOOR_Y, HALF_Z + 2), CREAM, Enum.Material.Marble)
	span(shell, "BarFloor", V(DINER_X, FLOOR_Y - 1, -HALF_Z - 2), V(-DINER_X, FLOOR_Y, HALF_Z + 2), PLANK, Enum.Material.WoodPlanks)
	span(shell, "PoolFloor", V(-DINER_X, FLOOR_Y - 1, -HALF_Z - 2), V(HALF_X + 2, FLOOR_Y, HALF_Z + 2), CARPET, Enum.Material.Fabric)

	-- Black and white diner tiles
	local tiles = folder(diner, "Tiles")
	local tile = 8.5
	for ix = 0, math.floor((DINER_X + HALF_X) / tile) - 1 do
		for iz = 0, math.floor(HALF_Z * 2 / tile) - 1 do
			if (ix + iz) % 2 == 0 then
				local x0 = -HALF_X + ix * tile
				local z0 = -HALF_Z + iz * tile
				span(tiles, "Tile", V(x0, FLOOR_Y, z0), V(x0 + tile, FLOOR_Y + 0.08, z0 + tile), TILE_DARK, Enum.Material.Marble, { CanCollide = false, CanQuery = false, CastShadow = false })
			end
		end
	end

	MapKit.walls(shell, HALF_X, HALF_Z, ROOF_Y - FLOOR_Y + 2, BRICK)
	for _, wall in shell:GetChildren() do
		if wall.Name == "Wall" then
			(wall :: BasePart).Material = Enum.Material.Brick
		end
	end
	-- Dark wood paneling along the bottom of the walls, both floors
	for _, y in { FLOOR_Y, UP_Y } do
		span(shell, "Wainscot", V(-HALF_X, y, -HALF_Z), V(HALF_X, y + 4, -HALF_Z + 0.3), WAINSCOT, Enum.Material.Wood)
		span(shell, "Wainscot", V(-HALF_X, y, HALF_Z - 0.3), V(HALF_X, y + 4, HALF_Z), WAINSCOT, Enum.Material.Wood)
		span(shell, "Wainscot", V(-HALF_X, y, -HALF_Z), V(-HALF_X + 0.3, y + 4, HALF_Z), WAINSCOT, Enum.Material.Wood)
		span(shell, "Wainscot", V(HALF_X - 0.3, y, -HALF_Z), V(HALF_X, y + 4, HALF_Z), WAINSCOT, Enum.Material.Wood)
	end

	-- Roof: wood over the balconies, glass over the open hall
	span(shell, "Roof", V(-HALF_X, ROOF_Y, IN_Z), V(HALF_X, ROOF_Y + 1, HALF_Z), DARK_WOOD, Enum.Material.Wood)
	span(shell, "Roof", V(-HALF_X, ROOF_Y, -HALF_Z), V(HALF_X, ROOF_Y + 1, -IN_Z), DARK_WOOD, Enum.Material.Wood)
	span(shell, "Roof", V(-HALF_X, ROOF_Y, -IN_Z), V(-IN_X, ROOF_Y + 1, IN_Z), DARK_WOOD, Enum.Material.Wood)
	span(shell, "Roof", V(IN_X, ROOF_Y, -IN_Z), V(HALF_X, ROOF_Y + 1, IN_Z), DARK_WOOD, Enum.Material.Wood)
	span(shell, "Skylight", V(-IN_X, ROOF_Y, -IN_Z), V(IN_X, ROOF_Y + 1, IN_Z), GLASS, Enum.Material.Glass, { Transparency = 0.7, CastShadow = false })
	-- Roof beams with hanging lamps
	for x = -87.5, 87.5, 25 do
		span(shell, "RoofBeam", V(x - 0.75, ROOF_Y - 1.5, -IN_Z), V(x + 0.75, ROOF_Y, IN_Z), DARK_WOOD, Enum.Material.Wood)
		for _, z in { -55, 0, 55 } do
			local lampY = FLOOR_Y + 24
			span(lights, "Cord", V(x - 0.1, lampY + 1, z - 0.1), V(x + 0.1, ROOF_Y - 1.5, z + 0.1), TILE_DARK, Enum.Material.SmoothPlastic, { CanCollide = false, CastShadow = false })
			local shade = MapKit.part(lights, {
				Name = "Lamp",
				Shape = Enum.PartType.Cylinder,
				Size = V(1.2, 3.4, 3.4),
				CFrame = CFrame.new(x, lampY + 0.6, z) * CFrame.Angles(0, 0, math.rad(90)),
				Color = Color3.fromRGB(255, 210, 140),
				Material = Enum.Material.Neon,
				CanCollide = false,
				CastShadow = false,
			})
			addLight(shade, 50, 0.5)
		end
	end

	------------------------------------------------ Balconies (upstairs)
	local slabColor = PLANK
	local function slab(x0: number, z0: number, x1: number, z1: number, name: string?)
		span(upper, name or "UpperFloor", V(x0, CEILING, z0), V(x1, UP_Y, z1), slabColor, Enum.Material.WoodPlanks)
	end
	slab(-HALF_X, IN_Z, HALF_X, HALF_Z) -- north balcony
	slab(-HALF_X, -HALF_Z, HALF_X, -IN_Z) -- south balcony
	slab(-HALF_X, -IN_Z, -IN_X, IN_Z) -- west balcony
	slab(IN_X, -IN_Z, HALF_X, IN_Z) -- east balcony
	slab(-IN_X, BRIDGE_Z0, IN_X, BRIDGE_Z1, "Bridge") -- north bridge
	slab(-IN_X, -BRIDGE_Z1, IN_X, -BRIDGE_Z0, "Bridge") -- south bridge

	-- Stairs (each leaves a gap in the railing where it arrives)
	stairs(shell, V(-57, 0, -36), V(-57, 0, -IN_Z), 10) -- S1: diner, up to the south balcony
	stairs(shell, V(57, 0, 36), V(57, 0, IN_Z), 10) -- S2: pool hall, up to the north balcony
	stairs(shell, V(-66, 0, 27), V(-IN_X, 0, 27), 10) -- S3: diner, up to the west balcony
	stairs(shell, V(66, 0, -27), V(IN_X, 0, -27), 10) -- S4: pool hall, up to the east balcony

	-- Railings around the open hall and along the bridges
	railWithGaps(upper, true, -IN_X, IN_X, -IN_Z - 0.4, UP_Y, { { -62, -52 } })
	railWithGaps(upper, true, -IN_X, IN_X, IN_Z + 0.4, UP_Y, { { 52, 62 } })
	railWithGaps(upper, false, -IN_Z, IN_Z, -IN_X - 0.4, UP_Y, { { 22, BRIDGE_Z1 }, { -BRIDGE_Z1, -BRIDGE_Z0 } })
	railWithGaps(upper, false, -IN_Z, IN_Z, IN_X + 0.4, UP_Y, { { -BRIDGE_Z1, -22 }, { BRIDGE_Z0, BRIDGE_Z1 } })
	for _, z in { BRIDGE_Z0, BRIDGE_Z1, -BRIDGE_Z0, -BRIDGE_Z1 } do
		local inward = if math.abs(z) == BRIDGE_Z0 then 1 else -1
		railX(upper, -IN_X, IN_X, z + inward * math.sign(z) * 0.4, UP_Y)
	end
	-- Low crate cover on the bridges, alternating sides
	for i, x in { -70, -35, 0, 35, 70 } do
		local side = if i % 2 == 0 then 1 else -1
		for _, sign in { 1, -1 } do
			local zMid = sign * (BRIDGE_Z0 + BRIDGE_Z1) / 2 + side * 2.2 -- against a railing, leaving the middle clear
			span(upper, "BridgeCrate", V(x - 2, UP_Y, zMid - 0.8), V(x + 2, UP_Y + 3, zMid + 0.8), CRATE, Enum.Material.WoodPlanks)
		end
	end

	-- Columns under the balcony edges and the bridges
	for x = -IN_X, IN_X, 25 do
		if x < -64 or x > -50 then
			column(shell, x, -IN_Z)
		end
		if x < 50 or x > 64 then
			column(shell, x, IN_Z)
		end
	end
	for z = -50, 50, 20 do
		if z < 20 or z > 34 then
			column(shell, -IN_X, z)
		end
		if z > -20 or z < -34 then
			column(shell, IN_X, z)
		end
	end
	for _, x in { -75, -25, 25, 75 } do
		column(shell, x, (BRIDGE_Z0 + BRIDGE_Z1) / 2)
		column(shell, x, -(BRIDGE_Z0 + BRIDGE_Z1) / 2)
	end

	-- Lights under the balconies (it's darker there)
	for x = -115, 115, 23 do
		for _, z in { -85, 85 } do
			local light = span(lights, "CeilingLight", V(x - 1.5, CEILING - 0.3, z - 1.5), V(x + 1.5, CEILING, z + 1.5), Color3.fromRGB(255, 225, 170), Enum.Material.Neon, { CanCollide = false, CastShadow = false })
			addLight(light, 30, 0.5)
		end
	end
	for z = -46, 46, 23 do
		for _, x in { -115, 115 } do
			local light = span(lights, "CeilingLight", V(x - 1.5, CEILING - 0.3, z - 1.5), V(x + 1.5, CEILING, z + 1.5), Color3.fromRGB(255, 225, 170), Enum.Material.Neon, { CanCollide = false, CastShadow = false })
			addLight(light, 30, 0.5)
		end
	end

	------------------------------------------------ Kitchen (north-west, under the balcony)
	local KX0, KX1, KZ0 = -HALF_X, -70, IN_Z
	-- South wall: a door at the west end and a big serving window
	span(kitchen, "KitchenWall", V(-122, FLOOR_Y, KZ0 - 0.5), V(-110, CEILING, KZ0 + 0.5), CREAM, Enum.Material.Concrete)
	span(kitchen, "KitchenWall", V(-90, FLOOR_Y, KZ0 - 0.5), V(KX1, CEILING, KZ0 + 0.5), CREAM, Enum.Material.Concrete)
	span(kitchen, "KitchenWall", V(-110, FLOOR_Y, KZ0 - 0.5), V(-90, FLOOR_Y + 4, KZ0 + 0.5), CREAM, Enum.Material.Concrete)
	span(kitchen, "KitchenWall", V(-110, FLOOR_Y + 9, KZ0 - 0.5), V(-90, CEILING, KZ0 + 0.5), CREAM, Enum.Material.Concrete)
	span(kitchen, "KitchenWall", V(KX0, FLOOR_Y + 9, KZ0 - 0.5), V(-122, CEILING, KZ0 + 0.5), CREAM, Enum.Material.Concrete) -- over the door
	span(kitchen, "ServingShelf", V(-110, FLOOR_Y + 4, KZ0 - 1.2), V(-90, FLOOR_Y + 4.4, KZ0 + 1.2), STEEL, Enum.Material.Metal)
	-- East wall with a door
	span(kitchen, "KitchenWall", V(KX1 - 0.5, FLOOR_Y, KZ0), V(KX1 + 0.5, CEILING, 80), CREAM, Enum.Material.Concrete)
	span(kitchen, "KitchenWall", V(KX1 - 0.5, FLOOR_Y, 88), V(KX1 + 0.5, CEILING, HALF_Z), CREAM, Enum.Material.Concrete)
	span(kitchen, "KitchenWall", V(KX1 - 0.5, FLOOR_Y + 9, 80), V(KX1 + 0.5, CEILING, 88), CREAM, Enum.Material.Concrete)
	span(kitchen, "KitchenFloor", V(KX0, FLOOR_Y, KZ0 + 0.5), V(KX1 - 0.5, FLOOR_Y + 0.1, HALF_Z), Color3.fromRGB(165, 70, 55), Enum.Material.Slate, { CanCollide = false, CanQuery = false })
	for _, x in { -124, -117, -110 } do
		prop(kitchen, "Stove", V(x, FLOOR_Y, HALF_Z - 1.7), 180)
	end
	for _, x in { -96, -91, -86 } do
		prop(kitchen, "Fridge", V(x, FLOOR_Y, HALF_Z - 1.7), 180)
	end
	span(kitchen, "PrepIsland", V(-120, FLOOR_Y, 81), V(-100, FLOOR_Y + 3.6, 85), STEEL, Enum.Material.Metal)
	span(kitchen, "PrepIsland", V(-90, FLOOR_Y, 78), V(-78, FLOOR_Y + 3.6, 82), STEEL, Enum.Material.Metal)
	table.insert(pickups, V(-110, FLOOR_Y + 3.85, 83))
	table.insert(spawns, V(-112, FLOOR_Y, 92))
	signBoard(kitchen, V(-114, FLOOR_Y + 10, KZ0 - 0.7), V(-86, FLOOR_Y + 15, KZ0 - 0.5), Enum.NormalId.Front, "GREASY SPOON DINER", DINER_RED, Color3.new(1, 1, 1))

	------------------------------------------------ Diner (west)
	-- Long diner counter in front of the kitchen, stools on the hall side
	span(diner, "DinerCounter", V(-122, FLOOR_Y, 59), V(-74, FLOOR_Y + 3.4, 62), DINER_RED, Enum.Material.SmoothPlastic)
	span(diner, "CounterTop", V(-122.3, FLOOR_Y + 3.4, 58.6), V(-73.7, FLOOR_Y + 3.75, 62.4), MINT, Enum.Material.Marble)
	span(diner, "CounterTrim", V(-122.05, FLOOR_Y + 1, 58.9), V(-73.95, FLOOR_Y + 1.3, 59.05), CHROME, Enum.Material.Metal)
	for x = -119, -77, 4 do
		prop(diner, "BarStool", V(x, FLOOR_Y, 56.6), 0)
	end
	table.insert(pickups, V(-98, FLOOR_Y + 4, 60.5))

	-- Booths along the west wall (under the west balcony)
	for z = -62, 48, 11 do
		prop(diner, "Booth", V(-126.4, FLOOR_Y, z), 0)
	end
	-- Booths along the south wall
	for x = -122, -74, 12 do
		prop(diner, "Booth", V(x, FLOOR_Y, -95.4), 90)
	end
	-- Booths out on the floor
	for _, spot in { V(-86, 0, -52), V(-72, 0, -52), V(-86, 0, -18), V(-72, 0, -4), V(-86, 0, 8), V(-58, 0, -10), V(-58, 0, 10), V(-84, 0, 45), V(-66, 0, 45) } do
		prop(diner, "Booth", V(spot.X, FLOOR_Y, spot.Z), 90)
	end
	highTop(diner, -110, -78)
	highTop(diner, -90, -78)
	table.insert(pickups, V(-86, FLOOR_Y + 2.9, -18))
	for _, s in { V(-112, 0, -84), V(-78, 0, -80), V(-96, 0, -34), V(-70, 0, 16), V(-96, 0, 52), V(-48, 0, -60) } do
		table.insert(spawns, V(s.X, FLOOR_Y, s.Z))
	end

	------------------------------------------------ Island soda bar (middle)
	local BX, BZ = 24, 14 -- the counter ring's outer half sizes
	local counterY = FLOOR_Y + 3.6
	local function counter(a: Vector3, b: Vector3)
		span(bar, "BarCounter", V(a.X, FLOOR_Y, a.Z), V(b.X, counterY, b.Z), DARK_WOOD, Enum.Material.Wood)
		span(bar, "BarTop", V(a.X - 0.3, counterY, a.Z - 0.3), V(b.X + 0.3, counterY + 0.35, b.Z + 0.3), CREAM, Enum.Material.Marble)
	end
	counter(V(-BX, 0, BZ - 3), V(BX, 0, BZ)) -- north side
	counter(V(-BX, 0, -BZ), V(BX, 0, -BZ + 3)) -- south side
	counter(V(-BX, 0, -BZ + 3), V(-BX + 3, 0, -2.5)) -- west side, gap in the middle to walk in
	counter(V(-BX, 0, 2.5), V(-BX + 3, 0, BZ - 3))
	counter(V(BX - 3, 0, -BZ + 3), V(BX, 0, -2.5)) -- east side
	counter(V(BX - 3, 0, 2.5), V(BX, 0, BZ - 3))
	-- Bottle tower in the middle: shelves of colorful soda syrups
	span(bar, "BottleTower", V(-7, FLOOR_Y, -3), V(7, FLOOR_Y + 14, 3), DARK_WOOD, Enum.Material.Wood)
	local bottles = folder(bar, "Bottles")
	local count = 0
	for _, side in { -1, 1 } do
		for _, shelfY in { FLOOR_Y + 4.5, FLOOR_Y + 7.5, FLOOR_Y + 10.5 } do
			span(bar, "Shelf", V(-6.8, shelfY - 0.2, side * 3), V(6.8, shelfY, side * 4.2), CHROME, Enum.Material.Metal)
			for x = -6, 6, 1.1 do
				count += 1
				local height = 1.1 + (count % 3) * 0.25
				MapKit.cylinder(bottles, "Bottle", height, 0.65, V(x, shelfY, side * 3.6), SYRUPS[count % #SYRUPS + 1], Enum.Material.Glass)
			end
		end
	end
	for _, d in bottles:GetChildren() do
		local part = d :: BasePart
		part.CanCollide = false
		part.CanQuery = false
		part.CastShadow = false
		part.Transparency = 0.15
	end
	local sodaSign = signBoard(bar, V(-11, FLOOR_Y + 14, -0.6), V(11, FLOOR_Y + 17.4, 0.6), Enum.NormalId.Front, "SODA BAR", NEON_PINK, Color3.new(1, 1, 1), true)
	local backLabel = MapKit.sign(sodaSign, Enum.NormalId.Back, "SODA BAR", Color3.new(1, 1, 1))
	;(backLabel.Parent :: SurfaceGui).PixelsPerStud = 20
	addLight(sodaSign, 35, 1.5, NEON_PINK)
	-- Stools all around the counter
	for x = -BX + 2, BX - 2, 4 do
		prop(bar, "BarStool", V(x, FLOOR_Y, BZ + 2.3), 0)
		prop(bar, "BarStool", V(x, FLOOR_Y, -BZ - 2.3), 0)
	end
	for _, z in { -9, -5, 5, 9 } do
		prop(bar, "BarStool", V(BX + 2.3, FLOOR_Y, z), 0)
		prop(bar, "BarStool", V(-BX - 2.3, FLOOR_Y, z), 0)
	end
	table.insert(pickups, V(0, counterY + 0.6, BZ - 1.5))
	table.insert(pickups, V(0, counterY + 0.6, -BZ + 1.5))
	table.insert(spawns, V(-BX - 8, FLOOR_Y, 0))
	table.insert(spawns, V(BX + 8, FLOOR_Y, 0))
	table.insert(spawns, V(0, FLOOR_Y, -BZ - 9))
	table.insert(spawns, V(0, FLOOR_Y, BZ + 9))

	-- High-top tables around the bar
	for _, spot in { V(-36, 0, -24), V(36, 0, -24), V(-36, 0, 24), V(36, 0, 24), V(-14, 0, -26), V(14, 0, 26), V(14, 0, -54), V(-14, 0, 54) } do
		highTop(bar, spot.X, spot.Z)
	end
	-- Taller cover in the open hall: booths and planters
	for _, spot in { V(-36, 0, -52), V(36, 0, -52), V(-36, 0, 52), V(36, 0, 52) } do
		prop(bar, "Booth", V(spot.X, FLOOR_Y, spot.Z), 0)
	end
	for _, spot in { V(-40, 0, -12), V(40, 0, -12), V(-40, 0, 12), V(40, 0, 12) } do
		prop(bar, "Planter", V(spot.X, FLOOR_Y, spot.Z), 0)
	end

	-- Milkshake counter against the north wall, soda machines behind it
	span(bar, "ShakeCounter", V(-36, FLOOR_Y, 84), V(36, FLOOR_Y + 3.4, 87), Color3.fromRGB(255, 170, 200), Enum.Material.SmoothPlastic)
	span(bar, "ShakeTop", V(-36.3, FLOOR_Y + 3.4, 83.7), V(36.3, FLOOR_Y + 3.75, 87.3), CREAM, Enum.Material.Marble)
	for x = -32, 32, 4 do
		prop(bar, "BarStool", V(x, FLOOR_Y, 81.6), 0)
	end
	for x = -30, 30, 15 do
		prop(bar, "SodaMachine", V(x, FLOOR_Y, HALF_Z - 2.5), 180)
	end
	table.insert(pickups, V(0, FLOOR_Y + 4, 85.5))
	table.insert(spawns, V(-20, FLOOR_Y, 76))
	signBoard(bar, V(-22, CEILING - 3.4, IN_Z - 1.7), V(22, CEILING - 0.2, IN_Z - 1.35), Enum.NormalId.Front, "MILKSHAKES", NEON_BLUE, Color3.new(1, 1, 1), true)

	-- Stage against the south wall
	span(bar, "Stage", V(-26, FLOOR_Y, -HALF_Z), V(26, FLOOR_Y + 3, -84), DARK_WOOD, Enum.Material.WoodPlanks)
	span(bar, "StageEdge", V(-26.05, FLOOR_Y + 2.6, -84.1), V(26.05, FLOOR_Y + 3, -83.9), NEON_ORANGE, Enum.Material.Neon, { CastShadow = false })
	for _, x in { -18, 18 } do
		MapKit.ramp(bar, V(6, 3, 6), CFrame.new(x, FLOOR_Y + 1.5, -81), DARK_WOOD, Enum.Material.WoodPlanks)
	end
	for _, x in { -22, 22 } do
		span(bar, "Speaker", V(x - 2, FLOOR_Y + 3, -98), V(x + 2, FLOOR_Y + 10, -94), TILE_DARK, Enum.Material.SmoothPlastic)
	end
	prop(bar, "Jukebox", V(-8, FLOOR_Y + 3, -96), 0)
	prop(bar, "Jukebox", V(8, FLOOR_Y + 3, -96), 0)
	table.insert(pickups, V(0, FLOOR_Y + 3.4, -90))
	table.insert(spawns, V(-10, FLOOR_Y + 3, -88))
	table.insert(spawns, V(-30, FLOOR_Y, -76))
	signBoard(bar, V(-22, CEILING - 3.4, -IN_Z + 1.35), V(22, CEILING - 0.2, -IN_Z + 1.7), Enum.NormalId.Back, "LIVE MUSIC", NEON_ORANGE, Color3.new(1, 1, 1), true)

	------------------------------------------------ Pool hall (east)
	for _, spot in { V(68, 0, -56), V(86, 0, -56), V(68, 0, -12), V(86, 0, -12), V(68, 0, 12), V(86, 0, 12), V(78, 0, 54), V(92, 0, 54), V(66, 0, -86), V(88, 0, -86), V(110, 0, -86) } do
		prop(pool, "PoolTable", V(spot.X, FLOOR_Y, spot.Z), 0)
	end
	table.insert(pickups, V(68, FLOOR_Y + 2.7, 12))
	table.insert(pickups, V(88, FLOOR_Y + 2.7, -56))
	-- Arcade games along the east wall, jukeboxes between them
	for _, z in { -62, -58, -54, -50, -46, -10, -6, -2, 2, 6, 10, 46, 50, 54, 58, 62 } do
		prop(pool, "ArcadeCabinet", V(HALF_X - 1.6, FLOOR_Y, z), -90)
	end
	prop(pool, "Jukebox", V(HALF_X - 1.2, FLOOR_Y, -28), -90)
	prop(pool, "Jukebox", V(HALF_X - 1.2, FLOOR_Y, 28), -90)
	-- Back-to-back arcade games out on the floor
	for _, z in { -36, 36 } do
		prop(pool, "ArcadeCabinet", V(112, FLOOR_Y, z - 1.6), 180)
		prop(pool, "ArcadeCabinet", V(112, FLOOR_Y, z + 1.6), 0)
	end
	-- More back-to-back arcade games and crates between the pool tables
	for _, z in { -46, 32 } do
		prop(pool, "ArcadeCabinet", V(95, FLOOR_Y, z - 1.6), 180)
		prop(pool, "ArcadeCabinet", V(95, FLOOR_Y, z + 1.6), 0)
	end
	crates(pool, 52, -56, FLOOR_Y, true)
	crates(pool, 52, 12, FLOOR_Y, false)
	-- Back storage (north-east): crate stacks to hide behind
	for i, spot in { V(56, 0, 80), V(70, 0, 92), V(84, 0, 78), V(98, 0, 90), V(112, 0, 78), V(124, 0, 92), V(118, 0, 84) } do
		crates(pool, spot.X, spot.Z, FLOOR_Y, i % 2 == 1)
	end
	signBoard(pool, V(IN_X - 1.7, CEILING - 3.4, -14), V(IN_X - 1.35, CEILING - 0.2, 14), Enum.NormalId.Left, "POOL HALL", NEON_BLUE, Color3.new(1, 1, 1), true)
	for _, s in { V(60, 0, -36), V(78, 0, -36), V(78, 0, 30), V(110, 0, -60), V(110, 0, 60), V(100, 0, 0), V(88, 0, 84), V(100, 0, -76) } do
		table.insert(spawns, V(s.X, FLOOR_Y, s.Z))
	end

	------------------------------------------------ Upstairs furniture
	-- North and south balconies: booths along the walls, crates near the rail
	for x = -120, 120, 14 do
		if math.abs(x) > 8 then
			prop(upper, "Booth", V(x, UP_Y, HALF_Z - 4.6), 90)
			prop(upper, "Booth", V(x, UP_Y, -HALF_Z + 4.6), 90)
		end
	end
	prop(upper, "Jukebox", V(0, UP_Y, HALF_Z - 1.2), 180)
	prop(upper, "Jukebox", V(0, UP_Y, -HALF_Z + 1.2), 0)
	for i, x in { -90, -30, 30, 90 } do
		crates(upper, x, IN_Z + 7, UP_Y, i % 2 == 0)
		crates(upper, -x, -IN_Z - 7, UP_Y, i % 2 == 1)
	end
	crates(upper, 0, IN_Z + 7, UP_Y, true)
	crates(upper, 0, -IN_Z - 7, UP_Y, false)
	-- West balcony: pool tables (turned along the balcony), booths on the wall
	for _, z in { -55, -12, 12, 58 } do
		prop(upper, "PoolTable", V(-115, UP_Y, z), 90)
	end
	for z = -62, 62, 11 do
		prop(upper, "Booth", V(-126.4, UP_Y, z), 0)
	end
	-- East balcony: two pool tables too
	for _, z in { -58, 58 } do
		prop(upper, "PoolTable", V(114, UP_Y, z), 90)
	end
	-- East balcony: arcade wall
	for z = -60, 60, 6 do
		if math.abs(z) > 4 then
			prop(upper, "ArcadeCabinet", V(HALF_X - 1.6, UP_Y, z), -90)
		end
	end
	crates(upper, 110, -40, UP_Y, true)
	crates(upper, 110, 40, UP_Y, false)
	crates(upper, 110, 4, UP_Y, false)
	table.insert(pickups, V(-115, UP_Y + 2.7, -12))
	table.insert(pickups, V(0, UP_Y + 3.25, (BRIDGE_Z0 + BRIDGE_Z1) / 2 - 2.2))
	for _, s in {
		V(-115, 0, -32), V(-115, 0, 35), V(-60, 0, -84), V(20, 0, -84), V(80, 0, -84), V(-80, 0, 84),
		V(-20, 0, 84), V(40, 0, 84), V(118, 0, -28), V(115, 0, 25), V(-50, 0, 38), V(50, 0, -38),
	} do
		table.insert(spawns, V(s.X, UP_Y, s.Z))
	end

	return {
		Spawns = spawns,
		Pickups = pickups,
	}
end

return BarDiner
