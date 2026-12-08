-- Faces: pictures of everyone's face for the top 10 bar and the scoreboard.
-- Players show their Roblox headshot; bots show a 3D picture of their own
-- head (hair, hats and all), copied while the bot is alive.

local Players = game:GetService("Players")

local Faces = {}

-- Head attachments: an accessory using one of these sits on the head
local HEAD_SPOTS = { HatAttachment = true, HairAttachment = true, FaceFrontAttachment = true, FaceCenterAttachment = true }

-- Player headshots come straight from Roblox
local userIds: { [string]: number } = {}
function Faces.headshotOf(name: string): string?
	local other = Players:FindFirstChild(name)
	if other and other:IsA("Player") then
		userIds[name] = other.UserId
	end
	local userId = userIds[name]
	if not userId or userId <= 0 then
		return nil -- Studio test players have no picture
	end
	return string.format("rbxthumb://type=AvatarHeadShot&id=%d&w=150&h=150", userId)
end

-- Bots: copy the live bot's head and head accessories once, and keep it
local botHeads: { [string]: Model } = {}

local function cleanCopy(part: BasePart, head: BasePart): BasePart?
	local wasArchivable = part.Archivable
	part.Archivable = true
	local copy = part:Clone()
	part.Archivable = wasArchivable
	if not copy then
		return nil
	end
	for _, thing in copy:GetDescendants() do
		if thing:IsA("JointInstance") or thing:IsA("Constraint") or thing:IsA("WeldConstraint")
			or thing:IsA("BaseScript") or thing:IsA("Sound") or thing:IsA("ParticleEmitter") then
			thing:Destroy()
		end
	end
	copy.Anchored = true
	copy.CFrame = head.CFrame:ToObjectSpace(part.CFrame) -- the head sits in the middle, facing -Z
	return copy
end

local function botHead(name: string): Model?
	local cached = botHeads[name]
	if cached then
		return cached
	end
	local bots = workspace:FindFirstChild("Bots")
	local model = bots and bots:FindFirstChild(name)
	local humanoid = model and model:FindFirstChildOfClass("Humanoid")
	local head = model and model:FindFirstChild("Head")
	-- Only while it's alive (when it's eaten its hats fall off)
	if not model or not humanoid or humanoid.Health <= 0 or not head or not head:IsA("BasePart") then
		return nil
	end
	local copy = Instance.new("Model")
	copy.Name = name
	local headCopy = cleanCopy(head, head)
	if not headCopy then
		return nil
	end
	headCopy.Parent = copy
	copy.PrimaryPart = headCopy
	for _, accessory in model:GetChildren() do
		local handle = accessory:IsA("Accessory") and accessory:FindFirstChild("Handle")
		if handle and handle:IsA("BasePart") then
			for _, spot in handle:GetChildren() do
				if spot:IsA("Attachment") and HEAD_SPOTS[spot.Name] then
					local handleCopy = cleanCopy(handle, head)
					if handleCopy then
						handleCopy.Parent = copy
					end
					break
				end
			end
		end
	end
	botHeads[name] = copy
	return copy
end

function Faces.showBotHead(view: ViewportFrame, name: string): boolean
	local head = botHead(name)
	if not head then
		return false
	end
	local copy = head:Clone()
	local size = (head.PrimaryPart :: BasePart).Size
	copy.Parent = view
	local camera = Instance.new("Camera")
	camera.FieldOfView = 30
	local focus = Vector3.new(0, size.Y * 0.12, 0)
	-- From the front (faces look toward -Z), turned a little, like a headshot
	local direction = (CFrame.Angles(0, math.rad(-18), 0) * Vector3.new(0, 0.12, -1)).Unit
	camera.CFrame = CFrame.lookAt(focus + direction * math.max(size.X, size.Y) * 3.9, focus)
	camera.Parent = view
	view.CurrentCamera = camera
	return true
end


-- A new match has new bots: forget the old heads
function Faces.clearBots()
	table.clear(botHeads)
end

return Faces
