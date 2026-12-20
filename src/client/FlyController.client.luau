--!strict
-- Terbang untuk pemain sendiri. Server hanya memberi izin lewat atribut FlyEnabled (perintah /fly);
-- selama izin aktif, tombol E menukar antara terbang dan berjalan biasa.
--
-- Gerak mengikuti kamera: dorong maju sambil menengadah untuk naik. Space naik, Shift/Ctrl turun.
-- Badan miring ke arah gerak, melayang pelan saat diam, dan sedikit miring di tikungan.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TextChatService = game:GetService("TextChatService")
local UserInputService = game:GetService("UserInputService")

local FlyConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("FlyConfig"))

local player = Players.LocalPlayer

local ACCELERATION = 3.2 -- makin besar makin cepat mencapai kecepatan tujuan
local BRAKING = 2.6 -- sedikit lebih lambat dari akselerasi, supaya ada rasa meluncur
local MAX_TILT = math.rad(66)
local TILT_RATE = 5
local BANK_RATE = 6
local BANK_STRENGTH = 0.14
local MAX_BANK = math.rad(28)
local TURN_THRESHOLD = 3 -- stud/detik; di bawah ini badan tidak berputar mengikuti arah
local HOVER_BOB = 1.1 -- stud/detik naik turun saat melayang
local HOVER_RATE = 1.7

type Joint = Motor6D | AnimationConstraint

type Flight = {
	root: BasePart,
	humanoid: Humanoid,
	attachment: Attachment,
	velocity: LinearVelocity,
	align: AlignOrientation,
	connection: RBXScriptConnection,
	joints: { [string]: Joint },
	smoothed: Vector3,
	facing: Vector3,
	lastAngle: number,
	tilt: number,
	bank: number,
}

local JOINT_PARTS = {
	Waist = "UpperTorso",
	Neck = "Head",
	LeftShoulder = "LeftUpperArm",
	RightShoulder = "RightUpperArm",
	LeftElbow = "LeftLowerArm",
	RightElbow = "RightLowerArm",
	LeftHip = "LeftUpperLeg",
	RightHip = "RightUpperLeg",
	LeftKnee = "LeftLowerLeg",
	RightKnee = "RightLowerLeg",
}

-- Input -------------------------------------------------------------------------------------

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

local context = Instance.new("InputContext")
context.Name = "FlyContext"
context.Parent = ReplicatedStorage
local toggleAction = createAction(context, "FlyToggle", { Enum.KeyCode.E, Enum.KeyCode.ButtonY })
local upAction = createAction(context, "FlyUp", { Enum.KeyCode.Space, Enum.KeyCode.ButtonA })
local downAction =
	createAction(context, "FlyDown", { Enum.KeyCode.LeftShift, Enum.KeyCode.LeftControl, Enum.KeyCode.ButtonB })

local function isTyping(): boolean
	if UserInputService:GetFocusedTextBox() then
		return true
	end
	local config = TextChatService:FindFirstChildOfClass("ChatInputBarConfiguration")
	return config ~= nil and config.IsFocused
end

-- Terbang -----------------------------------------------------------------------------------

local flight: Flight? = nil
local permitted = false

local function findJoint(model: Instance, current: Flight, name: string): Joint?
	local cached = current.joints[name]
	if cached and cached.Parent then
		return cached
	end
	local part = model:FindFirstChild(JOINT_PARTS[name])
	local found = part and part:FindFirstChild(name)
	if found and (found:IsA("Motor6D") or found:IsA("AnimationConstraint")) then
		current.joints[name] = found
		return found
	end
	return nil
end

local function setJoint(current: Flight, name: string, transform: CFrame)
	local character = player.Character
	if not character then
		return
	end
	local joint = findJoint(character, current, name)
	if joint then
		joint.Transform = transform
	end
end

-- Sudut dalam radian. Tanda tiap sendi disetel menurut arah putar R15.
local function pose(current: Flight, now: number, speedFraction: number)
	local hover = 1 - speedFraction
	local sway = math.sin(now * HOVER_RATE)
	local arms = CFrame.Angles
	setJoint(current, "Neck", arms(current.tilt * 0.75, 0, 0))
	setJoint(current, "Waist", arms(speedFraction * 0.14, 0, 0))
	setJoint(current, "LeftShoulder", arms(speedFraction * 0.3 + sway * 0.05 * hover, 0, 0.16 + hover * 0.14))
	setJoint(current, "RightShoulder", arms(speedFraction * 0.3 - sway * 0.05 * hover, 0, -0.16 - hover * 0.14))
	setJoint(current, "LeftElbow", arms(-0.12 - speedFraction * 0.2, 0, 0))
	setJoint(current, "RightElbow", arms(-0.12 - speedFraction * 0.2, 0, 0))
	setJoint(current, "LeftHip", arms(-speedFraction * 0.12 + sway * 0.04 * hover, 0, 0))
	setJoint(current, "RightHip", arms(-speedFraction * 0.12 - sway * 0.04 * hover, 0, 0))
	setJoint(current, "LeftKnee", arms(speedFraction * 0.3 + hover * 0.1, 0, 0))
	setJoint(current, "RightKnee", arms(speedFraction * 0.3 + hover * 0.1, 0, 0))
end

local function step(current: Flight, deltaTime: number)
	local camera = workspace.CurrentCamera
	if not camera then
		return
	end
	local speedAttribute = player:GetAttribute(FlyConfig.SPEED)
	local speed = if typeof(speedAttribute) == "number" then speedAttribute else FlyConfig.DEFAULT_SPEED
	local now = os.clock()

	-- MoveDirection sudah memuat keyboard, gamepad, dan joystick layar sentuh.
	local look = camera.CFrame.LookVector
	local move = current.humanoid.MoveDirection
	local flatLook = Vector3.new(look.X, 0, look.Z)
	local forward = 0
	if flatLook.Magnitude > 0.01 and move.Magnitude > 0.01 then
		forward = math.max(0, move:Dot(flatLook.Unit))
	end
	local typing = isTyping()
	local lift = if typing then 0 else (if upAction:GetState() then 1 else 0) - (if downAction:GetState() then 1 else 0)
	local direction = move + Vector3.new(0, look.Y * forward + lift, 0)
	if direction.Magnitude > 1 then
		direction = direction.Unit
	end

	local bob = Vector3.zero
	if direction.Magnitude < 0.05 then
		bob = Vector3.new(0, math.sin(now * HOVER_RATE) * HOVER_BOB, 0)
	end
	local target = direction * speed + bob
	local rate = if target.Magnitude >= current.smoothed.Magnitude then ACCELERATION else BRAKING
	current.smoothed = current.smoothed:Lerp(target, 1 - math.exp(-rate * deltaTime))
	current.velocity.VectorVelocity = current.smoothed

	-- Arah hadap hanya berubah saat benar-benar bergerak, supaya badan tidak berputar-putar saat melayang.
	local horizontal = Vector3.new(current.smoothed.X, 0, current.smoothed.Z)
	if horizontal.Magnitude > TURN_THRESHOLD then
		current.facing = horizontal.Unit
	end
	local fraction = math.clamp(horizontal.Magnitude / math.max(speed, 1), 0, 1)

	local angle = math.atan2(-current.facing.X, -current.facing.Z)
	local delta = (angle - current.lastAngle + math.pi) % (2 * math.pi) - math.pi
	current.lastAngle = angle
	local turnRate = math.clamp(delta / math.max(deltaTime, 1 / 240), -6, 6)
	local bankTarget = math.clamp(turnRate * BANK_STRENGTH, -MAX_BANK, MAX_BANK) * fraction
	current.bank += (bankTarget - current.bank) * (1 - math.exp(-BANK_RATE * deltaTime))
	current.tilt += (MAX_TILT * fraction ^ 0.85 - current.tilt) * (1 - math.exp(-TILT_RATE * deltaTime))

	current.align.CFrame = CFrame.lookAt(Vector3.zero, current.facing) * CFrame.Angles(-current.tilt, 0, current.bank)
	pose(current, now, fraction)
end

local function resetPose(current: Flight)
	for name in JOINT_PARTS do
		setJoint(current, name, CFrame.new())
	end
end

local function land()
	local current = flight
	if not current then
		return
	end
	flight = nil
	current.connection:Disconnect()
	resetPose(current)
	current.velocity:Destroy()
	current.align:Destroy()
	current.attachment:Destroy()
	if current.humanoid.Parent then
		current.humanoid.PlatformStand = false
		current.humanoid:ChangeState(Enum.HumanoidStateType.Freefall)
	end
end

local function takeOff()
	land()
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not root or not root:IsA("BasePart") or not humanoid or humanoid.Health <= 0 then
		return
	end

	local attachment = Instance.new("Attachment")
	attachment.Name = "FlyAttachment"
	attachment.Parent = root

	local velocity = Instance.new("LinearVelocity")
	velocity.Name = "FlyVelocity"
	velocity.Attachment0 = attachment
	velocity.RelativeTo = Enum.ActuatorRelativeTo.World
	velocity.MaxForce = math.huge
	velocity.VectorVelocity = Vector3.zero
	velocity.Parent = root

	local align = Instance.new("AlignOrientation")
	align.Name = "FlyOrientation"
	align.Mode = Enum.OrientationAlignmentMode.OneAttachment
	align.Attachment0 = attachment
	align.RigidityEnabled = false
	align.MaxTorque = math.huge
	align.MaxAngularVelocity = math.huge
	align.Responsiveness = 16
	align.CFrame = root.CFrame.Rotation
	align.Parent = root

	-- PlatformStand menghentikan animasi jalan/jatuh bawaan, jadi pose terbang sepenuhnya milik skrip ini.
	humanoid.PlatformStand = true

	local facing = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)
	facing = if facing.Magnitude > 0.01 then facing.Unit else Vector3.new(0, 0, -1)
	local created: Flight = {
		root = root,
		humanoid = humanoid,
		attachment = attachment,
		velocity = velocity,
		align = align,
		connection = nil :: any,
		joints = {},
		smoothed = Vector3.zero,
		facing = facing,
		lastAngle = math.atan2(-facing.X, -facing.Z),
		tilt = 0,
		bank = 0,
	}
	created.connection = RunService.PreSimulation:Connect(function(deltaTime)
		step(created, deltaTime)
	end)
	flight = created
end

local function refreshPermission()
	permitted = player:GetAttribute(FlyConfig.ENABLED) == true
	if permitted then
		takeOff()
	else
		land()
	end
end

toggleAction.Pressed:Connect(function()
	if not permitted or isTyping() then
		return
	end
	if flight then
		land()
	else
		takeOff()
	end
end)

player:GetAttributeChangedSignal(FlyConfig.ENABLED):Connect(refreshPermission)
player.CharacterAdded:Connect(function()
	land()
	refreshPermission()
end)
player.CharacterRemoving:Connect(land)
refreshPermission()

-- Pesan sistem untuk pemain ini saja ------------------------------------------------------------

player:GetAttributeChangedSignal(FlyConfig.NOTICE):Connect(function()
	local value = player:GetAttribute(FlyConfig.NOTICE)
	local channels = TextChatService:FindFirstChild("TextChannels")
	local system = channels and channels:FindFirstChild("RBXSystem")
	if typeof(value) == "string" and system and system:IsA("TextChannel") then
		system:DisplaySystemMessage((string.gsub(value, "^%d+|", "")))
	end
end)
