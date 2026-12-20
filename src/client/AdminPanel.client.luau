--!strict
-- Panel admin: tombol kaca di kanan atas baris tombol Roblox, popup dengan sidebar pemain,
-- data waktu bermain, dan aksi tambah saldo. Semua izin dicek ulang oleh AdminPanel.server.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local AdminConfig = require(Shared:WaitForChild("AdminConfig"))
local Rupiah = require(Shared:WaitForChild("Rupiah"))
local Glass = require(script.Parent:WaitForChild("Glass"))

local player = Players.LocalPlayer

-- Server selalu menetapkan atribut ini (true atau false) saat pemain masuk.
for _ = 1, 120 do
	if player:GetAttribute(AdminConfig.ADMIN_ATTRIBUTE) ~= nil then
		break
	end
	task.wait(0.25)
end
if player:GetAttribute(AdminConfig.ADMIN_ATTRIBUTE) ~= true then
	return
end
local remote = ReplicatedStorage:WaitForChild(AdminConfig.REMOTE_NAME, 30) :: RemoteFunction

local GAP = 8
local TOPBAR_BUTTON_TOP = 12
local TOPBAR_BUTTON_HEIGHT = 44
local REFRESH_SECONDS = 5

local TEXT = Color3.fromRGB(250, 250, 252)
local MUTED = Color3.fromRGB(170, 175, 192)
local GAIN = Color3.fromRGB(134, 239, 172)
local ERROR = Color3.fromRGB(252, 165, 165)
local WARNING = Color3.fromRGB(252, 211, 77)
local INK = Color3.fromRGB(14, 16, 22)
local WHITE = Color3.new(1, 1, 1)

local POP_IN = TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
local POP_OUT = TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
local FADE = TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

local BOLD = Font.fromEnum(Enum.Font.BuilderSansBold)
local MEDIUM = Font.fromEnum(Enum.Font.BuilderSansMedium)

-- Pembantu UI --------------------------------------------------------------------------------

local function round(instance: Instance, radius: number)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, radius)
	corner.Parent = instance
end

local function makeLabel(parent: Instance, text: string, size: number, color: Color3, font: Font): TextLabel
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.FontFace = font
	label.Text = text
	label.TextSize = size
	label.TextColor3 = color
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.TextTruncate = Enum.TextTruncate.AtEnd
	label.Parent = parent
	return label
end

local function formatDuration(seconds: number?): string
	if not seconds then
		return "-"
	end
	local total = math.floor(seconds)
	local hours = total // 3600
	local minutes = total % 3600 // 60
	local secs = total % 60
	if hours > 0 then
		return `{hours}j {minutes}m {secs}d`
	elseif minutes > 0 then
		return `{minutes}m {secs}d`
	end
	return `{secs}d`
end

local function tint(button: TextButton, normal: number, hover: number)
	button.MouseEnter:Connect(function()
		TweenService:Create(button, FADE, { BackgroundTransparency = hover }):Play()
	end)
	button.MouseLeave:Connect(function()
		TweenService:Create(button, FADE, { BackgroundTransparency = normal }):Play()
	end)
end

local function invoke(action: string, userId: number, amount: number?): { [string]: any }
	local ok, result = pcall(function()
		return remote:InvokeServer(action, userId, amount)
	end)
	if ok and type(result) == "table" then
		return result
	end
	return { ok = false, message = "Server tidak merespons" }
end

-- Kerangka -----------------------------------------------------------------------------------

local gui = Instance.new("ScreenGui")
gui.Name = "AdminPanel"
gui.ResetOnSpawn = false
gui.ScreenInsets = Enum.ScreenInsets.TopbarSafeInsets
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.DisplayOrder = 5

-- Tombol di kanan atas, sejajar dengan tombol Roblox.
local openPill = Instance.new("Frame")
openPill.Name = "AdminButton"
openPill.AnchorPoint = Vector2.new(1, 0)
openPill.Position = UDim2.new(1, -GAP, 0, TOPBAR_BUTTON_TOP)
openPill.AutomaticSize = Enum.AutomaticSize.X
openPill.Size = UDim2.fromOffset(0, TOPBAR_BUTTON_HEIGHT)
Glass.apply(openPill)
openPill.Parent = gui

local openPadding = Instance.new("UIPadding")
openPadding.PaddingLeft = UDim.new(0, 18)
openPadding.PaddingRight = UDim.new(0, 18)
openPadding.Parent = openPill

local openLabel = makeLabel(openPill, "Admin", 20, TEXT, BOLD)
openLabel.AutomaticSize = Enum.AutomaticSize.X
openLabel.Size = UDim2.fromScale(0, 1)

local openButton = Instance.new("TextButton")
openButton.Name = "Hit"
openButton.BackgroundTransparency = 1
openButton.Text = ""
openButton.Size = UDim2.fromScale(1, 1)
openButton.Parent = openPill

-- Popup.
local panel = Instance.new("Frame")
panel.Name = "Panel"
panel.AnchorPoint = Vector2.new(0.5, 0.5)
panel.Position = UDim2.fromScale(0.5, 0.5)
panel.Size = UDim2.new(0.94, 0, 0.9, -8)
panel.Visible = false
Glass.apply(panel)
local panelCorner = panel:FindFirstChildOfClass("UICorner") :: UICorner
panelCorner.CornerRadius = UDim.new(0, 22)
panel.BackgroundTransparency = math.min(panel.BackgroundTransparency, 0.12) -- popup besar: butuh kontras lebih

-- ScreenGui terpisah: TopbarSafeInsets hanya selebar strip topbar, terlalu sempit untuk popup.
local popupGui = Instance.new("ScreenGui")
popupGui.Name = "AdminPopup"
popupGui.ResetOnSpawn = false
popupGui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
popupGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
popupGui.DisplayOrder = 6
panel.Parent = popupGui

local panelLimit = Instance.new("UISizeConstraint")
panelLimit.MaxSize = Vector2.new(660, 440)
panelLimit.Parent = panel

local panelScale = Instance.new("UIScale")
panelScale.Parent = panel

local HEADER_HEIGHT = 54

local title = makeLabel(panel, "Admin", 22, TEXT, BOLD)
title.Position = UDim2.fromOffset(22, 0)
title.Size = UDim2.new(1, -90, 0, HEADER_HEIGHT)

local closeButton = Instance.new("TextButton")
closeButton.Name = "Close"
closeButton.AnchorPoint = Vector2.new(1, 0)
closeButton.Position = UDim2.new(1, -12, 0, 10)
closeButton.Size = UDim2.fromOffset(34, 34)
closeButton.BackgroundColor3 = WHITE
closeButton.BackgroundTransparency = 0.9
closeButton.FontFace = BOLD
closeButton.Text = "×"
closeButton.TextSize = 26
closeButton.TextColor3 = TEXT
closeButton.AutoButtonColor = false
round(closeButton, 17)
tint(closeButton, 0.9, 0.78)
closeButton.Parent = panel

local divider = Instance.new("Frame")
divider.BackgroundColor3 = WHITE
divider.BackgroundTransparency = 0.88
divider.BorderSizePixel = 0
divider.Position = UDim2.fromOffset(16, HEADER_HEIGHT - 2)
divider.Size = UDim2.new(1, -32, 0, 1)
divider.Parent = panel

local body = Instance.new("Frame")
body.BackgroundTransparency = 1
body.Position = UDim2.fromOffset(0, HEADER_HEIGHT)
body.Size = UDim2.new(1, 0, 1, -HEADER_HEIGHT)
body.Parent = panel

-- Sidebar -------------------------------------------------------------------------------------

local sidebar = Instance.new("Frame")
sidebar.Name = "Sidebar"
sidebar.BackgroundTransparency = 1
sidebar.Position = UDim2.fromOffset(12, 0)
sidebar.Size = UDim2.new(0.3, 0, 1, -12)
local sidebarLimit = Instance.new("UISizeConstraint")
sidebarLimit.MinSize = Vector2.new(124, 0)
sidebarLimit.MaxSize = Vector2.new(200, math.huge)
sidebarLimit.Parent = sidebar
sidebar.Parent = body

local sidebarTitle = makeLabel(sidebar, "PLAYER", 12, MUTED, BOLD)
sidebarTitle.Position = UDim2.fromOffset(8, 4)
sidebarTitle.Size = UDim2.new(1, -16, 0, 22)

local list = Instance.new("ScrollingFrame")
list.Name = "Players"
list.BackgroundTransparency = 1
list.BorderSizePixel = 0
list.Position = UDim2.fromOffset(0, 28)
list.Size = UDim2.new(1, 0, 1, -28)
list.AutomaticCanvasSize = Enum.AutomaticSize.Y
list.CanvasSize = UDim2.new()
list.ScrollBarThickness = 3
list.ScrollBarImageColor3 = WHITE
list.ScrollBarImageTransparency = 0.6
list.Parent = sidebar

local listLayout = Instance.new("UIListLayout")
listLayout.Padding = UDim.new(0, 4)
listLayout.SortOrder = Enum.SortOrder.LayoutOrder
listLayout.Parent = list

-- Konten --------------------------------------------------------------------------------------

local content = Instance.new("Frame")
content.Name = "Content"
content.BackgroundTransparency = 1
content.Position = UDim2.new(0.3, 20, 0, 0)
content.Size = UDim2.new(0.7, -32, 1, -12)
content.Parent = body

local contentOffset = Instance.new("UIPadding")
contentOffset.Parent = content

local emptyLabel = makeLabel(content, "Pilih pemain di sidebar", 18, MUTED, MEDIUM)
emptyLabel.AnchorPoint = Vector2.new(0.5, 0.5)
emptyLabel.Position = UDim2.fromScale(0.5, 0.5)
emptyLabel.Size = UDim2.new(1, 0, 0, 30)
emptyLabel.TextXAlignment = Enum.TextXAlignment.Center

local detail = Instance.new("ScrollingFrame")
detail.Name = "Detail"
detail.BackgroundTransparency = 1
detail.BorderSizePixel = 0
detail.Size = UDim2.fromScale(1, 1)
detail.AutomaticCanvasSize = Enum.AutomaticSize.Y
detail.CanvasSize = UDim2.new()
detail.ScrollBarThickness = 3
detail.ScrollBarImageColor3 = WHITE
detail.ScrollBarImageTransparency = 0.6
detail.Visible = false
detail.Parent = content

local detailLayout = Instance.new("UIListLayout")
detailLayout.Padding = UDim.new(0, 12)
detailLayout.SortOrder = Enum.SortOrder.LayoutOrder
detailLayout.Parent = detail

-- Kepala: foto, nama, akun.
local profile = Instance.new("Frame")
profile.Name = "Profile"
profile.LayoutOrder = 1
profile.BackgroundTransparency = 1
profile.Size = UDim2.new(1, 0, 0, 58)
profile.Parent = detail

local avatar = Instance.new("ImageLabel")
avatar.BackgroundColor3 = WHITE
avatar.BackgroundTransparency = 0.9
avatar.Size = UDim2.fromOffset(58, 58)
round(avatar, 29)
avatar.Parent = profile

local displayName = makeLabel(profile, "", 20, TEXT, BOLD)
displayName.Position = UDim2.fromOffset(70, 6)
displayName.Size = UDim2.new(1, -70, 0, 26)
local accountName = makeLabel(profile, "", 14, MUTED, MEDIUM)
accountName.Position = UDim2.fromOffset(70, 32)
accountName.Size = UDim2.new(1, -70, 0, 20)

-- Kartu data.
local stats = Instance.new("Frame")
stats.Name = "Stats"
stats.LayoutOrder = 2
stats.BackgroundColor3 = WHITE
stats.BackgroundTransparency = 0.93
stats.Size = UDim2.new(1, 0, 0, 0)
stats.AutomaticSize = Enum.AutomaticSize.Y
round(stats, 14)
stats.Parent = detail

local statsPadding = Instance.new("UIPadding")
statsPadding.PaddingLeft = UDim.new(0, 14)
statsPadding.PaddingRight = UDim.new(0, 14)
statsPadding.PaddingTop = UDim.new(0, 6)
statsPadding.PaddingBottom = UDim.new(0, 6)
statsPadding.Parent = stats

local statsLayout = Instance.new("UIListLayout")
statsLayout.SortOrder = Enum.SortOrder.LayoutOrder
statsLayout.Parent = stats

local function statRow(order: number, name: string): TextLabel
	local row = Instance.new("Frame")
	row.LayoutOrder = order
	row.BackgroundTransparency = 1
	row.Size = UDim2.new(1, 0, 0, 34)
	row.Parent = stats
	local key = makeLabel(row, name, 15, MUTED, MEDIUM)
	key.Size = UDim2.new(0.5, 0, 1, 0)
	local value = makeLabel(row, "-", 17, TEXT, BOLD)
	value.AnchorPoint = Vector2.new(1, 0)
	value.Position = UDim2.fromScale(1, 0)
	value.Size = UDim2.new(0.5, 0, 1, 0)
	value.TextXAlignment = Enum.TextXAlignment.Right
	return value
end

local balanceValue = statRow(1, "Saldo")
local sessionValue = statRow(2, "Waktu bermain sesi ini")
local totalValue = statRow(3, "Total waktu bermain")

-- Tambah saldo.
local grant = Instance.new("Frame")
grant.Name = "Grant"
grant.LayoutOrder = 3
grant.BackgroundTransparency = 1
grant.Size = UDim2.new(1, 0, 0, 0)
grant.AutomaticSize = Enum.AutomaticSize.Y
grant.Parent = detail

local grantLayout = Instance.new("UIListLayout")
grantLayout.Padding = UDim.new(0, 8)
grantLayout.SortOrder = Enum.SortOrder.LayoutOrder
grantLayout.Parent = grant

local grantTitle = makeLabel(grant, "Tambah saldo", 16, TEXT, BOLD)
grantTitle.LayoutOrder = 1
grantTitle.Size = UDim2.new(1, 0, 0, 22)

local amountBox = Instance.new("TextBox")
amountBox.Name = "Amount"
amountBox.LayoutOrder = 2
amountBox.Size = UDim2.new(1, 0, 0, 42)
amountBox.BackgroundColor3 = WHITE
amountBox.BackgroundTransparency = 0.9
amountBox.ClearTextOnFocus = false
amountBox.FontFace = BOLD
amountBox.PlaceholderText = "Nominal, mis. 50000"
amountBox.PlaceholderColor3 = MUTED
amountBox.Text = ""
amountBox.TextSize = 18
amountBox.TextColor3 = TEXT
amountBox.TextXAlignment = Enum.TextXAlignment.Left
round(amountBox, 12)
local amountPadding = Instance.new("UIPadding")
amountPadding.PaddingLeft = UDim.new(0, 14)
amountPadding.PaddingRight = UDim.new(0, 14)
amountPadding.Parent = amountBox
local amountStroke = Instance.new("UIStroke")
amountStroke.Color = WHITE
amountStroke.Transparency = 0.85
amountStroke.Parent = amountBox
amountBox.Parent = grant

local preview = makeLabel(grant, "", 14, MUTED, MEDIUM)
preview.LayoutOrder = 3
preview.Size = UDim2.new(1, 0, 0, 18)

local submit = Instance.new("TextButton")
submit.Name = "Submit"
submit.LayoutOrder = 4
submit.Size = UDim2.new(1, 0, 0, 42)
submit.BackgroundColor3 = GAIN
submit.BackgroundTransparency = 0.05
submit.AutoButtonColor = false
submit.FontFace = BOLD
submit.Text = "Tambah saldo"
submit.TextSize = 18
submit.TextColor3 = INK
round(submit, 12)
tint(submit, 0.05, 0.2)
submit.Parent = grant

local resultLabel = makeLabel(grant, "", 14, MUTED, MEDIUM)
resultLabel.LayoutOrder = 5
resultLabel.TextWrapped = true
resultLabel.TextTruncate = Enum.TextTruncate.None
resultLabel.AutomaticSize = Enum.AutomaticSize.Y
resultLabel.Size = UDim2.new(1, 0, 0, 18)

-- Status ----------------------------------------------------------------------------------------

local selected: Player? = nil
local itemButtons: { [Player]: TextButton } = {}
local requestId = 0
local busy = false
local loaded: { receivedAt: number, session: number?, total: number? }? = nil

local function setResult(text: string, color: Color3)
	resultLabel.Text = text
	resultLabel.TextColor3 = color
end

local function amountFromText(text: string): number?
	local digits = string.gsub(text, "%D", "")
	if digits == "" or #digits > 12 then
		return nil
	end
	return tonumber(digits)
end

local formatting = false
amountBox:GetPropertyChangedSignal("Text"):Connect(function()
	if formatting then
		return
	end
	local amount = amountFromText(amountBox.Text)
	formatting = true
	local formatted = if amount then string.gsub(Rupiah.format(amount), "^Rp ", "") else ""
	if amountBox.Text ~= formatted then
		amountBox.Text = formatted
		amountBox.CursorPosition = #formatted + 1
	end
	formatting = false
	preview.Text = if amount then Rupiah.format(amount) else ""
end)

local function showDetails(reply: { [string]: any })
	balanceValue.Text = if type(reply.balance) == "number" then Rupiah.format(reply.balance) else "Memuat..."
	loaded = { receivedAt = os.clock(), session = reply.sessionSeconds, total = reply.totalSeconds }
	if reply.status == "Temporary" then
		balanceValue.TextColor3 = WARNING
	else
		balanceValue.TextColor3 = TEXT
	end
end

local function tickClock()
	local data = loaded
	if not data then
		return
	end
	local elapsed = os.clock() - data.receivedAt
	sessionValue.Text = formatDuration(if data.session then data.session + elapsed else nil)
	totalValue.Text = formatDuration(if data.total then data.total + elapsed else nil)
end

local function refreshDetails(target: Player)
	requestId += 1
	local mine = requestId
	task.spawn(function()
		local reply = invoke("details", target.UserId)
		if mine ~= requestId or selected ~= target then
			return
		end
		if reply.ok then
			showDetails(reply)
			tickClock()
		else
			setResult(tostring(reply.message), ERROR)
		end
	end)
end

local function highlight()
	for target, button in itemButtons do
		local on = target == selected
		TweenService:Create(button, FADE, { BackgroundTransparency = if on then 0.8 else 1 }):Play()
	end
end

local function select(target: Player?)
	selected = target
	loaded = nil
	highlight()
	emptyLabel.Visible = target == nil
	detail.Visible = target ~= nil
	if not target then
		return
	end

	displayName.Text = target.DisplayName
	accountName.Text = `@{target.Name}`
	avatar.Image = ""
	balanceValue.Text = "Memuat..."
	balanceValue.TextColor3 = TEXT
	sessionValue.Text = "-"
	totalValue.Text = "-"
	amountBox.Text = ""
	setResult("", MUTED)
	detail.CanvasPosition = Vector2.zero

	task.spawn(function()
		local ok, image = pcall(function()
			return Players:GetUserThumbnailAsync(target.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size100x100)
		end)
		if ok and selected == target then
			avatar.Image = image
		end
	end)
	refreshDetails(target)
end

local function rebuildList()
	for _, button in itemButtons do
		button:Destroy()
	end
	table.clear(itemButtons)

	local everyone = Players:GetPlayers()
	table.sort(everyone, function(a, b)
		return string.lower(a.DisplayName) < string.lower(b.DisplayName)
	end)
	for index, target in everyone do
		local item = Instance.new("TextButton")
		item.Name = target.Name
		item.LayoutOrder = index
		item.Size = UDim2.new(1, -4, 0, 46)
		item.BackgroundColor3 = WHITE
		item.BackgroundTransparency = if target == selected then 0.8 else 1
		item.AutoButtonColor = false
		item.Text = ""
		round(item, 12)

		local name = makeLabel(item, target.DisplayName, 15, TEXT, BOLD)
		name.Position = UDim2.fromOffset(10, 5)
		name.Size = UDim2.new(1, -20, 0, 20)
		local handle = makeLabel(item, `@{target.Name}`, 12, MUTED, MEDIUM)
		handle.Position = UDim2.fromOffset(10, 24)
		handle.Size = UDim2.new(1, -20, 0, 16)

		item.MouseEnter:Connect(function()
			if target ~= selected then
				TweenService:Create(item, FADE, { BackgroundTransparency = 0.92 }):Play()
			end
		end)
		item.MouseLeave:Connect(function()
			if target ~= selected then
				TweenService:Create(item, FADE, { BackgroundTransparency = 1 }):Play()
			end
		end)
		item.Activated:Connect(function()
			select(target)
		end)
		item.Parent = list
		itemButtons[target] = item
	end
	sidebarTitle.Text = `PLAYER ({#everyone})`
end

Players.PlayerAdded:Connect(rebuildList)
Players.PlayerRemoving:Connect(function(leaving)
	task.defer(function()
		rebuildList()
		if selected == leaving then
			select(nil)
			emptyLabel.Text = "Pemain sudah keluar"
		end
	end)
end)

local function submitGrant()
	local target = selected
	if busy or not target then
		return
	end
	local amount = amountFromText(amountBox.Text)
	if not amount or amount < 1 then
		setResult("Masukkan nominal lebih dari 0", ERROR)
		return
	end
	if amount > AdminConfig.MAX_GRANT then
		setResult(`Maksimal {Rupiah.format(AdminConfig.MAX_GRANT)} sekali tambah`, ERROR)
		return
	end

	busy = true
	submit.Text = "Memproses..."
	submit.BackgroundTransparency = 0.5
	task.spawn(function()
		local reply = invoke("addBalance", target.UserId, amount)
		busy = false
		submit.Text = "Tambah saldo"
		submit.BackgroundTransparency = 0.05
		if selected ~= target then
			return
		end
		if reply.ok then
			amountBox.Text = ""
			showDetails(reply)
			tickClock()
			setResult(tostring(reply.message), if reply.status == "Temporary" then WARNING else GAIN)
		else
			setResult(tostring(reply.message), ERROR)
		end
	end)
end

submit.Activated:Connect(submitGrant)
amountBox.FocusLost:Connect(function(enterPressed)
	if enterPressed then
		submitGrant()
	end
end)

-- Buka dan tutup ---------------------------------------------------------------------------------

local isOpen = false

local function setOpen(open: boolean)
	if open == isOpen then
		return
	end
	isOpen = open
	if open then
		rebuildList()
		emptyLabel.Text = "Pilih pemain di sidebar"
		panelScale.Scale = 0.9
		panel.Visible = true
		TweenService:Create(panelScale, POP_IN, { Scale = 1 }):Play()
		if selected then
			refreshDetails(selected)
		end
	else
		amountBox:ReleaseFocus()
		local tween = TweenService:Create(panelScale, POP_OUT, { Scale = 0.9 })
		tween.Completed:Once(function()
			if not isOpen then
				panel.Visible = false
			end
		end)
		tween:Play()
	end
end

openButton.Activated:Connect(function()
	setOpen(not isOpen)
end)
closeButton.Activated:Connect(function()
	setOpen(false)
end)

task.spawn(function()
	local sinceRefresh = 0
	while true do
		task.wait(0.5)
		if isOpen and selected then
			tickClock()
			sinceRefresh += 0.5
			if sinceRefresh >= REFRESH_SECONDS and not busy then
				sinceRefresh = 0
				refreshDetails(selected)
			end
		else
			sinceRefresh = 0
		end
	end
end)

local playerGui = player:WaitForChild("PlayerGui")
popupGui.Parent = playerGui
gui.Parent = playerGui
rebuildList()
select(nil)
