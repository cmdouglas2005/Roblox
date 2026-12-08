-- Viewmodel: the arms and food weapon you see in first person.
--
-- It uses the same model as the weapon itself (shared/WeaponLooks), and
-- moves it every frame with springs: it sways when you turn, bobs when you
-- run, kicks when you shoot, tips down when you reload, swings for melee,
-- tilts when you slide and pulls back from walls. Each food is used like the
-- real thing (shared/WeaponUse): bottles squish when you squeeze them,
-- fries and nuggets are thrown by your right hand from the box in your left,
-- popcorn gets tossed, salt gets shaken, a pizza spins. When you use an
-- ability (Q, E or X), your left hand brings up the grenade and throws it
-- while the weapon dips.
-- Hold right-click to aim down sights: the weapon comes up to the middle of
-- the screen. The real weapon in your character's hand is hidden on your
-- own screen.
--
-- Tune where each weapon sits on screen with "Hold" in WeaponLooks, and how
-- big it looks with VIEW_SIZE below. To try sizes while play-testing, run
-- this in Studio's command bar:
--   game.Players:GetPlayers()[1]:SetAttribute("ViewSize", 1.2) -- 20% bigger
--   game.Players:GetPlayers()[1]:SetAttribute("ViewOffset", Vector3.new(0, 0.1, 0)) -- right, up, back

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local WeaponConfig = require(Shared:WaitForChild("WeaponConfig"))
local WeaponLooks = require(Shared:WaitForChild("WeaponLooks"))
local Stances = require(Shared:WaitForChild("Stances"))
local WeaponUse = require(Shared:WaitForChild("WeaponUse"))
local FpsState = require(script.Parent:WaitForChild("FpsState"))
local Spring = require(script.Parent:WaitForChild("Spring"))

local Viewmodel = {}

-- Everything is built smaller and closer to the camera. It looks the same
-- size on screen, but pokes through walls much less.
local SCALE = 0.6
-- How big each kind of weapon looks in your hands (on top of SCALE)
local VIEW_SIZE = { Primary = 0.6, Secondary = 0.72, Melee = 0.66, Throwable = 0.46 }
local ARM_SIZE = 0.9 -- hands and sleeves
local AIM_GAP = 0.28 -- while aiming, the weapon's top sits this far under the crosshair (share of half the screen)
local AIM_SIZE = 1.1 -- while aiming, how much bigger the weapon looks than at the hip
local SLEEVE = Color3.fromRGB(52, 54, 66) -- dark chef jacket sleeves (white ones glare in bright light)
local CUFF = Color3.fromRGB(225, 60, 50)

local player = Players.LocalPlayer

type Piece = { Part: BasePart, Offset: CFrame }

local function scaled(cf: CFrame): CFrame
	return CFrame.new(cf.Position * SCALE) * cf.Rotation
end

local function smooth(t: number): number
	t = math.clamp(t, 0, 1)
	return t * t * (3 - 2 * t)
end

local rig = Instance.new("Model")
rig.Name = "Viewmodel"

local outline = Instance.new("Highlight")
outline.FillTransparency = 1
outline.OutlineColor = Color3.fromRGB(25, 20, 20)
outline.OutlineTransparency = 0.25
outline.DepthMode = Enum.HighlightDepthMode.Occluded
outline.Parent = rig

local function newPart(size: Vector3, color: Color3, parent: Instance): Part
	local part = Instance.new("Part")
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Size = size * SCALE
	part.Color = color
	part.Material = Enum.Material.SmoothPlastic
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Parent = parent
	return part
end

-- Arms: a round sleeve, a cuff and a hand on each side. The sleeve
-- stretches from the hand back to a "shoulder" point just off the bottom of
-- the screen. (Sleeves and cuffs are cylinders, which run along their X.)
type Arm = { Sleeve: Part, Cuff: Part, Hand: Part, Shoulder: Vector3 }
local SLEEVE_WIDTH = 0.52
local CUFF_WIDTH = 0.58
local function newArm(shoulder: Vector3): Arm
	local sleeve = newPart(Vector3.new(1.8, SLEEVE_WIDTH, SLEEVE_WIDTH), SLEEVE, rig)
	sleeve.Shape = Enum.PartType.Cylinder
	sleeve.Material = Enum.Material.Fabric
	local cuff = newPart(Vector3.new(0.2, CUFF_WIDTH, CUFF_WIDTH), CUFF, rig)
	cuff.Shape = Enum.PartType.Cylinder
	return {
		Sleeve = sleeve,
		Cuff = cuff,
		Hand = newPart(Vector3.new(0.44, 0.5, 0.5), Color3.fromRGB(255, 205, 160), rig),
		Shoulder = shoulder * SCALE, -- camera space
	}
end
local ALONG = CFrame.Angles(0, math.rad(90), 0) -- turns a cylinder's X to point where a CFrame looks
local rightArm = newArm(Vector3.new(1.5, -1.5, 0.4))
local leftArm = newArm(Vector3.new(-1.0, -1.4, 0.5))
local armScale = SCALE

-- Live size tuning (see the top of this file)
local function tuning(): (number, Vector3)
	local size = player:GetAttribute("ViewSize")
	local offset = player:GetAttribute("ViewOffset")
	return if typeof(size) == "number" and size > 0 then size else 1,
		if typeof(offset) == "Vector3" then offset else Vector3.zero
end

local function sizeArms()
	armScale = SCALE * ARM_SIZE * (tuning())
	for _, arm in { rightArm, leftArm } do
		arm.Hand.Size = Vector3.new(0.44, 0.5, 0.5) * armScale
		arm.Cuff.Size = Vector3.new(0.2, CUFF_WIDTH, CUFF_WIDTH) * armScale
		arm.Sleeve.Size = Vector3.new(arm.Sleeve.Size.X, SLEEVE_WIDTH * armScale, SLEEVE_WIDTH * armScale)
	end
end
sizeArms()

-- A finger poking up out of your fist (a pizza spins on it)
local finger = newPart(Vector3.new(0.12, 0.3, 0.12), Color3.fromRGB(255, 205, 160), rig)
finger.LocalTransparencyModifier = 1
local fingerLength = 0

-- The sugar packet you pour into your mouth
local packet = Instance.new("Model")
packet.Name = "SugarPacket"
local packetBody = newPart(Vector3.new(0.6, 0.85, 0.1), Color3.fromRGB(255, 255, 255), packet)
local packetStripe = newPart(Vector3.new(0.62, 0.24, 0.12), Color3.fromRGB(255, 120, 170), packet)
local packetLabel = Instance.new("SurfaceGui")
packetLabel.Face = Enum.NormalId.Front
packetLabel.CanvasSize = Vector2.new(120, 170)
packetLabel.LightInfluence = 0.5
packetLabel.Parent = packetBody
local packetText = Instance.new("TextLabel")
packetText.Size = UDim2.new(1, 0, 0.3, 0)
packetText.Position = UDim2.fromScale(0, 0.06)
packetText.BackgroundTransparency = 1
packetText.Font = Enum.Font.FredokaOne
packetText.Text = "SUGAR"
packetText.TextScaled = true
packetText.TextColor3 = Color3.fromRGB(230, 80, 130)
packetText.Parent = packetLabel
local spout = Instance.new("Attachment")
spout.Position = Vector3.new(0, 0.42 * SCALE, 0)
spout.Parent = packetBody
local sugarStream = Instance.new("ParticleEmitter")
sugarStream.Color = ColorSequence.new(Color3.new(1, 1, 1))
sugarStream.Size = NumberSequence.new(0.035)
sugarStream.Rate = 160
sugarStream.Lifetime = NumberRange.new(0.25, 0.35)
sugarStream.Speed = NumberRange.new(1, 2)
sugarStream.EmissionDirection = Enum.NormalId.Top
sugarStream.SpreadAngle = Vector2.new(12, 12)
sugarStream.Acceleration = Vector3.new(0, -25, 0)
sugarStream.LightEmission = 0.5
sugarStream.Enabled = false
sugarStream.Parent = spout

-- The current weapon
local weaponModel: Model? = nil
local weaponPieces: { Piece } = {}
local weaponHidden = false
local currentTool: Tool? = nil
local currentStats: any = nil
local hold = CFrame.new()
local aimHold: CFrame? = nil -- where it sits while aiming down sights
local aimReach = 2
local muzzle: Vector3? = nil
local support: Vector3? = nil
local reach = 2
local lastMuzzle: Vector3? = nil
local toolConnection: RBXScriptConnection? = nil

-- Springs that make it all move
local sway = Spring.new(12, 0.65) -- X: tip up/down, Y: turn left/right (radians)
local recoilPos = Spring.new(24, 0.82) -- kick back (studs)
local recoilRot = Spring.new(22, 0.72) -- kick up, sideways, roll (radians)
local lowered = Spring.new(13, 0.78) -- X: 1 = out of view (switching weapons, pouring sugar); it overshoots a little as it settles
local moveSway = Spring.new(9, 0.7) -- the weapon lags behind when you start moving or strafe (X: sideways, Z: forward/back)
local wallPush = Spring.new(14, 1) -- X: 1 = pulled all the way back from a wall
local stanceSpring = Spring.new(10, 0.9) -- X: roll, Y: sideways, Z: up/down
local landSpring = Spring.new(16, 0.6) -- dip when you land
local aimSpring = Spring.new(18, 1) -- X: 1 = aiming down sights

local lastCamera: CFrame? = nil
local strafeRoll = 0
local airLift = 0
local bobClock = 0
local bobAmount = 0
local crawlClock = 0
local crawlAmount = 0
local wasGrounded = true
local lastFallSpeed = 0
local reloadStart: number? = nil
local hiddenUntil = 0
local action: { Kind: string, Start: number, Length: number, Released: boolean? }? = nil

-- How the current weapon is used (shared/WeaponUse)
local currentUse: { [string]: any } = {}
local leftHanded = false -- the box is in your left hand and your right hand throws
local lastShotAt = -math.huge
local useAction: { Kind: string, Start: number, Length: number }? = nil
-- Squeezing: parts that squish, with their normal size
type Squishy = { Part: BasePart, Base: Vector3, Axes: Vector3 }
local squishy: { Squishy } = {}
local squeezeAmount = 0
local appliedSqueeze = 0
-- Spinning (a pizza on your finger): the parts that spin, and around where
local spinParts: { [BasePart]: boolean } = {}
local spinCenter = Vector3.zero
local spinSpeed = 0
local spinAngle = 0
-- Throwing from the box: the piece in your right hand, and when the last throw started
local handItem: Model? = nil
local handPieces: { Piece } = {}
local throwStarted = -math.huge
local throwLength = 0.3

-- A throw with E: the food in your left hand, and when it leaves your hand
type Throw = { Start: number, Length: number, Release: number, Underhand: boolean, Model: Model, Pieces: { Piece } }
local throwing: Throw? = nil

local function hideRealTool(tool: Tool)
	for _, descendant in tool:GetDescendants() do
		if descendant:IsA("BasePart") then
			descendant.LocalTransparencyModifier = 1
		elseif descendant:IsA("ParticleEmitter") and descendant.Name == "Sparkles" then
			-- Other players see the real tool's sparkles; you see the first-person ones
			descendant.Enabled = false
		end
	end
end

local function setWeaponHidden(hidden: boolean)
	if hidden == weaponHidden then
		return
	end
	weaponHidden = hidden
	for _, piece in weaponPieces do
		piece.Part.LocalTransparencyModifier = if hidden then 1 else 0
	end
	if weaponModel then
		for _, descendant in weaponModel:GetDescendants() do
			if descendant:IsA("ParticleEmitter") then
				descendant.Enabled = not hidden
				if hidden then
					descendant:Clear()
				end
			end
		end
	end
end

-- Scale a part for first person (file meshes don't grow with their part)
local function shrink(part: BasePart, size: number)
	part.Size *= size
	part.CastShadow = false
	local mesh = part:FindFirstChildOfClass("SpecialMesh")
	if mesh and mesh.MeshType == Enum.MeshType.FileMesh then
		mesh.Scale *= size
	end
end

-- How much smaller than its real size a weapon is drawn in first person
local function viewScale(slot: string?): number
	return SCALE * (VIEW_SIZE[slot or ""] or 0.7) * (tuning())
end

local CORNERS = {}
for x = -1, 1, 2 do
	for y = -1, 1, 2 do
		for z = -1, 1, 2 do
			table.insert(CORNERS, Vector3.new(x, y, z) / 2)
		end
	end
end

-- Show a new weapon (or nothing). Called when you equip a tool.
-- quick = true: it appears right away instead of coming up from below
function Viewmodel.setTool(tool: Tool?, quick: boolean?)
	if toolConnection then
		toolConnection:Disconnect()
		toolConnection = nil
	end
	if weaponModel then
		weaponModel:Destroy()
		weaponModel = nil
	end
	table.clear(weaponPieces)
	table.clear(squishy)
	table.clear(spinParts)
	if handItem then
		handItem:Destroy()
		handItem = nil
	end
	table.clear(handPieces)
	weaponHidden = false
	currentTool = tool
	currentStats = nil
	currentUse = {}
	leftHanded = false
	useAction = nil
	squeezeAmount, appliedSqueeze = 0, 0
	spinSpeed, spinAngle = 0, 0
	fingerLength = 0
	finger.LocalTransparencyModifier = 1
	throwStarted = -math.huge
	action = nil
	reloadStart = nil
	if not tool then
		return
	end

	local stats = WeaponConfig.getStats(tool.Name, (tool:GetAttribute("Rarity") :: number?) or 1)
	currentStats = stats
	hideRealTool(tool)
	toolConnection = tool.DescendantAdded:Connect(function(descendant)
		if descendant:IsA("BasePart") then
			descendant.LocalTransparencyModifier = 1
		elseif descendant:IsA("ParticleEmitter") and descendant.Name == "Sparkles" then
			descendant.Enabled = false
		end
	end)
	if not stats then
		return
	end

	local look = WeaponLooks.get(tool.Name, stats.Look)
	local model, offsets = WeaponLooks.build(tool.Name, true, stats.Look)
	local size = viewScale(WeaponConfig.holdSlot(stats)) -- LMGs and rockets are drawn big, like a Primary
	currentUse = WeaponUse.get(tool.Name)
	leftHanded = look ~= nil and look.Hand == "Left" and currentUse.Action == "Throw"
	if model then
		local center = Vector3.zero
		local count = 0
		for part, offset in offsets do
			shrink(part, size)
			local scaledOffset = CFrame.new(offset.Position * size) * offset.Rotation
			table.insert(weaponPieces, { Part = part, Offset = scaledOffset })
			local squeeze = part:GetAttribute("Squeeze")
			if squeeze then
				-- Cylinders run along their X, so they get thinner in Y and Z.
				-- Balls shrink evenly; boxes squish in width and height. A
				-- Vector3 picks the axes itself.
				local shape = if part:IsA("Part") then part.Shape else nil
				table.insert(squishy, {
					Part = part,
					Base = part.Size,
					Axes = if typeof(squeeze) == "Vector3" and shape ~= Enum.PartType.Ball
						then squeeze
						elseif shape == Enum.PartType.Cylinder then Vector3.new(0, 1, 1)
						elseif shape == Enum.PartType.Ball then Vector3.one
						else Vector3.new(1, 1, 0),
				})
			end
			if part:GetAttribute("Spin") then
				spinParts[part] = true
				center += scaledOffset.Position
				count += 1
			end
		end
		spinCenter = if look and look.SpinCenter then look.SpinCenter * size else center / math.max(count, 1)
		model.Parent = rig
		weaponModel = model
		-- Glossy star sparkles on rarer weapons, drawn at first-person size
		WeaponLooks.addSparkles(model, (tool:GetAttribute("Rarity") :: number?) or 1, stats.RarityColor, size)
	end
	-- The piece of food your right hand throws (fries, nuggets)
	if leftHanded and currentUse.Shot then
		local item = Instance.new("Model")
		item.Name = "InHand"
		local parts, pieceOffsets = WeaponUse.buildPiece(currentUse.Shot)
		for k, part in parts do
			shrink(part, size * 1.15)
			part.Parent = item
			local offset = pieceOffsets[k]
			table.insert(handPieces, { Part = part, Offset = CFrame.new(offset.Position * size * 1.15) * offset.Rotation })
		end
		item.Parent = rig
		handItem = item
	end
	local _, nudge = tuning()
	local baseHold = (look and look.Hold) or WeaponLooks.DefaultHold[WeaponConfig.holdSlot(stats)] or CFrame.new(1.0, -1.1, -1.7)
	hold = scaled(baseHold + nudge)
	muzzle = if look and look.Muzzle then look.Muzzle * size else nil
	support = if look and look.Support then look.Support * size else nil
	reach = -hold.Position.Z + (if muzzle then -muzzle.Z else 1.2 * size)
	sizeArms()
	-- A pizza spinning on your finger: the finger goes from the top of your
	-- fist up to the bottom of the pizza
	if look and look.Finger and next(spinParts) ~= nil then
		fingerLength = math.max(0, spinCenter.Y - 0.05 * size - 0.15 * armScale)
		finger.Size = Vector3.new(0.12 * armScale, math.max(fingerLength, 0.01), 0.12 * armScale)
	end

	-- Aiming down sights: the weapon comes to the middle of the screen with
	-- its top just under the crosshair. It also moves further away, so the
	-- zoom doesn't make it fill the screen.
	aimHold = nil
	if stats.AimFov and leftHanded then
		-- Thrown food: the box stays in your left hand, and your throwing hand
		-- comes in toward the middle (see update)
		aimHold = hold * CFrame.new(0.1 * SCALE, 0.05 * SCALE, 0)
		aimReach = reach
	elseif stats.AimFov then
		local top, topZ = 0, 0
		for _, piece in weaponPieces do
			for _, corner in CORNERS do
				local point = piece.Offset * (piece.Part.Size * corner)
				if point.Y > top then
					top, topZ = point.Y, point.Z
				end
			end
		end
		local zoom = math.tan(math.rad(GameConfig.FieldOfView / 2)) / math.tan(math.rad(stats.AimFov / 2))
		local depth = -hold.Position.Z * math.clamp(zoom, 1, 1.8) / AIM_SIZE
		local gap = AIM_GAP * math.tan(math.rad(stats.AimFov / 2)) * (depth - topZ)
		aimHold = CFrame.new(-(if muzzle then muzzle.X else 0), -top - gap, -depth)
		aimReach = depth + (if muzzle then -muzzle.Z else 1.2 * size)
	end

	-- Outline in the weapon's rarity color (dark for Common)
	if (tool:GetAttribute("Rarity") or 1) >= 2 then
		outline.OutlineColor = stats.RarityColor
		outline.OutlineTransparency = 0
	else
		outline.OutlineColor = Color3.fromRGB(25, 20, 20)
		outline.OutlineTransparency = 0.25
	end

	-- Bring it up from below the screen
	lowered:reset(Vector3.new(if quick then 0.3 else 1, 0, 0))
end

-- Quick melee (F): the melee weapon swings for a moment, then the weapon
-- you were holding comes back up
local quickToken = 0
function Viewmodel.quickMelee(tool: Tool, stats, length: number)
	quickToken += 1
	local token = quickToken
	Viewmodel.setTool(tool, true)
	Viewmodel.onFire(stats)
	task.delay(length, function()
		if quickToken == token and currentTool == tool then
			Viewmodel.setTool(FpsState.tool)
		end
	end)
end

-- Where your shots come out, in the world (for tracers)
function Viewmodel.muzzlePosition(): Vector3?
	return lastMuzzle
end

local function endThrow()
	if throwing then
		throwing.Model:Destroy()
		throwing = nil
	end
end

-- Throw a grenade (or drop a trap) with the left hand. length = how long the
-- whole move takes, release = when the food leaves your hand (seconds).
function Viewmodel.throwFood(stats, length: number, release: number)
	endThrow()
	local model, offsets = WeaponLooks.build(stats.Name, true, stats.Look)
	if not model then
		return
	end
	-- Hold it by its middle
	local center = Vector3.zero
	local count = 0
	for _, offset in offsets do
		center += offset.Position
		count += 1
	end
	center /= math.max(count, 1)
	local pieces: { Piece } = {}
	local size = viewScale("Throwable")
	for part, offset in offsets do
		shrink(part, size)
		local centered = CFrame.new(-center) * offset
		table.insert(pieces, { Part = part, Offset = CFrame.new(centered.Position * size) * centered.Rotation })
	end
	model.Parent = rig
	local current: Throw = {
		Start = os.clock(),
		Length = length,
		Release = release / length,
		Underhand = stats.Kind == "trap",
		Model = model,
		Pieces = pieces,
	}
	throwing = current
	task.delay(length + 0.1, function()
		if throwing == current then
			endThrow()
		end
	end)
end

-- Where the left hand is during a throw (camera space, before scaling)
local OVERHAND = {
	{ 0, Vector3.new(-0.9, -1.9, -1.2), 0.2 },
	{ 0.3, Vector3.new(-0.85, -0.35, -1.1), -0.6 },
	{ 0.44, Vector3.new(-0.25, -0.2, -2.1), 0.45 },
	{ 1, Vector3.new(-0.7, -2.0, -1.4), 0.3 },
}
local UNDERHAND = {
	{ 0, Vector3.new(-0.8, -1.9, -1.2), 0.3 },
	{ 0.3, Vector3.new(-0.75, -1.2, -1.0), 0.6 },
	{ 0.44, Vector3.new(-0.35, -0.85, -2.0), -0.3 },
	{ 1, Vector3.new(-0.7, -2.0, -1.3), 0.2 },
}
local function throwHand(path, p: number): (Vector3, number)
	for i = 1, #path - 1 do
		local a, b = path[i], path[i + 1]
		if p <= b[1] then
			local t = smooth((p - a[1]) / (b[1] - a[1]))
			return a[2]:Lerp(b[2], t), a[3] + (b[3] - a[3]) * t
		end
	end
	local last = path[#path]
	return last[2], last[3]
end

local function startAction(kind: string, length: number)
	action = { Kind = kind, Start = os.clock(), Length = length, Released = false }
end

-- Called every time you fire
function Viewmodel.onFire(stats)
	if stats.Kind == "melee" then
		if stats.Name == "Pizza Cutter" then
			startAction("stab", 0.25)
		else
			startAction("swing", 0.38)
		end
		return
	elseif stats.Kind == "trap" then
		startAction("drop", 0.4)
		return
	elseif stats.Slot == "Throwable" then
		startAction("throw", 0.45)
		return
	end
	local now = os.clock()
	lastShotAt = now
	local use = WeaponUse.get(stats.Name)
	if use.Action == "Spear" then
		startAction("spear", 0.55)
	elseif use.Action == "Throw" then
		throwStarted = now
		throwLength = math.max(stats.Cooldown or 0.3, 0.22)
	elseif use.Action then
		local lengths = { Flick = 0.16, Toss = 0.26, Shake = 0.22, Blow = 0.12, Squeeze = 0.1, Kick = 0.2 }
		useAction = { Kind = use.Action, Start = now, Length = math.min(lengths[use.Action] or 0.15, math.max(stats.Cooldown or 0.15, 0.06)) }
	end
	-- Squeezing, flicking and throwing kick less than a launcher
	local kick = use.Kick or (if use.Action == "Kick" or not use.Action then 1 else 0.7)
	local weight = math.clamp((stats.Damage or 10) * (stats.Pellets or 1) / 100, 0.08, 1.2) * kick
	recoilPos:kick(Vector3.new((math.random() - 0.5) * 0.03, 0.03 * weight, 0.1 + 0.3 * weight))
	recoilRot:kick(Vector3.new(0.035 + 0.22 * weight, (math.random() - 0.5) * 0.08 * weight, (math.random() - 0.5) * 0.14 * weight))
end

-- The hand move for each shot (see shared/WeaponUse)
local function useOffset(now: number): CFrame
	local current = useAction
	if not current then
		return CFrame.identity
	end
	local t = (now - current.Start) / current.Length
	if t >= 1 then
		useAction = nil
		return CFrame.identity
	end
	local k = math.sin(t * math.pi)
	local kind = current.Kind
	if kind == "Flick" then
		-- A quick flick of the wrist: tip up and forward
		return scaled(CFrame.new(0, 0.06 * k, -0.12 * k) * CFrame.Angles(0.35 * k, 0, -0.08 * k))
	elseif kind == "Toss" then
		-- Jerk it forward and up
		return scaled(CFrame.new(0, 0.14 * k, -0.28 * k) * CFrame.Angles(0.5 * k, 0, 0))
	elseif kind == "Shake" then
		-- Down, up, and settle
		local wave = math.sin(t * math.pi * 2) * (1 - t)
		return scaled(CFrame.new(0, -0.22 * wave, -0.06 * math.abs(wave)) * CFrame.Angles(-0.4 * wave, 0, 0))
	elseif kind == "Blow" then
		-- A little puff back toward you
		return scaled(CFrame.new(0, 0.02 * k, 0.07 * k))
	elseif kind == "Squeeze" then
		-- Your fist presses in
		return scaled(CFrame.new(0, -0.02 * k, -0.04 * k) * CFrame.Angles(-0.04 * k, 0, 0))
	elseif kind == "Kick" then
		return scaled(CFrame.new(0, 0.05 * k, 0.12 * k) * CFrame.Angles(0.12 * k, 0, 0))
	end
	return CFrame.identity
end

-- Where your right hand is while throwing from the box (camera space,
-- before scaling): ready by your side with a piece, the throw, then back to
-- the box for the next one. Each row: { share of the throw, position, tilt }.
local FLICK_THROW = {
	{ 0, Vector3.new(0.95, -0.85, -1.4), 0.2 },
	{ 0.1, Vector3.new(0.3, -0.5, -2.05), -0.5 },
	{ 0.3, Vector3.new(0.2, -0.85, -1.85), -0.2 },
	{ 0.65, Vector3.new(-0.45, -0.75, -1.6), 0.3 },
	{ 1, Vector3.new(0.95, -0.85, -1.4), 0.2 },
}
local OVERHAND_THROW = {
	{ 0, Vector3.new(1.0, -0.45, -1.4), 0.9 },
	{ 0.12, Vector3.new(0.3, -0.4, -2.05), -0.6 },
	{ 0.32, Vector3.new(0.2, -1.05, -1.8), -0.3 },
	{ 0.65, Vector3.new(-0.45, -0.75, -1.6), 0.3 },
	{ 1, Vector3.new(1.0, -0.45, -1.4), 0.9 },
}
local THROW_RELEASE = 2 -- the row where the piece leaves your hand
local THROW_GRAB = 4 -- the row where your hand gets the next piece

local function throwPath()
	return if currentUse.Throw == "Overhand" then OVERHAND_THROW else FLICK_THROW
end

-- Where thrown food leaves your hand, in the world (so your own throws come
-- out of your hand)
function Viewmodel.throwPosition(): Vector3?
	local camera = workspace.CurrentCamera
	if leftHanded and camera and rig.Parent then
		return camera.CFrame:PointToWorldSpace(throwPath()[THROW_RELEASE][2] * SCALE)
	end
	return lastMuzzle
end

-- Where your throwing hand rests between throws while aiming (it comes in
-- toward the middle of the screen)
local AIM_THROW_REST = Vector3.new(0.55, -0.6, -1.45)

-- Your right hand while throwing from the box: position and tilt at share p
-- of the throw. rest = where the hand waits between throws right now.
local function throwPose(p: number, rest: Vector3): (Vector3, number)
	local path = throwPath()
	if p < 0 or p >= 1 then
		return rest, path[1][3]
	end
	local position, tilt = throwHand(path, p)
	-- The path starts and ends at its own resting spot: blend its ends to
	-- where the hand rests now
	local first, last = path[2][1], path[#path - 1][1]
	local edge = if p < first then 1 - smooth(p / first) elseif p > last then smooth((p - last) / (1 - last)) else 0
	return position + (rest - path[1][2]) * edge, tilt
end

-- Timed moves: melee swings, throws, dropping traps
local function actionOffset(now: number): CFrame
	local current = action
	if not current then
		return CFrame.identity
	end
	local p = (now - current.Start) / current.Length
	if p >= 1 then
		action = nil
		return CFrame.identity
	end
	local function between(a: CFrame, b: CFrame, from: number, to: number): CFrame
		return a:Lerp(b, smooth((p - from) / (to - from)))
	end
	local rest = CFrame.identity
	if current.Kind == "swing" then
		local wind = CFrame.new(0.15, 0.25, 0.1) * CFrame.Angles(0.5, -0.25, 0.35)
		local through = CFrame.new(-0.75, -0.4, -0.35) * CFrame.Angles(-1.15, 0.85, -0.7)
		if p < 0.2 then
			return scaled(between(rest, wind, 0, 0.2))
		elseif p < 0.55 then
			return scaled(between(wind, through, 0.2, 0.55))
		end
		return scaled(between(through, rest, 0.55, 1))
	elseif current.Kind == "stab" then
		local out = CFrame.new(-0.15, 0.1, -0.9) * CFrame.Angles(-0.25, 0.15, 0)
		if p < 0.35 then
			return scaled(between(rest, out, 0, 0.35))
		end
		return scaled(between(out, rest, 0.35, 1))
	elseif current.Kind == "spear" then
		-- Throw the whole skewer: it shoots forward out of your hand, then a
		-- new one comes up
		local out = CFrame.new(-0.1, 0.2, -1.1) * CFrame.Angles(0.12, 0, 0)
		if p < 0.18 then
			return scaled(between(rest, out, 0, 0.18))
		end
		if not current.Released then
			current.Released = true
			hiddenUntil = now + 0.3
			lowered:reset(Vector3.new(1, 0, 0))
		end
		return CFrame.identity
	elseif current.Kind == "throw" or current.Kind == "drop" then
		local back = if current.Kind == "throw"
			then CFrame.new(0.15, 0.4, 0.45) * CFrame.Angles(0.9, 0, -0.2)
			else CFrame.new(0, 0.1, 0.2) * CFrame.Angles(0.3, 0, 0)
		local release = if current.Kind == "throw"
			then CFrame.new(-0.15, 0.15, -0.75) * CFrame.Angles(-0.7, 0, 0.1)
			else CFrame.new(0, -0.55, -0.5) * CFrame.Angles(-0.9, 0, 0)
		if p < 0.35 then
			return scaled(between(rest, back, 0, 0.35))
		elseif p < 0.55 then
			return scaled(between(back, release, 0.35, 0.55))
		end
		-- Let go: the food leaves your hand and a new one comes up
		if not current.Released then
			current.Released = true
			hiddenUntil = now + 0.3
			lowered:reset(Vector3.new(1, 0, 0))
		end
		return scaled(between(release, rest, 0.55, 1))
	end
	return CFrame.identity
end

-- Reloading: tip the weapon down and roll it, with a little bump when the
-- new food goes in
local function reloadOffset(now: number): (CFrame, number)
	if not currentTool or not currentStats or not currentStats.ReloadTime then
		return CFrame.identity, 0
	end
	if currentTool:GetAttribute("Reloading") then
		reloadStart = reloadStart or now
	else
		reloadStart = nil
		return CFrame.identity, 0
	end
	-- The tool's ReloadTime includes perks (Espresso Shot)
	local reloadTime = (currentTool:GetAttribute("ReloadTime") :: number?) or currentStats.ReloadTime
	local p = (now - (reloadStart :: number)) / reloadTime
	local amount
	if p < 0.2 then
		amount = smooth(p / 0.2)
	elseif p < 0.8 then
		amount = 1
	else
		amount = 1 - smooth((p - 0.8) / 0.2)
	end
	local bump = if p > 0.5 and p < 0.62 then math.sin((p - 0.5) / 0.12 * math.pi) * 0.1 else 0
	local cf = CFrame.new(0, (-0.35 + bump) * amount, 0.12 * amount) * CFrame.Angles(-0.3 * amount, 0.15 * amount, 0.75 * amount)
	-- The left hand leaves to grab more food between 25% and 70%
	local handAway = if p > 0.25 and p < 0.7 then math.sin((p - 0.25) / 0.45 * math.pi) else 0
	return scaled(cf), handAway
end

local function placeArm(arm: Arm, handCF: CFrame, cameraCF: CFrame, parts: { BasePart }, cframes: { CFrame })
	local shoulder = cameraCF:PointToWorldSpace(arm.Shoulder)
	local toShoulder = shoulder - handCF.Position
	local length = toShoulder.Magnitude
	local direction = if length > 0.01 then toShoulder / length else cameraCF:VectorToWorldSpace(Vector3.new(0, -0.7, 0.7))
	local wrist = handCF.Position + direction * (0.25 * armScale)
	local sleeveLength = math.max(length - 0.25 * armScale, 0.2)
	local sleeveCenter = wrist + direction * (sleeveLength / 2)
	if math.abs(arm.Sleeve.Size.X - sleeveLength) > 0.01 then
		arm.Sleeve.Size = Vector3.new(sleeveLength, SLEEVE_WIDTH * armScale, SLEEVE_WIDTH * armScale)
	end
	table.insert(parts, arm.Hand)
	table.insert(cframes, handCF)
	table.insert(parts, arm.Cuff)
	table.insert(cframes, CFrame.lookAt(wrist, wrist + direction) * ALONG)
	table.insert(parts, arm.Sleeve)
	table.insert(cframes, CFrame.lookAt(sleeveCenter, sleeveCenter + direction) * ALONG)
end

local function setArmVisible(arm: Arm, visible: boolean)
	local modifier = if visible then 0 else 1
	arm.Hand.LocalTransparencyModifier = modifier
	arm.Cuff.LocalTransparencyModifier = modifier
	arm.Sleeve.LocalTransparencyModifier = modifier
end

local wallParams = RaycastParams.new()
wallParams.FilterType = Enum.RaycastFilterType.Exclude

local function update(dt: number)
	dt = math.min(dt, 0.1)
	local camera = workspace.CurrentCamera
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local firstPerson = camera ~= nil and (camera.CFrame.Position - camera.Focus.Position).Magnitude < 2

	-- Aiming down sights: bring the weapon up (the scope covers the screen
	-- once a sniper is all the way up)
	aimSpring.Target = Vector3.new(if FpsState.aiming and aimHold then 1 else 0, 0, 0)
	-- Scopes take a moment to come up (ScopeSpeed: lower = slower)
	aimSpring.Speed = if currentStats and currentStats.Zoom then (currentStats.ScopeSpeed or 10) else 18
	aimSpring:update(dt)
	local aim = math.clamp(aimSpring.Position.X, 0, 1)
	FpsState.aimAmount = if FpsState.aiming then aim else 0
	local scoped = FpsState.aiming and currentStats ~= nil and currentStats.Zoom == true and aim > 0.85
	local visible = camera ~= nil
		and currentTool ~= nil
		and humanoid ~= nil
		and humanoid.Health > 0
		and root ~= nil
		and firstPerson
		and not scoped
	if not visible or not camera or not humanoid or not root or not character then
		rig.Parent = nil
		lastMuzzle = nil
		lastCamera = nil
		return
	end
	if rig.Parent ~= camera then
		rig.Parent = camera
	end
	local now = os.clock()
	local cameraCF = camera.CFrame

	-- Sway: the weapon lags behind when you turn (much less while aiming)
	local steady = 1 - 0.8 * aim
	if lastCamera then
		local delta = lastCamera.Rotation:ToObjectSpace(cameraCF.Rotation)
		local rx, ry = delta:ToEulerAnglesYXZ()
		sway.Target = Vector3.new(math.clamp(-rx / dt * 0.035, -0.12, 0.12), math.clamp(-ry / dt * 0.035, -0.16, 0.16), 0)
			* steady
	end
	lastCamera = cameraCF

	-- Bob while running, float while in the air, dip on landing
	local velocity = root.AssemblyLinearVelocity
	local speed = Vector3.new(velocity.X, 0, velocity.Z).Magnitude
	local grounded = humanoid.FloorMaterial ~= Enum.Material.Air
	local lyingDown = FpsState.stance == "Prone"
	local moving = if grounded and FpsState.stance ~= "Slide" and not lyingDown
		then math.clamp(speed / GameConfig.Movement.WalkSpeed, 0, 1.2)
		else 0
	moving *= steady
	bobAmount += (moving - bobAmount) * (1 - math.exp(-dt * 10))
	bobClock += dt * (5 + speed * 0.38)
	-- Crawling while lying down: the weapon rocks side to side and dips
	-- with each pull of an arm (in step with your body, see shared/Stances)
	local crawling = if lyingDown and grounded then math.clamp(speed / 2.5, 0, 1) * steady else 0
	crawlAmount += (crawling - crawlAmount) * (1 - math.exp(-dt * 8))
	crawlClock += speed * dt * math.pi / Stances.CrawlStride
	local bobX = math.sin(bobClock) * 0.06 * bobAmount + math.sin(crawlClock) * 0.12 * crawlAmount
	-- Standing still you breathe: a slow drift that fades while you move
	local breathe = (1 - math.min(bobAmount, 1)) * steady
	bobX += math.sin(now * 0.8) * 0.008 * breathe
	local bobY = -math.abs(math.cos(bobClock)) * 0.05 * bobAmount
		+ math.sin(now * 1.6) * 0.012 * (0.4 + 0.6 * breathe)
		- math.abs(math.sin(crawlClock)) * 0.08 * crawlAmount
	local bobRoll = math.sin(bobClock) * 0.025 * bobAmount
		+ math.sin(crawlClock) * 0.1 * crawlAmount
		+ math.sin(now * 0.8 + 1) * 0.01 * breathe
	-- In the air the weapon floats behind you (eased, so jumping and landing
	-- don't make it pop)
	local airTarget = if grounded then 0 else math.clamp(-velocity.Y / 90, -0.08, 0.12)
	airLift += (airTarget - airLift) * (1 - math.exp(-dt * 12))
	local air = airLift
	-- Inertia: the weapon lags when you start moving or change direction,
	-- and leans into strafes
	local localVelocity = cameraCF:VectorToObjectSpace(velocity)
	local walk = GameConfig.Movement.WalkSpeed
	local side = math.clamp(localVelocity.X / walk, -1.5, 1.5)
	local forward = math.clamp(-localVelocity.Z / walk, -1.5, 1.5)
	moveSway.Target = Vector3.new(-side * 0.035, 0, forward * 0.03) * steady
	moveSway:update(dt)
	strafeRoll += (-side * 0.06 * steady - strafeRoll) * (1 - math.exp(-dt * 8))
	if grounded and not wasGrounded then
		landSpring:kick(Vector3.new(0, -0.12 * math.clamp(lastFallSpeed / 60, 0.3, 1.2), 0))
	end
	wasGrounded = grounded
	lastFallSpeed = math.max(0, -velocity.Y)

	-- Slide: tilt the weapon. Prone: hold it a little lower.
	if FpsState.stance == "Slide" then
		stanceSpring.Target = Vector3.new(-0.35, -0.08, -0.1)
	elseif FpsState.stance == "Prone" then
		stanceSpring.Target = Vector3.new(0.05, 0, -0.1)
	else
		stanceSpring.Target = Vector3.zero
	end

	-- Pull back from walls so the weapon doesn't poke through
	local ignore: { Instance } = { character, camera }
	for _, name in { "Effects", "ClientEffects" } do
		local folder = workspace:FindFirstChild(name)
		if folder then
			table.insert(ignore, folder)
		end
	end
	wallParams.FilterDescendantsInstances = ignore
	local currentReach = reach + (aimReach - reach) * aim
	local wall = workspace:Raycast(cameraCF.Position, cameraCF.LookVector * (currentReach + 0.3), wallParams)
	wallPush.Target = Vector3.new(
		if wall then math.clamp((currentReach + 0.3 - wall.Distance) / currentReach, 0, 1) else 0,
		0,
		0
	)

	-- Out of view while switching weapons or pouring sugar
	local hiddenNow = now < hiddenUntil
	lowered.Target = Vector3.new(if FpsState.pouring or hiddenNow then 1 else 0, 0, 0)

	sway:update(dt)
	recoilPos:update(dt)
	recoilRot:update(dt)
	lowered:update(dt)
	wallPush:update(dt)
	stanceSpring:update(dt)
	landSpring:update(dt)

	local s = stanceSpring.Position
	local e = lowered.Position.X
	local pushed = wallPush.Position.X
	local r = recoilRot.Position
	local m = moveSway.Position
	local offset = Vector3.new(bobX + s.Y + m.X, bobY + s.Z + air + landSpring.Position.Y, m.Z) * SCALE
	local roll = sway.Position.Y * 0.6 + bobRoll + s.X + strafeRoll
	local currentHold = if aimHold and aim > 0 then hold:Lerp(aimHold, aim) else hold
	local base = cameraCF
		* CFrame.new(currentHold.Position + offset)
		* CFrame.Angles(sway.Position.X, sway.Position.Y, roll)
		* currentHold.Rotation
	-- Switching weapons: the new one swings up from below with a twist
	local lowerCF = scaled(CFrame.new(0.25 * e, -1.3 * e, 0.35 * e) * CFrame.Angles(-0.9 * e, 0.35 * e, 0.6 * e))
	local pushCF = scaled(CFrame.new(0, -0.15 * pushed, 0.5 * pushed) * CFrame.Angles(0.7 * pushed, 0, 0))
	local reloadCF, handAway = reloadOffset(now)
	-- Less kick while aiming down sights
	local kick = 1 - 0.45 * aim
	local recoilCF = CFrame.new(recoilPos.Position * SCALE * kick) * CFrame.Angles(r.X * kick, r.Y * kick, r.Z * kick)
	-- Throwing with E: the weapon dips down and right, out of the way
	local current = throwing
	local throwP = if current then (now - current.Start) / current.Length else 2
	local dip = if throwP <= 1 then math.sin(math.clamp(throwP, 0, 1) * math.pi) else 0
	local throwCF = scaled(CFrame.new(0.35 * dip, -0.9 * dip, 0.1 * dip) * CFrame.Angles(0, 0, -0.5 * dip))
	local rigCF = base * lowerCF * pushCF * throwCF * actionOffset(now) * useOffset(now) * reloadCF * recoilCF

	-- Squeezing: the bottle squishes while you fire, then springs back
	if #squishy > 0 then
		local squeezeTime = math.max(0.11, ((currentStats and currentStats.Cooldown) or 0.1) * 1.3)
		local target = if now - lastShotAt < squeezeTime then 1 else 0
		squeezeAmount += (target - squeezeAmount) * (1 - math.exp(-dt * (if target > squeezeAmount then 30 else 10)))
		if target == 0 and squeezeAmount < 0.01 then
			squeezeAmount = 0
		end
		if math.abs(squeezeAmount - appliedSqueeze) > 0.01 or (squeezeAmount == 0 and appliedSqueeze ~= 0) then
			appliedSqueeze = squeezeAmount
			for _, item in squishy do
				item.Part.Size = item.Base * (Vector3.one - item.Axes * (0.16 * squeezeAmount))
			end
		end
	end

	-- Spinning: a pizza on your finger spins fast while you fire and keeps
	-- turning slowly when you stop
	local spinCF: CFrame? = nil
	if next(spinParts) ~= nil then
		local spinTime = math.max(0.25, ((currentStats and currentStats.Cooldown) or 0.2) * 1.5)
		local target = if now - lastShotAt < spinTime then 16 else 2.5
		spinSpeed += (target - spinSpeed) * (1 - math.exp(-dt * 4))
		spinAngle = (spinAngle + spinSpeed * dt) % (2 * math.pi)
		spinCF = CFrame.new(spinCenter) * CFrame.Angles(0, spinAngle, 0) * CFrame.new(-spinCenter)
	end

	local parts: { BasePart } = {}
	local cframes: { CFrame } = {}

	-- Throwables you're out of don't show
	local outOfThrowables = currentStats ~= nil and currentStats.Slot == "Throwable" and (FpsState.ammo or 1) <= 0
	setWeaponHidden(hiddenNow or outOfThrowables)
	for _, piece in weaponPieces do
		table.insert(parts, piece.Part)
		if spinCF and spinParts[piece.Part] then
			table.insert(cframes, rigCF * spinCF * piece.Offset)
		else
			table.insert(cframes, rigCF * piece.Offset)
		end
	end
	lastMuzzle = (rigCF * CFrame.new(muzzle or Vector3.new(0, 0, -1.2 * SCALE))).Position

	local gripCF = rigCF * CFrame.new(0, -0.05 * armScale, 0.08 * armScale)
	if leftHanded then
		-- Throwing from the box: your right hand throws a piece, grabs the
		-- next one and waits by your side (closer to the middle while aiming)
		local p = (now - throwStarted) / throwLength
		local position, tilt = throwPose(p, throwPath()[1][2]:Lerp(AIM_THROW_REST, aim))
		local handCF = cameraCF
			* CFrame.new(position * SCALE + offset)
			* CFrame.Angles(sway.Position.X, sway.Position.Y, roll)
			* lowerCF
			* CFrame.Angles(tilt, -0.2, 0)
		placeArm(rightArm, handCF, cameraCF, parts, cframes)
		-- The piece in your hand is gone from the throw until you grab the
		-- next one, and while you refill the box
		local path = throwPath()
		local thrown = p >= path[THROW_RELEASE][1] and p < path[THROW_GRAB][1]
		local empty = (currentTool :: Tool):GetAttribute("Reloading") == true or (FpsState.ammo or 1) <= 0
		local showPiece = not thrown and not empty and not hiddenNow
		local pieceCF = handCF * CFrame.new(0, 0.18 * armScale, -0.3 * armScale)
		for _, piece in handPieces do
			piece.Part.LocalTransparencyModifier = if showPiece then 0 else 1
			table.insert(parts, piece.Part)
			table.insert(cframes, pieceCF * piece.Offset)
		end
		lastMuzzle = cameraCF:PointToWorldSpace(path[THROW_RELEASE][2] * SCALE)
	else
		-- Right hand on the grip
		placeArm(rightArm, gripCF, cameraCF, parts, cframes)
		if fingerLength > 0.02 then
			finger.LocalTransparencyModifier = if hiddenNow then 1 else 0
			table.insert(parts, finger)
			table.insert(cframes, rigCF * CFrame.new(spinCenter.X, 0.15 * armScale + fingerLength / 2, spinCenter.Z))
		end
	end

	-- Left hand: throwing, on the sugar packet, on the weapon, or out of sight
	local pourProgress = if FpsState.pouring then (now - FpsState.pourStarted) / GameConfig.Sugar.PourTime else -1
	if current and throwP <= 1 then
		if packet.Parent then
			packet.Parent = nil
		end
		sugarStream.Enabled = false
		local position, tilt = throwHand(if current.Underhand then UNDERHAND else OVERHAND, throwP)
		local handCF = cameraCF * CFrame.new(position * SCALE) * CFrame.Angles(tilt, 0.25, 0)
		setArmVisible(leftArm, true)
		placeArm(leftArm, handCF, cameraCF, parts, cframes)
		local foodCF = handCF * CFrame.new(0, 0.3 * armScale, -0.3 * armScale)
		local released = throwP >= current.Release
		for _, piece in current.Pieces do
			piece.Part.LocalTransparencyModifier = if released then 1 else 0
			table.insert(parts, piece.Part)
			table.insert(cframes, foodCF * piece.Offset)
		end
	elseif pourProgress >= 0 and pourProgress <= 1.05 then
		local p = pourProgress
		local up = if p < 0.2 then smooth(p / 0.2) elseif p < 0.85 then 1 else 1 - smooth((p - 0.85) / 0.2)
		local tip = if p < 0.2 then 0 elseif p < 0.4 then smooth((p - 0.2) / 0.2) * 1.9 elseif p < 0.85 then 1.9 else 1.9 * (1 - smooth((p - 0.85) / 0.2))
		local shake = if p > 0.4 and p < 0.85 then math.sin(now * 40) * 0.02 else 0
		local position = Vector3.new(-0.7, -1.9, -1.6):Lerp(Vector3.new(-0.15 + shake, -0.55, -1.8), up) * SCALE
		local packetCF = cameraCF * CFrame.new(position) * CFrame.Angles(tip, 0, -0.2) * CFrame.Angles(0, math.pi, 0)
		if packet.Parent ~= rig then
			packet.Parent = rig
		end
		sugarStream.Enabled = p > 0.35 and p < 0.85
		table.insert(parts, packetBody)
		table.insert(cframes, packetCF)
		table.insert(parts, packetStripe)
		table.insert(cframes, packetCF * CFrame.new(0, 0.12 * SCALE, 0))
		setArmVisible(leftArm, true)
		placeArm(leftArm, packetCF * CFrame.new(0, -0.42 * SCALE, 0), cameraCF, parts, cframes)
	else
		if packet.Parent then
			packet.Parent = nil
		end
		sugarStream.Enabled = false
		if leftHanded then
			-- Holding the box of food
			setArmVisible(leftArm, true)
			placeArm(leftArm, gripCF, cameraCF, parts, cframes)
		elseif support then
			setArmVisible(leftArm, true)
			local handCF = rigCF * CFrame.new(support)
			if handAway > 0 then
				handCF = handCF * CFrame.new(-0.2 * armScale * handAway, -0.9 * armScale * handAway, 0.3 * armScale * handAway)
			end
			placeArm(leftArm, handCF, cameraCF, parts, cframes)
		else
			setArmVisible(leftArm, false)
		end
	end

	workspace:BulkMoveTo(parts, cframes, Enum.BulkMoveMode.FireCFrameChanged)
end

RunService:BindToRenderStep("FoodFightViewmodel", Enum.RenderPriority.Camera.Value + 2, update)

-- Trying other sizes while playing (see the top of this file)
for _, name in { "ViewSize", "ViewOffset" } do
	player:GetAttributeChangedSignal(name):Connect(function()
		sizeArms()
		if currentTool then
			Viewmodel.setTool(currentTool)
		end
	end)
end

-- Hands match your character's skin color
local function onCharacterAdded(character: Model)
	local hand = character:WaitForChild("RightHand", 5) or character:FindFirstChild("Right Arm")
	if hand and hand:IsA("BasePart") then
		rightArm.Hand.Color = hand.Color
		leftArm.Hand.Color = hand.Color
		finger.Color = hand.Color
	end
end
player.CharacterAdded:Connect(onCharacterAdded)
if player.Character then
	task.spawn(onCharacterAdded, player.Character)
end

return Viewmodel
