local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local player = Players.LocalPlayer
local Glasses = require(ReplicatedStorage.Shared.Glasses)
local Rupiah = require(ReplicatedStorage.Shared.Rupiah)
local remote = ReplicatedStorage:WaitForChild("VidlyGlasses")

local function preview(body)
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
	Glasses.attach(copy)
	view.Parent = body
	return true
end

local messages = {
	Owned = "Kacamata sudah ada di koleksi.",
	Insufficient = "Saldo belum cukup.",
	Unavailable = "Data belum siap. Pembelian ditunda.",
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
			remote:FireServer("Sync")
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
				remote:FireServer("Sync")
				render()
			end)
			return false
		end
		button(body, "Kembali ke Jobs", green, function()
			close()
			render()
		end)
		label(body, "Kacamata  ·  Wajah", 22, true)
		if not state then
			label(body, "Memuat koleksi...", 16)
			return true
		end
		label(body, `{Rupiah.format(state.price)}  ·  0 reputasi`, 16, true)
		if preview(body) then
			label(body, "Pratinjau gratis pada wajahmu", 15)
		else
			label(body, "Avatar belum siap untuk pratinjau.", 15)
		end
		if state.error then
			label(body, messages[state.error], 16, true)
		end
		if state.owned then
			label(body, if state.wearing then "Koleksi  ·  Dipakai" else "Koleksi  ·  Dimiliki", 16, true)
			local action = if state.wearing then "Remove" else "Wear"
			button(body, if state.wearing then "Lepas" else "Pakai", orange, function()
				remote:FireServer(action)
			end)
		else
			local status = player:GetAttribute(Rupiah.STATUS_ATTRIBUTE)
			if status == "Ready" then
				label(body, "Belum dimiliki", 16)
				button(body, `Beli  ·  {Rupiah.format(state.price)}`, orange, function()
					remote:FireServer("Buy")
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
