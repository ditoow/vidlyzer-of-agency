--!strict
-- Bootstrap minigame 02 Cafe: remote, ProximityPrompt di mesin espresso & kasir, dan papan pesanan bonus.
-- Tidak mengubah VidlyBarista atau BaristaProps.ServeCup (dipakai JobTargets "Coffee").

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Rupiah = require(Shared:WaitForChild("Rupiah"))
local Service = require(script.Parent:WaitForChild("CafeMinigameService"))

local agency = workspace:WaitForChild("VidlyAgency", 20)
local cafe = agency and agency:WaitForChild("02 Cafe", 20)
local retroEspresso = cafe and cafe:WaitForChild("Retro espresso", 20)
local espresso = retroEspresso and retroEspresso:WaitForChild("espresso", 20) :: BasePart?
local register = retroEspresso and retroEspresso:WaitForChild("Register", 20) :: BasePart?

-- Setup Remotes
local remoteFolder = ReplicatedStorage:FindFirstChild("CafeMinigame")
if not remoteFolder then
	remoteFolder = Instance.new("Folder")
	remoteFolder.Name = "CafeMinigame"
	remoteFolder.Parent = ReplicatedStorage
end

local actionFn = remoteFolder:FindFirstChild("Action") :: RemoteFunction?
if not actionFn then
	actionFn = Instance.new("RemoteFunction")
	actionFn.Name = "Action"
	actionFn.Parent = remoteFolder
end

local orderEvent = remoteFolder:FindFirstChild("OrderUpdated") :: RemoteEvent?
if not orderEvent then
	orderEvent = Instance.new("RemoteEvent")
	orderEvent.Name = "OrderUpdated"
	orderEvent.Parent = remoteFolder
end

-- Helper membuat Attachment + ProximityPrompt yang rapi & non-invasif
local function setupPrompt(
	parentPart: BasePart,
	attachmentName: string,
	offset: Vector3,
	promptName: string,
	actionText: string,
	objectText: string,
	keyCode: Enum.KeyCode
): ProximityPrompt
	local att = parentPart:FindFirstChild(attachmentName) :: Attachment?
	if not att then
		att = Instance.new("Attachment")
		att.Name = attachmentName
		att.Parent = parentPart
	end
	att.Position = offset

	local prompt = att:FindFirstChild(promptName) :: ProximityPrompt?
	if not prompt then
		prompt = Instance.new("ProximityPrompt")
		prompt.Name = promptName
		prompt.Parent = att
	end
	prompt.ActionText = actionText
	prompt.ObjectText = objectText
	prompt.KeyboardKeyCode = keyCode
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = 9
	prompt.RequiresLineOfSight = false
	prompt.UIOffset = Vector2.new(0, 0)
	return prompt
end

local orderLabel: TextLabel? = nil
local function updateOrderBillboard(order)
	if orderLabel and order then
		orderLabel.Text = `Bonus: {order.drinkName} +{Rupiah.format(order.bonus)}`
	end
end

if espresso and espresso:IsA("BasePart") then
	setupPrompt(
		espresso,
		"BrewPromptAttachment",
		Vector3.new(0, 0.9, -1.2),
		"BrewPrompt",
		"Racik Minuman",
		"Mesin Espresso",
		Enum.KeyCode.E
	)
end

if register and register:IsA("BasePart") then
	setupPrompt(
		register,
		"SellPromptAttachment",
		Vector3.new(0, 1.0, 0.4),
		"SellPrompt",
		"Jual Minuman",
		"Kasir Kopi",
		Enum.KeyCode.F
	)

	-- Papan kecil elegan di atas kasir untuk menampilkan pesanan bonus aktif
	local existingGui = register:FindFirstChild("CafeOrderBadge")
	if existingGui then
		existingGui:Destroy()
	end
	local bb = Instance.new("BillboardGui")
	bb.Name = "CafeOrderBadge"
	bb.Size = UDim2.fromOffset(215, 32)
	bb.StudsOffset = Vector3.new(-0.35, 1.38, 0.3)
	bb.MaxDistance = 26
	bb.AlwaysOnTop = false
	bb.Parent = register

	local pill = Instance.new("Frame")
	pill.Size = UDim2.fromScale(1, 1)
	pill.BackgroundColor3 = Color3.fromRGB(58, 41, 35)
	pill.BackgroundTransparency = 0.14
	pill.BorderSizePixel = 0
	pill.Parent = bb

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(1, 0)
	corner.Parent = pill

	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromRGB(246, 224, 186)
	stroke.Thickness = 1.5
	stroke.Transparency = 0.25
	stroke.Parent = pill

	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.new(1, -18, 1, 0)
	lbl.Position = UDim2.fromOffset(9, 0)
	lbl.BackgroundTransparency = 1
	lbl.FontFace = Font.fromEnum(Enum.Font.BuilderSansBold)
	lbl.TextSize = 12
	lbl.TextColor3 = Color3.fromRGB(255, 245, 225)
	lbl.TextScaled = false
	lbl.TextWrapped = false
	lbl.TextTruncate = Enum.TextTruncate.AtEnd
	lbl.Text = "Bonus: Memuat..."
	lbl.Parent = pill

	local constraint = Instance.new("UITextSizeConstraint")
	constraint.MaxTextSize = 13
	constraint.MinTextSize = 9
	constraint.Parent = lbl

	orderLabel = lbl
end

Service.onOrderChanged(function(order)
	updateOrderBillboard(order)
	orderEvent:FireAllClients(order)
end)

Service.bindWorld(espresso, register)
updateOrderBillboard(Service.getOrder())

actionFn.OnServerInvoke = function(player: Player, cmd: unknown, payload: any)
	if cmd == "Status" then
		return Service.getStatus(player)
	elseif cmd == "Start" then
		return Service.startBrew(player, if type(payload) == "table" then payload.drinkId else nil)
	elseif cmd == "Hit" then
		if type(payload) ~= "table" then
			return { ok = false, message = "Data nggak valid." }
		end
		return Service.hitStep(player, payload.sessionId, payload.stepIndex, payload.clientElapsed)
	elseif cmd == "Cancel" then
		return Service.cancelBrew(player)
	elseif cmd == "Sell" then
		return Service.sellDrink(player)
	elseif cmd == "Sip" then
		return Service.sipDrink(player)
	end
	return { ok = false, message = "Perintah tidak dikenal." }
end
