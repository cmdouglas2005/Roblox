-- RoundService: runs free-for-all rounds and keeps score.
--
-- Loop: Intermission -> Playing -> RoundOver -> Intermission ...
-- Round info is stored as attributes on ReplicatedStorage so every
-- player's screen can show it:
--   RoundState  "Intermission", "Playing" or "RoundOver"
--   TimeLeft    seconds left in the current phase
--   Message     text for the big banner (like who won)

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameConfig = require(ReplicatedStorage.Shared.GameConfig)

local RoundService = {}

local remotes: Folder
local playing = false
local someoneWon = false

local function setState(state: string, timeLeft: number, message: string)
	ReplicatedStorage:SetAttribute("RoundState", state)
	ReplicatedStorage:SetAttribute("TimeLeft", timeLeft)
	ReplicatedStorage:SetAttribute("Message", message)
end

local function getStat(player: Player, name: string): IntValue?
	local leaderstats = player:FindFirstChild("leaderstats")
	local stat = leaderstats and leaderstats:FindFirstChild(name)
	if stat and stat:IsA("IntValue") then
		return stat
	end
	return nil
end

-- "leaderstats" is a special folder: Roblox shows it in the player list
-- (top right of the screen). That is our scoreboard.
local function setupLeaderstats(player: Player)
	local leaderstats = Instance.new("Folder")
	leaderstats.Name = "leaderstats"
	local kills = Instance.new("IntValue")
	kills.Name = "Kills"
	kills.Parent = leaderstats
	local deaths = Instance.new("IntValue")
	deaths.Name = "Deaths"
	deaths.Parent = leaderstats
	leaderstats.Parent = player
end

local function onCharacterAdded(player: Player, character: Model)
	local humanoid = character:WaitForChild("Humanoid") :: Humanoid
	humanoid.MaxHealth = GameConfig.MaxHealth
	humanoid.Health = GameConfig.MaxHealth

	humanoid.Died:Connect(function()
		local weapon = humanoid:GetAttribute("LastWeapon")
		local attackerId = humanoid:GetAttribute("LastAttackerId")
		local hitTime = humanoid:GetAttribute("LastHitTime")
		local killer: Player? = nil
		if attackerId and hitTime and os.clock() - hitTime < 10 then
			killer = Players:GetPlayerByUserId(attackerId)
		end

		if playing then
			local deaths = getStat(player, "Deaths")
			if deaths then
				deaths.Value += 1
			end
			if killer and killer ~= player then
				local kills = getStat(killer, "Kills")
				if kills then
					kills.Value += 1
					if kills.Value >= GameConfig.KillsToWin then
						someoneWon = true
					end
				end
			end
		end

		remotes.KillFeed:FireAllClients(killer and killer.Name or nil, player.Name, weapon)
	end)
end

local function onPlayerAdded(player: Player)
	setupLeaderstats(player)
	player.CharacterAdded:Connect(function(character)
		onCharacterAdded(player, character)
	end)
	if player.Character then
		onCharacterAdded(player, player.Character)
	end
end

local function resetScores()
	for _, player in Players:GetPlayers() do
		local kills = getStat(player, "Kills")
		local deaths = getStat(player, "Deaths")
		if kills then
			kills.Value = 0
		end
		if deaths then
			deaths.Value = 0
		end
	end
end

local function findWinner(): string
	local best: Player? = nil
	local bestKills = -1
	local tie = false
	for _, player in Players:GetPlayers() do
		local kills = getStat(player, "Kills")
		local value = if kills then kills.Value else 0
		if value > bestKills then
			best, bestKills, tie = player, value, false
		elseif value == bestKills then
			tie = true
		end
	end
	if not best then
		return "Round over!"
	elseif tie then
		return "It's a tie! Everyone gets dessert."
	else
		return best.Name .. " wins with " .. bestKills .. " kills!"
	end
end

local function runRound()
	-- Intermission
	for t = GameConfig.IntermissionLength, 1, -1 do
		setState("Intermission", t, "Next round starting soon")
		task.wait(1)
	end

	-- Start: clear scores and put everyone back on a spawn pad
	resetScores()
	someoneWon = false
	playing = true
	for _, player in Players:GetPlayers() do
		task.spawn(function()
			player:LoadCharacter()
		end)
	end

	for t = GameConfig.RoundLength, 0, -1 do
		setState("Playing", t, "")
		if someoneWon then
			break
		end
		task.wait(1)
	end
	playing = false

	setState("RoundOver", GameConfig.RoundOverLength, findWinner())
	task.wait(GameConfig.RoundOverLength)
end

function RoundService.init(remoteFolder: Folder)
	remotes = remoteFolder
	Players.RespawnTime = GameConfig.RespawnTime

	Players.PlayerAdded:Connect(onPlayerAdded)
	for _, player in Players:GetPlayers() do
		onPlayerAdded(player)
	end

	setState("Intermission", GameConfig.IntermissionLength, "")
	task.spawn(function()
		while true do
			runRound()
		end
	end)
end

return RoundService
