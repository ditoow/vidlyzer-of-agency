--!strict
-- Kapsul saldo di baris tombol atas Roblox, dengan notifikasi perubahan saldo di sebelahnya.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Rupiah = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Rupiah"))
local Glass = require(script.Parent:WaitForChild("Glass"))

local GAP = 8
-- Posisi dan tinggi tombol bawaan Roblox di baris atas, supaya kapsul sejajar dengannya.
local TOPBAR_BUTTON_TOP = 12
local TOPBAR_BUTTON_HEIGHT = 44
local MAX_TOASTS = 2
local TOAST_SECONDS = 2.5

local TEXT_COLOR = Color3.fromRGB(250, 250, 252)
local GAIN_COLOR = Color3.fromRGB(134, 239, 172)
local SPEND_COLOR = Color3.fromRGB(252, 165, 165)
local WARNING_COLOR = Color3.fromRGB(252, 211, 77)

local COUNT_TWEEN = TweenInfo.new(0.6, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
local POP_IN_TWEEN = TweenInfo.new(0.4, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
local POP_OUT_TWEEN = TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.In)

local player = Players.LocalPlayer

local function createPill(name: string, height: number, padding: number, textSize: number): (Frame, TextLabel)
	local pill = Instance.new("Frame")
	pill.Name = name
	pill.AutomaticSize = Enum.AutomaticSize.X
	pill.Size = UDim2.fromOffset(0, height)
	Glass.apply(pill)

	local inset = Instance.new("UIPadding")
	inset.PaddingLeft = UDim.new(0, padding)
	inset.PaddingRight = UDim.new(0, padding)
	inset.Parent = pill

	local label = Instance.new("TextLabel")
	label.Name = "Label"
	label.AutomaticSize = Enum.AutomaticSize.X
	label.Size = UDim2.fromScale(0, 1)
	label.BackgroundTransparency = 1
	label.FontFace = Font.fromEnum(Enum.Font.BuilderSansBold)
	label.TextSize = textSize
	label.TextColor3 = TEXT_COLOR
	label.Parent = pill

	return pill, label
end

local gui = Instance.new("ScreenGui")
gui.Name = "RupiahHud"
gui.ResetOnSpawn = false
-- Area kosong di sebelah tombol Roblox; ikut menyesuaikan saat tombolnya bertambah.
gui.ScreenInsets = Enum.ScreenInsets.TopbarSafeInsets
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

local root = Instance.new("Frame")
root.Name = "Root"
root.BackgroundTransparency = 1
root.Position = UDim2.fromOffset(GAP, TOPBAR_BUTTON_TOP)
root.Size = UDim2.new(1, -GAP * 2, 0, TOPBAR_BUTTON_HEIGHT)
root.Parent = gui

local rootLayout = Instance.new("UIListLayout")
rootLayout.FillDirection = Enum.FillDirection.Horizontal
rootLayout.ItemLineAlignment = Enum.ItemLineAlignment.Center
rootLayout.Padding = UDim.new(0, GAP)
rootLayout.SortOrder = Enum.SortOrder.LayoutOrder
rootLayout.VerticalAlignment = Enum.VerticalAlignment.Top
rootLayout.Wraps = true -- di layar sempit notifikasi turun ke bawah kapsul
rootLayout.Parent = root

local balancePill, balanceLabel = createPill("Balance", TOPBAR_BUTTON_HEIGHT, 18, 22)
balanceLabel.Text = "Memuat..."
balancePill.Parent = root

local progressPill, progressLabel = createPill("Progress", TOPBAR_BUTTON_HEIGHT, 12, 14)
progressPill.LayoutOrder = 1
progressPill.Parent = root

gui.Parent = player:WaitForChild("PlayerGui")

-- Notifikasi -----------------------------------------------------------------

local toasts: { Frame } = {}
local toastOrder = 1

local function dismissToast(toast: Frame)
	local index = table.find(toasts, toast)
	if not index then
		return
	end
	table.remove(toasts, index)

	local scale = toast:FindFirstChildOfClass("UIScale") :: UIScale
	local tween = TweenService:Create(scale, POP_OUT_TWEEN, { Scale = 0 })
	tween.Completed:Once(function()
		toast:Destroy()
	end)
	tween:Play()
end

local function showToast(text: string, color: Color3, seconds: number)
	if #toasts >= MAX_TOASTS then
		dismissToast(toasts[1])
	end

	local toast, label = createPill("Toast", 32, 14, 16)
	label.Text = text
	label.TextColor3 = color
	toastOrder += 1
	toast.LayoutOrder = toastOrder

	local scale = Instance.new("UIScale")
	scale.Scale = 0.6
	scale.Parent = toast
	toast.Parent = root
	table.insert(toasts, toast)

	TweenService:Create(scale, POP_IN_TWEEN, { Scale = 1 }):Play()
	task.delay(seconds, dismissToast, toast)
end

-- Saldo ----------------------------------------------------------------------

local shownBalance = Instance.new("NumberValue")
local countTween: Tween? = nil
local lastBalance: number? = nil -- nil sampai saldo pertama ditampilkan

shownBalance.Changed:Connect(function(value)
	balanceLabel.Text = Rupiah.format(math.round(value))
end)

local function refresh()
	local status = player:GetAttribute(Rupiah.STATUS_ATTRIBUTE) :: Rupiah.Status?
	local balance = player:GetAttribute(Rupiah.BALANCE_ATTRIBUTE) :: number?
	local reputation = player:GetAttribute(Rupiah.REPUTATION_ATTRIBUTE) :: number?
	progressLabel.Text = Rupiah.progressText(status, reputation)
	progressLabel.TextColor3 = if status == "Ready" then TEXT_COLOR else WARNING_COLOR
	if not balance or not status or status == "Loading" then
		return
	end

	local previous = lastBalance
	if balance == previous then
		return
	end
	lastBalance = balance

	if not previous then
		shownBalance.Value = balance
		balanceLabel.Text = Rupiah.format(balance)
		return
	end

	if countTween then
		countTween:Cancel()
	end
	local tween = TweenService:Create(shownBalance, COUNT_TWEEN, { Value = balance })
	countTween = tween
	tween:Play()

	local change = balance - previous
	showToast(Rupiah.formatChange(change), if change > 0 then GAIN_COLOR else SPEND_COLOR, TOAST_SECONDS)
end

player:GetAttributeChangedSignal(Rupiah.BALANCE_ATTRIBUTE):Connect(refresh)
player:GetAttributeChangedSignal(Rupiah.REPUTATION_ATTRIBUTE):Connect(refresh)
player:GetAttributeChangedSignal(Rupiah.STATUS_ATTRIBUTE):Connect(refresh)
refresh()
