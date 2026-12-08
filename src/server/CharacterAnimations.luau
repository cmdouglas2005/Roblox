-- CharacterAnimations: swaps the game's own animations into every player's
-- normal Roblox animation script ("Animate").
--
-- Running uses the Sprint animation (Shared.AnimationIds): everyone always
-- runs at GameConfig.Movement.WalkSpeed, which is faster than Roblox's
-- default, so a leaning sprint fits better than the default run. Bots use
-- the same run animation (see BotService).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AnimationIds = require(ReplicatedStorage.Shared.AnimationIds)

local CharacterAnimations = {}

-- Animate's folders -> { Animation inside that folder = name in AnimationIds }
local OVERRIDES: { [string]: { [string]: string } } = {
	run = { RunAnim = "Sprint" },
}

local function apply(character: Model)
	local animate = character:WaitForChild("Animate", 10)
	if not animate then
		return
	end
	for setName, animations in OVERRIDES do
		local set = animate:WaitForChild(setName, 5)
		if not set then
			continue
		end
		for childName, animationName in animations do
			local target = set:FindFirstChild(childName)
			local id = AnimationIds.get(animationName)
			if target and target:IsA("Animation") and id ~= "" then
				-- Animate notices the change and switches to the new animation
				target.AnimationId = id
			end
		end
	end
end

function CharacterAnimations.init()
	local function onPlayer(player: Player)
		player.CharacterAdded:Connect(apply)
		if player.Character then
			task.spawn(apply, player.Character)
		end
	end
	Players.PlayerAdded:Connect(onPlayer)
	for _, player in Players:GetPlayers() do
		onPlayer(player)
	end
end

return CharacterAnimations
