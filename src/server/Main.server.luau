-- Main: the server starts here. It builds the map, makes the weapons,
-- and starts the round system.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPack = game:GetService("StarterPack")
local Players = game:GetService("Players")

local WeaponConfig = require(ReplicatedStorage.Shared.WeaponConfig)
local MapBuilder = require(script.Parent.MapBuilder)
local WeaponFactory = require(script.Parent.WeaponFactory)
local CombatService = require(script.Parent.CombatService)
local RoundService = require(script.Parent.RoundService)
local Pickups = require(script.Parent.Pickups)

-- RemoteEvents let the server and players' computers talk to each other
local remotes = Instance.new("Folder")
remotes.Name = "Remotes"
for _, name in { "FireWeapon", "HitConfirm", "KillFeed", "Knockback" } do
	local remote = Instance.new("RemoteEvent")
	remote.Name = name
	remote.Parent = remotes
end
remotes.Parent = ReplicatedStorage

-- Build the food court
local mapFolder, tableTops = MapBuilder.build()
Pickups.setup(mapFolder, tableTops)

-- Put every weapon in the StarterPack so everyone spawns with them
for _, name in WeaponConfig.Order do
	local config = WeaponConfig.Weapons[name]
	if config then
		WeaponFactory.build(name, config).Parent = StarterPack
	else
		warn("WeaponConfig.Order lists a weapon that doesn't exist: " .. name)
	end
end

-- Anyone who spawned before the weapons existed gets a fresh spawn
for _, player in Players:GetPlayers() do
	if player.Character then
		task.spawn(function()
			player:LoadCharacter()
		end)
	end
end

CombatService.init(remotes)
RoundService.init(remotes)
