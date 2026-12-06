-- RoundService: runs the game loop and keeps score.
--
--   Lobby (vote for a map) -> Match on that map -> Winner banner -> Lobby ...
--
-- Info for players' screens is stored as attributes on ReplicatedStorage:
--   RoundState  "Intermission", "Playing" or "RoundOver"
--   TimeLeft    seconds left in the current phase
--   Message     text for the big banner (like who won)
--   MapName     the map being played (or the one winning the vote)

local Debris = game:GetService("Debris")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameConfig = require(ReplicatedStorage.Shared.GameConfig)
local WeaponConfig = require(ReplicatedStorage.Shared.WeaponConfig)
local Maps = require(script.Parent.Maps)
local Lobby = require(script.Parent.Lobby)
local Pickups = require(script.Parent.Pickups)

local RoundService = {}

local remotes: any -- the RemoteEvents folder made in Main
local weaponTemplates: Folder
local votePads: { Lobby.VotePad } = {}

local matchActive = false
local someoneWon = false
local currentSpawns: { Vector3 } = {}
local lastMapName: string? = nil

local DEFAULT_LIGHTING = {
	ClockTime = 13,
	Brightness = 2,
	Ambient = Color3.fromRGB(110, 105, 100),
	OutdoorAmbient = Color3.fromRGB(140, 135, 130),
}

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

-- Choose the spawn point that is farthest from everyone who is alive
local function pickSpawn(forPlayer: Player): Vector3
	local best, bestScore = currentSpawns[1], -math.huge
	for _, spot in currentSpawns do
		local nearest = 1000
		for _, other in Players:GetPlayers() do
			local character = other.Character
			local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
			local humanoid = character and character:FindFirstChildOfClass("Humanoid")
			if other ~= forPlayer and root and humanoid and humanoid.Health > 0 then
				nearest = math.min(nearest, (root.Position - spot).Magnitude)
			end
		end
		local score = nearest + math.random() * 15 -- a bit of randomness
		if score > bestScore then
			best, bestScore = spot, score
		end
	end
	return best
end

local function giveWeapons(player: Player)
	local backpack = player:WaitForChild("Backpack")
	for _, name in WeaponConfig.Order do
		local template = weaponTemplates:FindFirstChild(name)
		if template then
			template:Clone().Parent = backpack
		end
	end
end

local function onCharacterAdded(player: Player, character: Model)
	local humanoid = character:WaitForChild("Humanoid") :: Humanoid
	humanoid.MaxHealth = GameConfig.MaxHealth
	humanoid.Health = GameConfig.MaxHealth
	humanoid.WalkSpeed = GameConfig.Movement.WalkSpeed
	humanoid.UseJumpPower = true
	humanoid.JumpPower = GameConfig.Movement.JumpPower

	humanoid.Died:Connect(function()
		local weapon = humanoid:GetAttribute("LastWeapon")
		local attackerId = humanoid:GetAttribute("LastAttackerId")
		local hitTime = humanoid:GetAttribute("LastHitTime")
		local killer: Player? = nil
		if attackerId and hitTime and os.clock() - hitTime < 10 then
			killer = Players:GetPlayerByUserId(attackerId)
		end

		if matchActive then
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

	-- During a match, move new characters from the lobby into the arena
	if matchActive and #currentSpawns > 0 then
		character:WaitForChild("HumanoidRootPart")
		task.wait() -- let Roblox finish placing the character first
		if not matchActive or character.Parent == nil then
			return
		end
		local spot = pickSpawn(player)
		local position = spot + Vector3.new(0, 3.5, 0)
		character:PivotTo(CFrame.lookAt(position, Vector3.new(0, position.Y, 0)))
		giveWeapons(player)

		local shield = Instance.new("ForceField")
		shield.Parent = character
		Debris:AddItem(shield, GameConfig.SpawnShieldTime)
	end
end

local function onPlayerAdded(player: Player)
	setupLeaderstats(player)
	player.CharacterAdded:Connect(function(character)
		onCharacterAdded(player, character)
	end)
	if player.Character then
		task.spawn(onCharacterAdded, player, player.Character)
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
		return "Match over!"
	elseif tie then
		return "It's a tie! Everyone gets dessert."
	else
		return best.Name .. " wins with " .. bestKills .. " kills!"
	end
end

local function respawnEveryone()
	for _, player in Players:GetPlayers() do
		task.spawn(function()
			player:LoadCharacter()
		end)
	end
end

-- Count who is standing on each vote pad. Returns votes per map name.
local function countVotes(): { [string]: number }
	local votes = {}
	for _, info in votePads do
		votes[info.MapName] = 0
	end
	for _, player in Players:GetPlayers() do
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if root then
			for _, info in votePads do
				local offset = root.Position - info.Pad.Position
				if math.abs(offset.X) <= info.Pad.Size.X / 2 and math.abs(offset.Z) <= info.Pad.Size.Z / 2 and offset.Y > -1 and offset.Y < 8 then
					votes[info.MapName] += 1
				end
			end
		end
	end
	for _, info in votePads do
		local count = votes[info.MapName]
		info.Label.Text = info.MapName .. "\n" .. count .. (if count == 1 then " vote" else " votes")
	end
	return votes
end

local function chooseMap(votes: { [string]: number })
	local bestCount = 0
	local choices = {}
	for _, map in Maps do
		local count = votes[map.Name] or 0
		if count > bestCount then
			bestCount = count
			choices = { map }
		elseif count == bestCount and count > 0 then
			table.insert(choices, map)
		end
	end
	if #choices == 0 then
		-- Nobody voted: pick a random map, trying not to repeat the last one
		for _, map in Maps do
			if map.Name ~= lastMapName or #Maps == 1 then
				table.insert(choices, map)
			end
		end
	end
	return choices[math.random(1, #choices)]
end

local function loadMap(map)
	local old = workspace:FindFirstChild("Arena")
	if old then
		old:Destroy()
	end
	local folder = Instance.new("Folder")
	folder.Name = "Arena"
	folder.Parent = workspace

	local info = map.build(folder)
	currentSpawns = info.Spawns or {}
	Pickups.setup(folder, info.Pickups or {})

	for key, value in DEFAULT_LIGHTING do
		(Lighting :: any)[key] = value
	end
	for key, value in map.Lighting or {} do
		(Lighting :: any)[key] = value
	end
	lastMapName = map.Name
end

-- Which map is winning right now (for the screen). Nobody voted = "Random".
local function chooseMapPreview(votes: { [string]: number }): string
	local bestName, bestCount = "Random", 0
	for _, map in Maps do
		local count = votes[map.Name] or 0
		if count > bestCount then
			bestName, bestCount = map.Name, count
		end
	end
	return bestName
end

local function runRound()
	-- Lobby: vote for the next map
	local votes = {}
	for t = GameConfig.IntermissionLength, 1, -1 do
		votes = countVotes()
		local leading = chooseMapPreview(votes)
		ReplicatedStorage:SetAttribute("MapName", leading)
		setState("Intermission", t, "")
		task.wait(1)
	end
	votes = countVotes()
	local map = chooseMap(votes)
	ReplicatedStorage:SetAttribute("MapName", map.Name)
	loadMap(map)

	-- Start the match: clear scores and send everyone into the arena
	resetScores()
	someoneWon = false
	matchActive = true
	respawnEveryone()

	for t = GameConfig.RoundLength, 0, -1 do
		setState("Playing", t, "")
		if someoneWon then
			break
		end
		task.wait(1)
	end
	matchActive = false

	setState("RoundOver", GameConfig.RoundOverLength, findWinner())
	task.wait(GameConfig.RoundOverLength)

	-- Back to the lobby
	respawnEveryone()
end

function RoundService.init(remoteFolder: Folder, templates: Folder)
	remotes = remoteFolder
	weaponTemplates = templates
	Players.RespawnTime = GameConfig.RespawnTime

	local mapNames = {}
	for _, map in Maps do
		table.insert(mapNames, map.Name)
	end
	votePads = Lobby.build(mapNames)

	Players.PlayerAdded:Connect(onPlayerAdded)
	for _, player in Players:GetPlayers() do
		onPlayerAdded(player)
	end
	-- Anyone who spawned before the lobby existed starts again in the lobby
	respawnEveryone()

	setState("Intermission", GameConfig.IntermissionLength, "")
	task.spawn(function()
		while true do
			runRound()
		end
	end)
end

return RoundService
