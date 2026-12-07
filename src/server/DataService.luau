-- DataService: each player's coins and which weapons (and tiers) they own.
-- Saved with Roblox DataStores so it's still there next time they play.
--
-- What the client can see:
--   leaderstats.Coins                 how many coins they have
--   player attribute "Rarity_<name>"  the rarity they own of each weapon (0 = not owned).
--                                     Spaces are left out of the name: "Rarity_KetchupBottle"
--   player attribute "Loadout_<slot>" the weapon equipped in each slot
--   player attribute "Perk_1", "Perk_2" the passive perks picked (see Perks.luau)
--   player attribute "Setting_<name>" their settings, like "Setting_Crosshair"

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameConfig = require(ReplicatedStorage.Shared.GameConfig)
local WeaponConfig = require(ReplicatedStorage.Shared.WeaponConfig)
local Perks = require(ReplicatedStorage.Shared.Perks)
local Crosshairs = require(ReplicatedStorage.Shared.Crosshairs)

local DataService = {}

type PlayerData = {
	Coins: number,
	Tiers: { [string]: number }, -- weapon name -> rarity owned (1 = Common)
	Loadout: { [string]: string }, -- slot -> weapon name
	Perks: { string }, -- the passive perks picked, one per perk slot
	Settings: { [string]: string }, -- like Crosshair = "Weapon"
}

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
		Perks = table.clone(Perks.Default),
		Settings = settings,
	}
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
	for _, slot in WeaponConfig.Slots do
		player:SetAttribute("Loadout_" .. slot, data.Loadout[slot])
	end
	for i = 1, Perks.SlotCount do
		player:SetAttribute("Perk_" .. i, data.Perks[i])
	end
	for key, value in data.Settings do
		player:SetAttribute("Setting_" .. key, value)
	end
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
			for slot, name in saved.Loadout or {} do
				local weapon = WeaponConfig.Weapons[name]
				if weapon and weapon.Slot == slot and (data.Tiers[name] or 0) > 0 then
					data.Loadout[slot] = name
				end
			end
			if type(saved.Perks) == "table" then
				-- Keep saved perks that still exist (no doubles); fill any gap
				-- with a default (or any perk) that isn't picked yet
				local picked: { [number]: string } = {}
				local used: { [string]: boolean } = {}
				for i = 1, Perks.SlotCount do
					local name = saved.Perks[i]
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
				local list = {}
				for i = 1, Perks.SlotCount do
					list[i] = picked[i]
				end
				data.Perks = list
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
	loaded[player] = data
	publish(player)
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

-- The weapons this player takes into a match: { {Name, Rarity}, ... } in slot order
function DataService.getLoadout(player: Player): { { Name: string, Rarity: number } }
	local data = loaded[player]
	local loadout = if data then data.Loadout else WeaponConfig.DefaultLoadout
	local list = {}
	for _, slot in WeaponConfig.Slots do
		local name = loadout[slot]
		if name and WeaponConfig.Weapons[name] then
			local rarity = if data and slot ~= "Throwable" then data.Tiers[name] or 1 else 1
			table.insert(list, { Name = name, Rarity = math.max(rarity, 1) })
		end
	end
	return list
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
--   "Equip"   put a weapon you own (or any ability) in its loadout slot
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
		-- Abilities are free: everyone can pick any of them
		if action ~= "Equip" then
			return false, "Abilities are free. Pick one in your Loadout."
		end
		data.Loadout.Throwable = weaponName
		publish(player)
		return true, weaponName .. " is your ability for your next life."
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

function DataService.init()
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
