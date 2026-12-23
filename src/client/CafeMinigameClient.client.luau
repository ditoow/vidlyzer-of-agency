--!strict
-- UI client cozy cel-shaded untuk minigame meracik & menjual minuman di 02 Cafe.
-- PC-first responsif (UDim2 Scale + UIAspectRatioConstraint/UISizeConstraint).

local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CafeDrinks = require(Shared:WaitForChild("CafeDrinks"))
local Rupiah = require(Shared:WaitForChild("Rupiah"))

local remoteFolder = ReplicatedStorage:WaitForChild("CafeMinigame", 20)
if not remoteFolder then
	return
end
local actionFn = remoteFolder:WaitForChild("Action", 20) :: RemoteFunction
local orderEvent = remoteFolder:WaitForChild("OrderUpdated", 20) :: RemoteEvent

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

-- Palet cozy pastel hangat & outline coklat tua (#4A352F) sesuai spec Agency Kalcer
local INK = Color3.fromRGB(74, 53, 47)
local CREAM = Color3.fromRGB(255, 247, 235)
local CREAM_SOFT = Color3.fromRGB(246, 236, 222)
local CARD_BG = Color3.fromRGB(255, 251, 245)
local LATTE_BG = Color3.fromRGB(236, 221, 202)
local TEXT_MUTED = Color3.fromRGB(122, 96, 84)
local ACCENT_GREEN = Color3.fromRGB(82, 178, 122)
local ACCENT_AMBER = Color3.fromRGB(244, 184, 68)
local ACCENT_CORAL = Color3.fromRGB(224, 108, 96)
local ACCENT_ESPRESSO = Color3.fromRGB(116, 78, 60)

local FONT_BOLD = Font.fromEnum(Enum.Font.BuilderSansBold)
local FONT_MED = Font.fromEnum(Enum.Font.BuilderSansMedium)

-- State lokal
local currentOrder: any = nil
local isOpen = false
local busy = false
local activeBrew: {
	sessionId: number,
	drinkId: string,
	drinkName: string,
	totalSteps: number,
	stepIndex: number,
	stepLabel: string,
	targetCenter: number,
	perfectHalf: number,
	goodHalf: number,
	speed: number,
	stepStartServerTime: number,
} = nil :: any
local stepConn: RBXScriptConnection? = nil
local brewFinished = false
local toastVersion = 0

-- Helper UI
local function addCorner(inst: GuiObject, radius: UDim)
	local c = Instance.new("UICorner")
	c.CornerRadius = radius
	c.Parent = inst
end

local function addStroke(inst: GuiObject, color: Color3, thickness: number, transparency: number?)
	local s = Instance.new("UIStroke")
	s.Color = color
	s.Thickness = thickness
	s.Transparency = transparency or 0
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = inst
	return s
end

local function makeLabel(parent: Instance, text: string, size: number, font: Font, color: Color3): TextLabel
	local lbl = Instance.new("TextLabel")
	lbl.BackgroundTransparency = 1
	lbl.Text = text
	lbl.FontFace = font
	lbl.TextSize = size
	lbl.TextColor3 = color
	lbl.TextWrapped = true
	lbl.Parent = parent
	return lbl
end

local function makeCupIcon(parent: Instance, drink: CafeDrinks.DrinkDefinition, sizeScale: UDim2, pos: UDim2): Frame
	local holder = Instance.new("Frame")
	holder.Name = "CupIcon"
	holder.AnchorPoint = Vector2.new(0.5, 0.5)
	holder.Position = pos
	holder.Size = sizeScale
	holder.BackgroundTransparency = 1
	holder.Parent = parent

	local ratio = Instance.new("UIAspectRatioConstraint")
	ratio.AspectRatio = 0.85
	ratio.Parent = holder

	-- Body gelas
	local body = Instance.new("Frame")
	body.AnchorPoint = Vector2.new(0.5, 1)
	body.Position = UDim2.fromScale(0.5, 0.94)
	body.Size = UDim2.fromScale(0.76, 0.68)
	body.BackgroundColor3 = drink.cupColor
	body.BorderSizePixel = 0
	body.Parent = holder
	addCorner(body, UDim.new(0.22, 0))
	addStroke(body, INK, 2)

	-- Cairan minuman
	local liquid = Instance.new("Frame")
	liquid.AnchorPoint = Vector2.new(0.5, 0)
	liquid.Position = UDim2.fromScale(0.5, 0.08)
	liquid.Size = UDim2.fromScale(0.84, 0.30)
	liquid.BackgroundColor3 = drink.liquidColor
	liquid.BorderSizePixel = 0
	liquid.Parent = body
	addCorner(liquid, UDim.new(0.3, 0))

	-- Sleeve
	local sleeve = Instance.new("Frame")
	sleeve.AnchorPoint = Vector2.new(0.5, 0.5)
	sleeve.Position = UDim2.fromScale(0.5, 0.58)
	sleeve.Size = UDim2.fromScale(1.02, 0.36)
	sleeve.BackgroundColor3 = drink.sleeveColor
	sleeve.BorderSizePixel = 0
	sleeve.Parent = body
	addCorner(sleeve, UDim.new(0.18, 0))
	addStroke(sleeve, INK, 1.5)

	-- Tutup / foam cap
	local lid = Instance.new("Frame")
	lid.AnchorPoint = Vector2.new(0.5, 1)
	lid.Position = UDim2.fromScale(0.5, 0.30)
	lid.Size = UDim2.fromScale(0.92, 0.16)
	lid.BackgroundColor3 = INK
	lid.BorderSizePixel = 0
	lid.Parent = holder
	addCorner(lid, UDim.new(0.5, 0))

	local dome = Instance.new("Frame")
	dome.AnchorPoint = Vector2.new(0.5, 1)
	dome.Position = UDim2.fromScale(0.5, 0.22)
	dome.Size = UDim2.fromScale(0.72, 0.14)
	dome.BackgroundColor3 = drink.foamColor
	dome.BorderSizePixel = 0
	dome.Parent = holder
	addCorner(dome, UDim.new(0.5, 0))
	addStroke(dome, INK, 1.5)

	return holder
end

-- ScreenGui utama
local gui = Instance.new("ScreenGui")
gui.Name = "CafeMinigameGui"
gui.ResetOnSpawn = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.IgnoreGuiInset = true
gui.DisplayOrder = 15
gui.Parent = playerGui

-- Toast ringan di bawah-tengah
local toastFrame = Instance.new("Frame")
toastFrame.Name = "CafeToast"
toastFrame.AnchorPoint = Vector2.new(0.5, 1)
toastFrame.Position = UDim2.fromScale(0.5, 0.90)
toastFrame.Size = UDim2.fromScale(0.46, 0.062)
toastFrame.BackgroundColor3 = INK
toastFrame.BackgroundTransparency = 0.08
toastFrame.Visible = false
toastFrame.Parent = gui
addCorner(toastFrame, UDim.new(1, 0))
addStroke(toastFrame, CREAM_SOFT, 1.5, 0.2)

local toastSizeConstraint = Instance.new("UISizeConstraint")
toastSizeConstraint.MaxSize = Vector2.new(460, 48)
toastSizeConstraint.MinSize = Vector2.new(220, 34)
toastSizeConstraint.Parent = toastFrame

local toastScale = Instance.new("UIScale")
toastScale.Scale = 1
toastScale.Parent = toastFrame

local toastLabel = makeLabel(toastFrame, "", 15, FONT_BOLD, CREAM)
toastLabel.Size = UDim2.new(1, -28, 1, 0)
toastLabel.Position = UDim2.fromOffset(14, 0)

local function showToast(text: string, accentColor: Color3?)
	toastVersion += 1
	local myVersion = toastVersion
	toastLabel.Text = text
	toastLabel.TextColor3 = accentColor or CREAM
	toastFrame.Visible = true
	toastScale.Scale = 0.85
	TweenService:Create(toastScale, TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	task.delay(2.8, function()
		if toastVersion ~= myVersion then
			return
		end
		local tw = TweenService:Create(toastScale, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Scale = 0.8 })
		tw.Completed:Once(function()
			if toastVersion == myVersion then
				toastFrame.Visible = false
			end
		end)
		tw:Play()
	end)
end

-- Backdrop modal lembut
local backdrop = Instance.new("Frame")
backdrop.Name = "Backdrop"
backdrop.Size = UDim2.fromScale(1, 1)
backdrop.BackgroundColor3 = Color3.fromRGB(36, 24, 20)
backdrop.BackgroundTransparency = 0.52
backdrop.Visible = false
backdrop.Parent = gui

-- Panel Utama Cozy Card
local panel = Instance.new("Frame")
panel.Name = "MainPanel"
panel.AnchorPoint = Vector2.new(0.5, 0.5)
panel.Position = UDim2.fromScale(0.5, 0.52)
panel.Size = UDim2.fromScale(0.58, 0.64)
panel.BackgroundColor3 = CREAM
panel.BorderSizePixel = 0
panel.Parent = backdrop
addCorner(panel, UDim.new(0, 22))
addStroke(panel, INK, 3)

local panelConstraint = Instance.new("UISizeConstraint")
panelConstraint.MinSize = Vector2.new(360, 320)
panelConstraint.MaxSize = Vector2.new(660, 490)
panelConstraint.Parent = panel

local panelScale = Instance.new("UIScale")
panelScale.Scale = 1
panelScale.Parent = panel

-- Header
local header = Instance.new("Frame")
header.Size = UDim2.new(1, -36, 0, 56)
header.Position = UDim2.fromOffset(18, 12)
header.BackgroundTransparency = 1
header.Parent = panel

local titleLabel = makeLabel(header, "Bar Kopi Vidly", 24, FONT_BOLD, INK)
titleLabel.TextXAlignment = Enum.TextXAlignment.Left
titleLabel.Size = UDim2.new(1, -56, 0, 30)
titleLabel.Position = UDim2.fromOffset(2, 0)

local subtitleLabel = makeLabel(header, "Pilih minuman lalu racik tepat di zona hijau buat Perfect Brew!", 13, FONT_MED, TEXT_MUTED)
subtitleLabel.TextXAlignment = Enum.TextXAlignment.Left
subtitleLabel.Size = UDim2.new(1, -56, 0, 22)
subtitleLabel.Position = UDim2.fromOffset(2, 28)

local closeBtn = Instance.new("TextButton")
closeBtn.Name = "CloseButton"
closeBtn.AnchorPoint = Vector2.new(1, 0)
closeBtn.Position = UDim2.new(1, 0, 0, 4)
closeBtn.Size = UDim2.fromOffset(38, 38)
closeBtn.BackgroundColor3 = LATTE_BG
closeBtn.Text = "X"
closeBtn.Modal = true -- kursor bebas selama menu terbuka, termasuk di sudut pandang orang pertama
closeBtn.FontFace = FONT_BOLD
closeBtn.TextSize = 16
closeBtn.TextColor3 = INK
closeBtn.Parent = header
addCorner(closeBtn, UDim.new(1, 0))
addStroke(closeBtn, INK, 2)

-- Banner Pesanan Bonus
local orderBanner = Instance.new("Frame")
orderBanner.Name = "OrderBanner"
orderBanner.Size = UDim2.new(1, -36, 0, 38)
orderBanner.Position = UDim2.fromOffset(18, 70)
orderBanner.BackgroundColor3 = Color3.fromRGB(238, 248, 232)
orderBanner.BorderSizePixel = 0
orderBanner.Parent = panel
addCorner(orderBanner, UDim.new(0, 12))
addStroke(orderBanner, Color3.fromRGB(118, 176, 104), 1.8)

local orderLabel = makeLabel(orderBanner, "Pesanan bonus sedang disiapkan...", 13, FONT_BOLD, Color3.fromRGB(52, 92, 48))
orderLabel.Size = UDim2.new(1, -24, 1, 0)
orderLabel.Position = UDim2.fromOffset(12, 0)
orderLabel.TextXAlignment = Enum.TextXAlignment.Left

-- Container 3 Views
local content = Instance.new("Frame")
content.Name = "Content"
content.Size = UDim2.new(1, -36, 1, -132)
content.Position = UDim2.fromOffset(18, 116)
content.BackgroundTransparency = 1
content.Parent = panel

-- VIEW 1: MENU PICKER
local menuView = Instance.new("Frame")
menuView.Name = "MenuView"
menuView.Size = UDim2.fromScale(1, 1)
menuView.BackgroundTransparency = 1
menuView.Parent = content

local menuGrid = Instance.new("UIGridLayout")
menuGrid.CellPadding = UDim2.fromScale(0.03, 0.04)
menuGrid.CellSize = UDim2.fromScale(0.485, 0.48)
menuGrid.SortOrder = Enum.SortOrder.LayoutOrder
menuGrid.Parent = menuView

local drinkBadges: { [string]: Frame } = {}

-- VIEW 2: TIMING BAR
local brewView = Instance.new("Frame")
brewView.Name = "BrewView"
brewView.Size = UDim2.fromScale(1, 1)
brewView.BackgroundTransparency = 1
brewView.Visible = false
brewView.Parent = content

local brewCupHolder = Instance.new("Frame")
brewCupHolder.Size = UDim2.fromScale(1, 0.24)
brewCupHolder.BackgroundTransparency = 1
brewCupHolder.Parent = brewView

local brewDrinkTitle = makeLabel(brewView, "Espresso", 20, FONT_BOLD, INK)
brewDrinkTitle.Size = UDim2.fromScale(1, 0.11)
brewDrinkTitle.Position = UDim2.fromScale(0, 0.24)

local brewStepLabel = makeLabel(brewView, "Tahap 1/1 — Tarik Shot Espresso", 15, FONT_MED, TEXT_MUTED)
brewStepLabel.Size = UDim2.fromScale(1, 0.09)
brewStepLabel.Position = UDim2.fromScale(0, 0.35)

local gradeFlashLabel = makeLabel(brewView, "", 16, FONT_BOLD, ACCENT_GREEN)
gradeFlashLabel.Size = UDim2.fromScale(1, 0.08)
gradeFlashLabel.Position = UDim2.fromScale(0, 0.44)

-- Track timing bar
local track = Instance.new("Frame")
track.Name = "TimingTrack"
track.AnchorPoint = Vector2.new(0.5, 0.5)
track.Position = UDim2.fromScale(0.5, 0.61)
track.Size = UDim2.fromScale(0.94, 0.16)
track.BackgroundColor3 = Color3.fromRGB(224, 208, 190)
track.BorderSizePixel = 0
track.ClipsDescendants = true
track.Parent = brewView
addCorner(track, UDim.new(1, 0))
addStroke(track, INK, 2.5)

local goodZone = Instance.new("Frame")
goodZone.Name = "GoodZone"
goodZone.AnchorPoint = Vector2.new(0.5, 0.5)
goodZone.Position = UDim2.fromScale(0.5, 0.5)
goodZone.Size = UDim2.fromScale(0.36, 1)
goodZone.BackgroundColor3 = ACCENT_AMBER
goodZone.BorderSizePixel = 0
goodZone.Parent = track

local perfectZone = Instance.new("Frame")
perfectZone.Name = "PerfectZone"
perfectZone.AnchorPoint = Vector2.new(0.5, 0.5)
perfectZone.Position = UDim2.fromScale(0.5, 0.5)
perfectZone.Size = UDim2.fromScale(0.16, 1)
perfectZone.BackgroundColor3 = ACCENT_GREEN
perfectZone.BorderSizePixel = 0
perfectZone.Parent = track

local needle = Instance.new("Frame")
needle.Name = "Needle"
needle.AnchorPoint = Vector2.new(0.5, 0.5)
needle.Position = UDim2.fromScale(0, 0.5)
needle.Size = UDim2.new(0, 8, 1, -2)
needle.BackgroundColor3 = INK
needle.BorderSizePixel = 0
needle.ZIndex = 4
needle.Parent = track
addCorner(needle, UDim.new(1, 0))
addStroke(needle, CREAM, 2)

local hitBtn = Instance.new("TextButton")
hitBtn.Name = "HitButton"
hitBtn.AnchorPoint = Vector2.new(0.5, 1)
hitBtn.Position = UDim2.fromScale(0.5, 0.96)
hitBtn.Size = UDim2.fromScale(0.58, 0.19)
hitBtn.BackgroundColor3 = ACCENT_ESPRESSO
hitBtn.Text = "TEKAN! [SPACE]"
hitBtn.FontFace = FONT_BOLD
hitBtn.TextSize = 18
hitBtn.TextColor3 = CREAM
hitBtn.Parent = brewView
addCorner(hitBtn, UDim.new(1, 0))
addStroke(hitBtn, INK, 2.5)

-- VIEW 3: RESULT CARD
local resultView = Instance.new("Frame")
resultView.Name = "ResultView"
resultView.Size = UDim2.fromScale(1, 1)
resultView.BackgroundTransparency = 1
resultView.Visible = false
resultView.Parent = content

local resultCupHolder = Instance.new("Frame")
resultCupHolder.Size = UDim2.fromScale(1, 0.30)
resultCupHolder.BackgroundTransparency = 1
resultCupHolder.Parent = resultView

local resultBadge = Instance.new("Frame")
resultBadge.AnchorPoint = Vector2.new(0.5, 0)
resultBadge.Position = UDim2.fromScale(0.5, 0.31)
resultBadge.Size = UDim2.fromScale(0.42, 0.13)
resultBadge.BackgroundColor3 = ACCENT_GREEN
resultBadge.BorderSizePixel = 0
resultBadge.Parent = resultView
addCorner(resultBadge, UDim.new(1, 0))
addStroke(resultBadge, INK, 2)

local resultBadgeLabel = makeLabel(resultBadge, "Perfect Brew!", 16, FONT_BOLD, INK)
resultBadgeLabel.Size = UDim2.fromScale(1, 1)

local resultTitle = makeLabel(resultView, "Espresso siap!", 22, FONT_BOLD, INK)
resultTitle.Size = UDim2.fromScale(1, 0.11)
resultTitle.Position = UDim2.fromScale(0, 0.46)

local resultDetail = makeLabel(resultView, "Estimasi jual di kasir: Rp 36.000", 15, FONT_MED, TEXT_MUTED)
resultDetail.Size = UDim2.fromScale(1, 0.14)
resultDetail.Position = UDim2.fromScale(0, 0.58)

local resultBtns = Instance.new("Frame")
resultBtns.AnchorPoint = Vector2.new(0.5, 1)
resultBtns.Position = UDim2.fromScale(0.5, 0.96)
resultBtns.Size = UDim2.fromScale(0.98, 0.18)
resultBtns.BackgroundTransparency = 1
resultBtns.Parent = resultView

local resultLayout = Instance.new("UIListLayout")
resultLayout.FillDirection = Enum.FillDirection.Horizontal
resultLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
resultLayout.Padding = UDim.new(0.03, 0)
resultLayout.Parent = resultBtns

local function makeResultButton(text: string, bg: Color3, fg: Color3, widthScale: number): TextButton
	local btn = Instance.new("TextButton")
	btn.Size = UDim2.fromScale(widthScale, 1)
	btn.BackgroundColor3 = bg
	btn.Text = text
	btn.FontFace = FONT_BOLD
	btn.TextSize = 14
	btn.TextColor3 = fg
	btn.TextWrapped = true
	btn.Parent = resultBtns
	addCorner(btn, UDim.new(1, 0))
	addStroke(btn, INK, 2)
	return btn
end

local carryBtn = makeResultButton("Bawa ke Kasir (F)", ACCENT_GREEN, INK, 0.36)
local sipBtn = makeResultButton("Minum Sendiri", LATTE_BG, INK, 0.30)
local againBtn = makeResultButton("Racik Lagi", ACCENT_ESPRESSO, CREAM, 0.28)

-- Update label tombol sesuai PreferredInput (PC vs Touch vs Gamepad)
local function refreshInputHint()
	local pref = UserInputService.PreferredInput
	if pref == Enum.PreferredInput.Touch then
		hitBtn.Text = "KETUK SEKARANG!"
		carryBtn.Text = "Bawa ke Kasir"
	elseif pref == Enum.PreferredInput.Gamepad then
		hitBtn.Text = "TEKAN [A / CROSS]!"
		carryBtn.Text = "Bawa ke Kasir"
	else
		local rawSpace = UserInputService:GetStringForKeyCode(Enum.KeyCode.Space)
		local spaceLabel = if rawSpace == "" or rawSpace == " " then "SPACE" else rawSpace
		hitBtn.Text = `STOP! [{spaceLabel}]`
		carryBtn.Text = "Bawa ke Kasir [F]"
	end
end
UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(refreshInputHint)
refreshInputHint()

local function updateOrderUI(order: any)
	currentOrder = order
	if not order then
		orderLabel.Text = "Semua minuman siap diracik!"
		return
	end
	orderLabel.Text = `Pesanan Bonus ({order.buyerName}): {order.drinkName} (+{Rupiah.format(order.bonus)}) — "{order.line}"`
	for id, badge in drinkBadges do
		badge.Visible = (order.drinkId == id)
	end
end

local function showView(viewName: "Menu" | "Brew" | "Result")
	menuView.Visible = (viewName == "Menu")
	brewView.Visible = (viewName == "Brew")
	resultView.Visible = (viewName == "Result")
end

local function stopNeedle()
	if stepConn then
		stepConn:Disconnect()
		stepConn = nil
	end
end

local function setModalOpen(open: boolean)
	isOpen = open
	backdrop.Visible = open
	ProximityPromptService.Enabled = not open
	if open then
		panelScale.Scale = 0.90
		TweenService:Create(panelScale, TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	else
		stopNeedle()
		if activeBrew then
			activeBrew = nil
			task.spawn(function()
				pcall(actionFn.InvokeServer, actionFn, "Cancel")
			end)
		end
	end
end

local function startNeedle(sessionData: any)
	stopNeedle()
	activeBrew = sessionData
	brewFinished = false

	local drink = CafeDrinks.get(sessionData.drinkId)
	for _, c in brewCupHolder:GetChildren() do
		c:Destroy()
	end
	if drink then
		makeCupIcon(brewCupHolder, drink, UDim2.fromScale(0.25, 0.95), UDim2.fromScale(0.5, 0.5))
	end

	brewDrinkTitle.Text = sessionData.drinkName
	brewStepLabel.Text = `Tahap {sessionData.stepIndex}/{sessionData.totalSteps} — {sessionData.stepLabel}`

	goodZone.Position = UDim2.fromScale(sessionData.targetCenter, 0.5)
	goodZone.Size = UDim2.fromScale(math.clamp(sessionData.goodHalf * 2, 0.08, 0.6), 1)
	perfectZone.Position = UDim2.fromScale(sessionData.targetCenter, 0.5)
	perfectZone.Size = UDim2.fromScale(math.clamp(sessionData.perfectHalf * 2, 0.05, 0.35), 1)

	stepConn = RunService.RenderStepped:Connect(function()
		if not activeBrew then
			return
		end
		local elapsed = math.max(0, workspace:GetServerTimeNow() - activeBrew.stepStartServerTime)
		local pos = CafeDrinks.indicatorPosition(elapsed, activeBrew.speed)
		needle.Position = UDim2.fromScale(math.clamp(pos, 0.03, 0.97), 0.5)
	end)
end

local function startDrink(drinkId: string)
	if busy then
		return
	end
	busy = true
	local ok, res = pcall(actionFn.InvokeServer, actionFn, "Start", { drinkId = drinkId })
	busy = false
	if not ok or type(res) ~= "table" or not res.ok then
		showToast(if type(res) == "table" and res.message then res.message else "Gagal mulai meracik.", Color3.fromRGB(252, 165, 165))
		return
	end
	gradeFlashLabel.Text = ""
	showView("Brew")
	startNeedle(res)
end

local function triggerHit()
	if not isOpen or not activeBrew or busy or brewFinished then
		return
	end
	local session = activeBrew
	local elapsed = math.max(0, workspace:GetServerTimeNow() - session.stepStartServerTime)
	if elapsed < CafeDrinks.MIN_STEP_SECONDS then
		return
	end
	busy = true
	stopNeedle()
	local ok, res = pcall(actionFn.InvokeServer, actionFn, "Hit", {
		sessionId = session.sessionId,
		stepIndex = session.stepIndex,
		clientElapsed = elapsed,
	})
	busy = false
	if not ok or type(res) ~= "table" or not res.ok then
		showToast(if type(res) == "table" and res.message then res.message else "Gagal membaca timing.", Color3.fromRGB(252, 165, 165))
		activeBrew = nil
		showView("Menu")
		return
	end

	local gradeMeta = CafeDrinks.QUALITY_META[res.stepGrade]
	if gradeMeta then
		gradeFlashLabel.Text = `Tahap {session.stepIndex}: {gradeMeta.label}`
		gradeFlashLabel.TextColor3 = if res.stepGrade == "Perfect"
			then Color3.fromRGB(48, 146, 86)
			elseif res.stepGrade == "Good"
			then Color3.fromRGB(186, 128, 22)
			else ACCENT_CORAL
	end

	if not res.done then
		task.delay(0.28, function()
			if isOpen and brewView.Visible then
				startNeedle(res)
			end
		end)
		return
	end

	brewFinished = true
	activeBrew = nil
	if res.order then
		updateOrderUI(res.order)
	end

	local drink = CafeDrinks.get(res.drinkId)
	for _, c in resultCupHolder:GetChildren() do
		c:Destroy()
	end
	if drink then
		makeCupIcon(resultCupHolder, drink, UDim2.fromScale(0.25, 0.96), UDim2.fromScale(0.5, 0.5))
	end

	local meta = CafeDrinks.QUALITY_META[res.quality]
	resultBadge.BackgroundColor3 = if meta then meta.color else ACCENT_AMBER
	resultBadgeLabel.Text = res.label
	resultTitle.Text = `{res.drinkName} siap disajikan!`

	local bonusText = if res.orderBonus > 0
		then `\nBonus pesanan cocok: +{Rupiah.format(res.orderBonus)}`
		else ""
	resultDetail.Text = `Estimasi jual di Kasir: {Rupiah.format(res.totalPayout)} ({res.multiplier}x){bonusText}`

	showView("Result")
	showToast(`{res.drinkName} jadi! ({res.label})`, if meta then meta.color else CREAM)
end

-- Bangun kartu 4 menu minuman
for index, drink in CafeDrinks.list() do
	local card = Instance.new("TextButton")
	card.Name = `Drink_{drink.id}`
	card.LayoutOrder = index
	card.BackgroundColor3 = CARD_BG
	card.Text = ""
	card.AutoButtonColor = true
	card.Parent = menuView
	addCorner(card, UDim.new(0, 16))
	addStroke(card, INK, 2)

	makeCupIcon(card, drink, UDim2.fromScale(0.27, 0.72), UDim2.fromScale(0.18, 0.52))

	local nameLbl = makeLabel(card, drink.name, 19, FONT_BOLD, INK)
	nameLbl.TextXAlignment = Enum.TextXAlignment.Left
	nameLbl.Size = UDim2.fromScale(0.40, 0.22)
	nameLbl.Position = UDim2.fromScale(0.35, 0.14)

	local subLbl = makeLabel(card, drink.subtitle, 11, FONT_MED, TEXT_MUTED)
	subLbl.TextXAlignment = Enum.TextXAlignment.Left
	subLbl.TextYAlignment = Enum.TextYAlignment.Top
	subLbl.Size = UDim2.fromScale(0.60, 0.28)
	subLbl.Position = UDim2.fromScale(0.35, 0.36)

	local priceLbl = makeLabel(card, Rupiah.format(drink.price), 15, FONT_BOLD, ACCENT_ESPRESSO)
	priceLbl.TextXAlignment = Enum.TextXAlignment.Left
	priceLbl.Size = UDim2.fromScale(0.38, 0.20)
	priceLbl.Position = UDim2.fromScale(0.35, 0.70)

	local diffLbl = makeLabel(card, `{#drink.steps} tahap`, 11, FONT_BOLD, TEXT_MUTED)
	diffLbl.TextXAlignment = Enum.TextXAlignment.Right
	diffLbl.Size = UDim2.fromScale(0.24, 0.20)
	diffLbl.Position = UDim2.fromScale(0.71, 0.70)

	local bonusPill = Instance.new("Frame")
	bonusPill.Name = "BonusBadge"
	bonusPill.AnchorPoint = Vector2.new(1, 0)
	bonusPill.Position = UDim2.fromScale(0.95, 0.10)
	bonusPill.Size = UDim2.fromScale(0.24, 0.21)
	bonusPill.BackgroundColor3 = ACCENT_GREEN
	bonusPill.Visible = false
	bonusPill.Parent = card
	addCorner(bonusPill, UDim.new(1, 0))
	addStroke(bonusPill, INK, 1.5)

	local bText = makeLabel(bonusPill, "BONUS!", 10, FONT_BOLD, INK)
	bText.Size = UDim2.fromScale(1, 1)
	bText.TextScaled = false
	bText.TextSize = 9
	drinkBadges[drink.id] = bonusPill

	card.Activated:Connect(function()
		startDrink(drink.id)
	end)
end

-- Event tombol
closeBtn.Activated:Connect(function()
	setModalOpen(false)
end)

hitBtn.Activated:Connect(triggerHit)

carryBtn.Activated:Connect(function()
	setModalOpen(false)
	showToast("Bawa gelasnya ke Kasir Kopi (tekan F) untuk jual!", Color3.fromRGB(255, 232, 168))
end)

againBtn.Activated:Connect(function()
	showView("Menu")
end)

sipBtn.Activated:Connect(function()
	if busy then
		return
	end
	busy = true
	local ok, res = pcall(actionFn.InvokeServer, actionFn, "Sip")
	busy = false
	setModalOpen(false)
	if ok and type(res) == "table" and res.message then
		showToast(res.message, Color3.fromRGB(255, 240, 210))
	end
end)

-- Shortcut keyboard (Space untuk timing bar, Escape untuk tutup)
UserInputService.InputBegan:Connect(function(input, processed)
	if processed or not isOpen then
		return
	end
	if input.KeyCode == Enum.KeyCode.Escape then
		setModalOpen(false)
	elseif (input.KeyCode == Enum.KeyCode.Space or input.KeyCode == Enum.KeyCode.ButtonA) and brewView.Visible then
		triggerHit()
	end
end)

-- Trigger dari ProximityPrompt di mesin espresso & kasir
ProximityPromptService.PromptTriggered:Connect(function(prompt, triggerPlayer)
	if triggerPlayer ~= player then
		return
	end
	if prompt.Name == "BrewPrompt" then
		if busy or isOpen then
			return
		end
		busy = true
		local ok, status = pcall(actionFn.InvokeServer, actionFn, "Status")
		busy = false
		if ok and type(status) == "table" and status.order then
			updateOrderUI(status.order)
		end
		showView("Menu")
		setModalOpen(true)
	elseif prompt.Name == "SellPrompt" then
		if busy or isOpen then
			return
		end
		busy = true
		local ok, res = pcall(actionFn.InvokeServer, actionFn, "Sell")
		busy = false
		if not ok or type(res) ~= "table" then
			showToast("Kasir lagi sibuk, coba lagi sebentar ya.", Color3.fromRGB(252, 165, 165))
			return
		end
		if res.order then
			updateOrderUI(res.order)
		end
		if res.ok then
			if isOpen then
				setModalOpen(false)
			end
			showToast(res.message, Color3.fromRGB(134, 239, 172))
		else
			showToast(res.message or "Belum bisa jual minuman.", Color3.fromRGB(252, 211, 77))
		end
	end
end)

orderEvent.OnClientEvent:Connect(updateOrderUI)

-- Muat pesanan awal
task.spawn(function()
	local ok, status = pcall(actionFn.InvokeServer, actionFn, "Status")
	if ok and type(status) == "table" and status.order then
		updateOrderUI(status.order)
	end
end)
