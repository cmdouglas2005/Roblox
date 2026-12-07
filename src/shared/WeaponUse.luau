-- WeaponUse: how each food weapon is used, the way you'd really use that
-- food: the hand move for each shot (Action) and what flies out (Shot).
-- Damage, fire rate and so on are in WeaponConfig; this is only the look
-- and feel.
--
-- Action (the move you see in first person, see client/Viewmodel):
--   "Squeeze"  squeeze it in your fist: parts marked Squeeze in WeaponLooks
--              squish in, and stay squeezed while you keep firing
--   "Throw"    your left hand holds the box (its look has Hand = "Left") and
--              your right hand throws one piece at a time. Throw = "Flick"
--              (sidearm, like a throwing knife) or "Overhand" (like a rock)
--   "Spear"    you throw the whole thing, then a new one comes up
--   "Flick"    a quick flick of the wrist (pepperonis, chips, chopsticks)
--   "Toss"     jerk it forward and up (popcorn, ice cream, crumbs)
--   "Shake"    shake it down and up (salt)
--   "Spin"     it spins while you fire (a pizza on your finger)
--   "Blow"     a puff through a straw or a tube
--   "Kick"     a launcher's kick (the bazooka burrito)
--
-- Shot (what everyone sees fly from the food to where it hits):
--   Stream(color, width)   a squirt of sauce. Fired fast, the squirts join
--                          into one stream
--   Bits(shape, size, colors, spin, count)   pieces of food
--     shape: "Ball", "Disc" (flat and round), "Chip" (a triangle),
--            "Stick", "Chunk" (a little block), "Grain" (tiny bits),
--            "Skewer" (a stick with food on it)
--     size:  a number (about how many studs across) or a Vector3
--     colors: a list; each piece picks one at random
--     spin:  "Tumble" (end over end), "Flat" (like a frisbee), "None"
--     count: pieces per shot (default 1)
-- Thrown weapons (Kind = "thrown" in WeaponConfig) use Shot for the piece
-- you throw, plus Stick = true (it sticks in walls, like a knife) or
-- Bounce = number of bounces (like a rock).
-- Flash = false: no muzzle flash (sauces and straws don't flash).
-- Kick: how much the camera kicks (1 = like a gun).

local WeaponUse = {}

local function c(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end

local function Stream(color: Color3, width: number)
	return { Style = "Stream", Color = color, Width = width }
end

local function Bits(shape: string, size: any, colors: { Color3 }, spin: string?, count: number?)
	local vector = if typeof(size) == "Vector3" then size else Vector3.one * size
	return { Style = "Bits", Shape = shape, Size = vector, Colors = colors, Spin = spin or "Tumble", Count = count or 1 }
end

local KETCHUP = c(185, 18, 12)
local MUSTARD = c(240, 195, 25)
local PICKLE = { c(110, 170, 60), c(95, 150, 50) }
local PEPPERONI = { c(190, 45, 40), c(170, 35, 30) }
local POPCORN = { c(255, 250, 225), c(255, 240, 190), c(250, 230, 160) }
local CANDY = { c(255, 90, 170), c(80, 170, 255), c(255, 220, 60), c(110, 220, 90), c(180, 100, 255) }

WeaponUse.List = {
	---------------------------------------------------------------- Primary
	["Cheeseburger"] = { Action = "Squeeze", Shot = Bits("Disc", Vector3.new(0.1, 0.5, 0.5), PICKLE, "Flat") },
	["Ketchup Bottle"] = { Action = "Squeeze", Shot = Stream(KETCHUP, 0.26), Flash = false, Kick = 0.45 },
	["Boba Tea"] = {
		Action = "Blow",
		Shot = Bits("Ball", 0.32, { c(45, 28, 22), c(65, 40, 30) }, "None"),
		Flash = false,
		Kick = 0.4,
	},
	["Footlong Hot Dog"] = { Action = "Squeeze", Shot = Bits("Stick", Vector3.new(0.32, 0.32, 1.1), { c(190, 70, 50) }, "None") },
	["Popcorn Bucket"] = { Action = "Toss", Shot = Bits("Ball", 0.38, POPCORN, "Tumble"), Flash = false },
	["Pepperoni Pizza"] = { Action = "Flick", Shot = Bits("Disc", Vector3.new(0.08, 0.48, 0.48), PEPPERONI, "Flat"), Flash = false },
	["Taco"] = {
		Action = "Squeeze",
		Shot = Bits("Chunk", 0.26, { c(110, 190, 60), c(255, 200, 40), c(130, 80, 45), c(220, 50, 40) }, "Tumble", 2),
		Flash = false,
	},
	["Orange Chicken"] = {
		Action = "Flick",
		Shot = Bits("Ball", Vector3.new(0.42, 0.34, 0.38), { c(240, 120, 30), c(230, 105, 25) }, "Tumble"),
		Flash = false,
	},
	["French Fry Carton"] = {
		Action = "Throw",
		Throw = "Flick",
		Shot = Bits("Stick", Vector3.new(0.17, 0.17, 1.05), { c(255, 210, 80), c(250, 200, 70) }, "Tumble"),
		Stick = true,
		Flash = false,
		Kick = 0.3,
	},
	["Chicken Nugget Box"] = {
		Action = "Throw",
		Throw = "Overhand",
		Shot = Bits("Ball", Vector3.new(0.6, 0.42, 0.5), { c(215, 150, 60), c(205, 140, 55) }, "Tumble"),
		Bounce = 2,
		Flash = false,
		Kick = 0.35,
	},
	["Hard-Shell Taco"] = {
		Action = "Toss",
		Shot = Bits("Chip", 0.34, { c(240, 200, 90), c(230, 185, 70), c(200, 50, 40) }, "Tumble"),
		Flash = false,
	},
	["Fortune Cookie"] = {
		Action = "Toss",
		Shot = Bits("Chip", 0.32, { c(230, 180, 100), c(215, 160, 85), c(250, 250, 245) }, "Tumble"),
		Flash = false,
	},
	["Waffle Cone"] = {
		Action = "Toss",
		Shot = Bits("Ball", 0.42, { c(255, 175, 200), c(250, 245, 230), c(150, 95, 60) }, "None"),
		Flash = false,
	},
	["Double-Barrel Corn Dog"] = {
		Action = "Toss",
		Shot = Bits("Chunk", 0.24, { c(220, 160, 70), c(200, 140, 60), c(250, 210, 60) }, "Tumble"),
		Flash = false,
	},
	["Churro"] = {
		Action = "Blow",
		Shot = Bits("Stick", Vector3.new(0.14, 0.14, 0.7), { c(225, 165, 95) }, "None"),
		Flash = false,
		Kick = 0.6,
	},
	["Shish Kebab"] = {
		Action = "Spear",
		Shot = Bits("Skewer", Vector3.new(0.45, 0.45, 3.6), { c(140, 80, 50), c(80, 170, 60), c(220, 60, 40) }, "None"),
		Stick = true,
		Flash = false,
		Kick = 0.5,
	},

	---------------------------------------------------------------- Secondary
	["Mustard Bottle"] = { Action = "Squeeze", Shot = Stream(MUSTARD, 0.22), Flash = false, Kick = 0.6 },
	["Hot Sauce Bottle"] = { Action = "Squeeze", Shot = Stream(c(215, 55, 15), 0.18), Flash = false, Kick = 0.6 },
	["Juice Box"] = { Action = "Squeeze", Shot = Stream(c(255, 165, 35), 0.15), Flash = false, Kick = 0.5 },
	["Soy Sauce Dispenser"] = { Action = "Squeeze", Shot = Stream(c(70, 35, 20), 0.15), Flash = false, Kick = 0.6 },
	["Wasabi Tube"] = { Action = "Squeeze", Shot = Stream(c(125, 190, 60), 0.36), Flash = false, Kick = 0.8 },
	["Coffee Cup"] = { Action = "Toss", Shot = Stream(c(105, 65, 35), 0.42), Flash = false },
	["Candy Dispenser"] = { Action = "Squeeze", Shot = Bits("Ball", 0.24, CANDY, "None"), Flash = false, Kick = 0.5 },
	["Whipped Cream Can"] = { Action = "Squeeze", Shot = Stream(c(252, 250, 245), 0.32), Flash = false, Kick = 0.4 },
	["Mini Corn Dog"] = {
		Action = "Toss",
		Shot = Bits("Stick", Vector3.new(0.24, 0.24, 0.6), { c(220, 155, 60), c(210, 145, 55) }, "Tumble"),
		Flash = false,
	},
	["Salt Shaker"] = { Action = "Shake", Shot = Bits("Grain", 0.09, { c(255, 255, 255), c(235, 235, 240) }, "None", 3), Flash = false },
	["Bucket of Chicken"] = {
		Action = "Flick",
		Shot = Bits("Stick", Vector3.new(0.32, 0.32, 0.75), { c(200, 130, 50), c(185, 115, 45) }, "Tumble"),
		Flash = false,
	},
	["Whole Pizza"] = { Action = "Spin", Shot = Bits("Disc", Vector3.new(0.08, 0.46, 0.46), PEPPERONI, "Flat"), Flash = false },
	["Loaded Nachos"] = {
		Action = "Flick",
		Shot = Bits("Chip", 0.4, { c(250, 200, 70), c(245, 190, 60) }, "Flat"),
		Flash = false,
	},
	["Takeout Box"] = { Action = "Flick", Shot = Bits("Grain", 0.12, { c(250, 245, 225), c(235, 215, 160) }, "None", 3), Flash = false },
	["Oversized Burrito"] = { Action = "Kick" },
	["Giant Soda Cup"] = { Action = "Shake", Shot = Bits("Ball", 1.1, { c(90, 50, 30) }, "None") },
	["Sub Sandwich"] = { Action = "Kick", Shot = Bits("Stick", Vector3.new(0.9, 0.8, 2.6), { c(230, 180, 110) }, "Tumble") },
	["Giant Smoothie"] = { Action = "Toss", Shot = Bits("Ball", 1.2, { c(240, 110, 160) }, "None") },
	["Stuffed Calzone"] = { Action = "Toss", Shot = Bits("Chunk", Vector3.new(1.4, 0.6, 1.0), { c(225, 170, 90) }, "Tumble") },
}

-- How a weapon is used (an empty table if it's a melee weapon or an ability)
function WeaponUse.get(weaponName: string): { [string]: any }
	return WeaponUse.List[weaponName] or {}
end

---------------------------------------------------------------- Pieces of food

local function newPiece(size: Vector3, color: Color3, className: string?): BasePart
	local part = Instance.new(className or "Part") :: BasePart
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Massless = true
	part.Size = size
	part.Color = color
	part.Material = Enum.Material.SmoothPlastic
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	return part
end

-- Builds one flying piece of food from a Bits shot. Returns the parts and
-- each part's offset from the piece's middle (the piece points along -Z).
function WeaponUse.buildPiece(shot, rng: Random?): ({ BasePart }, { CFrame })
	local random = rng or Random.new()
	local colors = shot.Colors or { Color3.new(1, 1, 1) }
	local color = colors[random:NextInteger(1, #colors)]
	local size: Vector3 = shot.Size or Vector3.one * 0.3
	local shape = shot.Shape or "Ball"
	local parts: { BasePart } = {}
	local offsets: { CFrame } = {}
	if shape == "Ball" or shape == "Grain" then
		local part = newPiece(size, color)
		if math.abs(size.X - size.Y) < 0.001 and math.abs(size.Y - size.Z) < 0.001 then
			(part :: Part).Shape = Enum.PartType.Ball
		else
			local mesh = Instance.new("SpecialMesh")
			mesh.MeshType = Enum.MeshType.Sphere
			mesh.Parent = part
		end
		table.insert(parts, part)
		table.insert(offsets, CFrame.identity)
	elseif shape == "Disc" then
		-- A flat cylinder lying down, like a frisbee
		local part = newPiece(Vector3.new(size.X, size.Y, size.Z), color);
		(part :: Part).Shape = Enum.PartType.Cylinder
		table.insert(parts, part)
		table.insert(offsets, CFrame.Angles(0, 0, math.pi / 2))
	elseif shape == "Chip" then
		-- A flat triangle
		local part = newPiece(Vector3.new(0.06, size.Y, size.Z), color, "WedgePart")
		table.insert(parts, part)
		table.insert(offsets, CFrame.Angles(0, 0, math.pi / 2))
	elseif shape == "Skewer" then
		-- A metal stick with chunks of food on it
		local stick = newPiece(Vector3.new(0.1, 0.1, size.Z), Color3.fromRGB(185, 185, 195))
		stick.Material = Enum.Material.Metal
		table.insert(parts, stick)
		table.insert(offsets, CFrame.identity)
		local chunks = 5
		for i = 1, chunks do
			local z = (i - (chunks + 1) / 2) * (size.Z * 0.7 / chunks)
			local chunkColor = colors[(i - 1) % #colors + 1]
			local chunk = newPiece(Vector3.new(size.X, size.Y, size.X * 0.8), chunkColor)
			table.insert(parts, chunk)
			table.insert(offsets, CFrame.new(0, 0, z) * CFrame.Angles(0, 0, i * 0.6))
		end
	else
		-- "Stick" and "Chunk": a block
		local part = newPiece(size, color)
		table.insert(parts, part)
		table.insert(offsets, CFrame.identity)
	end
	return parts, offsets
end

return WeaponUse
