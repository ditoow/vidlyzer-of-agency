local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Rupiah = require(ReplicatedStorage.Shared.Rupiah)
local Jobs = require(script.Parent.Jobs)

local remote = Instance.new("RemoteEvent")
remote.Name = "VidlyJobs"

local function send(player, project)
	if player.Parent == Players then
		remote:FireClient(player, project)
	end
end

Jobs.onChanged(send)
Players.PlayerRemoving:Connect(Jobs.leave)

remote.OnServerEvent:Connect(function(player, action, id, confirmed)
	if player.Parent ~= Players then
		return
	end
	if action == "Accept" then
		if Jobs.accept(player, player:GetAttribute(Rupiah.STATUS_ATTRIBUTE)) then
			return
		end
	elseif action == "Cancel" then
		if Jobs.cancel(player, id, confirmed) then
			return
		end
	elseif action ~= "Sync" then
		return
	end
	send(player, Jobs.get(player))
end)

remote.Parent = ReplicatedStorage
