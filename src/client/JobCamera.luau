local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Input = game:GetService("UserInputService")
local Capture = game:GetService("CaptureService")
local HttpService = game:GetService("HttpService")
local Prompts = game:GetService("ProximityPromptService")
local TextChatService = game:GetService("TextChatService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Photo = require(script.Parent.JobCameraPhoto)
local createView = require(script.Parent.JobCameraView)
local JobSight = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("JobSight"))
local player = Players.LocalPlayer
local jobsRemote = ReplicatedStorage:WaitForChild("VidlyJobs")
local photos = Photo.new()
local JobCamera = {}
local closeActive

local tones = {
	{ "Asli", Color3.new(1, 1, 1) },
	{ "Hangat", Color3.fromRGB(255, 229, 193) },
	{ "Sejuk", Color3.fromRGB(199, 231, 255) },
}
local brightness = { 0, 15, -15 }

-- Di atas Scooter dan Fly, supaya E tidak ikut menaikkan skuter saat memotret.
local INPUT_PRIORITY = 2000

local function isTyping()
	if Input:GetFocusedTextBox() then
		return true
	end
	local bar = TextChatService:FindFirstChildOfClass("ChatInputBarConfiguration")
	return bar ~= nil and bar.IsFocused
end

-- Keluar dari LockFirstPerson tidak memundurkan kamera, jadi kursor tetap terkunci di tengah layar.
-- Batas minimum zoom dinaikkan sebentar agar kamera kembali ke jarak semula.
local pendingZoom

local function finishZoom()
	if pendingZoom then
		player.CameraMinZoomDistance = pendingZoom.minimum
		pendingZoom = nil
	end
end

local function zoomDistance(camera)
	return if pendingZoom then pendingZoom.distance else (camera.CFrame.Position - camera.Focus.Position).Magnitude
end

local function restoreZoom(distance)
	finishZoom()
	if player.CameraMode ~= Enum.CameraMode.Classic or distance <= player.CameraMinZoomDistance then
		return
	end
	local record = { minimum = player.CameraMinZoomDistance, distance = distance }
	pendingZoom = record
	player.CameraMinZoomDistance = math.min(distance, player.CameraMaxZoomDistance)
	task.delay(0.15, function()
		if pendingZoom == record then
			finishZoom()
		end
	end)
end

function JobCamera.close()
	if closeActive then
		closeActive()
	end
end

function JobCamera.clear()
	JobCamera.close()
	photos:clear()
end

function JobCamera.get(id)
	return photos:get(id)
end

-- resolve returns a BasePart or Model, including after streaming back in.
-- Only frame metadata should cross the network. The image stays on this client.
function JobCamera.open(options)
	JobCamera.close()
	local camera = workspace.CurrentCamera
	local character = player.Character
	if not camera or not character then
		return false
	end

	local playerGui = player:WaitForChild("PlayerGui")
	local distanceBefore = zoomDistance(camera)
	finishZoom()
	local mode, fov, mouse = player.CameraMode, camera.FieldOfView, Input.MouseBehavior
	local promptsEnabled = Prompts.Enabled
	Prompts.Enabled = false

	-- HP dan HUD menutupi bidikan. Kontrol sentuh tetap ada, kecuali saat foto diambil.
	local hidden = {}
	local touchGui
	for _, other in playerGui:GetChildren() do
		if other:IsA("ScreenGui") and other.Enabled then
			if other.Name == "TouchGui" then
				touchGui = other
			else
				other.Enabled = false
				table.insert(hidden, other)
			end
		end
	end
	local view = createView(playerGui, options.example)
	local function setCaptureUi(visible)
		view.gui.Enabled = visible
		if touchGui then
			touchGui.Enabled = visible
		end
	end

	local controls = Instance.new("InputContext")
	controls.Name = "JobCameraContext"
	controls.Priority = INPUT_PRIORITY
	controls.Sink = true
	local connections = {}
	local function listen(signal, callback)
		table.insert(connections, signal:Connect(callback))
	end
	local closed = false
	local function close()
		if closed then
			return
		end
		closed = true
		closeActive = nil
		for _, connection in connections do
			connection:Disconnect()
		end
		photos:discard()
		setCaptureUi(true)
		view.gui:Destroy()
		controls:Destroy()
		for _, other in hidden do
			other.Enabled = true
		end
		Prompts.Enabled = promptsEnabled
		player.CameraMode = mode
		camera.FieldOfView = fov
		Input.MouseBehavior = mouse
		restoreZoom(distanceBefore)
		if options.onClosed then
			options.onClosed()
		end
	end
	closeActive = close
	listen(player.CharacterRemoving, close)
	listen(workspace:GetPropertyChangedSignal("CurrentCamera"), close)
	player.CameraMode = Enum.CameraMode.LockFirstPerson
	camera.FieldOfView = 60

	local ray = JobSight.params({ character })
	local messages = {
		object = "Arahkan kamera ke " .. options.label,
		far = "Terlalu jauh, mendekatlah",
		near = "Terlalu dekat, mundur sedikit",
		blocked = "Objek terhalang, geser posisi",
		turned = "Model membelakangi kamera, pindah ke depannya",
	}
	local rejections = {
		project = "Proyek ini sudah tidak aktif.",
		target = "Model sudah pergi. Keluar lalu mulai foto model lagi.",
		camera = "Posisi kamera tidak terbaca. Diam sebentar lalu foto lagi.",
		composition = "Objek terlalu di pinggir. Taruh di tengah bingkai.",
		timeout = "Server belum menjawab. Coba foto lagi.",
	}

	local function inspect()
		local target = options.resolve()
		if not target or not target:IsDescendantOf(workspace) then
			return "object"
		end
		local center = if options.center then options.center(target) else target:GetPivot().Position
		if not center then
			return "object"
		end
		local point, visible = camera:WorldToViewportPoint(center)
		local offset = center - camera.CFrame.Position
		local sight
		if options.sight then
			sight = options.sight(target, camera.CFrame.Position, character)
		elseif not JobSight.canSee(camera.CFrame.Position, center, ray, target) then
			sight = "blocked"
		end
		local problem = Photo.problem(visible, offset.Magnitude, sight, options.minDistance, options.maxDistance)
		if problem then
			return problem
		end
		local size = camera.ViewportSize
		return nil, {
			camera = camera.CFrame,
			fov = camera.FieldOfView,
			viewport = size,
			aspect = size.X / size.Y,
			x = point.X / size.X,
			y = point.Y / size.Y,
			distance = offset.Magnitude,
		}
	end

	local pending
	local tone, level = 1, 1
	local function updatePreview()
		local delta = brightness[level]
		view.image.ImageColor3 = tones[tone][2]
		view.light.BackgroundColor3 = if delta < 0 then Color3.new() else Color3.new(1, 1, 1)
		view.light.BackgroundTransparency = 1 - math.abs(delta) / 100
		view.status.Text = string.format("%s  •  Cahaya %+d%%  •  Hanya sesi ini", tones[tone][1], delta)
	end

	local noticeUntil = 0
	local saving = false
	local function resume(message, duration)
		pending = nil
		saving = false
		photos:discard()
		view.review.Visible = false
		view.image.Image = ""
		view.aim.Visible = true
		view.hint.Text = message
		noticeUntil = os.clock() + (duration or 2)
	end

	local function shutter()
		if pending then
			return
		end
		local problem, frame = inspect()
		if problem then
			resume(messages[problem])
			return
		end
		local shot = photos:beginCapture(options.id, frame)
		pending = shot
		view.aim.Visible = false
		setCaptureUi(false)
		local function finish(image)
			if closeActive ~= close or pending ~= shot or view.review.Visible then
				return
			end
			setCaptureUi(true)
			if not shot:preview(image) then
				resume("Foto gagal, coba lagi")
				return
			end
			tone, level = 1, 1
			view.aspect.AspectRatio = frame.viewport.X / frame.viewport.Y
			view.image.Image = image
			updatePreview()
			view.review.Visible = true
			Input.MouseBehavior = Enum.MouseBehavior.Default
		end
		task.delay(8, finish)
		if not pcall(function()
			Capture:CaptureScreenshot(finish)
		end) then
			finish()
		end
	end

	local function zoom(change)
		if not pending then
			camera.FieldOfView = math.clamp(camera.FieldOfView + change, 20, 80)
		end
	end
	listen(view.zoomIn.Activated, function() zoom(-10) end)
	listen(view.zoomOut.Activated, function() zoom(10) end)
	listen(view.shutter.Activated, shutter)
	listen(view.exit.Activated, close)
	listen(view.tone.Activated, function()
		tone = tone % #tones + 1
		updatePreview()
	end)
	listen(view.brightness.Activated, function()
		level = level % #brightness + 1
		updatePreview()
	end)
	listen(view.retry.Activated, function()
		if not saving then
			resume("Bidik lagi")
		end
	end)

	local function submit(frame)
		local accepted
		local requestId = HttpService:GenerateGUID(false)
		frame.requestId = requestId
		local connection = jobsRemote.OnClientEvent:Connect(function(_, _, replyId, ok, reason, score)
			if replyId == requestId then
				accepted = { ok = ok, reason = reason, score = score }
			end
		end)
		jobsRemote:FireServer("SavePhoto", options.projectId, options.objective, frame, requestId)
		local deadline = os.clock() + 5
		repeat task.wait() until accepted or os.clock() >= deadline
		connection:Disconnect()
		if not accepted then
			return false, "timeout"
		end
		frame.score = accepted.score
		return accepted.ok, accepted.reason
	end
	listen(view.save.Activated, function()
		if saving or not pending then
			return
		end
		saving = true
		view.save.Text = "Menyimpan..."
		local saved, reason = pending:save(submit)
		if saved then
			local result = photos:get(options.id)
			result.tone = tones[tone][1]
			result.brightness = brightness[level]
			close()
			if options.onSaved then
				options.onSaved(result)
			end
		elseif not closed then
			view.save.Text = "Simpan"
			resume("Foto belum tersimpan. " .. (rejections[reason] or messages[reason] or "Coba lagi."), 3.5)
		end
	end)

	local function bind(name, key, callback)
		local action = Instance.new("InputAction")
		action.Name = name
		action.Type = Enum.InputActionType.Bool
		local binding = Instance.new("InputBinding")
		binding.KeyCode = key
		binding.Parent = action
		action.Parent = controls
		listen(action.Pressed, function()
			if not isTyping() then
				callback()
			end
		end)
	end
	bind("Exit", Enum.KeyCode.X, close)
	bind("Shutter", Enum.KeyCode.F, shutter)
	bind("ZoomIn", Enum.KeyCode.E, function() zoom(-10) end)
	bind("ZoomOut", Enum.KeyCode.Q, function() zoom(10) end)
	controls.Parent = ReplicatedStorage
	listen(RunService.PreRender, function()
		if pending or os.clock() < noticeUntil then return end
		local problem = inspect()
		view.outline.Color = if problem then Color3.fromRGB(255, 164, 81) else Color3.fromRGB(169, 255, 182)
		view.hint.Text = messages[problem] or "Siap difoto"
	end)
	resume("Gerakkan mouse atau geser layar. Atur zoom dengan + dan −.")
	return true
end

return JobCamera
