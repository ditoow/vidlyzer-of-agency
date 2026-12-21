local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Rupiah = require(ReplicatedStorage.Shared.Rupiah)
local NpcScript = require(ReplicatedStorage.Shared.NpcScript)
local JobTargets = require(ReplicatedStorage.Shared.JobTargets)
local Jobs = require(script.Parent.Jobs)
local NpcActor = require(script.Parent.NpcActor)
local JobModelPhoto = require(script.Parent.JobModelPhoto)
local scoreComposition = require(script.Parent.JobComposition)

local remote = Instance.new("RemoteEvent")
remote.Name = "VidlyJobs"

local function send(player, project)
	if player.Parent == Players then
		remote:FireClient(player, project)
	end
end

local photoActors = {}

local function ensureFolder(parent, name)
	local folder = parent:FindFirstChild(name)
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = name
		folder.Parent = parent
	end
	return folder
end

local function clearEmptyPhotoFolders(ownerFolder)
	if not ownerFolder or #ownerFolder:GetChildren() > 0 then
		return
	end
	local root = ownerFolder.Parent
	ownerFolder:Destroy()
	if root and root.Name == "VidlyJobModels" and #root:GetChildren() == 0 then
		root:Destroy()
	end
end

local function createModelTarget(player)
	local coffee = JobTargets.resolve(workspace, "Coffee")
	if not coffee or not (coffee:IsA("BasePart") or coffee:IsA("Model")) then
		return nil, "object"
	end

	local coffeePosition = coffee:GetPivot().Position
	local floorOrigin = coffeePosition + Vector3.new(-4, 12, 0)
	local floorHit = workspace:Raycast(floorOrigin, Vector3.new(0, -32, 0))
	local floorPosition = if floorHit then floorHit.Position else coffeePosition - Vector3.new(4, 3, 0)
	local rootFolder = ensureFolder(workspace, "VidlyJobModels")
	local ownerFolder = ensureFolder(rootFolder, tostring(player.UserId))
	local oldTarget = ownerFolder:FindFirstChild("Customer")
	if oldTarget then
		oldTarget:Destroy()
	end

	local actor
	local ok, target = pcall(function()
		actor = NpcActor.new(NpcScript.cast[1], { bottom = Vector3.zero, top = Vector3.zero })
		actor.model.Name = "Customer"
		actor:enter(floorPosition, ownerFolder)
		actor:face(coffeePosition)
		actor:hold("Cup")
		local heldCup = actor.model:FindFirstChild("Cup")
		if heldCup then
			for _, part in heldCup:GetDescendants() do
				if part:IsA("BasePart") then
					part.CanQuery = true
				end
			end
		end
		actor:setPose("WatchCup")
		return actor.model
	end)
	if not ok or not target then
		if actor then
			pcall(function() actor:leaveWorld() end)
			actor.model:Destroy()
		end
		clearEmptyPhotoFolders(ownerFolder)
		return nil, "model"
	end
	photoActors[player] = actor
	return target
end

local function releaseModelTarget(player, target)
	local ownerFolder = target.Parent
	local actor = photoActors[player]
	if actor and actor.model == target then
		photoActors[player] = nil
		actor:leaveWorld()
	else
		target.Parent = nil
	end
	target:Destroy()
	clearEmptyPhotoFolders(ownerFolder)
end

local function finite(value)
	return type(value) == "number" and value == value and math.abs(value) < math.huge
end

local CORNERS = {
	Vector3.new(-1, -1, -1), Vector3.new(-1, -1, 1), Vector3.new(-1, 1, -1), Vector3.new(-1, 1, 1),
	Vector3.new(1, -1, -1), Vector3.new(1, -1, 1), Vector3.new(1, 1, -1), Vector3.new(1, 1, 1),
}
local MODEL_SAMPLES = {
	Vector3.new(0, 0, 0),
	Vector3.new(-0.45, 0, 0), Vector3.new(0.45, 0, 0),
	Vector3.new(0, -0.45, 0), Vector3.new(0, 0.45, 0),
	Vector3.new(0, 0, -0.45), Vector3.new(0, 0, 0.45),
}

local function measureModelPhoto(player, target, frame)
	if type(frame) ~= "table" then
		return nil, "camera"
	end
	local cameraFrame, fov, aspect = frame.camera, frame.fov, frame.aspect
	if typeof(cameraFrame) ~= "CFrame" or not finite(fov) or fov < 20 or fov > 80 or not finite(aspect) or aspect < 0.2 or aspect > 5 then
		return nil, "camera"
	end
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not root or (cameraFrame.Position - root.Position).Magnitude > 18 then
		return nil, "camera"
	end
	for _, component in cameraFrame:GetComponents() do
		if not finite(component) then
			return nil, "camera"
		end
	end

	local face = target:FindFirstChild("Head")
	local cup = target:FindFirstChild("Cup")
	if not face or not face:IsA("BasePart") or not cup or not cup:IsA("Model") then
		return nil, "object"
	end
	local center = JobTargets.center(target, "Model")
	if not center then
		return nil, "object"
	end

	local samples = {}
	local clearCount = 0
	local faceVisible = false
	local cupVisible = false
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { player.Character }
	local function sample(part, kind)
		for _, offset in MODEL_SAMPLES do
			local point = part.CFrame:PointToWorldSpace(offset * part.Size)
			table.insert(samples, cameraFrame:PointToObjectSpace(point))
			local hit = workspace:Raycast(cameraFrame.Position, point - cameraFrame.Position, params)
			local visible = false
			if hit then
				visible = if kind == "Face" then hit.Instance == face else hit.Instance:IsDescendantOf(cup)
			end
			if visible then
				clearCount += 1
				if kind == "Face" then
					faceVisible = true
				else
					cupVisible = true
				end
			end
		end
	end

	sample(face, "Face")
	for _, part in cup:GetDescendants() do
		if part:IsA("BasePart") then
			sample(part, "Cup")
		end
	end
	if #samples == 0 then
		return nil, "object"
	end
	return {
		distance = (cameraFrame.Position - center).Magnitude,
		fov = fov,
		aspect = aspect,
		center = cameraFrame:PointToObjectSpace(center),
		samples = samples,
		clearCount = clearCount,
		faceVisible = faceVisible,
		cupVisible = cupVisible,
	}
end

local modelPhoto = JobModelPhoto.new(Jobs, {
	resolve = function(player)
		return JobTargets.resolve(workspace, "Model", player.UserId)
	end,
	create = createModelTarget,
	setPose = function(target, pose)
		target:SetAttribute(NpcScript.POSE_ATTRIBUTE, pose)
	end,
	destroy = releaseModelTarget,
	measure = measureModelPhoto,
}, scoreComposition)

Jobs.onChanged(send)
Players.PlayerRemoving:Connect(Jobs.leave)

remote.OnServerEvent:Connect(function(player, action, id, confirmed)
	if player.Parent ~= Players then
		return
	end
	if action == "StartModelPhoto" then
		local requestId = confirmed
		local ok, reason = false, "invalid"
		if type(requestId) == "string" and #requestId > 0 and #requestId <= 64 then
			local started, targetOrReason = modelPhoto.start(player, id)
			ok = started
			reason = if started then nil else targetOrReason
		end
		remote:FireClient(player, Jobs.get(player), "ModelStart", requestId, ok, reason)
		return
	elseif action == "StopModelPhoto" then
		modelPhoto.release(player, id)
		return
	elseif action == "Accept" then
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
	local function reply(ok, reason, score)
		remote:FireClient(player, Jobs.get(player), objective, requestId, ok, reason, score)
	end
	if player.Parent ~= Players or type(requestId) ~= "string" or #requestId > 64 or type(frame) ~= "table" then
		reply(false, "invalid")
		return
	end
	if objective == "Model" then
		local ok, reason, score = modelPhoto.save(player, projectId, frame)
		reply(ok, reason, score)
		return
	end
	local project = Jobs.get(player)
	if not project or project.id ~= projectId or (objective ~= "Coffee" and objective ~= "Facade") then
		reply(false, "project")
		return
	end
	local cameraFrame, fov, aspect = frame.camera, frame.fov, frame.aspect
	if typeof(cameraFrame) ~= "CFrame" or not finite(fov) or fov < 20 or fov > 80 or not finite(aspect) or aspect < 0.2 or aspect > 5 then
		reply(false, "camera")
		return
	end
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not root or (cameraFrame.Position - root.Position).Magnitude > 18 then
		reply(false, "camera")
		return
	end
	for _, component in cameraFrame:GetComponents() do
		if not finite(component) then
			reply(false, "camera")
			return
		end
	end
	local target = JobTargets.resolve(workspace, objective)
	if not target or not (target:IsA("BasePart") or target:IsA("Model")) then
		reply(false, "object")
		return
	end
	local pivot = target:GetPivot()
	local center = cameraFrame:PointToObjectSpace(pivot.Position)
	local samples = {}
	local parts = if target:IsA("BasePart") then { target } else target:GetDescendants()
	local clearCount = 0
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { player.Character }
	for _, part in parts do
		if part:IsA("BasePart") then
			for _, corner in CORNERS do
				local point = part.CFrame:PointToWorldSpace(corner * part.Size / 2)
				table.insert(samples, cameraFrame:PointToObjectSpace(point))
				local hit = workspace:Raycast(cameraFrame.Position, point - cameraFrame.Position, params)
				if hit and (hit.Instance == target or hit.Instance:IsDescendantOf(target)) then clearCount += 1 end
			end
		end
	end
	if #samples == 0 then reply(false, "object"); return end
	local score = scoreComposition(objective, fov, aspect, center, samples, clearCount)
	if not score or not Jobs.save(player, projectId, objective, score) then
		reply(false, "composition")
		return
	end
	reply(true, nil, score)
end)

remote.Parent = ReplicatedStorage
