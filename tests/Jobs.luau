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
	if owner == other then
		destination = project and project.destination
	end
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

local gardenPlayer = {}
assert(not Jobs.accept(gardenPlayer, "Ready", "Park", 99), "the garden brief stays locked at 99 reputation")
assert(not Jobs.accept(gardenPlayer, "Ready", "Park", 99.9), "fractional reputation below 100 does not unlock the brief")
local garden = assert(Jobs.accept(gardenPlayer, "Ready", "Park", 100))
assert(garden.name == "Weekend di Taman Literasi" and garden.kind == "Park")
assert(garden.objectives[1] == "Panorama" and garden.objectives[2] == "Plants" and garden.objectives[3] == "Model")
assert(garden.destination == "ParkPanorama")
assert(garden.cover == "Panorama" or garden.cover == "Plants", "the brief only selects an available park photo")
assert(not Jobs.save(gardenPlayer, garden.id, "Facade"), "the garden project rejects cafe objectives")
assert(not Jobs.save(gardenPlayer, garden.id, "Model"), "the pose waits until both park photos are saved")
assert(Jobs.save(gardenPlayer, garden.id, "Plants", 17))
assert(Jobs.get(gardenPlayer).destination == "Panorama", "the second photo stays available after the first")
assert(not Jobs.save(gardenPlayer, garden.id, "Model"))
assert(Jobs.save(gardenPlayer, garden.id, "Panorama", 18))
assert(Jobs.get(gardenPlayer).destination == "ParkModel")
assert(Jobs.save(gardenPlayer, garden.id, "Model", 16))
assert(Jobs.get(gardenPlayer).destination == "Studio")
assert(Jobs.complete(gardenPlayer, garden.id), "garden projects use the same completion flow")
local repeatGarden = assert(Jobs.accept(gardenPlayer, "Ready", "Park", 100))
assert(repeatGarden.cover ~= garden.cover and repeatGarden.tone ~= garden.tone and repeatGarden.brightness ~= garden.brightness,
	"repeat park briefs vary cover, tone, and brightness")
