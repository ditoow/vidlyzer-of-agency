local JobTargets = require("../src/shared/JobTargets")
local Jobs = require("../src/server/Jobs")
local JobModelPhoto = require("../src/server/JobModelPhoto")
local scoreComposition = require("../src/server/JobComposition")

local function folder(children)
	return {
		FindFirstChild = function(_, name)
			return children[name]
		end,
	}
end

local customer = {}
local world = folder({
	VidlyJobModels = folder({
		["17"] = folder({ Customer = customer }),
		["29"] = folder({ Customer = {} }),
	}),
})

assert(JobTargets.resolve(world, "Model", 17) == customer, "model target follows the player's server-owned customer")
assert(JobTargets.resolve(world, "Model", 18) == nil, "players cannot resolve another player's model target")
assert(JobTargets.resolve(world, "Model") == nil, "model targets require an owner id")
local parkSign = {}
local function bed(x, z)
	return { Name = "Planting bed", Position = vector.create(x, 1.35, z) }
end
local plantingBed = bed(-87, -15.69)
local beds = { bed(-72, -36.69), { Name = "Foliage" }, plantingBed, bed(-87, -36.69) }
local parkWorld = folder({
	VidlyAgency = folder({
		["11 Taman Literasi"] = folder({
			Wayfinding = folder({ ["Sign Taman"] = parkSign }),
			Paths = { GetChildren = function() return beds end },
		}),
	}),
})
assert(JobTargets.resolve(parkWorld, "Panorama") == parkSign, "the park panorama resolves to its wayfinding sign")
assert(JobTargets.resolve(parkWorld, "Plants") == plantingBed, "the plant detail resolves to one fixed bed, whatever the child order")
beds = { bed(-72, -36.69) }
assert(JobTargets.resolve(parkWorld, "Plants") == nil, "a client without that bed streamed in does not pick another one")

local player = {}
local project = assert(Jobs.accept(player, "Ready"))
assert(not Jobs.save(player, project.id, "Model", 20), "model stays locked until both object photos are saved")
assert(Jobs.save(player, project.id, "Coffee", 11))
assert(not Jobs.save(player, project.id, "Model", 20), "one object photo does not unlock the model")
assert(Jobs.save(player, project.id, "Facade", 12))
assert(Jobs.get(player).destination == "Bistro")
assert(Jobs.save(player, project.id, "Model", 18))
assert(Jobs.get(player).destination == "Studio")
assert(Jobs.get(player).scores.Model == 18)
assert(Jobs.save(player, project.id, "Model"), "a valid resave without a score keeps the accepted score")
assert(Jobs.get(player).scores.Model == 18)
assert(not Jobs.save(player, project.id, "Model", 21), "invalid replacement scores do not overwrite the accepted score")
assert(Jobs.get(player).scores.Model == 18)
assert(Jobs.save(player, project.id, "Model", 13))
assert(Jobs.get(player).scores.Model == 13)

local function mutableFolder(children)
	local instance = { children = children or {} }
	function instance:FindFirstChild(name)
		return self.children[name]
	end
	function instance:add(name, child)
		self.children[name] = child
		child.Parent = self
	end
	function instance:remove(name)
		local child = self.children[name]
		self.children[name] = nil
		if child then child.Parent = nil end
	end
	return instance
end

local objectivePlayer = { UserId = 407 }
local objectiveProject = assert(Jobs.accept(objectivePlayer, "Ready"))
local owners = mutableFolder()
local modelWorld = mutableFolder({ VidlyJobModels = owners })
local currentMeasurement
local measuredTarget
local created = 0
local released = 0
local targetAdapter = {
	resolve = function(owner)
		return JobTargets.resolve(modelWorld, "Model", owner.UserId)
	end,
	create = function(owner)
		created += 1
		local ownerFolder = owners:FindFirstChild(tostring(owner.UserId)) or mutableFolder()
		if not ownerFolder.Parent then owners:add(tostring(owner.UserId), ownerFolder) end
		local target = { Name = "Customer" }
		ownerFolder:add("Customer", target)
		return target
	end,
	setPose = function(target, pose)
		target.pose = pose
	end,
	destroy = function(owner, target)
		released += 1
		local ownerFolder = owners:FindFirstChild(tostring(owner.UserId))
		if ownerFolder then ownerFolder:remove("Customer") end
		target.destroyed = true
	end,
	measure = function(_, target)
		measuredTarget = target
		return currentMeasurement
	end,
}
local modelPhoto = JobModelPhoto.new(Jobs, targetAdapter, scoreComposition)
local startedBeforeObjects = modelPhoto.start(objectivePlayer, objectiveProject.id)
assert(not startedBeforeObjects, "the server does not pose a model before both objects are accepted")
assert(Jobs.save(objectivePlayer, objectiveProject.id, "Coffee", 16))
assert(not modelPhoto.start(objectivePlayer, objectiveProject.id))
assert(Jobs.save(objectivePlayer, objectiveProject.id, "Facade", 16))

local started, modelTarget = modelPhoto.start(objectivePlayer, objectiveProject.id)
assert(started and modelTarget, "the server starts a customer pose after both object photos")
assert(JobTargets.resolve(modelWorld, "Model", objectivePlayer.UserId) == modelTarget, "client and server resolve the same owner target")
assert(modelTarget.pose == "WatchCup")
local startedAgain, sameTarget = modelPhoto.start(objectivePlayer, objectiveProject.id)
assert(startedAgain and sameTarget == modelTarget and created == 1, "reopening keeps one posed customer")
assert(not modelPhoto.save(objectivePlayer, objectiveProject.id + 1, {}), "the client cannot save against a different project id")

local function measurement(centerX, distance, faceVisible, cupVisible)
	local center = vector.create(centerX, 0, -10)
	return {
		distance = distance,
		fov = 60,
		aspect = 1,
		center = center,
		samples = { vector.create(centerX - 1.6, 0, -10), vector.create(centerX + 1.6, 0, -10) },
		clearCount = 2,
		faceVisible = faceVisible,
		cupVisible = cupVisible,
	}
end

assert(not modelPhoto.save(objectivePlayer, objectiveProject.id, {}), "a client cannot save a model photo before a server measurement")
assert(released == 0 and modelTarget.pose == "WatchCup", "a rejected shot keeps the pose available for another attempt")
currentMeasurement = measurement(0, 10, true, true)
local accepted, reason, modelScore = modelPhoto.save(objectivePlayer, objectiveProject.id, { marker = true })
assert(accepted and reason == nil and modelScore == 20, `a centered, visible face and cup can earn full composition: {tostring(reason)} / {tostring(modelScore)}`)
assert(measuredTarget == modelTarget and Jobs.get(objectivePlayer).scores.Model == 20)
assert(Jobs.get(objectivePlayer).destination == "Studio")

currentMeasurement = measurement(0, 1, true, true)
assert(not modelPhoto.save(objectivePlayer, objectiveProject.id, {}), "shots that are too close are rejected")
assert(Jobs.get(objectivePlayer).scores.Model == 20, "a rejected reshoot keeps the accepted score")
currentMeasurement = measurement(0, 15, true, true)
assert(not modelPhoto.save(objectivePlayer, objectiveProject.id, {}), "shots that are too far are rejected")
assert(Jobs.get(objectivePlayer).scores.Model == 20)
currentMeasurement = measurement(0, 10, false, true)
assert(not modelPhoto.save(objectivePlayer, objectiveProject.id, {}), "a face hidden from the server camera is rejected")
assert(Jobs.get(objectivePlayer).scores.Model == 20)
currentMeasurement = measurement(0, 10, true, false)
assert(not modelPhoto.save(objectivePlayer, objectiveProject.id, {}), "a cup hidden from the server camera is rejected")
assert(Jobs.get(objectivePlayer).scores.Model == 20)
currentMeasurement = measurement(6, 10, true, true)
assert(not modelPhoto.save(objectivePlayer, objectiveProject.id, {}), "a shot outside the composition frame is rejected")
assert(Jobs.get(objectivePlayer).scores.Model == 20)
currentMeasurement = measurement(3.8, 10, true, true)
local resaved, _, reshootScore = modelPhoto.save(objectivePlayer, objectiveProject.id, {})
assert(resaved and reshootScore == 14, "a valid reshoot replaces the prior accepted score")
assert(Jobs.get(objectivePlayer).scores.Model == 14)

assert(Jobs.cancel(objectivePlayer, objectiveProject.id, true))
assert(modelTarget.destroyed and modelTarget.pose == "" and not JobTargets.resolve(modelWorld, "Model", objectivePlayer.UserId))
assert(released == 1, "cancel releases the customer pose exactly once")
assert(not modelPhoto.release(objectivePlayer))

local nextProject = assert(Jobs.accept(objectivePlayer, "Ready"))
assert(Jobs.save(objectivePlayer, nextProject.id, "Coffee"))
assert(Jobs.save(objectivePlayer, nextProject.id, "Facade"))
local startedForLeave, leaveTarget = modelPhoto.start(objectivePlayer, nextProject.id)
assert(startedForLeave and leaveTarget)
Jobs.leave(objectivePlayer)
assert(leaveTarget.destroyed and leaveTarget.pose == "" and released == 2, "leaving a session releases the customer pose")

local photographer = { UserId = 610 }
local consentingPlayer = { UserId = 611 }
local consentProject = assert(Jobs.accept(photographer, "Ready"))
assert(Jobs.save(photographer, consentProject.id, "Coffee"))
assert(Jobs.save(photographer, consentProject.id, "Facade"))
local consentTarget = { Name = "FriendCharacter" }
local consentPhoto = JobModelPhoto.new(Jobs, {
	resolve = function(_, modelPlayer)
		return if modelPlayer == consentingPlayer then consentTarget else nil
	end,
	create = function(_, modelPlayer)
		assert(modelPlayer == consentingPlayer, "the consented player is the server target")
		return consentTarget
	end,
	setPose = function(target, pose) target.pose = pose end,
	destroy = function(_, target, modelPlayer)
		assert(modelPlayer == consentingPlayer)
		target.destroyed = true
	end,
	measure = function(_, target)
		assert(target == consentTarget)
		return measurement(0, 10, true, true)
	end,
}, scoreComposition)
assert(Jobs.save(photographer, consentProject.id, "Coffee", 16))
assert(Jobs.save(photographer, consentProject.id, "Facade", 16))
local consentStarted, targetForFriend = consentPhoto.start(photographer, consentProject.id, consentingPlayer)
assert(consentStarted and targetForFriend == consentTarget and consentTarget.pose == "WatchCup")
local consentSaved, _, _, savedUserId = consentPhoto.save(photographer, consentProject.id, {})
assert(consentSaved and savedUserId == consentingPlayer.UserId, "the accepted model id follows a saved photo")
assert(consentPhoto.releaseForModel(consentingPlayer) == 1 and consentTarget.destroyed)
assert(not consentPhoto.save(photographer, consentProject.id, {}), "a departing model cannot be photographed")

local parkPhotographer = { UserId = 612 }
local parkProject = assert(Jobs.accept(parkPhotographer, "Ready", "Park", 100))
assert(not modelPhoto.start(parkPhotographer, parkProject.id), "the park model waits for both park photos")
assert(Jobs.save(parkPhotographer, parkProject.id, "Plants", 14))
assert(Jobs.save(parkPhotographer, parkProject.id, "Panorama", 15))
local parkModelStarted, parkModelTarget = modelPhoto.start(parkPhotographer, parkProject.id)
assert(parkModelStarted and parkModelTarget and parkModelTarget.pose == "Relax", "the shared model flow uses the relaxed park pose")
assert(modelPhoto.release(parkPhotographer, parkProject.id))

local racePlayer = { UserId = 509 }
local raceProject = assert(Jobs.accept(racePlayer, "Ready"))
assert(Jobs.save(racePlayer, raceProject.id, "Coffee"))
assert(Jobs.save(racePlayer, raceProject.id, "Facade"))
local raceOwners = mutableFolder()
local raceWorld = mutableFolder({ VidlyJobModels = raceOwners })
local raceTarget = { Name = "Customer" }
local racePhoto = JobModelPhoto.new(Jobs, {
	resolve = function(owner)
		return JobTargets.resolve(raceWorld, "Model", owner.UserId)
	end,
	create = function(owner)
		local ownerFolder = mutableFolder()
		raceOwners:add(tostring(owner.UserId), ownerFolder)
		ownerFolder:add("Customer", raceTarget)
		assert(Jobs.cancel(owner, raceProject.id, true))
		return raceTarget
	end,
	setPose = function(target, pose)
		target.pose = pose
	end,
	destroy = function(_, target)
		target.destroyed = true
		raceOwners.children[tostring(racePlayer.UserId)] = nil
	end,
	measure = function()
		return nil, "camera"
	end,
}, scoreComposition)
local startedDuringCancel = racePhoto.start(racePlayer, raceProject.id)
assert(not startedDuringCancel and raceTarget.destroyed, "cancel during NPC setup cannot leave a late model behind")
assert(not JobTargets.resolve(raceWorld, "Model", racePlayer.UserId))

print("Job model photo behavior passed")
