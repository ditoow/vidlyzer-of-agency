local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Jobs = require(script.Parent.Jobs)
local JobEditorAccess = require(script.Parent.JobEditorAccess)
local EconomyService = require(script.Parent.EconomyService)
local JobSubmission = require(script.Parent.JobSubmission)
local JobCollaboration = require(script.Parent.JobCollaborationService)
local JobEditing = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("JobEditing"))
local submission = JobSubmission.new(Jobs, EconomyService, JobEditing, JobCollaboration)

local remote = ReplicatedStorage:FindFirstChild("VidlyJobEditor")
if not remote then
	remote = Instance.new("RemoteEvent")
	remote.Name = "VidlyJobEditor"
	remote.Parent = ReplicatedStorage
end

local activeEditors = {}

local function rootPart(player)
	local character = player.Character
	return character and character:FindFirstChild("HumanoidRootPart")
end

local function closeEditor(player, reason)
	local active = activeEditors[player]
	if not active then
		return
	end
	activeEditors[player] = nil
	if player.Parent == Players then
		remote:FireClient(player, "Close", active.projectId, reason)
	end
end

local function activate(player, computerId, anchor)
	if player.Parent ~= Players or not anchor:IsDescendantOf(workspace) then
		return
	end
	local root = rootPart(player)
	local distance = if root then (root.Position - anchor.Position).Magnitude else math.huge
	local project = Jobs.get(player)
	local valid, reason = JobEditorAccess.validate(project, if project then project.id else nil, computerId, distance)
	if not valid then
		remote:FireClient(player, "Unavailable", nil, reason)
		return
	end

	local existing = activeEditors[player]
	if existing and existing.projectId == project.id then
		return
	end
	activeEditors[player] = { projectId = project.id, anchor = anchor }
	remote:FireClient(player, "Open", project.id, computerId)
end

local function inStudio(model)
	local ancestor = model.Parent
	while ancestor and ancestor ~= workspace do
		if ancestor.Name == "04 Studio" then
			return true
		end
		ancestor = ancestor.Parent
	end
	return false
end

local function promptAnchor(model)
	local desk = model:FindFirstChild("Oak desktop", true)
	if desk and desk:IsA("BasePart") then
		return desk
	end
	local display = model:FindFirstChild("Display", true)
	return if display and display:IsA("BasePart") then display else nil
end

-- The generator groups the stations under 04 Studio. Live place hierarchy is not Rojo-managed.
local anchors = {}
for _, item in workspace:GetDescendants() do
	local computerId = item.Name
	if item:IsA("Model") and inStudio(item) and JobEditorAccess.computers[computerId] and not anchors[computerId] then
		local anchor = promptAnchor(item)
		if anchor then
			anchors[computerId] = anchor
			local prompt = anchor:FindFirstChild("VidlyJobEditorPrompt")
			if prompt and not prompt:IsA("ProximityPrompt") then
				prompt:Destroy()
				prompt = nil
			end
			if not prompt then
				prompt = Instance.new("ProximityPrompt")
				prompt.Name = "VidlyJobEditorPrompt"
				prompt.ActionText = "Edit foto"
				prompt.ObjectText = "Komputer Studio"
				prompt.HoldDuration = 0
				prompt.MaxActivationDistance = JobEditorAccess.maxDistance
				prompt.RequiresLineOfSight = false
				prompt.Parent = anchor
			end
			if prompt:IsA("ProximityPrompt") then
				prompt.Triggered:Connect(function(player)
					activate(player, computerId, anchor)
				end)
			end
		end
	end
end

for computerId in JobEditorAccess.computers do
	if not anchors[computerId] then
		warn(`[Vidly Jobs] Tidak menemukan anchor komputer "{computerId}" di model 04 Studio; prompt editor tidak aktif di Studio sampai hierarki map diverifikasi.`)
	end
end

Jobs.onChanged(function(player, project)
	local active = activeEditors[player]
	if active and (not project or project.id ~= active.projectId) then
		closeEditor(player, "project")
	end
end)

remote.OnServerEvent:Connect(function(player, action, projectId, draft)
	if player.Parent ~= Players then
		return
	end
	local active = activeEditors[player]
	if action == "Close" then
		if active and active.projectId == projectId then
			activeEditors[player] = nil
		end
		return
	end
	if action ~= "Submit" then
		return
	end
	if not active or active.projectId ~= projectId then
		remote:FireClient(player, "Unavailable", projectId, "computer")
		return
	end
	local root = rootPart(player)
	local anchor = active.anchor
	if not root or not anchor or not anchor:IsDescendantOf(workspace)
		or (root.Position - anchor.Position).Magnitude > JobEditorAccess.maxDistance
	then
		closeEditor(player, "distance")
		return
	end
	local result, reason = submission:submit(player, projectId, draft)
	if not result then
		remote:FireClient(player, "Unavailable", projectId, reason)
		return
	end
	remote:FireClient(player, "Result", projectId, result)
end)
Players.PlayerRemoving:Connect(function(player)
	activeEditors[player] = nil
end)

local elapsed = 0
RunService.Heartbeat:Connect(function(deltaTime)
	elapsed += deltaTime
	if elapsed < 0.25 then
		return
	end
	elapsed = 0
	for player, active in activeEditors do
		local project = Jobs.get(player)
		local root = rootPart(player)
		local anchor = active.anchor
		local stillNear = root and anchor:IsDescendantOf(workspace)
			and (root.Position - anchor.Position).Magnitude <= JobEditorAccess.maxDistance
		if not project or project.id ~= active.projectId then
			closeEditor(player, "project")
		elseif not stillNear then
			closeEditor(player, "distance")
		end
	end
end)
