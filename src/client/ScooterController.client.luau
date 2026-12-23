--!strict
-- Kontrol skuter listrik di sisi klien: tekan E untuk naik/turun skuter, Shift untuk boost,
-- dilengkapi animasi pegang stang (R15 Motor6D & AnimationConstraint) dan indikator HUD ringkas.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TextChatService = game:GetService("TextChatService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local FlyConfig = require(Shared:WaitForChild("FlyConfig"))
local ScooterConfig = require(Shared:WaitForChild("ScooterConfig"))

local remote = ReplicatedStorage:WaitForChild(ScooterConfig.REMOTE_NAME) :: RemoteEvent
local localPlayer = Players.LocalPlayer

type Joint = Motor6D | AnimationConstraint

local JOINT_PARTS: { [string]: string } = {
	Waist = "UpperTorso",
	LeftShoulder = "LeftUpperArm",
	RightShoulder = "RightUpperArm",
	LeftElbow = "LeftLowerArm",
	RightElbow = "RightLowerArm",
	LeftHip = "LeftUpperLeg",
	RightHip = "RightUpperLeg",
	LeftKnee = "LeftLowerLeg",
	RightKnee = "RightLowerLeg",
}

local function createAction(context: InputContext, name: string, keys: { Enum.KeyCode }): InputAction
	local action = Instance.new("InputAction")
	action.Name = name
	action.Type = Enum.InputActionType.Bool
	action.Parent = context
	for _, key in keys do
		local binding = Instance.new("InputBinding")
		binding.KeyCode = key
		binding.Parent = action
	end
	return action
end

local inputContext = Instance.new("InputContext")
inputContext.Name = "ScooterContext"
inputContext.Parent = ReplicatedStorage

local toggleAction = createAction(inputContext, "ScooterToggle", { Enum.KeyCode.E, Enum.KeyCode.ButtonY })
local boostAction = createAction(inputContext, "ScooterBoost", { Enum.KeyCode.LeftShift, Enum.KeyCode.ButtonL3 })

local function isTyping(): boolean
	if UserInputService:GetFocusedTextBox() then
		return true
	end
	local config = TextChatService:FindFirstChildOfClass("ChatInputBarConfiguration")
	return config ~= nil and config.IsFocused
end

local riding = false
local currentSpeed = ScooterConfig.WALK_SPEED
local savedWalkSpeed = ScooterConfig.WALK_SPEED
local lastYaw = 0
local bankAngle = 0
local activeJointCache: { [Model]: { [string]: Joint } } = {}

local hudLabel: TextLabel? = nil
local hudButton: TextButton? = nil

local function buildHud()
	local playerGui = localPlayer:WaitForChild("PlayerGui")
	local gui = Instance.new("ScreenGui")
	gui.Name = "VidlyScooterHud"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Parent = playerGui

	local button = Instance.new("TextButton")
	button.Name = "ScooterPill"
	button.AnchorPoint = Vector2.new(0.5, 1)
	button.Position = UDim2.new(0.5, 0, 1, -18)
	button.Size = UDim2.fromOffset(216, 36)
	button.BackgroundColor3 = Color3.fromHex("1E242B")
	button.BackgroundTransparency = 0.22
	button.Text = ""
	button.AutoButtonColor = true
	button.Parent = gui

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(1, 0)
	corner.Parent = button

	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromHex("C4F135")
	stroke.Thickness = 1.4
	stroke.Transparency = 0.45
	stroke.Parent = button

	local label = Instance.new("TextLabel")
	label.Name = "Caption"
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.FontFace = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Bold, Enum.FontStyle.Normal)
	label.TextSize = 13
	label.TextColor3 = Color3.fromHex("F6F8FA")
	label.Text = "[E] Naik Skuter"
	label.Parent = button

	button.Activated:Connect(function()
		if localPlayer:GetAttribute(FlyConfig.ENABLED) == true then
			return
		end
		remote:FireServer("Toggle")
	end)

	hudLabel = label
	hudButton = button
end

local function updateHud(speedValue: number)
	local button = hudButton
	local label = hudLabel
	if not button or not label then
		return
	end
	local flyOn = localPlayer:GetAttribute(FlyConfig.ENABLED) == true
	button.Visible = not flyOn
	if riding then
		button.BackgroundColor3 = Color3.fromHex("1C3B31")
		label.Text = string.format("[E] Turun Skuter  ·  %d stud/s", math.round(speedValue))
	else
		button.BackgroundColor3 = Color3.fromHex("1E242B")
		label.Text = "[E] Naik Skuter"
	end
end

local function findJoint(character: Model, name: string): Joint?
	local cache = activeJointCache[character]
	if not cache then
		cache = {}
		activeJointCache[character] = cache
	end
	local cached = cache[name]
	if cached and cached.Parent then
		return cached
	end
	local part = character:FindFirstChild(JOINT_PARTS[name])
	local found = part and part:FindFirstChild(name)
	if found and (found:IsA("Motor6D") or found:IsA("AnimationConstraint")) then
		cache[name] = found
		return found
	end
	return nil
end

local function applyRiderPose(character: Model, speedFraction: number, lean: number)
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local animator = humanoid and humanoid:FindFirstChildOfClass("Animator")
	if animator and animator.EvaluationThrottled then
		return
	end
	local function set(name: string, cf: CFrame)
		local joint = findJoint(character, name)
		if joint then
			joint.Transform = cf
		end
	end

	set("Waist", CFrame.Angles(-0.14 - speedFraction * 0.12, 0, lean * 0.55))
	set("LeftShoulder", CFrame.Angles(0.95, -0.10, -0.06))
	set("RightShoulder", CFrame.Angles(0.95, 0.10, 0.06))
	set("LeftElbow", CFrame.Angles(0.24, 0, 0))
	set("RightElbow", CFrame.Angles(0.24, 0, 0))
	set("LeftHip", CFrame.Angles(0.18, 0, 0.04))
	set("RightHip", CFrame.Angles(-0.16, 0, -0.04))
	set("LeftKnee", CFrame.Angles(-0.18, 0, 0))
	set("RightKnee", CFrame.Angles(-0.22, 0, 0))
end

local function clearPose(character: Model?)
	if not character then
		return
	end
	local cache = activeJointCache[character]
	if cache then
		for _, joint in cache do
			if joint.Parent then
				joint.Transform = CFrame.new()
			end
		end
		activeJointCache[character] = nil
	end
end

local function refreshLocalState()
	local active = localPlayer:GetAttribute(ScooterConfig.ACTIVE_ATTRIBUTE) == true
	local character = localPlayer.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")

	if active and not riding then
		riding = true
		if humanoid then
			savedWalkSpeed = humanoid.WalkSpeed
			currentSpeed = math.max(ScooterConfig.MIN_MOVE_SPEED, humanoid.WalkSpeed)
		end
	elseif not active and riding then
		riding = false
		bankAngle = 0
		if humanoid then
			humanoid.WalkSpeed = savedWalkSpeed
		end
		clearPose(character)
	end
	updateHud(0)
end

toggleAction.Pressed:Connect(function()
	if isTyping() or localPlayer:GetAttribute(FlyConfig.ENABLED) == true then
		return
	end
	local character = localPlayer.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.Health <= 0 or humanoid.SeatPart ~= nil then
		return
	end
	remote:FireServer("Toggle")
end)

RunService.PreSimulation:Connect(function(dt: number)
	if riding then
		local character = localPlayer.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if humanoid and root and root:IsA("BasePart") and humanoid.Health > 0 then
			local moving = humanoid.MoveDirection.Magnitude > 0.05
			local boosting = not isTyping() and boostAction:GetState() == true
			local targetTop = if boosting then ScooterConfig.BOOST_SPEED else ScooterConfig.CRUISE_SPEED
			local targetSpeed = if moving then targetTop else ScooterConfig.MIN_MOVE_SPEED
			local rate = if targetSpeed >= currentSpeed then ScooterConfig.ACCELERATION else ScooterConfig.DECELERATION
			currentSpeed += (targetSpeed - currentSpeed) * (1 - math.exp(-rate * dt))
			humanoid.WalkSpeed = currentSpeed

			local flatVel = Vector3.new(root.AssemblyLinearVelocity.X, 0, root.AssemblyLinearVelocity.Z)
			local actualSpeed = flatVel.Magnitude
			local yaw = math.atan2(-root.CFrame.LookVector.X, -root.CFrame.LookVector.Z)
			local dYaw = (yaw - lastYaw + math.pi) % (2 * math.pi) - math.pi
			lastYaw = yaw
			local turnRate = math.clamp(dYaw / math.max(dt, 1 / 240), -5, 5)
			local speedFrac = math.clamp(actualSpeed / ScooterConfig.CRUISE_SPEED, 0, 1)
			local targetBank = math.clamp(turnRate * 0.08, -0.26, 0.26) * speedFrac
			bankAngle += (targetBank - bankAngle) * (1 - math.exp(-8 * dt))

			updateHud(actualSpeed)
		end
	end

	for _, plr in Players:GetPlayers() do
		local char = plr.Character
		if char then
			if plr:GetAttribute(ScooterConfig.ACTIVE_ATTRIBUTE) == true then
				local root = char:FindFirstChild("HumanoidRootPart")
				local frac = 0
				if root and root:IsA("BasePart") then
					local flat = Vector3.new(root.AssemblyLinearVelocity.X, 0, root.AssemblyLinearVelocity.Z)
					frac = math.clamp(flat.Magnitude / ScooterConfig.CRUISE_SPEED, 0, 1)
				end
				local lean = if plr == localPlayer then bankAngle else 0
				applyRiderPose(char, frac, lean)
			elseif activeJointCache[char] then
				clearPose(char)
			end
		end
	end
end)

localPlayer:GetAttributeChangedSignal(ScooterConfig.ACTIVE_ATTRIBUTE):Connect(refreshLocalState)
localPlayer:GetAttributeChangedSignal(FlyConfig.ENABLED):Connect(function()
	updateHud(0)
end)
localPlayer.CharacterAdded:Connect(function()
	riding = false
	bankAngle = 0
	refreshLocalState()
end)
Players.PlayerRemoving:Connect(function(plr)
	if plr.Character then
		activeJointCache[plr.Character] = nil
	end
end)

buildHud()
refreshLocalState()
