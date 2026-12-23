local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local HttpService = game:GetService("HttpService")

local player = Players.LocalPlayer
local Rupiah = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Rupiah"))
local remote = ReplicatedStorage:WaitForChild("VidlyJobs")
local collaborationRemote = ReplicatedStorage:WaitForChild("VidlyJobCollab")
local JobCamera = require(script.Parent.JobCamera)
local JobEditor = require(script.Parent.JobEditor)
local Glass = require(script.Parent.Glass)
local PhoneShell = require(script.Parent.PhoneShell)
local editorRemote = ReplicatedStorage:WaitForChild("VidlyJobEditor")
local JobTargets = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("JobTargets"))
local JobSight = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("JobSight"))
local FlyConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("FlyConfig"))
local ScooterConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("ScooterConfig"))
local green = Color3.fromRGB(22, 65, 51)
local cream = Color3.fromRGB(255, 247, 228)
local orange = Color3.fromRGB(255, 159, 75)
local white = Color3.fromRGB(255, 255, 250)

local gui = Instance.new("ScreenGui")
gui.Name = "VidlyJobsPhone"
gui.ResetOnSpawn = false
gui.DisplayOrder = 10 -- di layar pendek HP menutupi HUD skuter, jadi harus di atasnya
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

-- Reputasi yang membuka sesuatu; dipakai halaman Dompet dan widgetnya.
local unlocks = {
	{ reputation = 60, name = "Tas kamera di Toko" },
	{ reputation = 100, name = "Misi Weekend di Taman Literasi" },
}

local openApp, closePhone
local shell = PhoneShell.new(gui, {
	{ id = "Jobs", name = "Jobs", title = "Vidly Jobs", icon = "photo-camera", top = Color3.fromRGB(255, 178, 92), bottom = Color3.fromRGB(233, 106, 52) },
	{ id = "Toko", name = "Toko", title = "Toko & Koleksi", icon = "shopping-basket", top = Color3.fromRGB(72, 168, 122), bottom = Color3.fromRGB(22, 88, 66) },
	{ id = "Dompet", name = "Dompet", title = "Dompet", icon = "wallet", top = Color3.fromRGB(86, 92, 112), bottom = Color3.fromRGB(28, 30, 42) },
	{ id = "Skuter", name = "Skuter", title = "Skuter", icon = "person-racing", top = Color3.fromRGB(98, 176, 240), bottom = Color3.fromRGB(38, 92, 190) },
}, {
	onApp = function(id)
		openApp(id)
	end,
	onClose = function()
		closePhone()
	end,
})
local phone = shell.root
local body = shell.body

local layout = Instance.new("UIListLayout")
layout.Padding = UDim.new(0, 10)
layout.SortOrder = Enum.SortOrder.LayoutOrder
layout.Parent = body

-- Tempat berdiri untuk memotret; objeknya sendiri diatur di JobTargets.
local cafeModel = JobTargets.modelSpots.Cafe[1]
local parkModel = JobTargets.modelSpots.Park[1]
local destinations = {
	Cafe = { "Depan kafe", Vector3.new(-22, 4, -13) },
	Coffee = { "Gelas kopi", Vector3.new(-23.75, 5, -71.85) },
	Bistro = { "Model di meja bistro", cafeModel },
	ParkPanorama = { "Panorama Taman Literasi", Vector3.new(-38, 4, -31) },
	ParkPlants = { "Detail tanaman", Vector3.new(-87, 3, -15.7) },
	ParkModel = { "Model santai di taman", parkModel },
	Studio = { "Komputer Studio di atas", Vector3.new(-24, 24, -49.7) },
}
destinations.Panorama = destinations.ParkPanorama
destinations.Plants = destinations.ParkPlants

local project
local confirming = false
local guide = true
local pendingModelStart
local modelMessage
local collaborationMessage
local modelPartnerUserId
local modelPartnerName
local roleOwnerName
local incomingInvite
local activeCaptureUserId
local render
local launcherIcon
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

local rolePanel = Instance.new("Frame")
rolePanel.Name = "VidlyJobModelRole"
rolePanel.Size = UDim2.fromOffset(330, 58)
rolePanel.AnchorPoint = Vector2.new(0.5, 0)
rolePanel.Position = UDim2.new(0.5, 0, 0, 54)
rolePanel.BackgroundColor3 = cream
rolePanel.Visible = false
rolePanel.ZIndex = 20
rounded(rolePanel, 16)
rolePanel.Parent = gui
local roleText = label(rolePanel, "", 15, true)
roleText.Position = UDim2.fromOffset(14, 9)
roleText.Size = UDim2.new(1, -118, 1, -14)
roleText.ZIndex = 21
local leaveRole
leaveRole = button(rolePanel, "Berhenti", orange, function()
	collaborationRemote:FireServer("Leave")
	leaveRole.Text = "Menutup..."
end)
leaveRole.Size = UDim2.fromOffset(98, 38)
leaveRole.Position = UDim2.new(1, -108, 0.5, -19)
leaveRole.ZIndex = 21

local invitePanel = Instance.new("Frame")
invitePanel.Name = "VidlyJobModelInvite"
invitePanel.Size = UDim2.fromOffset(330, 192)
invitePanel.AnchorPoint = Vector2.new(0.5, 0.5)
invitePanel.Position = UDim2.fromScale(0.5, 0.5)
invitePanel.BackgroundColor3 = cream
invitePanel.Visible = false
invitePanel.ZIndex = 30
rounded(invitePanel, 20)
invitePanel.Parent = gui
local inviteTitle = label(invitePanel, "Undangan foto bersama", 21, true)
inviteTitle.Position = UDim2.fromOffset(18, 16)
inviteTitle.Size = UDim2.new(1, -36, 0, 32)
inviteTitle.ZIndex = 31
local inviteDetail = label(invitePanel, "", 15, false)
inviteDetail.Position = UDim2.fromOffset(18, 55)
inviteDetail.Size = UDim2.new(1, -36, 0, 64)
inviteDetail.ZIndex = 31
local acceptInvite = button(invitePanel, "Terima", green, function()
	local invite = incomingInvite
	incomingInvite = nil
	invitePanel.Visible = false
	if invite then
		collaborationRemote:FireServer("Respond", invite.token, true)
	end
end)
acceptInvite.Size = UDim2.new(0.5, -25, 0, 42)
acceptInvite.Position = UDim2.new(0, 18, 1, -54)
acceptInvite.ZIndex = 31
local declineInvite = button(invitePanel, "Nanti saja", orange, function()
	local invite = incomingInvite
	incomingInvite = nil
	invitePanel.Visible = false
	if invite then
		collaborationRemote:FireServer("Respond", invite.token, false)
	end
end)
declineInvite.Size = UDim2.new(0.5, -25, 0, 42)
declineInvite.Position = UDim2.new(0.5, 7, 1, -54)
declineInvite.ZIndex = 31
-- Modal membebaskan kursor selama tombolnya terlihat, termasuk di sudut pandang orang pertama.
declineInvite.Modal = true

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

collaborationRemote.OnClientEvent:Connect(function(action, first, second, third, fourth, fifth)
	if action == "Incoming" then
		local token, inviterName, projectId, eligible, cooldown = first, second, third, fourth, fifth
		incomingInvite = {
			token = token,
			projectId = projectId,
		}
		inviteTitle.Text = `Undangan dari {inviterName}`
		if eligible then
			inviteDetail.Text = "Kamu boleh menolak atau berhenti kapan saja. Setelah foto valid disimpan, kamu menerima Rp8.000. Fotografer mendapat bonus jika fotomu tetap dipakai."
		elseif cooldown and cooldown > 0 then
			inviteDetail.Text = `Kamu tetap boleh berpose, tetapi pasangan ini belum mendapat bonus. Coba lagi setelah {math.ceil(cooldown)} detik.`
		else
			inviteDetail.Text = "Kamu boleh menolak atau berhenti kapan saja. Bonus Rupiah belum tersedia untuk sesi ini."
		end
		invitePanel.Visible = true
	elseif action == "Partner" then
		local projectId, userId, displayName, eligible, cooldown = first, second, third, fourth, fifth
		if project and project.id == projectId then
			modelPartnerUserId = userId
			modelPartnerName = displayName
			collaborationMessage = if eligible then `{displayName} siap berpose. Model mendapat Rp8.000 setelah foto valid disimpan.`
				else `{displayName} siap berpose tanpa bonus saat ini ({math.ceil(cooldown or 0)} detik cooldown).`
			render()
		end
	elseif action == "Status" then
		local projectId, message = first, second
		if not projectId or (project and project.id == projectId) then
			collaborationMessage = message
			render()
		end
	elseif action == "RoleStarted" then
		roleOwnerName = first
		rolePanel.Visible = true
		roleText.Text = `Kamu berpose untuk {roleOwnerName}. Kamu bisa pergi kapan saja.`
		leaveRole.Text = "Berhenti"
	elseif action == "RoleEnded" then
		local ownerName = first
		if roleOwnerName == ownerName then
			roleOwnerName = nil
			rolePanel.Visible = false
		end
	elseif action == "PartnerLeft" then
		local projectId, userId = first, second
		if project and project.id == projectId then
			modelPartnerUserId = nil
			modelPartnerName = nil
			collaborationMessage = "Teman berhenti berpose. Kamu bisa memakai NPC atau mengundang teman lain."
			if activeCaptureUserId == userId then
				JobCamera.close()
			end
			render()
		end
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

local drawShop, openShop, closeShop

-- Aturannya sama dengan pemeriksaan server, supaya petunjuk dan hasil simpan tidak bertentangan.
local function modelSight(modelKind)
	return function(target, origin, character)
		local head = target:FindFirstChild("Head")
		local subject = if modelKind == "Park" then target:FindFirstChild("UpperTorso") or target:FindFirstChild("Torso")
			else target:FindFirstChild("Cup")
		if not head or not subject then
			return "object"
		end
		if not JobSight.isFacing(head.CFrame.LookVector, head.Position, origin, JobSight.CLIENT_FACING) then
			return "turned"
		end
		local params = JobSight.params({ character, target })
		if not JobSight.canSee(origin, head.Position, params, target)
			or not JobSight.canSee(origin, subject:GetPivot().Position, params, target)
		then
			return "blocked"
		end
		return nil
	end
end

local function openCapture(projectId, objective, labelText, example, modelUserId, modelKind)
	local limits = JobTargets.limits[objective]
	local opened = JobCamera.open({
		id = objective,
		projectId = projectId,
		objective = objective,
		label = labelText,
		example = example,
		minDistance = limits[1],
		maxDistance = limits[2],
		sight = if objective == "Model" then modelSight(modelKind) else nil,
		resolve = function()
			if objective == "Model" and modelUserId then
				local modelPlayer = Players:GetPlayerByUserId(modelUserId)
				return modelPlayer and modelPlayer.Character
			end
			return JobTargets.resolve(workspace, objective, player.UserId)
		end,
		center = function(target)
			return JobTargets.center(target, objective, modelKind)
		end,
		onClosed = if objective == "Model" then function()
			activeCaptureUserId = nil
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
	activeCaptureUserId = if opened and objective == "Model" then modelUserId else nil
	if not opened and objective == "Model" then
		remote:FireServer("StopModelPhoto", projectId)
	end
	return opened
end

local function requestModelCapture(projectId, labelText, example, modelUserId, modelKind)
	if pendingModelStart then
		return
	end
	local requestId = HttpService:GenerateGUID(false)
	pendingModelStart = {
		requestId = requestId,
		projectId = projectId,
		label = labelText,
		example = example,
		modelUserId = modelUserId,
		modelKind = modelKind,
	}
	modelMessage = nil
	render()
	remote:FireServer("StartModelPhoto", projectId, requestId, modelUserId)
end

local function nextUnlock(reputation)
	for _, unlock in unlocks do
		if reputation < unlock.reputation then
			return unlock
		end
	end
	return nil
end

local function updateWidgets()
	local reputation = player:GetAttribute(Rupiah.REPUTATION_ATTRIBUTE) or 0
	local balance = player:GetAttribute(Rupiah.BALANCE_ATTRIBUTE)
	local unlock = nextUnlock(reputation)
	shell.setWallet(
		if balance then Rupiah.format(balance) else "Memuat...",
		`REP : {reputation}`,
		if unlock then `{unlock.reputation - reputation} REP lagi` else "Semua terbuka",
		if unlock then reputation / unlock.reputation else 1
	)
	if not project then
		shell.setJob("Belum ada job", "Ketuk untuk ambil brief", "", 0)
		return
	end
	local done = 0
	for _, objective in project.objectives do
		if project.photos[objective] then
			done += 1
		end
	end
	shell.setJob(`{done}/{#project.objectives} foto`, project.name, destinations[project.destination][1], done / #project.objectives)
end

local function drawWallet(line)
	local reputation = player:GetAttribute(Rupiah.REPUTATION_ATTRIBUTE) or 0
	local balance = player:GetAttribute(Rupiah.BALANCE_ATTRIBUTE)
	line("SALDO", true)
	label(body, if balance then Rupiah.format(balance) else "Memuat...", 32, true)
	line("Dipakai belanja di Toko.")
	line("REPUTASI", true)
	label(body, `REP : {reputation}`, 32, true)
	line("Naik tiap proyek selesai: +20, atau +25 kalau dapat bintang 5. Reputasi tidak berkurang saat belanja.")
	line("YANG TERBUKA", true)
	for _, unlock in unlocks do
		local open = reputation >= unlock.reputation
		line(`{if open then "✓" else "○"}  {unlock.reputation} REP · {unlock.name}`, open)
	end
end

render = function()
	updateWidgets()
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
	local app = shell.app()
	if app == "Toko" then
		drawShop()
		return
	elseif app == "Dompet" then
		drawWallet(line)
		return
	elseif app ~= "Jobs" then
		return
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

	if guide then
		line("Mulai di sini", true)
		line("Ambil brief, ikuti panah, lalu simpan tiga foto. Edit dan kirim di komputer Studio.")
	end
	local rep = player:GetAttribute("CreatorReputation") or 0
	line(if project then "BRIEF AKTIF" else `JOBS TERSEDIA  ·  {rep} reputasi`, true)
	label(body, if project and project.kind == "Park" then "Weekend di Taman Literasi" else "Coffee Campaign", 22, true)
	line(if project and project.kind == "Park" then "Vidly Weekend  ·  Taman Literasi  ·  2–4 menit" else "Vidly Coffee  ·  Kafe Vidly  ·  2–4 menit")
	line(`{Rupiah.format(40000)} + bonus  ·  20–25 reputasi`, true)
	line(if project and project.kind == "Park" then "Tampilkan taman yang cerah dan alami. Ambil panorama dan detail tanaman dalam urutan bebas."
		else "Tampilkan suasana hangat dan nyaman. Foto depan kafe dan kopi boleh diambil dalam urutan bebas.")
	if project then
		local photos = project.photos
		local activeProjectId = project.id
		local firstObjective = project.objectives[1]
		local secondObjective = project.objectives[2]
		local isPark = project.kind == "Park"
		local function shot(key, description)
			line((if photos[key] then "✓  " else "○  ") .. description, photos[key])
		end
		shot(firstObjective, if isPark then "Panorama taman dan papan Taman Literasi" else "Depan kafe, papan nama utuh")
		shot(secondObjective, if isPark then "Detail tanaman dan warna daun" else "Gelas kopi di tengah bingkai")
		shot("Model", if isPark then "NPC atau teman berpose santai di taman" else "Pelanggan di meja bistro, wajah dan gelas terlihat")
		if photos[firstObjective] and photos[secondObjective] then
			if pendingModelStart then
				line("Menyiapkan model untuk berpose...", true)
			end
			if modelMessage then
				line(modelMessage, true)
			end
			if collaborationMessage then
				line(collaborationMessage, true)
			end
		else
			line("Foto model terbuka setelah dua foto objek disimpan.")
		end
		local function capture(objective, labelText, example)
			button(body, "Foto " .. labelText, orange, function()
				local id = project.id
				if objective == "Model" then
					requestModelCapture(id, labelText, example, nil, project.kind)
				else
					openCapture(id, objective, labelText, example)
				end
			end)
		end
		if isPark then
			capture(firstObjective, "panorama taman", "Contoh • suasana taman dan papan terlihat")
			capture(secondObjective, "detail tanaman", "Contoh • daun memenuhi bagian tengah")
		else
			capture(firstObjective, "papan nama", "Contoh • papan nama utuh")
			capture(secondObjective, "gelas kopi", "Contoh • gelas kopi di tengah")
		end
		if photos[firstObjective] and photos[secondObjective] then
			capture("Model", if photos.Model then (if isPark then "ulang model taman" else "ulang pelanggan NPC") else (if isPark then "model santai di taman" else "pelanggan NPC"),
				if isPark then "Contoh: pose santai dan lingkungan taman terlihat" else "Contoh: wajah dan gelas terlihat")
			if modelPartnerUserId and Players:GetPlayerByUserId(modelPartnerUserId) then
				local partnerId = modelPartnerUserId
				button(body, `Foto bersama {modelPartnerName or "teman"}`, green, function()
					requestModelCapture(activeProjectId, "teman yang berpose", "Contoh: wajah dan lingkungan terlihat", partnerId, project.kind)
				end)
			else
				local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
				local nearbyCount = 0
				for _, candidate in Players:GetPlayers() do
					local candidateRoot = candidate.Character and candidate.Character:FindFirstChild("HumanoidRootPart")
					if candidate ~= player and root and candidateRoot and (candidateRoot.Position - root.Position).Magnitude <= 18 then
						nearbyCount += 1
						local targetUserId = candidate.UserId
						button(body, `Undang {candidate.DisplayName} menjadi model`, green, function()
							collaborationRemote:FireServer("Invite", activeProjectId, targetUserId)
						end)
					end
				end
				if nearbyCount == 0 then
					line(if isPark then "Dekati teman di Taman Literasi untuk mengundangnya berpose." else "Dekati teman di meja bistro untuk mengundangnya berpose.")
				end
			end
		end
		local coverNames = { Facade = "depan kafe", Coffee = "gelas kopi", Model = "model", Panorama = "panorama", Plants = "detail tanaman" }
		local cover = coverNames[project.cover] or project.cover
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
				remote:FireServer("Accept", "Cafe")
			end)
			if rep >= 100 then
				button(body, "Ambil Weekend di Taman Literasi", green, function()
					remote:FireServer("Accept", "Park")
				end)
			end
		elseif status == "Temporary" then
			line("Data sementara. Proyek berbayar ditunda karena progres belum bisa disimpan.", true)
		else
			line("Menunggu data pemain sebelum menerima proyek.", true)
		end
	end
	label(body, "Weekend di Taman Literasi", 19, true)
	line(if rep >= 100 then "Syarat 100 reputasi terpenuhi." else `Terkunci · {rep}/100 reputasi`)
end

drawShop, openShop, closeShop = require(script.Parent:WaitForChild("GlassesPhone"))(body, button, label, green, orange, render)

local function setPhoneOpen(open)
	launcherIcon.Text = if open then "x" else "smartphone-portrait"
	confirming = false
	if open then
		if shell.app() == "Toko" then
			openShop()
		end
	else
		closeShop()
		guide = false
	end
	shell.setOpen(open)
	render()
end

closePhone = function()
	setPhoneOpen(false)
end

openApp = function(id)
	if id == "Skuter" then
		closePhone()
		if player:GetAttribute(FlyConfig.ENABLED) ~= true then
			ReplicatedStorage:WaitForChild(ScooterConfig.REMOTE_NAME):FireServer("Toggle")
		end
		return
	end
	confirming = false
	closeShop()
	shell.showApp(id)
	if id == "Toko" then
		openShop()
	end
	render()
end

-- Tombol yang sama membuka dan menutup HP.
local launcher
launcher, launcherIcon = Glass.iconButton("PhoneButton", "smartphone-portrait", function()
	setPhoneOpen(not phone.Visible)
end)
launcher.Position = UDim2.new(0, 12, 0.32, 0)
launcher.Parent = gui

remote.OnClientEvent:Connect(function(current, objective, requestId, ok, reason, modelUserId)
	if objective == "ModelStart" then
		local pending = pendingModelStart
		project = current
		JobEditor.setProject(project)
		if pending and pending.requestId == requestId then
			pendingModelStart = nil
			local partnerStillReady = not pending.modelUserId or modelPartnerUserId == modelUserId
			if ok and partnerStillReady and phone.Visible and project and project.id == pending.projectId then
				openCapture(pending.projectId, "Model", pending.label, pending.example, modelUserId, pending.modelKind)
			else
				if ok then
					remote:FireServer("StopModelPhoto", pending.projectId)
				end
				modelMessage = if reason == "project" then "Simpan dua foto objek sebelum meminta model."
					elseif reason == "consent" then "Teman belum menyetujui atau sudah berhenti berpose."
					elseif reason == "distance" then "Dekatkan teman ke lokasi foto model."
					elseif not partnerStillReady then "Teman sudah berhenti berpose."
					else "Pelanggan belum siap. Coba lagi sebentar."
			end
		end
		render()
		return
	end
	if not project or not current or project.id ~= current.id then
		JobCamera.clear()
		confirming = false
		modelMessage = nil
		collaborationMessage = nil
		modelPartnerUserId = nil
		modelPartnerName = nil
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
player:GetAttributeChangedSignal(Rupiah.REPUTATION_ATTRIBUTE):Connect(render)
-- Gaji masuk tiap menit; jangan gambar ulang aplikasi lain, nanti tombolnya hilang saat sedang diklik.
player:GetAttributeChangedSignal(Rupiah.BALANCE_ATTRIBUTE):Connect(function()
	if shell.app() == "Dompet" then
		render()
	else
		updateWidgets()
	end
end)
updateWidgets()
player:GetAttributeChangedSignal(Rupiah.STATUS_ATTRIBUTE):Connect(render)
remote:FireServer("Sync")
