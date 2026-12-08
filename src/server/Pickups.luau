-- Pickups: soda cups on some tables that give you health back.

local Players = game:GetService("Players")

local GameConfig = require(game:GetService("ReplicatedStorage").Shared.GameConfig)

local Pickups = {}

local function makeSoda(parent: Instance, position: Vector3)
	local cup = Instance.new("Part")
	cup.Name = "Soda"
	cup.Anchored = true
	cup.CanCollide = false
	cup.Shape = Enum.PartType.Cylinder
	cup.Size = Vector3.new(2, 1.2, 1.2)
	cup.CFrame = CFrame.new(position + Vector3.new(0, 1, 0)) * CFrame.Angles(0, 0, math.rad(90))
	cup.Color = Color3.fromRGB(230, 50, 60)
	cup.Material = Enum.Material.Neon
	cup.Parent = parent

	local label = Instance.new("BillboardGui")
	label.Size = UDim2.fromScale(3.2, 1.2) -- in studs, so it gets smaller far away
	label.StudsOffset = Vector3.new(0, 1.8, 0)
	label.MaxDistance = 70
	label.AlwaysOnTop = false
	label.Parent = cup
	local text = Instance.new("TextLabel")
	text.Size = UDim2.fromScale(1, 1)
	text.BackgroundTransparency = 1
	text.Text = "+" .. GameConfig.SodaHeal .. " HP"
	text.TextColor3 = Color3.fromRGB(120, 255, 120)
	text.TextStrokeTransparency = 0.3
	text.Font = Enum.Font.FredokaOne
	text.TextScaled = true
	text.Parent = label

	local ready = true
	cup.Touched:Connect(function(hit)
		if not ready then
			return
		end
		local character = hit.Parent
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if not humanoid or humanoid.Health <= 0 or humanoid.Health >= humanoid.MaxHealth then
			return
		end
		if not Players:GetPlayerFromCharacter(character) then
			return
		end
		ready = false
		humanoid.Health = math.min(humanoid.MaxHealth, humanoid.Health + GameConfig.SodaHeal)
		cup.Transparency = 1
		label.Enabled = false
		task.delay(GameConfig.SodaRespawnTime, function()
			ready = true
			cup.Transparency = 0
			label.Enabled = true
		end)
	end)
end

-- Put a soda at each position (each position is the surface it sits on)
function Pickups.setup(parent: Instance, positions: { Vector3 })
	local folder = Instance.new("Folder")
	folder.Name = "Pickups"
	folder.Parent = parent
	for _, position in positions do
		makeSoda(folder, position)
	end
end

return Pickups
