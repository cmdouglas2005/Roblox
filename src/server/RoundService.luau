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
--   Scoreboard   JSON list of everyone's kills, deaths and assists (players and bots)
--   TeamScores   JSON team kills in team modes, like {"Ketchup": 12, "Mustard": 9}
--
-- A player who gets eaten can go back to the lobby (to change their loadout
-- or shop) and jump back into the match from there. While they're there,
-- their player attribute "InLobby" is true.
--
-- Only players who keep the vote menu open are "ready" and get sent into
-- the next match. Anyone who closed it stays in the lobby (shopping,
-- practicing) and can join the match with PLAY. If nobody is ready when the
-- countdown ends, the lobby waits for someone.
--
-- Assists: hurt someone for over 25% of their health (GameConfig.AssistDamage)
-- shortly before someone else finishes them and you get an assist and 25%
-- of the kill coins (GameConfig.AssistShare).

local Debris = game:GetService("Debris")
local HttpService = game:GetService("HttpService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Teams = game:GetService("Teams")

local GameConfig = require(ReplicatedStorage.Shared.GameConfig)
local WeaponConfig = require(ReplicatedStorage.Shared.WeaponConfig)
local Perks = require(ReplicatedStorage.Shared.Perks)
local Levels = require(ReplicatedStorage.Shared.Levels)
local Medals = require(ReplicatedStorage.Shared.Medals)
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
local playedThisMatch: { [Player]: boolean } = {} -- players who went into the match (they get match XP)
local someoneWon = false
local currentSpawns: { Vector3 } = {}
local lastMapName: string? = nil

-- Scores for this match, by name: { Kills, Deaths, Assists, IsBot }
local scores: { [string]: { Kills: number, Deaths: number, Assists: number, IsBot: boolean } } = {}
-- Votes by player (one map vote each)
local votes: { [Player]: { Map: string? } } = {}
-- Players who closed the vote menu: they stay in the lobby when the match starts
local notReady: { [Player]: boolean } = {}

-- The mode being played, and in team modes who is on which team (players
-- and bots, by name) and each team's kills
local currentMode = GameConfig.Modes[1]
local teamOfName: { [string]: string } = {}
local teamScores: { [string]: number } = {}

-- Medals (shared/Medals.luau): kill streaks (kills since you were last
-- eaten), quick kills in a row, who ate whom last (for revenge), and
-- whether anyone has made the first kill of the match yet
local streaks: { [string]: number } = {}
local multiKills: { [string]: { Count: number, At: number } } = {}
local lastKilledBy: { [string]: string } = {}
local firstKillDone = false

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
		local entry = { Name = name, Kills = score.Kills, Deaths = score.Deaths, Assists = score.Assists, Bot = score.IsBot, Team = teamOfName[name] }
		if score.IsBot and BotService then
			-- Players' levels and pings are player attributes (Level, PingMs);
			-- bots have made-up ones so they look like everyone else
			entry.Level, entry.Ping = BotService.profileOf(name)
		end
		table.insert(list, entry)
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
		scores[name] = { Kills = 0, Deaths = 0, Assists = 0, IsBot = isBot }
	end
	return scores[name]
end

-- Kill streaks: players see theirs on the killstreak meter (attribute Streak)
local function setStreak(name: string, value: number)
	streaks[name] = value
	local player = Players:FindFirstChild(name)
	if player and player:IsA("Player") then
		player:SetAttribute("Streak", value)
	end
end

-- Who has the most kills (nil if nobody has enough yet, or it's a tie)
local function leaderName(): string?
	local bestName: string? = nil
	local bestKills = Medals.LeaderMinKills - 1
	local tie = false
	for name, score in scores do
		if score.Kills > bestKills then
			bestName, bestKills, tie = name, score.Kills, false
		elseif score.Kills == bestKills then
			tie = true
		end
	end
	return if tie then nil else bestName
end

-- Which medals a kill earns (see shared/Medals.luau)
local function earnMedals(killerName: string, victimName: string, humanoid: Humanoid, weaponName: string?, victimStreak: number, wasLeader: boolean, wonMatch: boolean): { string }
	local earned = { "WellDone" }
	local weapon = if weaponName then WeaponConfig.Weapons[weaponName] else nil
	if humanoid:GetAttribute("LastHeadshot") == true then
		table.insert(earned, "ExtraCrispy")
	end
	if weapon and weapon.Slot == "Melee" then
		table.insert(earned, "Tenderized")
	end
	-- Far away (shots only, not grenades, traps or melee)
	local killer = CombatService.findFighter(killerName)
	local killerRoot = killer and killer:FindFirstChild("HumanoidRootPart")
	local victimRoot = humanoid.Parent and humanoid.Parent:FindFirstChild("HumanoidRootPart")
	if weapon and weapon.Slot ~= "Melee" and weapon.Slot ~= "Throwable" and killerRoot and victimRoot
		and killerRoot:IsA("BasePart") and victimRoot:IsA("BasePart")
		and (killerRoot.Position - victimRoot.Position).Magnitude >= Medals.LongRange then
		table.insert(earned, "SpecialDelivery")
	end
	-- Quick kills in a row
	local now = os.clock()
	local multi = multiKills[killerName]
	if multi and now - multi.At <= Medals.MultiKillWindow then
		multi.Count += 1
	else
		multi = { Count = 1, At = now }
		multiKills[killerName] = multi
	end
	multi.At = now
	local multiMedal = Medals.forMultiKill(multi.Count)
	if multiMedal then
		table.insert(earned, multiMedal)
	end
	if not firstKillDone then
		firstKillDone = true
		table.insert(earned, "OrderUp")
	end
	if lastKilledBy[killerName] == victimName then
		lastKilledBy[killerName] = nil -- paid back
		table.insert(earned, "ServedCold")
	end
	if wasLeader then
		table.insert(earned, "HeadChef")
	end
	if victimStreak >= Medals.ShutdownStreak then
		table.insert(earned, "KitchenClosed")
	end
	local streak = (streaks[killerName] or 0) + 1
	setStreak(killerName, streak)
	local streakMedal = Medals.forStreak(streak)
	if streakMedal then
		table.insert(earned, streakMedal)
	end
	if wonMatch then
		table.insert(earned, "ClosingTime")
	end
	Medals.sort(earned)
	return earned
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
		-- Getting eaten ends your streak
		local victimStreak = streaks[victimName] or 0
		setStreak(victimName, 0)
		multiKills[victimName] = nil
		if killerName then
			local killerPlayer = Players:FindFirstChild(killerName)
			local isPlayer = killerPlayer ~= nil and killerPlayer:IsA("Player")
			local wasLeader = leaderName() == victimName -- before this kill counts
			local wonBefore = someoneWon
			local score = scoreFor(killerName, not isPlayer)
			score.Kills += 1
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
			local medals = earnMedals(killerName, victimName, humanoid, weapon, victimStreak, wasLeader, someoneWon and not wonBefore)
			lastKilledBy[victimName] = killerName
			if isPlayer then
				local kills = getStat(killerPlayer :: Player, "Kills")
				if kills then
					kills.Value += 1
				end
				DataService.addCoins(killerPlayer :: Player, GameConfig.KillReward)
				DataService.addXP(killerPlayer :: Player, Levels.XP.Kill + Medals.xpFor(medals), "Kill")
				remotes.Medal:FireClient(killerPlayer, medals)
			end
		end
		-- Assists: everyone else who did enough damage lately
		local needed = humanoid.MaxHealth * GameConfig.AssistDamage
		for helperName, damage in CombatService.recentDamage(humanoid, GameConfig.AssistWindow) do
			if helperName ~= killerName and helperName ~= victimName and damage > needed then
				local helperPlayer = Players:FindFirstChild(helperName)
				local isPlayer = helperPlayer ~= nil and helperPlayer:IsA("Player")
				scoreFor(helperName, not isPlayer).Assists += 1
				if isPlayer then
					local coins = math.max(1, math.floor(GameConfig.KillReward * GameConfig.AssistShare + 0.5))
					DataService.addCoins(helperPlayer :: Player, coins)
					DataService.addXP(helperPlayer :: Player, Levels.XP.Assist, "Assist")
					remotes.Assist:FireClient(helperPlayer, victimName, coins)
				end
			end
		end
		publishScoreboard()
	end

	-- Leftovers perk: health back for the kill
	local killer = if killerName then CombatService.findFighter(killerName) else nil
	local healAmount = killer and killer:GetAttribute("PerkKillHeal")
	local killerHumanoid = killer and killer:FindFirstChildOfClass("Humanoid")
	if typeof(healAmount) == "number" and healAmount > 0 and killerHumanoid and killerHumanoid.Health > 0 then
		killerHumanoid.Health = math.min(killerHumanoid.MaxHealth, killerHumanoid.Health + healAmount)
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
-- with the Primary in your hands. The three abilities (grenades and traps)
-- aren't in the hotbar: they're used with Q, E and X. Perks switch on here too.
local function giveLoadout(player: Player, character: Model)
	local backpack = player:WaitForChild("Backpack")
	local primary: Tool? = nil
	local perks = CombatService.applyPerks(character, DataService.getPerks(player), DataService.getPerkRarities(player))
	CombatService.giveAbilities(character, DataService.getAbilities(player))
	for _, item in DataService.getLoadout(player) do
		local weapon = WeaponConfig.Weapons[item.Name]
		if table.find(WeaponConfig.HotbarSlots, weapon.Slot) then
			local tool = WeaponFactory.build(item.Name, item.Rarity, perks)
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
	-- Perks work in the lobby too (like double jump on the practice boxes)
	CombatService.applyPerks(character, DataService.getPerks(player), DataService.getPerkRarities(player))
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
		playedThisMatch[player] = true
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

-- True if this character is in the lobby room (not out on a map)
local function inLobbyRoom(character: Model): boolean
	local root = character:FindFirstChild("HumanoidRootPart") :: BasePart?
	return root ~= nil and (root.Position - Lobby.Origin).Magnitude < Lobby.Radius
end

local function onPlayerAdded(player: Player)
	setupLeaderstats(player)
	-- Picked new perks in the lobby? They work right away there (in a
	-- match they start from your next spawn)
	for i = 1, Perks.SlotCount do
		player:GetAttributeChangedSignal("Perk_" .. i):Connect(function()
			local character = player.Character
			if character and DataService.inLobby(player) and inLobbyRoom(character) then
				CombatService.applyPerks(character, DataService.getPerks(player), DataService.getPerkRarities(player))
			end
		end)
	end
	player.CharacterAdded:Connect(function(character)
		onCharacterAdded(player, character)
	end)
	if player.Character then
		task.spawn(onCharacterAdded, player, player.Character)
	end
end

local function resetScores()
	table.clear(scores)
	table.clear(playedThisMatch)
	table.clear(streaks)
	table.clear(multiKills)
	table.clear(lastKilledBy)
	firstKillDone = false
	for _, player in Players:GetPlayers() do
		player:SetAttribute("Streak", 0)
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

-- Players who kept the vote menu open (they go into the next match)
local function readyPlayers(): { Player }
	local list = {}
	for _, player in Players:GetPlayers() do
		if not notReady[player] then
			table.insert(list, player)
		end
	end
	return list
end

-- Start of a match: ready players go in. Everyone else stays where they are
-- in the lobby and can join with PLAY.
local function sendReadyPlayersIn()
	for _, player in Players:GetPlayers() do
		if notReady[player] then
			player:SetAttribute("InLobby", true)
		else
			player:SetAttribute("InLobby", nil)
			task.spawn(function()
				player:LoadCharacterAsync()
			end)
		end
	end
end

---------------------------------------------------------------- Voting

-- Each lobby offers only a few maps, picked at random (not all of them).
-- The map just played is left out when there are enough others.
local VOTE_CHOICES = 3
local voteChoices = {}

local function publishVoteOptions()
	local options = { Maps = {} }
	for _, map in voteChoices do
		table.insert(options.Maps, { Name = map.Name, Description = map.Description or "", Image = map.Image })
	end
	ReplicatedStorage:SetAttribute("VoteOptions", HttpService:JSONEncode(options))
end

local function rollVoteChoices(lastPlayed: string?)
	local pool, fallback = {}, {}
	for _, map in Maps do
		table.insert(if map.Name == lastPlayed then fallback else pool, map)
	end
	-- Shuffle, then take the first few (the last-played map only if short)
	for i = #pool, 2, -1 do
		local j = math.random(1, i)
		pool[i], pool[j] = pool[j], pool[i]
	end
	for _, map in fallback do
		table.insert(pool, map)
	end
	table.clear(voteChoices)
	for i = 1, math.min(VOTE_CHOICES, #pool) do
		table.insert(voteChoices, pool[i])
	end
	publishVoteOptions()
end

-- Everyone has one vote: voting again moves it
local function countVotes(): { [string]: number }
	local mapCounts = {}
	for _, map in voteChoices do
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
	-- Lobby: vote for the next map. If nobody is ready (everyone closed the
	-- vote menu) when time runs out, wait for someone, then start soon after.
	table.clear(votes)
	rollVoteChoices(lastMapName) -- 3 new random maps to vote on
	table.clear(notReady) -- the vote menu opens for everyone again
	Graphics.applyLighting(nil)
	ReplicatedStorage:SetAttribute("ModeName", "Random")
	local lobbyTime = GameConfig.IntermissionLength
	local waiting = false
	while true do
		local anyoneReady = #readyPlayers() > 0
		if waiting and anyoneReady then
			waiting = false
			lobbyTime = 3 -- someone wants to play: start in a moment
		end
		if lobbyTime < 1 then
			if anyoneReady then
				break
			end
			waiting = true
		end
		ReplicatedStorage:SetAttribute("MapName", leading(countVotes()))
		setState("Intermission", math.max(lobbyTime, 0), if waiting then "Waiting for players. Press V to play!" else "")
		task.wait(1)
		lobbyTime -= 1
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
		local everyone = readyPlayers() -- the rest get a team if they join later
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
	sendReadyPlayersIn()
	BotService.fill(math.max(0, (map.Fighters or GameConfig.FillWithBotsTo) - #readyPlayers()))

	for t = GameConfig.RoundLength, 0, -1 do
		setState("Playing", t, "")
		if someoneWon then
			break
		end
		task.wait(1)
	end
	matchActive = false

	-- Rewards: coins for everyone, XP for everyone who played
	local message, winner
	local winners: { [Player]: boolean } = {}
	if teamMode() then
		local winningTeam
		message, winningTeam = findTeamWinner()
		for _, player in Players:GetPlayers() do
			if winningTeam and teamOfName[player.Name] == winningTeam then
				DataService.addCoins(player, GameConfig.WinReward)
				winners[player] = true
			end
		end
	else
		message, winner = findWinner()
		if winner then
			DataService.addCoins(winner, GameConfig.WinReward)
			winners[winner] = true
		end
	end
	for _, player in Players:GetPlayers() do
		DataService.addCoins(player, GameConfig.PlayReward)
		if playedThisMatch[player] then
			DataService.addXP(player, Levels.XP.Match + (if winners[player] then Levels.XP.Win else 0), if winners[player] then "Win" else "Match")
		end
	end
	table.clear(playedThisMatch)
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
	rollVoteChoices(nil)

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
	-- The vote menu is open (ready to play) or closed (staying in the lobby)
	remotes.SetReady.OnServerEvent:Connect(function(player: Player, ready: any)
		if typeof(ready) == "boolean" and ReplicatedStorage:GetAttribute("RoundState") == "Intermission" then
			if ready then
				notReady[player] = nil
			else
				notReady[player] = true
			end
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		notReady[player] = nil
		playedThisMatch[player] = nil
		votes[player] = nil
		teamOfName[player.Name] = nil
		streaks[player.Name] = nil
		multiKills[player.Name] = nil
		lastKilledBy[player.Name] = nil
	end)

	-- Everyone's ping, for the scoreboard (Tab). Roblox only knows it in a
	-- live server (in Studio it's 0, and the scoreboard shows a dash).
	task.spawn(function()
		while true do
			for _, player in Players:GetPlayers() do
				local ok, seconds = pcall(function()
					return player:GetNetworkPing()
				end)
				if ok and typeof(seconds) == "number" and seconds > 0 then
					player:SetAttribute("PingMs", math.floor(seconds * 1000 + 0.5))
				end
			end
			task.wait(3)
		end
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
