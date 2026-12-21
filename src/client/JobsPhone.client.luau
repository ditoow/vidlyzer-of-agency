local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local HttpService = game:GetService("HttpService")

local player = Players.LocalPlayer
local Rupiah = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Rupiah"))
local remote = ReplicatedStorage:WaitForChild("VidlyJobs")
local JobCamera = require(script.Parent.JobCamera)
local JobEditor = require(script.Parent.JobEditor)
local editorRemote = ReplicatedStorage:WaitForChild("VidlyJobEditor")
local JobTargets = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("JobTargets"))
local green = Color3.fromRGB(22, 65, 51)
local cream = Color3.fromRGB(255, 247, 228)
local orange = Color3.fromRGB(255, 159, 75)
local white = Color3.fromRGB(255, 255, 250)

local gui = Instance.new("ScreenGui")
gui.Name = "VidlyJobsPhone"
gui.ResetOnSpawn = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = player:WaitForChild("PlayerGui")

local function rounded(item, radius)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, radius)
	corner.Parent = item
end

local function button(parent, text, color, callback)
	local item = Instance.new("TextButton")
	item.Size = UDim2.new(1, -8, 0, 46)
	item.BackgroundColor3 = color
	item.TextColor3 = if color == green then cream else green
	item.Font = Enum.Font.BuilderSansBold
	item.TextSize = 16
	item.Text = text
	rounded(item, 14)
	item.Activated:Connect(callback)
	item.Parent = parent
	return item
end

local phone = Instance.new("Frame")
phone.Size = UDim2.new(1, -24, 1, -24)
phone.AnchorPoint = Vector2.new(0.5, 0.5)
phone.Position = UDim2.fromScale(0.5, 0.5)
phone.BackgroundColor3 = cream
phone.Visible = false
phone.ZIndex = 2
rounded(phone, 22)
local limit = Instance.new("UISizeConstraint")
limit.MaxSize = Vector2.new(380, 548)
limit.Parent = phone
phone.Parent = gui

local function label(parent, text, size, bold)
	local item = Instance.new("TextLabel")
	item.Size = UDim2.new(1, -12, 0, 0)
	item.AutomaticSize = Enum.AutomaticSize.Y
	item.BackgroundTransparency = 1
	item.TextColor3 = green
	item.TextSize = size
	item.Font = if bold then Enum.Font.BuilderSansBold else Enum.Font.BuilderSans
	item.TextWrapped = true
	item.TextXAlignment = Enum.TextXAlignment.Left
	item.Text = text
	item.Parent = parent
	return item
end

local title = label(phone, "Vidly Jobs", 24, true)
title.Position = UDim2.fromOffset(18, 16)
title.Size = UDim2.new(1, -110, 0, 30)

local body = Instance.new("ScrollingFrame")
body.BackgroundTransparency = 1
body.BorderSizePixel = 0
body.Position = UDim2.fromOffset(18, 64)
body.Size = UDim2.new(1, -28, 1, -80)
body.CanvasSize = UDim2.new()
body.AutomaticCanvasSize = Enum.AutomaticSize.Y
body.ScrollBarThickness = 4
body.ScrollBarImageColor3 = green
body.Parent = phone

local layout = Instance.new("UIListLayout")
layout.Padding = UDim.new(0, 10)
layout.SortOrder = Enum.SortOrder.LayoutOrder
layout.Parent = body

-- Titik dari src/art/vidly.py, termasuk offset origin map.
local destinations = {
	Cafe = { "Depan kafe", Vector3.new(-16, 15.64, -23) },
	Coffee = { "Gelas kopi", Vector3.new(-7.62, 4.31, -54.75) },
	Bistro = { "Model di meja bistro", Vector3.new(-7, 4, -55) },
	Studio = { "Komputer Studio di atas", Vector3.new(-18, 24, -43) },
}

local project
local confirming = false
local guide = true
local pendingModelStart
local modelMessage
local render
local launcher
local marker = label(gui, "", 15, true)
marker.AnchorPoint = Vector2.new(0.5, 0)
marker.Position = UDim2.new(0.5, 0, 0, 6)
marker.Size = UDim2.fromOffset(262, 40)
marker.TextXAlignment = Enum.TextXAlignment.Center
marker.TextColor3 = cream
marker.BackgroundColor3 = green
marker.BackgroundTransparency = 0.08
marker.Visible = false
rounded(marker, 16)
local arrow = label(marker, "↑", 22, true)
arrow.TextColor3 = orange
arrow.Size = UDim2.fromOffset(28, 28)
arrow.Position = UDim2.fromOffset(4, 6)
arrow.TextXAlignment = Enum.TextXAlignment.Center

editorRemote.OnClientEvent:Connect(function(action, projectId, detail)
	if action == "Open" then
		if project and project.id == projectId then
			JobEditor.open(project)
		else
			editorRemote:FireServer("Close", projectId)
		end
	elseif action == "Close" then
		JobEditor.close()
	elseif action == "Unavailable" then
		JobEditor.showUnavailable(detail)
	elseif action == "Result" then
		JobEditor.showResult(detail)
	end
end)

RunService.RenderStepped:Connect(function()
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local camera = workspace.CurrentCamera
	marker.Visible = project ~= nil and not phone.Visible and root ~= nil and camera ~= nil
	if not marker.Visible then
		return
	end
	local target = destinations[project.destination]
	local delta = target[2] - root.Position
	local forward = camera.CFrame.LookVector
	local bearing = math.atan2(delta.X, -delta.Z) - math.atan2(forward.X, -forward.Z)
	arrow.Rotation = math.deg(bearing)
	marker.Text = `      {target[1]} · {math.round(delta.Magnitude)} stud`
end)

local drawShop, closeShop
local function openCapture(projectId, objective, labelText, example, minimum, maximum)
	local opened = JobCamera.open({
		id = objective,
		projectId = projectId,
		objective = objective,
		label = labelText,
		example = example,
		minDistance = minimum,
		maxDistance = maximum,
		resolve = function()
			return JobTargets.resolve(workspace, objective, player.UserId)
		end,
		center = function(target)
			return JobTargets.center(target, objective)
		end,
		onClosed = if objective == "Model" then function()
			remote:FireServer("StopModelPhoto", projectId)
		end else nil,
		onSaved = function(result)
			if project and project.id == projectId then
				project.photos[objective] = true
				project.scores[objective] = result.score
				render()
			end
		end,
	})
	if not opened and objective == "Model" then
		remote:FireServer("StopModelPhoto", projectId)
	end
	return opened
end

local function requestModelCapture(projectId, labelText, example, minimum, maximum)
	if pendingModelStart then
		return
	end
	local requestId = HttpService:GenerateGUID(false)
	pendingModelStart = {
		requestId = requestId,
		projectId = projectId,
		label = labelText,
		example = example,
		minimum = minimum,
		maximum = maximum,
	}
	modelMessage = nil
	render()
	remote:FireServer("StartModelPhoto", projectId, requestId)
end

render = function()
	if not phone.Visible then
		return
	end
	for _, child in body:GetChildren() do
		if child ~= layout then
			child:Destroy()
		end
	end
	local function line(text, bold)
		label(body, text, 16, bold)
	end
	if confirming and project then
		label(body, "Batalkan proyek?", 22, true)
		line("Semua foto dan progres proyek ini akan hilang. Kamu tidak mendapat bayaran atau reputasi.")
		button(body, "Lanjutkan proyek", green, function()
			confirming = false
			render()
		end)
		local id = project.id
		button(body, "Ya, batalkan", orange, function()
			remote:FireServer("Cancel", id, true)
		end)
		return
	end

	if drawShop() then
		return
	end
	if guide then
		line("Mulai di sini", true)
		line("Ambil brief, ikuti panah, lalu simpan tiga foto. Edit dan kirim di komputer Studio.")
	end
	local rep = player:GetAttribute("CreatorReputation") or 0
	line(if project then "BRIEF AKTIF" else "TERSEDIA  ·  0 reputasi", true)
	label(body, "Coffee Campaign", 22, true)
	line("Vidly Coffee  ·  Kafe Vidly  ·  2–4 menit")
	line(`{Rupiah.format(40000)} + bonus  ·  20–25 reputasi`, true)
	line("Tampilkan suasana hangat dan nyaman. Foto depan kafe dan kopi boleh diambil dalam urutan bebas.")
	if project then
		local photos = project.photos
		local function shot(key, description)
			line((if photos[key] then "✓  " else "○  ") .. description, photos[key])
		end
		shot("Facade", "Depan kafe, papan nama utuh")
		shot("Coffee", "Gelas kopi di tengah bingkai")
		shot("Model", "Pelanggan di meja bistro, wajah dan gelas terlihat")
		if photos.Coffee and photos.Facade then
			if pendingModelStart then
				line("Menyiapkan pelanggan NPC untuk berpose...", true)
			end
			if modelMessage then
				line(modelMessage, true)
			end
		else
			line("Foto model terbuka setelah dua foto objek disimpan.")
		end
		local function capture(objective, labelText, example, minimum, maximum)
			button(body, "Foto " .. labelText, orange, function()
				local id = project.id
				if objective == "Model" then
					requestModelCapture(id, labelText, example, minimum, maximum)
				else
					openCapture(id, objective, labelText, example, minimum, maximum)
				end
			end)
		end
		capture("Facade", "papan nama", "Contoh • papan nama utuh", 5, 40)
		capture("Coffee", "gelas kopi", "Contoh • gelas kopi di tengah", 2, 14)
		if photos.Coffee and photos.Facade then
			capture("Model", if photos.Model then "ulang pelanggan NPC" else "pelanggan NPC", "Contoh: wajah dan gelas terlihat", 2, 14)
		end
		local cover = if project.cover == "Coffee" then "gelas kopi" else "depan kafe"
		line(`Foto utama: {cover} · Nuansa {project.tone} · Kecerahan +{project.brightness}`, true)
		line("Nilai komposisi 20 per foto, foto utama 10, nuansa 15, kecerahan 15.")
		line(if photos.Model then "Edit dan kirim di komputer Studio lantai atas." else `Tujuan: {destinations[project.destination][1]}`, true)
	end
	line("Foto dan brief hanya berlaku selama sesi ini. Kirim sebelum keluar.")
	if project then
		button(body, "Batalkan proyek", white, function()
			confirming = true
			body.CanvasPosition = Vector2.zero
			render()
		end)
	else
		local status = player:GetAttribute(Rupiah.STATUS_ATTRIBUTE)
		if status == "Ready" then
			button(body, "Ambil Coffee Campaign", orange, function()
				remote:FireServer("Accept")
			end)
		elseif status == "Temporary" then
			line("Data sementara. Proyek berbayar ditunda karena progres belum bisa disimpan.", true)
		else
			line("Menunggu data pemain sebelum menerima proyek.", true)
		end
	end
	label(body, "Weekend di Taman Literasi", 19, true)
	line(if rep >= 100 then "Syarat 100 reputasi terpenuhi." else `Terkunci · {rep}/100 reputasi`)
end

drawShop, closeShop = require(script.Parent:WaitForChild("GlassesPhone"))(body, button, label, green, orange, render)

local function toggle()
	phone.Visible = not phone.Visible
	launcher.Visible = not phone.Visible
	confirming = false
	body.CanvasPosition = Vector2.zero
	if not phone.Visible then
		closeShop()
		guide = false
	end
	render()
end

launcher = button(gui, "HP  ·  Jobs", green, toggle)
launcher.Position = UDim2.new(0, 12, 0.32, 0)
launcher.Size = UDim2.fromOffset(106, 46)
local close = button(phone, "Tutup", green, toggle)
close.Size = UDim2.fromOffset(76, 44)
close.Position = UDim2.new(1, -86, 0, 8)

remote.OnClientEvent:Connect(function(current, objective, requestId, ok, reason)
	if objective == "ModelStart" then
		local pending = pendingModelStart
		project = current
		JobEditor.setProject(project)
		if pending and pending.requestId == requestId then
			pendingModelStart = nil
			if ok and phone.Visible and project and project.id == pending.projectId then
				openCapture(pending.projectId, "Model", pending.label, pending.example, pending.minimum, pending.maximum)
			else
				if ok then
					remote:FireServer("StopModelPhoto", pending.projectId)
				end
				modelMessage = if reason == "project" then "Simpan dua foto objek sebelum meminta model." else "Pelanggan belum siap. Coba lagi sebentar."
			end
		end
		render()
		return
	end
	if not project or not current or project.id ~= current.id then
		JobCamera.clear()
		confirming = false
		modelMessage = nil
		body.CanvasPosition = Vector2.zero
	end
	if pendingModelStart and (not current or pendingModelStart.projectId ~= current.id) then
		pendingModelStart = nil
	end
	project = current
	JobEditor.setProject(project)
	if project then
		guide = false
	end
	render()
end)
player:GetAttributeChangedSignal("CreatorReputation"):Connect(render)
player:GetAttributeChangedSignal(Rupiah.STATUS_ATTRIBUTE):Connect(render)
remote:FireServer("Sync")
