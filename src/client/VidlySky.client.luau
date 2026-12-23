-- Applies the fixed dusk ("Senja") look for every player. Other presets stay in VidlyMoods.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local moods = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("VidlyMoods"))

local player = Players.LocalPlayer
player.CameraMaxZoomDistance = math.min(player.CameraMaxZoomDistance, 24)
moods.apply("Senja")
