-- Main: the server starts here. It sets up the graphics, player data,
-- combat, bots and the match loop (which builds each map when it's picked).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Stances = require(ReplicatedStorage.Shared.Stances)
local Graphics = require(script.Parent.Graphics)
local DataService = require(script.Parent.DataService)
local CombatService = require(script.Parent.CombatService)
local BotService = require(script.Parent.BotService)
local RoundService = require(script.Parent.RoundService)
local SugarService = require(script.Parent.SugarService)
local CharacterAnimations = require(script.Parent.CharacterAnimations)
local WeaponAnimations = require(script.Parent.WeaponAnimations)
local Emotes = require(script.Parent.Emotes)

-- RemoteEvents let the server and players' computers talk to each other
local remotes = Instance.new("Folder")
remotes.Name = "Remotes"
for _, name in {
	"FireWeapon", "Reload", "HitConfirm", "KillFeed", "Knockback", "CastVote",
	"Effect", "Damaged", "SetStance", "UseSugar", "ThrowGrenade", "QuickMelee",
	"GoToLobby", "Deploy", "Assist", "ChangeSetting", "SetReady", "XpGained", "LevelUp", "Medal",
	"PlayEmote",
} do
	local remote = Instance.new("RemoteEvent")
	remote.Name = name
	remote.Parent = remotes
end
-- The store asks the server and waits for an answer, so it's a RemoteFunction
local storeAction = Instance.new("RemoteFunction")
storeAction.Name = "StoreAction"
storeAction.Parent = remotes
-- Loadout presets: ("Select", index) or ("Rename", index, name)
local presetAction = Instance.new("RemoteFunction")
presetAction.Name = "PresetAction"
presetAction.Parent = remotes
remotes.Parent = ReplicatedStorage

storeAction.OnServerInvoke = function(player: Player, action: any, weaponName: any, slotNumber: any)
	if typeof(action) ~= "string" or typeof(weaponName) ~= "string" then
		return false, "Bad request."
	end
	return DataService.storeAction(player, action, weaponName, if typeof(slotNumber) == "number" then slotNumber else nil)
end

presetAction.OnServerInvoke = function(player: Player, action: any, index: any, text: any)
	if typeof(index) ~= "number" then
		return false, "Bad request."
	end
	if action == "Select" then
		return DataService.selectPreset(player, index)
	elseif action == "Rename" and typeof(text) == "string" and #text <= 200 then
		return DataService.renamePreset(player, index, text)
	end
	return false, "Unknown action."
end

-- Settings (like the crosshair) save with the player's data
remotes.ChangeSetting.OnServerEvent:Connect(function(player: Player, key: any, value: any)
	if typeof(key) == "string" and typeof(value) == "string" then
		DataService.changeSetting(player, key, value)
	end
end)

-- Crouch, lying down and sliding: remember each player's stance so
-- everyone can see it
remotes.SetStance.OnServerEvent:Connect(function(player: Player, stance: any)
	if typeof(stance) ~= "string" or not Stances.Valid[stance] then
		return
	end
	local character = player.Character
	if character then
		character:SetAttribute("Stance", stance)
	end
end)
Stances.run() -- bend bodies into their poses here too, so shots hit the right spot

Graphics.setup()
CharacterAnimations.init() -- the game's own run animation for players
WeaponAnimations.init(remotes) -- hold / shoot / reload / throw poses everyone sees
Emotes.init(remotes) -- the emote menu (G)
DataService.init(remotes)
CombatService.init(remotes)
SugarService.init(remotes)
BotService.init(RoundService)
RoundService.init(remotes, BotService)
