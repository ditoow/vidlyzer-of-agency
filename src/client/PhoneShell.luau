--!strict
-- Bodi HP: bingkai, status bar, layar utama, dan bingkai aplikasi.
-- Isi aplikasi digambar pemanggil ke `body`; modul ini hanya mengurus tampilan HP dan navigasinya.

local TweenService = game:GetService("TweenService")

local WHITE = Color3.new(1, 1, 1)
local BLACK = Color3.new(0, 0, 0)
local CREAM = Color3.fromRGB(255, 247, 228)
local GREEN = Color3.fromRGB(22, 65, 51)
local ORANGE = Color3.fromRGB(255, 159, 75)

local MAX_HEIGHT = 690
local MIN_WIDTH = 310
local ASPECT = 0.495
-- Ruang untuk kapsul skuter di bawah layar. Layar HP mendatar terlalu pendek untuk menyisakannya.
local SCOOTER_SPACE = 70
local SHORT_SCREEN = 480
local BEZEL = 10
local SCREEN_RADIUS = 44
local STATUS_HEIGHT = 46
local HEADER_HEIGHT = 48
local HOME_BAR_HEIGHT = 24
local DOCK_HEIGHT = 92
local ICON_SIZE = 54
local BODY_POSITION = UDim2.fromOffset(18, STATUS_HEIGHT + HEADER_HEIGHT)

local ICON_FONT = "rbxasset://LuaPackages/Packages/_Index/BuilderIcons/BuilderIcons/BuilderIcons.json"
local FILLED = Font.new(ICON_FONT, Enum.FontWeight.Bold)
local TEXT = Font.fromEnum(Enum.Font.BuilderSans)
local TEXT_BOLD = Font.fromEnum(Enum.Font.BuilderSansBold)

local OPEN_TWEEN = TweenInfo.new(0.32, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
local APP_TWEEN = TweenInfo.new(0.22, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)

local DAYS = { "Minggu", "Senin", "Selasa", "Rabu", "Kamis", "Jumat", "Sabtu" }
local MONTHS = {
	"Januari", "Februari", "Maret", "April", "Mei", "Juni",
	"Juli", "Agustus", "September", "Oktober", "November", "Desember",
}

export type App = { id: string, name: string, title: string, icon: string, top: Color3, bottom: Color3 }

local function rounded(item: Instance, radius: number)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, radius)
	corner.Parent = item
end

local function gradient(item: Instance, color: ColorSequence, rotation: number)
	local fill = Instance.new("UIGradient")
	fill.Color = color
	fill.Rotation = rotation
	fill.Parent = item
end

local function frame(parent: Instance, name: string, size: UDim2, position: UDim2, color: Color3): Frame
	local item = Instance.new("Frame")
	item.Name = name
	item.Size = size
	item.Position = position
	item.BackgroundColor3 = color
	item.BorderSizePixel = 0
	item.Parent = parent
	return item
end

local function text(parent: Instance, value: string, size: number, font: Font, color: Color3): TextLabel
	local item = Instance.new("TextLabel")
	item.BackgroundTransparency = 1
	item.FontFace = font
	item.TextSize = size
	item.TextColor3 = color
	item.TextXAlignment = Enum.TextXAlignment.Left
	item.Text = value
	item.Parent = parent
	return item
end

local function hitArea(parent: Instance, onActivated: () -> ()): TextButton
	local hit = Instance.new("TextButton")
	hit.Name = "Hit"
	hit.BackgroundTransparency = 1
	hit.Text = ""
	hit.Size = UDim2.fromScale(1, 1)
	hit.ZIndex = 5
	hit.Activated:Connect(onActivated)
	hit.Parent = parent
	return hit
end

-- Kaca terang di atas wallpaper; UIBlur tidak dipakai karena hanya memburamkan dunia 3D di balik HP.
local function frosted(parent: Instance, name: string, radius: number): Frame
	local item = frame(parent, name, UDim2.new(), UDim2.new(), WHITE)
	item.BackgroundTransparency = 0.84
	rounded(item, radius)
	local rim = Instance.new("UIStroke")
	rim.Color = WHITE
	rim.Transparency = 0.78
	rim.Parent = item
	return item
end

local PhoneShell = {}

function PhoneShell.new(parent: ScreenGui, apps: { App }, callbacks: { onApp: (string) -> (), onClose: () -> () })
	local current: string? = nil
	local shell = {}

	-- Bodi -----------------------------------------------------------------------------------

	local root = frame(parent, "Phone", UDim2.new(), UDim2.new(), BLACK)
	root.AnchorPoint = Vector2.new(0.5, 0.5)
	root.BackgroundTransparency = 1
	root.Visible = false
	root.ZIndex = 2
	local restPosition = UDim2.fromScale(0.5, 0.5)
	local layoutHome: (compact: boolean) -> ()
	local function fit()
		local available = parent.AbsoluteSize
		local compact = available.Y < SHORT_SCREEN
		local reserved = if compact then 0 else SCOOTER_SPACE
		local height = math.min(available.Y - reserved - 12, MAX_HEIGHT)
		local width = math.min(available.X - 24, math.max(height * ASPECT, MIN_WIDTH))
		root.Size = UDim2.fromOffset(math.floor(width), math.floor(height))
		restPosition = UDim2.new(0.5, 0, 0.5, -reserved // 2)
		root.Position = restPosition
		layoutHome(compact)
	end

	local metal = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(214, 206, 194)),
		ColorSequenceKeypoint.new(0.5, Color3.fromRGB(128, 122, 114)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(196, 188, 176)),
	})
	local function sideButton(right: boolean, y: number, height: number)
		local position = if right then UDim2.new(1, -3, 0, y) else UDim2.fromOffset(-2, y)
		local item = frame(root, "SideButton", UDim2.fromOffset(5, height), position, Color3.fromRGB(150, 143, 134))
		rounded(item, 2)
	end
	sideButton(false, 104, 24)
	sideButton(false, 146, 44)
	sideButton(false, 200, 44)
	sideButton(true, 160, 70)

	local case = frame(root, "Case", UDim2.fromScale(1, 1), UDim2.new(), WHITE)
	case.Active = true -- klik di bodi HP tidak tembus ke dunia
	case.ZIndex = 2
	rounded(case, SCREEN_RADIUS + BEZEL)
	gradient(case, metal, 60)
	local glass = frame(case, "Bezel", UDim2.new(1, -6, 1, -6), UDim2.fromOffset(3, 3), Color3.fromRGB(8, 8, 10))
	rounded(glass, SCREEN_RADIUS + BEZEL - 3)

	local screen = frame(case, "Screen", UDim2.new(1, -BEZEL * 2, 1, -BEZEL * 2), UDim2.fromOffset(BEZEL, BEZEL), WHITE)
	screen.ZIndex = 2
	rounded(screen, SCREEN_RADIUS)
	-- Senja Blok M: biru malam, cahaya oranye menyapu diagonal, lalu gelap lagi.
	gradient(screen, ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(74, 26, 44)),
		ColorSequenceKeypoint.new(0.46, Color3.fromRGB(142, 54, 56)),
		ColorSequenceKeypoint.new(0.6, Color3.fromRGB(255, 176, 112)),
		ColorSequenceKeypoint.new(0.66, Color3.fromRGB(58, 92, 128)),
		ColorSequenceKeypoint.new(0.82, Color3.fromRGB(18, 38, 62)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(8, 14, 26)),
	}), 62)

	-- Status bar -----------------------------------------------------------------------------

	local status = frame(screen, "StatusBar", UDim2.new(1, 0, 0, STATUS_HEIGHT), UDim2.new(), WHITE)
	status.BackgroundTransparency = 1
	status.ZIndex = 4
	local clock = text(status, "", 15, TEXT_BOLD, WHITE)
	clock.Position = UDim2.fromOffset(30, 10)
	clock.Size = UDim2.fromOffset(60, 26)
	local island = frame(status, "Island", UDim2.fromOffset(92, 26), UDim2.new(0.5, 0, 0, 10), BLACK)
	island.AnchorPoint = Vector2.new(0.5, 0)
	rounded(island, 13)
	local lens = frame(island, "Lens", UDim2.fromOffset(10, 10), UDim2.new(1, -19, 0.5, -5), Color3.fromRGB(24, 28, 48))
	rounded(lens, 5)

	local statusTint: { Frame } = {}
	for index = 1, 4 do
		local height = 3 + index * 2
		local bar = frame(status, "Signal", UDim2.fromOffset(3, height), UDim2.new(1, -86 + index * 5, 0, 29 - height), WHITE)
		rounded(bar, 1)
		table.insert(statusTint, bar)
	end
	local wifi = text(status, "wifi-signal-good", 15, FILLED, WHITE)
	wifi.Position = UDim2.new(1, -59, 0, 15)
	wifi.Size = UDim2.fromOffset(16, 16)
	local battery = frame(status, "Battery", UDim2.fromOffset(21, 11), UDim2.new(1, -40, 0, 18), WHITE)
	battery.BackgroundTransparency = 0.65
	rounded(battery, 4)
	local charge = frame(battery, "Charge", UDim2.new(0.8, -2, 1, -4), UDim2.fromOffset(2, 2), WHITE)
	rounded(charge, 2)
	table.insert(statusTint, battery)
	table.insert(statusTint, charge)

	local function tintStatus(color: Color3)
		clock.TextColor3 = color
		wifi.TextColor3 = color
		for _, item in statusTint do
			item.BackgroundColor3 = color
		end
	end

	-- Layar utama ----------------------------------------------------------------------------

	local home = frame(screen, "Home", UDim2.fromScale(1, 1), UDim2.new(), WHITE)
	home.BackgroundTransparency = 1
	home.ZIndex = 2

	-- Bisa digulir supaya widget tetap terjangkau di layar HP mendatar yang pendek.
	local page = Instance.new("ScrollingFrame")
	page.Name = "Page"
	page.BackgroundTransparency = 1
	page.BorderSizePixel = 0
	page.Position = UDim2.fromOffset(16, STATUS_HEIGHT)
	page.Size = UDim2.new(1, -32, 1, -STATUS_HEIGHT - DOCK_HEIGHT - 58)
	page.CanvasSize = UDim2.new()
	page.AutomaticCanvasSize = Enum.AutomaticSize.Y
	page.ScrollBarThickness = 0
	page.Parent = home

	local date = text(page, "", 16, TEXT_BOLD, WHITE)
	date.Size = UDim2.new(1, 0, 0, 22)
	date.Position = UDim2.fromOffset(0, 14)
	date.TextXAlignment = Enum.TextXAlignment.Center
	local bigClock = text(page, "", 76, TEXT_BOLD, WHITE)
	bigClock.Size = UDim2.new(1, 0, 0, 74)
	bigClock.Position = UDim2.fromOffset(0, 36)
	bigClock.TextXAlignment = Enum.TextXAlignment.Center

	local compactors: { (boolean) -> () } = {}
	local function widget(name: string, x: number, icon: string, appId: string): (Frame, TextLabel, TextLabel, TextLabel)
		local item = frosted(page, name, 24)
		local glyph = text(item, icon, 22, FILLED, WHITE)
		glyph.Position = UDim2.fromOffset(14, 14)
		glyph.Size = UDim2.fromOffset(24, 24)
		local heading = text(item, "", 17, TEXT_BOLD, WHITE)
		heading.Size = UDim2.new(1, -24, 0, 20)
		heading.TextTruncate = Enum.TextTruncate.AtEnd
		local detail = text(item, "", 14, TEXT, WHITE)
		detail.Position = UDim2.fromOffset(14, 70)
		detail.Size = UDim2.new(1, -24, 0, 34)
		detail.TextWrapped = true
		detail.TextYAlignment = Enum.TextYAlignment.Top
		local footer = text(item, "", 13, TEXT, WHITE)
		footer.Position = UDim2.new(0, 14, 1, -42)
		footer.Size = UDim2.new(1, -24, 0, 16)
		footer.TextTruncate = Enum.TextTruncate.AtEnd
		hitArea(item, function()
			callbacks.onApp(appId)
		end)
		table.insert(compactors, function(compact)
			item.Size = UDim2.new(0.5, -6, 0, if compact then 90 else 150)
			item.Position = UDim2.new(x, if x > 0 then 6 else 0, 0, if compact then 2 else 132)
			heading.Position = UDim2.fromOffset(14, if compact then 14 else 48)
			glyph.Visible = not compact
			detail.Visible = not compact
		end)
		return item, heading, detail, footer
	end
	local function progress(item: Frame): Frame
		local track = frame(item, "Track", UDim2.new(1, -28, 0, 6), UDim2.new(0, 14, 1, -20), WHITE)
		track.BackgroundTransparency = 0.75
		rounded(track, 3)
		local fill = frame(track, "Fill", UDim2.fromScale(0, 1), UDim2.new(), ORANGE)
		rounded(fill, 3)
		return fill
	end
	local walletWidget, walletTitle, walletDetail, walletFooter = widget("WalletWidget", 0, "wallet", "Dompet")
	local walletFill = progress(walletWidget)
	local jobWidget, jobTitle, jobDetail, jobFooter = widget("JobWidget", 0.5, "photo-camera", "Jobs")
	local jobFill = progress(jobWidget)

	-- Layar pendek hanya muat widget ringkas di atas dock.
	layoutHome = function(compact)
		date.Visible = not compact
		bigClock.Visible = not compact
		for _, apply in compactors do
			apply(compact)
		end
	end
	parent:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
	fit()

	local closePill = frosted(home, "ClosePill", 15)
	closePill.AnchorPoint = Vector2.new(0.5, 1)
	closePill.Position = UDim2.new(0.5, 0, 1, -DOCK_HEIGHT - 20)
	closePill.Size = UDim2.fromOffset(104, 30)
	local closeLabel = text(closePill, "Tutup HP", 15, TEXT_BOLD, WHITE)
	closeLabel.Size = UDim2.fromScale(1, 1)
	closeLabel.TextXAlignment = Enum.TextXAlignment.Center
	hitArea(closePill, callbacks.onClose).Modal = true -- kursor bebas selama HP terbuka

	local dock = frosted(home, "Dock", 32)
	dock.AnchorPoint = Vector2.new(0, 1)
	dock.Position = UDim2.new(0, 10, 1, -10)
	dock.Size = UDim2.new(1, -20, 0, DOCK_HEIGHT)
	for index, app in apps do
		local slot = frame(dock, app.id, UDim2.fromScale(1 / #apps, 1), UDim2.fromScale((index - 1) / #apps, 0), WHITE)
		slot.BackgroundTransparency = 1
		local tile = frame(slot, "Icon", UDim2.fromOffset(ICON_SIZE, ICON_SIZE), UDim2.new(0.5, 0, 0, 9), WHITE)
		tile.AnchorPoint = Vector2.new(0.5, 0)
		rounded(tile, 14)
		gradient(tile, ColorSequence.new(app.top, app.bottom), 90)
		local glyph = text(tile, app.icon, 30, FILLED, WHITE)
		glyph.Size = UDim2.fromScale(1, 1)
		glyph.TextXAlignment = Enum.TextXAlignment.Center
		local name = text(slot, app.name, 13, TEXT_BOLD, WHITE)
		name.Position = UDim2.new(0, 0, 1, -25)
		name.Size = UDim2.new(1, 0, 0, 16)
		name.TextXAlignment = Enum.TextXAlignment.Center
		local pop = Instance.new("UIScale")
		pop.Parent = tile
		local hit = hitArea(slot, function()
			callbacks.onApp(app.id)
		end)
		hit:GetPropertyChangedSignal("GuiState"):Connect(function()
			pop.Scale = if hit.GuiState == Enum.GuiState.Press then 0.9 elseif hit.GuiState == Enum.GuiState.Hover then 1.06 else 1
		end)
	end

	-- Bingkai aplikasi -----------------------------------------------------------------------

	local appView = frame(screen, "App", UDim2.fromScale(1, 1), UDim2.new(), CREAM)
	appView.Visible = false
	appView.ZIndex = 3
	rounded(appView, SCREEN_RADIUS)

	local function headerButton(name: string, icon: string, position: UDim2, onActivated: () -> ()): TextButton
		local item = frame(appView, name, UDim2.fromOffset(36, 36), position, GREEN)
		item.BackgroundTransparency = 0.9
		rounded(item, 18)
		local glyph = text(item, icon, 18, FILLED, GREEN)
		glyph.Size = UDim2.fromScale(1, 1)
		glyph.TextXAlignment = Enum.TextXAlignment.Center
		return hitArea(item, onActivated)
	end
	headerButton("Back", "chevron-large-left", UDim2.fromOffset(16, STATUS_HEIGHT + 4), function()
		shell.showHome()
	end)
	headerButton("Close", "x", UDim2.new(1, -52, 0, STATUS_HEIGHT + 4), callbacks.onClose).Modal = true
	local appTitle = text(appView, "", 20, TEXT_BOLD, GREEN)
	appTitle.Position = UDim2.fromOffset(58, STATUS_HEIGHT + 4)
	appTitle.Size = UDim2.new(1, -116, 0, 36)
	appTitle.TextXAlignment = Enum.TextXAlignment.Center

	local body = Instance.new("ScrollingFrame")
	body.Name = "Body"
	body.BackgroundTransparency = 1
	body.BorderSizePixel = 0
	body.Position = BODY_POSITION
	body.Size = UDim2.new(1, -24, 1, -STATUS_HEIGHT - HEADER_HEIGHT - HOME_BAR_HEIGHT)
	body.CanvasSize = UDim2.new()
	body.AutomaticCanvasSize = Enum.AutomaticSize.Y
	body.ScrollBarThickness = 4
	body.ScrollBarImageColor3 = GREEN
	body.Parent = appView

	local homeBar = frame(appView, "HomeBar", UDim2.new(1, 0, 0, HOME_BAR_HEIGHT), UDim2.new(0, 0, 1, -HOME_BAR_HEIGHT), WHITE)
	homeBar.BackgroundTransparency = 1
	local line = frame(homeBar, "Line", UDim2.fromOffset(120, 5), UDim2.new(0.5, -60, 0.5, -1), GREEN)
	rounded(line, 3)
	hitArea(homeBar, function()
		shell.showHome()
	end)

	-- Antarmuka ------------------------------------------------------------------------------

	shell.root = root
	shell.body = body

	function shell.app(): string?
		return current
	end

	function shell.showHome()
		current = nil
		appView.Visible = false
		home.Visible = true
		tintStatus(WHITE)
	end

	function shell.showApp(id: string)
		for _, app in apps do
			if app.id == id then
				current = id
				appTitle.Text = app.title
				body.CanvasPosition = Vector2.zero
				home.Visible = false
				appView.Visible = true
				tintStatus(GREEN)
				-- Digeser, bukan diskalakan: UIScale membuat teks AutomaticSize terpotong.
				body.Position = BODY_POSITION + UDim2.fromOffset(0, 18)
				TweenService:Create(body, APP_TWEEN, { Position = BODY_POSITION }):Play()
				return
			end
		end
	end

	local function updateClock()
		local now = os.date("*t")
		clock.Text = string.format("%02d:%02d", now.hour, now.min)
		bigClock.Text = clock.Text
		date.Text = `{DAYS[now.wday]}, {now.day} {MONTHS[now.month]}`
	end

	function shell.setOpen(open: boolean)
		root.Visible = open
		if not open then
			return
		end
		updateClock()
		root.Position = restPosition + UDim2.fromOffset(0, 90)
		TweenService:Create(root, OPEN_TWEEN, { Position = restPosition }):Play()
	end

	function shell.setWallet(balance: string, reputation: string, hint: string, fraction: number)
		walletTitle.Text = balance
		walletDetail.Text = reputation
		walletFooter.Text = hint
		walletFill.Size = UDim2.fromScale(math.clamp(fraction, 0, 1), 1)
	end

	function shell.setJob(heading: string, detail: string, hint: string, fraction: number)
		jobTitle.Text = heading
		jobDetail.Text = detail
		jobFooter.Text = hint
		jobFill.Size = UDim2.fromScale(math.clamp(fraction, 0, 1), 1)
	end

	task.spawn(function()
		while root.Parent do
			if root.Visible then
				updateClock()
			end
			task.wait(5)
		end
	end)

	shell.showHome()
	return shell
end

return PhoneShell
