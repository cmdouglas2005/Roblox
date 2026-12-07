-- Movement: fast arena movement for your own character.
--   C or Ctrl (hold)          crouch. Press it while running to slide first.
--   Z                         lie down. Press Z again (or Space) to get up.
--   Shift                     dash in the direction you're moving (works in the air)
--   Space while in the air    double jump
-- On phones there are Crouch, Lie Down and Dash buttons (crouch is a toggle).
-- Tune the numbers in GameConfig.Movement.

local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local StatusRules = require(Shared:WaitForChild("StatusRules"))
local Stances = require(Shared:WaitForChild("Stances"))
local FpsState = require(script.Parent:WaitForChild("FpsState"))
local CameraFx = require(script.Parent:WaitForChild("CameraFx"))
local Move = GameConfig.Movement

local setStanceRemote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("SetStance") :: RemoteEvent

local player = Players.LocalPlayer
local touchOnly = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled

local character: Model? = nil
local humanoid: Humanoid? = nil
local root: BasePart? = nil
local isR15 = true
local standingHipHeight = 2

local boostForce: LinearVelocity? = nil -- pushes us during a slide or dash
local boostDirection = Vector3.zero
local boostStart = 0
local boostLength = 0
local boostFrom = 0
local boostTo = 0

local stance = "Stand" -- "Stand", "Crouch", "Prone" or "Slide"
local crouchHeld = false -- C/Ctrl held down (or toggled on, on phones)

local lastSlide = -math.huge
local lastDash = -math.huge
local usedDoubleJump = false
local leftGroundAt = 0
local fallSpeed = 0

---------------------------------------------------------------- Stances

-- Lower or raise the body and camera for the current stance
local function applyStance()
	local h = humanoid
	if not h then
		return
	end
	if isR15 then
		h.HipHeight = Stances.hipHeightFor(stance, standingHipHeight)
		h.CameraOffset = if stance == "Prone" then Stances.ProneCameraOffset else Vector3.zero
	else
		h.CameraOffset = Stances.R6CameraOffset[stance] or Vector3.zero
	end
end

local function setStance(new: string)
	if new == stance then
		return
	end
	stance = new
	FpsState.stance = new
	applyStance()
	setStanceRemote:FireServer(new)
end

-- Is there room above us to stand up?
local function hasHeadroom(): boolean
	local h, r, c = humanoid, root, character
	if not h or not r or not c or stance == "Stand" then
		return true
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local ignore: { Instance } = { c }
	for _, name in { "Effects", "ClientEffects" } do
		local folder = workspace:FindFirstChild(name)
		if folder then
			table.insert(ignore, folder)
		end
	end
	params.FilterDescendantsInstances = ignore
	local rise = math.max(0, standingHipHeight - h.HipHeight)
	local top = r.Position + Vector3.new(0, r.Size.Y / 2, 0)
	return workspace:Raycast(top, Vector3.new(0, 2.4 + rise, 0), params) == nil
end

-- Stand up if we can, otherwise stay crouched
local function standUp()
	if hasHeadroom() then
		setStance("Stand")
	else
		setStance("Crouch")
	end
end

---------------------------------------------------------------- Slide and dash

-- Which way should a slide or dash go? Where you're walking, or where
-- the camera looks if you're standing still.
local function moveDirection(): Vector3
	if humanoid and humanoid.MoveDirection.Magnitude > 0.1 then
		return Vector3.new(humanoid.MoveDirection.X, 0, humanoid.MoveDirection.Z).Unit
	end
	local look = workspace.CurrentCamera.CFrame.LookVector
	local flat = Vector3.new(look.X, 0, look.Z)
	if flat.Magnitude < 0.01 then
		return Vector3.new(0, 0, -1)
	end
	return flat.Unit
end

local function onGround(): boolean
	return humanoid ~= nil and humanoid.FloorMaterial ~= Enum.Material.Air
end

local function stopBoost()
	if boostForce then
		boostForce:Destroy()
		boostForce = nil
	end
end

-- Push the character sideways for a moment. Up and down still use gravity.
local function startBoost(direction: Vector3, fromSpeed: number, toSpeed: number, length: number)
	stopBoost()
	if not root then
		return
	end
	local attachment = root:FindFirstChild("RootAttachment") :: Attachment?
	if not attachment then
		return
	end
	local force = Instance.new("LinearVelocity")
	force.Attachment0 = attachment
	force.RelativeTo = Enum.ActuatorRelativeTo.World
	force.ForceLimitMode = Enum.ForceLimitMode.PerAxis
	force.MaxAxesForce = Vector3.new(100000, 0, 100000) -- no force up/down
	force.VectorVelocity = direction * fromSpeed
	force.Parent = root
	boostForce = force
	boostDirection = direction
	boostStart = os.clock()
	boostLength = length
	boostFrom = fromSpeed
	boostTo = toSpeed
end

local function cancelSugar()
	if FpsState.cancelSugar then
		FpsState.cancelSugar()
	end
end

local function canSlide(): boolean
	local h, r, c = humanoid, root, character
	if not h or not r or not c or h.Health <= 0 then
		return false
	end
	if stance ~= "Stand" or not onGround() or h.MoveDirection.Magnitude < 0.5 then
		return false
	end
	local velocity = r.AssemblyLinearVelocity
	if Vector3.new(velocity.X, 0, velocity.Z).Magnitude < Move.WalkSpeed * 0.6 then
		return false -- walking slowly: crouch instead
	end
	if StatusRules.speedMultiplier(c) < 1 then
		return false -- frozen, stuck or slipping
	end
	return os.clock() - lastSlide >= Move.SlideTime + Move.SlideCooldown
end

local function slide()
	lastSlide = os.clock()
	cancelSugar()
	startBoost(moveDirection(), Move.SlideSpeed, Move.WalkSpeed, Move.SlideTime)
	setStance("Slide")
	CameraFx.fovPunch(6)
end

-- C / Ctrl pressed: slide if running, otherwise crouch
local function crouchOrSlide()
	if not humanoid or humanoid.Health <= 0 then
		return
	end
	if stance == "Prone" then
		setStance("Crouch")
	elseif canSlide() then
		slide()
	elseif stance == "Stand" then
		setStance("Crouch")
	end
end

local function tryDash()
	local h, r, c = humanoid, root, character
	if not h or not r or not c or h.Health <= 0 then
		return
	end
	if StatusRules.speedMultiplier(c) == 0 or stance == "Prone" then
		return -- stuck, slipping or lying down
	end
	if os.clock() - lastDash < Move.DashCooldown then
		return
	end
	lastDash = os.clock()
	cancelSugar()
	if stance ~= "Stand" then
		standUp()
	end
	-- Flatten our fall so air dashes go straight
	local velocity = r.AssemblyLinearVelocity
	r.AssemblyLinearVelocity = Vector3.new(velocity.X, math.max(velocity.Y, 0), velocity.Z)
	startBoost(moveDirection(), Move.DashSpeed, Move.DashSpeed * 0.5, Move.DashTime)
	CameraFx.fovPunch(9)
end

local function tryDoubleJump()
	local h, r = humanoid, root
	if not h or not r or h.Health <= 0 then
		return
	end
	if onGround() or usedDoubleJump or os.clock() - leftGroundAt < 0.12 then
		return
	end
	usedDoubleJump = true
	local velocity = r.AssemblyLinearVelocity
	r.AssemblyLinearVelocity = Vector3.new(velocity.X, Move.DoubleJumpPower, velocity.Z)
	CameraFx.fovPunch(4)
end

-- Space: get up, jump out of a slide, or double jump
local function onJumpPressed()
	if stance == "Prone" then
		standUp()
		return
	end
	if stance == "Slide" then
		stopBoost()
		setStance("Stand") -- jumping out of a slide keeps your speed
	elseif stance == "Crouch" then
		standUp()
	end
	tryDoubleJump()
end

---------------------------------------------------------------- Character

local function onCharacterAdded(newCharacter: Model)
	stopBoost()
	character = newCharacter
	humanoid = newCharacter:WaitForChild("Humanoid") :: Humanoid
	root = newCharacter:WaitForChild("HumanoidRootPart") :: BasePart
	usedDoubleJump = false
	stance = "Stand"
	FpsState.stance = "Stand"
	crouchHeld = false

	local myHumanoid = humanoid :: Humanoid
	isR15 = myHumanoid.RigType == Enum.HumanoidRigType.R15
	standingHipHeight = myHumanoid.HipHeight
	myHumanoid.WalkSpeed = Move.WalkSpeed
	myHumanoid.UseJumpPower = true
	myHumanoid.JumpPower = Move.JumpPower

	myHumanoid.StateChanged:Connect(function(old, new)
		local Air = { [Enum.HumanoidStateType.Freefall] = true, [Enum.HumanoidStateType.Jumping] = true }
		if Air[new] and not Air[old] then
			leftGroundAt = os.clock() -- just left the ground
		elseif new == Enum.HumanoidStateType.Landed or new == Enum.HumanoidStateType.Running then
			if Air[old] and fallSpeed > 15 then
				CameraFx.land(math.clamp(fallSpeed / 25, 0.6, 3))
			end
			usedDoubleJump = false
		end
	end)
	myHumanoid.Died:Connect(function()
		stopBoost()
	end)
end

player.CharacterAdded:Connect(onCharacterAdded)
if player.Character then
	task.spawn(onCharacterAdded, player.Character)
end

-- Each frame: speed from stance, status effects (frozen, stuck, slipping),
-- sugar pouring and aiming down sights; slow the slide/dash down over time, then end it
RunService.Heartbeat:Connect(function()
	local h, r, c = humanoid, root, character
	if h and c then
		if stance == "Stand" and h.HipHeight > 0 and not boostForce then
			standingHipHeight = h.HipHeight -- remember our normal height
		end
		local multiplier = StatusRules.speedMultiplier(c)
		local stanceSpeed = if stance == "Crouch" then Move.CrouchSpeed elseif stance == "Prone" then Move.ProneSpeed else 1
		local pourSpeed = if FpsState.pouring then GameConfig.Sugar.PourWalkSpeed else 1
		local aimSpeed = if FpsState.aiming then Move.AimSpeed or 1 else 1
		h.WalkSpeed = Move.WalkSpeed * multiplier * stanceSpeed * pourSpeed * aimSpeed
		h.JumpPower = if multiplier == 0 or stance == "Prone" then 0 else Move.JumpPower
		h.PlatformStand = StatusRules.isSlipping(c)
		if multiplier == 0 and boostForce then
			stopBoost()
		end
		if h.Health <= 0 and stance ~= "Stand" then
			stance = "Stand"
			FpsState.stance = "Stand"
		end
	end
	if r then
		local vy = r.AssemblyLinearVelocity.Y
		if not onGround() then
			fallSpeed = math.max(0, -vy)
		end
	end
	if not boostForce then
		return
	end
	local progress = (os.clock() - boostStart) / boostLength
	if progress >= 1 or not c or not c.Parent then
		stopBoost()
		if stance == "Slide" then
			-- Slide's over: keep crouching if C is still held
			if crouchHeld then
				setStance("Crouch")
			else
				standUp()
			end
		end
		return
	end
	local speed = boostFrom + (boostTo - boostFrom) * progress
	boostForce.VectorVelocity = boostDirection * speed
end)

---------------------------------------------------------------- Controls

local function onCrouch(_, state: Enum.UserInputState)
	if state == Enum.UserInputState.Begin then
		if touchOnly then
			-- Phones: the button toggles crouching
			if stance == "Crouch" or stance == "Prone" then
				crouchHeld = false
				standUp()
			else
				crouchHeld = true
				crouchOrSlide()
			end
		else
			crouchHeld = true
			crouchOrSlide()
		end
	elseif state == Enum.UserInputState.End and not touchOnly then
		crouchHeld = false
		if stance == "Crouch" then
			standUp()
		end
	end
	return Enum.ContextActionResult.Sink
end

local function onProne(_, state: Enum.UserInputState)
	if state ~= Enum.UserInputState.Begin then
		return Enum.ContextActionResult.Sink
	end
	if stance == "Prone" then
		if crouchHeld then
			setStance("Crouch")
		else
			standUp()
		end
	elseif onGround() and humanoid and humanoid.Health > 0 then
		stopBoost() -- dive out of a slide
		setStance("Prone")
	end
	return Enum.ContextActionResult.Sink
end

local function onDash(_, state: Enum.UserInputState)
	if state == Enum.UserInputState.Begin then
		tryDash()
	end
	return Enum.ContextActionResult.Sink
end

ContextActionService:BindAction("Crouch", onCrouch, true, Enum.KeyCode.C, Enum.KeyCode.LeftControl, Enum.KeyCode.ButtonB)
ContextActionService:BindAction("Prone", onProne, true, Enum.KeyCode.Z, Enum.KeyCode.ButtonY)
ContextActionService:BindAction("Dash", onDash, true, Enum.KeyCode.LeftShift, Enum.KeyCode.ButtonX)
ContextActionService:SetTitle("Crouch", "Crouch")
ContextActionService:SetTitle("Prone", "Lie down")
ContextActionService:SetTitle("Dash", "Dash")
ContextActionService:SetPosition("Prone", UDim2.new(1, -170, 1, -150))

-- Space (or the A button): get up, jump out of a slide, or double jump
UserInputService.InputBegan:Connect(function(input, gameProcessed)
	if gameProcessed then
		return
	end
	if input.KeyCode == Enum.KeyCode.Space or input.KeyCode == Enum.KeyCode.ButtonA then
		onJumpPressed()
	end
end)

-- Phones and tablets: tapping jump does the same
UserInputService.JumpRequest:Connect(function()
	if touchOnly then
		onJumpPressed()
	end
end)
