-- Applies the fixed dusk ("Senja") look for every player. Other presets stay in VidlyMoods.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local moods = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("VidlyMoods"))

moods.apply("Senja")
