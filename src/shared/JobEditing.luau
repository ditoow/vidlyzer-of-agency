local JobEditing = {}

JobEditing.covers = { "Facade", "Coffee", "Model", "Panorama", "Plants" }
JobEditing.tones = {
	{ name = "Karamel", color = { 255, 218, 174 } },
	{ name = "Madu", color = { 255, 232, 166 } },
	{ name = "Sejuk", color = { 199, 231, 255 } },
	{ name = "Asli", color = { 255, 255, 255 } },
}
JobEditing.brightness = { -10, 0, 10, 20, 30 }

local covers = {}
for _, name in JobEditing.covers do
	covers[name] = true
end

local tones = {}
for _, tone in JobEditing.tones do
	tones[tone.name] = true
end

local brightness = {}
for _, value in JobEditing.brightness do
	brightness[value] = true
end

function JobEditing.isCover(value, project)
	if project and type(project.objectives) == "table" then
		for _, objective in project.objectives do
			if objective == value then return true end
		end
		return false
	end
	return covers[value] == true
end

function JobEditing.isTone(value)
	return tones[value] == true
end

function JobEditing.isBrightness(value)
	return brightness[value] == true
end

function JobEditing.toneColor(name)
	for _, tone in JobEditing.tones do
		if tone.name == name then
			return tone.color
		end
	end
	return nil
end

function JobEditing.score(project, draft)
	if type(project) ~= "table" or type(draft) ~= "table" or project.id ~= draft.projectId then
		return nil, "project"
	end
	if type(project.photos) ~= "table" then
		return nil, "photos"
	end
	local objectives = if type(project.objectives) == "table" then project.objectives else { "Facade", "Coffee", "Model" }
	for _, objective in objectives do
		if project.photos[objective] ~= true then
			return nil, "photos"
		end
	end
	if not JobEditing.isCover(draft.cover, project) or project.photos[draft.cover] ~= true then
		return nil, "cover"
	end
	if not JobEditing.isTone(draft.tone) then
		return nil, "tone"
	end
	if not JobEditing.isBrightness(draft.brightness) then
		return nil, "brightness"
	end
	if not JobEditing.isCover(project.cover, project) or not JobEditing.isTone(project.tone) or not JobEditing.isBrightness(project.brightness) then
		return nil, "brief"
	end

	local parts = {
		cover = if draft.cover == project.cover then 10 else 0,
		tone = if draft.tone == project.tone then 15 else 0,
		brightness = if draft.brightness == project.brightness then 15 else 0,
	}
	return parts.cover + parts.tone + parts.brightness, parts
end

return JobEditing
