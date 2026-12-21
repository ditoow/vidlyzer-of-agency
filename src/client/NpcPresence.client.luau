--!strict
-- Tampilan NPC di sisi pemain: bubble chat dan gerak tubuh saat duduk.
-- Server hanya mengirim atribut; pose dihitung di sini supaya halus dan hemat jaringan.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TextChatService = game:GetService("TextChatService")

local NpcScript = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("NpcScript"))

local POSE_DISTANCE = 140
local BLEND_SPEED = 7

-- Bubble chat ------------------------------------------------------------------------------

local speakers: { [Instance]: RBXScriptConnection } = {}

local function watchSpeaker(model: Instance)
	if speakers[model] then
		return
	end
	speakers[model] = model:GetAttributeChangedSignal(NpcScript.SAY_ATTRIBUTE):Connect(function()
		local value = model:GetAttribute(NpcScript.SAY_ATTRIBUTE)
		local head = model:FindFirstChild("Head")
		if typeof(value) == "string" and head then
			local text = string.gsub(value, "^%d+|", "")
			TextChatService:DisplayBubble(head, text)
		end
	end)
end

CollectionService:GetInstanceAddedSignal(NpcScript.SPEAKER_TAG):Connect(watchSpeaker)
CollectionService:GetInstanceRemovedSignal(NpcScript.SPEAKER_TAG):Connect(function(model)
	if speakers[model] then
		speakers[model]:Disconnect()
		speakers[model] = nil
	end
end)
for _, model in CollectionService:GetTagged(NpcScript.SPEAKER_TAG) do
	watchSpeaker(model)
end

-- Pose -------------------------------------------------------------------------------------

local JOINT_PARTS = {
	Waist = "UpperTorso",
	Neck = "Head",
	LeftShoulder = "LeftUpperArm",
	LeftElbow = "LeftLowerArm",
	LeftWrist = "LeftHand",
	RightShoulder = "RightUpperArm",
	RightElbow = "RightLowerArm",
	RightWrist = "RightHand",
}
local R6_JOINTS = {
	Waist = { "HumanoidRootPart", "RootJoint" },
	Neck = { "Torso", "Neck" },
	LeftShoulder = { "Torso", "Left Shoulder" },
	RightShoulder = { "Torso", "Right Shoulder" },
}

type Pose = { [string]: CFrame }
type Joint = Motor6D | AnimationConstraint

local function ang(x: number, y: number?, z: number?): CFrame
	return CFrame.Angles(math.rad(x), math.rad(y or 0), math.rad(z or 0))
end

-- Sudut positif mengangkat lengan ke depan; leher negatif menunduk.
local poses: { [string]: (number) -> Pose } = {
	Type = function(t)
		return {
			Waist = ang(-5),
			Neck = ang(-6 + math.sin(t * 0.6) * 3, math.sin(t * 0.35) * 9),
			LeftShoulder = ang(38, 0, 6),
			LeftElbow = ang(48),
			LeftWrist = ang(math.sin(t * 13) * 7, math.sin(t * 3) * 6),
			RightShoulder = ang(38, 0, -6),
			RightElbow = ang(48),
			RightWrist = ang(math.sin(t * 11 + 2) * 7, math.sin(t * 2.6) * 6),
		}
	end,
	Talk = function(t)
		return {
			Waist = ang(-4, math.sin(t * 1.1) * 4),
			Neck = ang(math.sin(t * 3.4) * 4, math.sin(t * 1.3) * 7),
			LeftShoulder = ang(24, 0, 4),
			LeftElbow = ang(56),
			RightShoulder = ang(34 + math.sin(t * 2.7) * 11, 0, 8 + math.sin(t * 1.9) * 9),
			RightElbow = ang(72 + math.sin(t * 3.3) * 16),
			RightWrist = ang(0, math.sin(t * 3) * 18),
		}
	end,
	Listen = function(t)
		return {
			Waist = ang(-3),
			Neck = ang(math.max(0, math.sin(t * 1.2)) * math.sin(t * 6) * 6, math.sin(t * 0.5) * 5),
			LeftShoulder = ang(26, 0, 6),
			LeftElbow = ang(50),
			RightShoulder = ang(26, 0, -6),
			RightElbow = ang(50),
		}
	end,
	Relax = function(t)
		return {
			Waist = ang(2 + math.sin(t * 1.2)),
			Neck = ang(math.sin(t * 0.5) * 4, math.sin(t * 0.31) * 22),
		}
	end,
	Watch = function(t)
		return {
			Waist = ang(8 + math.sin(t * 1.2)),
			Neck = ang(3 + math.sin(t * 0.7) * 2, math.sin(t * 0.27) * 5),
		}
	end,
	WatchCup = function(t)
		-- Sesekali menyeruput kopi.
		local sip = math.clamp(math.sin(t * 0.42) * 6 - 4.6, 0, 1)
		local shoulder, elbow = 22 + sip * 30, 66 + sip * 46
		return {
			Waist = ang(8 + math.sin(t * 1.2)),
			Neck = ang(3 + sip * 5, math.sin(t * 0.27) * 5 * (1 - sip)),
			RightShoulder = ang(shoulder, 0, -sip * 12),
			RightElbow = ang(elbow),
			RightWrist = ang(90 - shoulder - elbow + sip * 22),
		}
	end,
	Read = function(t)
		return {
			Waist = ang(3),
			Neck = ang(-16 + math.sin(t * 0.8) * 2, math.sin(t * 0.9) * 8),
			LeftShoulder = ang(30, -24, 8),
			LeftElbow = ang(66),
			LeftWrist = ang(28),
			RightShoulder = ang(30, 16, -8),
			RightElbow = ang(66),
			RightWrist = ang(34),
		}
	end,
}

type Blend = { weight: number, target: CFrame }
type Rig = { offset: number, blends: { [string]: Blend }, joints: { [string]: Joint } }
local rigs: { [Instance]: Rig } = {}

CollectionService:GetInstanceRemovedSignal(NpcScript.CHARACTER_TAG):Connect(function(model)
	rigs[model] = nil
end)

local function rigFor(model: Instance): Rig
	local rig = rigs[model]
	if not rig then
		rig = { offset = math.random() * 60, blends = {}, joints = {} }
		rigs[model] = rig
	end
	return rig
end

-- Avatar baru memakai AnimationConstraint, rig lama memakai Motor6D; keduanya punya Transform.
local function findJoint(model: Instance, rig: Rig, name: string): Joint?
	local cached = rig.joints[name]
	if cached and cached.Parent then
		return cached
	end
	local part = model:FindFirstChild(JOINT_PARTS[name])
	local found = part and part:FindFirstChild(name)
	if not found then
		local r6 = R6_JOINTS[name]
		local r6Part = r6 and model:FindFirstChild(r6[1])
		found = r6Part and r6Part:FindFirstChild(r6[2])
	end
	if found and (found:IsA("Motor6D") or found:IsA("AnimationConstraint")) then
		rig.joints[name] = found
		return found
	end
	return nil
end

local function applyPose(model: Instance, rig: Rig, pose: Pose, blend: number)
	for name in JOINT_PARTS do
		local target = pose[name]
		local state = rig.blends[name]
		if not state then
			if not target then
				continue
			end
			state = { weight = 0, target = target }
			rig.blends[name] = state
		end
		state.weight += ((if target then 1 else 0) - state.weight) * blend
		if target then
			state.target = state.target:Lerp(target, blend)
		end
		local joint = findJoint(model, rig, name)
		if joint and state.weight > 0.01 then
			joint.Transform = joint.Transform:Lerp(state.target, state.weight)
		end
	end
end

RunService.PreSimulation:Connect(function(deltaTime)
	local camera = workspace.CurrentCamera
	if not camera then
		return
	end
	local blend = 1 - math.exp(-BLEND_SPEED * deltaTime)
	for _, model in CollectionService:GetTagged(NpcScript.CHARACTER_TAG) do
		local humanoid = model:FindFirstChildOfClass("Humanoid")
		local animator = humanoid and humanoid:FindFirstChildOfClass("Animator")
		if not animator or animator.EvaluationThrottled or not model:IsA("Model") then
			continue
		end
		if (model:GetPivot().Position - camera.CFrame.Position).Magnitude > POSE_DISTANCE then
			continue
		end
		local rig = rigFor(model)
		local poseName = model:GetAttribute(NpcScript.POSE_ATTRIBUTE)
		local build = if typeof(poseName) == "string" then poses[poseName] else nil
		local pose = if build then build(os.clock() + rig.offset) else {}
		if humanoid.RigType == Enum.HumanoidRigType.R6 and pose.RightShoulder and pose.RightElbow then
			pose = table.clone(pose)
			pose.RightShoulder = pose.RightShoulder * pose.RightElbow
			pose.RightElbow = nil
		end
		applyPose(model, rig, pose, blend)
	end
end)
