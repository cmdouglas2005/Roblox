-- Lobby: where everyone waits between matches. It sits away from the
-- arena. The vote menu pops up while you're here, and you can practice
-- your movement on the boxes at the sides.

local MapKit = require(script.Parent.Maps.MapKit)

local Lobby = {}

Lobby.Origin = Vector3.new(0, 0, 600) -- where the lobby is in the world

local HALF_X = 45
local HALF_Z = 30
local HEIGHT = 18

function Lobby.build()
	local old = workspace:FindFirstChild("Lobby")
	if old then
		old:Destroy()
	end
	-- The Baseplate template comes with a spawn in the middle; remove it so
	-- everyone starts in the lobby.
	for _, child in workspace:GetChildren() do
		if child:IsA("SpawnLocation") then
			child:Destroy()
		end
	end

	local folder = Instance.new("Folder")
	folder.Name = "Lobby"
	folder.Parent = workspace

	-- Build the room around (0, 0, 0) first, then slide it to Lobby.Origin
	local model = Instance.new("Model")
	model.Name = "Room"
	model.Parent = folder

	MapKit.part(model, {
		Name = "Floor",
		Size = Vector3.new(HALF_X * 2 + 4, 1, HALF_Z * 2 + 4),
		Position = Vector3.new(0, MapKit.FLOOR_Y - 0.5, 0),
		Color = Color3.fromRGB(250, 240, 220),
		Material = Enum.Material.Marble,
	})
	MapKit.checkerboard(model, HALF_X, HALF_Z, 10, Color3.fromRGB(240, 120, 90))
	MapKit.walls(model, HALF_X, HALF_Z, HEIGHT, Color3.fromRGB(255, 220, 150))
	MapKit.part(model, {
		Name = "GlassRoof",
		Size = Vector3.new(HALF_X * 2 + 4, 1, HALF_Z * 2 + 4),
		Position = Vector3.new(0, MapKit.FLOOR_Y + HEIGHT + 0.5, 0),
		Color = Color3.fromRGB(200, 230, 255),
		Material = Enum.Material.Glass,
		Transparency = 0.6,
	})

	local title = MapKit.part(model, {
		Name = "Title",
		Size = Vector3.new(50, 7, 0.5),
		Position = Vector3.new(0, MapKit.FLOOR_Y + 12, -HALF_Z + 0.3),
		Color = Color3.fromRGB(230, 60, 50),
	})
	MapKit.sign(title, Enum.NormalId.Back, "FOOD FIGHT")
	local help = MapKit.part(model, {
		Name = "Help",
		Size = Vector3.new(50, 2.5, 0.5),
		Position = Vector3.new(0, MapKit.FLOOR_Y + 7, -HALF_Z + 0.3),
		Color = Color3.fromRGB(40, 40, 40),
	})
	MapKit.sign(help, Enum.NormalId.Back, "Vote in the menu  -  B: Store  -  L: Loadout", Color3.fromRGB(255, 230, 120))

	-- Practice boxes: each one is taller, so you need a dash (or a double
	-- jump, with the Jumping Beans perk)
	for side = -1, 1, 2 do
		for i = 1, 4 do
			local height = 3 * i
			MapKit.part(model, {
				Name = "PracticeBox",
				Size = Vector3.new(6, height, 6),
				Position = Vector3.new(side * (HALF_X - 5), MapKit.FLOOR_Y + height / 2, -16 + (i - 1) * 10),
				Color = Color3.fromRGB(120, 180, 240):Lerp(Color3.fromRGB(240, 120, 200), i / 4),
			})
		end
	end

	-- Spawn pad
	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "LobbySpawn"
	spawn.Anchored = true
	spawn.Neutral = true
	spawn.Duration = 0 -- no force field in the lobby
	spawn.Size = Vector3.new(10, 0.4, 10)
	spawn.Position = Vector3.new(0, MapKit.FLOOR_Y + 0.2, 18)
	spawn.Color = Color3.fromRGB(255, 255, 255)
	spawn.Material = Enum.Material.SmoothPlastic
	spawn.TopSurface = Enum.SurfaceType.Smooth
	spawn.Parent = model

	MapKit.addExtras(model, "Lobby") -- models made in Studio for the lobby

	model.WorldPivot = CFrame.new() -- so moving the pivot moves everything by exactly Lobby.Origin
	model:PivotTo(CFrame.new(Lobby.Origin))
end

return Lobby
