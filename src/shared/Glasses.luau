-- Geometri yang sama untuk pratinjau lokal dan aksesori di karakter.
local Glasses = {}

function Glasses.attach(head)
	local model = Instance.new("Model")
	model.Name = "VidlyGlasses"
	local scale = head.Size.Y
	local front = head:FindFirstChild("FaceFrontAttachment")
	local center = if front then front.Position else Vector3.new(0, 0, -head.Size.Z / 2)
	local origin = head.CFrame * CFrame.new(center) * CFrame.new(0, 0.04 * scale, -0.065 * scale)
	local function piece(name, offset, size, lens)
		local part = Instance.new("Part")
		part.Name = name
		part.Size = size * scale
		part.CFrame = origin * CFrame.new(offset * scale)
		part.Color = if lens then Color3.fromRGB(37, 103, 105) else Color3.fromRGB(40, 29, 25)
		part.Transparency = if lens then 0.42 else 0
		part.Material = Enum.Material.SmoothPlastic
		part.CanCollide = false
		part.CanTouch = false
		part.CanQuery = false
		part.CastShadow = false
		part.Massless = true
		local weld = Instance.new("WeldConstraint")
		weld.Part0 = head
		weld.Part1 = part
		weld.Parent = part
		part.Parent = model
	end

	piece("Bridge", Vector3.zero, Vector3.new(0.18, 0.05, 0.065))
	for _, side in { -1, 1 } do
		local x = side * 0.31
		piece("Lens", Vector3.new(x, 0, 0), Vector3.new(0.42, 0.26, 0.035), true)
		for _, edge in { -1, 1 } do
			piece("Rim", Vector3.new(x, edge * 0.15, 0), Vector3.new(0.5, 0.04, 0.06))
			piece("Rim", Vector3.new(x + edge * 0.23, 0, 0), Vector3.new(0.04, 0.26, 0.06))
		end
		piece("Arm", Vector3.new(side * 0.54, 0.09, 0.34), Vector3.new(0.04, 0.05, 0.68))
	end
	model.Parent = head
	return model
end

return Glasses
