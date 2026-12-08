-- AnimationIds: the game's own character animations. Ropilot made them and
-- uploaded them to Christopher's account. Other players see them on your
-- body: running, holding, shooting, reloading and throwing with a weapon,
-- and emotes (see Server.CharacterAnimations, Server.WeaponAnimations and
-- Server.Emotes).
--
-- If ReplicatedStorage > Animations has an Animation with the same name
-- (made in Studio, for example by Ropilot), its AnimationId is used instead,
-- so a new version of an animation only needs that Animation changed. Rojo
-- never touches that folder; save the place after changing it (Ctrl+S).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AnimationIds = {}

AnimationIds.Defaults = {
	-- Moving
	Sprint = "rbxassetid://75384336063702", -- running (players and bots)
	Slide = "rbxassetid://123085870289500", -- not used yet: Shared.Stances poses slides
	-- Weapons (upper body only)
	SniperHold = "rbxassetid://140730432109095", -- holding a two-handed gun
	SniperAim = "rbxassetid://111286027095866", -- two-handed gun up to the eye after an aimed shot
	DualBlasterHold = "rbxassetid://103367774551965", -- holding a one-handed gun
	DualBlasterFire = "rbxassetid://132467043076022", -- one-handed gun kicking back
	KnifeThrow = "rbxassetid://130165934500579", -- throwing (thrown weapons and abilities)
	Reload = "rbxassetid://134310583162169",
	-- Emotes (see Shared.EmoteList)
	EmoteEatDonut = "rbxassetid://100041245291933",
	EmoteChefsKiss = "rbxassetid://91773338673884",
	EmoteVictoryDance = "rbxassetid://129362229913057",
}

-- The animation id for a name ("" if there isn't one)
function AnimationIds.get(name: string): string
	local folder = ReplicatedStorage:FindFirstChild("Animations")
	local studio = folder and folder:FindFirstChild(name)
	if studio and studio:IsA("Animation") and studio.AnimationId ~= "" then
		return studio.AnimationId
	end
	return AnimationIds.Defaults[name] or ""
end

-- An Animation to load on an Animator (nil if there isn't one)
local made: { [string]: Animation } = {}
function AnimationIds.animation(name: string): Animation?
	local id = AnimationIds.get(name)
	if id == "" then
		return nil
	end
	local animation = made[name]
	if not animation or animation.AnimationId ~= id then
		animation = Instance.new("Animation")
		animation.Name = name
		animation.AnimationId = id
		made[name] = animation
	end
	return animation
end

return AnimationIds
