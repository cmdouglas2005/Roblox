-- LobbyMood: in the lobby (the 80s food court) the colors on your screen
-- get a warm pink-purple synthwave tint. It fades back to normal when you
-- go into a match. Only your own screen changes (this effect is made here,
-- on your computer).

local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local GameConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("GameConfig"))

local mood = Instance.new("ColorCorrectionEffect")
mood.Name = "FoodFightLobbyMood"
mood.TintColor = Color3.new(1, 1, 1)
mood.Parent = Lighting

local IN_LOBBY = { TintColor = Color3.fromRGB(255, 236, 250), Saturation = 0.12, Contrast = 0.05 }
local IN_MATCH = { TintColor = Color3.new(1, 1, 1), Saturation = 0, Contrast = 0 }

local wasInLobby: boolean? = nil
RunService.Heartbeat:Connect(function()
	local camera = workspace.CurrentCamera
	if not camera then
		return
	end
	local inLobby = (camera.CFrame.Position - GameConfig.Lobby.Origin).Magnitude < GameConfig.Lobby.Radius
	if inLobby ~= wasInLobby then
		wasInLobby = inLobby
		TweenService:Create(mood, TweenInfo.new(1.2, Enum.EasingStyle.Sine), if inLobby then IN_LOBBY else IN_MATCH):Play()
	end
end)
