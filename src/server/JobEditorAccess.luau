local JobEditorAccess = {}

local CAFE_OBJECTIVES = { "Facade", "Coffee", "Model" }

JobEditorAccess.maxDistance = 8
JobEditorAccess.computers = {
	["Desk 1"] = true,
	["Desk 2"] = true,
	["Desk 3"] = true,
	["Desk 4"] = true,
	["Window bar 5"] = true,
	["Window bar 6"] = true,
}

function JobEditorAccess.validate(project, projectId, computerId, distance)
	if type(project) ~= "table" or project.id == nil or project.id ~= projectId then
		return false, "project"
	end
	local photos = project.photos
	if type(photos) ~= "table" then
		return false, "photos"
	end
	for _, objective in project.objectives or CAFE_OBJECTIVES do
		if photos[objective] ~= true then
			return false, "photos"
		end
	end
	if JobEditorAccess.computers[computerId] ~= true then
		return false, "computer"
	end
	if type(distance) ~= "number" or distance ~= distance or math.abs(distance) == math.huge or distance < 0 or distance > JobEditorAccess.maxDistance then
		return false, "distance"
	end
	return true
end

return JobEditorAccess
