-- StanceAnimator: bends everyone's body into crouching, lying down and
-- sliding poses on your screen (see shared/Stances), and kicks up dust
-- under anyone who's sliding.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Stances = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Stances"))
local FpsState = require(script.Parent:WaitForChild("FpsState"))

local player = Players.LocalPlayer

Stances.run(function()
	return player.Character, FpsState.stance
end)

---------------------------------------------------------------- Slide dust

local DUST_TEXTURE = "rbxasset://textures/particles/smoke_main.dds"

type Dust = { Attachment: Attachment, Emitter: ParticleEmitter }
local dusts: { [Model]: Dust } = setmetatable({}, { __mode = "k" }) :: any

local function makeDust(root: BasePart): Dust
	local attachment = Instance.new("Attachment")
	attachment.Name = "SlideDust"
	attachment.Parent = root
	local emitter = Instance.new("ParticleEmitter")
	emitter.Texture = DUST_TEXTURE
	emitter.Color = ColorSequence.new(Color3.fromRGB(225, 210, 185))
	emitter.LightEmission = 0
	emitter.LightInfluence = 1
	emitter.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(1, 2.4) })
	emitter.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.45), NumberSequenceKeypoint.new(1, 1) })
	emitter.Lifetime = NumberRange.new(0.35, 0.6)
	emitter.Speed = NumberRange.new(2, 5)
	emitter.SpreadAngle = Vector2.new(50, 20)
	emitter.EmissionDirection = Enum.NormalId.Top
	emitter.Acceleration = Vector3.new(0, 3, 0)
	emitter.Drag = 4
	emitter.Rotation = NumberRange.new(0, 360)
	emitter.RotSpeed = NumberRange.new(-60, 60)
	emitter.Rate = 45
	emitter.Enabled = false
	emitter.Parent = attachment
	return { Attachment = attachment, Emitter = emitter }
end

RunService.Heartbeat:Connect(function()
	for _, other in Players:GetPlayers() do
		local character = other.Character
		if not character then
			continue
		end
		local stance = if other == player then FpsState.stance else character:GetAttribute("Stance")
		local root = character:FindFirstChild("HumanoidRootPart") :: BasePart?
		local humanoid = character:FindFirstChildOfClass("Humanoid")
		local dust = dusts[character]
		local sliding = false
		if stance == "Slide" and root and humanoid and humanoid.FloorMaterial ~= Enum.Material.Air then
			local velocity = root.AssemblyLinearVelocity
			sliding = Vector3.new(velocity.X, 0, velocity.Z).Magnitude > 10
		end
		if sliding and not dust and root then
			dust = makeDust(root)
			dusts[character] = dust
		end
		if dust then
			dust.Emitter.Enabled = sliding
			if sliding and root and humanoid then
				-- Just above the floor, at the feet out in front
				dust.Attachment.Position = Vector3.new(0, -(root.Size.Y / 2 + humanoid.HipHeight) + 0.3, -1.2)
			end
		end
	end
end)
