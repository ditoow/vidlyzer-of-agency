local JobEditorAccess = require("../src/server/JobEditorAccess")

local project = {
	id = 23,
	photos = { Facade = true, Coffee = true, Model = true },
}

local accepted, reason = JobEditorAccess.validate(nil, 23, "Desk 1", 4)
assert(not accepted and reason == "project", "the editor cannot open without an active project")

accepted, reason = JobEditorAccess.validate({ id = 24, photos = project.photos }, 23, "Desk 1", 4)
assert(not accepted and reason == "project", "the editor cannot open for a stale project id")

accepted, reason = JobEditorAccess.validate({ id = 23, photos = { Facade = true, Coffee = true } }, 23, "Desk 1", 4)
assert(not accepted and reason == "photos", "the editor requires all three accepted objectives")

accepted, reason = JobEditorAccess.validate(project, 23, "Window bar 4", 4)
assert(not accepted and reason == "computer", "only generated Studio computers can open the editor")

accepted, reason = JobEditorAccess.validate(project, 23, "Window bar 6", 8.1)
assert(not accepted and reason == "distance", "the editor cannot open outside the computer radius")

accepted, reason = JobEditorAccess.validate(project, 23, "Window bar 6", 8)
assert(accepted and reason == nil, "a complete project can open at any of the six computers")
assert(JobEditorAccess.validate(project, 23, "Desk 4", 8), "the fourth generated desk is a valid computer anchor")

local park = { id = 24, objectives = { "Panorama", "Plants", "Model" }, photos = { Panorama = true, Plants = true, Model = true } }
assert(JobEditorAccess.validate(park, 24, "Desk 1", 4), "a finished park project can open the editor")
park.photos = { Facade = true, Coffee = true, Model = true }
accepted, reason = JobEditorAccess.validate(park, 24, "Desk 1", 4)
assert(not accepted and reason == "photos", "park projects need their own photos")

print("Job editor open validation passed")
