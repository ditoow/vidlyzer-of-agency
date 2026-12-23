local JobTargets = {}

local paths = {
	Facade = { "VidlyAgency", "05 Facade", "Canopy", "Sign VIDLY COFFEE" },
	Coffee = { "VidlyAgency", "02 Cafe", "BaristaProps", "ServeCup" },
	Panorama = { "VidlyAgency", "11 Taman Literasi", "Wayfinding", "Sign Taman" },
}

-- Semua petak tanaman bernama sama dan urutannya beda di klien, jadi pilih yang terdekat ke titik ini.
local PLANTS_POINT = vector.create(-87, 1.35, -15.69)
local PLANTS_RADIUS = 12
-- Daun berada di atas petaknya.
local PLANTS_LIFT = vector.create(0, 1, 0)

-- Jarak kamera ke tengah objek; dipakai petunjuk klien dan pemeriksaan server.
JobTargets.limits = {
	Facade = { 5, 40 },
	Coffee = { 2, 14 },
	Panorama = { 8, 50 },
	Plants = { 2, 14 },
	Model = { 2, 14 },
}

-- Tempat berdiri pelanggan NPC, menghadap +Z. Titik lain dipakai kalau yang pertama terisi.
JobTargets.modelSpots = {
	Cafe = {
		vector.create(-6.5, 1.14, -61.7),
		vector.create(-6.5, 1.14, -65.5),
		vector.create(5.6, 1.14, -65.5),
		vector.create(0, 1.14, -66.5),
	},
	Park = {
		vector.create(-87, 1.08, -9),
		vector.create(-79, 1.08, -11),
		vector.create(-79, 1.08, -15.7),
		vector.create(-79, 1.2, -20),
	},
}

local function descend(root, names)
	local target = root
	for _, name in names do
		target = target and target:FindFirstChild(name)
	end
	return target
end

function JobTargets.resolve(root, objective, ownerId)
	if objective == "Model" then
		if type(ownerId) ~= "number" or ownerId % 1 ~= 0 then
			return nil
		end
		return descend(root, { "VidlyJobModels", tostring(ownerId), "Customer" })
	end
	if objective == "Plants" then
		local folder = descend(root, { "VidlyAgency", "11 Taman Literasi", "Paths" })
		local nearest, nearestDistance = nil, PLANTS_RADIUS
		for _, item in if folder then folder:GetChildren() else {} do
			if item.Name == "Planting bed" then
				local distance = vector.magnitude(item.Position - PLANTS_POINT)
				if distance < nearestDistance then
					nearest, nearestDistance = item, distance
				end
			end
		end
		return nearest
	end
	local path = paths[objective]
	return path and descend(root, path)
end

function JobTargets.center(target, objective, kind)
	if not target then
		return nil
	end
	if objective ~= "Model" then
		local position = target:GetPivot().Position
		return if objective == "Plants" then position + PLANTS_LIFT else position
	end
	local face = target:FindFirstChild("Head")
	if not face or not face:IsA("BasePart") then
		return nil
	end
	if kind == "Park" then
		local body = target:FindFirstChild("UpperTorso") or target:FindFirstChild("Torso") or target:FindFirstChild("HumanoidRootPart")
		if not body or not body:IsA("BasePart") then return nil end
		return (face.Position + body.Position) / 2
	end
	local cup = target:FindFirstChild("Cup")
	if not cup then return nil end
	local cupPosition
	if cup:IsA("BasePart") then
		cupPosition = cup.Position
	elseif cup:IsA("Model") then
		cupPosition = cup:GetPivot().Position
	else
		return nil
	end
	return (face.Position + cupPosition) / 2
end

return JobTargets
