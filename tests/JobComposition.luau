local score = require("../src/server/JobComposition")
local v = vector.create
-- Square viewport, 60 degrees. 0.64 studs fills 28% at two studs.
local function coffee(x)
	return score("Coffee", 60, 1, v(x, 0, -2), {
		v(x - .29, -.32, -2), v(x + .29, .32, -2),
	}, 2)
end
assert(coffee(0) == 20)
assert(coffee(.95) > 0 and coffee(.95) < 20)
assert(not coffee(1.2))

local function facade(depth, clear)
	return score("Facade", 60, 1, v(0, 0, -depth), {
		v(-11.52, -.58, -depth), v(11.52, .58, -depth),
	}, clear)
end
assert(facade(30, 2) == 20)
assert(facade(15, 2) < 20)
assert(facade(30, 1) < 20)
assert(facade(60, 2) < 20)
assert(not facade(-30, 2))

local modelCenter = v(0, 0, -10)
local modelSamples = { v(-1.6, 0, -10), v(1.6, 0, -10) }
assert(score("Model", 60, 1, modelCenter, modelSamples, 2) == 20)
assert(score("Model", 60, 1, v(3.8, 0, -10), { v(2.2, 0, -10), v(5.4, 0, -10) }, 2) == 14)
assert(score("Model", 60, 1, modelCenter, modelSamples, 1) < 20)
assert(not score("Model", 60, 1, v(0, 0, 10), modelSamples, 2))
