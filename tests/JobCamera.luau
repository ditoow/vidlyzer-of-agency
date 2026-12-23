local Photo = require("../src/client/JobCameraPhoto")

assert(Photo.problem(false, 5) == "object")
assert(Photo.problem(true, 19, "turned", 2, 14) == "far")
assert(Photo.problem(true, 1, nil, 2, 14) == "near")
assert(Photo.problem(true, 5, "blocked", 2, 14) == "blocked")
assert(Photo.problem(true, 5, "turned", 2, 14) == "turned")
assert(Photo.problem(true, 14, nil, 2, 14) == nil)

local photos = Photo.new()
local shot = photos:beginCapture("coffee", { x = 0.91 })
assert(shot:preview("rbxtemp://first"))
assert(photos:get("coffee") == nil)
assert(shot:save())
assert(photos:get("coffee").image == "rbxtemp://first")
assert(photos:get("coffee").frame.x == 0.91)

local retry = photos:beginCapture("coffee", {})
assert(not retry:save())
assert(not retry:preview(""))
assert(retry:preview("rbxtemp://second"))
photos:discard()
assert(not retry:save())
assert(photos:get("coffee").image == "rbxtemp://first")

local delayed = photos:beginCapture("sign", {})
photos:clear()
assert(not delayed:preview("rbxtemp://late"))
assert(photos:get("coffee") == nil)

local replacement = photos:beginCapture("Coffee", {})
assert(replacement:preview("first") and replacement:save())
local rejected = photos:beginCapture("Coffee", {})
assert(rejected:preview("replacement"))
assert(not rejected:save(function() return false, "blocked" end))
assert(photos:get("Coffee").image == "first")

local JobTargets = require("../src/shared/JobTargets")
local function node(value)
	return { FindFirstChild = function(_, key) return value[key] end }
end
local root = node({ VidlyAgency = node({
	["02 Cafe"] = node({ BaristaProps = node({ ServeCup = "cup" }) }),
	["05 Facade"] = node({ Canopy = node({ ["Sign VIDLY COFFEE"] = "sign" }) }),
}) })
assert(JobTargets.resolve(root, "Facade") == "sign")
assert(JobTargets.resolve(root, "Coffee") == "cup")
assert(JobTargets.resolve(root, "Model") == nil)

local JobSight = require("../src/shared/JobSight")
local sign = {}
local leaf = { IsDescendantOf = function(_, parent) return parent == sign end }
local wall = { IsDescendantOf = function() return false end }
assert(JobSight.isClear(nil, 10, sign), "targets that rays pass through still count as visible")
assert(JobSight.isClear({ Instance = leaf, Distance = 4 }, 10, sign))
assert(JobSight.isClear({ Instance = wall, Distance = 9.8 }, 10, sign), "the surface behind a target is not a blocker")
assert(not JobSight.isClear({ Instance = wall, Distance = 6 }, 10, sign))
local look, face = vector.create(0, 0, 1), vector.create(0, 5, 0)
assert(JobSight.isFacing(look, face, vector.create(2, 5, 8), JobSight.CLIENT_FACING))
assert(not JobSight.isFacing(look, face, vector.create(0, 5, -8), JobSight.SERVER_FACING), "a model seen from behind is rejected")
