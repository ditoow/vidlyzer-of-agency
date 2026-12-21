local JobEditing = require("../src/shared/JobEditing")
local JobSubmission = require("../src/server/JobSubmission")

local function distribute(total)
	local facade = math.min(total, 20)
	local coffee = math.min(math.max(total - facade, 0), 20)
	local model = total - facade - coffee
	return { Facade = facade, Coffee = coffee, Model = model }
end

local function makeDraft(project, matching)
	if matching then
		return { projectId = project.id, cover = project.cover, tone = project.tone, brightness = project.brightness }
	end
	return {
		projectId = project.id,
		cover = if project.cover == "Facade" then "Coffee" else "Facade",
		tone = if project.tone == "Karamel" then "Sejuk" else "Karamel",
		brightness = if project.brightness == 30 then 20 else 30,
	}
end

local cases = {
	{ 0, false, 0, 1, 0, 20 }, { 39, false, 39, 1, 0, 20 },
	{ 0, true, 40, 2, 3000, 20 }, { 19, true, 59, 2, 3000, 20 },
	{ 20, true, 60, 3, 6000, 20 }, { 34, true, 74, 3, 6000, 20 },
	{ 35, true, 75, 4, 9000, 20 }, { 49, true, 89, 4, 9000, 20 },
	{ 50, true, 90, 5, 12000, 25 }, { 60, true, 100, 5, 12000, 25 },
}

for index, case in cases do
	local composition, matching, expectedScore, expectedStars, expectedBonus, expectedRep =
		case[1], case[2], case[3], case[4], case[5], case[6]
	local project = {
		id = index,
		photos = { Facade = true, Coffee = true, Model = true },
		scores = distribute(composition),
		cover = "Facade",
		tone = "Karamel",
		brightness = 10,
	}
	local completed, awards = false, {}
	local jobs = {
		get = function()
			return if completed then nil else project
		end,
		complete = function(_, id, grant)
			if completed or id ~= project.id then return false end
			if grant and grant() ~= true then return false end
			completed = true
			return true
		end,
	}
	local economy = {
		award = function(player, amount, reputation)
			table.insert(awards, { player = player, amount = amount, reputation = reputation })
			return true
		end,
	}
	local player = {}
	local submission = JobSubmission.new(jobs, economy, JobEditing)
	local result, reason = submission:submit(player, project.id, makeDraft(project, matching))
	assert(result, reason)
	assert(result.score == expectedScore, "score threshold mismatch")
	assert(result.stars == expectedStars, "star threshold mismatch")
	assert(result.qualityBonus == expectedBonus, "quality bonus mismatch")
	assert(result.reputation == expectedRep, "reputation mismatch")
	assert(result.payout == 40000 + expectedBonus, "payout mismatch")
	assert(#awards == 1 and awards[1].amount == result.payout and awards[1].reputation == expectedRep)
	assert(not submission:submit(player, project.id, makeDraft(project, matching)), "duplicate submit must fail")
	assert(#awards == 1, "duplicate submit must not award twice")
end

local incomplete = {
	id = 99,
	photos = { Facade = true, Coffee = true, Model = false },
	scores = { Facade = 20, Coffee = 20, Model = 20 },
	cover = "Facade",
	tone = "Karamel",
	brightness = 10,
}
local completed, awards = false, 0
local incompleteJobs = {
	get = function() return incomplete end,
	complete = function() completed = true return true end,
}
local incompleteEconomy = { award = function() awards += 1 return true end }
local incompleteService = JobSubmission.new(incompleteJobs, incompleteEconomy, JobEditing)
assert(not incompleteService:submit({}, incomplete.id, makeDraft(incomplete, true)))
assert(not completed and awards == 0, "incomplete photo set must not be submitted")

local project = {
	id = 100,
	photos = { Facade = true, Coffee = true, Model = true },
	scores = { Facade = 20, Coffee = 20, Model = 20 },
	cover = "Facade",
	tone = "Karamel",
	brightness = 10,
}
local completedAfterAwardFailure = false
local failureJobs = {
	get = function() return project end,
	complete = function(_, _, grant)
		if grant and grant() ~= true then return false end
		completedAfterAwardFailure = true
		return true
	end,
}
local failureEconomy = { award = function() return false end }
local failureService = JobSubmission.new(failureJobs, failureEconomy, JobEditing)
local failed, reason = failureService:submit({}, project.id, makeDraft(project, true))
assert(not failed and reason == "data")
assert(not completedAfterAwardFailure, "failed economy award must keep the project active")

local collaborationProject = {
	id = 101,
	photos = { Facade = true, Coffee = true, Model = true },
	scores = { Facade = 20, Coffee = 15, Model = 10 },
	cover = "Facade",
	tone = "Karamel",
	brightness = 10,
}
local collaborationAwards = {}
local collaborationJobs = {
	get = function() return collaborationProject end,
	complete = function(_, _, grant)
		if grant and grant() ~= true then return false end
		return true
	end,
}
local collaborationEconomy = {
	award = function(player, amount, reputation)
		table.insert(collaborationAwards, { player = player, amount = amount, reputation = reputation })
		return true
	end,
}
local collaboration = { bonusFor = function() return 8000 end }
local collaborationService = JobSubmission.new(collaborationJobs, collaborationEconomy, JobEditing, collaboration)
local collaborationResult = assert(collaborationService:submit({}, collaborationProject.id, makeDraft(collaborationProject, true)))
assert(collaborationResult.score == 85 and collaborationResult.collaborationBonus == 8000)
assert(collaborationResult.payout == 57000 and collaborationAwards[1].amount == 57000)
assert(collaborationAwards[1].reputation == 20, "collaboration does not change quality reputation")

local parkProject = {
	id = 102,
	kind = "Park",
	objectives = { "Panorama", "Plants", "Model" },
	photos = { Panorama = true, Plants = true, Model = true },
	scores = { Panorama = 20, Plants = 15, Model = 10 },
	cover = "Panorama",
	tone = "Asli",
	brightness = 20,
}
local parkAwards = {}
local parkSubmission = JobSubmission.new({
	get = function() return parkProject end,
	complete = function(_, _, grant) return not grant or grant() == true end,
}, {
	award = function(_, amount, reputation)
		table.insert(parkAwards, { amount = amount, reputation = reputation })
		return true
	end,
}, JobEditing)
local parkResult = assert(parkSubmission:submit({}, parkProject.id, {
	projectId = parkProject.id,
	cover = "Panorama",
	tone = "Asli",
	brightness = 20,
}))
assert(parkResult.photoScores.Panorama == 20 and parkResult.photoScores.Plants == 15)
assert(parkResult.photoKeys[1] == "Panorama" and parkResult.payout == 49000)
assert(parkAwards[1].amount == 49000 and parkAwards[1].reputation == 20, "park rewards match the first project")
print("Job submission thresholds and idempotency passed")
