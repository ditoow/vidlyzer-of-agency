local JobEditorAccess = {}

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
	if type(photos) ~= "table" or photos.Facade ~= true or photos.Coffee ~= true or photos.Model ~= true then
		return false, "photos"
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
