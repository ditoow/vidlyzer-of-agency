local Photo = require("../src/client/JobCameraPhoto")

assert(Photo.problem(false, 5, false) == "object")
assert(Photo.problem(true, 19, false, 2, 14) == "far")
assert(Photo.problem(true, 1, false, 2, 14) == "near")
assert(Photo.problem(true, 5, true, 2, 14) == "blocked")
assert(Photo.problem(true, 14, false, 2, 14) == nil)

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
local root = node({ VidlyAgency = node({ ["02 Cafe"] = node({
	SignBoardFrame = "sign", BaristaProps = node({ ServeCup = "cup" }),
}) }) })
assert(JobTargets.resolve(root, "Facade") == "sign")
assert(JobTargets.resolve(root, "Coffee") == "cup")
assert(JobTargets.resolve(root, "Model") == nil)
