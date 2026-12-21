-- All points are in camera space. Only the server supplies subject geometry.
return function(objective, fov, aspect, center, samples, clearCount)
	if (objective ~= "Coffee" and objective ~= "Facade") or type(fov) ~= "number" or fov <= 0 or fov >= 180 or type(aspect) ~= "number" or aspect <= 0 or typeof(center) ~= "Vector3" or type(samples) ~= "table" or #samples == 0 or type(clearCount) ~= "number" then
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

	local low, high, inside = math.huge, -math.huge, 0
	for _, point in samples do
		if point.Z < 0 then
			local u, v = project(point)
			if math.max(math.abs(u), math.abs(v)) <= 0.5 then
				inside += 1
			end
			low = math.min(low, v)
			high = math.max(high, v)
		end
	end
	local size = math.clamp((high - low) / 0.24, 0, 1)
	local position = math.clamp((0.5 - offset) / 0.44, 0, 1)
	local visible = math.min(inside, math.max(0, math.floor(clearCount))) / #samples
	return math.max(1, math.round(10 * position + 5 * size + 5 * visible))
end
