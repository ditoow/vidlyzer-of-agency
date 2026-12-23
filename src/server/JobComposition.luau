-- Ideal share of the frame the subject should fill, per objective.
local IDEAL_EXTENT = { Facade = 0.665, Coffee = 0.277, Model = 0.277, Panorama = 0.25, Plants = 0.5 }

-- All points are in camera space. Only the server supplies subject geometry.
return function(objective, fov, aspect, center, samples, clearCount)
	local idealExtent = IDEAL_EXTENT[objective]
	local centerType = typeof(center)
	if not idealExtent or type(fov) ~= "number" or fov <= 0 or fov >= 180 or type(aspect) ~= "number" or aspect <= 0 or (centerType ~= "Vector3" and centerType ~= "vector") or type(samples) ~= "table" or #samples == 0 or type(clearCount) ~= "number" then
		return nil
	end
	local scale = 2 * math.tan(math.rad(fov / 2))
	local function project(point)
		local height = -point.Z * scale
		return point.X / (height * aspect), point.Y / height
	end
	if center.Z >= 0 then return nil end
	local x, y = project(center)
	local offset = math.max(math.abs(x), math.abs(y))
	if offset > 0.5 then return nil end

	local lowX, highX, lowY, highY, inside = math.huge, -math.huge, math.huge, -math.huge, 0
	for _, point in samples do
		if point.Z < 0 then
			local u, v = project(point)
			if math.max(math.abs(u), math.abs(v)) <= 0.5 then
				inside += 1
			end
			lowX = math.min(lowX, u)
			highX = math.max(highX, u)
			lowY = math.min(lowY, v)
			highY = math.max(highY, v)
		end
	end
	local extent = math.max(highX - lowX, highY - lowY)
	local size = math.clamp(1 - math.abs(extent - idealExtent) / idealExtent, 0, 1)
	local position = math.clamp((0.5 - offset) / 0.44, 0, 1)
	local visible = math.min(inside, math.max(0, math.floor(clearCount))) / #samples
	return math.max(1, math.round(10 * position + 5 * size + 5 * visible))
end
