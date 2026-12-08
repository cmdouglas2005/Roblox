-- WeaponLooks: what each food weapon looks like, built from simple shapes.
-- The same model is used in your hands (first person), in other players'
-- hands, for things you throw, and for traps on the floor.
--
-- Coordinates are in studs, measured from the grip (where your right hand
-- holds it). -Z is forward (toward the muzzle), +Y is up.
--
-- Shapes:
--   Block(size, position, color)       a box
--   Ball(size, position, color)        a ball or egg shape (size can be stretched)
--   Disc(size, position, color)        a cylinder standing up: size = (width, height, width)
--   Rod(size, position, color)         a cylinder lying forward: size = (width, width, length)
--   Pill(size, position, color)        a rod with round ends: size = (width, width, length)
-- Optional last argument: { Rot = Vector3 (degrees), Mat = material, Alpha = transparency,
--   Squeeze = true (squishes when you fire, like a squeeze bottle; or a
--             Vector3 saying which of the part's own size axes squish),
--   Spin = true (spins around SpinCenter, like a pizza on your finger) }
--
-- Each look can also set:
--   Muzzle      where shots come out (relative to the grip)
--   Support     where the left hand holds it (leave out for one-handed)
--   Hold        where it sits on your screen in first person (a CFrame, camera-relative:
--               right, up, and negative = in front of you)
--   Hand        "Left" = you hold it in your left hand and your right hand
--               throws from it (fries, nuggets). The grip is then your left hand.
--   SpinCenter  the point the Spin parts turn around (relative to the grip)
--   Finger      true = a finger pokes up from your fist to SpinCenter (first person)
--
-- YOUR OWN MODELS (made in Studio, by Ropilot, in Blender, or from the
-- Creator Store): put a Model named exactly like the weapon, for example
-- "Cheeseburger", in ReplicatedStorage > FoodFightModels > Weapons. It is used
-- instead of the shapes below: in first person, in everyone's hands, when
-- thrown and as a trap. Rojo never touches that folder, but it lives in your
-- place file, so save the place after adding models (Ctrl+S).
-- In the model you can add Attachments (on any part) named:
--   Grip     where the right hand holds it. Its front (-Z) points where you shoot.
--   Muzzle   where shots come out
--   Support  where the left hand holds it
-- Without a Grip, the model's pivot is the grip (so set the pivot's front to
-- face forward). Optional attributes on the model:
--   Scale    number, resizes it (0.5 = half size)
--   Hold     CFrame, where it sits on your screen (like Hold above)
-- Scripts inside these models are removed, so they can't do anything.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local WeaponLooks = {}

local V = Vector3.new
local function c(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end

local function shape(kind: string)
	return function(size: Vector3, position: Vector3, color: Color3, options: { [string]: any }?)
		local o = options or {}
		return {
			Kind = kind,
			Size = size,
			Pos = position,
			Color = color,
			Rot = o.Rot,
			Mat = o.Mat,
			Alpha = o.Alpha,
			Squeeze = o.Squeeze,
			Spin = o.Spin,
		}
	end
end
local Block = shape("Block")
local Ball = shape("Ball")
local Disc = shape("Disc")
local Rod = shape("Rod")
local Pill = shape("Pill")

local GRIP = V(0.3, 0.85, 0.4)

WeaponLooks.Models = {
	---------------------------------------------------------------- Primary
	["Cheeseburger"] = {
		-- Turned in a little and held low, so the pickle barrel shows past the bun
		Hold = CFrame.new(1.1, -1.35, -1.8) * CFrame.Angles(0, math.rad(20), 0) * CFrame.Angles(math.rad(5), 0, 0),
		Muzzle = V(0, 0.86, -2.5),
		Support = V(0, 0.55, -1.6),
		Parts = {
			Block(GRIP, V(0, 0, 0), c(120, 80, 40)),
			Disc(V(1.3, 0.32, 1.3), V(0, 0.58, -0.55), c(225, 150, 70)),
			Disc(V(1.45, 0.28, 1.45), V(0, 0.86, -0.55), c(110, 60, 35)),
			Block(V(1.35, 0.07, 1.35), V(0, 1.02, -0.55), c(255, 200, 40), { Rot = V(0, 45, 0) }),
			Disc(V(1.55, 0.07, 1.55), V(0, 1.07, -0.55), c(110, 190, 60)),
			Ball(V(1.35, 0.7, 1.35), V(0, 1.3, -0.55), c(230, 160, 75)),
			Ball(V(0.14, 0.08, 0.14), V(0.25, 1.6, -0.4), c(255, 250, 230)),
			Ball(V(0.14, 0.08, 0.14), V(-0.2, 1.6, -0.7), c(255, 250, 230)),
			Ball(V(0.14, 0.08, 0.14), V(0.05, 1.62, -0.85), c(255, 250, 230)),
			Rod(V(0.24, 0.24, 1.2), V(0, 0.86, -1.8), c(110, 170, 60)),
			Rod(V(0.34, 0.34, 0.15), V(0, 0.86, -2.4), c(80, 130, 45)),
			Block(V(0.22, 0.22, 0.8), V(0, 0.62, 0.55), c(250, 210, 70)),
			Block(V(0.2, 0.2, 0.7), V(0.12, 0.76, 0.5), c(255, 225, 95)),
		},
	},
	["Ketchup Bottle"] = {
		-- A squeeze bottle in your fist, nozzle forward: squeeze it to squirt
		Hold = CFrame.new(1.0, -1.1, -1.75) * CFrame.Angles(math.rad(3), math.rad(14), math.rad(-4)),
		Muzzle = V(-0.32, 0.18, -2.3),
		Support = V(-0.32, -0.32, -0.95),
		Parts = {
			Rod(V(0.95, 0.95, 1.9), V(-0.32, 0.18, -0.35), c(205, 22, 22), { Squeeze = true }),
			Rod(V(0.97, 0.97, 0.7), V(-0.32, 0.18, -0.2), c(250, 240, 220), { Squeeze = true }),
			Ball(V(0.95, 0.95, 0.5), V(-0.32, 0.18, -1.3), c(205, 22, 22), { Squeeze = true }),
			Rod(V(0.62, 0.62, 0.3), V(-0.32, 0.18, -1.55), c(250, 250, 245)),
			Rod(V(0.36, 0.36, 0.25), V(-0.32, 0.18, -1.8), c(250, 250, 245)),
			Rod(V(0.18, 0.18, 0.35), V(-0.32, 0.18, -2.05), c(250, 250, 245)),
			Ball(V(0.13, 0.13, 0.13), V(-0.32, 0.13, -2.24), c(205, 22, 22)),
		},
	},
	["Boba Tea"] = {
		-- Milk tea with tapioca pearls: squeeze the cup and they shoot out of
		-- the straw
		Hold = CFrame.new(1.0, -1.25, -1.7) * CFrame.Angles(math.rad(-8), math.rad(12), math.rad(-4)),
		Muzzle = V(-0.3, 2.54, -1.62),
		Support = V(-0.75, 0.1, -0.5),
		Parts = {
			Disc(V(1.05, 1.7, 1.05), V(-0.3, 0.45, -0.35), c(225, 190, 150), { Alpha = 0.25, Squeeze = true }),
			Ball(V(0.26, 0.26, 0.26), V(-0.05, -0.2, -0.2), c(45, 28, 25)),
			Ball(V(0.26, 0.26, 0.26), V(-0.52, -0.2, -0.25), c(45, 28, 25)),
			Ball(V(0.26, 0.26, 0.26), V(-0.25, -0.2, -0.62), c(45, 28, 25)),
			Ball(V(0.26, 0.26, 0.26), V(-0.45, -0.05, -0.52), c(45, 28, 25)),
			Ball(V(0.26, 0.26, 0.26), V(-0.08, -0.02, -0.5), c(45, 28, 25)),
			Ball(V(0.26, 0.26, 0.26), V(-0.3, -0.18, -0.05), c(45, 28, 25)),
			Ball(V(1.08, 0.32, 1.08), V(-0.3, 1.3, -0.35), c(245, 245, 250), { Alpha = 0.35 }),
			Disc(V(1.12, 0.08, 1.12), V(-0.3, 1.3, -0.35), c(245, 245, 250)),
			Rod(V(0.27, 0.27, 2.4), V(-0.3, 1.52, -0.99), c(255, 120, 175), { Rot = V(58, 0, 0) }),
		},
	},
	["Bucket of Chicken"] = {
		-- A bucket of fried chicken: fling drumsticks out of it
		Hold = CFrame.new(1.05, -1.4, -1.85) * CFrame.Angles(math.rad(-12), math.rad(10), math.rad(-4)),
		Muzzle = V(-0.1, 1.9, -0.7),
		Support = V(-0.85, 0.35, -0.4),
		Parts = {
			Disc(V(1.5, 1.4, 1.5), V(-0.1, 0.6, -0.4), c(220, 40, 40)),
			Disc(V(1.52, 0.22, 1.52), V(-0.1, 0.12, -0.4), c(250, 250, 250)),
			Disc(V(1.52, 0.22, 1.52), V(-0.1, 1.08, -0.4), c(250, 250, 250)),
			Pill(V(0.45, 0.45, 1.0), V(0.2, 1.45, -0.55), c(210, 140, 50), { Rot = V(70, 0, -15) }),
			Pill(V(0.45, 0.45, 1.0), V(-0.4, 1.4, -0.3), c(200, 130, 45), { Rot = V(70, 0, 20) }),
			Pill(V(0.45, 0.45, 1.0), V(-0.05, 1.5, -0.85), c(215, 145, 55), { Rot = V(55, 0, 0) }),
			Ball(V(0.2, 0.2, 0.2), V(0.27, 1.95, -0.75), c(250, 245, 230)),
			Ball(V(0.2, 0.2, 0.2), V(-0.5, 1.9, -0.48), c(250, 245, 230)),
			Ball(V(0.2, 0.2, 0.2), V(-0.05, 1.92, -1.2), c(250, 245, 230)),
		},
	},
	["Footlong Hot Dog"] = {
		Muzzle = V(0, 0.86, -3.9),
		Support = V(0, 0.45, -2.0),
		Parts = {
			Block(GRIP, V(0, 0, 0), c(170, 110, 55)),
			Pill(V(0.72, 0.72, 4.2), V(0, 0.62, -1.6), c(235, 185, 110)),
			Pill(V(0.46, 0.46, 4.7), V(0, 0.86, -1.6), c(190, 70, 50)),
			Block(V(0.38, 0.06, 0.1), V(0, 1.1, -0.2), c(255, 210, 40), { Rot = V(0, 40, 0) }),
			Block(V(0.38, 0.06, 0.1), V(0, 1.1, -0.65), c(255, 210, 40), { Rot = V(0, -40, 0) }),
			Block(V(0.38, 0.06, 0.1), V(0, 1.1, -1.1), c(255, 210, 40), { Rot = V(0, 40, 0) }),
			Block(V(0.38, 0.06, 0.1), V(0, 1.1, -1.55), c(255, 210, 40), { Rot = V(0, -40, 0) }),
			Block(V(0.38, 0.06, 0.1), V(0, 1.1, -2.0), c(255, 210, 40), { Rot = V(0, 40, 0) }),
			Block(V(0.38, 0.06, 0.1), V(0, 1.1, -2.45), c(255, 210, 40), { Rot = V(0, -40, 0) }),
			Block(V(0.38, 0.06, 0.1), V(0, 1.1, -2.9), c(255, 210, 40), { Rot = V(0, 40, 0) }),
			Pill(V(0.36, 0.36, 1.2), V(0, 1.45, -0.9), c(110, 170, 60)),
			Block(V(0.1, 0.3, 0.1), V(0, 1.25, -0.6), c(60, 60, 60)),
			Block(V(0.1, 0.3, 0.1), V(0, 1.25, -1.2), c(60, 60, 60)),
			Rod(V(0.3, 0.3, 0.05), V(0, 1.45, -1.5), c(150, 220, 255), { Mat = Enum.Material.Neon }),
		},
	},
	["Popcorn Bucket"] = {
		-- A bucket of popcorn: jerk it and popcorn flies out
		Hold = CFrame.new(1.05, -1.4, -1.85) * CFrame.Angles(math.rad(-12), math.rad(10), math.rad(-4)),
		Muzzle = V(-0.1, 1.75, -0.4),
		Support = V(-0.8, 0.35, -0.4),
		Parts = {
			Disc(V(1.35, 1.45, 1.35), V(-0.1, 0.62, -0.4), c(230, 40, 40)),
			Disc(V(1.37, 0.2, 1.37), V(-0.1, 0.05, -0.4), c(255, 255, 255)),
			Disc(V(1.37, 0.2, 1.37), V(-0.1, 0.62, -0.4), c(255, 255, 255)),
			Disc(V(1.37, 0.2, 1.37), V(-0.1, 1.2, -0.4), c(255, 255, 255)),
			Ball(V(1.25, 0.5, 1.25), V(-0.1, 1.38, -0.4), c(255, 245, 210)),
			Ball(V(0.4, 0.4, 0.4), V(0.2, 1.6, -0.3), c(255, 245, 210)),
			Ball(V(0.42, 0.42, 0.42), V(-0.4, 1.55, -0.45), c(255, 240, 200)),
			Ball(V(0.4, 0.4, 0.4), V(-0.05, 1.72, -0.55), c(255, 248, 215)),
			Ball(V(0.38, 0.38, 0.38), V(0.25, 1.5, -0.75), c(255, 245, 210)),
			Ball(V(0.4, 0.4, 0.4), V(-0.35, 1.5, -0.05), c(255, 240, 200)),
			Ball(V(0.36, 0.36, 0.36), V(0.1, 1.55, 0.05), c(250, 235, 190)),
		},
	},
	["Oversized Burrito"] = {
		Muzzle = V(0, 1.05, -2.75),
		Support = V(0, 0.3, -1.4),
		Hold = CFrame.new(1.05, -1.2, -1.75),
		Parts = {
			Block(GRIP, V(0, 0, 0), c(140, 90, 50)),
			Pill(V(1.2, 1.2, 3.6), V(0, 1.05, -0.8), c(235, 210, 160)),
			Rod(V(1.24, 1.24, 1.1), V(0, 1.05, 0.5), c(200, 200, 210), { Mat = Enum.Material.Foil }),
			Ball(V(0.9, 0.9, 0.4), V(0, 1.05, -2.5), c(150, 90, 50)),
			Ball(V(0.18, 0.18, 0.18), V(0.2, 1.15, -2.68), c(220, 50, 40)),
			Ball(V(0.18, 0.18, 0.18), V(-0.2, 0.95, -2.68), c(80, 170, 60)),
			Ball(V(0.18, 0.18, 0.18), V(0.05, 0.85, -2.7), c(250, 210, 60)),
			Block(V(0.25, 0.55, 0.3), V(0, 0.25, -1.4), c(120, 80, 40)),
		},
	},

	["Pepperoni Pizza"] = {
		-- A slice held by the crust: flick the pepperonis off it
		Hold = CFrame.new(1.0, -1.1, -1.7) * CFrame.Angles(math.rad(4), math.rad(10), math.rad(-6)),
		Muzzle = V(0, 0.1, -2.45),
		Support = V(-0.1, -0.15, -1.2),
		Parts = {
			Pill(V(0.42, 0.42, 1.5), V(0, 0.12, -0.05), c(205, 140, 70), { Rot = V(0, 90, 0) }),
			Block(V(1.3, 0.16, 0.5), V(0, 0.1, -0.45), c(250, 205, 90)),
			Block(V(1.0, 0.16, 0.5), V(0, 0.1, -0.9), c(250, 205, 90)),
			Block(V(0.7, 0.16, 0.5), V(0, 0.1, -1.35), c(250, 205, 90)),
			Block(V(0.42, 0.16, 0.45), V(0, 0.1, -1.77), c(250, 205, 90)),
			Block(V(0.18, 0.16, 0.3), V(0, 0.1, -2.1), c(250, 205, 90)),
			Disc(V(0.32, 0.05, 0.32), V(0.3, 0.19, -0.5), c(190, 45, 40)),
			Disc(V(0.32, 0.05, 0.32), V(-0.3, 0.19, -0.6), c(190, 45, 40)),
			Disc(V(0.28, 0.05, 0.28), V(0.05, 0.19, -1.1), c(190, 45, 40)),
			Disc(V(0.22, 0.05, 0.22), V(0, 0.19, -1.6), c(190, 45, 40)),
		},
	},
	["Taco"] = {
		-- A soft taco in your fist: squeeze it and the fillings shoot out
		Hold = CFrame.new(1.0, -1.15, -1.7) * CFrame.Angles(math.rad(3), math.rad(12), math.rad(-4)),
		Muzzle = V(-0.1, 0.55, -2.0),
		Support = V(-0.2, 0.0, -1.0),
		Parts = {
			Ball(V(0.6, 1.1, 2.0), V(-0.1, 0.45, -0.85), c(240, 195, 80), { Squeeze = V(1, 0.4, 0) }),
			Block(V(0.42, 0.16, 1.6), V(-0.1, 0.97, -0.85), c(110, 190, 60)),
			Block(V(0.3, 0.1, 1.4), V(-0.05, 1.05, -0.85), c(255, 200, 40)),
			Ball(V(0.2, 0.2, 0.2), V(0, 1.08, -0.4), c(220, 50, 40)),
			Ball(V(0.2, 0.2, 0.2), V(-0.18, 1.08, -1.0), c(220, 50, 40)),
			Ball(V(0.2, 0.2, 0.2), V(-0.04, 1.08, -1.4), c(220, 50, 40)),
			Ball(V(0.22, 0.2, 0.22), V(-0.1, 0.62, -1.82), c(130, 80, 45)),
		},
	},
	["Orange Chicken"] = {
		Muzzle = V(0, 0.85, -2.65),
		Support = V(0, 0.35, -1.1),
		Parts = {
			Block(GRIP, V(0, 0, 0), c(235, 235, 230)),
			Block(V(1.1, 0.8, 1.5), V(0, 0.8, -0.75), c(245, 245, 240)),
			Block(V(1.12, 0.12, 1.52), V(0, 0.95, -0.75), c(200, 40, 40)),
			Block(V(1.1, 0.06, 0.6), V(0, 1.32, -0.05), c(245, 245, 240), { Rot = V(-50, 0, 0) }),
			Ball(V(0.46, 0.4, 0.46), V(0.25, 1.3, -0.55), c(240, 120, 30)),
			Ball(V(0.44, 0.38, 0.44), V(-0.22, 1.32, -0.85), c(235, 110, 25)),
			Ball(V(0.42, 0.36, 0.42), V(0.12, 1.28, -1.2), c(240, 125, 35)),
			Ball(V(0.07, 0.07, 0.07), V(0.2, 1.52, -0.6), c(255, 250, 230)),
			Ball(V(0.07, 0.07, 0.07), V(-0.15, 1.5, -0.95), c(255, 250, 230)),
			Rod(V(0.12, 0.12, 1.5), V(0.12, 0.85, -1.9), c(210, 170, 110)),
			Rod(V(0.12, 0.12, 1.5), V(-0.12, 0.85, -1.9), c(210, 170, 110)),
		},
	},
	["French Fry Carton"] = {
		-- The carton is in your left hand: your right hand pulls out fries and
		-- throws them like knives
		Hand = "Left",
		Hold = CFrame.new(-0.95, -1.15, -1.75) * CFrame.Angles(0, math.rad(-15), math.rad(-8)),
		Muzzle = V(0, 1.6, -0.2),
		Parts = {
			Block(V(1.0, 1.15, 0.6), V(0, 0.5, -0.05), c(215, 35, 35)),
			Block(V(1.02, 0.14, 0.62), V(0, 0.78, -0.05), c(255, 200, 40)),
			Block(V(0.14, 1.0, 0.14), V(-0.35, 1.10, -0.15), c(255, 210, 80), { Rot = V(6, 0, 10) }),
			Block(V(0.14, 1.0, 0.14), V(-0.17, 1.20, 0.05), c(250, 200, 70), { Rot = V(-5, 0, 4) }),
			Block(V(0.14, 1.0, 0.14), V(0.0, 1.27, -0.2), c(255, 220, 95), { Rot = V(4, 0, -2) }),
			Block(V(0.14, 1.0, 0.14), V(0.18, 1.15, 0.08), c(255, 210, 80), { Rot = V(-6, 0, -6) }),
			Block(V(0.14, 1.0, 0.14), V(0.36, 1.05, -0.12), c(250, 205, 75), { Rot = V(5, 0, -12) }),
			Block(V(0.14, 1.0, 0.14), V(-0.05, 1.03, 0.12), c(255, 210, 80), { Rot = V(-8, 0, 0) }),
			Block(V(0.14, 1.0, 0.14), V(0.25, 1.23, -0.25), c(255, 215, 90), { Rot = V(8, 0, -4) }),
			Block(V(0.14, 1.0, 0.14), V(-0.28, 1.13, 0.12), c(250, 200, 70), { Rot = V(-4, 0, 8) }),
		},
	},
	["Chicken Nugget Box"] = {
		-- The open box is in your left hand: your right hand throws nuggets
		-- like rocks
		Hand = "Left",
		Hold = CFrame.new(-0.95, -1.2, -1.75) * CFrame.Angles(0, math.rad(-15), math.rad(-6)),
		Muzzle = V(0, 1.2, -0.3),
		Parts = {
			Block(V(1.15, 0.65, 0.85), V(0, 0.3, -0.1), c(245, 195, 60)),
			Block(V(1.17, 0.12, 0.87), V(0, 0.42, -0.1), c(215, 45, 35)),
			Block(V(1.15, 0.7, 0.06), V(0, 0.95, -0.65), c(240, 185, 50), { Rot = V(-20, 0, 0) }),
			Ball(V(0.46, 0.32, 0.4), V(-0.3, 0.66, 0.08), c(215, 150, 60)),
			Ball(V(0.46, 0.32, 0.4), V(0.05, 0.7, -0.15), c(205, 140, 55), { Rot = V(0, 30, 10) }),
			Ball(V(0.46, 0.32, 0.4), V(0.32, 0.66, 0.1), c(220, 155, 65), { Rot = V(0, -20, -8) }),
			Ball(V(0.46, 0.32, 0.4), V(-0.12, 0.72, -0.38), c(210, 145, 58)),
			Ball(V(0.46, 0.32, 0.4), V(0.3, 0.7, -0.32), c(205, 140, 55), { Rot = V(0, 50, 0) }),
		},
	},
	["Hard-Shell Taco"] = {
		Muzzle = V(0, 0.85, -2.05),
		Support = V(0, 0.3, -1.2),
		Hold = CFrame.new(1.05, -1.2, -1.75),
		Parts = {
			Block(GRIP, V(0, 0, 0), c(200, 150, 60)),
			Ball(V(0.65, 1.35, 2.2), V(0, 0.85, -0.95), c(235, 185, 70)),
			Block(V(0.5, 0.18, 1.8), V(0, 1.5, -0.95), c(110, 190, 60)),
			Block(V(0.36, 0.1, 1.6), V(0.05, 1.6, -0.95), c(255, 200, 40)),
			Ball(V(0.22, 0.22, 0.22), V(0.12, 1.62, -0.5), c(220, 50, 40)),
			Ball(V(0.22, 0.22, 0.22), V(-0.1, 1.62, -1.15), c(220, 50, 40)),
		},
	},
	["Fortune Cookie"] = {
		Muzzle = V(0, 0.85, -1.3),
		Support = V(0, 0.3, -1.0),
		Hold = CFrame.new(1.05, -1.2, -1.75),
		Parts = {
			Block(GRIP, V(0, 0, 0), c(190, 140, 70)),
			Ball(V(1.2, 0.8, 1.0), V(0.3, 0.85, -0.8), c(235, 190, 110), { Rot = V(0, 0, 20) }),
			Ball(V(1.2, 0.8, 1.0), V(-0.3, 0.85, -0.8), c(230, 185, 105), { Rot = V(0, 0, -20) }),
			Block(V(0.9, 0.05, 0.22), V(0.55, 0.7, -1.25), c(255, 255, 255), { Rot = V(0, 20, 0) }),
		},
	},
	["Waffle Cone"] = {
		-- An ice cream cone in your fist: fling scoops off the top
		Hold = CFrame.new(1.05, -1.3, -1.75) * CFrame.Angles(math.rad(-25), math.rad(10), math.rad(-5)),
		Muzzle = V(0, 1.75, -0.2),
		Support = V(-0.5, -0.1, -0.05),
		Parts = {
			Disc(V(0.28, 0.35, 0.28), V(0, -0.2, 0), c(200, 140, 70)),
			Disc(V(0.45, 0.4, 0.45), V(0, 0.15, 0), c(210, 150, 80)),
			Disc(V(0.62, 0.4, 0.62), V(0, 0.52, 0), c(215, 160, 90)),
			Disc(V(0.8, 0.35, 0.8), V(0, 0.88, 0), c(220, 165, 95)),
			Disc(V(0.86, 0.1, 0.86), V(0, 1.06, 0), c(205, 150, 80)),
			Ball(V(0.95, 0.85, 0.95), V(0, 1.4, 0), c(255, 170, 195)),
			Ball(V(0.3, 0.2, 0.3), V(0.3, 1.2, -0.25), c(255, 170, 195)),
			Block(V(0.05, 0.05, 0.16), V(0.2, 1.8, -0.1), c(80, 200, 255), { Rot = V(0, 40, 0) }),
			Block(V(0.05, 0.05, 0.16), V(-0.2, 1.75, -0.2), c(255, 230, 60), { Rot = V(0, -30, 0) }),
			Block(V(0.05, 0.05, 0.16), V(0.05, 1.82, 0.15), c(120, 220, 90), { Rot = V(0, 70, 0) }),
			Block(V(0.05, 0.05, 0.16), V(-0.15, 1.7, 0.25), c(255, 90, 140), { Rot = V(0, 10, 0) }),
		},
	},
	["Double-Barrel Corn Dog"] = {
		Muzzle = V(0, 0.75, -2.3),
		Support = V(0, 0.4, -1.2),
		Hold = CFrame.new(1.05, -1.2, -1.75),
		Parts = {
			Block(GRIP, V(0, 0, 0), c(170, 120, 70)),
			Rod(V(0.1, 0.1, 0.8), V(0.27, 0.75, 0.15), c(215, 180, 130)),
			Rod(V(0.1, 0.1, 0.8), V(-0.27, 0.75, 0.15), c(215, 180, 130)),
			Pill(V(0.52, 0.52, 2.2), V(0.27, 0.75, -1.1), c(225, 160, 60)),
			Pill(V(0.52, 0.52, 2.2), V(-0.27, 0.75, -1.1), c(220, 155, 55)),
			Ball(V(0.32, 0.32, 0.16), V(0.27, 0.75, -2.22), c(190, 70, 50)),
			Ball(V(0.32, 0.32, 0.16), V(-0.27, 0.75, -2.22), c(190, 70, 50)),
			Block(V(0.08, 0.05, 0.4), V(0.27, 1.02, -0.6), c(255, 210, 40), { Rot = V(0, 30, 0) }),
			Block(V(0.08, 0.05, 0.4), V(0.27, 1.02, -1.1), c(255, 210, 40), { Rot = V(0, -30, 0) }),
			Block(V(0.08, 0.05, 0.4), V(-0.27, 1.02, -0.8), c(220, 50, 40), { Rot = V(0, 30, 0) }),
			Block(V(0.08, 0.05, 0.4), V(-0.27, 1.02, -1.3), c(220, 50, 40), { Rot = V(0, -30, 0) }),
		},
	},
	["Churro"] = {
		Muzzle = V(0, 0.75, -3.8),
		Support = V(0, 0.45, -2.0),
		Parts = {
			Block(GRIP, V(0, 0, 0), c(160, 100, 50)),
			Pill(V(0.44, 0.44, 4.2), V(0, 0.75, -1.6), c(200, 130, 60)),
			Block(V(0.1, 0.1, 4.0), V(0.2, 0.75, -1.6), c(225, 160, 85)),
			Block(V(0.1, 0.1, 4.0), V(-0.2, 0.75, -1.6), c(225, 160, 85)),
			Block(V(0.1, 0.1, 4.0), V(0, 0.95, -1.6), c(225, 160, 85)),
			Block(V(0.1, 0.1, 4.0), V(0, 0.55, -1.6), c(225, 160, 85)),
			Ball(V(0.07, 0.07, 0.07), V(0.12, 0.98, -0.6), c(255, 250, 240)),
			Ball(V(0.07, 0.07, 0.07), V(-0.1, 0.97, -1.4), c(255, 250, 240)),
			Ball(V(0.07, 0.07, 0.07), V(0.08, 0.99, -2.3), c(255, 250, 240)),
			Pill(V(0.3, 0.3, 1.0), V(0, 1.2, -0.9), c(245, 245, 245)),
			Block(V(0.1, 0.25, 0.1), V(0, 1.03, -0.6), c(60, 60, 60)),
			Block(V(0.1, 0.25, 0.1), V(0, 1.03, -1.2), c(60, 60, 60)),
			Rod(V(0.22, 0.22, 0.05), V(0, 1.2, -1.42), c(150, 220, 255), { Mat = Enum.Material.Neon }),
		},
	},
	["Shish Kebab"] = {
		Muzzle = V(0, 0.8, -4.35),
		Support = V(0, 0.45, -2.0),
		Parts = {
			Block(GRIP, V(0, 0, 0), c(120, 80, 50)),
			Rod(V(0.1, 0.1, 4.8), V(0, 0.8, -1.95), c(180, 180, 190), { Mat = Enum.Material.Metal }),
			Block(V(0.48, 0.48, 0.42), V(0, 0.8, -0.45), c(140, 80, 50)),
			Block(V(0.44, 0.44, 0.3), V(0, 0.8, -0.95), c(80, 170, 60)),
			Block(V(0.48, 0.48, 0.42), V(0, 0.8, -1.45), c(150, 85, 55)),
			Block(V(0.42, 0.42, 0.28), V(0, 0.8, -1.95), c(240, 235, 220)),
			Block(V(0.48, 0.48, 0.42), V(0, 0.8, -2.45), c(140, 80, 50)),
			Block(V(0.44, 0.44, 0.3), V(0, 0.8, -2.95), c(220, 60, 40)),
			Block(V(0.48, 0.48, 0.42), V(0, 0.8, -3.45), c(150, 85, 55)),
			Rod(V(0.26, 0.26, 1.0), V(0, 1.3, -1.0), c(50, 50, 55)),
			Block(V(0.1, 0.25, 0.1), V(0, 1.1, -0.7), c(60, 60, 60)),
			Block(V(0.1, 0.25, 0.1), V(0, 1.1, -1.3), c(60, 60, 60)),
			Rod(V(0.2, 0.2, 0.05), V(0, 1.3, -1.52), c(150, 220, 255), { Mat = Enum.Material.Neon }),
		},
	},

	---------------------------------------------------------------- Secondary
	["Mustard Bottle"] = {
		-- A squeeze bottle in your fist, nozzle forward
		Hold = CFrame.new(0.85, -0.95, -1.55) * CFrame.Angles(math.rad(3), math.rad(12), math.rad(-4)),
		Muzzle = V(-0.25, 0.12, -1.95),
		Support = V(-0.3, -0.3, -0.35),
		Parts = {
			Rod(V(0.7, 0.7, 1.5), V(-0.25, 0.12, -0.3), c(250, 210, 30), { Squeeze = true }),
			Ball(V(0.7, 0.7, 0.4), V(-0.25, 0.12, -1.05), c(250, 210, 30), { Squeeze = true }),
			Rod(V(0.48, 0.48, 0.25), V(-0.25, 0.12, -1.25), c(220, 50, 40)),
			Rod(V(0.26, 0.26, 0.2), V(-0.25, 0.12, -1.45), c(220, 50, 40)),
			Rod(V(0.12, 0.12, 0.35), V(-0.25, 0.12, -1.7), c(220, 50, 40)),
		},
	},
	["Hot Sauce Bottle"] = {
		-- A squeezy hot sauce bottle with a long neck
		Hold = CFrame.new(0.85, -0.95, -1.55) * CFrame.Angles(math.rad(3), math.rad(12), math.rad(-4)),
		Muzzle = V(-0.22, 0.12, -1.85),
		Support = V(-0.28, -0.28, -0.3),
		Parts = {
			Rod(V(0.6, 0.6, 1.1), V(-0.22, 0.12, -0.2), c(230, 60, 20), { Alpha = 0.1, Squeeze = true }),
			Rod(V(0.62, 0.62, 0.5), V(-0.22, 0.12, -0.2), c(245, 235, 205), { Squeeze = true }),
			Ball(V(0.6, 0.6, 0.35), V(-0.22, 0.12, -0.8), c(230, 60, 20), { Squeeze = true }),
			Rod(V(0.26, 0.26, 0.45), V(-0.22, 0.12, -1.1), c(230, 60, 20)),
			Rod(V(0.32, 0.32, 0.3), V(-0.22, 0.12, -1.45), c(40, 140, 60)),
			Rod(V(0.14, 0.14, 0.2), V(-0.22, 0.12, -1.7), c(40, 140, 60)),
		},
	},
	["Juice Box"] = {
		-- Squeeze the box and juice squirts out of the straw
		Hold = CFrame.new(0.85, -1.05, -1.55) * CFrame.Angles(0, math.rad(12), math.rad(-4)),
		Muzzle = V(-0.2, 1.42, -1.1),
		Support = V(-0.62, 0.15, -0.2),
		Parts = {
			Block(V(0.8, 1.1, 0.55), V(-0.2, 0.35, -0.25), c(250, 150, 40), { Squeeze = V(1, 0, 0.6) }),
			Block(V(0.82, 0.45, 0.57), V(-0.2, 0.35, -0.25), c(255, 255, 255), { Squeeze = V(1, 0, 0.6) }),
			Ball(V(0.3, 0.3, 0.08), V(-0.2, 0.35, 0.05), c(255, 160, 30)),
			Disc(V(0.12, 0.35, 0.12), V(-0.2, 1.05, -0.4), c(250, 250, 250)),
			Rod(V(0.12, 0.12, 0.8), V(-0.2, 1.26, -0.74), c(250, 250, 250), { Rot = V(25, 0, 0) }),
		},
	},

	["Soy Sauce Dispenser"] = {
		-- A glass dispenser with a red cap: tip it forward to pour
		Hold = CFrame.new(0.85, -1.05, -1.55) * CFrame.Angles(math.rad(-25), math.rad(12), math.rad(-4)),
		Muzzle = V(-0.2, 1.08, -1.0),
		Support = V(-0.62, 0.1, -0.15),
		Parts = {
			Ball(V(0.8, 0.95, 0.8), V(-0.2, 0.35, -0.2), c(90, 50, 30), { Alpha = 0.15 }),
			Disc(V(0.5, 0.22, 0.5), V(-0.2, 0.85, -0.2), c(200, 40, 40)),
			Rod(V(0.13, 0.13, 0.7), V(-0.2, 0.96, -0.6), c(200, 40, 40), { Rot = V(15, 0, 0) }),
		},
	},
	["Wasabi Tube"] = {
		-- A tube you squeeze like toothpaste
		Hold = CFrame.new(0.85, -0.95, -1.55) * CFrame.Angles(math.rad(3), math.rad(12), math.rad(-4)),
		Muzzle = V(-0.15, 0.1, -1.4),
		Support = V(-0.2, -0.22, 0.4),
		Parts = {
			Block(V(0.65, 0.38, 1.4), V(-0.15, 0.1, -0.2), c(120, 190, 70), { Squeeze = V(0.3, 1, 0) }),
			Block(V(0.67, 0.4, 0.4), V(-0.15, 0.1, -0.3), c(245, 245, 240), { Squeeze = V(0.3, 1, 0) }),
			Block(V(0.7, 0.12, 0.15), V(-0.15, 0.1, 0.55), c(100, 160, 60)),
			Rod(V(0.32, 0.32, 0.15), V(-0.15, 0.1, -0.97), c(120, 190, 70)),
			Rod(V(0.14, 0.14, 0.3), V(-0.15, 0.1, -1.2), c(120, 190, 70)),
		},
	},
	["Coffee Cup"] = {
		-- A hot cup of coffee: flick it and it splashes out through the lid
		Hold = CFrame.new(0.85, -1.1, -1.55) * CFrame.Angles(math.rad(-10), math.rad(12), math.rad(-4)),
		Muzzle = V(-0.2, 1.2, -0.5),
		Support = V(-0.62, 0.1, -0.2),
		Parts = {
			Disc(V(0.75, 1.15, 0.75), V(-0.2, 0.4, -0.2), c(245, 240, 230)),
			Disc(V(0.78, 0.42, 0.78), V(-0.2, 0.4, -0.2), c(160, 110, 65)),
			Disc(V(0.82, 0.12, 0.82), V(-0.2, 1.02, -0.2), c(60, 40, 30)),
			Disc(V(0.15, 0.1, 0.15), V(-0.2, 1.12, -0.48), c(60, 40, 30)),
		},
	},
	["Candy Dispenser"] = {
		-- Click the head back and a candy pops out
		Hold = CFrame.new(0.85, -1.05, -1.55) * CFrame.Angles(0, math.rad(12), math.rad(-4)),
		Muzzle = V(-0.15, 0.75, -0.6),
		Support = V(-0.55, 0.1, -0.1),
		Parts = {
			Block(V(0.36, 1.0, 0.46), V(-0.15, 0.25, -0.15), c(80, 170, 255)),
			Ball(V(0.56, 0.56, 0.56), V(-0.15, 0.95, -0.2), c(255, 215, 80)),
			Ball(V(0.08, 0.08, 0.08), V(-0.03, 1.03, -0.47), c(30, 30, 30)),
			Ball(V(0.08, 0.08, 0.08), V(-0.27, 1.03, -0.47), c(30, 30, 30)),
			Block(V(0.26, 0.12, 0.35), V(-0.15, 0.73, -0.5), c(255, 120, 200)),
		},
	},
	["Whipped Cream Can"] = {
		-- Press the nozzle and cream sprays out
		Hold = CFrame.new(0.85, -0.95, -1.55) * CFrame.Angles(math.rad(3), math.rad(12), math.rad(-4)),
		Muzzle = V(-0.25, 0.15, -1.6),
		Support = V(-0.3, -0.3, 0.2),
		Parts = {
			Rod(V(0.6, 0.6, 1.3), V(-0.25, 0.12, -0.25), c(215, 220, 230), { Mat = Enum.Material.Metal }),
			Rod(V(0.62, 0.62, 0.35), V(-0.25, 0.12, -0.15), c(120, 180, 255)),
			Ball(V(0.6, 0.6, 0.3), V(-0.25, 0.12, -0.9), c(215, 220, 230), { Mat = Enum.Material.Metal }),
			Rod(V(0.3, 0.3, 0.15), V(-0.25, 0.12, -1.08), c(250, 250, 250)),
			Rod(V(0.16, 0.16, 0.4), V(-0.25, 0.14, -1.33), c(250, 250, 250), { Rot = V(8, 0, 0) }),
		},
	},
	["Mini Corn Dog"] = {
		-- A couple of mini corn dogs on sticks: toss them
		Hold = CFrame.new(0.85, -0.95, -1.55) * CFrame.Angles(math.rad(8), math.rad(12), math.rad(-4)),
		Muzzle = V(0, 0.2, -1.3),
		Parts = {
			Rod(V(0.08, 0.08, 0.75), V(0.12, 0.05, -0.05), c(215, 180, 130)),
			Rod(V(0.08, 0.08, 0.75), V(-0.12, 0.05, -0.05), c(215, 180, 130)),
			Pill(V(0.36, 0.36, 0.95), V(0.15, 0.08, -0.75), c(225, 160, 60)),
			Pill(V(0.36, 0.36, 0.95), V(-0.15, 0.08, -0.75), c(220, 155, 55)),
			Block(V(0.06, 0.04, 0.3), V(0.15, 0.27, -0.7), c(255, 210, 40), { Rot = V(0, 30, 0) }),
			Block(V(0.06, 0.04, 0.3), V(-0.15, 0.27, -0.8), c(220, 50, 40), { Rot = V(0, -30, 0) }),
		},
	},
	["Salt Shaker"] = {
		-- Shake it and salt flies out of the holes
		Hold = CFrame.new(0.85, -0.95, -1.55) * CFrame.Angles(math.rad(3), math.rad(12), math.rad(-4)),
		Muzzle = V(-0.15, 0.12, -1.2),
		Parts = {
			Rod(V(0.6, 0.6, 0.9), V(-0.15, 0.12, -0.3), c(250, 250, 250), { Alpha = 0.25 }),
			Rod(V(0.5, 0.5, 0.7), V(-0.15, 0.12, -0.3), c(255, 255, 255)),
			Rod(V(0.62, 0.62, 0.3), V(-0.15, 0.12, -0.9), c(190, 195, 200), { Mat = Enum.Material.Metal }),
			Ball(V(0.07, 0.07, 0.07), V(-0.05, 0.2, -1.06), c(60, 60, 65)),
			Ball(V(0.07, 0.07, 0.07), V(-0.25, 0.2, -1.06), c(60, 60, 65)),
			Ball(V(0.07, 0.07, 0.07), V(-0.15, 0.03, -1.06), c(60, 60, 65)),
		},
	},
	["Whole Pizza"] = {
		-- A whole pizza spinning on your finger: the toppings fly off. It
		-- spins faster while you fire.
		Hold = CFrame.new(0.95, -1.35, -1.9),
		SpinCenter = V(0, 0.75, 0.1),
		Finger = true,
		Muzzle = V(0, 0.8, -0.85),
		Parts = {
			Disc(V(1.9, 0.14, 1.9), V(0, 0.75, 0.1), c(210, 150, 75), { Spin = true }),
			Disc(V(1.72, 0.06, 1.72), V(0, 0.84, 0.1), c(250, 205, 90), { Spin = true }),
			Disc(V(0.3, 0.05, 0.3), V(0.5, 0.88, 0.25), c(190, 45, 40), { Spin = true }),
			Disc(V(0.3, 0.05, 0.3), V(-0.45, 0.88, -0.15), c(190, 45, 40), { Spin = true }),
			Disc(V(0.3, 0.05, 0.3), V(0.1, 0.88, -0.45), c(190, 45, 40), { Spin = true }),
			Disc(V(0.3, 0.05, 0.3), V(-0.2, 0.88, 0.62), c(190, 45, 40), { Spin = true }),
			Disc(V(0.3, 0.05, 0.3), V(0.35, 0.88, -0.2), c(190, 45, 40), { Spin = true }),
			Disc(V(0.3, 0.05, 0.3), V(-0.55, 0.88, 0.4), c(190, 45, 40), { Spin = true }),
			Block(V(0.2, 0.05, 0.12), V(0.15, 0.88, 0.45), c(70, 150, 60), { Rot = V(0, 30, 0), Spin = true }),
			Block(V(0.2, 0.05, 0.12), V(-0.35, 0.88, 0.1), c(70, 150, 60), { Rot = V(0, -50, 0), Spin = true }),
		},
	},
	["Loaded Nachos"] = {
		Muzzle = V(0, 1.0, -1.6),
		Support = V(0, 0.35, -1.6),
		Hold = CFrame.new(1.05, -1.2, -1.75),
		Parts = {
			Block(GRIP, V(0, 0, 0), c(200, 40, 40)),
			Block(V(1.4, 0.3, 1.6), V(0, 0.62, -0.8), c(245, 245, 240)),
			Block(V(1.42, 0.08, 1.62), V(0, 0.74, -0.8), c(215, 40, 40)),
			Ball(V(1.15, 0.35, 1.3), V(0, 0.85, -0.8), c(255, 175, 35)),
			Block(V(0.42, 0.05, 0.42), V(0.35, 1.02, -0.5), c(240, 205, 90), { Rot = V(15, 30, 10) }),
			Block(V(0.42, 0.05, 0.42), V(-0.3, 1.0, -0.7), c(240, 205, 90), { Rot = V(-10, 60, 15) }),
			Block(V(0.42, 0.05, 0.42), V(0.1, 1.05, -1.15), c(240, 205, 90), { Rot = V(20, 10, -10) }),
			Block(V(0.42, 0.05, 0.42), V(-0.35, 0.98, -1.25), c(240, 205, 90), { Rot = V(-15, 45, 5) }),
			Disc(V(0.18, 0.06, 0.18), V(0.2, 1.08, -0.9), c(90, 170, 50)),
		},
	},
	["Takeout Box"] = {
		Muzzle = V(0, 2.2, -1.9),
		Support = V(0, 0.4, -1.4),
		Hold = CFrame.new(1.05, -1.2, -1.75),
		Parts = {
			Block(GRIP, V(0, 0, 0), c(230, 230, 225)),
			Block(V(1.1, 1.0, 1.1), V(0, 0.85, -0.65), c(245, 245, 240)),
			Block(V(1.12, 0.1, 1.12), V(0, 1.0, -0.65), c(200, 40, 40)),
			Block(V(1.1, 0.06, 0.5), V(0, 1.45, -0.25), c(245, 245, 240), { Rot = V(-35, 0, 0) }),
			Block(V(1.1, 0.06, 0.5), V(0, 1.45, -1.05), c(245, 245, 240), { Rot = V(35, 0, 0) }),
			Ball(V(0.8, 0.4, 0.7), V(0, 1.38, -0.65), c(250, 240, 200)),
			Rod(V(0.1, 0.1, 1.6), V(0.1, 1.76, -1.26), c(210, 170, 110), { Rot = V(35, 3, 0) }),
			Rod(V(0.1, 0.1, 1.6), V(-0.08, 1.78, -1.22), c(210, 170, 110), { Rot = V(38, -3, 0) }),
		},
	},
	["Giant Soda Cup"] = {
		Muzzle = V(0, 1.0, -2.25),
		Support = V(0, 0.3, -1.3),
		Hold = CFrame.new(1.05, -1.2, -1.75),
		Parts = {
			Block(GRIP, V(0, 0, 0), c(180, 40, 40)),
			Rod(V(1.2, 1.2, 2.2), V(0, 1.0, -0.85), c(225, 45, 45)),
			Rod(V(1.22, 1.22, 0.25), V(0, 1.0, -0.35), c(250, 250, 250)),
			Rod(V(1.22, 1.22, 0.25), V(0, 1.0, -1.25), c(250, 250, 250)),
			Rod(V(1.28, 1.28, 0.15), V(0, 1.0, -2.0), c(250, 250, 250)),
			Rod(V(0.16, 0.16, 1.0), V(0.3, 1.4, -2.3), c(255, 255, 255), { Rot = V(25, 0, 0) }),
			Block(V(0.25, 0.55, 0.3), V(0, 0.25, -1.3), c(160, 35, 35)),
		},
	},
	["Sub Sandwich"] = {
		Muzzle = V(0, 1.0, -2.55),
		Support = V(0, 0.3, -1.4),
		Hold = CFrame.new(1.05, -1.2, -1.75),
		Parts = {
			Block(GRIP, V(0, 0, 0), c(180, 130, 70)),
			Pill(V(0.95, 0.95, 3.1), V(0, 0.82, -0.95), c(225, 175, 100)),
			Block(V(1.05, 0.16, 2.9), V(0, 1.05, -0.95), c(110, 190, 60)),
			Block(V(1.0, 0.1, 2.8), V(0, 1.15, -0.95), c(220, 60, 50)),
			Block(V(0.98, 0.1, 2.7), V(0, 0.97, -0.95), c(255, 210, 60)),
			Pill(V(0.85, 0.85, 2.95), V(0, 1.3, -0.95), c(230, 180, 105)),
			Rod(V(0.05, 0.05, 0.5), V(0, 1.85, -0.9), c(230, 210, 170), { Rot = V(90, 0, 0) }),
			Ball(V(0.2, 0.2, 0.2), V(0, 2.1, -0.9), c(40, 40, 40)),
		},
	},
	["Giant Smoothie"] = {
		Muzzle = V(0, 1.0, -2.3),
		Support = V(0, 0.3, -1.2),
		Hold = CFrame.new(1.05, -1.2, -1.75),
		Parts = {
			Block(GRIP, V(0, 0, 0), c(200, 70, 110)),
			Rod(V(1.2, 1.2, 2.0), V(0, 1.0, -0.75), c(240, 90, 130), { Alpha = 0.1 }),
			Ball(V(1.2, 1.2, 0.7), V(0, 1.0, -1.75), c(255, 255, 255), { Alpha = 0.45 }),
			Rod(V(0.24, 0.24, 1.0), V(0, 1.25, -2.0), c(90, 200, 90)),
			Disc(V(0.45, 0.08, 0.45), V(0.5, 1.6, -1.6), c(255, 230, 70), { Rot = V(0, 0, 60) }),
		},
	},
	["Stuffed Calzone"] = {
		Muzzle = V(0, 0.85, -2.1),
		Support = V(0, 0.35, -1.4),
		Hold = CFrame.new(1.05, -1.2, -1.75),
		Parts = {
			Block(GRIP, V(0, 0, 0), c(170, 120, 70)),
			Block(V(0.2, 0.15, 1.0), V(0, 0.3, -0.5), c(190, 140, 85)),
			Block(V(1.3, 0.08, 1.4), V(0, 0.45, -1.3), c(200, 150, 95)),
			Ball(V(1.05, 0.75, 1.9), V(0, 0.82, -1.05), c(230, 170, 80)),
			Ball(V(0.22, 0.2, 0.22), V(0.5, 0.65, -0.5), c(215, 150, 65)),
			Ball(V(0.22, 0.2, 0.22), V(0.52, 0.65, -1.05), c(215, 150, 65)),
			Ball(V(0.22, 0.2, 0.22), V(0.48, 0.65, -1.6), c(215, 150, 65)),
			Ball(V(0.42, 0.26, 0.3), V(0, 0.85, -1.95), c(255, 220, 90)),
		},
	},

	---------------------------------------------------------------- Melee
	["Baguette"] = {
		Hold = CFrame.new(1.1, -1.15, -1.6) * CFrame.Angles(math.rad(50), math.rad(-15), math.rad(-20)),
		Parts = {
			Block(V(0.42, 0.42, 0.9), V(0, 0, 0), c(240, 235, 220)),
			Pill(V(0.65, 0.65, 4.0), V(0, 0, -2.4), c(214, 160, 90)),
			Block(V(0.5, 0.06, 0.2), V(0, 0.32, -1.2), c(245, 215, 160), { Rot = V(0, 30, 0) }),
			Block(V(0.5, 0.06, 0.2), V(0, 0.32, -1.9), c(245, 215, 160), { Rot = V(0, 30, 0) }),
			Block(V(0.5, 0.06, 0.2), V(0, 0.32, -2.6), c(245, 215, 160), { Rot = V(0, 30, 0) }),
			Block(V(0.5, 0.06, 0.2), V(0, 0.32, -3.3), c(245, 215, 160), { Rot = V(0, 30, 0) }),
		},
	},
	["Pizza Cutter"] = {
		Hold = CFrame.new(1.0, -1.05, -1.6) * CFrame.Angles(math.rad(40), math.rad(-10), math.rad(-15)),
		Parts = {
			Block(V(0.3, 0.3, 1.1), V(0, 0, 0), c(220, 60, 50)),
			Block(V(0.12, 0.12, 0.6), V(0, 0, -0.8), c(200, 205, 210), { Mat = Enum.Material.Metal }),
			Rod(V(1.4, 1.4, 0.08), V(0, 0, -1.4), c(210, 215, 220), { Rot = V(0, 90, 0), Mat = Enum.Material.Metal }),
			Rod(V(0.35, 0.35, 0.14), V(0, 0, -1.4), c(220, 60, 50), { Rot = V(0, 90, 0) }),
		},
	},

	---------------------------------------------------------------- Throwable
	["Meatball"] = {
		Parts = {
			Ball(V(1.1, 1.1, 1.1), V(0, 0, 0), c(120, 60, 40)),
			Ball(V(1.0, 0.45, 1.0), V(0, 0.34, 0), c(200, 40, 30)),
			Block(V(0.32, 0.05, 0.18), V(0, 0.58, 0), c(60, 150, 60), { Rot = V(0, 30, 0) }),
		},
	},
	["Slushie"] = {
		Parts = {
			Disc(V(0.7, 1.0, 0.7), V(0, 0, 0), c(60, 150, 255), { Alpha = 0.15 }),
			Ball(V(0.78, 0.5, 0.78), V(0, 0.55, 0), c(130, 205, 255)),
			Disc(V(0.08, 0.7, 0.08), V(0.15, 0.9, 0), c(255, 80, 120), { Rot = V(0, 0, -15) }),
		},
	},
	["Watermelon"] = {
		Parts = {
			Ball(V(1.8, 1.5, 1.5), V(0, 0, 0), c(60, 160, 60)),
			Ball(V(1.83, 1.53, 1.53), V(0, 0, 0), c(30, 100, 40), { Alpha = 0.55 }),
		},
	},
	["Banana Peel"] = {
		Parts = {
			Ball(V(0.45, 0.3, 0.45), V(0, 0, 0), c(240, 215, 80)),
			Block(V(0.28, 0.06, 0.9), V(0.32, -0.1, 0.32), c(255, 225, 60), { Rot = V(0, 45, 0) }),
			Block(V(0.28, 0.06, 0.9), V(0.32, -0.1, -0.32), c(255, 225, 60), { Rot = V(0, 135, 0) }),
			Block(V(0.28, 0.06, 0.9), V(-0.32, -0.1, -0.32), c(255, 225, 60), { Rot = V(0, 225, 0) }),
			Block(V(0.28, 0.06, 0.9), V(-0.32, -0.1, 0.32), c(255, 225, 60), { Rot = V(0, 315, 0) }),
		},
	},
	["Bubble Gum"] = {
		Parts = {
			Ball(V(0.9, 0.5, 0.9), V(0, 0, 0), c(255, 130, 200)),
			Ball(V(0.7, 0.7, 0.7), V(0.25, 0.35, 0), c(255, 185, 230), { Alpha = 0.35 }),
		},
	},
}

-- Where weapons sit on screen if their look doesn't say
WeaponLooks.DefaultHold = {
	Primary = CFrame.new(1.0, -1.1, -1.7),
	Secondary = CFrame.new(0.85, -0.95, -1.5),
	Melee = CFrame.new(1.1, -1.15, -1.6) * CFrame.Angles(math.rad(50), math.rad(-15), math.rad(-20)),
	Throwable = CFrame.new(0.9, -1.0, -1.5),
}

local function applyShape(part: Part, spec): CFrame
	local extra = CFrame.new()
	if spec.Kind == "Ball" then
		local s = spec.Size
		if math.abs(s.X - s.Y) < 0.001 and math.abs(s.Y - s.Z) < 0.001 then
			part.Shape = Enum.PartType.Ball
			part.Size = s
		else
			-- A stretched ball needs a mesh
			part.Size = s
			local mesh = Instance.new("SpecialMesh")
			mesh.MeshType = Enum.MeshType.Sphere
			mesh.Parent = part
		end
	elseif spec.Kind == "Disc" then
		part.Shape = Enum.PartType.Cylinder
		part.Size = Vector3.new(spec.Size.Y, spec.Size.X, spec.Size.X)
		extra = CFrame.Angles(0, 0, math.rad(90)) -- cylinders lie along X; stand it up
	elseif spec.Kind == "Rod" then
		part.Shape = Enum.PartType.Cylinder
		part.Size = Vector3.new(spec.Size.Z, spec.Size.X, spec.Size.X)
		extra = CFrame.Angles(0, math.rad(90), 0) -- point it forward
	else
		part.Size = spec.Size
	end
	return extra
end

local function newPart(spec, name: string): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Color = spec.Color
	part.Material = spec.Mat or Enum.Material.SmoothPlastic
	part.Transparency = spec.Alpha or 0
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Massless = true
	return part
end

-- Turn the simple "Look" in WeaponConfig into a one-part model (for weapons
-- that don't have a detailed look yet)
local function fallbackSpec(look)
	local kind = if look.Shape == "Cylinder" then "Rod" else (look.Shape or "Block")
	local size = look.Size or Vector3.new(0.8, 0.8, 2)
	if kind == "Rod" then
		size = Vector3.new(size.Y, size.Z, size.X)
	end
	local parts = { { Kind = kind, Size = size, Pos = Vector3.zero, Color = look.Color or Color3.new(1, 1, 1) } }
	return { Parts = parts }
end

---------------------------------------------------------------- Your own models

local function findAttachment(model: Model, name: string): Attachment?
	for _, descendant in model:GetDescendants() do
		if descendant:IsA("Attachment") and descendant.Name == name then
			return descendant
		end
	end
	return nil
end

-- Things a model from the Creator Store might carry that shouldn't come along
local function isUnwanted(instance: Instance): boolean
	return instance:IsA("LuaSourceContainer")
		or instance:IsA("JointInstance")
		or instance:IsA("WeldConstraint")
		or instance:IsA("Constraint")
		or instance:IsA("Humanoid")
		or instance:IsA("ClickDetector")
		or instance:IsA("ProximityPrompt")
		or instance:IsA("Sound")
		or instance:IsA("Tool")
end

local customCache: { [string]: any } = {}

-- The look for a model in ReplicatedStorage > FoodFightModels > Weapons, if
-- there is one
local function customLook(weaponName: string)
	local root = ReplicatedStorage:FindFirstChild("FoodFightModels")
	local folder = root and root:FindFirstChild("Weapons")
	local source = folder and folder:FindFirstChild(weaponName)
	if not source or not source:IsA("Model") then
		return nil
	end
	local cached = customCache[weaponName]
	if cached and cached.Source == source then
		return cached
	end

	-- A clean copy to build from: scaled, scripts removed, parts flattened
	local template = source:Clone()
	for _, descendant in template:GetDescendants() do
		if isUnwanted(descendant) then
			descendant:Destroy()
		end
	end
	local scale = source:GetAttribute("Scale")
	if typeof(scale) == "number" and scale > 0 and math.abs(scale - 1) > 0.001 then
		template:ScaleTo(template:GetScale() * scale)
	end
	local parts: { BasePart } = {}
	for _, descendant in template:GetDescendants() do
		if descendant:IsA("BasePart") then
			table.insert(parts, descendant)
		end
	end
	if #parts == 0 then
		return nil
	end
	for _, part in parts do
		part.Parent = template
	end
	for _, child in template:GetChildren() do
		if not child:IsA("BasePart") then
			child:Destroy() -- empty folders and models left behind
		end
	end

	local gripAttachment = findAttachment(template, "Grip")
	local grip = if gripAttachment then gripAttachment.WorldCFrame else template:GetPivot()
	local muzzleAttachment = findAttachment(template, "Muzzle")
	local supportAttachment = findAttachment(template, "Support")
	local muzzle: Vector3
	if muzzleAttachment then
		muzzle = grip:PointToObjectSpace(muzzleAttachment.WorldPosition)
	else
		-- The front middle of the model
		local front = 0
		local box, size = template:GetBoundingBox()
		for x = -1, 1, 2 do
			for y = -1, 1, 2 do
				for z = -1, 1, 2 do
					local corner = grip:PointToObjectSpace(box:PointToWorldSpace(size * Vector3.new(x, y, z) / 2))
					front = math.min(front, corner.Z)
				end
			end
		end
		local middle = grip:PointToObjectSpace(box.Position)
		muzzle = Vector3.new(middle.X, middle.Y, front)
	end

	local base = WeaponLooks.Models[weaponName]
	local hold = source:GetAttribute("Hold")
	local look = {
		Source = source,
		Template = template,
		Grip = grip,
		Muzzle = muzzle,
		Support = if supportAttachment then grip:PointToObjectSpace(supportAttachment.WorldPosition) else (base and base.Support),
		Hold = if typeof(hold) == "CFrame" then hold else (base and base.Hold),
		Hand = source:GetAttribute("Hand") or (base and base.Hand),
		SpinCenter = base and base.SpinCenter,
		Finger = base and base.Finger,
	}
	customCache[weaponName] = look
	return look
end

local function buildCustom(look, anchored: boolean): (Model, { [BasePart]: CFrame })
	local model = look.Template:Clone()
	local offsets: { [BasePart]: CFrame } = {}
	local handle: BasePart? = nil
	local biggest = -1
	for _, part in model:GetChildren() do
		if part:IsA("BasePart") then
			part.Anchored = anchored
			part.CanCollide = false
			part.CanQuery = false
			part.CanTouch = false
			part.Massless = true
			offsets[part] = look.Grip:ToObjectSpace(part.CFrame)
			local volume = part.Size.X * part.Size.Y * part.Size.Z
			if volume > biggest then
				handle, biggest = part, volume
			end
			if part.Name == "Handle" then
				part.Name = "Part"
			end
		end
	end
	local main = handle :: BasePart
	main.Name = "Handle"
	model.PrimaryPart = main
	if not anchored then
		for part in offsets do
			if part ~= main then
				local weld = Instance.new("WeldConstraint")
				weld.Part0 = main
				weld.Part1 = part
				weld.Parent = part
			end
		end
	end
	return model, offsets
end

-- The look for a weapon: your own model if there is one, else the shapes
-- above, else a simple shape from its Look in WeaponConfig
function WeaponLooks.get(weaponName: string, fallbackLook: any?)
	return customLook(weaponName) or WeaponLooks.Models[weaponName] or (fallbackLook and fallbackSpec(fallbackLook)) or nil
end

---------------------------------------------------------------- Shine

-- The reference game's weapons are glossy plastic: every weapon is drawn
-- smooth and a little shiny (Neon and Glass parts keep their own look).
local GLOSS = 0.06 -- Reflectance: just enough to catch the sky and lights
local KEEP_MATERIAL = {
	[Enum.Material.Neon] = true,
	[Enum.Material.Glass] = true,
	[Enum.Material.ForceField] = true,
}

local function shine(model: Model)
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") and not KEEP_MATERIAL[part.Material] then
			part.Material = Enum.Material.SmoothPlastic
			if part.Transparency < 0.3 then
				part.Reflectance = math.max(part.Reflectance, GLOSS)
			end
		end
	end
end

-- Twinkling star sparkles around a weapon, more for rarer weapons (like
-- the reference game's skins). Commons have none. "scale" is how big the
-- weapon is drawn (1 = real size; first person draws it smaller).
WeaponLooks.SparkleTexture = "rbxassetid://71127116854065"
WeaponLooks.SparkleRate = { 0, 1.5, 3, 5, 7, 10 } -- per rarity, Common .. Mythic

function WeaponLooks.addSparkles(model: Instance, rarity: number, rarityColor: Color3?, scale: number?): ParticleEmitter?
	local rate = WeaponLooks.SparkleRate[math.clamp(math.floor(rarity), 1, #WeaponLooks.SparkleRate)]
	if rate <= 0 then
		return nil
	end
	-- Sparkle around the biggest piece (usually the body of the weapon)
	local biggest: BasePart? = nil
	local volume = 0
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") then
			local v = part.Size.X * part.Size.Y * part.Size.Z
			if v > volume then
				biggest, volume = part, v
			end
		end
	end
	if not biggest then
		return nil
	end
	local size = 0.45 * (scale or 1)
	local emitter = Instance.new("ParticleEmitter")
	emitter.Name = "Sparkles"
	emitter.Texture = WeaponLooks.SparkleTexture
	emitter.Rate = rate
	emitter.Lifetime = NumberRange.new(0.45, 0.8)
	emitter.Speed = NumberRange.new(0)
	emitter.Rotation = NumberRange.new(0, 45)
	emitter.Shape = Enum.ParticleEmitterShape.Box
	emitter.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
	emitter.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0),
		NumberSequenceKeypoint.new(0.35, size),
		NumberSequenceKeypoint.new(1, 0),
	})
	emitter.Color = ColorSequence.new(Color3.new(1, 1, 1):Lerp(rarityColor or Color3.new(1, 1, 1), 0.3))
	emitter.LightEmission = 1
	emitter.LightInfluence = 0
	emitter.Brightness = 2
	emitter.LockedToPart = true -- they ride along with the weapon
	emitter.ZOffset = 0.3
	emitter.Parent = biggest
	return emitter
end

-- Builds the parts for a weapon. Returns:
--   model    a Model holding the parts (part 1 is named "Handle")
--   offsets  each part's CFrame relative to the grip
-- anchored = true for things you move yourself (first-person, thrown items);
-- false for Tools (the parts get welded to the Handle).
function WeaponLooks.build(weaponName: string, anchored: boolean, fallbackLook): (Model?, { [BasePart]: CFrame })
	local spec = WeaponLooks.get(weaponName, fallbackLook)
	local offsets: { [BasePart]: CFrame } = {}
	if not spec then
		return nil, offsets
	end
	if spec.Template then
		local model, customOffsets = buildCustom(spec, anchored)
		model.Name = weaponName
		shine(model)
		return model, customOffsets
	end
	local model = Instance.new("Model")
	model.Name = weaponName
	local handle: Part? = nil

	local function add(partSpec, name: string, position: Vector3, rotation: CFrame)
		local part = newPart(partSpec, name)
		local extra = applyShape(part, partSpec)
		if partSpec.Squeeze then
			-- true, or which of the part's own size axes squish (a Vector3)
			part:SetAttribute("Squeeze", if typeof(partSpec.Squeeze) == "Vector3" then partSpec.Squeeze else true)
		end
		if partSpec.Spin then
			part:SetAttribute("Spin", true)
		end
		local cf = CFrame.new(position) * rotation * extra
		part.CFrame = cf
		part.Anchored = anchored
		offsets[part] = cf
		part.Parent = model
		return part
	end

	for i, partSpec in spec.Parts do
		local rot = partSpec.Rot or Vector3.zero
		local rotation = CFrame.Angles(math.rad(rot.X), math.rad(rot.Y), math.rad(rot.Z))
		local name = if i == 1 then "Handle" else "Part"
		if partSpec.Kind == "Pill" then
			-- A rod with a ball on each end
			local d = partSpec.Size.X
			local length = math.max(partSpec.Size.Z - d, 0.05)
			local function piece(kind: string, size: Vector3)
				return {
					Kind = kind,
					Size = size,
					Color = partSpec.Color,
					Mat = partSpec.Mat,
					Alpha = partSpec.Alpha,
					Squeeze = partSpec.Squeeze,
					Spin = partSpec.Spin,
				}
			end
			local body = piece("Rod", Vector3.new(d, d, length))
			local cap = piece("Ball", Vector3.new(d, d, d))
			local part = add(body, name, partSpec.Pos, rotation)
			add(cap, "Part", (CFrame.new(partSpec.Pos) * rotation * CFrame.new(0, 0, length / 2)).Position, rotation)
			add(cap, "Part", (CFrame.new(partSpec.Pos) * rotation * CFrame.new(0, 0, -length / 2)).Position, rotation)
			if i == 1 then
				handle = part
			end
		else
			local part = add(partSpec, name, partSpec.Pos, rotation)
			if i == 1 then
				handle = part
			end
		end
	end

	if handle then
		model.PrimaryPart = handle
		if not anchored then
			for part in offsets do
				if part ~= handle then
					local weld = Instance.new("WeldConstraint")
					weld.Part0 = handle
					weld.Part1 = part
					weld.Parent = part
				end
			end
		end
	end
	shine(model)
	return model, offsets
end

return WeaponLooks
