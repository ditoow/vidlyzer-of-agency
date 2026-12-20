--!strict
-- Permukaan kaca gelap yang dipakai bersama oleh elemen GUI.

local WHITE = Color3.new(1, 1, 1)

local Glass = {}

-- Menjadikan frame sebagai kapsul kaca: blur latar, tint gelap, kilau tepi, dan bayangan.
function Glass.apply(frame: Frame)
	frame.BackgroundColor3 = WHITE
	frame.BackgroundTransparency = 0.45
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

return Glass
