local Jobs = require("../src/server/Jobs")
local player = {}
local first = assert(Jobs.accept(player, "Ready"))
assert(first.name == "Coffee Campaign" and first.destination == "Cafe")
assert(not Jobs.accept(player, "Ready"))
assert(Jobs.get(player).id == first.id)

local other = {}
for _, status in { "Loading", "Temporary", "Unknown" } do
	assert(not Jobs.accept(other, status))
end
assert(not Jobs.accept(other, nil))
assert(Jobs.accept(other, "Ready"))

assert(not Jobs.cancel(player, first.id, false))
assert(Jobs.get(player).id == first.id)
assert(Jobs.cancel(player, first.id, true))
assert(not Jobs.get(player) and Jobs.get(other))
local second = assert(Jobs.accept(player, "Ready"))
assert(not Jobs.cancel(player, first.id, true))
assert(Jobs.get(player).id == second.id)
Jobs.leave(player)
assert(not Jobs.get(player) and Jobs.get(other))

assert(first.cover ~= second.cover and first.tone ~= second.tone)
assert(first.brightness ~= second.brightness)
local brief = Jobs.get(other)
assert(not Jobs.save(other, brief.id, "Model"))
assert(not Jobs.save(other, brief.id, "Bogus"))
assert(Jobs.save(other, brief.id, "Coffee"))
assert(Jobs.save(other, brief.id, "Coffee"))
assert(not Jobs.save(other, brief.id, "Model"))
assert(Jobs.save(other, brief.id, "Facade"))
assert(Jobs.get(other).destination == "Bistro")
assert(Jobs.save(other, brief.id, "Model"))
assert(Jobs.get(other).destination == "Studio")
assert(Jobs.cancel(other, brief.id, true))
local fresh = Jobs.accept(other, "Ready")
assert(not Jobs.save(other, brief.id, "Coffee"))
assert(not next(fresh.photos))


local destination
Jobs.onChanged(function(owner, project)
	assert(owner == other)
	destination = project and project.destination
end)
assert(Jobs.save(other, fresh.id, "Facade"))
assert(destination == "Coffee")
assert(Jobs.save(other, fresh.id, "Coffee"))
assert(destination == "Bistro")
assert(Jobs.save(other, fresh.id, "Model"))
assert(Jobs.save(other, fresh.id, "Facade"))
assert(destination == "Studio")
assert(Jobs.cancel(other, fresh.id, true))
assert(destination == nil)
print("Jobs lifecycle passed")

local scored = assert(Jobs.accept(other, "Ready"))
assert(Jobs.save(other, scored.id, "Coffee", 13))
other.Character = {}
assert(Jobs.get(other).scores.Coffee == 13)
assert(Jobs.save(other, scored.id, "Coffee"))
assert(Jobs.get(other).scores.Coffee == 13)
assert(not Jobs.save(other, scored.id, "Coffee", 21))
assert(Jobs.get(other).scores.Coffee == 13)
assert(Jobs.save(other, scored.id, "Coffee", 20))
assert(Jobs.get(other).scores.Coffee == 20 and destination == "Cafe")
assert(Jobs.cancel(other, scored.id, true))
assert(not next(Jobs.accept(other, "Ready").scores))

assert(Jobs.cancel(other, Jobs.get(other).id, true))
local finalProject = assert(Jobs.accept(other, "Ready"))
assert(not Jobs.complete(other, finalProject.id), "project must have all photos before completion")
assert(Jobs.save(other, finalProject.id, "Facade", 0))
assert(Jobs.save(other, finalProject.id, "Coffee", 0))
assert(not Jobs.complete(other, finalProject.id), "model photo gates completion")
assert(Jobs.save(other, finalProject.id, "Model", 0))
local grantCalls = 0
assert(not Jobs.complete(other, finalProject.id, function()
	grantCalls += 1
	return false
end), "failed reward must leave the project retryable")
assert(Jobs.get(other).id == finalProject.id and grantCalls == 1)
assert(Jobs.complete(other, finalProject.id, function()
	grantCalls += 1
	return true
end))
assert(not Jobs.get(other) and grantCalls == 2)
assert(not Jobs.complete(other, finalProject.id, function()
	grantCalls += 1
	return true
end), "completed project cannot be paid twice")
assert(grantCalls == 2)
