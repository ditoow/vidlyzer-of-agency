--!strict
-- Mengelola pemasangan model skuter listrik di server agar terlihat semua pemain.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local FlyConfig = require(Shared:WaitForChild("FlyConfig"))
local ScooterConfig = require(Shared:WaitForChild("ScooterConfig"))

local lastToggle: { [Player]: number } = {}
local characterConns: { [Player]: { RBXScriptConnection } } = {}

local function clearConnections(player: Player)
	local conns = characterConns[player]
	if conns then
		for _, conn in conns do
			conn:Disconnect()
		end
		characterConns[player] = nil
	end
end

local function makePart(
	parent: Instance,
	name: string,
	size: Vector3,
	color: Color3,
	material: Enum.Material,
	shape: Enum.PartType?
): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.Color = color
	part.Material = material
	part.Shape = shape or Enum.PartType.Block
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Anchored = false
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.Massless = true
	part.Parent = parent
	return part
end

local function weldTo(root: BasePart, part: BasePart, offset: CFrame)
	part.CFrame = root.CFrame * offset
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = root
	weld.Part1 = part
	weld.Parent = part
end

local function buildScooterModel(character: Model, root: BasePart, humanoid: Humanoid, baseHip: number): Model
	local model = Instance.new("Model")
	model.Name = ScooterConfig.MODEL_NAME

	local wheelRadius = 0.42
	local groundOffsetY = -(baseHip + ScooterConfig.DECK_LIFT + root.Size.Y * 0.5)
	local deckY = groundOffsetY + wheelRadius + 0.14
	local wheelY = groundOffsetY + wheelRadius

	local charcoal = Color3.fromHex("22262E")
	local slate = Color3.fromHex("3A414D")
	local alloy = Color3.fromHex("D2D8E0")
	local tire = Color3.fromHex("16181D")
	local accent = Color3.fromHex("3F8E67")
	local limeGlow = Color3.fromHex("C4F135")

	local deck = makePart(model, "Deck", Vector3.new(1.18, 0.16, 3.35), charcoal, Enum.Material.Metal)
	weldTo(root, deck, CFrame.new(0, deckY, -0.15))

	local grip = makePart(model, "GripTape", Vector3.new(0.96, 0.03, 2.85), tire, Enum.Material.SmoothPlastic)
	weldTo(root, grip, CFrame.new(0, deckY + 0.09, -0.05))

	for _, side in { -1, 1 } do
		local strip = makePart(model, "SideLED", Vector3.new(0.06, 0.07, 2.75), limeGlow, Enum.Material.Neon)
		weldTo(root, strip, CFrame.new(side * 0.60, deckY, -0.15))
	end

	for _, wheelZ in { -1.85, 1.55 } do
		local isFront = wheelZ < 0
		local wheel = makePart(
			model,
			if isFront then "FrontWheel" else "RearWheel",
			Vector3.new(0.28, wheelRadius * 2, wheelRadius * 2),
			tire,
			Enum.Material.SmoothPlastic,
			Enum.PartType.Cylinder
		)
		weldTo(root, wheel, CFrame.new(0, wheelY, wheelZ))

		local rim = makePart(
			model,
			if isFront then "FrontRim" else "RearRim",
			Vector3.new(0.30, wheelRadius * 1.05, wheelRadius * 1.05),
			alloy,
			Enum.Material.Metal,
			Enum.PartType.Cylinder
		)
		weldTo(root, rim, CFrame.new(0, wheelY, wheelZ))

		local fender = makePart(
			model,
			if isFront then "FrontFender" else "RearFender",
			Vector3.new(0.34, 0.10, 0.72),
			if isFront then accent else charcoal,
			Enum.Material.SmoothPlastic
		)
		weldTo(root, fender, CFrame.new(0, wheelY + wheelRadius + 0.08, wheelZ + if isFront then 0.08 else -0.08))
	end

	local tailLight = makePart(model, "TailLight", Vector3.new(0.28, 0.12, 0.08), Color3.fromHex("FF3838"), Enum.Material.Neon)
	weldTo(root, tailLight, CFrame.new(0, wheelY + wheelRadius + 0.10, 1.88))

	local neck = makePart(model, "Neck", Vector3.new(0.24, 0.95, 0.24), accent, Enum.Material.Metal)
	weldTo(root, neck, CFrame.new(0, deckY + 0.32, -1.68) * CFrame.Angles(math.rad(-28), 0, 0))

	local stemHeight = math.clamp(baseHip + 0.62, 2.2, 3.2)
	local stemTilt = math.rad(6)
	local stemBaseY = deckY + 0.35
	local stemTopY = stemBaseY + math.cos(stemTilt) * stemHeight
	local stemTopZ = -1.72 + math.sin(stemTilt) * stemHeight

	local stem = makePart(
		model,
		"Stem",
		Vector3.new(stemHeight, 0.18, 0.18),
		charcoal,
		Enum.Material.Metal,
		Enum.PartType.Cylinder
	)
	weldTo(
		root,
		stem,
		CFrame.new(0, (stemBaseY + stemTopY) * 0.5, (-1.72 + stemTopZ) * 0.5)
			* CFrame.Angles(stemTilt, 0, math.rad(90))
	)

	local headLamp = makePart(model, "Headlight", Vector3.new(0.28, 0.20, 0.16), Color3.fromHex("FFF5D6"), Enum.Material.Neon)
	weldTo(root, headLamp, CFrame.new(0, stemTopY - 0.24, stemTopZ - 0.14))
	local spot = Instance.new("SpotLight")
	spot.Face = Enum.NormalId.Front
	spot.Brightness = 1.6
	spot.Range = 24
	spot.Angle = 62
	spot.Color = Color3.fromHex("FFE8BD")
	spot.Shadows = false
	spot.Parent = headLamp

	local bar = makePart(
		model,
		"Handlebar",
		Vector3.new(2.45, 0.14, 0.14),
		slate,
		Enum.Material.Metal,
		Enum.PartType.Cylinder
	)
	weldTo(root, bar, CFrame.new(0, stemTopY, stemTopZ))

	for _, side in { -1, 1 } do
		local gripBar = makePart(
			model,
			"HandleGrip",
			Vector3.new(0.56, 0.19, 0.19),
			tire,
			Enum.Material.SmoothPlastic,
			Enum.PartType.Cylinder
		)
		weldTo(root, gripBar, CFrame.new(side * 0.96, stemTopY, stemTopZ))
	end

	local dash = makePart(model, "Dashboard", Vector3.new(0.46, 0.12, 0.28), charcoal, Enum.Material.SmoothPlastic)
	weldTo(root, dash, CFrame.new(0, stemTopY + 0.08, stemTopZ) * CFrame.Angles(math.rad(-22), 0, 0))

	local screen = makePart(model, "DashScreen", Vector3.new(0.36, 0.04, 0.20), Color3.fromHex("7DF2C8"), Enum.Material.Neon)
	weldTo(root, screen, CFrame.new(0, stemTopY + 0.14, stemTopZ + 0.02) * CFrame.Angles(math.rad(-22), 0, 0))

	model.PrimaryPart = deck
	model.Parent = character
	return model
end

local function dismount(player: Player)
	player:SetAttribute(ScooterConfig.ACTIVE_ATTRIBUTE, false)
	local character = player.Character
	if not character then
		return
	end
	local existing = character:FindFirstChild(ScooterConfig.MODEL_NAME)
	if existing then
		existing:Destroy()
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local baseHip = character:GetAttribute(ScooterConfig.BASE_HIP_ATTRIBUTE)
	if humanoid and typeof(baseHip) == "number" then
		humanoid.HipHeight = baseHip
		character:SetAttribute(ScooterConfig.BASE_HIP_ATTRIBUTE, nil)
	end
end

local function mount(player: Player)
	if player:GetAttribute(FlyConfig.ENABLED) == true then
		return
	end
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not character or not root or not root:IsA("BasePart") or not humanoid or humanoid.Health <= 0 then
		return
	end
	if humanoid.SeatPart ~= nil then
		return
	end

	local existing = character:FindFirstChild(ScooterConfig.MODEL_NAME)
	if existing then
		existing:Destroy()
	end

	local storedBase = character:GetAttribute(ScooterConfig.BASE_HIP_ATTRIBUTE)
	local baseHip = if typeof(storedBase) == "number" then storedBase else humanoid.HipHeight
	character:SetAttribute(ScooterConfig.BASE_HIP_ATTRIBUTE, baseHip)

	buildScooterModel(character, root, humanoid, baseHip)
	humanoid.HipHeight = baseHip + ScooterConfig.DECK_LIFT
	player:SetAttribute(ScooterConfig.ACTIVE_ATTRIBUTE, true)
end

local function bindCharacter(player: Player, character: Model)
	clearConnections(player)
	player:SetAttribute(ScooterConfig.ACTIVE_ATTRIBUTE, false)

	local humanoid = character:WaitForChild("Humanoid", 10)
	if not humanoid or not humanoid:IsA("Humanoid") or player.Character ~= character then
		return
	end

	local conns: { RBXScriptConnection } = {}
	table.insert(
		conns,
		humanoid.Died:Connect(function()
			dismount(player)
		end)
	)
	table.insert(
		conns,
		humanoid:GetPropertyChangedSignal("SeatPart"):Connect(function()
			if humanoid.SeatPart ~= nil and player:GetAttribute(ScooterConfig.ACTIVE_ATTRIBUTE) == true then
				dismount(player)
			end
		end)
	)
	characterConns[player] = conns
end

local function bindPlayer(player: Player)
	player:SetAttribute(ScooterConfig.ACTIVE_ATTRIBUTE, false)
	player:GetAttributeChangedSignal(FlyConfig.ENABLED):Connect(function()
		if player:GetAttribute(FlyConfig.ENABLED) == true then
			dismount(player)
		end
	end)
	player.CharacterAdded:Connect(function(character)
		bindCharacter(player, character)
	end)
	player.CharacterRemoving:Connect(function()
		clearConnections(player)
		player:SetAttribute(ScooterConfig.ACTIVE_ATTRIBUTE, false)
	end)
	if player.Character then
		task.spawn(bindCharacter, player, player.Character)
	end
end

Players.PlayerAdded:Connect(bindPlayer)
Players.PlayerRemoving:Connect(function(player)
	clearConnections(player)
	lastToggle[player] = nil
end)
for _, player in Players:GetPlayers() do
	bindPlayer(player)
end

local remote = Instance.new("RemoteEvent")
remote.Name = ScooterConfig.REMOTE_NAME
remote.OnServerEvent:Connect(function(player: Player, action: unknown)
	if player.Parent ~= Players or action ~= "Toggle" then
		return
	end
	local now = os.clock()
	if lastToggle[player] and now - lastToggle[player] < ScooterConfig.TOGGLE_COOLDOWN then
		return
	end
	lastToggle[player] = now

	if player:GetAttribute(ScooterConfig.ACTIVE_ATTRIBUTE) == true then
		dismount(player)
	else
		mount(player)
	end
end)
remote.Parent = ReplicatedStorage
