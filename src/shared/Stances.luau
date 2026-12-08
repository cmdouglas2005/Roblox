-- Stances: crouching (taking a knee), lying down (prone, with an army
-- crawl) and sliding.
--
-- Your own computer lowers your body (see client/Movement) and tells the
-- server your stance. The server saves it as a "Stance" attribute on your
-- character so everyone knows it. Then every computer, and the server too
-- (so shots hit where your body really is), bends each character's joints
-- into the pose for its stance, on top of the normal Roblox animations.
--
-- Poses only work on R15 characters (Roblox's default). R6 characters
-- still crouch, but only their camera ducks down.
--
-- The joints: older R15 characters hold their body parts together with
-- Motor6Ds. Since Roblox's Avatar Joint Upgrade (on by default in new games
-- from 2026) they use AnimationConstraints between two attachments instead.
-- Both kinds have a Transform that the animations set every frame, and the
-- poses here bend that, so this works with either kind.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Stances = {}

Stances.Valid = { Stand = true, Crouch = true, Prone = true, Slide = true }

-- Hip height while crouched, as a part of the standing hip height (0.6 =
-- 60%). Standing still you take a knee: one foot forward, the other knee
-- on the floor. Moving, you walk low with both knees bent.
Stances.CrouchHipFraction = 0.6
-- Hip height while sliding, as a part of the standing hip height (0.46 =
-- 46%, which drops a normal body about 1.2 studs, like Ropilot's slide
-- animation): sitting low, leaning back, front leg out
Stances.SlideHipFraction = 0.46
-- Hip height while lying down (the belly rests on the floor)
Stances.ProneHipHeight = 0.5
-- How far (studs) you crawl for each pull of an arm while lying down
Stances.CrawlStride = 1.6
-- Where the camera (your eyes) sits for each stance, on top of the body
-- dropping: a bit lower and forward when you take a knee, lower for a
-- slide (you lean back), and down and forward to your head when lying down
Stances.CameraOffset = {
	Crouch = Vector3.new(0, -0.15, -0.25),
	Slide = Vector3.new(0, -0.55, 0),
	Prone = Vector3.new(0, -1.65, -2),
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
	elseif stance == "Crouch" then
		return math.max(0.3, standingHipHeight * Stances.CrouchHipFraction)
	end
	return standingHipHeight
end

-- A joint between two body parts: an old Motor6D or a new AnimationConstraint
type Joint = Motor6D | AnimationConstraint

type Rig = {
	Joints: { [string]: Joint },
	Thigh: number, -- hip joint to knee joint
	Shin: number, -- knee joint to ankle joint
	Ankle: number, -- ankle joint above the sole of the foot
	KneeContact: number, -- knee joint above the floor when that knee is on the floor
	HipOffset: number, -- hip joints compared to the middle of the HumanoidRootPart
	StandingHip: number, -- hip joints above the floor when standing
	ProneDown: number, -- how far the body drops to lie on the floor
}

-- Each joint and the body part it moves (R15)
local JOINT_PARTS = {
	Root = "LowerTorso",
	Waist = "UpperTorso",
	Neck = "Head",
	RightShoulder = "RightUpperArm",
	LeftShoulder = "LeftUpperArm",
	RightElbow = "RightLowerArm",
	LeftElbow = "LeftLowerArm",
	RightWrist = "RightHand",
	LeftWrist = "LeftHand",
	RightHip = "RightUpperLeg",
	RightKnee = "RightLowerLeg",
	RightAnkle = "RightFoot",
	LeftHip = "LeftUpperLeg",
	LeftKnee = "LeftLowerLeg",
	LeftAnkle = "LeftFoot",
}

local SIDES = { Right = 1, Left = -1 }

local rigs: { [Model]: Rig } = setmetatable({}, { __mode = "k" }) :: any

-- Which joint moves this body part (the reverse of JOINT_PARTS)
local JOINT_FOR_PART: { [string]: string } = {}
for joint, part in JOINT_PARTS do
	JOINT_FOR_PART[part] = joint
end

-- Distance between two joints in the same body part (from the joints' own
-- positions, so it works for any body shape)
local function jointGap(a: CFrame, b: CFrame, fallback: number): number
	local gap = (a.Position - b.Position).Magnitude
	return if gap > 0.2 then gap else fallback
end

-- Where an attachment sits inside the body part that carries it (some sit
-- on a bone inside the part rather than on the part itself)
local function frameInPart(attachment: Attachment?): CFrame
	if not attachment then
		return CFrame.identity
	end
	if attachment.Parent and attachment.Parent:IsA("BasePart") then
		return attachment.CFrame
	end
	local part = attachment:FindFirstAncestorWhichIsA("BasePart")
	return if part then part.CFrame:ToObjectSpace(attachment.WorldCFrame) else attachment.CFrame
end

-- Where a joint sits in the body part it hangs from (like a Motor6D's C0)
-- and in the body part it moves (like C1)
local function jointFrames(joint: Joint): (CFrame, CFrame)
	if joint:IsA("Motor6D") then
		return joint.C0, joint.C1
	end
	local constraint = joint :: AnimationConstraint
	return frameInPart(constraint.Attachment0), frameInPart(constraint.Attachment1)
end

-- The body part a joint moves
local function movedPart(joint: Joint): Instance?
	if joint:IsA("Motor6D") then
		return joint.Part1
	end
	local attachment = (joint :: AnimationConstraint).Attachment1
	return attachment and attachment:FindFirstAncestorWhichIsA("BasePart")
end

-- Find the character's joints: each one by its name, or failing that by the
-- body part it moves. If two could be the same joint, the one that really
-- moves that body part wins, then a switched-on one, then a new
-- AnimationConstraint over an old Motor6D.
local function findJoints(character: Model): { [string]: Joint }
	local joints: { [string]: Joint } = {}
	local scores: { [string]: number } = {}
	for _, item in character:GetDescendants() do
		if not (item:IsA("Motor6D") or item:IsA("AnimationConstraint")) then
			continue
		end
		local joint = item :: Joint
		local part = movedPart(joint)
		local byPart = if part and part.Parent == character then JOINT_FOR_PART[part.Name] else nil
		local name = if JOINT_PARTS[joint.Name] then joint.Name else byPart
		if name then
			local score = (if byPart == name then 4 else 0)
				+ (if joint.Enabled then 2 else 0)
				+ (if joint:IsA("AnimationConstraint") then 1 else 0)
			if score > (scores[name] or -1) then
				joints[name] = joint
				scores[name] = score
			end
		end
	end
	return joints
end

-- Is a remembered rig still the character's real one? (A joint could be
-- swapped out while a character loads.)
local function stillValid(rig: Rig): boolean
	for _, joint in rig.Joints do
		if not joint.Parent then
			return false
		end
	end
	return true
end

local function getRig(character: Model): Rig?
	local cached = rigs[character]
	if cached and stillValid(cached) then
		return cached
	end
	rigs[character] = nil
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.RigType ~= Enum.HumanoidRigType.R15 then
		return nil
	end
	local joints = findJoints(character)
	local root = character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local upperTorso = character:FindFirstChild("UpperTorso") :: BasePart?
	local rootJoint, hip, knee, ankle = joints.Root, joints.RightHip, joints.RightKnee, joints.RightAnkle
	if not rootJoint or not hip or not joints.LeftHip or not root or not upperTorso then
		return nil -- still loading; try again next frame
	end
	local rootC0, rootC1 = jointFrames(rootJoint)
	local hipC0, hipC1 = jointFrames(hip)
	local kneeC0, kneeC1 = CFrame.identity, CFrame.identity
	if knee then
		kneeC0, kneeC1 = jointFrames(knee)
	end
	local ankleC0, ankleC1 = CFrame.identity, CFrame.identity
	if ankle then
		ankleC0, ankleC1 = jointFrames(ankle)
	end

	local thigh = if knee then jointGap(hipC1, kneeC0, 0.85) else 0.85
	local shin = if knee and ankle then jointGap(kneeC1, ankleC0, 0.9) else 0.9
	local foot = character:FindFirstChild("RightFoot") :: BasePart?
	local lowerLeg = character:FindFirstChild("RightLowerLeg") :: BasePart?
	local ankleHeight = if ankle and foot then math.clamp(ankleC1.Position.Y + foot.Size.Y / 2, 0.05, 1) else 0.25
	-- Lying down: lower the root joint until the body rests on the floor
	local jointHeight = Stances.ProneHipHeight + root.Size.Y / 2 + rootC0.Position.Y
	local rig: Rig = {
		Joints = joints,
		Thigh = thigh,
		Shin = shin,
		Ankle = ankleHeight,
		KneeContact = if lowerLeg then math.clamp(lowerLeg.Size.Z / 2, 0.15, 1) else 0.5,
		HipOffset = rootC0.Position.Y - rootC1.Position.Y + hipC0.Position.Y,
		StandingHip = thigh + shin + ankleHeight,
		ProneDown = math.max(0, jointHeight - (upperTorso.Size.Z / 2 + 0.05)),
	}
	rigs[character] = rig
	return rig
end

-- How high a character's hip joints are above the floor right now (nil if
-- there's no floor under them, like in the middle of a jump)
local floorParams = RaycastParams.new()
floorParams.FilterType = Enum.RaycastFilterType.Exclude
floorParams.IgnoreWater = true
local function hipsAboveFloor(character: Model, rig: Rig): number?
	local root = character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return nil
	end
	local ignore: { Instance } = { character }
	for _, name in { "Effects", "ClientEffects" } do
		local folder = workspace:FindFirstChild(name)
		if folder then
			table.insert(ignore, folder)
		end
	end
	floorParams.FilterDescendantsInstances = ignore
	local result = workspace:Raycast(root.Position, Vector3.new(0, -(rig.StandingHip + root.Size.Y), 0), floorParams)
	if not result then
		return nil
	end
	return root.Position.Y + rig.HipOffset - result.Position.Y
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

-- Crouching, as { pitch, roll } for each joint. hips: how high the hip
-- joints are above the floor. Standing still: taking a knee, with the right
-- foot flat in front (shin straight up) and the left knee on the floor (shin
-- flat behind, toes tucked). Walking: low steps with both knees bent.
-- blend goes from 0 (still) to 1 (walking).
local function crouchAngles(rig: Rig, hips: number, cycle: number, blend: number): { [string]: { number } }
	local thigh, shin = rig.Thigh, rig.Shin
	local lean = -0.12 -- hips tip forward a little

	-- Still: work out the angles that put the front foot and back knee on the floor
	local front = math.acos(math.clamp((hips - rig.Ankle - shin) / thigh, -1, 1))
	local back = math.acos(math.clamp((hips - rig.KneeContact) / thigh, -1, 1))
	local kneel = {
		RightHip = { front - lean, 0.12 },
		RightKnee = { -front, 0 },
		RightAnkle = { 0, 0 },
		LeftHip = { -back - lean, -0.12 },
		LeftKnee = { -math.pi / 2 + back, 0 },
		LeftAnkle = { -0.6, 0 },
	}

	-- Walking: both knees bent the same, legs swinging
	local squat = math.acos(math.clamp((hips - rig.Ankle) / (thigh + shin), 0.25, 1))
	local swing = math.sin(cycle) * 0.45
	local walk = {
		RightHip = { squat + swing - lean, 0 },
		RightKnee = { -2 * squat - 0.4 * math.max(0, swing), 0 },
		RightAnkle = { squat - 0.5 * swing, 0 },
		LeftHip = { squat - swing - lean, 0 },
		LeftKnee = { -2 * squat - 0.4 * math.max(0, -swing), 0 },
		LeftAnkle = { squat + 0.5 * swing, 0 },
	}

	local angles = { Root = { lean, 0 }, Waist = { -0.12, 0 }, Neck = { 0.24, 0 } }
	for joint, still in kneel do
		local moving = walk[joint]
		angles[joint] = { lerp(still[1], moving[1], blend), lerp(still[2], moving[2], blend) }
	end
	return angles
end

-- Lying flat on your stomach, up on your elbows with the weapon held out in
-- front of your face. Crawling (crawl = 0 to 1) is an army crawl: one elbow
-- reaches forward while the knee on the other side comes up along the
-- floor, then they swap.
local function proneTargets(rig: Rig, cycle: number, crawl: number): { [string]: CFrame }
	local s = math.sin(cycle) * crawl -- +1: right elbow forward, left knee up
	local targets: { [string]: CFrame } = {
		-- Tip the whole body forward onto its belly (rocking a little with each pull)
		Root = CFrame.new(0, -rig.ProneDown, 0) * pitch(-math.pi / 2) * CFrame.Angles(0, 0.05 * s, 0),
		Waist = pitch(0.15), -- chest up a little, resting on the elbows
		Neck = pitch(0.95), -- look forward, not at the floor
	}
	for side, sign in SIDES do
		local reach = s * sign -- +1: this elbow reaches forward, -1: it pulls back
		-- Elbows on the floor out in front, forearms turned in so the hands
		-- meet in front of your face (turn the arm, swing it out, then raise it)
		targets[side .. "Shoulder"] = CFrame.Angles(math.pi - 0.7 + 0.3 * reach, 0, sign * 0.3)
			* CFrame.Angles(0, sign * 1.2, 0)
		targets[side .. "Elbow"] = pitch(1.4 - 0.5 * reach)
		targets[side .. "Wrist"] = CFrame.identity
		-- Legs straight back, toes down. Crawling: this knee comes up along
		-- the floor out to the side (turn the leg, then swing it out)
		local up = math.max(0, -reach)
		targets[side .. "Hip"] = CFrame.Angles(0, 0, sign * (0.1 + 0.85 * up))
			* CFrame.Angles(0, -sign * 1.57 * math.min(1, up * 3), 0)
		targets[side .. "Knee"] = pitch(-1.7 * up)
		targets[side .. "Ankle"] = pitch(-1.0 + 0.6 * up)
	end
	return targets
end

-- Joint angles for each stance. Positive pitch on a hip swings the leg
-- forward; negative pitch on a knee bends it backward. Positive pitch on the
-- Root joint leans the whole body back.
-- cycle: walking (or crawling) animation clock, move: 0 (still) to 1 (moving)
local function targetsFor(character: Model, rig: Rig, stance: string, cycle: number, move: number): { [string]: CFrame }?
	if stance == "Crouch" then
		local blend = math.clamp(move * 1.6, 0, 1)
		blend = blend * blend * (3 - 2 * blend)
		local hips = hipsAboveFloor(character, rig) or (rig.StandingHip * Stances.CrouchHipFraction)
		hips = math.clamp(hips, 0.3, rig.StandingHip)
		local targets = {}
		for joint, angle in crouchAngles(rig, hips, cycle, blend) do
			targets[joint] = bend(angle[1], angle[2])
		end
		return targets
	elseif stance == "Prone" then
		return proneTargets(rig, cycle, move)
	elseif stance == "Slide" then
		-- Feet first, in Ropilot's slide pose (its Slide animation, kept in
		-- ServerStorage > RopilotAnimations): leaning back a little, the right
		-- leg out in front, the left leg tucked under it, the left arm out to
		-- the side for balance and the right arm holding the weapon forward.
		-- The animation also drops the hips about 1.2 studs; here the hip
		-- height does that (SlideHipFraction), so the camera and hitbox drop too.
		local euler = CFrame.fromEulerAnglesXYZ
		return {
			Root = euler(0.384, 0, 0), -- lean back about 22 degrees
			Waist = euler(0.0709, -0.1741, 0.0123), -- chest turned a little
			Neck = euler(-0.4598, 0.1567, 0.0771), -- keep looking ahead
			RightHip = euler(0.9058, 0.0687, 0.0538), -- front leg out
			RightKnee = pitch(-0.1048),
			RightAnkle = pitch(-0.3491),
			LeftHip = euler(1.5351, -0.2093, -0.0074), -- back leg tucked under
			LeftKnee = pitch(-1.885),
			LeftAnkle = pitch(0.2618),
			RightShoulder = euler(0.674, 0.1646, -0.1301), -- weapon forward
			RightElbow = pitch(0.6981),
			RightWrist = CFrame.identity,
			LeftShoulder = euler(-0.5236, 0, -1.0472), -- arm out to the side
			LeftElbow = pitch(0.4363),
			LeftWrist = CFrame.identity,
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

	local speed = 0
	local root = character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if root then
		local velocity = root.AssemblyLinearVelocity
		speed = Vector3.new(velocity.X, 0, velocity.Z).Magnitude
	end
	local move = math.clamp(speed / 10, 0, 1)
	if stance == "Prone" then
		-- Crawling: one arm pull for every CrawlStride studs, so the arms
		-- and knees keep up with how far you really move
		move = math.clamp(speed / 2.5, 0, 1)
		current.Cycle += speed * dt * math.pi / Stances.CrawlStride
	elseif move > 0.05 then
		current.Cycle += dt * (4 + 6 * move)
	end

	local targets = targetsFor(character, rig, stance, current.Cycle, move)
	local follow = 1 - math.exp(-dt * 14)
	local anyLeft = false
	for name, joint in rig.Joints do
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
		local base = joint.Transform
		local written = current.Written[name]
		if written and base == written then
			base = CFrame.identity
		end
		local pose = current.Pose[name]
		if weight > 0 and pose then
			anyLeft = true
			local final = base:Lerp(pose, smooth(weight))
			joint.Transform = final
			current.Written[name] = final
		elseif written then
			if joint.Transform == written then
				joint.Transform = CFrame.identity
			end
			current.Written[name] = nil
		end
	end
	if not anyLeft and stance == "Stand" then
		states[character] = nil
	end
end

-- Pose everyone every frame, right after the animations set the joints and
-- before physics (PreSimulation, which Roblox says is the place to do it).
-- getLocal (optional) returns your own character and stance, so your own
-- pose doesn't wait for the server.
function Stances.run(getLocal: (() -> (Model?, string?))?)
	RunService.PreSimulation:Connect(function(dt: number)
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
