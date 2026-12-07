-- StanceAnimator: bends everyone's body into crouching, lying down and
-- sliding poses on your screen (see shared/Stances).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Stances = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Stances"))
local FpsState = require(script.Parent:WaitForChild("FpsState"))

local player = Players.LocalPlayer

Stances.run(function()
	return player.Character, FpsState.stance
end)
