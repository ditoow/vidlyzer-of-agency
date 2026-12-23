local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CollectionService = game:GetService("CollectionService")
local Rupiah = require(ReplicatedStorage.Shared.Rupiah)
local NpcScript = require(ReplicatedStorage.Shared.NpcScript)
local JobTargets = require(ReplicatedStorage.Shared.JobTargets)
local JobSight = require(ReplicatedStorage.Shared.JobSight)
local Jobs = require(script.Parent.Jobs)
local NpcActor = require(script.Parent.NpcActor)
local JobModelPhoto = require(script.Parent.JobModelPhoto)
local collaboration = require(script.Parent.JobCollaborationService)
local scoreComposition = require(script.Parent.JobComposition)

local remote = Instance.new("RemoteEvent")
remote.Name = "VidlyJobs"
local collaborationRemote = Instance.new("RemoteEvent")
collaborationRemote.Name = "VidlyJobCollab"

local function send(player, project)
	if player.Parent == Players then
		remote:FireClient(player, project)
	end
end

local photoActors = {}
local friendPoseStates = {}

local function prepareFriendTarget(modelPlayer, kind)
	if modelPlayer.Parent ~= Players then
		return nil, "player"
	end
	local character = modelPlayer.Character
	if not character or not character:IsDescendantOf(workspace) then
		return nil, "character"
	end
	if friendPoseStates[character] then
		return character
	end
	local cup
	if kind ~= "Park" then
		cup = NpcActor.attachProp(character, "Cup")
		if not cup then
			return nil, "model"
		end
		for _, part in cup:GetDescendants() do
			if part:IsA("BasePart") then
				part.CanQuery = true
			end
		end
	end
	local hasTag = CollectionService:HasTag(character, NpcScript.CHARACTER_TAG)
	friendPoseStates[character] = {
		cup = cup,
		hadTag = hasTag,
		oldPose = character:GetAttribute(NpcScript.POSE_ATTRIBUTE),
	}
	if not hasTag then
		CollectionService:AddTag(character, NpcScript.CHARACTER_TAG)
	end
	character:SetAttribute(NpcScript.POSE_ATTRIBUTE, if kind == "Park" then "Relax" else "WatchCup")
	return character
end

local function releaseFriendTarget(target)
	local state = friendPoseStates[target]
	if not state then
		return
	end
	friendPoseStates[target] = nil
	if state.cup and state.cup.Parent then
		state.cup:Destroy()
	end
	if state.oldPose == nil then
		target:SetAttribute(NpcScript.POSE_ATTRIBUTE, nil)
	else
		target:SetAttribute(NpcScript.POSE_ATTRIBUTE, state.oldPose)
	end
	if not state.hadTag and CollectionService:HasTag(target, NpcScript.CHARACTER_TAG) then
		CollectionService:RemoveTag(target, NpcScript.CHARACTER_TAG)
	end
end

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

-- Titik pertama yang tidak ditempati pemain, NPC, atau pelanggan pemain lain.
local function chooseModelSpot(kind)
	local occupants = CollectionService:GetTagged(NpcScript.CHARACTER_TAG)
	for _, other in Players:GetPlayers() do
		if other.Character then
			table.insert(occupants, other.Character)
		end
	end
	local spots = JobTargets.modelSpots[kind]
	local chosen = spots[1]
	for _, spot in spots do
		local free = true
		for _, occupant in occupants do
			if occupant:IsDescendantOf(workspace)
				and ((occupant:GetPivot().Position - spot) * Vector3.new(1, 0, 1)).Magnitude < 3
			then
				free = false
				break
			end
		end
		if free then
			chosen = spot
			break
		end
	end
	local hit = workspace:Raycast(chosen + Vector3.new(0, 3, 0), Vector3.new(0, -8, 0), JobSight.params(occupants))
	return if hit then hit.Position else chosen
end

local function createModelTarget(player)
	local project = Jobs.get(player)
	local isPark = project ~= nil and project.kind == "Park"
	local floorPosition = chooseModelSpot(if isPark then "Park" else "Cafe")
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
		actor:face(floorPosition + Vector3.new(0, 0, 10))
		if not isPark then
			actor:hold("Cup")
			local heldCup = actor.model:FindFirstChild("Cup")
			if heldCup then
				for _, part in heldCup:GetDescendants() do
					if part:IsA("BasePart") then
						part.CanQuery = true
					end
				end
			end
		end
		actor:setPose(if isPark then "Relax" else "WatchCup")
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

-- Data kamera dari klien hanya dipakai kalau masuk akal dan dekat dengan karakternya.
local function validFrame(player, frame)
	if type(frame) ~= "table" then
		return false
	end
	local cameraFrame, fov, aspect = frame.camera, frame.fov, frame.aspect
	if typeof(cameraFrame) ~= "CFrame" or not finite(fov) or fov < 20 or fov > 80 or not finite(aspect) or aspect < 0.2 or aspect > 5 then
		return false
	end
	for _, component in { cameraFrame:GetComponents() } do
		if not finite(component) then
			return false
		end
	end
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	return root ~= nil and (cameraFrame.Position - root.Position).Magnitude <= 18
end

local function measureModelPhoto(player, target, frame, project)
	if not validFrame(player, frame) then
		return nil, "camera"
	end
	local cameraFrame, fov, aspect = frame.camera, frame.fov, frame.aspect

	local parkPose = project and project.kind == "Park"
	local face = target:FindFirstChild("Head")
	local subject = if parkPose then (target:FindFirstChild("UpperTorso") or target:FindFirstChild("Torso") or target:FindFirstChild("HumanoidRootPart"))
		else target:FindFirstChild("Cup")
	if not face or not face:IsA("BasePart") or not subject
		or (parkPose and not subject:IsA("BasePart"))
		or (not parkPose and not subject:IsA("Model"))
	then
		return nil, "object"
	end
	local center = JobTargets.center(target, "Model", if parkPose then "Park" else nil)
	if not center then
		return nil, "object"
	end

	local origin = cameraFrame.Position
	if not JobSight.isFacing(face.CFrame.LookVector, face.Position, origin, JobSight.SERVER_FACING) then
		return nil, "turned"
	end

	local samples = {}
	local clearCount = 0
	local faceVisible = false
	local cupVisible = false
	local params = JobSight.params({ player.Character, target })
	local function sample(part, kind)
		for _, offset in MODEL_SAMPLES do
			local point = part.CFrame:PointToWorldSpace(offset * part.Size)
			table.insert(samples, cameraFrame:PointToObjectSpace(point))
			if JobSight.canSee(origin, point, params, target) then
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
	if parkPose then
		sample(subject, "Subject")
	else
		for _, part in subject:GetDescendants() do
			if part:IsA("BasePart") then
				sample(part, "Cup")
			end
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

collaboration.setPartnerEnded(function(owner, targetUserId, projectId, reason)
	local target = Players:GetPlayerByUserId(targetUserId)
	if target then
		collaborationRemote:FireClient(target, "RoleEnded", owner.DisplayName, projectId, reason)
	end
	if owner.Parent == Players then
		collaborationRemote:FireClient(owner, "PartnerLeft", projectId, targetUserId, reason)
	end
end)

local modelPhoto = JobModelPhoto.new(Jobs, {
	resolve = function(player, modelPlayer)
		if modelPlayer then
			return modelPlayer.Character
		end
		return JobTargets.resolve(workspace, "Model", player.UserId)
	end,
	create = function(player, modelPlayer)
		if modelPlayer then
			if not collaboration.isNearby(player, modelPlayer) then
				return nil, "distance"
			end
			local project = Jobs.get(player)
			return prepareFriendTarget(modelPlayer, project and project.kind)
		end
		return createModelTarget(player)
	end,
	setPose = function(target, pose)
		target:SetAttribute(NpcScript.POSE_ATTRIBUTE, pose)
	end,
	destroy = function(player, target, modelPlayer)
		if modelPlayer then
			releaseFriendTarget(target)
		else
			releaseModelTarget(player, target)
		end
	end,
	measure = measureModelPhoto,
}, scoreComposition)

Jobs.onChanged(send)
Players.PlayerRemoving:Connect(function(leavingPlayer)
	collaboration.playerRemoving(leavingPlayer)
	modelPhoto.releaseForModel(leavingPlayer)
	Jobs.leave(leavingPlayer)
end)

remote.OnServerEvent:Connect(function(player, action, id, confirmed, selectedModelUserId)
	if player.Parent ~= Players then
		return
	end
	if action == "StartModelPhoto" then
		local requestId = confirmed
		local ok, reason = false, "invalid"
		local selectedUserId
		if type(requestId) == "string" and #requestId > 0 and #requestId <= 64 then
			local modelPlayer
			if selectedModelUserId ~= nil then
				if type(selectedModelUserId) == "number" and selectedModelUserId % 1 == 0 then
					modelPlayer = collaboration.partner(player, id)
					if not modelPlayer or modelPlayer.UserId ~= selectedModelUserId then
						reason = "consent"
					end
				else
					reason = "consent"
				end
			end
			if selectedModelUserId == nil or modelPlayer then
				local started, targetOrReason = modelPhoto.start(player, id, modelPlayer)
				ok = started
				reason = if started then nil else targetOrReason
				selectedUserId = if started and modelPlayer then modelPlayer.UserId else nil
			end
		end
		remote:FireClient(player, Jobs.get(player), "ModelStart", requestId, ok, reason, selectedUserId)
		return
	elseif action == "StopModelPhoto" then
		modelPhoto.release(player, id)
		return
	elseif action == "Accept" then
		if Jobs.accept(
			player,
			player:GetAttribute(Rupiah.STATUS_ATTRIBUTE),
			id,
			player:GetAttribute(Rupiah.REPUTATION_ATTRIBUTE)
		) then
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

collaborationRemote.OnServerEvent:Connect(function(player, action, projectId, value)
	if player.Parent ~= Players then
		return
	end
	if action == "Invite" then
		if type(value) ~= "number" or value % 1 ~= 0 or type(projectId) ~= "number" then
			return
		end
		local target = Players:GetPlayerByUserId(value)
		local invitation, reason = collaboration.invite(player, target, projectId)
		if not invitation then
			local messages = {
				project = "Simpan dua foto objek sebelum mengundang model.",
				distance = "Ajak teman yang berdiri di dekatmu di lokasi foto model.",
				busy = "Teman itu sedang menerima undangan lain.",
				pending = "Tunggu jawaban undangan sebelumnya.",
			}
			collaborationRemote:FireClient(player, "Status", projectId, messages[reason] or "Teman belum bisa diundang.")
			return
		end
		collaborationRemote:FireClient(target, "Incoming", invitation.token, player.DisplayName, projectId, invitation.eligible, invitation.cooldown)
		collaborationRemote:FireClient(player, "Status", projectId, `Undangan dikirim ke {target.DisplayName}.`)
	elseif action == "Respond" then
		local token = projectId
		local accept = value
		if type(token) ~= "string" or type(accept) ~= "boolean" then
			return
		end
		local owner, response, eligible, cooldown = collaboration.respond(player, token, accept)
		if not owner or owner.Parent ~= Players then
			return
		end
		local project = Jobs.get(owner)
		local activeProjectId = project and project.id
		if response == "accepted" and activeProjectId then
			collaborationRemote:FireClient(owner, "Partner", activeProjectId, player.UserId, player.DisplayName, eligible, cooldown)
			collaborationRemote:FireClient(player, "RoleStarted", owner.DisplayName, activeProjectId)
		elseif response == "declined" then
			collaborationRemote:FireClient(owner, "Status", activeProjectId, `{player.DisplayName} menolak undangan.`)
		else
			collaborationRemote:FireClient(owner, "Status", activeProjectId, "Undangan kedaluwarsa atau kalian sudah terlalu jauh.")
		end
	elseif action == "Leave" then
		local owner, activeProjectId = collaboration.endPartner(player)
		if owner and activeProjectId then
			modelPhoto.release(owner, activeProjectId)
		end
	end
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
		local ok, reason, score, modelUserId = modelPhoto.save(player, projectId, frame)
		if ok then
			local modelPlayer = if modelUserId then Players:GetPlayerByUserId(modelUserId) else nil
			local paid, paymentReason, cooldown = collaboration.photoSaved(player, projectId, modelPlayer)
			local photographerBonus = collaboration.bonusFor(player, projectId)
			if paid then
				collaborationRemote:FireClient(player, "Status", projectId, "Model menerima Rp8.000. Bonus fotografer aktif selama foto ini tetap dipakai.")
			elseif photographerBonus > 0 then
				collaborationRemote:FireClient(player, "Status", projectId, "Foto model yang sudah dibayar tetap dipakai; bonus fotografer Rp8.000 masih aktif.")
			elseif modelPlayer and paymentReason == "data" then
				collaborationRemote:FireClient(player, "Status", projectId, "Foto tersimpan, tetapi saldo model belum siap untuk bonus.")
			elseif modelPlayer and cooldown and cooldown > 0 then
				collaborationRemote:FireClient(player, "Status", projectId, `Cooldown teman ini masih {math.ceil(cooldown)} detik; foto tetap tersimpan tanpa bonus.`)
			elseif modelPlayer then
				collaborationRemote:FireClient(player, "Status", projectId, "Foto tersimpan. Hanya satu model menerima bayaran per proyek; foto ini belum mendapat bonus fotografer.")
			else
				collaborationRemote:FireClient(player, "Status", projectId, "Foto NPC tersimpan. Bonus fotografer tidak aktif untuk foto akhir ini.")
			end
		end
		reply(ok, reason, score)
		return
	end
	local project = Jobs.get(player)
	local limits = JobTargets.limits[objective]
	if not project or project.id ~= projectId or not limits or not table.find(project.objectives, objective) then
		reply(false, "project")
		return
	end
	if not validFrame(player, frame) then
		reply(false, "camera")
		return
	end
	local target = JobTargets.resolve(workspace, objective)
	if not target or not (target:IsA("BasePart") or target:IsA("Model")) then
		reply(false, "object")
		return
	end
	local cameraFrame, fov, aspect = frame.camera, frame.fov, frame.aspect
	local origin = cameraFrame.Position
	local center = JobTargets.center(target, objective)
	local distance = (center - origin).Magnitude
	if distance < limits[1] or distance > limits[2] then
		reply(false, if distance < limits[1] then "near" else "far")
		return
	end
	local samples = {}
	local parts = if target:IsA("BasePart") then { target } else target:GetDescendants()
	local clearCount = 0
	local params = JobSight.params({ player.Character })
	for _, part in parts do
		if part:IsA("BasePart") then
			for _, corner in CORNERS do
				local point = part.CFrame:PointToWorldSpace(corner * part.Size / 2)
				table.insert(samples, cameraFrame:PointToObjectSpace(point))
				if JobSight.canSee(origin, point, params, target) then
					clearCount += 1
				end
			end
		end
	end
	if #samples == 0 then
		reply(false, "object")
		return
	end
	if clearCount == 0 then
		reply(false, "blocked")
		return
	end
	local score = scoreComposition(objective, fov, aspect, cameraFrame:PointToObjectSpace(center), samples, clearCount)
	if not score or not Jobs.save(player, projectId, objective, score) then
		reply(false, "composition")
		return
	end
	reply(true, nil, score)
end)

remote.Parent = ReplicatedStorage
collaborationRemote.Parent = ReplicatedStorage
