-- Lobby: a giant 80s food court where everyone waits between matches. It
-- sits away from the arenas. The vote menu pops up while you're here, and
-- you can practice your movement on the boxes by the entrance.
--
-- What's in it (north is the wall you face when you spawn):
--   Middle:     a checkered plaza with a three-tier fountain, palm trees
--               and tables, under a big skylight
--   North wall: a neon FOOD FIGHT sign over a synthwave sunset mural
--   West wall:  five restaurants (sushi, noodles, pizza, burgers, tacos);
--               a diner corner with booths and a jukebox in the north-west
--   East wall:  three more (boba, fried chicken, ice cream), the arcade in
--               the north-east, and a pretzel cart out in front
--   South wall: the glass entrance, the spawn pad, the loadout lockers, the
--               high score board and the practice boxes
-- Walk up to a restaurant counter (or the pretzel cart) and press E to open
-- the Store, or to the lockers to open the Loadout. The restaurants are the
-- weapon brands in WeaponConfig.Factions.
-- Everything is built from parts here. Models made in Studio can be added
-- in ReplicatedStorage > FoodFightModels > Maps > Lobby (see MapKit.addExtras).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameConfig = require(ReplicatedStorage.Shared.GameConfig)
local MapKit = require(script.Parent.Maps.MapKit)

local Lobby = {}

Lobby.Origin = GameConfig.Lobby.Origin -- where the lobby is in the world
Lobby.Radius = GameConfig.Lobby.Radius -- anyone this close to Origin is in the lobby

local V = Vector3.new
local RGB = Color3.fromRGB
local FLOOR_Y = MapKit.FLOOR_Y

local HALF_X = 110
local HALF_Z = 80
local HEIGHT = 36
local TOP = FLOOR_Y + HEIGHT -- the ceiling
local PLAZA_X, PLAZA_Z = 60, 50 -- the checkered plaza in the middle
local SKY_X, SKY_Z = 40, 30 -- the skylight over the fountain

-- 80s colors
local NEON_PINK = RGB(255, 70, 190)
local NEON_CYAN = RGB(60, 230, 255)
local NEON_YELLOW = RGB(255, 225, 70)
local NEON_PURPLE = RGB(170, 90, 255)
local NEON_GREEN = RGB(90, 255, 140)
local NEON_ORANGE = RGB(255, 140, 50)
local NEON_RED = RGB(255, 60, 80)
local WALL_PURPLE = RGB(58, 32, 96)
local CEILING = RGB(34, 22, 58)
local TEAL = RGB(40, 180, 180)
local PASTEL_FLOOR = RGB(246, 226, 232)
local CHROME = RGB(215, 220, 230)
local WHITE = RGB(250, 250, 250)
local SIGN_BACK = RGB(20, 12, 34)

---------------------------------------------------------------- Building helpers

-- A box-shaped part at a CFrame
local function box(parent: Instance, name: string, size: Vector3, cframe: CFrame, color: Color3, material: Enum.Material?, extra: { [string]: any }?): Part
	local props: { [string]: any } = {
		Name = name,
		Size = size,
		CFrame = cframe,
		Color = color,
		Material = material or Enum.Material.SmoothPlastic,
	}
	if extra then
		for key, value in extra do
			props[key] = value
		end
	end
	return MapKit.part(parent, props)
end

-- A thin bar from a to b (glowing neon unless a material is given)
local function rod(parent: Instance, a: Vector3, b: Vector3, color: Color3, thickness: number?, material: Enum.Material?): Part
	local direction = b - a
	local up = if math.abs(direction.Unit.Y) > 0.99 then Vector3.xAxis else Vector3.yAxis
	local width = thickness or 0.35
	local isNeon = material == nil
	return box(parent, if isNeon then "Neon" else "Rod", V(width, width, direction.Magnitude), CFrame.lookAt((a + b) / 2, b, up), color, material or Enum.Material.Neon, {
		CanCollide = false,
		CastShadow = not isNeon,
	})
end

-- A rectangle of neon tubes around the middle of a CFrame
local function neonFrame(parent: Instance, cframe: CFrame, width: number, height: number, color: Color3)
	local hw, hh = width / 2, height / 2
	local corners = { V(-hw, -hh, 0), V(hw, -hh, 0), V(hw, hh, 0), V(-hw, hh, 0) }
	for i = 1, 4 do
		rod(parent, cframe:PointToWorldSpace(corners[i]), cframe:PointToWorldSpace(corners[i % 4 + 1]), color, 0.3)
	end
end

-- Glowing text on one face of a part, like a neon sign: a white-hot middle
-- with a colored edge, bright enough for the glow (bloom) to pick it up
local function neonText(part: BasePart, face: Enum.NormalId, text: string, color: Color3, font: Enum.Font?, pixelsPerStud: number?): TextLabel
	local gui = Instance.new("SurfaceGui")
	gui.Face = face
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = pixelsPerStud or 20
	gui.LightInfluence = 0
	gui.Brightness = 2
	gui.Parent = part
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Text = text
	label.TextScaled = true
	label.Font = font or Enum.Font.FredokaOne
	label.TextColor3 = color:Lerp(Color3.new(1, 1, 1), 0.3)
	label.Parent = gui
	local stroke = Instance.new("UIStroke")
	stroke.Color = color
	stroke.Thickness = 3
	stroke.Parent = label
	return label
end

local function addLight(part: BasePart, color: Color3, range: number, brightness: number): PointLight
	local light = Instance.new("PointLight")
	light.Color = color
	light.Range = range
	light.Brightness = brightness
	light.Shadows = false
	light.Parent = part
	return light
end

-- A circle of short pieces (a round rim). size: X = thickness, Y = height
local function ring(parent: Instance, name: string, center: Vector3, radius: number, count: number, size: Vector2, color: Color3, material: Enum.Material?)
	local length = 2 * math.pi * radius / count + 0.25
	for i = 0, count - 1 do
		local angle = (i + 0.5) / count * math.pi * 2
		box(parent, name, V(size.X, size.Y, length), CFrame.new(center) * CFrame.Angles(0, angle, 0) * CFrame.new(radius, 0, 0), color, material, {
			CastShadow = material ~= Enum.Material.Neon,
			CanCollide = material ~= Enum.Material.Neon,
		})
	end
end

local function folder(parent: Instance, name: string): Model
	local model = Instance.new("Model")
	model.Name = name
	model.Parent = parent
	return model
end

-- A "press E" prompt that opens a menu ("Store" or "Loadout") when you walk
-- up to it. The menu scripts (client/Store, client/Loadout) listen for it.
-- offset is where the prompt floats, relative to the part.
local function menuPrompt(part: BasePart, offset: Vector3, menu: string, action: string, objectText: string)
	local spot = Instance.new("Attachment")
	spot.Name = "PromptSpot"
	spot.Position = offset
	spot.Parent = part
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = action
	prompt.ObjectText = objectText
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = 12
	prompt.RequiresLineOfSight = false
	prompt:SetAttribute("Opens", menu)
	prompt.Parent = spot
end

---------------------------------------------------------------- Food props (on counters)

-- Little food models standing on "base" (the middle of their bottom)
local function food(parent: Instance, kind: string, base: CFrame)
	local function disc(height: number, diameter: number, y: number, color: Color3, material: Enum.Material?): Part
		return box(parent, "Food", V(height, diameter, diameter), base * CFrame.new(0, y + height / 2, 0) * CFrame.Angles(0, 0, math.rad(90)), color, material, {
			Shape = Enum.PartType.Cylinder,
			CanCollide = false,
		})
	end
	local function ball(diameter: number, offset: Vector3, color: Color3): Part
		return box(parent, "Food", V(diameter, diameter, diameter), base * CFrame.new(offset), color, nil, { Shape = Enum.PartType.Ball, CanCollide = false })
	end
	if kind == "Burger" then
		disc(0.45, 2.2, 0, RGB(220, 150, 70))
		disc(0.35, 2.3, 0.45, RGB(110, 60, 35))
		disc(0.15, 2.4, 0.8, RGB(255, 200, 40))
		disc(0.15, 2.3, 0.95, RGB(90, 190, 70))
		local top = ball(2.2, V(0, 1.3, 0), RGB(225, 150, 65))
		top.Size = V(2.2, 1.2, 2.2)
	elseif kind == "Taco" then
		local shell = box(parent, "Food", V(0.4, 1.8, 2.4), base * CFrame.new(0, 0.9, 0) * CFrame.Angles(0, 0, math.rad(90)), RGB(240, 200, 90), nil, {
			Shape = Enum.PartType.Cylinder,
			CanCollide = false,
		})
		shell.Size = V(2.2, 1.8, 1.8)
		ball(0.8, V(-0.4, 1.7, 0), RGB(90, 190, 70))
		ball(0.7, V(0.4, 1.75, 0), RGB(200, 60, 40))
	elseif kind == "Pizza" then
		disc(0.25, 2.8, 0, RGB(235, 170, 80))
		disc(0.1, 2.4, 0.25, RGB(250, 210, 90))
		for i = 0, 3 do
			local angle = i * math.pi / 2 + 0.4
			box(parent, "Food", V(0.08, 0.55, 0.55), base * CFrame.new(math.cos(angle) * 0.7, 0.39, math.sin(angle) * 0.7) * CFrame.Angles(0, 0, math.rad(90)), RGB(200, 50, 40), nil, {
				Shape = Enum.PartType.Cylinder,
				CanCollide = false,
			})
		end
	elseif kind == "Ramen" then
		disc(1.1, 2.4, 0, WHITE)
		disc(0.1, 2.1, 1.0, RGB(240, 170, 80))
		ball(0.6, V(0.4, 1.15, 0.3), RGB(255, 245, 220))
		for i = -1, 1, 2 do
			rod(parent, base:PointToWorldSpace(V(i * 0.15, 1.0, 0.4)), base:PointToWorldSpace(V(i * 0.15 + 0.3, 3.2, -0.6)), RGB(190, 140, 90), 0.12, Enum.Material.Wood)
		end
	elseif kind == "Coffee" then
		disc(1.6, 1.3, 0, WHITE)
		disc(0.25, 1.4, 1.6, RGB(120, 80, 50))
		disc(0.5, 1.32, 0.5, RGB(200, 140, 90))
	elseif kind == "Sushi" then
		box(parent, "Food", V(3, 0.2, 1.3), base * CFrame.new(0, 0.1, 0), RGB(190, 140, 90), Enum.Material.Wood, { CanCollide = false })
		for i = -1, 1 do
			box(parent, "Food", V(0.7, 0.85, 0.85), base * CFrame.new(i * 0.95, 0.55, 0) * CFrame.Angles(0, 0, math.rad(90)), RGB(30, 60, 40), nil, {
				Shape = Enum.PartType.Cylinder,
				CanCollide = false,
			})
			box(parent, "Food", V(0.1, 0.75, 0.75), base * CFrame.new(i * 0.95, 0.92, 0) * CFrame.Angles(0, 0, math.rad(90)), WHITE, nil, {
				Shape = Enum.PartType.Cylinder,
				CanCollide = false,
			})
			ball(0.3, V(i * 0.95, 0.98, 0), RGB(255, 130, 80))
		end
	elseif kind == "Takeout" then
		box(parent, "Food", V(1.5, 1.6, 1.3), base * CFrame.new(0, 0.8, 0), WHITE, nil, { CanCollide = false })
		box(parent, "Food", V(1.55, 0.3, 1.35), base * CFrame.new(0, 1.2, 0), RGB(220, 40, 40), nil, { CanCollide = false })
		for i = -1, 1, 2 do
			rod(parent, base:PointToWorldSpace(V(i * 0.2, 1.4, 0)), base:PointToWorldSpace(V(i * 0.2 + 0.5, 3.2, 0.3)), RGB(190, 140, 90), 0.12, Enum.Material.Wood)
		end
	elseif kind == "Boba" then
		local cup = disc(2, 1.1, 0, RGB(235, 205, 160))
		cup.Transparency = 0.15
		for i = 0, 2 do
			ball(0.35, V(math.cos(i * 2.1) * 0.25, 0.25, math.sin(i * 2.1) * 0.25), RGB(50, 30, 25))
		end
		disc(0.15, 1.2, 2, RGB(240, 240, 250))
		rod(parent, base:PointToWorldSpace(V(0.1, 1.5, 0)), base:PointToWorldSpace(V(0.3, 3.3, 0)), RGB(255, 110, 180), 0.2, Enum.Material.SmoothPlastic)
	elseif kind == "Chicken" then
		for i = -1, 1, 2 do
			local leg = base * CFrame.new(i * 0.6, 0.5, 0) * CFrame.Angles(0, 0, math.rad(i * 35))
			box(parent, "Food", V(1, 1.3, 1), leg * CFrame.new(0, 0.2, 0), RGB(210, 140, 50), Enum.Material.Sand, { Shape = Enum.PartType.Ball, CanCollide = false })
			rod(parent, leg:PointToWorldSpace(V(0, 0.6, 0)), leg:PointToWorldSpace(V(0, 1.6, 0)), RGB(250, 245, 230), 0.25, Enum.Material.SmoothPlastic)
		end
	elseif kind == "Shake" then
		disc(1.9, 1.3, 0, RGB(255, 170, 210))
		ball(1.3, V(0, 2.1, 0), WHITE)
		ball(0.45, V(0, 2.8, 0), RGB(220, 30, 50))
		rod(parent, base:PointToWorldSpace(V(0.25, 1.6, 0)), base:PointToWorldSpace(V(0.5, 3.5, 0)), RGB(255, 80, 90), 0.15, Enum.Material.SmoothPlastic)
	else
		ball(1.5, V(0, 0.75, 0), RGB(255, 200, 60))
	end
end

---------------------------------------------------------------- Food stalls

type StallInfo = {
	Name: string,
	Color: Color3, -- the walls, counter and awning
	Trim: Color3, -- the back wall
	Neon: Color3, -- the sign
	Font: Enum.Font,
	Food: string, -- what sits on the counter (see food above)
	Menu: { string },
}

-- One food stall. "base" is the middle of its floor, facing the plaza (-Z).
local function stall(parent: Instance, base: CFrame, info: StallInfo)
	local model = folder(parent, info.Name)
	local W, D, H = 28, 14, 24
	local function piece(name: string, size: Vector3, offset: CFrame, color: Color3, material: Enum.Material?, extra: { [string]: any }?): Part
		return box(model, name, size, base * offset, color, material, extra)
	end

	piece("BackWall", V(W, H, 1), CFrame.new(0, FLOOR_Y + H / 2, D / 2 - 0.5), info.Trim)
	piece("SideWall", V(1, H, D), CFrame.new(-W / 2 + 0.5, FLOOR_Y + H / 2, 0), info.Color)
	piece("SideWall", V(1, H, D), CFrame.new(W / 2 - 0.5, FLOOR_Y + H / 2, 0), info.Color)
	piece("Roof", V(W, 1, D), CFrame.new(0, FLOOR_Y + H - 0.5, 0), info.Color)
	piece("Header", V(W, 7, 1.2), CFrame.new(0, FLOOR_Y + H - 3.5, -D / 2 + 0.6), info.Color)
	piece("StallFloor", V(W - 2, 0.1, D - 1), CFrame.new(0, FLOOR_Y + 0.05, 0), info.Trim:Lerp(Color3.new(0, 0, 0), 0.25), Enum.Material.Marble, { CanCollide = false })

	-- Neon sign on the header
	local sign = piece("Sign", V(W - 4, 4.6, 0.4), CFrame.new(0, FLOOR_Y + H - 3.5, -D / 2 - 0.2), SIGN_BACK)
	neonText(sign, Enum.NormalId.Front, info.Name, info.Neon, info.Font)
	neonFrame(model, base * CFrame.new(0, FLOOR_Y + H - 3.5, -D / 2 - 0.5), W - 3.2, 5.4, info.Neon)
	addLight(sign, info.Neon, 26, 2)

	-- Striped awning, sloping down toward the front
	for i = 0, 7 do
		local x = -W / 2 + W / 8 * (i + 0.5)
		piece("Awning", V(W / 8 + 0.05, 0.3, 5), CFrame.new(x, FLOOR_Y + H - 8.6, -D / 2 - 2) * CFrame.Angles(math.rad(-22), 0, 0), if i % 2 == 0 then info.Color else WHITE)
	end

	-- Counter with a glowing edge, and the kitchen behind it
	piece("Counter", V(W - 4, 4, 2.6), CFrame.new(0, FLOOR_Y + 2, -D / 2 + 2), info.Color)
	local counterTop = piece("CounterTop", V(W - 3.4, 0.4, 3.2), CFrame.new(0, FLOOR_Y + 4.2, -D / 2 + 2), CHROME, Enum.Material.Metal)
	menuPrompt(counterTop, V(0, 1.5, -2), "Store", "Shop for weapons", info.Name)
	rod(model, base:PointToWorldSpace(V(-W / 2 + 2, FLOOR_Y + 3.7, -D / 2 + 0.6)), base:PointToWorldSpace(V(W / 2 - 2, FLOOR_Y + 3.7, -D / 2 + 0.6)), info.Neon, 0.25)
	piece("Kitchen", V(W - 4, 4, 3), CFrame.new(0, FLOOR_Y + 2, D / 2 - 2.5), RGB(70, 70, 80), Enum.Material.DiamondPlate)
	for i = -1, 1, 2 do
		food(model, info.Food, base * CFrame.new(i * 7, FLOOR_Y + 4.4, -D / 2 + 2))
	end

	-- Menu boards on the back wall
	for i = 1, 3 do
		local board = piece("Menu", V(7.5, 4.5, 0.3), CFrame.new((i - 2) * 8.2, FLOOR_Y + 12, D / 2 - 1.15), RGB(18, 14, 26))
		local label = neonText(board, Enum.NormalId.Front, info.Menu[i] or "", if i == 2 then NEON_YELLOW else info.Neon, Enum.Font.FredokaOne)
		label.Size = UDim2.fromScale(0.9, 0.8)
		label.Position = UDim2.fromScale(0.05, 0.1)
	end

	-- A light inside, over the counter
	local lamp = piece("Lamp", V(W - 6, 0.3, 1), CFrame.new(0, FLOOR_Y + H - 8, 1), RGB(255, 240, 215), Enum.Material.Neon, { CanCollide = false, CastShadow = false })
	addLight(lamp, RGB(255, 230, 200), 20, 1.2)
end

-- The restaurants, one for each weapon brand (WeaponConfig.Factions)
local STALLS: { StallInfo } = {
	{
		Name = "NEON SUSHI", Color = RGB(40, 120, 200), Trim = RGB(215, 235, 255), Neon = NEON_CYAN,
		Font = Enum.Font.Michroma, Food = "Sushi", Menu = { "CALIFORNIA ROLL\n$1.99", "NIGIRI\n$2.49", "MISO SOUP\n89¢" },
	},
	{
		Name = "GNARLY NOODLES", Color = RGB(220, 50, 50), Trim = RGB(255, 215, 200), Neon = NEON_YELLOW,
		Font = Enum.Font.Kalam, Food = "Takeout", Menu = { "LO MEIN\n$1.79", "EGG ROLL\n59¢", "ORANGE CHICKEN\n$2.29" },
	},
	{
		Name = "PIXEL PIZZA", Color = RGB(40, 190, 190), Trim = RGB(200, 245, 240), Neon = NEON_ORANGE,
		Font = Enum.Font.Arcade, Food = "Pizza", Menu = { "SLICE\n$1.25", "WHOLE PIE\n$6.99", "GARLIC KNOTS\n79¢" },
	},
	{
		Name = "BODACIOUS BURGERS", Color = RGB(255, 110, 170), Trim = RGB(255, 220, 235), Neon = NEON_GREEN,
		Font = Enum.Font.LuckiestGuy, Food = "Burger", Menu = { "BURGER\n$1.59", "FRIES\n69¢", "NUGGETS\n$1.19" },
	},
	{
		Name = "TUBULAR TACOS", Color = RGB(255, 160, 60), Trim = RGB(255, 225, 150), Neon = NEON_PINK,
		Font = Enum.Font.Kalam, Food = "Taco", Menu = { "TACO\n99¢", "NACHOS\n$1.49", "CHURRO\n75¢" },
	},
	{
		Name = "BOBA-RAMA", Color = RGB(150, 110, 230), Trim = RGB(230, 215, 255), Neon = NEON_CYAN,
		Font = Enum.Font.FredokaOne, Food = "Boba", Menu = { "MILK TEA\n$1.49", "TARO\n$1.69", "MANGO SLUSH\n$1.29" },
	},
	{
		Name = "COSMIC CLUCK", Color = RGB(250, 190, 50), Trim = RGB(255, 240, 200), Neon = NEON_RED,
		Font = Enum.Font.LuckiestGuy, Food = "Chicken", Menu = { "BUCKET\n$4.99", "DRUMSTICK\n89¢", "BISCUIT\n39¢" },
	},
	{
		Name = "MALL RAT MALTS", Color = RGB(80, 210, 140), Trim = RGB(215, 255, 230), Neon = NEON_PINK,
		Font = Enum.Font.FredokaOne, Food = "Shake", Menu = { "MALTS\n$1.09", "CONES\n69¢", "SUNDAE\n$1.39" },
	},
}

---------------------------------------------------------------- Palm trees

local PLANTER_COLORS = { RGB(255, 150, 190), RGB(60, 200, 200), RGB(255, 215, 90) }
local PLANTER_GLOW = { NEON_CYAN, NEON_PINK, NEON_PURPLE }

local function palm(parent: Instance, spot: Vector3, seed: number)
	local model = folder(parent, "Palm")
	local random = Random.new(seed)
	local style = seed % #PLANTER_COLORS + 1
	MapKit.cylinder(model, "Planter", 3, 7, V(spot.X, FLOOR_Y, spot.Z), PLANTER_COLORS[style])
	local glow = MapKit.cylinder(model, "PlanterGlow", 0.3, 7.25, V(spot.X, FLOOR_Y + 2.4, spot.Z), PLANTER_GLOW[style], Enum.Material.Neon)
	glow.CanCollide = false
	MapKit.cylinder(model, "Soil", 0.2, 6.2, V(spot.X, FLOOR_Y + 3, spot.Z), RGB(90, 60, 40), Enum.Material.Ground)

	-- Trunk: segments that bend a little more each time
	local cf = CFrame.new(spot.X, FLOOR_Y + 3, spot.Z) * CFrame.Angles(0, random:NextNumber(0, math.pi * 2), 0)
	for i = 1, 7 do
		cf *= CFrame.Angles(0, 0, math.rad(random:NextNumber(2, 4)))
		local width = 1.5 - i * 0.07
		box(model, "Trunk", V(width, 2.8, width), cf * CFrame.new(0, 1.3, 0), if i % 2 == 0 then RGB(150, 105, 65) else RGB(125, 88, 52), Enum.Material.Wood)
		cf *= CFrame.new(0, 2.6, 0)
	end
	local top = cf.Position

	-- Leaves droop out all around the top, in three pieces each
	for i = 1, 7 do
		local yaw = i / 7 * math.pi * 2 + random:NextNumber(-0.25, 0.25)
		local green = if i % 2 == 0 then RGB(60, 175, 80) else RGB(40, 145, 70)
		local leaf = CFrame.new(top) * CFrame.Angles(0, yaw, 0) * CFrame.Angles(math.rad(random:NextNumber(10, 25)), 0, 0)
		for _, piece in { { 5, 2.2, -38 }, { 4.4, 1.8, -34 }, { 3.2, 1.1, 0 } } do
			local length, width, bend = piece[1], piece[2], piece[3]
			box(model, "Leaf", V(width, 0.2, length + 0.3), leaf * CFrame.new(0, 0, -length / 2), green, Enum.Material.Grass, { CanCollide = false })
			leaf = leaf * CFrame.new(0, 0, -length) * CFrame.Angles(math.rad(bend), 0, 0)
		end
	end
	for i = 1, 3 do
		local angle = i / 3 * math.pi * 2
		box(model, "Coconut", V(0.9, 0.9, 0.9), CFrame.new(top + V(math.cos(angle) * 0.7, -0.7, math.sin(angle) * 0.7)), RGB(110, 75, 40), nil, {
			Shape = Enum.PartType.Ball,
			CanCollide = false,
		})
	end
end

---------------------------------------------------------------- Fountain

local function fountain(parent: Instance)
	local model = folder(parent, "Fountain")
	local pink = RGB(255, 150, 195)
	-- The pool: a blue floor, pink walls with a teal top, and a neon glow around it
	local poolFloor = MapKit.cylinder(model, "PoolFloor", 0.8, 30, V(0, FLOOR_Y, 0), RGB(40, 120, 190))
	ring(model, "PoolWall", V(0, FLOOR_Y + 1.4, 0), 15.2, 28, Vector2.new(1.6, 2.8), pink)
	ring(model, "PoolRim", V(0, FLOOR_Y + 3, 0), 15.2, 28, Vector2.new(2.2, 0.4), TEAL)
	ring(model, "PoolGlow", V(0, FLOOR_Y + 2.3, 0), 16.05, 28, Vector2.new(0.2, 0.35), NEON_PINK, Enum.Material.Neon)
	local water = MapKit.cylinder(model, "Water", 0.2, 29, V(0, FLOOR_Y + 2.1, 0), RGB(70, 200, 255), Enum.Material.Glass)
	water.Transparency = 0.3
	water.CanCollide = false
	water.CastShadow = false
	addLight(poolFloor, NEON_CYAN, 30, 2)
	-- Wishing coins on the bottom
	local random = Random.new(80)
	for _ = 1, 12 do
		local angle, distance = random:NextNumber(0, math.pi * 2), random:NextNumber(4, 13)
		local coin = MapKit.cylinder(model, "Coin", 0.08, 0.7, V(math.cos(angle) * distance, FLOOR_Y + 0.8, math.sin(angle) * distance), RGB(255, 205, 60), Enum.Material.Metal)
		coin.CanCollide = false
	end

	-- Two bowls on a column, each with water on top
	MapKit.cylinder(model, "Column", 6.5, 4, V(0, FLOOR_Y + 0.8, 0), WHITE, Enum.Material.Marble)
	MapKit.cylinder(model, "Bowl", 1.2, 13, V(0, FLOOR_Y + 7.3, 0), pink)
	ring(model, "BowlRim", V(0, FLOOR_Y + 8.75, 0), 6.3, 18, Vector2.new(0.8, 0.5), TEAL)
	local bowlWater = MapKit.cylinder(model, "BowlWater", 0.15, 11.8, V(0, FLOOR_Y + 8.5, 0), RGB(70, 200, 255), Enum.Material.Glass)
	bowlWater.Transparency = 0.25
	MapKit.cylinder(model, "Column", 4, 2.4, V(0, FLOOR_Y + 8.5, 0), WHITE, Enum.Material.Marble)
	MapKit.cylinder(model, "Bowl", 0.8, 6.5, V(0, FLOOR_Y + 12.5, 0), pink)
	local topWater = MapKit.cylinder(model, "BowlWater", 0.15, 5.6, V(0, FLOOR_Y + 13.3, 0), RGB(70, 200, 255), Enum.Material.Glass)
	topWater.Transparency = 0.25
	local orb = box(model, "Orb", V(2.6, 2.6, 2.6), CFrame.new(0, FLOOR_Y + 14.9, 0), RGB(235, 235, 245), Enum.Material.Metal, {
		Shape = Enum.PartType.Ball,
		Reflectance = 0.5,
	})
	addLight(orb, NEON_PINK, 22, 1.5)

	-- Water shooting up from the top...
	local jet = Instance.new("ParticleEmitter")
	jet.Color = ColorSequence.new(RGB(200, 240, 255))
	jet.LightEmission = 0.4
	jet.Size = NumberSequence.new(0.5, 0.15)
	jet.Transparency = NumberSequence.new(0.2, 1)
	jet.Lifetime = NumberRange.new(1.1, 1.4)
	jet.Rate = 70
	jet.Speed = NumberRange.new(15, 19)
	jet.SpreadAngle = Vector2.new(12, 12)
	jet.Acceleration = V(0, -32, 0)
	jet.EmissionDirection = Enum.NormalId.Top
	jet.Parent = orb
	-- ...and falling off the edge of the big bowl
	for i = 0, 7 do
		local angle = i / 8 * math.pi * 2
		local spout = box(model, "Spout", V(1, 0.1, 1), CFrame.new(math.cos(angle) * 6.4, FLOOR_Y + 8.4, math.sin(angle) * 6.4), RGB(70, 200, 255), nil, {
			Transparency = 1,
			CanCollide = false,
			CastShadow = false,
		})
		local fall = Instance.new("ParticleEmitter")
		fall.Color = ColorSequence.new(RGB(200, 240, 255))
		fall.LightEmission = 0.3
		fall.Size = NumberSequence.new(0.35, 0.2)
		fall.Transparency = NumberSequence.new(0.3, 0.8)
		fall.Lifetime = NumberRange.new(0.55, 0.65)
		fall.Rate = 14
		fall.Speed = NumberRange.new(2, 3)
		fall.SpreadAngle = Vector2.new(8, 8)
		fall.Acceleration = V(0, -30, 0)
		fall.EmissionDirection = Enum.NormalId.Bottom
		fall.Parent = spout
	end
end

---------------------------------------------------------------- Arcade

type Game = { Name: string, Color: Color3, Sprite: string }

-- Little pictures for the arcade screens: 8 x 8 pixels, one letter each
local SPRITES: { [string]: { string } } = {
	Burger = { "..bbbb..", ".bybbyb.", "bbbbbbbb", "gggggggg", "yyyyyyyy", "mmmmmmmm", ".bbbbbb.", "........" },
	Donut = { "..pppp..", ".pwppwp.", "ppp..ppp", "pp....pp", "pp....pp", "ppp..ppp", ".pwppwp.", "..pppp.." },
	Soda = { "....w...", "...w....", ".rrrrrr.", ".rwwwwr.", ".rrrrrr.", "..rrrr..", "..rrrr..", "...rr..." },
	Pizza = { "oooooooo", ".yyrryy.", ".yyyyyy.", "..yrry..", "..yyyy..", "...yy...", "...yy...", "........" },
	Fries = { ".y.y.y..", ".yyyyy..", ".yyyyy..", "rrrrrrr.", ".rrrrr..", ".rwwwr..", ".rrrrr..", "..rrr..." },
}
local PIXEL_COLORS: { [string]: Color3 } = {
	b = RGB(230, 150, 60), y = RGB(255, 225, 60), g = RGB(90, 220, 80), m = RGB(130, 70, 40),
	p = RGB(255, 120, 200), w = WHITE, r = RGB(240, 60, 60), o = RGB(220, 150, 70),
}

local GAMES: { Game } = {
	{ Name = "BURGER BLASTER", Color = RGB(255, 170, 40), Sprite = "Burger" },
	{ Name = "DONUT DASH", Color = RGB(255, 120, 200), Sprite = "Donut" },
	{ Name = "SODA STORM", Color = RGB(80, 200, 255), Sprite = "Soda" },
	{ Name = "PIZZA PILOT", Color = RGB(255, 90, 60), Sprite = "Pizza" },
	{ Name = "FRY FIGHTER", Color = RGB(255, 230, 80), Sprite = "Fries" },
	{ Name = "NUGGET NINJA", Color = RGB(255, 200, 70), Sprite = "Burger" },
	{ Name = "TACO TROOPERS", Color = RGB(120, 230, 90), Sprite = "Pizza" },
	{ Name = "MEATBALL MAZE", Color = RGB(230, 80, 80), Sprite = "Donut" },
	{ Name = "SUSHI SPACE", Color = RGB(120, 160, 255), Sprite = "Soda" },
	{ Name = "WAFFLE WARS", Color = RGB(240, 190, 90), Sprite = "Fries" },
	{ Name = "CUPCAKE COMET", Color = RGB(255, 140, 220), Sprite = "Donut" },
	{ Name = "HOT DOG HERO", Color = RGB(255, 110, 70), Sprite = "Burger" },
	{ Name = "NOODLE NITRO", Color = RGB(255, 240, 150), Sprite = "Soda" },
	{ Name = "BAGEL BANDITS", Color = RGB(210, 150, 90), Sprite = "Pizza" },
	{ Name = "SALSA SAMURAI", Color = RGB(240, 70, 60), Sprite = "Fries" },
	{ Name = "POPCORN PATROL", Color = RGB(255, 245, 200), Sprite = "Burger" },
	{ Name = "PRETZEL PANIC", Color = RGB(200, 140, 80), Sprite = "Donut" },
}

-- What a cabinet's screen shows: the game's name, a little picture and
-- INSERT COIN, glowing
local function screenArt(screen: BasePart, info: Game)
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	gui.CanvasSize = Vector2.new(240, 200)
	gui.LightInfluence = 0
	gui.Brightness = 1.8
	gui.MaxDistance = 150 -- don't bother drawing it from across the room
	gui.Parent = screen
	local back = Instance.new("Frame")
	back.Size = UDim2.fromScale(1, 1)
	back.BackgroundColor3 = RGB(8, 6, 22)
	back.BorderSizePixel = 0
	back.Parent = gui
	local function text(content: string, y: number, height: number, color: Color3)
		local label = Instance.new("TextLabel")
		label.BackgroundTransparency = 1
		label.Position = UDim2.fromOffset(8, y)
		label.Size = UDim2.fromOffset(224, height)
		label.Font = Enum.Font.Arcade
		label.TextScaled = true
		label.TextColor3 = color
		label.Text = content
		label.Parent = back
	end
	text(info.Name, 8, 26, info.Color)
	text("HI 0" .. tostring(10000 + (#info.Name * 7919) % 89999), 36, 14, WHITE)
	local pixel = 11
	local left, topY = 120 - 4 * pixel, 58
	for row, line in SPRITES[info.Sprite] do
		for column = 1, #line do
			local color = PIXEL_COLORS[string.sub(line, column, column)]
			if color then
				local dot = Instance.new("Frame")
				dot.BorderSizePixel = 0
				dot.BackgroundColor3 = color
				dot.Position = UDim2.fromOffset(left + (column - 1) * pixel, topY + (row - 1) * pixel)
				dot.Size = UDim2.fromOffset(pixel, pixel)
				dot.Parent = back
			end
		end
	end
	local ground = Instance.new("Frame")
	ground.BorderSizePixel = 0
	ground.BackgroundColor3 = info.Color
	ground.Position = UDim2.fromOffset(16, 150)
	ground.Size = UDim2.fromOffset(208, 3)
	ground.Parent = back
	text("INSERT COIN", 164, 22, NEON_YELLOW)
end

-- One arcade cabinet. "base" is the middle of its bottom; it faces -Z.
local function cabinet(parent: Instance, base: CFrame, info: Game)
	local model = folder(parent, "Arcade_" .. info.Name)
	local function piece(name: string, size: Vector3, offset: CFrame, color: Color3, material: Enum.Material?, extra: { [string]: any }?): Part
		return box(model, name, size, base * offset, color, material, extra)
	end
	local dark = RGB(26, 20, 38)
	piece("Body", V(3.6, 7.6, 3), CFrame.new(0, FLOOR_Y + 3.8, 0), dark)
	for side = -1, 1, 2 do
		piece("SideArt", V(0.12, 6.8, 2.8), CFrame.new(side * 1.86, FLOOR_Y + 3.8, 0), info.Color)
		piece("SideStripe", V(0.14, 0.5, 2.8), CFrame.new(side * 1.87, FLOOR_Y + 5.2, 0), WHITE)
	end
	local screen = piece("Screen", V(3, 2.5, 0.2), CFrame.new(0, FLOOR_Y + 5.4, -1.55) * CFrame.Angles(math.rad(12), 0, 0), RGB(5, 5, 12))
	screenArt(screen, info)
	piece("Controls", V(3.6, 0.5, 1.5), CFrame.new(0, FLOOR_Y + 3.6, -1.95) * CFrame.Angles(math.rad(-14), 0, 0), RGB(44, 36, 60))
	piece("Stick", V(0.15, 0.8, 0.15), CFrame.new(-0.9, FLOOR_Y + 4.1, -2.05), RGB(30, 30, 30))
	piece("Knob", V(0.45, 0.45, 0.45), CFrame.new(-0.9, FLOOR_Y + 4.5, -2.05), RGB(230, 40, 50), nil, { Shape = Enum.PartType.Ball })
	for i, color in { NEON_RED, NEON_CYAN, NEON_YELLOW } do
		piece("Button", V(0.2, 0.4, 0.4), CFrame.new(0.05 + i * 0.45, FLOOR_Y + 3.95, -2.1) * CFrame.Angles(0, 0, math.rad(90)), color, Enum.Material.Neon, {
			Shape = Enum.PartType.Cylinder,
		})
	end
	local marquee = piece("Marquee", V(3.6, 1, 0.5), CFrame.new(0, FLOOR_Y + 7.05, -1.35), RGB(16, 10, 28))
	neonText(marquee, Enum.NormalId.Front, info.Name, info.Color, Enum.Font.Arcade, 40)
	piece("CoinDoor", V(1.3, 1.3, 0.1), CFrame.new(0, FLOOR_Y + 1.7, -1.52), RGB(60, 56, 70), Enum.Material.Metal)
	for side = -1, 1, 2 do
		piece("CoinSlot", V(0.15, 0.4, 0.06), CFrame.new(side * 0.3, FLOOR_Y + 1.9, -1.58), NEON_ORANGE, Enum.Material.Neon)
	end
end

local function arcade(parent: Instance)
	local model = folder(parent, "Arcade")
	local x0, x1, z0, z1 = 62, HALF_X - 2, -HALF_Z + 2, -14
	-- Cosmic carpet: dark blue with bright shapes
	box(model, "Carpet", V(x1 - x0, 0.1, z1 - z0), CFrame.new((x0 + x1) / 2, FLOOR_Y + 0.05, (z0 + z1) / 2), RGB(32, 26, 74), Enum.Material.Fabric, { CanCollide = false })
	local random = Random.new(1985)
	local carpetColors = { NEON_PINK, NEON_CYAN, NEON_YELLOW, NEON_GREEN, NEON_PURPLE }
	for i = 1, 70 do
		local x, z = random:NextNumber(x0 + 1, x1 - 1), random:NextNumber(z0 + 1, z1 - 1)
		local size = if i % 3 == 0 then V(1.2, 0.02, 1.2) else V(random:NextNumber(1.5, 3), 0.02, 0.35)
		box(model, "CarpetShape", size, CFrame.new(x, FLOOR_Y + 0.11, z) * CFrame.Angles(0, random:NextNumber(0, math.pi), 0), carpetColors[i % #carpetColors + 1], nil, {
			CanCollide = false,
			CastShadow = false,
		})
	end

	-- Low walls with neon on top, with a way in on two sides
	local wallColor = RGB(50, 25, 80)
	local function lowWall(a: Vector3, b: Vector3)
		local mid = (a + b) / 2
		local length = (b - a).Magnitude
		local cf = CFrame.lookAt(V(mid.X, FLOOR_Y + 2.25, mid.Z), V(b.X, FLOOR_Y + 2.25, b.Z))
		box(model, "LowWall", V(1, 4.5, length), cf, wallColor)
		box(model, "LowWallGlow", V(0.4, 0.3, length), cf * CFrame.new(0, 2.35, 0), NEON_CYAN, Enum.Material.Neon, { CanCollide = false, CastShadow = false })
	end
	lowWall(V(x0, 0, z1), V(78, 0, z1))
	lowWall(V(92, 0, z1), V(x1, 0, z1))
	lowWall(V(x0, 0, z0), V(x0, 0, -52))
	lowWall(V(x0, 0, -38), V(x0, 0, z1))

	-- ARCADE sign hanging over the front way in
	local sign = box(model, "ArcadeSign", V(26, 5, 0.5), CFrame.new(85, FLOOR_Y + 17, z1), SIGN_BACK)
	neonText(sign, Enum.NormalId.Back, "ARCADE", NEON_CYAN, Enum.Font.Arcade)
	neonText(sign, Enum.NormalId.Front, "ARCADE", NEON_PINK, Enum.Font.Arcade)
	neonFrame(model, CFrame.new(85, FLOOR_Y + 17, z1 + 0.35), 26.6, 5.6, NEON_PINK)
	for side = -1, 1, 2 do
		rod(model, V(85 + side * 11, FLOOR_Y + 19.5, z1), V(85 + side * 11, TOP, z1), RGB(40, 40, 50), 0.15, Enum.Material.Metal)
	end
	addLight(sign, NEON_CYAN, 24, 1.5)

	-- Cabinets: a row along the back wall, a row along the side wall and
	-- an island in the middle
	local n = 0
	local function place(cf: CFrame)
		n += 1
		cabinet(model, cf, GAMES[(n - 1) % #GAMES + 1])
	end
	for i = 0, 5 do
		place(CFrame.new(70 + i * 6.2, 0, z0 + 2) * CFrame.Angles(0, math.pi, 0)) -- facing out from the north wall
	end
	for i = 0, 4 do
		place(CFrame.new(x1 - 2, 0, -64 + i * 6.2) * CFrame.Angles(0, math.pi / 2, 0)) -- facing out from the east wall
	end
	for i = 0, 2 do
		place(CFrame.new(76 + i * 6.2, 0, -44)) -- island, facing north
		place(CFrame.new(76 + i * 6.2, 0, -40.6) * CFrame.Angles(0, math.pi, 0)) -- island, facing south
	end

	-- Colored lights over the cabinets
	for i, spot in { V(78, 0, -66), V(96, 0, -48), V(80, 0, -30) } do
		local lamp = box(model, "ArcadeLamp", V(1.6, 1.6, 1.6), CFrame.new(spot.X, TOP - 6, spot.Z), ({ NEON_PINK, NEON_CYAN, NEON_PURPLE })[i], Enum.Material.Neon, {
			Shape = Enum.PartType.Ball,
			CanCollide = false,
			CastShadow = false,
		})
		rod(model, V(spot.X, TOP - 5.2, spot.Z), V(spot.X, TOP, spot.Z), RGB(40, 40, 50), 0.12, Enum.Material.Metal)
		addLight(lamp, lamp.Color, 40, 3)
	end
end

---------------------------------------------------------------- Diner corner

local function diner(parent: Instance)
	local model = folder(parent, "Diner")
	local vinyl, vinylLight = RGB(220, 40, 60), RGB(240, 70, 85)
	local z = -HALF_Z + 5
	for _, x in { -88, -77, -66, -55 } do
		box(model, "BoothTable", V(3.2, 0.3, 7), CFrame.new(x, FLOOR_Y + 3.1, z), WHITE, Enum.Material.Marble)
		box(model, "BoothTableEdge", V(3.4, 0.2, 7.2), CFrame.new(x, FLOOR_Y + 2.9, z), CHROME, Enum.Material.Metal)
		box(model, "BoothTableLeg", V(0.5, 2.8, 0.5), CFrame.new(x, FLOOR_Y + 1.4, z), CHROME, Enum.Material.Metal)
		for side = -1, 1, 2 do
			box(model, "BoothSeat", V(2.4, 1.6, 7.6), CFrame.new(x + side * 3.2, FLOOR_Y + 0.8, z), vinyl)
			box(model, "BoothCushion", V(2.4, 0.5, 7.6), CFrame.new(x + side * 3.2, FLOOR_Y + 1.85, z), vinylLight, Enum.Material.Fabric)
			box(model, "BoothBack", V(0.9, 3.6, 7.6), CFrame.new(x + side * 4.0, FLOOR_Y + 3.2, z), vinyl)
		end
		food(model, "Shake", CFrame.new(x - 0.6, FLOOR_Y + 3.25, z + 1))
		food(model, "Burger", CFrame.new(x + 0.4, FLOOR_Y + 3.25, z - 1.5))
	end

	-- EAT sign over the booths
	local sign = box(model, "EatSign", V(16, 6, 0.4), CFrame.new(-71.5, FLOOR_Y + 15, -HALF_Z + 1), SIGN_BACK)
	neonText(sign, Enum.NormalId.Back, "EAT", NEON_RED, Enum.Font.LuckiestGuy)
	neonFrame(model, CFrame.new(-71.5, FLOOR_Y + 15, -HALF_Z + 1.25), 16.6, 6.6, NEON_YELLOW)
	addLight(sign, NEON_RED, 22, 1.5)

	-- Jukebox: a rounded top, neon tubes up the sides and a glowing window
	local jx, jz = -44, -HALF_Z + 2
	box(model, "Jukebox", V(4.4, 5, 2.6), CFrame.new(jx, FLOOR_Y + 2.5, jz), RGB(120, 40, 30), Enum.Material.Wood)
	box(model, "JukeboxTop", V(2.6, 4.4, 4.4), CFrame.new(jx, FLOOR_Y + 5, jz) * CFrame.Angles(0, math.rad(90), 0), RGB(255, 170, 60), Enum.Material.Neon, {
		Shape = Enum.PartType.Cylinder,
	})
	box(model, "JukeboxWindow", V(3, 1.6, 0.2), CFrame.new(jx, FLOOR_Y + 4.3, jz + 1.35), RGB(255, 230, 160), Enum.Material.Neon)
	box(model, "JukeboxGrille", V(3, 2, 0.2), CFrame.new(jx, FLOOR_Y + 1.6, jz + 1.35), RGB(40, 30, 30), Enum.Material.DiamondPlate)
	for side = -1, 1, 2 do
		rod(model, V(jx + side * 2.3, FLOOR_Y + 0.3, jz + 1.3), V(jx + side * 2.3, FLOOR_Y + 5.2, jz + 1.3), if side < 0 then NEON_PINK else NEON_CYAN, 0.4)
	end
	addLight(box(model, "JukeboxLight", V(0.5, 0.5, 0.5), CFrame.new(jx, FLOOR_Y + 6, jz + 2), WHITE, nil, {
		Transparency = 1,
		CanCollide = false,
	}), RGB(255, 180, 90), 18, 1.5)
end

---------------------------------------------------------------- Pretzel cart, lockers, high scores

-- A pretzel cart out on the walkway (the Pretzel Stand brand)
local function pretzelCart(parent: Instance, spot: CFrame)
	local model = folder(parent, "TOTALLY TWISTED")
	local function piece(name: string, size: Vector3, offset: CFrame, color: Color3, material: Enum.Material?, extra: { [string]: any }?): Part
		return box(model, name, size, spot * offset, color, material, extra)
	end
	piece("Cart", V(8, 3.6, 4), CFrame.new(0, FLOOR_Y + 2.4, 0), RGB(255, 170, 60))
	local top = piece("CartTop", V(8.4, 0.3, 4.4), CFrame.new(0, FLOOR_Y + 4.35, 0), CHROME, Enum.Material.Metal)
	menuPrompt(top, V(0, 1.6, 0), "Store", "Shop for weapons", "TOTALLY TWISTED")
	for _, x in { -3, 3 } do
		for _, z in { -2.1, 2.1 } do
			piece("Wheel", V(0.4, 1.2, 1.2), CFrame.new(x, FLOOR_Y + 0.6, z) * CFrame.Angles(0, math.rad(90), 0), RGB(40, 40, 45), nil, {
				Shape = Enum.PartType.Cylinder,
			})
			rod(model, spot:PointToWorldSpace(V(x * 1.25, FLOOR_Y + 4.5, z * 0.9)), spot:PointToWorldSpace(V(x * 1.25, FLOOR_Y + 9, z * 0.9)), CHROME, 0.2, Enum.Material.Metal)
		end
	end
	-- Striped canopy, sloping down to both sides like a little roof
	for side = -1, 1, 2 do
		for i = 0, 5 do
			piece("Canopy", V(9 / 6 + 0.05, 0.3, 2.9), CFrame.new(-4.5 + 9 / 6 * (i + 0.5), FLOOR_Y + 9.4, side * 1.3) * CFrame.Angles(math.rad(side * 24), 0, 0), if i % 2 == 0 then RGB(255, 110, 170) else WHITE)
		end
	end
	local sign = piece("Sign", V(9, 1.8, 0.3), CFrame.new(0, FLOOR_Y + 10.9, 0), SIGN_BACK)
	neonText(sign, Enum.NormalId.Front, "TOTALLY TWISTED", NEON_YELLOW, Enum.Font.Kalam)
	neonText(sign, Enum.NormalId.Back, "TOTALLY TWISTED", NEON_YELLOW, Enum.Font.Kalam)
	addLight(sign, NEON_YELLOW, 16, 1.2)
	-- Pretzels on the cart
	for i = -1, 1 do
		local center = spot:PointToWorldSpace(V(i * 2.4, FLOOR_Y + 4.65, 0))
		ring(model, "Pretzel", center, 0.6, 8, Vector2.new(0.32, 0.3), RGB(170, 100, 45))
		box(model, "Pretzel", V(1.3, 0.3, 0.3), CFrame.new(center) * CFrame.Angles(0, math.rad(30 + i * 40), 0), RGB(170, 100, 45), nil, { CanCollide = false })
	end
end

-- Lockers by the entrance: walk up to them to change your loadout
local function lockers(parent: Instance, x0: number)
	local model = folder(parent, "Lockers")
	local colors = { RGB(255, 140, 190), RGB(90, 200, 220), RGB(255, 210, 90), RGB(170, 130, 255), RGB(110, 220, 150), RGB(255, 160, 90) }
	local z = HALF_Z - 1.4
	local middle: Part? = nil
	for i = 1, 6 do
		local x = x0 + (i - 1) * 2.6
		local locker = box(model, "Locker", V(2.5, 8, 2.4), CFrame.new(x, FLOOR_Y + 4, z), colors[i], Enum.Material.Metal)
		for v = 0, 2 do
			box(model, "Vent", V(1.6, 0.12, 0.05), CFrame.new(x, FLOOR_Y + 7 - v * 0.35, z - 1.23), RGB(40, 40, 50), nil, { CanCollide = false })
		end
		box(model, "Handle", V(0.15, 0.8, 0.15), CFrame.new(x + 0.8, FLOOR_Y + 4.2, z - 1.28), CHROME, Enum.Material.Metal)
		if i == 3 then
			middle = locker
		end
	end
	local sign = box(model, "LockerSign", V(15, 2.6, 0.4), CFrame.new(x0 + 6.5, FLOOR_Y + 10, HALF_Z - 1), SIGN_BACK)
	neonText(sign, Enum.NormalId.Front, "LOADOUT", NEON_CYAN, Enum.Font.Michroma)
	neonFrame(model, CFrame.new(x0 + 6.5, FLOOR_Y + 10, HALF_Z - 1.25), 15.6, 3.2, NEON_CYAN)
	if middle then
		menuPrompt(middle, V(1.3, 0, -2), "Loadout", "Change loadout", "Lockers")
	end
end

-- HIGH SCORES board: the highest levels in this server, updated every few seconds
local function highScores(parent: Instance, x: number)
	local model = folder(parent, "HighScores")
	local board = box(model, "HighScoreBoard", V(15, 9.5, 0.4), CFrame.new(x, FLOOR_Y + 6.5, HALF_Z - 1), SIGN_BACK)
	neonFrame(model, CFrame.new(x, FLOOR_Y + 6.5, HALF_Z - 1.25), 15.6, 10.1, NEON_PINK)
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	gui.CanvasSize = Vector2.new(450, 285)
	gui.LightInfluence = 0
	gui.Brightness = 2
	gui.Parent = board
	local function line(y: number, height: number, color: Color3, alignment: Enum.TextXAlignment): TextLabel
		local label = Instance.new("TextLabel")
		label.BackgroundTransparency = 1
		label.Position = UDim2.fromOffset(20, y)
		label.Size = UDim2.fromOffset(410, height)
		label.Font = Enum.Font.Arcade
		label.TextScaled = true
		label.TextColor3 = color
		label.TextXAlignment = alignment
		label.Text = ""
		label.Parent = gui
		return label
	end
	line(8, 44, NEON_YELLOW, Enum.TextXAlignment.Center).Text = "HIGH SCORES"
	local names, levels = {}, {}
	for i = 1, 7 do
		names[i] = line(56 + (i - 1) * 32, 26, if i == 1 then NEON_CYAN else WHITE, Enum.TextXAlignment.Left)
		levels[i] = line(56 + (i - 1) * 32, 26, NEON_PINK, Enum.TextXAlignment.Right)
	end
	task.spawn(function()
		while board.Parent do
			local list = {}
			for _, player in Players:GetPlayers() do
				local level = player:GetAttribute("Level")
				local xp = player:GetAttribute("XP")
				table.insert(list, {
					Name = player.DisplayName,
					Level = if typeof(level) == "number" then level else 1,
					XP = if typeof(xp) == "number" then xp else 0,
				})
			end
			table.sort(list, function(a, b)
				if a.Level ~= b.Level then
					return a.Level > b.Level
				end
				return a.XP > b.XP
			end)
			for i = 1, 7 do
				local entry = list[i]
				names[i].Text = if entry then string.format("%d. %s", i, string.upper(string.sub(entry.Name, 1, 14))) else ""
				levels[i].Text = if entry then "LV " .. entry.Level else ""
			end
			task.wait(5)
		end
	end)
end

---------------------------------------------------------------- Synthwave mural

-- A sunset over neon mountains and a glowing grid, drawn on the north wall
local function mural(part: BasePart, width: number, height: number)
	local pps = 16
	local w, h = width * pps, height * pps
	local horizon = math.floor(h * 0.62)
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Back
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = pps
	gui.LightInfluence = 0
	gui.Brightness = 1.4
	gui.Parent = part
	local function frame(x: number, y: number, sizeX: number, sizeY: number, color: Color3, z: number, rotation: number?): Frame
		local f = Instance.new("Frame")
		f.BorderSizePixel = 0
		f.BackgroundColor3 = color
		f.AnchorPoint = Vector2.new(0.5, 0.5)
		f.Position = UDim2.fromOffset(x, y)
		f.Size = UDim2.fromOffset(sizeX, sizeY)
		f.Rotation = rotation or 0
		f.ZIndex = z
		f.Parent = gui
		return f
	end
	local function gradient(f: Frame, keypoints: { ColorSequenceKeypoint })
		local g = Instance.new("UIGradient")
		g.Color = ColorSequence.new(keypoints)
		g.Rotation = 90
		g.Parent = f
	end

	-- Sky, getting warmer down to the horizon
	local sky = frame(w / 2, horizon / 2, w, horizon, WHITE, 1)
	local skyTop, skyMid, skyLow = RGB(25, 10, 60), RGB(140, 30, 130), RGB(255, 110, 120)
	gradient(sky, {
		ColorSequenceKeypoint.new(0, skyTop),
		ColorSequenceKeypoint.new(0.55, skyMid),
		ColorSequenceKeypoint.new(1, skyLow),
	})
	local random = Random.new(1986)
	for _ = 1, 40 do
		frame(random:NextNumber(4, w - 4), random:NextNumber(4, horizon * 0.45), 3, 3, WHITE, 2)
	end

	-- The sun, striped across its bottom half
	local sunSize = math.floor(h * 0.62)
	local sunY = math.floor(h * 0.4)
	local sun = frame(w / 2, sunY, sunSize, sunSize, WHITE, 3)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.5, 0)
	corner.Parent = sun
	gradient(sun, {
		ColorSequenceKeypoint.new(0, RGB(255, 235, 100)),
		ColorSequenceKeypoint.new(1, RGB(255, 70, 150)),
	})
	for i = 0, 4 do
		local y = sunY + sunSize * 0.08 + i * sunSize * 0.085
		local thickness = 3 + i * 2.5
		local t = math.clamp(y / horizon, 0, 1)
		local color = if t < 0.55 then skyTop:Lerp(skyMid, t / 0.55) else skyMid:Lerp(skyLow, (t - 0.55) / 0.45)
		frame(w / 2, y, sunSize + 8, thickness, color, 4)
	end

	-- Mountains: diamonds with neon edges, half hidden by the ground
	for _, mountain in { { 0.17, 0.62 }, { 0.29, 0.42 }, { 0.75, 0.66 }, { 0.87, 0.45 } } do
		local size = h * mountain[2]
		local peak = frame(w * mountain[1], horizon, size, size, RGB(45, 12, 75), 5, 45)
		local edge = Instance.new("UIStroke")
		edge.Color = NEON_PINK
		edge.Thickness = 3
		edge.Parent = peak
	end

	-- The ground, with a glowing grid running off to the horizon
	frame(w / 2, horizon + (h - horizon) / 2, w, h - horizon, RGB(20, 4, 40), 6)
	frame(w / 2, horizon, w, 3, NEON_PINK, 8)
	for k = 1, 7 do
		local y = horizon + (h - horizon) * (k / 7) ^ 1.8
		frame(w / 2, y, w, 2 + k * 0.4, NEON_PINK, 7)
	end
	for j = -8, 8 do
		local bottomX = w / 2 + j * w / 9
		local dx, dy = bottomX - w / 2, h - horizon
		local length = math.sqrt(dx * dx + dy * dy)
		frame(w / 2 + dx / 2, horizon + dy / 2, length, 2, NEON_PINK, 7, math.deg(math.atan2(dy, dx)))
	end

	-- Palm tree shadows at the sides
	for _, side in { { 0.07, 1 }, { 0.93, -1 } } do
		local x = w * side[1]
		local lean = side[2]
		local trunkTop = Vector2.new(x + lean * w * 0.02, h * 0.22)
		local trunkBottom = Vector2.new(x, h)
		local dx, dy = trunkTop.X - trunkBottom.X, trunkTop.Y - trunkBottom.Y
		frame((trunkTop.X + trunkBottom.X) / 2, (trunkTop.Y + trunkBottom.Y) / 2, math.sqrt(dx * dx + dy * dy), 12, RGB(12, 4, 24), 9, math.deg(math.atan2(dy, dx)))
		for i = 0, 6 do
			local angle = math.rad(-175 + i * 28)
			local length = h * 0.2
			local leaf = frame(trunkTop.X + math.cos(angle) * length / 2, trunkTop.Y + math.sin(angle) * length / 2 + length * 0.12, length, 14, RGB(12, 4, 24), 9, math.deg(angle) + (if math.cos(angle) > 0 then 18 else -18))
			local round = Instance.new("UICorner")
			round.CornerRadius = UDim.new(0.5, 0)
			round.Parent = leaf
		end
	end
end

---------------------------------------------------------------- The room

function Lobby.build()
	local old = workspace:FindFirstChild("Lobby")
	if old then
		old:Destroy()
	end
	-- The Baseplate template comes with a spawn in the middle; remove it so
	-- everyone starts in the lobby.
	for _, child in workspace:GetChildren() do
		if child:IsA("SpawnLocation") then
			child:Destroy()
		end
	end

	local lobbyFolder = Instance.new("Folder")
	lobbyFolder.Name = "Lobby"
	lobbyFolder.Parent = workspace

	-- Build the room around (0, 0, 0) first, then slide it to Lobby.Origin
	local model = Instance.new("Model")
	model.Name = "Room"
	model.Parent = lobbyFolder

	------------------------------------------------ Floor, walls, ceiling
	box(model, "Floor", V(HALF_X * 2 + 4, 1, HALF_Z * 2 + 4), CFrame.new(0, FLOOR_Y - 0.5, 0), PASTEL_FLOOR, Enum.Material.Marble)
	box(model, "Plaza", V(PLAZA_X * 2, 0.1, PLAZA_Z * 2), CFrame.new(0, FLOOR_Y + 0.05, 0), WHITE, Enum.Material.Marble, { CanCollide = false })
	local tiles = folder(model, "Tiles")
	for ix = 0, PLAZA_X * 2 / 10 - 1 do
		for iz = 0, PLAZA_Z * 2 / 10 - 1 do
			if (ix + iz) % 2 == 0 then
				box(tiles, "Tile", V(10, 0.12, 10), CFrame.new(-PLAZA_X + 10 * (ix + 0.5), FLOOR_Y + 0.06, -PLAZA_Z + 10 * (iz + 0.5)), RGB(28, 26, 34), Enum.Material.Marble, {
					CanCollide = false,
				})
			end
		end
	end
	for _, edge in { { V(PLAZA_X * 2 + 3, 0.14, 1.5), V(0, 0, -PLAZA_Z - 0.75) }, { V(PLAZA_X * 2 + 3, 0.14, 1.5), V(0, 0, PLAZA_Z + 0.75) }, { V(1.5, 0.14, PLAZA_Z * 2), V(-PLAZA_X - 0.75, 0, 0) }, { V(1.5, 0.14, PLAZA_Z * 2), V(PLAZA_X + 0.75, 0, 0) } } do
		box(model, "PlazaEdge", edge[1], CFrame.new(edge[2] + V(0, FLOOR_Y + 0.07, 0)), TEAL, Enum.Material.Marble, { CanCollide = false })
	end

	MapKit.walls(model, HALF_X, HALF_Z, HEIGHT, WALL_PURPLE)
	-- Teal along the bottom of the walls, with neon stripes above and up high
	for _, wall in { { V(0, 0, -HALF_Z), V(0, 0, 1), HALF_X * 2 }, { V(0, 0, HALF_Z), V(0, 0, -1), HALF_X * 2 }, { V(-HALF_X, 0, 0), V(1, 0, 0), HALF_Z * 2 }, { V(HALF_X, 0, 0), V(-1, 0, 0), HALF_Z * 2 } } do
		local inward: Vector3 = wall[2]
		local function band(y: number, height: number, depth: number, color: Color3, material: Enum.Material?)
			local center = wall[1] + inward * (depth / 2) + V(0, y, 0)
			box(model, "WallBand", V(wall[3], height, depth), CFrame.lookAt(center, center + inward), color, material, {
				CanCollide = false,
				CastShadow = false,
			})
		end
		band(FLOOR_Y + 2.5, 5, 0.4, TEAL)
		band(FLOOR_Y + 5.4, 0.5, 0.6, NEON_PINK, Enum.Material.Neon)
		band(TOP - 3, 0.5, 0.6, NEON_CYAN, Enum.Material.Neon)
	end

	-- Ceiling around a big skylight over the fountain
	local function slab(x0: number, x1: number, z0: number, z1: number)
		box(model, "Ceiling", V(x1 - x0, 1, z1 - z0), CFrame.new((x0 + x1) / 2, TOP + 0.5, (z0 + z1) / 2), CEILING)
	end
	slab(-HALF_X - 2, HALF_X + 2, -HALF_Z - 2, -SKY_Z)
	slab(-HALF_X - 2, HALF_X + 2, SKY_Z, HALF_Z + 2)
	slab(-HALF_X - 2, -SKY_X, -SKY_Z, SKY_Z)
	slab(SKY_X, HALF_X + 2, -SKY_Z, SKY_Z)
	box(model, "Skylight", V(SKY_X * 2, 0.4, SKY_Z * 2), CFrame.new(0, TOP + 0.8, 0), RGB(190, 220, 255), Enum.Material.Glass, {
		Transparency = 0.6,
		CastShadow = false,
	})
	for x = -SKY_X + 10, SKY_X - 10, 10 do
		box(model, "SkylightBeam", V(0.6, 0.8, SKY_Z * 2), CFrame.new(x, TOP + 0.5, 0), WHITE)
	end
	for z = -SKY_Z + 10, SKY_Z - 10, 10 do
		box(model, "SkylightBeam", V(SKY_X * 2, 0.8, 0.6), CFrame.new(0, TOP + 0.5, z), WHITE)
	end
	neonFrame(model, CFrame.new(0, TOP - 0.2, 0) * CFrame.Angles(math.rad(90), 0, 0), SKY_X * 2, SKY_Z * 2, NEON_PINK)
	-- A neon grid across the rest of the ceiling
	for _, z in { -70, -55, -40, 40, 55, 70 } do
		rod(model, V(-HALF_X, TOP - 0.2, z), V(HALF_X, TOP - 0.2, z), NEON_PURPLE, 0.25)
	end
	for _, x in { -95, -75, -55, 55, 75, 95 } do
		rod(model, V(x, TOP - 0.2, -HALF_Z), V(x, TOP - 0.2, HALF_Z), NEON_PURPLE, 0.25)
	end
	-- Hanging lamps
	for _, spot in { V(-75, 0, -40), V(-75, 0, 40), V(75, 0, 40), V(-35, 0, 55), V(35, 0, 55), V(-20, 0, -55), V(30, 0, -55) } do
		local lamp = box(model, "Lamp", V(2.4, 2.4, 2.4), CFrame.new(spot.X, TOP - 7, spot.Z), RGB(255, 240, 215), Enum.Material.Neon, {
			Shape = Enum.PartType.Ball,
			CanCollide = false,
			CastShadow = false,
		})
		rod(model, V(spot.X, TOP - 5.9, spot.Z), V(spot.X, TOP, spot.Z), RGB(40, 40, 50), 0.12, Enum.Material.Metal)
		addLight(lamp, RGB(255, 225, 190), 55, 1.2)
	end

	------------------------------------------------ North wall: neon title over a sunset
	local title = box(model, "Title", V(72, 7.5, 0.4), CFrame.new(0, FLOOR_Y + 31, -HALF_Z + 1), SIGN_BACK)
	neonText(title, Enum.NormalId.Back, "FOOD FIGHT", NEON_PINK, Enum.Font.LuckiestGuy)
	neonFrame(model, CFrame.new(0, FLOOR_Y + 31, -HALF_Z + 1.25), 72.6, 8.1, NEON_CYAN)
	addLight(title, NEON_PINK, 30, 2)
	local muralWall = box(model, "Mural", V(68, 23, 0.4), CFrame.new(0, FLOOR_Y + 14.5, -HALF_Z + 1), RGB(20, 4, 40))
	mural(muralWall, 68, 23)
	neonFrame(model, CFrame.new(0, FLOOR_Y + 14.5, -HALF_Z + 1.25), 68.6, 23.6, NEON_PURPLE)

	------------------------------------------------ Food stalls
	for i, z in { -60, -30, 0, 30, 60 } do
		stall(model, CFrame.new(-HALF_X + 7, 0, z) * CFrame.Angles(0, math.rad(-90), 0), STALLS[i])
	end
	for i, z in { 4, 33, 62 } do
		stall(model, CFrame.new(HALF_X - 7, 0, z) * CFrame.Angles(0, math.rad(90), 0), STALLS[5 + i])
	end
	pretzelCart(model, CFrame.new(78, 0, 22) * CFrame.Angles(0, math.rad(90), 0))

	------------------------------------------------ Plaza: fountain, palms and tables
	fountain(model)
	local palms = { V(-26, 0, -26), V(26, 0, -26), V(-26, 0, 26), V(26, 0, 26), V(-54, 0, -44), V(54, 0, -44), V(-54, 0, 44), V(54, 0, 44), V(-28, 0, 50), V(28, 0, 50) }
	for i, spot in palms do
		palm(model, spot, i)
	end
	local chairColors = { RGB(255, 120, 180), RGB(60, 200, 200), RGB(255, 210, 80), RGB(170, 120, 255) }
	local tables = { V(-42, 0, -30), V(-42, 0, -10), V(-42, 0, 10), V(-42, 0, 30), V(42, 0, -30), V(42, 0, -10), V(42, 0, 10), V(42, 0, 30), V(-14, 0, -40), V(14, 0, -40) }
	for i, spot in tables do
		MapKit.diningTable(model, V(spot.X, FLOOR_Y, spot.Z), chairColors[i % #chairColors + 1])
	end

	------------------------------------------------ Arcade and diner corner
	arcade(model)
	diner(model)

	------------------------------------------------ South wall: entrance, spawn, help and practice boxes
	-- Glass doors with daylight behind them
	box(model, "Daylight", V(30, 13, 0.2), CFrame.new(0, FLOOR_Y + 6.5, HALF_Z - 0.2), RGB(200, 225, 255), Enum.Material.Neon, { CastShadow = false })
	for i = 0, 3 do
		box(model, "Door", V(7, 12, 0.3), CFrame.new(-11.25 + i * 7.5, FLOOR_Y + 6, HALF_Z - 0.7), RGB(170, 220, 255), Enum.Material.Glass, {
			Transparency = 0.45,
			CastShadow = false,
		})
	end
	for i = 0, 4 do
		box(model, "DoorFrame", V(0.8, 13, 0.9), CFrame.new(-15 + i * 7.5, FLOOR_Y + 6.5, HALF_Z - 0.7), CHROME, Enum.Material.Metal)
	end
	box(model, "DoorFrame", V(31, 1, 0.9), CFrame.new(0, FLOOR_Y + 13, HALF_Z - 0.7), CHROME, Enum.Material.Metal)
	local open = box(model, "EntranceSign", V(26, 4.5, 0.4), CFrame.new(0, FLOOR_Y + 17, HALF_Z - 1), SIGN_BACK)
	neonText(open, Enum.NormalId.Front, "OPEN LATE", NEON_CYAN, Enum.Font.Kalam)
	neonFrame(model, CFrame.new(0, FLOOR_Y + 17, HALF_Z - 1.25), 26.6, 5.1, NEON_PINK)

	lockers(model, -32.3)
	highScores(model, 24.5)

	-- Spawn pad, with a neon square around it
	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "LobbySpawn"
	spawn.Anchored = true
	spawn.Neutral = true
	spawn.Duration = 0 -- no force field in the lobby
	spawn.Size = V(12, 0.4, 12)
	spawn.CFrame = CFrame.new(0, FLOOR_Y + 0.2, 60) -- facing north, toward the fountain
	spawn.Color = RGB(255, 140, 200)
	spawn.Material = Enum.Material.SmoothPlastic
	spawn.TopSurface = Enum.SurfaceType.Smooth
	spawn.Parent = model
	neonFrame(model, CFrame.new(0, FLOOR_Y + 0.3, 60) * CFrame.Angles(math.rad(90), 0, 0), 13, 13, NEON_CYAN)

	-- What to press, on a banner hanging between the spawn and the fountain
	local banner = box(model, "HelpBanner", V(46, 5.5, 0.4), CFrame.new(0, FLOOR_Y + 23, 36), SIGN_BACK)
	neonText(banner, Enum.NormalId.Back, "V: VOTE    B: STORE    L: LOADOUT", NEON_YELLOW, Enum.Font.FredokaOne)
	neonText(banner, Enum.NormalId.Front, "ALL THE KEYS: SETTINGS > CONTROLS", NEON_CYAN, Enum.Font.FredokaOne)
	neonFrame(model, CFrame.new(0, FLOOR_Y + 23, 36.25), 46.6, 6.1, NEON_PINK)
	neonFrame(model, CFrame.new(0, FLOOR_Y + 23, 35.75), 46.6, 6.1, NEON_PINK)
	for side = -1, 1, 2 do
		rod(model, V(side * 20, FLOOR_Y + 25.75, 36), V(side * 20, TOP, 36), RGB(40, 40, 50), 0.15, Enum.Material.Metal)
	end

	-- Practice boxes: each one is taller, so you need a dash (Hot Sauce
	-- perk) or a double jump (Jumping Beans perk) to get up
	for side = -1, 1, 2 do
		for i = 1, 4 do
			local height = 3 * i
			local x = side * (36 + (i - 1) * 9)
			local color = RGB(120, 200, 255):Lerp(RGB(255, 120, 210), i / 4)
			box(model, "PracticeBox", V(6, height, 6), CFrame.new(x, FLOOR_Y + height / 2, HALF_Z - 8), color)
			rod(model, V(x - 3, FLOOR_Y + height - 0.15, HALF_Z - 11.1), V(x + 3, FLOOR_Y + height - 0.15, HALF_Z - 11.1), NEON_CYAN, 0.25)
		end
		local practice = box(model, "PracticeSign", V(24, 4, 0.4), CFrame.new(side * 49.5, FLOOR_Y + 20, HALF_Z - 1), SIGN_BACK)
		neonText(practice, Enum.NormalId.Front, "JUMP PRACTICE", NEON_GREEN, Enum.Font.Michroma)
		neonFrame(model, CFrame.new(side * 49.5, FLOOR_Y + 20, HALF_Z - 1.25), 24.6, 4.6, NEON_GREEN)
	end

	MapKit.addExtras(model, "Lobby") -- models made in Studio for the lobby

	model.WorldPivot = CFrame.new() -- so moving the pivot moves everything by exactly Lobby.Origin
	model:PivotTo(CFrame.new(Lobby.Origin))
end

return Lobby
