--!strict
-- Unit tests for TelegraphShapes: placement and inclusive hit edges.

local TelegraphShapes = require("../src/Shared/Core/TelegraphShapes")

local function assertTrue(cond: boolean, label: string)
	if not cond then
		error("[FAIL] " .. label)
	end
end

local ORIGIN = { x = 0, z = 0 }

local function testCircleSitsAheadOfAttacker()
	local rules = { id = "c", shape = "Circle", windupSeconds = 1, radius = 8, forwardOffsetRatio = 0.5 }

	local area = TelegraphShapes.place(rules, ORIGIN, { x = 0, z = 1 })

	assertTrue(area.center.z == 4, "Center is offset forward")
	assertTrue(TelegraphShapes.contains(area, { x = 8, z = 4 }), "Edge is inside")
	assertTrue(not TelegraphShapes.contains(area, { x = 8.01, z = 4 }), "Past the edge is safe")
end

local function testLineRunsAlongFacing()
	local rules = { id = "l", shape = "Line", windupSeconds = 1, length = 10, width = 4 }

	local area = TelegraphShapes.place(rules, ORIGIN, { x = 1, z = 0 })

	assertTrue(TelegraphShapes.contains(area, { x = 10, z = 2 }), "Far corner is inside")
	assertTrue(not TelegraphShapes.contains(area, { x = -1, z = 0 }), "Behind the attacker is safe")
	assertTrue(not TelegraphShapes.contains(area, { x = 5, z = 2.5 }), "Beside the line is safe")
end

local function testDiagonalLine()
	local rules = { id = "l", shape = "Line", windupSeconds = 1, length = 10, width = 2 }
	local diagonal = math.sqrt(0.5)

	local area = TelegraphShapes.place(rules, ORIGIN, { x = diagonal, z = diagonal })

	assertTrue(TelegraphShapes.contains(area, { x = 4, z = 4 }), "Point on the diagonal is hit")
	assertTrue(not TelegraphShapes.contains(area, { x = 4, z = 1 }), "Point off the diagonal is safe")
end

local function testUnknownShapeIsReported()
	assertTrue(TelegraphShapes.has("Line") and not TelegraphShapes.has("Spiral"), "Only known shapes")
end

testCircleSitsAheadOfAttacker()
testLineRunsAlongFacing()
testDiagonalLine()
testUnknownShapeIsReported()

print("ALL TELEGRAPH SHAPE TESTS PASSED!")
return true
