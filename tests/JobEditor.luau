local JobEditing = require("../src/shared/JobEditing")
local JobEditorState = require("../src/client/JobEditorState")

local project = {
	id = 17,
	photos = { Facade = true, Coffee = true, Model = true },
	cover = "Coffee",
	tone = "Karamel",
	brightness = 10,
}
local available = { Facade = true, Coffee = true, Model = true }
local state = JobEditorState.new(JobEditing)
state:setProject(project)

local function photoProvider(objective)
	return if available[objective] then { image = `local:{objective}` } else nil
end

available.Model = false
assert(not state:open(photoProvider), "the editor requires the player's local copy of all three photos")
available.Model = true
assert(state:open(photoProvider), "a project with all three local photos can open the editor")
assert(not state:isComplete() and state:getDraft().cover == nil, "the brief answers are not filled in for the player")
assert(state:setCover("Model", photoProvider), "an available project photo can become the cover")
assert(not state:setCover("Unknown", photoProvider), "the editor rejects an unsupported cover photo")
assert(state:setTone("Madu"))
assert(not state:setTone("Unknown"), "the editor rejects an unsupported tone")
assert(not state:isComplete(), "a project cannot be sent until all three choices are made")
assert(state:setBrightness(20))
assert(state:isComplete())
assert(not state:setBrightness(999), "the editor rejects unsupported brightness values")
state:close()
assert(not state:isOpen())
assert(state:open(photoProvider), "the same project can reopen at the editor")
local draft = state:getDraft()
assert(draft.projectId == 17 and draft.cover == "Model" and draft.tone == "Madu" and draft.brightness == 20,
	"close and reopen preserve the local editing draft")

print("Job editor draft lifecycle passed")

local editScore, editParts = JobEditing.score(project, {
	projectId = 17,
	cover = "Coffee",
	tone = "Karamel",
	brightness = 10,
})
assert(editScore == 40 and editParts.cover == 10 and editParts.tone == 15 and editParts.brightness == 15,
	"an exact cover, tone, and brightness selection supplies the full 40 editing points")
local imperfectScore = assert(JobEditing.score(project, {
	projectId = 17,
	cover = "Facade",
	tone = "Madu",
	brightness = 20,
}))
assert(imperfectScore == 0, "valid but mismatched editing choices receive no brief-match points")
assert(not JobEditing.score(project, {
	projectId = 18,
	cover = "Coffee",
	tone = "Karamel",
	brightness = 10,
}), "editing results cannot be scored against another project session")

print("Job editor score inputs passed")

state:setProject({
	id = 18,
	photos = { Facade = true, Coffee = true, Model = true },
	cover = "Facade",
	tone = "Madu",
	brightness = 20,
})
assert(not state:isOpen(), "a new project closes the previous editor")
local changedDraft = state:getDraft()
assert(changedDraft.projectId == 18 and changedDraft.cover == nil and changedDraft.tone == nil and changedDraft.brightness == nil,
	"a new project starts with empty editing choices")
state:setProject(nil)
assert(state:getDraft() == nil and not state:isOpen(), "ending a project clears its local editor draft")

local park = {
	id = 19,
	kind = "Park",
	objectives = { "Panorama", "Plants", "Model" },
	photos = { Panorama = true, Plants = true, Model = true },
	cover = "Panorama",
	tone = "Asli",
	brightness = 20,
}
local parkState = JobEditorState.new(JobEditing)
parkState:setProject(park)
local parkPhotos = { Panorama = true, Plants = true, Model = true }
local function parkPhotoProvider(objective)
	return if parkPhotos[objective] then { image = `local:{objective}` } else nil
end
assert(parkState:open(parkPhotoProvider), "the park editor opens with its three local photos")
assert(not parkState:setCover("Facade", parkPhotoProvider), "the park editor rejects cafe photos")
assert(parkState:setCover("Plants", parkPhotoProvider), "the park editor can use the plant detail as its cover")
local parkScore = assert(JobEditing.score(park, {
	projectId = park.id,
	cover = "Panorama",
	tone = "Asli",
	brightness = 20,
}))
assert(parkScore == 40, "the park brief scores the same editing choices as the cafe brief")

print("Job editor project changes passed")
