local cream = Color3.fromRGB(255, 245, 218)
local green = Color3.fromRGB(21, 55, 43)
local orange = Color3.fromRGB(255, 164, 81)

local function control(parent, class, title, size, position, accent)
	local item = Instance.new(class)
	item.AnchorPoint = Vector2.new(0.5, 0.5)
	item.Position = position
	item.Size = size
	item.BackgroundColor3 = if accent then orange else green
	item.TextColor3 = if accent then green else cream
	item.Font = Enum.Font.GothamMedium
	item.TextSize = 14
	item.TextWrapped = true
	item.Text = title
	Instance.new("UICorner", item).CornerRadius = UDim.new(0, 12)
	item.Parent = parent
	return item
end

local function button(parent, title, x, y, accent)
	return control(parent, "TextButton", title, UDim2.fromOffset(76, 44), UDim2.new(1, -48, x, y), accent)
end

return function(playerGui, example)
	local gui = Instance.new("ScreenGui")
	gui.Name = "JobCamera"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 100
	gui.Parent = playerGui

	local aim = Instance.new("Frame")
	aim.Size = UDim2.fromScale(1, 1)
	aim.BackgroundTransparency = 1
	aim.Parent = gui
	local guide = Instance.new("Frame")
	guide.AnchorPoint = Vector2.new(0.5, 0.5)
	guide.Position = UDim2.fromScale(0.5, 0.5)
	guide.Size = UDim2.fromScale(0.28, 0.32)
	guide.BackgroundTransparency = 1
	guide.Parent = aim
	local outline = Instance.new("UIStroke", guide)
	outline.Thickness = 2
	outline.Color = cream
	local sample = control(aim, "TextLabel", example, UDim2.new(0.6, 0, 0, 44), UDim2.new(0.45, 0, 0, 27))
	sample.BackgroundTransparency = 0.16
	local hint = control(aim, "TextLabel", "", UDim2.new(0.56, 0, 0, 48), UDim2.new(0.5, 0, 1, -32))

	local review = Instance.new("Frame")
	review.Size = UDim2.fromScale(1, 1)
	review.BackgroundColor3 = green
	review.Visible = false
	review.Active = true
	review.Parent = gui
	local image = Instance.new("ImageLabel")
	image.Position = UDim2.fromOffset(8, 56)
	image.Size = UDim2.new(1, -104, 1, -64)
	image.BackgroundTransparency = 1
	image.ScaleType = Enum.ScaleType.Fit
	image.Parent = review
	local aspect = Instance.new("UIAspectRatioConstraint", image)
	local light = Instance.new("Frame")
	light.Size = UDim2.fromScale(1, 1)
	light.BorderSizePixel = 0
	light.BackgroundColor3 = Color3.new(1, 1, 1)
	light.BackgroundTransparency = 1
	light.Parent = image
	local status = control(review, "TextLabel", "", UDim2.new(1, -104, 0, 44), UDim2.new(0.5, -44, 0, 27))
	local retry = button(review, "Ulang", 0.5, 50)
	retry.Modal = true

	return {
		gui = gui,
		aim = aim,
		hint = hint,
		outline = outline,
		zoomIn = button(aim, "+  [E]", 0.5, -50),
		zoomOut = button(aim, "−  [Q]", 0.5, 50),
		shutter = button(aim, "Foto [F]", 0.5, 0, true),
		exit = control(gui, "TextButton", "Keluar [X]", UDim2.fromOffset(76, 44), UDim2.new(1, -48, 0, 27)),
		review = review,
		image = image,
		aspect = aspect,
		status = status,
		light = light,
		tone = button(review, "Warna", 0.5, -50),
		brightness = button(review, "Cahaya", 0.5, 0),
		retry = retry,
		save = button(review, "Simpan", 0.5, 100, true),
	}
end
