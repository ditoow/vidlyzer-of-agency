local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
local JobCamera = require(script.Parent.JobCamera)
local JobEditing = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("JobEditing"))
local Rupiah = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Rupiah"))
local JobEditorState = require(script.Parent.JobEditorState)
local remote = ReplicatedStorage:WaitForChild("VidlyJobEditor")
local state = JobEditorState.new(JobEditing)
local activeProject
local gui
local resultGui
local inputConnection

local cream = Color3.fromRGB(255, 247, 228)
local green = Color3.fromRGB(22, 65, 51)
local orange = Color3.fromRGB(255, 159, 75)

local photoNames = {
	Facade = "Depan kafe",
	Coffee = "Gelas kopi",
	Model = "Foto model",
	Panorama = "Panorama taman",
	Plants = "Detail tanaman",
}

local function percent(value)
	return `{if value > 0 then "+" else ""}{value}%`
end

local JobEditor = {}

local function clearGui()
	if inputConnection then
		inputConnection:Disconnect()
		inputConnection = nil
	end
	if gui then
		gui:Destroy()
		gui = nil
	end
end

function JobEditor.setProject(project)
	local changed = state:setProject(project)
	activeProject = project
	if changed then
		clearGui()
	end
end

-- Ticket 08 reads this local draft and sends only these three values for server scoring.
function JobEditor.getDraft()
	return state:getDraft()
end

function JobEditor.close()
	local wasOpen = state:isOpen()
	local draft = state:getDraft()
	state:close()
	clearGui()
	if wasOpen and draft then
		remote:FireServer("Close", draft.projectId)
	end
end

local function notify(message)
	pcall(function()
		StarterGui:SetCore("SendNotification", {
			Title = "Vidly Jobs",
			Text = message,
			Duration = 3,
		})
	end)
end

function JobEditor.showUnavailable(reason)
	local messages = {
		project = "Ambil atau lanjutkan proyek aktif terlebih dahulu.",
		photos = "Simpan tiga foto brief sebelum mengedit.",
		computer = "Gunakan salah satu komputer Studio.",
		distance = "Kamu terlalu jauh dari komputer.",
		editing = "Pilih foto utama, nuansa, dan kecerahan dulu.",
		data = "Data pemain belum siap. Coba kirim lagi sebentar.",
	}
	notify(messages[reason] or "Editor belum bisa dibuka.")
end

local function rounded(item, radius)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, radius)
	corner.Parent = item
end

local function makeLabel(parent, text, size, bold)
	local item = Instance.new("TextLabel")
	item.Size = UDim2.new(1, 0, 0, 0)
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

local function makeButton(parent, text, onActivated)
	local item = Instance.new("TextButton")
	item.Size = UDim2.new(1, 0, 0, 42)
	item.BackgroundColor3 = green
	item.TextColor3 = cream
	item.Font = Enum.Font.BuilderSansBold
	item.TextSize = 15
	item.TextWrapped = true
	item.Text = text
	rounded(item, 12)
	item.Activated:Connect(onActivated)
	item.Parent = parent
	return item
end

local function buildGui()
	local playerGui = player:WaitForChild("PlayerGui")
	local screen = Instance.new("ScreenGui")
	screen.Name = "VidlyJobEditor"
	screen.ResetOnSpawn = false
	screen.IgnoreGuiInset = true
	screen.DisplayOrder = 140
	screen.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	screen.Parent = playerGui
	gui = screen

	local shade = Instance.new("Frame")
	shade.Size = UDim2.fromScale(1, 1)
	shade.BackgroundColor3 = Color3.new(0, 0, 0)
	shade.BackgroundTransparency = 0.38
	shade.Active = true
	shade.Parent = screen

	local panel = Instance.new("Frame")
	panel.Size = UDim2.new(1, -24, 1, -24)
	panel.AnchorPoint = Vector2.new(0.5, 0.5)
	panel.Position = UDim2.fromScale(0.5, 0.5)
	panel.BackgroundColor3 = cream
	rounded(panel, 20)
	local limit = Instance.new("UISizeConstraint")
	limit.MaxSize = Vector2.new(700, 660)
	limit.Parent = panel
	panel.Parent = shade

	local title = makeLabel(panel, "Editor foto", 23, true)
	title.Position = UDim2.fromOffset(18, 12)
	title.Size = UDim2.new(1, -112, 0, 34)

	local closeButton = Instance.new("TextButton")
	closeButton.Size = UDim2.fromOffset(80, 38)
	closeButton.Position = UDim2.new(1, -94, 0, 10)
	closeButton.BackgroundColor3 = green
	closeButton.TextColor3 = cream
	closeButton.Font = Enum.Font.BuilderSansBold
	closeButton.TextSize = 14
	closeButton.Text = "Tutup"
	closeButton.Modal = true
	rounded(closeButton, 12)
	closeButton.Activated:Connect(JobEditor.close)
	closeButton.Parent = panel

	local body = Instance.new("ScrollingFrame")
	body.Position = UDim2.fromOffset(18, 58)
	body.Size = UDim2.new(1, -36, 1, -72)
	body.BackgroundTransparency = 1
	body.BorderSizePixel = 0
	body.AutomaticCanvasSize = Enum.AutomaticSize.Y
	body.CanvasSize = UDim2.new()
	body.ScrollBarThickness = 5
	body.ScrollBarImageColor3 = green
	body.Parent = panel

	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 8)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = body
	local order = 0
	local function orderNext(item)
		order += 1
		item.LayoutOrder = order
	end

	local hint = makeLabel(body, "Pilih foto utama dan sesuaikan tampilannya dengan contoh brief.", 14, false)
	orderNext(hint)

	local preview = Instance.new("ImageLabel")
	preview.Name = "OriginalPhotoPreview"
	preview.Size = UDim2.new(1, 0, 0, 250)
	preview.BackgroundColor3 = green
	preview.BorderSizePixel = 0
	preview.ScaleType = Enum.ScaleType.Fit
	orderNext(preview)
	rounded(preview, 12)
	preview.Parent = body

	local light = Instance.new("Frame")
	light.Name = "BrightnessPreview"
	light.Size = UDim2.fromScale(1, 1)
	light.BackgroundColor3 = Color3.new(1, 1, 1)
	light.BackgroundTransparency = 1
	light.BorderSizePixel = 0
	light.Parent = preview

	local target = makeLabel(body, "", 13, false)
	orderNext(target)

	local coverLabel = makeLabel(body, "FOTO UTAMA", 14, true)
	orderNext(coverLabel)
	local coverButtons = {}
	for _, objective in JobEditing.covers do
		local button = makeButton(body, photoNames[objective], function() end)
		orderNext(button)
		coverButtons[objective] = button
	end

	local toneLabel = makeLabel(body, "NUANSA WARNA", 14, true)
	orderNext(toneLabel)
	local toneButtons = {}
	for _, tone in JobEditing.tones do
		local button = makeButton(body, tone.name, function() end)
		orderNext(button)
		toneButtons[tone.name] = button
	end

	local brightnessLabel = makeLabel(body, "KECERAHAN", 14, true)
	orderNext(brightnessLabel)
	local brightnessButtons = {}
	for _, value in JobEditing.brightness do
		local button = makeButton(body, percent(value), function() end)
		orderNext(button)
		brightnessButtons[value] = button
	end

	local sessionNote = makeLabel(body, "Draft tersimpan otomatis selama sesi ini; menutup editor tidak menghapus foto.", 13, false)
	orderNext(sessionNote)
	local submitButton = makeButton(body, "Kirim proyek ke klien", function()
		local draft = state:getDraft()
		if draft and state:isComplete() then
			remote:FireServer("Submit", draft.projectId, draft)
		end
	end)
	orderNext(submitButton)

	local function refresh()
		local draft = state:getDraft()
		if not draft or not activeProject then
			return
		end
		local photo = JobCamera.get(draft.cover or (activeProject.objectives or JobEditing.covers)[1])
		if photo then
			preview.Image = photo.image
			local viewport = photo.frame and photo.frame.viewport
			if viewport and viewport.Y > 0 then
				local ratio = preview:FindFirstChildOfClass("UIAspectRatioConstraint")
				if not ratio then
					ratio = Instance.new("UIAspectRatioConstraint")
					ratio.Parent = preview
				end
				ratio.AspectRatio = viewport.X / viewport.Y
			end
		end
		local color = JobEditing.toneColor(draft.tone)
		if color then
			preview.ImageColor3 = Color3.fromRGB(color[1], color[2], color[3])
		end
		local brightness = draft.brightness or 0
		light.BackgroundColor3 = if brightness < 0 then Color3.new() else Color3.new(1, 1, 1)
		light.BackgroundTransparency = 1 - math.abs(brightness) / 100
		target.Text = `Brief: foto utama {photoNames[activeProject.cover]}  ·  nuansa {activeProject.tone}  ·  kecerahan {percent(activeProject.brightness)}`
		for objective, button in coverButtons do
			local available = JobEditing.isCover(objective, activeProject)
			button.Visible = available
			button.Size = if available then UDim2.new(1, 0, 0, 42) else UDim2.new(1, 0, 0, 0)
			if not available then
				continue
			end
			local selected = draft.cover == objective
			button.BackgroundColor3 = if selected then orange else green
			button.TextColor3 = if selected then green else cream
			button.Text = `{if selected then "✓  " else ""}{photoNames[objective]}`
		end
		for name, button in toneButtons do
			local selected = draft.tone == name
			button.BackgroundColor3 = if selected then orange else green
			button.TextColor3 = if selected then green else cream
			button.Text = `{if selected then "✓  " else ""}{name}`
		end
		for value, button in brightnessButtons do
			local selected = draft.brightness == value
			button.BackgroundColor3 = if selected then orange else green
			button.TextColor3 = if selected then green else cream
			button.Text = `{if selected then "✓  " else ""}{percent(value)}`
		end
		local complete = state:isComplete()
		submitButton.Active = complete
		submitButton.AutoButtonColor = complete
		submitButton.BackgroundColor3 = if complete then orange else Color3.fromRGB(205, 200, 186)
		submitButton.TextColor3 = green
		submitButton.Text = if complete then "Kirim proyek ke klien" else "Pilih foto, nuansa, dan kecerahan dulu"
	end

	for objective, button in coverButtons do
		button.Activated:Connect(function()
			state:setCover(objective, function(key)
				return JobCamera.get(key)
			end)
			refresh()
		end)
	end
	for name, button in toneButtons do
		button.Activated:Connect(function()
			state:setTone(name)
			refresh()
		end)
	end
	for value, button in brightnessButtons do
		button.Activated:Connect(function()
			state:setBrightness(value)
			refresh()
		end)
	end

	inputConnection = UserInputService.InputBegan:Connect(function(input, processed)
		if not processed and input.KeyCode == Enum.KeyCode.Escape then
			JobEditor.close()
		end
	end)
	refresh()
end

function JobEditor.open(project)
	JobEditor.setProject(project)
	local opened, reason = state:open(function(objective)
		return JobCamera.get(objective)
	end)
	if not opened then
		JobEditor.showUnavailable(reason)
		remote:FireServer("Close", if project then project.id else nil)
		return false, reason
	end
	if not gui then
		buildGui()
	end
	return true
end

function JobEditor.showResult(result)
	if type(result) ~= "table" or type(result.score) ~= "number" or type(result.stars) ~= "number"
		or type(result.photoScores) ~= "table" or type(result.editingParts) ~= "table"
	then
		return
	end
	clearGui()
	local screen = Instance.new("ScreenGui")
	screen.Name = "VidlyJobResult"
	screen.ResetOnSpawn = false
	screen.IgnoreGuiInset = true
	screen.DisplayOrder = 150
	screen.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	screen.Parent = player:WaitForChild("PlayerGui")
	resultGui = screen

	local shade = Instance.new("Frame")
	shade.Size = UDim2.fromScale(1, 1)
	shade.BackgroundColor3 = Color3.new(0, 0, 0)
	shade.BackgroundTransparency = 0.38
	shade.Parent = screen
	local panel = Instance.new("Frame")
	panel.Size = UDim2.new(1, -28, 0, 490)
	panel.AnchorPoint = Vector2.new(0.5, 0.5)
	panel.Position = UDim2.fromScale(0.5, 0.5)
	panel.BackgroundColor3 = cream
	rounded(panel, 20)
	local limit = Instance.new("UISizeConstraint")
	limit.MaxSize = Vector2.new(440, 490)
	limit.Parent = panel
	panel.Parent = shade

	local title = makeLabel(panel, result.name or "Vidly Jobs", 23, true)
	title.Position = UDim2.fromOffset(20, 16)
	title.Size = UDim2.new(1, -40, 0, 34)
	local stars = math.clamp(result.stars, 1, 5)
	local scoreText = string.rep("★", stars) .. string.rep("☆", 5 - stars)
	local score = makeLabel(panel, scoreText, 26, true)
	score.Position = UDim2.fromOffset(20, 58)
	score.Size = UDim2.new(1, -40, 0, 36)
	score.TextColor3 = Color3.fromRGB(222, 142, 52)

	local body = Instance.new("ScrollingFrame")
	body.Position = UDim2.fromOffset(20, 104)
	body.Size = UDim2.new(1, -40, 1, -160)
	body.BackgroundTransparency = 1
	body.BorderSizePixel = 0
	body.AutomaticCanvasSize = Enum.AutomaticSize.Y
	body.CanvasSize = UDim2.new()
	body.ScrollBarThickness = 4
	body.ScrollBarImageColor3 = green
	body.Parent = panel
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 7)
	layout.Parent = body
	local function line(text, bold)
		makeLabel(body, text, 16, bold)
	end

	line(string.format("Nilai akhir %d/100", result.score), true)
	local photoNames = {
		Facade = "depan",
		Coffee = "kopi",
		Model = "model",
		Panorama = "panorama",
		Plants = "tanaman",
	}
	local photoLines = {}
	for _, objective in result.photoKeys or { "Facade", "Coffee", "Model" } do
		table.insert(photoLines, string.format("%s %d/20", photoNames[objective] or objective, result.photoScores[objective]))
	end
	line("Foto: " .. table.concat(photoLines, " · "))
	line(string.format("Editing: foto utama %d/10 · warna %d/15 · kecerahan %d/15",
		result.editingParts.cover, result.editingParts.tone, result.editingParts.brightness))
	line("Bayaran dasar  " .. Rupiah.format(result.baseFee))
	line("Bonus kualitas  " .. Rupiah.format(result.qualityBonus))
	if (result.collaborationBonus or 0) > 0 then
		line("Bonus kolaborasi  " .. Rupiah.format(result.collaborationBonus))
	end
	line("Total diterima  " .. Rupiah.format(result.payout), true)
	line(string.format("Reputasi kreator  +%d", result.reputation), true)

	local closeButton = Instance.new("TextButton")
	closeButton.Size = UDim2.new(1, -40, 0, 40)
	closeButton.Position = UDim2.new(0, 20, 1, -50)
	closeButton.BackgroundColor3 = green
	closeButton.TextColor3 = cream
	closeButton.Font = Enum.Font.BuilderSansBold
	closeButton.TextSize = 16
	closeButton.Text = "Tutup"
	closeButton.Modal = true
	rounded(closeButton, 12)
	closeButton.Activated:Connect(function()
		if resultGui == screen then
			resultGui = nil
		end
		screen:Destroy()
	end)
	closeButton.Parent = panel
end

return JobEditor
