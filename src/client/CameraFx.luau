-- CameraFx: how the camera feels. Recoil kicks the view up, explosions
-- shake it, dashing and sliding widen it for a moment (FOV punch), and
-- aiming down sights zooms it in. Runs right after Roblox moves the camera each frame.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local GameConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("GameConfig"))
local FpsState = require(script.Parent:WaitForChild("FpsState"))
local Prefs = require(script.Parent:WaitForChild("Prefs"))
local Spring = require(script.Parent:WaitForChild("Spring"))

local CameraFx = {}

local kickSpring = Spring.new(18, 1) -- X = look up/down, Y = look left/right (radians)
local rollSpring = Spring.new(14, 0.55) -- X = tilt (radians)
local fovSpring = Spring.new(10, 1) -- X = extra field of view (degrees)
local shakeAmount = 0
local applied = Vector2.zero -- how much kick/shake we've turned the camera so far
local currentFov = GameConfig.FieldOfView
local tilt = 0

-- Recoil: turn the view up (and a little sideways). Degrees.
function CameraFx.kick(upDegrees: number, sideDegrees: number?)
	kickSpring:kick(Vector3.new(math.rad(upDegrees), math.rad(sideDegrees or 0), 0))
	rollSpring:kick(Vector3.new(math.rad((math.random() - 0.5) * upDegrees * 0.6), 0, 0))
end

-- Shake the screen (0.01 = small, 0.05 = big explosion right next to you).
-- The Screen shake setting turns it down or off.
function CameraFx.shake(amount: number)
	shakeAmount = math.max(shakeAmount, amount * Prefs.shakeScale())
end

-- Widen the view for a moment (degrees). Dashes, slides, double jumps.
-- Also follows the Screen shake setting.
function CameraFx.fovPunch(degrees: number)
	fovSpring:kick(Vector3.new(degrees * Prefs.shakeScale(), 0, 0))
end

-- A little dip when you land
function CameraFx.land(strength: number)
	kickSpring:kick(Vector3.new(-math.rad(strength), 0, 0))
end

local function onRender(dt: number)
	dt = math.min(dt, 0.1)
	local camera = workspace.CurrentCamera
	if not camera then
		return
	end
	kickSpring:update(dt)
	rollSpring:update(dt)
	fovSpring:update(dt)
	shakeAmount *= math.exp(-dt * 7)
	if shakeAmount < 0.0005 then
		shakeAmount = 0
	end

	-- Field of view: normal, zoomed in while aiming down sights, plus any punch
	local targetFov = if FpsState.aiming then FpsState.aimFov else GameConfig.FieldOfView
	currentFov += (targetFov - currentFov) * (1 - math.exp(-dt * 16))
	local punch = if FpsState.aiming then 0 else fovSpring.Position.X
	camera.FieldOfView = math.clamp(currentFov + punch, 5, 120)

	-- Kick and shake. Roblox's camera remembers where we point it, so we
	-- only add the change since last frame (and take it back as it settles).
	local t = os.clock()
	local shakeX = math.noise(t * 24, 0.37) * shakeAmount
	local shakeY = math.noise(0.71, t * 24) * shakeAmount
	local shakeRoll = math.noise(t * 20, 5.3) * shakeAmount
	local offset = Vector2.new(kickSpring.Position.X + shakeX, kickSpring.Position.Y + shakeY)
	local delta = offset - applied
	applied = offset

	-- Tilt while sliding, and a tiny lean into strafes (first person only)
	local strafe = 0
	local character = Players.LocalPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local firstPerson = (camera.CFrame.Position - camera.Focus.Position).Magnitude < 2
	if firstPerson and root and root:IsA("BasePart") then
		local sideways = camera.CFrame:VectorToObjectSpace(root.AssemblyLinearVelocity).X
		strafe = math.clamp(sideways / GameConfig.Movement.WalkSpeed, -1.2, 1.2)
	end
	local targetTilt = (if FpsState.stance == "Slide" then math.rad(-5) else 0) - strafe * math.rad(0.8)
	tilt += (targetTilt - tilt) * (1 - math.exp(-dt * 8))

	local cf = camera.CFrame
	local rotation = CFrame.Angles(0, delta.Y, 0) * cf.Rotation * CFrame.Angles(delta.X, 0, 0)
	camera.CFrame = CFrame.new(cf.Position) * rotation * CFrame.Angles(0, 0, rollSpring.Position.X + shakeRoll + tilt)
end

RunService:BindToRenderStep("FoodFightCameraFx", Enum.RenderPriority.Camera.Value + 1, onRender)

return CameraFx
