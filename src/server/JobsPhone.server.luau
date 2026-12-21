local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Rupiah = require(ReplicatedStorage.Shared.Rupiah)
local Jobs = require(script.Parent.Jobs)
local scoreComposition = require(script.Parent.JobComposition)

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

remote.OnServerEvent:Connect(function(player, action, projectId, objective, frame, requestId)
	if action ~= "SavePhoto" then return end
	local function reply(ok, reason)
		remote:FireClient(player, Jobs.get(player), objective, requestId, ok, reason)
	end
	if player.Parent ~= Players or type(requestId) ~= "string" or #requestId > 64 or type(frame) ~= "table" then
		reply(false, "invalid")
		return
	end
	local project = Jobs.get(player)
	if not project or project.id ~= projectId or (objective ~= "Coffee" and objective ~= "Facade") then
		reply(false, "project")
		return
	end
	local cameraFrame, fov, aspect = frame.camera, frame.fov, frame.aspect
	if typeof(cameraFrame) ~= "CFrame" or type(fov) ~= "number" or fov < 20 or fov > 80 or type(aspect) ~= "number" or aspect < 0.2 or aspect > 5 then
		reply(false, "camera")
		return
	end
	local world = workspace:FindFirstChild("VidlyAgency")
	local cafe = world and world:FindFirstChild("02 Cafe")
	local target
	if objective == "Facade" then
		target = cafe and cafe:FindFirstChild("Facade", true)
	else
		local props = cafe and cafe:FindFirstChild("BaristaProps")
		target = props and props:FindFirstChild("ServeCup")
	end
	if not target or not (target:IsA("BasePart") or target:IsA("Model")) then
		reply(false, "object")
		return
	end
	local pivot = target:GetPivot()
	local center = cameraFrame:PointToObjectSpace(pivot.Position)
	local samples = {}
	local parts = if target:IsA("BasePart") then { target } else target:GetDescendants()
	local clearCount = 0
	for _, part in parts do
		if part:IsA("BasePart") then
			for _, corner in { Vector3.new(-1,-1,-1), Vector3.new(-1,-1,1), Vector3.new(-1,1,-1), Vector3.new(-1,1,1), Vector3.new(1,-1,-1), Vector3.new(1,-1,1), Vector3.new(1,1,-1), Vector3.new(1,1,1) } do
				local point = part.CFrame:PointToWorldSpace(corner * part.Size / 2)
				table.insert(samples, cameraFrame:PointToObjectSpace(point))
				local direction = point - cameraFrame.Position
				local params = RaycastParams.new()
				params.FilterType = Enum.RaycastFilterType.Exclude
				params.FilterDescendantsInstances = { player.Character }
				local hit = workspace:Raycast(cameraFrame.Position, direction, params)
				if hit and hit.Instance:IsDescendantOf(target) then clearCount += 1 end
			end
		end
	end
	if #samples == 0 then reply(false, "object"); return end
	local score = scoreComposition(objective, fov, aspect, center, samples, clearCount)
	if not score or not Jobs.save(player, projectId, objective, score) then
		reply(false, "composition")
		return
	end
	reply(true)
end)

remote.Parent = ReplicatedStorage
