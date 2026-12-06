-- Main: the server starts here. It sets up the graphics, player data,
-- combat, bots and the match loop (which builds each map when it's picked).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Graphics = require(script.Parent.Graphics)
local DataService = require(script.Parent.DataService)
local CombatService = require(script.Parent.CombatService)
local BotService = require(script.Parent.BotService)
local RoundService = require(script.Parent.RoundService)

-- RemoteEvents let the server and players' computers talk to each other
local remotes = Instance.new("Folder")
remotes.Name = "Remotes"
for _, name in { "FireWeapon", "Reload", "HitConfirm", "KillFeed", "Knockback", "CastVote" } do
	local remote = Instance.new("RemoteEvent")
	remote.Name = name
	remote.Parent = remotes
end
-- The store asks the server and waits for an answer, so it's a RemoteFunction
local storeAction = Instance.new("RemoteFunction")
storeAction.Name = "StoreAction"
storeAction.Parent = remotes
remotes.Parent = ReplicatedStorage

storeAction.OnServerInvoke = function(player: Player, action: any, weaponName: any)
	if typeof(action) ~= "string" or typeof(weaponName) ~= "string" then
		return false, "Bad request."
	end
	return DataService.storeAction(player, action, weaponName)
end

Graphics.setup()
DataService.init()
CombatService.init(remotes)
BotService.init(RoundService)
RoundService.init(remotes, BotService)
