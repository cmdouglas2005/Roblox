-- EffectsListener: draws the effects the server asks for: other players'
-- shots, explosions, flying food and splats (see ClientVfx).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ClientVfx = require(script.Parent:WaitForChild("ClientVfx"))
local effect = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Effect") :: RemoteEvent

local handlers: { [string]: (...any) -> () } = {
	tracer = ClientVfx.tracer :: any,
	muzzleFlash = ClientVfx.muzzleFlash :: any,
	impact = ClientVfx.impact :: any,
	splat = ClientVfx.splat :: any,
	explosion = ClientVfx.explosion :: any,
	bonk = ClientVfx.bonk :: any,
	sound = ClientVfx.sound :: any,
	projectileStart = ClientVfx.projectileStart :: any,
	projectileEnd = ClientVfx.projectileEnd :: any,
}

effect.OnClientEvent:Connect(function(kind: any, ...)
	local handler = handlers[kind]
	if handler then
		local ok, problem = pcall(handler, ...)
		if not ok then
			warn("Effect " .. tostring(kind) .. " failed: " .. tostring(problem))
		end
	end
end)
