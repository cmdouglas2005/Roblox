-- SugarService: the sugar packet ability.
--
-- Press H to pour a sugar packet into your mouth. Pouring takes a moment and
-- you can't shoot while you do it (shooting or switching weapons cancels
-- it). When it's done you heal over a few seconds, and the ability goes on
-- cooldown. All the numbers are in GameConfig.Sugar.
--
-- Attributes on the character (every player's screen reads them):
--   SugarPouringUntil   server time the current pour finishes
--   SugarReadyAt        server time the ability can be used again
--   SugarHealUntil      server time the healing stops

local GameConfig = require(game:GetService("ReplicatedStorage").Shared.GameConfig)

local SugarService = {}

local Sugar = GameConfig.Sugar

local pourTokens: { [Model]: number } = setmetatable({}, { __mode = "k" }) :: any
local packets: { [Model]: BasePart } = setmetatable({}, { __mode = "k" }) :: any
local nextToken = 0

local function now(): number
	return workspace:GetServerTimeNow()
end

local function plainPart(name: string, size: Vector3, color: Color3): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.Color = color
	part.Material = Enum.Material.SmoothPlastic
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Massless = true
	return part
end

-- A sugar packet held up to the mouth, with sugar pouring out (what other
-- players see; your own screen shows it in your hand instead)
local function showPacket(character: Model): BasePart?
	local head = character:FindFirstChild("Head") :: BasePart?
	if not head then
		return nil
	end
	local packet = plainPart("SugarPacket", Vector3.new(0.5, 0.75, 0.1), Color3.fromRGB(255, 255, 255))
	packet.CFrame = head.CFrame * CFrame.new(0.15, 0.15, -0.8) * CFrame.Angles(math.rad(-120), 0, math.rad(10))
	local stripe = plainPart("Stripe", Vector3.new(0.52, 0.22, 0.12), Color3.fromRGB(255, 120, 170))
	stripe.CFrame = packet.CFrame
	local stripeWeld = Instance.new("WeldConstraint")
	stripeWeld.Part0 = packet
	stripeWeld.Part1 = stripe
	stripeWeld.Parent = stripe
	stripe.Parent = packet
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = head
	weld.Part1 = packet
	weld.Parent = packet

	local spout = Instance.new("Attachment")
	spout.Position = Vector3.new(0, 0.4, 0)
	spout.Parent = packet
	local sugar = Instance.new("ParticleEmitter")
	sugar.Color = ColorSequence.new(Color3.new(1, 1, 1))
	sugar.Size = NumberSequence.new(0.07)
	sugar.Rate = 70
	sugar.Lifetime = NumberRange.new(0.2, 0.35)
	sugar.Speed = NumberRange.new(1.5, 2.5)
	sugar.EmissionDirection = Enum.NormalId.Top
	sugar.SpreadAngle = Vector2.new(10, 10)
	sugar.Acceleration = Vector3.new(0, -35, 0)
	sugar.LightEmission = 0.4
	sugar.Parent = spout

	packet.Parent = character
	packets[character] = packet
	return packet
end

local function hidePacket(character: Model)
	local packet = packets[character]
	if packet then
		packet:Destroy()
		packets[character] = nil
	end
end

local function healOverTime(humanoid: Humanoid, character: Model)
	local duration = math.max(Sugar.HealTime, 0.1)
	local rate = Sugar.Heal / duration
	character:SetAttribute("SugarHealUntil", now() + duration)
	task.spawn(function()
		local healed = 0
		while healed < Sugar.Heal do
			local dt = task.wait(0.1)
			if humanoid.Health <= 0 or humanoid.Parent ~= character then
				return
			end
			local amount = math.min(rate * dt, Sugar.Heal - healed)
			healed += amount
			humanoid.Health = math.min(humanoid.MaxHealth, humanoid.Health + amount)
		end
	end)
end

function SugarService.start(character: Model)
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.Health <= 0 then
		return
	end
	if pourTokens[character] then
		return -- already pouring
	end
	if now() < ((character:GetAttribute("SugarReadyAt") :: number?) or 0) then
		return -- still on cooldown
	end
	nextToken += 1
	local token = nextToken
	pourTokens[character] = token
	character:SetAttribute("SugarPouringUntil", now() + Sugar.PourTime)
	showPacket(character)

	task.delay(Sugar.PourTime, function()
		if pourTokens[character] ~= token then
			return -- cancelled
		end
		pourTokens[character] = nil
		hidePacket(character)
		character:SetAttribute("SugarPouringUntil", nil)
		if humanoid.Health <= 0 or character.Parent == nil then
			return
		end
		-- Sugar Rush perk makes it recharge faster
		local recharge = Sugar.Cooldown * ((character:GetAttribute("PerkSugar") :: number?) or 1)
		character:SetAttribute("SugarCooldownTotal", recharge)
		character:SetAttribute("SugarReadyAt", now() + recharge)
		healOverTime(humanoid, character)
	end)
end

function SugarService.cancel(character: Model)
	if pourTokens[character] then
		pourTokens[character] = nil
		hidePacket(character)
		character:SetAttribute("SugarPouringUntil", nil)
	end
end

function SugarService.init(remotes: any)
	remotes.UseSugar.OnServerEvent:Connect(function(player: Player, action: any)
		local character = player.Character
		if not character then
			return
		end
		if action == "Start" then
			SugarService.start(character)
		elseif action == "Cancel" then
			SugarService.cancel(character)
		end
	end)
end

return SugarService
