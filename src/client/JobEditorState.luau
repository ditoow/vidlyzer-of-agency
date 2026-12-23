local JobEditorState = {}
JobEditorState.__index = JobEditorState

local PHOTO_IDS = { "Facade", "Coffee", "Model" }

function JobEditorState.new(editing)
	return setmetatable({
		editing = editing,
		project = nil,
		draft = nil,
		opened = false,
	}, JobEditorState)
end

function JobEditorState:setProject(project)
	local oldId = if self.project then self.project.id else nil
	local nextId = if project then project.id else nil
	if oldId ~= nextId then
		self.opened = false
		-- Pilihan sengaja kosong: mencocokkan brief adalah bagian yang dinilai.
		self.draft = if project then {
			projectId = project.id,
		} else nil
	end
	self.project = project
	return oldId ~= nextId
end

function JobEditorState:open(photoProvider)
	if not self.project or not self.draft or type(photoProvider) ~= "function" then
		return false, "project"
	end
	for _, objective in self.project.objectives or PHOTO_IDS do
		local photo = photoProvider(objective)
		if not photo or type(photo.image) ~= "string" or photo.image == "" then
			return false, "photos"
		end
	end
	self.opened = true
	return true
end

function JobEditorState:close()
	self.opened = false
end

function JobEditorState:isOpen()
	return self.opened
end

function JobEditorState:setCover(cover, photoProvider)
	if not self.opened or not self.editing.isCover(cover, self.project) then
		return false
	end
	local photo = if type(photoProvider) == "function" then photoProvider(cover) else nil
	if not photo or type(photo.image) ~= "string" or photo.image == "" then
		return false
	end
	self.draft.cover = cover
	return true
end

function JobEditorState:setTone(tone)
	if not self.opened or not self.editing.isTone(tone) then
		return false
	end
	self.draft.tone = tone
	return true
end

function JobEditorState:setBrightness(value)
	if not self.opened or not self.editing.isBrightness(value) then
		return false
	end
	self.draft.brightness = value
	return true
end

function JobEditorState:getDraft()
	if not self.draft then
		return nil
	end
	return {
		projectId = self.draft.projectId,
		cover = self.draft.cover,
		tone = self.draft.tone,
		brightness = self.draft.brightness,
	}
end

function JobEditorState:isComplete()
	local draft = self.draft
	return draft ~= nil and draft.cover ~= nil and draft.tone ~= nil and draft.brightness ~= nil
end

return JobEditorState
