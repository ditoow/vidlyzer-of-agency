local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JobTargets = require(ReplicatedStorage.Shared.JobTargets)
local Jobs = require(script.Parent.Jobs)
local EconomyService = require(script.Parent.EconomyService)
local JobCollaboration = require(script.Parent.JobCollaboration)

local function rootPart(player)
	local character = player.Character
	return character and character:FindFirstChild("HumanoidRootPart")
end

local function nearby(owner, target)
	local ownerRoot, targetRoot = rootPart(owner), rootPart(target)
	local project = Jobs.get(owner)
	if not ownerRoot or not targetRoot then
		return false
	end
	-- Diukur dari tempat foto model, bukan dari gelas di bar.
	local locationPosition = JobTargets.modelSpots[if project and project.kind == "Park" then "Park" else "Cafe"][1]
	return (ownerRoot.Position - targetRoot.Position).Magnitude <= 18
		and (ownerRoot.Position - locationPosition).Magnitude <= 28
		and (targetRoot.Position - locationPosition).Magnitude <= 40
end

return JobCollaboration.new(Jobs, EconomyService, {
	connected = function(player)
		return player ~= nil and player.Parent == Players
	end,
	nearby = nearby,
	getPlayer = function(userId)
		return Players:GetPlayerByUserId(userId)
	end,
})
