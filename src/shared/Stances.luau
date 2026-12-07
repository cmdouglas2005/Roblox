-- Stances: the crouching, lying down (prone) and sliding poses.
--
-- Your own computer lowers your body (see client/Movement) and tells the
-- server your stance. The server saves it as a "Stance" attribute on your
-- character so everyone knows it. Then every computer, and the server too
-- (so shots hit where your body really is), bends each character's joints
-- into the pose for its stance, on top of the normal Roblox animations.
--
-- Poses only work on R15 characters (Roblox's default). R6 characters
-- still crouch, but only their camera ducks down.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Stances = {}

Stances.Valid = { Stand = true, Crouch = true, Prone = true, Slide = true }

-- How far the hips drop (in studs) compared to standing when crouching
-- (down on one knee, or walking low)
Stances.Drop = { Crouch = 0.75 }
-- Hip height while sliding, as a part of the standing hip height (0.45 =
-- 45%): sitting low, leaning back, front leg out along the floor
Stances.SlideHipFraction = 0.45
-- Hip height while lying down (the belly rests on the floor)
Stances.ProneHipHeight = 0.5
-- Where the camera (your eyes) sits for each stance, on top of the body
-- dropping: a bit lower than the hips drop for crouching and sliding (you
-- lean forward, or back), and down and forward to your head when lying down
Stances.CameraOffset = {
	Crouch = Vector3.new(0, -0.3, 0),
	Slide = Vector3.new(0, -0.55, 0),
	Prone = Vector3.new(0, -1.9, -1.6),
}
-- R6 characters can't bend, so their camera just ducks this far
Stances.R6CameraOffset = {
	Crouch = Vector3.new(0, -1.2, 0),
	Slide = Vector3.new(0, -1.6, 0),
	Prone = Vector3.new(0, -2.6, -1),
}

-- The body's hip height for a stance
function Stances.hipHeightFor(stance: string, standingHipHeight: number): number
	if stance == "Prone" then
		return math.min(Stances.ProneHipHeight, standingHipHeight)
	elseif stance == "Slide" then
		return math.max(0.4, standingHipHeight * Stances.SlideHipFraction)
	end
	local drop = Stances.Drop[stance]
	if drop then
		return math.max(0.3, standingHipHeight - drop)
	end
	return standingHipHeight
end

type Rig = {
	Motors: { [string]: Motor6D },
	Thigh: number,
	Shin: number,
	ProneDown: number,
	StandingHip: number,
}

-- Which body part each joint lives in (R15)
local MOTOR_PARTS = {
	Root = "LowerTorso",
	Waist = "UpperTorso",
	Neck = "Head",
	RightShoulder = "RightUpperArm",
	LeftShoulder = "LeftUpperArm",
	RightHip = "RightUpperLeg",
	RightKnee = "RightLowerLeg",
	RightAnkle = "RightFoot",
	LeftHip = "LeftUpperLeg",
	LeftKnee = "LeftLowerLeg",
	LeftAnkle = "LeftFoot",
}

local rigs: { [Model]: Rig } = setmetatable({}, { __mode = "k" }) :: any

local function attachmentGap(part: Instance?, a: string, b: string, fallback: number): number
	local first = part and part:FindFirstChild(a)
	local second = part and part:FindFirstChild(b)
	if first and second and first:IsA("Attachment") and second:IsA("Attachment") then
		return math.max((first.Position - second.Position).Magnitude, 0.2)
	end
	return fallback
end

local function getRig(character: Model): Rig?
	local cached = rigs[character]
	if cached then
		return cached
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.RigType ~= Enum.HumanoidRigType.R15 then
		return nil
	end
	local motors: { [string]: Motor6D } = {}
	for name, partName in MOTOR_PARTS do
		local part = character:FindFirstChild(partName)
		local motor = part and part:FindFirstChild(name)
		if motor and motor:IsA("Motor6D") then
			motors[name] = motor
		end
	end
	local root = character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local upperTorso = character:FindFirstChild("UpperTorso") :: BasePart?
	if not motors.Root or not motors.RightHip or not motors.LeftHip or not root or not upperTorso then
		return nil -- still loading; try again next frame
	end

	-- Lying down: lower the root joint until the body rests on the floor
	local jointHeight = Stances.ProneHipHeight + root.Size.Y / 2 + motors.Root.C0.Position.Y
	local thigh = attachmentGap(character:FindFirstChild("RightUpperLeg"), "RightHipRigAttachment", "RightKneeRigAttachment", 0.85)
	local shin = attachmentGap(character:FindFirstChild("RightLowerLeg"), "RightKneeRigAttachment", "RightAnkleRigAttachment", 0.85)
	local rig: Rig = {
		Motors = motors,
		Thigh = thigh,
		Shin = shin,
		ProneDown = math.max(0, jointHeight - (upperTorso.Size.Z / 2 + 0.05)),
		-- Standing hip height, worked out from the legs (the ankle sits
		-- about 0.3 above the floor)
		StandingHip = thigh + shin + 0.3,
	}
	rigs[character] = rig
	return rig
end

local function pitch(angle: number): CFrame
	return CFrame.Angles(angle, 0, 0)
end

-- A joint bent forward/back (pitch) and out to the side (roll)
local function bend(pitchAngle: number, roll: number?): CFrame
	return CFrame.Angles(pitchAngle, 0, roll or 0)
end

local function lerp(a: number, b: number, t: number): number
	return a + (b - a) * t
end

-- Crouching, as { pitch, roll } for each joint. Standing still: down on the
-- left knee with the right foot forward. Walking: low steps with both knees
-- bent. blend goes from 0 (still) to 1 (walking).
local function crouchAngles(rig: Rig, cycle: number, blend: number): { [string]: { number } }
	local drop = Stances.Drop.Crouch
	local thigh, shin = rig.Thigh, rig.Shin
	local lean = -0.1 -- hips tip forward a little
	local ankleHeight = math.max(0.1, rig.StandingHip - thigh - shin)

	-- Still: front shin straight up and down, back knee on the floor
	local frontThigh = math.acos(math.clamp((thigh - drop) / thigh, -1, 1))
	local kneeHeight = ankleHeight + 0.15
	local backThigh = math.acos(math.clamp((rig.StandingHip - drop - kneeHeight) / thigh, -1, 1))
	local kneel = {
		RightHip = { frontThigh - lean, 0.12 },
		RightKnee = { -frontThigh, 0 },
		RightAnkle = { 0, 0 },
		LeftHip = { -backThigh - lean, -0.12 },
		LeftKnee = { -1.5 + backThigh, 0 },
		LeftAnkle = { -1.2, 0 },
	}

	-- Walking: both knees bent the same, legs swinging
	local squat = math.acos(math.clamp(1 - drop / (thigh + shin), 0.25, 1))
	local swing = math.sin(cycle) * 0.45
	local walk = {
		RightHip = { squat + swing - lean, 0 },
		RightKnee = { -2 * squat - 0.4 * math.max(0, swing), 0 },
		RightAnkle = { squat - 0.5 * swing, 0 },
		LeftHip = { squat - swing - lean, 0 },
		LeftKnee = { -2 * squat - 0.4 * math.max(0, -swing), 0 },
		LeftAnkle = { squat + 0.5 * swing, 0 },
	}

	local angles = { Root = { lean, 0 }, Waist = { -0.2, 0 }, Neck = { 0.2, 0 } }
	for joint, still in kneel do
		local moving = walk[joint]
		angles[joint] = { lerp(still[1], moving[1], blend), lerp(still[2], moving[2], blend) }
	end
	return angles
end

-- Joint angles for each stance. Positive pitch on a hip swings the leg
-- forward; negative pitch on a knee bends it backward. Positive pitch on the
-- Root joint leans the whole body back.
-- cycle: walking animation clock, move: 0 (still) to 1 (moving fast)
local function targetsFor(rig: Rig, stance: string, cycle: number, move: number): { [string]: CFrame }?
	if stance == "Crouch" then
		local blend = math.clamp(move * 1.6, 0, 1)
		blend = blend * blend * (3 - 2 * blend)
		local targets = {}
		for joint, angle in crouchAngles(rig, cycle, blend) do
			targets[joint] = bend(angle[1], angle[2])
		end
		return targets
	elseif stance == "Prone" then
		local crawl = math.sin(cycle) * 0.35 * move
		return {
			-- Tip the whole body forward onto its belly
			Root = CFrame.new(0, -rig.ProneDown, 0) * pitch(-math.pi / 2),
			Waist = CFrame.identity,
			Neck = pitch(1.15), -- look forward, not at the floor
			-- Arms stretched forward along the floor, holding the weapon
			RightShoulder = pitch(math.pi - 0.05 + crawl),
			LeftShoulder = pitch(math.pi - 0.05 - crawl),
			RightHip = CFrame.Angles(0, 0, 0.15 + crawl),
			LeftHip = CFrame.Angles(0, 0, -0.15 + crawl),
			RightKnee = pitch(-1.2 * math.max(0, crawl)),
			LeftKnee = pitch(-1.2 * math.max(0, -crawl)),
			RightAnkle = CFrame.identity,
			LeftAnkle = CFrame.identity,
		}
	elseif stance == "Slide" then
		-- Feet first: sitting low and leaning back, the front leg out along
		-- the floor, the back leg tucked under it, the left hand trailing on
		-- the floor and the right arm holding the weapon out in front
		return {
			Root = pitch(0.8), -- lean back
			Waist = pitch(-0.1),
			Neck = pitch(-0.5), -- keep looking ahead
			RightHip = pitch(0.75), -- front leg out straight
			RightKnee = pitch(-0.1),
			RightAnkle = pitch(-0.6), -- toes up, heel on the floor
			LeftHip = bend(0.45, -0.25), -- back leg bent under
			LeftKnee = pitch(-2.6),
			LeftAnkle = pitch(-0.9),
			RightShoulder = pitch(0.8), -- weapon pointing forward
			LeftShoulder = bend(-1.0, -0.35), -- hand back on the floor
		}
	end
	return nil
end

local BLEND_SPEED = 9 -- how fast poses blend in and out (per second)

type PoseState = {
	Weights: { [string]: number },
	Pose: { [string]: CFrame },
	Written: { [string]: CFrame },
	Cycle: number,
}
local states: { [Model]: PoseState } = setmetatable({}, { __mode = "k" }) :: any

local function smooth(t: number): number
	return t * t * (3 - 2 * t)
end

-- Bend one character into a stance (blending smoothly). Call every frame.
function Stances.update(character: Model, stance: string, dt: number)
	local state = states[character]
	if not state and stance == "Stand" then
		return
	end
	local rig = getRig(character)
	if not rig then
		return
	end
	if not state then
		state = { Weights = {}, Pose = {}, Written = {}, Cycle = 0 }
		states[character] = state
	end
	local current = state :: PoseState

	local move = 0
	local root = character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if root then
		local velocity = root.AssemblyLinearVelocity
		move = math.clamp(Vector3.new(velocity.X, 0, velocity.Z).Magnitude / 10, 0, 1)
	end
	if move > 0.05 then
		current.Cycle += dt * (4 + 6 * move)
	end

	local targets = targetsFor(rig, stance, current.Cycle, move)
	local follow = 1 - math.exp(-dt * 14)
	local anyLeft = false
	for name, motor in rig.Motors do
		local target = targets and targets[name]
		local weight = current.Weights[name] or 0
		if target then
			weight = math.min(1, weight + dt * BLEND_SPEED)
			local pose = current.Pose[name]
			current.Pose[name] = if pose then pose:Lerp(target, follow) else target
		else
			weight = math.max(0, weight - dt * BLEND_SPEED)
		end
		current.Weights[name] = weight

		-- If no animation touched this joint since we last moved it, blend
		-- from the resting pose instead of from our own last frame
		local base = motor.Transform
		local written = current.Written[name]
		if written and base == written then
			base = CFrame.identity
		end
		local pose = current.Pose[name]
		if weight > 0 and pose then
			anyLeft = true
			local final = base:Lerp(pose, smooth(weight))
			motor.Transform = final
			current.Written[name] = final
		elseif written then
			if motor.Transform == written then
				motor.Transform = CFrame.identity
			end
			current.Written[name] = nil
		end
	end
	if not anyLeft and stance == "Stand" then
		states[character] = nil
	end
end

-- Pose everyone every frame (right after animations, before physics).
-- getLocal (optional) returns your own character and stance, so your own
-- pose doesn't wait for the server.
function Stances.run(getLocal: (() -> (Model?, string?))?)
	RunService.Stepped:Connect(function(_, dt: number)
		dt = math.min(dt, 0.1)
		local localCharacter, localStance = nil, nil
		if getLocal then
			localCharacter, localStance = getLocal()
		end
		for _, player in Players:GetPlayers() do
			local character = player.Character
			if character then
				local stance = if character == localCharacter then localStance else character:GetAttribute("Stance")
				if typeof(stance) ~= "string" or not Stances.Valid[stance] then
					stance = "Stand"
				end
				Stances.update(character, stance :: string, dt)
			end
		end
	end)
end

return Stances
