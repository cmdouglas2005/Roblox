-- Movement: fast arena movement for your own character.
--   C or Ctrl while running   slide (fast, low, and you can jump out of it)
--   Shift                     dash in the direction you're moving (works in the air)
--   Space while in the air    double jump
-- Tune the numbers in GameConfig.Movement.

local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local GameConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("GameConfig"))
local StatusRules = require(ReplicatedStorage.Shared:WaitForChild("StatusRules"))
local Move = GameConfig.Movement

local player = Players.LocalPlayer

local character: Model? = nil
local humanoid: Humanoid? = nil
local root: BasePart? = nil

local boostForce: LinearVelocity? = nil -- pushes us during a slide or dash
local boostDirection = Vector3.zero
local boostStart = 0
local boostLength = 0
local boostFrom = 0
local boostTo = 0
local isSliding = false

local lastSlide = -math.huge
local lastDash = -math.huge
local usedDoubleJump = false
local leftGroundAt = 0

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
	if isSliding and humanoid then
		humanoid.CameraOffset = Vector3.zero
	end
	isSliding = false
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

local function trySlide()
	if not humanoid or humanoid.Health <= 0 or isSliding then
		return
	end
	if not onGround() or humanoid.MoveDirection.Magnitude < 0.1 then
		return
	end
	if character and StatusRules.speedMultiplier(character) == 0 then
		return
	end
	if os.clock() - lastSlide < Move.SlideTime + Move.SlideCooldown then
		return
	end
	lastSlide = os.clock()
	startBoost(moveDirection(), Move.SlideSpeed, Move.WalkSpeed, Move.SlideTime)
	isSliding = true
	humanoid.CameraOffset = Vector3.new(0, -1.8, 0) -- duck the camera down
end

local function tryDash()
	if not humanoid or not root or not character or humanoid.Health <= 0 then
		return
	end
	if StatusRules.speedMultiplier(character) == 0 then
		return -- stuck or slipping
	end
	if os.clock() - lastDash < Move.DashCooldown then
		return
	end
	lastDash = os.clock()
	-- Flatten our fall so air dashes go straight
	local velocity = root.AssemblyLinearVelocity
	root.AssemblyLinearVelocity = Vector3.new(velocity.X, math.max(velocity.Y, 0), velocity.Z)
	startBoost(moveDirection(), Move.DashSpeed, Move.DashSpeed * 0.5, Move.DashTime)
end

local function tryDoubleJump()
	if not humanoid or not root or humanoid.Health <= 0 then
		return
	end
	if onGround() or usedDoubleJump or os.clock() - leftGroundAt < 0.12 then
		return
	end
	usedDoubleJump = true
	local velocity = root.AssemblyLinearVelocity
	root.AssemblyLinearVelocity = Vector3.new(velocity.X, Move.DoubleJumpPower, velocity.Z)
end

local function onCharacterAdded(newCharacter: Model)
	stopBoost()
	character = newCharacter
	humanoid = newCharacter:WaitForChild("Humanoid") :: Humanoid
	root = newCharacter:WaitForChild("HumanoidRootPart") :: BasePart
	usedDoubleJump = false

	local myHumanoid = humanoid :: Humanoid
	myHumanoid.WalkSpeed = Move.WalkSpeed
	myHumanoid.UseJumpPower = true
	myHumanoid.JumpPower = Move.JumpPower

	myHumanoid.StateChanged:Connect(function(old, new)
		local Air = { [Enum.HumanoidStateType.Freefall] = true, [Enum.HumanoidStateType.Jumping] = true }
		if Air[new] and not Air[old] then
			leftGroundAt = os.clock() -- just left the ground
		elseif new == Enum.HumanoidStateType.Landed or new == Enum.HumanoidStateType.Running then
			usedDoubleJump = false
		end
	end)
	myHumanoid.Died:Connect(stopBoost)
end

player.CharacterAdded:Connect(onCharacterAdded)
if player.Character then
	task.spawn(onCharacterAdded, player.Character)
end

-- Each frame: apply status effects (frozen, stuck, slipping), and slow the
-- slide/dash down over time, then end it
RunService.Heartbeat:Connect(function()
	if humanoid and character then
		local multiplier = StatusRules.speedMultiplier(character)
		humanoid.WalkSpeed = Move.WalkSpeed * multiplier
		humanoid.JumpPower = if multiplier == 0 then 0 else Move.JumpPower
		humanoid.PlatformStand = StatusRules.isSlipping(character)
		if multiplier == 0 and boostForce then
			stopBoost()
		end
	end
	if not boostForce then
		return
	end
	local progress = (os.clock() - boostStart) / boostLength
	if progress >= 1 or not character or not character.Parent then
		stopBoost()
		return
	end
	local speed = boostFrom + (boostTo - boostFrom) * progress
	boostForce.VectorVelocity = boostDirection * speed
end)

-- Keys (and on-screen buttons for phones) for slide and dash
local function onSlide(_, state: Enum.UserInputState)
	if state == Enum.UserInputState.Begin then
		trySlide()
	end
	return Enum.ContextActionResult.Sink
end
local function onDash(_, state: Enum.UserInputState)
	if state == Enum.UserInputState.Begin then
		tryDash()
	end
	return Enum.ContextActionResult.Sink
end
ContextActionService:BindAction("Slide", onSlide, true, Enum.KeyCode.C, Enum.KeyCode.LeftControl, Enum.KeyCode.ButtonB)
ContextActionService:BindAction("Dash", onDash, true, Enum.KeyCode.LeftShift, Enum.KeyCode.ButtonX)
ContextActionService:SetTitle("Slide", "Slide")
ContextActionService:SetTitle("Dash", "Dash")

-- Space (or the A button) in the air double jumps
UserInputService.InputBegan:Connect(function(input, gameProcessed)
	if gameProcessed then
		return
	end
	if input.KeyCode == Enum.KeyCode.Space or input.KeyCode == Enum.KeyCode.ButtonA then
		if isSliding then
			stopBoost() -- jumping out of a slide
		end
		tryDoubleJump()
	end
end)

-- Phones and tablets: tapping jump again in the air double jumps
UserInputService.JumpRequest:Connect(function()
	if UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled then
		if isSliding then
			stopBoost()
		end
		tryDoubleJump()
	end
end)
