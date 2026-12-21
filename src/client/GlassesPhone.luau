local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local player = Players.LocalPlayer
local Glasses = require(ReplicatedStorage.Shared.Glasses)
local Rupiah = require(ReplicatedStorage.Shared.Rupiah)
local remote = ReplicatedStorage:WaitForChild("VidlyGlasses")
local selectedId = "glasses"
local catalog = {
	glasses = { name = "Kacamata", slot = "Wajah" },
	headphones = { name = "Headphone", slot = "Kepala" },
	bag = { name = "Tas kamera", slot = "Punggung" },
}

local function preview(body, id)
	local character = player.Character
	local head = character and character:FindFirstChild("Head")
	local copy = head and head.Archivable and head:Clone()
	if not copy then
		return false
	end
	for _, child in copy:GetChildren() do
		if not (child:IsA("DataModelMesh") or child:IsA("Decal") or child:IsA("Attachment")
			or child:IsA("SurfaceAppearance") or child:IsA("FaceControls")) then
			child:Destroy()
		end
	end
	copy.Anchored = true
	copy.LocalTransparencyModifier = 0
	copy.CFrame = CFrame.identity
	local view = Instance.new("ViewportFrame")
	view.Size = UDim2.new(1, -8, 0, 154)
	view.BackgroundColor3 = Color3.fromRGB(213, 232, 218)
	view.Ambient = Color3.fromRGB(205, 205, 205)
	local camera = Instance.new("Camera")
	camera.FieldOfView = 32
	camera.CFrame = CFrame.lookAt(Vector3.new(0.48, 0.1, -3.1) * copy.Size.Y, Vector3.zero)
	camera.Parent = view
	view.CurrentCamera = camera
	copy.Parent = view
	if id == "glasses" then
		Glasses.attach(copy)
	else
		local accessory = Instance.new("Part")
		accessory.Name = if id == "headphones" then "Pratinjau headphone" else "Pratinjau tas kamera"
		accessory.Size = if id == "headphones" then Vector3.new(1.25, 0.22, 0.34) else Vector3.new(1.3, 1.45, 0.55)
		accessory.Color = if id == "headphones" then Color3.fromRGB(34, 42, 48) else Color3.fromRGB(111, 74, 48)
		accessory.Material = Enum.Material.SmoothPlastic
		accessory.Anchored = true
		accessory.CanCollide = false
		accessory.CFrame = CFrame.new(if id == "headphones" then Vector3.new(0, 0.2, -0.35) else Vector3.new(0, -0.75, 0.45))
		accessory.Parent = view
	end
	view.Parent = body
	return true
end

local messages = {
	Owned = "Barang sudah ada di koleksi.",
	Insufficient = "Saldo belum cukup.",
	Unavailable = "Data belum siap. Pembelian ditunda.",
	Reputation = "Reputasi belum memenuhi syarat.",
	Invalid = "Barang tidak ditemukan.",
}

return function(body, button, label, green, orange, render)
	local open = false
	local state
	local function close()
		open = false
		body.CanvasPosition = Vector2.zero
	end
	remote.OnClientEvent:Connect(function(result)
		state = result
		if open then
			render()
		end
	end)
	player:GetAttributeChangedSignal(Rupiah.STATUS_ATTRIBUTE):Connect(function()
		if open then
			remote:FireServer("Sync", selectedId)
		end
	end)
	player.CharacterAdded:Connect(function(character)
		if character:WaitForChild("Head", 10) and open and player.Character == character then
			render()
		end
	end)

	local function draw()
		if not open then
			button(body, "Toko & Koleksi", green, function()
				open = true
				state = nil
				body.CanvasPosition = Vector2.zero
				selectedId = "glasses"
				remote:FireServer("Sync", selectedId)
				render()
			end)
			return false
		end
		button(body, "Kembali ke Jobs", green, function()
			close()
			render()
		end)
		label(body, "Toko & Koleksi", 22, true)
		for id, item in catalog do
			button(body, `{item.name} · {item.slot}`, if selectedId == id then orange else green, function()
				selectedId = id
				state = nil
				remote:FireServer("Sync", selectedId)
				render()
			end)
		end
		if not state then
			label(body, "Memuat koleksi...", 16)
			return true
		end
		local item = catalog[selectedId]
		local requirement = state.items and state.items[selectedId] and state.items[selectedId].reputation or 0
		label(body, `{item.name}  ·  {item.slot}`, 19, true)
		label(body, `{Rupiah.format(state.price)}  ·  {requirement} reputasi`, 16, true)
		if preview(body, selectedId) then
			label(body, "Pratinjau gratis pada avatar", 15)
		else
			label(body, "Avatar belum siap untuk pratinjau.", 15)
		end
		if state.error then
			label(body, messages[state.error], 16, true)
		end
		local itemState = state.items and state.items[selectedId]
		if itemState and itemState.locked then
			label(body, `Perlu reputasi {itemState.reputation}.`, 15, true)
		end
		if state.owned then
			label(body, if state.wearing then "Koleksi  ·  Dipakai" else "Koleksi  ·  Dimiliki", 16, true)
			local action = if state.wearing then "Remove" else "Wear"
			button(body, if state.wearing then "Lepas" else "Pakai", orange, function()
				remote:FireServer(action, selectedId)
			end)
		else
			local status = player:GetAttribute(Rupiah.STATUS_ATTRIBUTE)
			if status == "Ready" then
				label(body, "Belum dimiliki", 16)
				button(body, `Beli  ·  {Rupiah.format(state.price)}`, orange, function()
					remote:FireServer("Buy", selectedId)
				end)
			elseif status == "Temporary" then
				label(body, "Data sementara. Pembelian ditunda karena progres tidak bisa disimpan.", 16)
			else
				label(body, "Menunggu data pemain sebelum membeli.", 16)
			end
		end
		return true
	end
	return draw, close
end
