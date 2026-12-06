-- Lobby: where everyone waits between matches. It sits away from the
-- arena. Stand on a glowing pad to vote for the next map, and practice
-- your movement on the boxes at the sides.

local MapKit = require(script.Parent.Maps.MapKit)

local Lobby = {}

Lobby.Origin = Vector3.new(0, 0, 600) -- where the lobby is in the world

local HALF_X = 45
local HALF_Z = 30
local HEIGHT = 18

export type VotePad = {
	MapName: string,
	Pad: BasePart,
	Label: TextLabel,
}

-- mapNames: the maps players can vote for
function Lobby.build(mapNames: { string }): { VotePad }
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
	MapKit.sign(help, Enum.NormalId.Back, "Stand on a pad to vote for the next map", Color3.fromRGB(255, 230, 120))

	-- Practice boxes: each one is taller, so you need a double jump or dash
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

	-- Vote pads, spread along the middle of the room
	local pads: { VotePad } = {}
	local padColors = { Color3.fromRGB(240, 170, 40), Color3.fromRGB(220, 70, 60), Color3.fromRGB(80, 170, 230), Color3.fromRGB(110, 200, 90) }
	local spacing = 18
	for i, mapName in mapNames do
		local x = (i - (#mapNames + 1) / 2) * spacing
		local pad = MapKit.part(model, {
			Name = "VotePad",
			Size = Vector3.new(12, 0.4, 12),
			Position = Vector3.new(x, MapKit.FLOOR_Y + 0.2, -8),
			Color = padColors[(i - 1) % #padColors + 1],
			Material = Enum.Material.Neon,
			CanCollide = false,
		})
		pad:SetAttribute("MapName", mapName)

		local billboard = Instance.new("BillboardGui")
		billboard.Size = UDim2.fromOffset(220, 70)
		billboard.StudsOffset = Vector3.new(0, 6, 0)
		billboard.AlwaysOnTop = true
		billboard.MaxDistance = 120
		billboard.Parent = pad
		local label = Instance.new("TextLabel")
		label.Size = UDim2.fromScale(1, 1)
		label.BackgroundTransparency = 1
		label.Font = Enum.Font.FredokaOne
		label.TextScaled = true
		label.TextColor3 = Color3.new(1, 1, 1)
		label.TextStrokeTransparency = 0.2
		label.Text = mapName .. "\n0 votes"
		label.Parent = billboard

		table.insert(pads, { MapName = mapName, Pad = pad, Label = label })
	end

	model.WorldPivot = CFrame.new() -- so moving the pivot moves everything by exactly Lobby.Origin
	model:PivotTo(CFrame.new(Lobby.Origin))
	return pads
end

return Lobby
