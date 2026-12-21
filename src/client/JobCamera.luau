local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Input = game:GetService("UserInputService")
local Capture = game:GetService("CaptureService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Photo = require(script.Parent.JobCameraPhoto)
local createView = require(script.Parent.JobCameraView)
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

	local view = createView(player:WaitForChild("PlayerGui"), options.example)
	local mode, fov, mouse = player.CameraMode, camera.FieldOfView, Input.MouseBehavior
	local connections = {}
	local function listen(signal, callback)
		table.insert(connections, signal:Connect(callback))
	end
	local function close()
		closeActive = nil
		for _, connection in connections do
			connection:Disconnect()
		end
		photos:discard()
		view.gui:Destroy()
		player.CameraMode = mode
		camera.FieldOfView = fov
		Input.MouseBehavior = mouse
		if options.onClosed then
			options.onClosed()
		end
	end
	closeActive = close
	listen(player.CharacterRemoving, close)
	listen(workspace:GetPropertyChangedSignal("CurrentCamera"), close)
	player.CameraMode = Enum.CameraMode.LockFirstPerson
	camera.FieldOfView = 60

	local ray = RaycastParams.new()
	ray.FilterType = Enum.RaycastFilterType.Exclude
	ray.FilterDescendantsInstances = { character }
	local messages = {
		object = "Arahkan kamera ke " .. options.label,
		far = "Terlalu jauh, mendekatlah",
		near = "Terlalu dekat, mundur sedikit",
		blocked = "Objek terhalang, geser posisi",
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
		local hit = workspace:Raycast(camera.CFrame.Position, offset, ray)
		local blocked = hit and hit.Instance ~= target and not hit.Instance:IsDescendantOf(target)
		local problem = Photo.problem(visible, offset.Magnitude, blocked, options.minDistance, options.maxDistance)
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
	local function resume(message)
		pending = nil
		photos:discard()
		view.review.Visible = false
		view.image.Image = ""
		view.aim.Visible = true
		view.hint.Text = message
		noticeUntil = os.clock() + 2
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
		local function finish(image)
			if closeActive ~= close or pending ~= shot or view.review.Visible then
				return
			end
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
		resume("Bidik lagi")
	end)
	listen(view.save.Activated, function()
		if pending and pending:save(function(frame)
			local accepted
			local connection
			connection = jobsRemote.OnClientEvent:Connect(function(current, objective, requestId, ok, reason, score)
				if requestId == frame.requestId then
					accepted = { ok, reason, score }
				end
			end)
			frame.requestId = game:GetService("HttpService"):GenerateGUID(false)
			jobsRemote:FireServer("SavePhoto", options.projectId, options.objective, frame, frame.requestId)
			local deadline = os.clock() + 5
			repeat task.wait() until accepted or os.clock() >= deadline
			connection:Disconnect()
			if accepted and accepted[1] then frame.score = accepted[3] end
			return accepted ~= nil and accepted[1], accepted and accepted[2]
		end) then
			local result = photos:get(options.id)
			result.tone = tones[tone][1]
			result.brightness = brightness[level]
			close()
			if options.onSaved then
				options.onSaved(result)
			end
		else
			view.hint.Text = "Foto ditolak server, hasil lama tetap tersimpan"
		end
	end)
	listen(Input.InputBegan, function(input, processed)
		if processed then return end
		if input.KeyCode == Enum.KeyCode.X then
			close()
		elseif input.KeyCode == Enum.KeyCode.F then
			shutter()
		elseif input.KeyCode == Enum.KeyCode.E then
			zoom(-10)
		elseif input.KeyCode == Enum.KeyCode.Q then
			zoom(10)
		end
	end)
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
