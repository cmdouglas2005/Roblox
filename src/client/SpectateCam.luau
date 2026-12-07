-- SpectateCam: a camera that follows someone else from over their
-- shoulder. Used to watch whoever ate you while you wait to respawn
-- (DeathScreen), and to watch the match from the lobby (Spectate).

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local SpectateCam = {}

local SHOULDER = Vector3.new(1.8, 2.6, 9) -- right, up and back from their middle
local LOOK_AHEAD = 24 -- studs in front of them that the camera looks at
local SMOOTHNESS = 9 -- bigger = snappier

local target: Model? = nil
local current: CFrame? = nil
local lastGood: CFrame? = nil -- where it was looking when the target went away

local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude

-- Who is being watched (nil if nobody)
function SpectateCam.target(): Model?
	return target
end

-- Is the camera following someone right now?
function SpectateCam.isActive(): boolean
	return target ~= nil
end

-- Start (or switch to) following this character or bot
function SpectateCam.follow(model: Model)
	local camera = workspace.CurrentCamera
	if not camera then
		return
	end
	if target == nil then
		current = camera.CFrame -- glide from wherever the camera is now
	end
	target = model
	camera.CameraType = Enum.CameraType.Scriptable
end

-- Give the camera back to your own character
function SpectateCam.stop()
	if target == nil then
		return
	end
	target = nil
	current = nil
	lastGood = nil
	local camera = workspace.CurrentCamera
	if camera then
		camera.CameraType = Enum.CameraType.Custom
		local character = Players.LocalPlayer.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if humanoid then
			camera.CameraSubject = humanoid
		end
	end
end

local function update(dt: number)
	local watched = target
	if not watched then
		return
	end
	local camera = workspace.CurrentCamera
	if not camera then
		return
	end
	camera.CameraType = Enum.CameraType.Scriptable
	local root = watched:FindFirstChild("HumanoidRootPart")
	if not root or not root:IsA("BasePart") or watched.Parent == nil then
		-- They're gone (eaten, or left): hold still where we were
		if lastGood then
			camera.CFrame = lastGood
		end
		return
	end
	-- Over the shoulder, looking where they look (flattened, so it doesn't
	-- spin when they look straight up or down)
	local look = root.CFrame.LookVector
	local flat = Vector3.new(look.X, 0, look.Z)
	if flat.Magnitude < 0.05 then
		flat = Vector3.new(0, 0, -1)
	end
	local facing = CFrame.lookAt(root.Position, root.Position + flat.Unit)
	local pivot = root.Position + Vector3.new(0, 2, 0)
	local wanted = (facing * CFrame.new(SHOULDER)).Position
	-- Don't go through walls: pull in if something is between them and the camera
	local ignore: { Instance } = { watched, camera }
	local myCharacter = Players.LocalPlayer.Character
	if myCharacter then
		table.insert(ignore, myCharacter)
	end
	for _, name in { "Effects", "ClientEffects" } do
		local folder = workspace:FindFirstChild(name)
		if folder then
			table.insert(ignore, folder)
		end
	end
	rayParams.FilterDescendantsInstances = ignore
	local hit = workspace:Raycast(pivot, wanted - pivot, rayParams)
	if hit then
		wanted = hit.Position + (pivot - hit.Position).Unit * 0.8
	end
	local goal = CFrame.lookAt(wanted, root.Position + flat.Unit * LOOK_AHEAD + Vector3.new(0, 1.5, 0))
	local alpha = 1 - math.exp(-math.min(dt, 0.1) * SMOOTHNESS)
	current = if current then current:Lerp(goal, alpha) else goal
	camera.CFrame = current :: CFrame
	camera.Focus = CFrame.new(root.Position)
	lastGood = current
end

-- Runs after Roblox's camera and the other camera scripts each frame
RunService:BindToRenderStep("FoodFightSpectate", Enum.RenderPriority.Camera.Value + 3, update)

return SpectateCam
