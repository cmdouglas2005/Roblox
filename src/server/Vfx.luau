-- Vfx: tells every player's computer to draw an effect (tracer, splat,
-- explosion, flying food...). Each computer draws it itself, which is
-- smoother than the server making parts.
--
-- "except" is the player who fired: their computer already drew the effect
-- the instant they clicked, so they don't need it again.

local Players = game:GetService("Players")

local Vfx = {}

local remote: RemoteEvent
local folder: Folder

function Vfx.init(remotes: Folder): Folder
	remote = remotes:WaitForChild("Effect") :: RemoteEvent
	folder = Instance.new("Folder")
	folder.Name = "Effects"
	folder.Parent = workspace
	return folder
end

local function send(except: Player?, kind: string, ...: any)
	if except then
		for _, player in Players:GetPlayers() do
			if player ~= except then
				remote:FireClient(player, kind, ...)
			end
		end
	else
		remote:FireAllClients(kind, ...)
	end
end

function Vfx.tracer(except: Player?, from: Vector3, to: Vector3, color: Color3, width: number?)
	send(except, "tracer", from, to, color, width)
end

function Vfx.muzzleFlash(except: Player?, position: Vector3, color: Color3)
	send(except, "muzzleFlash", position, color)
end

function Vfx.impact(except: Player?, position: Vector3, color: Color3)
	send(except, "impact", position, color)
end

function Vfx.splat(except: Player?, position: Vector3, normal: Vector3, color: Color3, size: number)
	send(except, "splat", position, normal, color, size)
end

function Vfx.explosion(position: Vector3, radius: number, color: Color3, splashColor: Color3?)
	send(nil, "explosion", position, radius, color, splashColor)
end

function Vfx.bonk(position: Vector3)
	send(nil, "bonk", position)
end

function Vfx.sound(except: Player?, soundId: string, position: Vector3, volume: number?)
	send(except, "sound", soundId, position, volume)
end

-- Flying things (rockets, grenades): each computer moves its own copy
function Vfx.projectileStart(id: number, position: Vector3, velocity: Vector3, gravityScale: number, weaponName: string, lifetime: number)
	send(nil, "projectileStart", id, position, velocity, gravityScale, weaponName, lifetime)
end

function Vfx.projectileEnd(id: number, position: Vector3)
	send(nil, "projectileEnd", id, position)
end

return Vfx
