-- Main: the server starts here. It makes the weapons, builds the lobby,
-- and starts the match loop (which builds each map when it's picked).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local WeaponConfig = require(ReplicatedStorage.Shared.WeaponConfig)
local WeaponFactory = require(script.Parent.WeaponFactory)
local CombatService = require(script.Parent.CombatService)
local RoundService = require(script.Parent.RoundService)

-- RemoteEvents let the server and players' computers talk to each other
local remotes = Instance.new("Folder")
remotes.Name = "Remotes"
for _, name in { "FireWeapon", "HitConfirm", "KillFeed", "Knockback" } do
	local remote = Instance.new("RemoteEvent")
	remote.Name = name
	remote.Parent = remotes
end
remotes.Parent = ReplicatedStorage

-- Build each weapon once. Players get copies when they spawn in a match
-- (not in the lobby).
local templates = Instance.new("Folder")
templates.Name = "WeaponTemplates"
for _, name in WeaponConfig.Order do
	local config = WeaponConfig.Weapons[name]
	if config then
		WeaponFactory.build(name, config).Parent = templates
	else
		warn("WeaponConfig.Order lists a weapon that doesn't exist: " .. name)
	end
end
templates.Parent = ServerStorage

CombatService.init(remotes)
RoundService.init(remotes, templates)
