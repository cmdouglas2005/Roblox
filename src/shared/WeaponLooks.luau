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
-- Optional last argument: { Rot = Vector3 (degrees), Mat = material, Alpha = transparency }
--
-- Each look can also set:
--   Muzzle   where shots come out (relative to the grip)
--   Support  where the left hand holds it (leave out for one-handed)
--   Hold     where it sits on your screen in first person (a CFrame, camera-relative)

local WeaponLooks = {}

local V = Vector3.new
local function c(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end

local function shape(kind: string)
	return function(size: Vector3, position: Vector3, color: Color3, options: { [string]: any }?)
		local o = options or {}
		return { Kind = kind, Size = size, Pos = position, Color = color, Rot = o.Rot, Mat = o.Mat, Alpha = o.Alpha }
	end
end
local Block = shape("Block")
local Ball = shape("Ball")
local Disc = shape("Disc")
local Rod = shape("Rod")
local Pill = shape("Pill")

local GRIP = V(0.3, 0.85, 0.4)
local PISTOL_GRIP = V(0.28, 0.75, 0.38)
local PISTOL_SUPPORT = V(0.05, -0.2, 0.05)

WeaponLooks.Models = {
	---------------------------------------------------------------- Primary
	["Cheeseburger"] = {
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
		Muzzle = V(0, 0.75, -2.35),
		Support = V(0, 0.4, -1.2),
		Parts = {
			Block(GRIP, V(0, 0, 0), c(150, 20, 20)),
			Pill(V(0.8, 0.8, 2.0), V(0, 0.75, -0.65), c(210, 25, 25)),
			Rod(V(0.82, 0.82, 0.6), V(0, 0.75, -0.55), c(250, 250, 245)),
			Rod(V(0.5, 0.5, 0.35), V(0, 0.75, -1.75), c(250, 250, 245)),
			Rod(V(0.18, 0.18, 0.5), V(0, 0.75, -2.1), c(250, 250, 245)),
			Block(V(0.35, 0.6, 0.25), V(0, 0.15, -0.9), c(220, 40, 40)),
		},
	},
	["Boba Tea"] = {
		Muzzle = V(0, 0.85, -2.6),
		Support = V(0, 0.35, -1.0),
		Parts = {
			Block(GRIP, V(0, 0, 0), c(130, 95, 70)),
			Rod(V(0.95, 0.95, 1.5), V(0, 0.85, -0.6), c(215, 175, 130), { Alpha = 0.15 }),
			Ball(V(0.26, 0.26, 0.26), V(0.2, 0.55, -0.2), c(45, 30, 30)),
			Ball(V(0.26, 0.26, 0.26), V(-0.2, 0.55, -0.45), c(45, 30, 30)),
			Ball(V(0.26, 0.26, 0.26), V(0.15, 0.6, -0.8), c(45, 30, 30)),
			Ball(V(0.26, 0.26, 0.26), V(-0.15, 0.62, -1.0), c(45, 30, 30)),
			Rod(V(1.0, 1.0, 0.12), V(0, 0.85, -1.4), c(240, 240, 245)),
			Rod(V(0.22, 0.22, 1.1), V(0, 0.85, -1.95), c(255, 130, 180)),
		},
	},
	["Bucket of Chicken"] = {
		Muzzle = V(0, 0.95, -2.9),
		Support = V(0, 0.35, -1.5),
		Hold = CFrame.new(1.05, -1.5, -1.5),
		Parts = {
			Block(GRIP, V(0, 0, 0), c(160, 30, 30)),
			Rod(V(1.6, 1.6, 1.5), V(0, 0.95, -0.7), c(220, 40, 40)),
			Rod(V(1.62, 1.62, 0.22), V(0, 0.95, -0.25), c(250, 250, 250)),
			Rod(V(1.62, 1.62, 0.22), V(0, 0.95, -1.15), c(250, 250, 250)),
			Pill(V(0.45, 0.45, 1.0), V(0.35, 1.2, -1.7), c(210, 140, 50)),
			Pill(V(0.45, 0.45, 1.0), V(-0.35, 1.15, -1.65), c(200, 130, 45)),
			Pill(V(0.45, 0.45, 1.0), V(0, 0.7, -1.7), c(215, 145, 55)),
			Rod(V(0.3, 0.3, 1.0), V(0, 0.95, -2.35), c(70, 70, 75), { Mat = Enum.Material.Metal }),
			Block(V(0.55, 0.6, 0.7), V(-0.65, 0.55, -0.7), c(245, 245, 245)),
			Block(V(0.57, 0.15, 0.72), V(-0.65, 0.7, -0.7), c(220, 40, 40)),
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
		Muzzle = V(0, 0.85, -2.3),
		Support = V(0, 0.3, -1.3),
		Hold = CFrame.new(1.0, -1.45, -1.4),
		Parts = {
			Block(GRIP, V(0, 0, 0), c(200, 30, 30)),
			Rod(V(1.5, 1.5, 1.4), V(0, 0.9, -0.6), c(230, 40, 40)),
			Rod(V(1.52, 1.52, 0.2), V(0, 0.9, -0.1), c(255, 255, 255)),
			Rod(V(1.52, 1.52, 0.2), V(0, 0.9, -1.2), c(255, 255, 255)),
			Ball(V(0.4, 0.4, 0.4), V(0.3, 1.4, -1.3), c(255, 245, 210)),
			Ball(V(0.42, 0.42, 0.42), V(-0.35, 1.3, -1.35), c(255, 240, 200)),
			Ball(V(0.4, 0.4, 0.4), V(0, 1.55, -1.2), c(255, 248, 215)),
			Ball(V(0.38, 0.38, 0.38), V(0.45, 0.95, -1.4), c(255, 245, 210)),
			Ball(V(0.4, 0.4, 0.4), V(-0.4, 0.75, -1.35), c(255, 240, 200)),
			Rod(V(0.3, 0.3, 0.9), V(0.2, 0.85, -1.75), c(240, 240, 240)),
			Rod(V(0.3, 0.3, 0.9), V(-0.2, 0.85, -1.75), c(240, 240, 240)),
		},
	},
	["Oversized Burrito"] = {
		Muzzle = V(0, 1.05, -2.75),
		Support = V(0, 0.3, -1.4),
		Hold = CFrame.new(1.05, -1.5, -1.4),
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

	---------------------------------------------------------------- Secondary
	["Mustard Bottle"] = {
		Muzzle = V(0, 0.55, -1.65),
		Support = PISTOL_SUPPORT,
		Parts = {
			Block(PISTOL_GRIP, V(0, 0, 0), c(220, 170, 20)),
			Pill(V(0.6, 0.6, 1.3), V(0, 0.55, -0.4), c(250, 210, 30)),
			Rod(V(0.4, 0.4, 0.25), V(0, 0.55, -1.1), c(220, 50, 40)),
			Rod(V(0.14, 0.14, 0.35), V(0, 0.55, -1.4), c(220, 50, 40)),
		},
	},
	["Hot Sauce Bottle"] = {
		Muzzle = V(0, 0.55, -1.6),
		Support = PISTOL_SUPPORT,
		Parts = {
			Block(PISTOL_GRIP, V(0, 0, 0), c(140, 35, 20)),
			Rod(V(0.55, 0.55, 1.0), V(0, 0.55, -0.3), c(230, 60, 20), { Alpha = 0.1 }),
			Rod(V(0.57, 0.57, 0.45), V(0, 0.55, -0.3), c(245, 235, 205)),
			Rod(V(0.26, 0.26, 0.45), V(0, 0.55, -1.0), c(230, 60, 20)),
			Rod(V(0.32, 0.32, 0.25), V(0, 0.55, -1.35), c(40, 140, 60)),
		},
	},
	["Juice Box"] = {
		Muzzle = V(0, 1.35, -1.5),
		Support = PISTOL_SUPPORT,
		Parts = {
			Block(PISTOL_GRIP, V(0, 0, 0), c(220, 120, 30)),
			Block(V(0.8, 1.0, 0.55), V(0, 0.65, -0.35), c(250, 150, 40)),
			Block(V(0.82, 0.45, 0.4), V(0, 0.65, -0.35), c(255, 255, 255)),
			Ball(V(0.08, 0.3, 0.3), V(0.42, 0.65, -0.35), c(255, 160, 30)),
			Disc(V(0.12, 0.25, 0.12), V(0, 1.25, -0.55), c(250, 250, 250)),
			Rod(V(0.12, 0.12, 0.95), V(0, 1.35, -1.0), c(250, 250, 250)),
		},
	},

	---------------------------------------------------------------- Melee
	["Baguette"] = {
		Hold = CFrame.new(1.05, -1.2, -1.25) * CFrame.Angles(math.rad(55), math.rad(-15), math.rad(-20)),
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
		Hold = CFrame.new(0.95, -1.1, -1.3) * CFrame.Angles(math.rad(40), math.rad(-10), math.rad(-15)),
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
	Primary = CFrame.new(0.95, -1.4, -1.4),
	Secondary = CFrame.new(0.8, -1.05, -1.25),
	Melee = CFrame.new(1.05, -1.2, -1.25) * CFrame.Angles(math.rad(55), math.rad(-15), math.rad(-20)),
	Throwable = CFrame.new(0.9, -1.0, -1.4),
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

function WeaponLooks.get(weaponName: string, fallbackLook)
	return WeaponLooks.Models[weaponName] or (fallbackLook and fallbackSpec(fallbackLook)) or nil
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
	local model = Instance.new("Model")
	model.Name = weaponName
	local handle: Part? = nil

	local function add(partSpec, name: string, position: Vector3, rotation: CFrame)
		local part = newPart(partSpec, name)
		local extra = applyShape(part, partSpec)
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
			local body = { Kind = "Rod", Size = Vector3.new(d, d, length), Color = partSpec.Color, Mat = partSpec.Mat, Alpha = partSpec.Alpha }
			local cap = { Kind = "Ball", Size = Vector3.new(d, d, d), Color = partSpec.Color, Mat = partSpec.Mat, Alpha = partSpec.Alpha }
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
	return model, offsets
end

return WeaponLooks
