-- Emotes: plays the emote a player picks in the emote menu (G) on their
-- character, so everyone sees it. Emotes stop when the player moves, jumps,
-- shoots, swaps weapons or picks "stop". The list is Shared.EmoteList.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local AnimationIds = require(ReplicatedStorage.Shared.AnimationIds)
local EmoteList = require(ReplicatedStorage.Shared.EmoteList)
local WeaponAnimations = require(script.Parent.WeaponAnimations)

local Emotes = {}

local COOLDOWN = 0.4 -- seconds between emote requests per player
local MOVE_STOP = 0.1 -- MoveDirection length that counts as moving

local byId = {}
for _, emote in EmoteList do
	byId[emote.Id] = emote
end

type Playing = { Track: AnimationTrack, Character: Model, Connections: { RBXScriptConnection } }
local playing: { [Player]: Playing } = {}
local lastRequest: { [Player]: number } = {}
-- Loaded tracks per character, so emoting again reuses them
local trackCache: { [Animator]: { [string]: AnimationTrack } } = setmetatable({}, { __mode = "k" }) :: any

local function stop(player: Player)
	local current = playing[player]
	if not current then
		return
	end
	playing[player] = nil
	for _, connection in current.Connections do
		connection:Disconnect()
	end
	current.Track:Stop(0.2)
	WeaponAnimations.pauseHold(current.Character, false)
end

local function play(player: Player, emote)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local animator = humanoid and humanoid:FindFirstChildOfClass("Animator")
	local animation = AnimationIds.animation(emote.Animation)
	if not character or not humanoid or humanoid.Health <= 0 or not animator or not animation then
		return
	end

	stop(player)
	local cache = trackCache[animator]
	if not cache then
		cache = {}
		trackCache[animator] = cache
	end
	local track = cache[emote.Id]
	if not track then
		track = animator:LoadAnimation(animation)
		cache[emote.Id] = track
	end
	track.Priority = Enum.AnimationPriority.Action4
	track.Looped = emote.Looped
	track:Play(0.2)
	WeaponAnimations.pauseHold(character, true)

	local current: Playing = { Track = track, Character = character, Connections = {} }
	playing[player] = current
	local function cancel()
		if playing[player] == current then
			stop(player)
		end
	end
	table.insert(current.Connections, track.Stopped:Connect(cancel))
	table.insert(current.Connections, humanoid.Died:Connect(cancel))
	-- Swapping weapons or a shot (Ammo changes) ends it too
	table.insert(current.Connections, character.ChildAdded:Connect(function(child)
		if child:IsA("Tool") then
			cancel()
		end
	end))
	table.insert(current.Connections, character.ChildRemoved:Connect(function(child)
		if child:IsA("Tool") then
			cancel()
		end
	end))
	local tool = character:FindFirstChildOfClass("Tool")
	if tool then
		table.insert(current.Connections, tool:GetAttributeChangedSignal("Ammo"):Connect(cancel))
	end
	table.insert(current.Connections, RunService.Heartbeat:Connect(function()
		-- Walking, or in the air (jumping)
		if humanoid.MoveDirection.Magnitude > MOVE_STOP or humanoid.FloorMaterial == Enum.Material.Air or not character.Parent then
			cancel()
		end
	end))
end

function Emotes.init(remotes: Folder)
	local playEmote = remotes:WaitForChild("PlayEmote") :: RemoteEvent
	playEmote.OnServerEvent:Connect(function(player: Player, id: any)
		local now = os.clock()
		if now - (lastRequest[player] or 0) < COOLDOWN then
			return
		end
		lastRequest[player] = now
		if id == "Stop" then
			stop(player)
			return
		end
		local emote = typeof(id) == "string" and byId[id]
		if emote then
			play(player, emote)
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		stop(player)
		lastRequest[player] = nil
	end)
end

return Emotes
