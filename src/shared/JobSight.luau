-- Aturan "objek terlihat" yang sama untuk petunjuk klien dan penilaian server.
local JobSight = {}

-- Objek foto sering tidak bisa kena raycast, jadi benda yang menempel padanya tidak dihitung penghalang.
local SURFACE_TOLERANCE = 0.5

-- Klien memutar pose sendiri, jadi batas server sedikit lebih longgar daripada petunjuk klien.
JobSight.CLIENT_FACING = 0.3
JobSight.SERVER_FACING = 0.1

function JobSight.isClear(hit, distance, target)
	return hit == nil
		or hit.Distance >= distance - SURFACE_TOLERANCE
		or hit.Instance == target
		or hit.Instance:IsDescendantOf(target)
end

function JobSight.isFacing(lookVector, facePosition, cameraPosition, minimum)
	local offset = cameraPosition - facePosition
	local distance = vector.magnitude(offset)
	return distance > 0 and vector.dot(lookVector, offset) / distance >= minimum
end

-- ignore berisi karakter fotografer; untuk model, tambahkan modelnya supaya rambut dan tangannya sendiri diabaikan.
function JobSight.params(ignore)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = ignore
	return params
end

function JobSight.canSee(origin, point, params, target)
	local offset = point - origin
	return JobSight.isClear(workspace:Raycast(origin, offset, params), offset.Magnitude, target)
end

return JobSight
