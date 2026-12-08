-- DataService: each player's coins and which weapons (and tiers) they own.
-- Saved with Roblox DataStores so it's still there next time they play.
--
-- What the client can see:
--   leaderstats.Coins                 how many coins they have
--   player attribute "Rarity_<name>"  the rarity they own of each weapon (0 = not owned).
--                                     Spaces are left out of the name: "Rarity_KetchupBottle"
--   player attribute "Loadout_<slot>" the weapon equipped in each hotbar slot
--   player attribute "Ability_1", "_2", "_3" the abilities on Q, E and X
--   player attribute "Perk_1", "Perk_2" the passive perks picked (see Perks.luau)
--   player attribute "PerkRarity_<name>" each perk's rarity (1 = Common)
--   player attributes "Level", "XP", "XPNeeded" (see Levels.luau)
--   player attribute "Setting_<name>" their settings, like "Setting_Crosshair"
--   player attribute "ActivePreset"   which loadout preset they're using (1 to 5)
--   player attribute "Presets"        JSON: every preset, as a list of
--                                     { Name, Loadout = {slot = weapon}, Abilities, Perks }
--
-- Loadout presets: each player has a few saved loadouts (GameConfig
-- LoadoutPresets). Loadout, Abilities and Perks are always the preset
-- they're using: changing them changes that preset, and switching presets
-- copies the other one in.

local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextService = game:GetService("TextService")

local GameConfig = require(ReplicatedStorage.Shared.GameConfig)
local WeaponConfig = require(ReplicatedStorage.Shared.WeaponConfig)
local Perks = require(ReplicatedStorage.Shared.Perks)
local Crosshairs = require(ReplicatedStorage.Shared.Crosshairs)
local Levels = require(ReplicatedStorage.Shared.Levels)

local DataService = {}
local remotes: any = nil -- the RemoteEvents folder (for level-up popups)
local rng = Random.new()

type PlayerData = {
	Coins: number,
	Tiers: { [string]: number }, -- weapon name -> rarity owned (1 = Common)
	Loadout: { [string]: string }, -- slot -> weapon name (Primary, Secondary, Melee)
	Abilities: { string }, -- the three abilities, on Q, E and X
	Perks: { string }, -- the passive perks picked, one per perk slot
	PerkRarity: { [string]: number }, -- perk name -> rarity (1 = Common, the default)
	Level: number,
	XP: number, -- toward the next level
	Settings: { [string]: string }, -- like Crosshair = "Weapon"
	Presets: { Preset }, -- saved loadouts (see the top of this file)
	ActivePreset: number, -- the one in use
}

-- One saved loadout
type Preset = {
	Name: string,
	Loadout: { [string]: string },
	Abilities: { string },
	Perks: { string },
}

local PRESET_COUNT = GameConfig.LoadoutPresets.Count

local store: DataStore? = nil
local loaded: { [Player]: PlayerData } = {}

local function defaultData(): PlayerData
	local tiers = {}
	for name, weapon in WeaponConfig.Weapons do
		if (weapon.Price or 0) == 0 then
			tiers[name] = 1 -- free weapons are owned from the start
		end
	end
	local settings = {}
	for key, info in Crosshairs.Settings do
		settings[key] = info.Default
	end
	return {
		Coins = 0,
		Tiers = tiers,
		Loadout = table.clone(WeaponConfig.DefaultLoadout),
		Abilities = table.clone(WeaponConfig.DefaultAbilities),
		Perks = table.clone(Perks.Default),
		PerkRarity = {},
		Level = 1,
		XP = 0,
		Settings = settings,
		Presets = {}, -- filled in when they load (copies of their loadout)
		ActivePreset = 1,
	}
end

---------------------------------------------------------------- Cleaning up saved loadouts

-- Saved weapons that still exist, fit the slot and are owned; anything else
-- goes back to the default for that slot
local function cleanLoadout(data: PlayerData, saved: any): { [string]: string }
	local loadout = table.clone(WeaponConfig.DefaultLoadout)
	if type(saved) == "table" then
		for _, slot in WeaponConfig.HotbarSlots do
			local name = saved[slot]
			local weapon = if type(name) == "string" then WeaponConfig.Weapons[name] else nil
			if weapon and weapon.Slot == slot and (data.Tiers[name] or 0) > 0 then
				loadout[slot] = name
			end
		end
	end
	return loadout
end

-- Three different abilities, one per key: saved ones that still exist, then
-- defaults that aren't picked yet
local function cleanAbilities(saved: any): { string }
	local list = if type(saved) == "table" then saved else {}
	local picks: { [number]: string } = {}
	local used: { [string]: boolean } = {}
	for i = 1, #WeaponConfig.AbilityKeys do
		local name = list[i]
		local weapon = if type(name) == "string" then WeaponConfig.Weapons[name] else nil
		if weapon and weapon.Slot == "Throwable" and not used[name] then
			picks[i] = name
			used[name] = true
		end
	end
	for i = 1, #WeaponConfig.AbilityKeys do
		if not picks[i] then
			for _, name in WeaponConfig.DefaultAbilities do
				if not used[name] then
					picks[i] = name
					used[name] = true
					break
				end
			end
		end
	end
	local abilities = {}
	for i = 1, #WeaponConfig.AbilityKeys do
		abilities[i] = picks[i]
	end
	return abilities
end

-- Different perks, one per slot: saved ones that still exist, then a
-- default (or any perk) that isn't picked yet
local function cleanPerks(saved: any): { string }
	local list = if type(saved) == "table" then saved else Perks.Default
	local picked: { [number]: string } = {}
	local used: { [string]: boolean } = {}
	for i = 1, Perks.SlotCount do
		local name = list[i]
		if type(name) == "string" and Perks.List[name] and not used[name] then
			picked[i] = name
			used[name] = true
		end
	end
	local spares = table.clone(Perks.Default)
	for _, name in Perks.sortedNames() do
		table.insert(spares, name)
	end
	for i = 1, Perks.SlotCount do
		if not picked[i] then
			for _, name in spares do
				if not used[name] then
					picked[i] = name
					used[name] = true
					break
				end
			end
		end
	end
	local perks = {}
	for i = 1, Perks.SlotCount do
		perks[i] = picked[i]
	end
	return perks
end

---------------------------------------------------------------- Presets

local function defaultPresetName(index: number): string
	return "Loadout " .. index
end

-- What they're using now, as a preset
local function snapshot(data: PlayerData, name: string): Preset
	return {
		Name = name,
		Loadout = table.clone(data.Loadout),
		Abilities = table.clone(data.Abilities),
		Perks = table.clone(data.Perks),
	}
end

-- Copy what they're using into the preset it came from
local function syncPreset(data: PlayerData)
	local current = data.Presets[data.ActivePreset]
	data.Presets[data.ActivePreset] = snapshot(data, if current then current.Name else defaultPresetName(data.ActivePreset))
end

local function coinsValue(player: Player): IntValue?
	local leaderstats = player:WaitForChild("leaderstats", 10)
	local coins = leaderstats and leaderstats:FindFirstChild(GameConfig.CurrencyName)
	if coins and coins:IsA("IntValue") then
		return coins
	end
	return nil
end

-- Copy the saved data onto the player so their screen can show it
local function publish(player: Player)
	local data = loaded[player]
	if not data then
		return
	end
	local coins = coinsValue(player)
	if coins then
		coins.Value = data.Coins
	end
	for name in WeaponConfig.Weapons do
		player:SetAttribute("Rarity_" .. WeaponConfig.attributeName(name), data.Tiers[name] or 0)
	end
	for _, slot in WeaponConfig.HotbarSlots do
		player:SetAttribute("Loadout_" .. slot, data.Loadout[slot])
	end
	for i = 1, #WeaponConfig.AbilityKeys do
		player:SetAttribute("Ability_" .. i, data.Abilities[i])
	end
	for i = 1, Perks.SlotCount do
		player:SetAttribute("Perk_" .. i, data.Perks[i])
	end
	for name in Perks.List do
		player:SetAttribute(Perks.rarityAttribute(name), data.PerkRarity[name] or 1)
	end
	for key, value in data.Settings do
		player:SetAttribute("Setting_" .. key, value)
	end
	player:SetAttribute("Level", data.Level)
	player:SetAttribute("XP", data.XP)
	player:SetAttribute("XPNeeded", Levels.xpToNext(data.Level))
	syncPreset(data)
	player:SetAttribute("ActivePreset", data.ActivePreset)
	player:SetAttribute("Presets", HttpService:JSONEncode(data.Presets))
end

local function save(player: Player)
	local data = loaded[player]
	if not store or not data then
		return
	end
	local ok, err = pcall(function()
		(store :: DataStore):SetAsync("player_" .. player.UserId, data)
	end)
	if not ok then
		warn("Couldn't save data for " .. player.Name .. ": " .. tostring(err))
	end
end

local function load(player: Player)
	local data = defaultData()
	if store then
		local ok, saved = pcall(function()
			return (store :: DataStore):GetAsync("player_" .. player.UserId)
		end)
		if ok and type(saved) == "table" then
			data.Coins = tonumber(saved.Coins) or 0
			for name, tier in saved.Tiers or {} do
				if WeaponConfig.Weapons[name] then
					data.Tiers[name] = math.max(data.Tiers[name] or 0, tonumber(tier) or 0)
				end
			end
			data.Loadout = cleanLoadout(data, saved.Loadout)
			-- Abilities: three different ones. Saves from before there were
			-- three had one ability (Loadout.Throwable): it goes on E.
			local savedAbilities = saved.Abilities
			local oldAbility = type(saved.Loadout) == "table" and saved.Loadout.Throwable
			if type(saved.Abilities) ~= "table" and type(oldAbility) == "string" then
				savedAbilities = { nil, oldAbility }
			end
			data.Abilities = cleanAbilities(savedAbilities)
			data.Perks = cleanPerks(saved.Perks)
			-- Presets (saves from before presets get copies of their loadout below)
			if type(saved.Presets) == "table" then
				for i = 1, PRESET_COUNT do
					local preset = saved.Presets[i]
					if type(preset) == "table" then
						local name = preset.Name
						data.Presets[i] = {
							Name = if type(name) == "string" and #name > 0 and #name <= 200 then name else defaultPresetName(i),
							Loadout = cleanLoadout(data, preset.Loadout),
							Abilities = cleanAbilities(preset.Abilities),
							Perks = cleanPerks(preset.Perks),
						}
					end
				end
			end
			local active = tonumber(saved.ActivePreset)
			if active and active == math.floor(active) and active >= 1 and active <= PRESET_COUNT then
				data.ActivePreset = active
			end
			-- Levels and perk rarities
			local level = tonumber(saved.Level)
			if level and level >= 1 then
				data.Level = math.floor(level)
			end
			local xp = tonumber(saved.XP)
			if xp and xp >= 0 then
				data.XP = math.floor(xp)
			end
			if type(saved.PerkRarity) == "table" then
				for name, rarity in saved.PerkRarity do
					local number = tonumber(rarity)
					if Perks.List[name] and number then
						data.PerkRarity[name] = math.clamp(math.floor(number), 1, #Perks.RarityNames)
					end
				end
			end
			for key, value in (if type(saved.Settings) == "table" then saved.Settings else {}) do
				local info = Crosshairs.Settings[key]
				if info and info.Valid[value] then
					data.Settings[key] = value
				end
			end
		elseif not ok then
			warn("Couldn't load data for " .. player.Name .. ": " .. tostring(saved))
		end
	end
	-- Every preset that wasn't saved starts as a copy of their loadout
	for i = 1, PRESET_COUNT do
		if not data.Presets[i] then
			data.Presets[i] = snapshot(data, defaultPresetName(i))
		end
	end
	loaded[player] = data
	publish(player) -- (this also copies their loadout into the preset in use)
end

function DataService.getRarity(player: Player, weaponName: string): number
	local data = loaded[player]
	return if data then data.Tiers[weaponName] or 0 else 0
end

-- The passive perks this player picked
function DataService.getPerks(player: Player): { string }
	local data = loaded[player]
	return if data then table.clone(data.Perks) else table.clone(Perks.Default)
end

-- Change a setting (anywhere, any time). Only known settings and values.
function DataService.changeSetting(player: Player, key: string, value: string)
	local data = loaded[player]
	local info = Crosshairs.Settings[key]
	if not data or not info or not info.Valid[value] then
		return
	end
	data.Settings[key] = value
	player:SetAttribute("Setting_" .. key, value)
end

-- The weapons this player takes into a match: { {Name, Rarity}, ... } in
-- hotbar order (Primary, Secondary, Melee)
function DataService.getLoadout(player: Player): { { Name: string, Rarity: number } }
	local data = loaded[player]
	local loadout = if data then data.Loadout else WeaponConfig.DefaultLoadout
	local list = {}
	for _, slot in WeaponConfig.HotbarSlots do
		local name = loadout[slot]
		if name and WeaponConfig.Weapons[name] then
			local rarity = if data then data.Tiers[name] or 1 else 1
			table.insert(list, { Name = name, Rarity = math.max(rarity, 1) })
		end
	end
	return list
end

-- The three abilities this player takes into a match, in key order (Q, E, X)
function DataService.getAbilities(player: Player): { string }
	local data = loaded[player]
	return table.clone(if data then data.Abilities else WeaponConfig.DefaultAbilities)
end

-- Each perk's rarity for this player (perks not in the list are Common)
function DataService.getPerkRarities(player: Player): { [string]: number }
	local data = loaded[player]
	return if data then table.clone(data.PerkRarity) else {}
end

-- Give XP (kills, assists, matches). Every level up rolls a random perk at
-- a random rarity: rarer than the one they have upgrades it, otherwise
-- they get coins. reason ("Kill", "Win"...) is shown in the popup.
function DataService.addXP(player: Player, amount: number, reason: string?)
	local data = loaded[player]
	if not data or amount <= 0 then
		return
	end
	data.XP += amount
	if remotes then
		remotes.XpGained:FireClient(player, amount, reason)
	end
	local leveledUp = false
	while data.XP >= Levels.xpToNext(data.Level) do
		data.XP -= Levels.xpToNext(data.Level)
		data.Level += 1
		leveledUp = true
		local names = Perks.sortedNames()
		local perkName = names[rng:NextInteger(1, #names)]
		local rarity = Perks.rollRarity(rng)
		local had = data.PerkRarity[perkName] or 1
		local coins = 0
		if rarity > had then
			data.PerkRarity[perkName] = rarity
		else
			coins = Levels.RepeatCoins
			data.Coins += coins
		end
		if remotes then
			remotes.LevelUp:FireClient(player, data.Level, perkName, rarity, rarity > had, coins)
		end
	end
	if leveledUp then
		publish(player)
		task.spawn(save, player)
	else
		player:SetAttribute("XP", data.XP)
	end
end

function DataService.addCoins(player: Player, amount: number)
	local data = loaded[player]
	if not data then
		return
	end
	data.Coins += amount
	publish(player)
end

-- The store and loadout work in the lobby: between matches, or during a
-- match after going back to the lobby
function DataService.inLobby(player: Player): boolean
	return ReplicatedStorage:GetAttribute("RoundState") == "Intermission" or player:GetAttribute("InLobby") == true
end

-- Actions from the store and loadout menus. Returns ok, message.
--   "Buy"     buy a weapon you don't own (you get it at Common)
--   "Upgrade" move a weapon you own up one rarity
--   "Equip"   put a weapon you own in its loadout slot, or any ability on
--             ability key slotNumber (1 = Q, 2 = E, 3 = X)
--   "Perk"    put a perk (weaponName is the perk's name) in perk slot slotNumber
function DataService.storeAction(player: Player, action: string, weaponName: string, slotNumber: number?): (boolean, string)
	if not DataService.inLobby(player) then
		return false, "You can only change this in the lobby."
	end
	local data = loaded[player]
	if action == "Perk" then
		local slot = slotNumber or 1
		if not data or not Perks.List[weaponName] or slot ~= math.floor(slot) or slot < 1 or slot > Perks.SlotCount then
			return false, "That perk doesn't exist."
		end
		-- Already in the other slot? Swap them.
		local other = table.find(data.Perks, weaponName)
		if other and other ~= slot then
			data.Perks[other] = data.Perks[slot]
		end
		data.Perks[slot] = weaponName
		publish(player)
		return true, weaponName .. " is now your perk " .. slot .. "."
	end
	local weapon = WeaponConfig.Weapons[weaponName]
	if not data or not weapon then
		return false, "That isn't in the store."
	end
	if weapon.Slot == "Throwable" then
		-- Abilities are free: everyone can pick any three of them
		if action ~= "Equip" then
			return false, "Abilities are free. Pick them in your Loadout."
		end
		local slot = slotNumber or 2
		if slot ~= math.floor(slot) or slot < 1 or slot > #WeaponConfig.AbilityKeys then
			return false, "That ability key doesn't exist."
		end
		-- Already on another key? Swap them.
		local other = table.find(data.Abilities, weaponName)
		if other and other ~= slot then
			data.Abilities[other] = data.Abilities[slot]
		end
		data.Abilities[slot] = weaponName
		publish(player)
		return true, string.format("%s is on %s for your next life.", weaponName, WeaponConfig.AbilityKeys[slot])
	end
	local owned = data.Tiers[weaponName] or 0
	local currency = GameConfig.CurrencyName

	if action == "Buy" then
		if owned > 0 then
			return false, "You already own it."
		end
		if data.Coins < weapon.Price then
			return false, "Not enough " .. currency .. "."
		end
		data.Coins -= weapon.Price
		data.Tiers[weaponName] = 1
		data.Loadout[weapon.Slot] = weaponName -- equip it right away
		publish(player)
		task.spawn(save, player)
		return true, "Bought " .. weaponName .. "! Equipped for your next life."
	elseif action == "Upgrade" then
		if owned == 0 then
			return false, "Buy it first."
		end
		if owned >= #WeaponConfig.Rarities then
			return false, "Already Mythic!"
		end
		local nextRarity = WeaponConfig.Rarities[owned + 1]
		if data.Coins < nextRarity.Price then
			return false, "Not enough " .. currency .. "."
		end
		data.Coins -= nextRarity.Price
		data.Tiers[weaponName] = owned + 1
		publish(player)
		task.spawn(save, player)
		return true, weaponName .. " is now " .. nextRarity.Name .. "!"
	elseif action == "Equip" then
		if owned == 0 then
			return false, "Buy it first."
		end
		data.Loadout[weapon.Slot] = weaponName
		publish(player)
		return true, weaponName .. " equipped for your next life."
	end
	return false, "Unknown action."
end

-- Switch to another loadout preset. It's yours from your next spawn.
-- Works in the lobby, and (if GameConfig.LoadoutPresets.SwitchWhenEaten)
-- during a match too, for the "You got eaten" screen.
function DataService.selectPreset(player: Player, index: number): (boolean, string)
	local data = loaded[player]
	if not data then
		return false, "Your data is still loading."
	end
	if index ~= math.floor(index) or index < 1 or index > PRESET_COUNT then
		return false, "That preset doesn't exist."
	end
	if not DataService.inLobby(player) and not GameConfig.LoadoutPresets.SwitchWhenEaten then
		return false, "You can only switch presets in the lobby."
	end
	local preset = data.Presets[index]
	if index == data.ActivePreset then
		return true, preset.Name .. " is the one you're using."
	end
	syncPreset(data) -- the one you're leaving keeps everything you changed
	data.Loadout = cleanLoadout(data, preset.Loadout)
	data.Abilities = cleanAbilities(preset.Abilities)
	data.Perks = cleanPerks(preset.Perks)
	data.ActivePreset = index
	publish(player)
	return true, string.format("Switched to %s. You'll have it from your next spawn.", preset.Name)
end

local lastRename: { [Player]: number } = setmetatable({}, { __mode = "k" }) :: any

-- Give a preset a name (Roblox's text filter checks it first). An empty
-- name puts the number back ("Loadout 2").
function DataService.renamePreset(player: Player, index: number, text: string): (boolean, string)
	local data = loaded[player]
	if not data then
		return false, "Your data is still loading."
	end
	if index ~= math.floor(index) or index < 1 or index > PRESET_COUNT then
		return false, "That preset doesn't exist."
	end
	if os.clock() - (lastRename[player] or -math.huge) < 1 then
		return false, "Slow down a little."
	end
	lastRename[player] = os.clock()
	-- One line, no extra spaces, not too long
	local name = string.gsub(string.gsub(text, "%c", " "), "%s+", " ")
	name = string.match(name, "^%s*(.-)%s*$") or ""
	local length = utf8.len(name)
	if not length then
		return false, "That name has letters the game can't use."
	end
	local maxLength = GameConfig.LoadoutPresets.NameLength
	if length > maxLength then
		name = string.sub(name, 1, (utf8.offset(name, maxLength + 1) or (#name + 1)) - 1)
	end
	if name == "" then
		name = defaultPresetName(index)
	else
		local ok, filtered = pcall(function()
			local result = TextService:FilterStringAsync(name, player.UserId, Enum.TextFilterContext.PublicChat)
			return result:GetNonChatStringForBroadcastAsync()
		end)
		if not ok or type(filtered) ~= "string" then
			return false, "Couldn't check that name right now. Try again."
		end
		name = filtered
	end
	data = loaded[player] -- (still here after the filter?)
	if not data then
		return false, "Your data is still loading."
	end
	data.Presets[index].Name = name
	publish(player)
	return true, "Renamed it " .. name .. "."
end

function DataService.init(remoteFolder: Folder)
	remotes = remoteFolder
	if GameConfig.SaveData then
		local ok, result = pcall(function()
			return DataStoreService:GetDataStore("FoodFightPlayers_v2")
		end)
		if ok then
			store = result
		else
			warn("Saving is off (in Studio, turn on 'Enable Studio Access to API Services'): " .. tostring(result))
		end
	end

	Players.PlayerAdded:Connect(load)
	for _, player in Players:GetPlayers() do
		task.spawn(load, player)
	end
	Players.PlayerRemoving:Connect(function(player)
		save(player)
		loaded[player] = nil
	end)
	game:BindToClose(function()
		for _, player in Players:GetPlayers() do
			save(player)
		end
	end)
	-- Save everyone every 2 minutes in case the server crashes
	task.spawn(function()
		while true do
			task.wait(120)
			for _, player in Players:GetPlayers() do
				task.spawn(save, player)
			end
		end
	end)
end

return DataService
