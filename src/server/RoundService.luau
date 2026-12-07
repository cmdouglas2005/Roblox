-- RoundService: runs the game loop and keeps score.
--
--   Lobby (vote for the map) -> Match -> Winner banner -> Lobby ...
--
-- Each match's mode (Free-for-All or Team Deathmatch) is picked at random.
--
-- Info for players' screens is stored as attributes on ReplicatedStorage:
--   RoundState   "Intermission", "Playing" or "RoundOver"
--   TimeLeft     seconds left in the current phase
--   Message      text for the big banner (like who won)
--   MapName      the map being played (or winning the vote)
--   ModeName     the game mode being played ("Random" in the lobby)
--   VoteOptions  JSON list of maps to vote for
--   VoteCounts   JSON vote counts
--   Scoreboard   JSON list of everyone's kills and deaths (players and bots)
--   TeamScores   JSON team kills in team modes, like {"Ketchup": 12, "Mustard": 9}
--
-- A player who gets eaten can go back to the lobby (to change their loadout
-- or shop) and jump back into the match from there. While they're there,
-- their player attribute "InLobby" is true.

local Debris = game:GetService("Debris")
local HttpService = game:GetService("HttpService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Teams = game:GetService("Teams")

local GameConfig = require(ReplicatedStorage.Shared.GameConfig)
local WeaponConfig = require(ReplicatedStorage.Shared.WeaponConfig)
local Maps = require(script.Parent.Maps)
local MapKit = require(script.Parent.Maps.MapKit)
local Lobby = require(script.Parent.Lobby)
local Pickups = require(script.Parent.Pickups)
local DataService = require(script.Parent.DataService)
local WeaponFactory = require(script.Parent.WeaponFactory)
local CombatService = require(script.Parent.CombatService)
local Graphics = require(script.Parent.Graphics)

local RoundService = {}

local remotes: any -- the RemoteEvents folder made in Main
local BotService -- set in init (BotService also needs RoundService)

local matchActive = false
local someoneWon = false
local currentSpawns: { Vector3 } = {}
local lastMapName: string? = nil

-- Scores for this match, by name: { Kills, Deaths, IsBot }
local scores: { [string]: { Kills: number, Deaths: number, IsBot: boolean } } = {}
-- Votes by player (one map vote each)
local votes: { [Player]: { Map: string? } } = {}

-- The mode being played, and in team modes who is on which team (players
-- and bots, by name) and each team's kills
local currentMode = GameConfig.Modes[1]
local teamOfName: { [string]: string } = {}
local teamScores: { [string]: number } = {}

local function teamMode(): boolean
	return currentMode.Teams == true
end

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

-- "leaderstats" is a special folder: Roblox shows it in the player list.
local function setupLeaderstats(player: Player)
	local leaderstats = Instance.new("Folder")
	leaderstats.Name = "leaderstats"
	for _, name in { "Kills", "Deaths", GameConfig.CurrencyName } do
		local value = Instance.new("IntValue")
		value.Name = name
		value.Parent = leaderstats
	end
	leaderstats.Parent = player
end

local function publishScoreboard()
	local list = {}
	for name, score in scores do
		table.insert(list, { Name = name, Kills = score.Kills, Deaths = score.Deaths, Bot = score.IsBot, Team = teamOfName[name] })
	end
	table.sort(list, function(a, b)
		if a.Kills ~= b.Kills then
			return a.Kills > b.Kills
		end
		return a.Deaths < b.Deaths
	end)
	ReplicatedStorage:SetAttribute("Scoreboard", HttpService:JSONEncode(list))
end

local function publishTeamScores()
	ReplicatedStorage:SetAttribute("TeamScores", if teamMode() then HttpService:JSONEncode(teamScores) else nil)
end

---------------------------------------------------------------- Teams

-- Make (or remove) the Roblox teams, which also show in the player list
local function setupTeams(on: boolean)
	for _, info in GameConfig.Teams do
		local team = Teams:FindFirstChild(info.Name)
		if on and not team then
			local newTeam = Instance.new("Team")
			newTeam.Name = info.Name
			newTeam.TeamColor = BrickColor.new(info.BrickColor)
			newTeam.AutoAssignable = false
			newTeam.Parent = Teams
		elseif not on and team then
			team:Destroy()
		end
	end
	if not on then
		for _, player in Players:GetPlayers() do
			player.Team = nil
			player.Neutral = true
		end
	end
end

-- Put someone (a player or a bot, by name) on the team with fewer people.
-- Returns their team's name, or nil when it isn't a team match.
function RoundService.pickTeam(name: string): string?
	if not teamMode() then
		return nil
	end
	if teamOfName[name] then
		return teamOfName[name]
	end
	local counts: { [string]: number } = {}
	for _, info in GameConfig.Teams do
		counts[info.Name] = 0
	end
	for _, team in teamOfName do
		if counts[team] then
			counts[team] += 1
		end
	end
	local best, bestCount = GameConfig.Teams[1].Name, math.huge
	for _, info in GameConfig.Teams do
		local count = counts[info.Name]
		if count < bestCount or (count == bestCount and math.random() < 0.5) then
			best, bestCount = info.Name, count
		end
	end
	teamOfName[name] = best
	return best
end

local function assignTeam(player: Player)
	local teamName = RoundService.pickTeam(player.Name)
	local team = if teamName then Teams:FindFirstChild(teamName) else nil
	if team and team:IsA("Team") then
		player.Neutral = false
		player.Team = team
	end
end

local function scoreFor(name: string, isBot: boolean)
	if not scores[name] then
		scores[name] = { Kills = 0, Deaths = 0, IsBot = isBot }
	end
	return scores[name]
end

-- Called when anyone (player or bot) dies
function RoundService.onDeath(victimName: string, humanoid: Humanoid, victimIsBot: boolean)
	local weapon = humanoid:GetAttribute("LastWeapon")
	local attackerName = humanoid:GetAttribute("LastAttacker")
	local hitTime = humanoid:GetAttribute("LastHitTime")
	local killerName: string? = nil
	if attackerName and hitTime and os.clock() - hitTime < 10 and attackerName ~= victimName then
		killerName = attackerName
	end

	if matchActive then
		scoreFor(victimName, victimIsBot).Deaths += 1
		local victimPlayer = Players:FindFirstChild(victimName)
		if victimPlayer and victimPlayer:IsA("Player") then
			local deaths = getStat(victimPlayer, "Deaths")
			if deaths then
				deaths.Value += 1
			end
		end
		if killerName then
			local killerPlayer = Players:FindFirstChild(killerName)
			local isPlayer = killerPlayer ~= nil and killerPlayer:IsA("Player")
			local score = scoreFor(killerName, not isPlayer)
			score.Kills += 1
			if isPlayer then
				local kills = getStat(killerPlayer :: Player, "Kills")
				if kills then
					kills.Value += 1
				end
				DataService.addCoins(killerPlayer :: Player, GameConfig.KillReward)
			end
			local killerTeam = teamOfName[killerName]
			if teamMode() then
				if killerTeam then
					teamScores[killerTeam] = (teamScores[killerTeam] or 0) + 1
					if teamScores[killerTeam] >= GameConfig.TeamKillsToWin then
						someoneWon = true
					end
					publishTeamScores()
				end
			elseif score.Kills >= GameConfig.KillsToWin then
				someoneWon = true
			end
		end
		publishScoreboard()
	end

	remotes.KillFeed:FireAllClients(killerName, victimName, weapon)
end

function RoundService.isMatchActive(): boolean
	return matchActive
end

-- Choose the spawn point that is farthest from everyone who is alive
function RoundService.pickSpawn(forModel: Model?): CFrame
	local best, bestScore = currentSpawns[1] or Lobby.Origin, -math.huge
	local targets = CombatService.allTargets()
	-- In team modes, only enemies count (spawning near a teammate is fine)
	local myTeam = if forModel and teamMode() then CombatService.teamOf(forModel) else nil
	for _, spot in currentSpawns do
		local nearest = 1000
		for _, target in targets do
			local root = target:FindFirstChild("HumanoidRootPart") :: BasePart?
			local humanoid = target:FindFirstChildOfClass("Humanoid")
			local friendly = myTeam ~= nil and CombatService.teamOf(target) == myTeam
			if target ~= forModel and not friendly and root and humanoid and humanoid.Health > 0 then
				nearest = math.min(nearest, (root.Position - spot).Magnitude)
			end
		end
		local score = nearest + math.random() * 15 -- a bit of randomness
		if score > bestScore then
			best, bestScore = spot, score
		end
	end
	local position = best + Vector3.new(0, 3.5, 0)
	return CFrame.lookAt(position, Vector3.new(0, position.Y, 0))
end

-- Primary, Secondary and Melee go in the hotbar (keys 1-3), and you start
-- with the Primary in your hands. The throwable isn't in the hotbar: you
-- carry a few and throw them with G.
local function giveLoadout(player: Player, character: Model)
	local backpack = player:WaitForChild("Backpack")
	local primary: Tool? = nil
	CombatService.giveThrowables(character, nil)
	for _, item in DataService.getLoadout(player) do
		local weapon = WeaponConfig.Weapons[item.Name]
		if weapon.Slot == "Throwable" then
			CombatService.giveThrowables(character, item.Name)
		elseif table.find(WeaponConfig.HotbarSlots, weapon.Slot) then
			local tool = WeaponFactory.build(item.Name, item.Rarity)
			if tool then
				tool.Parent = backpack
				if weapon.Slot == "Primary" then
					primary = tool
				end
			end
		end
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if primary and humanoid and humanoid.Health > 0 then
		humanoid:EquipTool(primary)
	end
end

local function onCharacterAdded(player: Player, character: Model)
	local humanoid = character:WaitForChild("Humanoid") :: Humanoid
	local rootPart = character:WaitForChild("HumanoidRootPart", 5)
	if rootPart and rootPart:IsA("BasePart") then
		-- The invisible box around the body shouldn't count as a hit. Only the
		-- visible body does (matters when someone crouches or lies down).
		rootPart.CanQuery = false
	end
	humanoid.MaxHealth = GameConfig.MaxHealth
	humanoid.Health = GameConfig.MaxHealth
	humanoid.WalkSpeed = GameConfig.Movement.WalkSpeed
	humanoid.UseJumpPower = true
	humanoid.JumpPower = GameConfig.Movement.JumpPower

	humanoid.Died:Connect(function()
		RoundService.onDeath(player.Name, humanoid, false)
	end)

	-- During a match, move new characters from the lobby into the arena
	-- (unless they chose to go back to the lobby)
	if matchActive and #currentSpawns > 0 and not player:GetAttribute("InLobby") then
		character:WaitForChild("HumanoidRootPart")
		task.wait() -- let Roblox finish placing the character first
		if not matchActive or character.Parent == nil then
			return
		end
		if teamMode() and not player.Team then
			assignTeam(player) -- joined in the middle of a team match
		end
		character:PivotTo(RoundService.pickSpawn(character))
		giveLoadout(player, character)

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
	table.clear(scores)
	for _, player in Players:GetPlayers() do
		local kills = getStat(player, "Kills")
		local deaths = getStat(player, "Deaths")
		if kills then
			kills.Value = 0
		end
		if deaths then
			deaths.Value = 0
		end
		scoreFor(player.Name, false)
	end
	publishScoreboard()
end

-- Team matches: the banner text and the winning team (nil on a tie)
local function findTeamWinner(): (string, string?)
	local first, second = GameConfig.Teams[1].Name, GameConfig.Teams[2].Name
	local a, b = teamScores[first] or 0, teamScores[second] or 0
	if a == b then
		return string.format("It's a tie, %d to %d! Everyone gets dessert.", a, b), nil
	end
	local winner = if a > b then first else second
	return string.format("Team %s wins, %d to %d!", winner, math.max(a, b), math.min(a, b)), winner
end

-- Returns the banner text and the winning player (if a real player won)
local function findWinner(): (string, Player?)
	local bestName: string? = nil
	local bestKills = -1
	local tie = false
	for name, score in scores do
		if score.Kills > bestKills then
			bestName, bestKills, tie = name, score.Kills, false
		elseif score.Kills == bestKills then
			tie = true
		end
	end
	if not bestName then
		return "Match over!", nil
	elseif tie then
		return "It's a tie! Everyone gets dessert.", nil
	end
	local player = Players:FindFirstChild(bestName)
	return bestName .. " wins with " .. bestKills .. " kills!", if player and player:IsA("Player") then player else nil
end

local function respawnEveryone()
	for _, player in Players:GetPlayers() do
		player:SetAttribute("InLobby", nil)
		task.spawn(function()
			player:LoadCharacterAsync()
		end)
	end
end

---------------------------------------------------------------- Voting

local function publishVoteOptions()
	local options = { Maps = {} }
	for _, map in Maps do
		table.insert(options.Maps, { Name = map.Name, Description = map.Description or "" })
	end
	ReplicatedStorage:SetAttribute("VoteOptions", HttpService:JSONEncode(options))
end

-- Everyone has one vote: voting again moves it
local function countVotes(): { [string]: number }
	local mapCounts = {}
	for _, map in Maps do
		mapCounts[map.Name] = 0
	end
	for player, vote in votes do
		if player.Parent and vote.Map and mapCounts[vote.Map] then
			mapCounts[vote.Map] += 1
		end
	end
	ReplicatedStorage:SetAttribute("VoteCounts", HttpService:JSONEncode({ Maps = mapCounts }))
	return mapCounts
end

-- Pick the option with the most votes; ties are random. Nobody voted = random.
local function pickWinner(counts: { [string]: number }, avoid: string?): string?
	local best, choices = 0, {}
	for name, count in counts do
		if count > best then
			best, choices = count, { name }
		elseif count == best and count > 0 then
			table.insert(choices, name)
		end
	end
	if #choices == 0 then
		for name in counts do
			if name ~= avoid then
				table.insert(choices, name)
			end
		end
		if #choices == 0 then
			for name in counts do
				table.insert(choices, name)
			end
		end
	end
	if #choices == 0 then
		return nil
	end
	return choices[math.random(1, #choices)]
end

local function leading(counts: { [string]: number }): string
	local bestName, bestCount = "Random", 0
	for name, count in counts do
		if count > bestCount then
			bestName, bestCount = name, count
		end
	end
	return bestName
end

---------------------------------------------------------------- Maps

local function loadMap(map)
	CombatService.clearTraps()
	local old = workspace:FindFirstChild("Arena")
	if old then
		old:Destroy()
	end
	local folder = Instance.new("Folder")
	folder.Name = "Arena"
	folder.Parent = workspace

	local info = map.build(folder)
	MapKit.addExtras(folder, map.Name) -- models made in Studio for this map
	currentSpawns = info.Spawns or {}
	Pickups.setup(folder, info.Pickups or {})
	Graphics.applyLighting(map.Lighting)
	lastMapName = map.Name
end

local function mapByName(name: string?)
	for _, map in Maps do
		if map.Name == name then
			return map
		end
	end
	return Maps[math.random(1, #Maps)]
end

---------------------------------------------------------------- Main loop

local function runRound()
	-- Lobby: vote for the next map and mode
	table.clear(votes)
	Graphics.applyLighting(nil)
	ReplicatedStorage:SetAttribute("ModeName", "Random")
	for t = GameConfig.IntermissionLength, 1, -1 do
		ReplicatedStorage:SetAttribute("MapName", leading(countVotes()))
		setState("Intermission", t, "")
		task.wait(1)
	end
	local map = mapByName(pickWinner(countVotes(), lastMapName))
	currentMode = GameConfig.Modes[math.random(1, #GameConfig.Modes)]
	ReplicatedStorage:SetAttribute("MapName", map.Name)
	ReplicatedStorage:SetAttribute("ModeName", currentMode.Name)
	loadMap(map)

	-- Teams: everyone (shuffled) goes on the smaller team, bots fill in after
	table.clear(teamOfName)
	table.clear(teamScores)
	setupTeams(teamMode())
	if teamMode() then
		for _, info in GameConfig.Teams do
			teamScores[info.Name] = 0
		end
		local everyone = Players:GetPlayers()
		for i = #everyone, 2, -1 do
			local j = math.random(1, i)
			everyone[i], everyone[j] = everyone[j], everyone[i]
		end
		for _, player in everyone do
			assignTeam(player)
		end
	end
	publishTeamScores()

	-- Start the match: clear scores and send everyone into the arena
	resetScores()
	someoneWon = false
	matchActive = true
	respawnEveryone()
	BotService.fill(math.max(0, (map.Fighters or GameConfig.FillWithBotsTo) - #Players:GetPlayers()))

	for t = GameConfig.RoundLength, 0, -1 do
		setState("Playing", t, "")
		if someoneWon then
			break
		end
		task.wait(1)
	end
	matchActive = false

	-- Rewards
	local message, winner
	if teamMode() then
		local winningTeam
		message, winningTeam = findTeamWinner()
		for _, player in Players:GetPlayers() do
			if winningTeam and teamOfName[player.Name] == winningTeam then
				DataService.addCoins(player, GameConfig.WinReward)
			end
		end
	else
		message, winner = findWinner()
		if winner then
			DataService.addCoins(winner, GameConfig.WinReward)
		end
	end
	for _, player in Players:GetPlayers() do
		DataService.addCoins(player, GameConfig.PlayReward)
	end
	setState("RoundOver", GameConfig.RoundOverLength, message)
	task.wait(GameConfig.RoundOverLength)

	-- Back to the lobby (teams end with the match)
	BotService.removeAll()
	CombatService.clearTraps()
	setupTeams(false)
	table.clear(teamOfName)
	ReplicatedStorage:SetAttribute("TeamScores", nil)
	respawnEveryone()
end

function RoundService.init(remoteFolder: Folder, botService)
	remotes = remoteFolder
	BotService = botService
	Players.RespawnTime = GameConfig.RespawnTime

	Lobby.build()
	publishVoteOptions()

	remotes.CastVote.OnServerEvent:Connect(function(player: Player, kind: any, name: any)
		if typeof(kind) ~= "string" or typeof(name) ~= "string" then
			return
		end
		if ReplicatedStorage:GetAttribute("RoundState") ~= "Intermission" then
			return
		end
		if kind == "Map" then
			votes[player] = { Map = name } -- one vote each: a new vote replaces the old one
		end
		countVotes()
	end)
	Players.PlayerRemoving:Connect(function(player)
		votes[player] = nil
		teamOfName[player.Name] = nil
	end)

	-- Eaten? Go back to the lobby right away instead of respawning in the match
	remotes.GoToLobby.OnServerEvent:Connect(function(player: Player)
		if not matchActive or player:GetAttribute("InLobby") then
			return
		end
		local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if humanoid and humanoid.Health > 0 then
			return -- only once you've been eaten
		end
		player:SetAttribute("InLobby", true)
		player:LoadCharacterAsync()
	end)
	-- In the lobby during a match: jump back in
	remotes.Deploy.OnServerEvent:Connect(function(player: Player)
		if not matchActive or not player:GetAttribute("InLobby") then
			return
		end
		player:SetAttribute("InLobby", nil)
		player:LoadCharacterAsync()
	end)

	Players.PlayerAdded:Connect(onPlayerAdded)
	for _, player in Players:GetPlayers() do
		onPlayerAdded(player)
	end
	-- Anyone who spawned before the lobby existed starts again in the lobby
	respawnEveryone()

	setState("Intermission", GameConfig.IntermissionLength, "")
	task.spawn(function()
		while true do
			local ok, err = pcall(runRound)
			if not ok then
				warn("Round loop error: " .. tostring(err))
				matchActive = false
				task.wait(2)
			end
		end
	end)
end

return RoundService
