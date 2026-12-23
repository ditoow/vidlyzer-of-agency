--!strict
-- Permukaan kaca gelap yang dipakai bersama oleh elemen GUI.

local WHITE = Color3.new(1, 1, 1)

local TEXT_COLOR = Color3.fromRGB(250, 250, 252)

local Glass = {}

Glass.TRANSPARENCY = 0.45
-- Sama dengan tinggi tombol bawaan Roblox di baris atas.
Glass.BUTTON_HEIGHT = 44
-- Ikon ditulis sebagai teks berisi nama ikonnya, misalnya "wallet".
Glass.ICON_FONT = Font.new(
	"rbxasset://LuaPackages/Packages/_Index/BuilderIcons/BuilderIcons/BuilderIcons.json",
	Enum.FontWeight.Bold
)

-- Menjadikan frame sebagai kapsul kaca: blur latar, tint gelap, kilau tepi, dan bayangan.
function Glass.apply(frame: Frame)
	frame.BackgroundColor3 = WHITE
	frame.BackgroundTransparency = Glass.TRANSPARENCY
	frame.BorderSizePixel = 0

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.5, 0)
	corner.Parent = frame

	local blur = Instance.new("UIBlur")
	blur.Strength = Enum.UIBlurStrength.Heavy
	blur.Parent = frame

	local tint = Instance.new("UIGradient")
	tint.Color = ColorSequence.new(Color3.fromRGB(44, 46, 58), Color3.fromRGB(12, 12, 18))
	tint.Rotation = 90
	tint.Parent = frame

	local rim = Instance.new("UIStroke")
	rim.Color = WHITE
	rim.Thickness = 1
	rim.BorderStrokePosition = Enum.BorderStrokePosition.Inner
	rim.Parent = frame

	-- Cahaya menangkap sudut kiri atas dan kanan bawah, seperti tepi kaca tebal.
	local rimLight = Instance.new("UIGradient")
	rimLight.Rotation = 60
	rimLight.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.3),
		NumberSequenceKeypoint.new(0.45, 0.88),
		NumberSequenceKeypoint.new(1, 0.6),
	})
	rimLight.Parent = rim

	local innerGlow = Instance.new("UIShadow")
	innerGlow.Inset = true
	innerGlow.Color = WHITE
	innerGlow.Transparency = 0.82
	innerGlow.BlurRadius = UDim.new(0, 10)
	innerGlow.Offset = UDim2.fromOffset(0, 2)
	innerGlow.ZIndex = 2
	innerGlow.Parent = frame

	local dropShadow = Instance.new("UIShadow")
	dropShadow.Color = Color3.new(0, 0, 0)
	dropShadow.Transparency = 0.65
	dropShadow.BlurRadius = UDim.new(0, 18)
	dropShadow.Offset = UDim2.fromOffset(0, 4)
	dropShadow.ShowBehindParent = false
	dropShadow.ZIndex = 1
	dropShadow.Parent = frame
end

-- Kapsul berisi satu teks; lebarnya mengikuti teks.
function Glass.pill(name: string, height: number, padding: number, textSize: number): (Frame, TextLabel)
	local pill = Instance.new("Frame")
	pill.Name = name
	pill.AutomaticSize = Enum.AutomaticSize.X
	pill.Size = UDim2.fromOffset(0, height)
	Glass.apply(pill)

	local label = Instance.new("TextLabel")
	label.Name = "Label"
	label.AutomaticSize = Enum.AutomaticSize.X
	label.Size = UDim2.fromScale(0, 1)
	label.BackgroundTransparency = 1
	label.FontFace = Font.fromEnum(Enum.Font.BuilderSansBold)
	label.TextSize = textSize
	label.TextColor3 = TEXT_COLOR
	label.Parent = pill

	local inset = Instance.new("UIPadding")
	inset.PaddingLeft = UDim.new(0, padding)
	inset.PaddingRight = UDim.new(0, padding)
	inset.Parent = label

	return pill, label
end

-- Area kliknya terpisah karena gradien kaca ikut mewarnai teks tombol.
local function addHit(pill: Frame, onActivated: () -> ())
	local hit = Instance.new("TextButton")
	hit.Name = "Hit"
	hit.BackgroundTransparency = 1
	hit.Text = ""
	hit.Size = UDim2.fromScale(1, 1)
	hit.Activated:Connect(onActivated)
	hit:GetPropertyChangedSignal("GuiState"):Connect(function()
		pill.BackgroundTransparency = if hit.GuiState == Enum.GuiState.Press then 0.15
			elseif hit.GuiState == Enum.GuiState.Hover then 0.3
			else Glass.TRANSPARENCY
	end)
	hit.Parent = pill
end

-- Kapsul saldo yang bisa diklik.
function Glass.button(name: string, text: string, onActivated: () -> ()): (Frame, TextLabel)
	local pill, label = Glass.pill(name, Glass.BUTTON_HEIGHT, 18, 22)
	label.Text = text
	addHit(pill, onActivated)
	return pill, label
end

-- Tombol bundar berisi satu ikon.
function Glass.iconButton(name: string, icon: string, onActivated: () -> ()): (Frame, TextLabel)
	local pill, label = Glass.pill(name, Glass.BUTTON_HEIGHT, 0, 26)
	pill.AutomaticSize = Enum.AutomaticSize.None
	pill.Size = UDim2.fromOffset(Glass.BUTTON_HEIGHT, Glass.BUTTON_HEIGHT)
	label.AutomaticSize = Enum.AutomaticSize.None
	label.Size = UDim2.fromScale(1, 1)
	label.FontFace = Glass.ICON_FONT
	label.Text = icon
	addHit(pill, onActivated)
	return pill, label
end

return Glass
