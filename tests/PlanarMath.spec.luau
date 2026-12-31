-- Unit tests for Core/PlanarMath.

local PlanarMath = require("../src/Shared/Core/PlanarMath")

local function testDistance()
	local distance = PlanarMath.distance2D({ x = 1, z = 2 }, { x = 4, z = 6 })

	assert(distance == 5, "3-4-5 triangle")
end

local function testNormalize()
	local x, z, length = PlanarMath.normalize(0, -4)
	assert(x == 0 and z == -1 and length == 4, "Unit direction and length")
	assert(select(3, PlanarMath.normalize(0, 0)) == 0, "Zero vector stays zero")
end

local function testSamePoint()
	local point = { x = -3, z = 7 }

	assert(PlanarMath.distance2D(point, point) == 0, "No distance to itself")
end

testDistance()
testSamePoint()
testNormalize()

print("ALL PLANAR MATH TESTS PASSED!")
return true
