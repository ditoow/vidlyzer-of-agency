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
