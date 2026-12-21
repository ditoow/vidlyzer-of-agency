--!strict
-- Model lokal terhadap titik tengah alas. Sisi +Z menghadap pengguna.
local rgb = Color3.fromRGB
local ink = rgb(26, 29, 45)
local cream = rgb(255, 247, 222)
local mango = rgb(255, 185, 40)
local coral = rgb(240, 65, 48)
local blue = rgb(38, 67, 196)
local mint = rgb(116, 224, 180)

local function canvas(part: Part, face: Enum.NormalId): SurfaceGui
	local gui = Instance.new("SurfaceGui")
	gui.Face = face
	gui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	gui.CanvasSize = Vector2.new(640, 400)
	gui.LightInfluence = 0.35
	gui.MaxDistance = 65
	gui.Parent = part
	return gui
end

local function panel(gui: SurfaceGui, x: number, y: number, w: number, h: number, color: Color3): Frame
	local frame = Instance.new("Frame")
	frame.Position = UDim2.fromOffset(x, y)
	frame.Size = UDim2.fromOffset(w, h)
	frame.BackgroundColor3 = color
	frame.BorderSizePixel = 0
	frame.Parent = gui
	return frame
end

local function sticker(gui: SurfaceGui, text: string, x: number, y: number, w: number, h: number,
	angle: number, paper: Color3, printColor: Color3)
	local patch = panel(gui, x, y, w, h, paper)
	patch.Name = text
	patch.Rotation = angle
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(if w == h then 0.5 else 0.18, 0)
	corner.Parent = patch
	local rim = Instance.new("UIStroke")
	rim.Thickness = 7
	rim.Color = cream
	rim.Parent = patch
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.TextColor3 = printColor
	label.Font = Enum.Font.GothamBlack
	label.TextSize = math.floor(h * 0.62)
	label.Text = text
	label.Parent = patch
end

local function build(): Model
	local model = Instance.new("Model")
	model.Name = "SharingLaptop"
	model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	local function piece(name: string, size: Vector3, frame: CFrame, color: Color3): Part
		local part = Instance.new("Part")
		part.Name = name
		part.Anchored = true
		part.CanCollide = false
		part.CanTouch = false
		part.CanQuery = false
		part.Size = size
		part.CFrame = frame
		part.Material = Enum.Material.Metal
		part.Color = color
		part.Parent = model
		return part
	end

	local alloy = rgb(158, 166, 184)
	local base = piece("Base", Vector3.new(2.08, 0.09, 1.36), CFrame.new(0, 0.045, 0), alloy)
	local keyboard = canvas(base, Enum.NormalId.Top)
	for row = 0, 3 do
		for col = 0, 11 do
			panel(keyboard, 37 + col * 48, 42 + row * 43, 43, 37, ink)
		end
	end
	panel(keyboard, 198, 214, 244, 29, ink)
	panel(keyboard, 222, 264, 196, 113, rgb(121, 130, 148))

	local hinge = CFrame.new(0, 0.09, -0.63) * CFrame.Angles(math.rad(-12), 0, 0)
	local lid = piece("Lid", Vector3.new(2.08, 1.3, 0.065), hinge * CFrame.new(0, 0.65, 0), rgb(65, 73, 93))
	local back = canvas(lid, Enum.NormalId.Front)
	sticker(back, "VIDLY", 44, 65, 258, 90, -12, coral, cream)
	sticker(back, ":)", 435, 42, 141, 141, 14, mango, ink)
	sticker(back, "BLOK M", 295, 242, 292, 85, 9, blue, cream)
	sticker(back, "</>", 85, 246, 141, 73, -6, mint, ink)

	-- Tampilan editor video kecil di sisi layar.
	local screen = canvas(lid, Enum.NormalId.Back)
	screen.LightInfluence = 0
	panel(screen, 0, 0, 640, 400, ink)
	panel(screen, 20, 21, 600, 24, rgb(59, 65, 93))
	panel(screen, 30, 27, 63, 12, coral)
	panel(screen, 190, 60, 386, 178, blue)
	panel(screen, 190, 183, 386, 55, coral)
	panel(screen, 365, 115, 85, 68, mango)
	for i, color in {mint, mango, blue, coral} do
		panel(screen, 26, 59 + (i - 1) * 47, 131, 38, color)
		panel(screen, 26 + (i - 1) * 148, 278, 142, 37, color)
	end
	panel(screen, 26, 323, 586, 26, mint)
	panel(screen, 288, 257, 4, 111, cream)
	model.WorldPivot = CFrame.identity
	return model
end

return build
