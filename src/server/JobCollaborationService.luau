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
	local locationObjective = if project and project.kind == "Park" then "Plants" else "Coffee"
	local location = JobTargets.resolve(workspace, locationObjective)
	if not ownerRoot or not targetRoot or not location then
		return false
	end
	local locationPosition = location:GetPivot().Position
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
