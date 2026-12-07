-- PresetData: your loadout presets, as the server sends them (player
-- attributes "Presets" and "ActivePreset", see server/DataService), and the
-- calls that switch or rename them. The Loadout menu and the death screen
-- use it.

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("GameConfig"))
local presetAction = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("PresetAction") :: RemoteFunction

local player = Players.LocalPlayer

local PresetData = {}

export type Preset = {
	Name: string,
	Loadout: { [string]: string },
	Abilities: { string },
	Perks: { string },
}

PresetData.Count = GameConfig.LoadoutPresets.Count

-- Every preset, in order (empty until your data has loaded)
function PresetData.list(): { Preset }
	local raw = player:GetAttribute("Presets")
	if type(raw) ~= "string" then
		return {}
	end
	local ok, list = pcall(function()
		return HttpService:JSONDecode(raw)
	end)
	if not ok or type(list) ~= "table" then
		return {}
	end
	local presets: { Preset } = {}
	for i, preset in list do
		if type(preset) == "table" then
			presets[i] = {
				Name = if type(preset.Name) == "string" then preset.Name else "Loadout " .. i,
				Loadout = if type(preset.Loadout) == "table" then preset.Loadout else {},
				Abilities = if type(preset.Abilities) == "table" then preset.Abilities else {},
				Perks = if type(preset.Perks) == "table" then preset.Perks else {},
			}
		end
	end
	return presets
end

-- The number of the preset you're using
function PresetData.active(): number
	local value = player:GetAttribute("ActivePreset")
	return if type(value) == "number" then value else 1
end

local busy = false
local function ask(action: string, index: number, text: string?): (boolean, string)
	if busy then
		return false, ""
	end
	busy = true
	local ok, result, message = pcall(function()
		return presetAction:InvokeServer(action, index, text)
	end)
	busy = false
	if not ok then
		return false, "The server didn't answer. Try again."
	end
	return result == true, if type(message) == "string" then message else ""
end

-- Switch to preset index (yours from your next spawn). Returns ok, message.
function PresetData.select(index: number): (boolean, string)
	return ask("Select", index)
end

-- Rename preset index. Returns ok, message.
function PresetData.rename(index: number, name: string): (boolean, string)
	return ask("Rename", index, name)
end

-- Calls back when the presets or the one in use change
function PresetData.onChanged(callback: () -> ())
	player:GetAttributeChangedSignal("Presets"):Connect(callback)
	player:GetAttributeChangedSignal("ActivePreset"):Connect(callback)
end

return PresetData
