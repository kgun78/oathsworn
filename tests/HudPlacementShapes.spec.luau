-- Unit tests for Core/HudPlacementShapes.

local HudPlacementShapes = require("../src/Shared/Core/HudPlacementShapes")

local SPEC = { edgeMarginX = 18, edgeMarginY = 16, clearance = 12, heroWidth = 240, arcWidth = 180, arcHeight = 150 }

-- True when the frame and the arc share no screen area.
local function isClear(width, scale)
	local offset = HudPlacementShapes.heroFrame(width, scale, SPEC)
	local right = width / 2 + offset.x + SPEC.heroWidth * scale / 2
	local left = width / 2 + offset.x - SPEC.heroWidth * scale / 2
	local arcLeft = width - (SPEC.edgeMarginX + SPEC.arcWidth) * scale
	local isAbove = -offset.y >= SPEC.edgeMarginY + SPEC.arcHeight * scale
	return left >= 0 and (right <= arcLeft or isAbove)
end

local function testWideScreenIsCentered()
	local offset = HudPlacementShapes.heroFrame(1280, 1, SPEC)

	assert(offset.x == 0 and offset.y == -16, "Bottom center")
end

local function testSlidesLeftWhenTight()
	local offset = HudPlacementShapes.heroFrame(640, 1, SPEC)

	assert(offset.x < 0 and offset.y == -16, "Still on the bottom row")
end

local function testNeverOverlaps()
	for _, scale in { 0.8, 1, 1.3 } do
		for width = 360, 2560, 7 do
			assert(isClear(width, scale), string.format("Overlap at %d x%.1f", width, scale))
		end
	end
end

local function testUnmeasuredScreen()
	assert(HudPlacementShapes.heroFrame(0, 1, SPEC).x == 0, "Waits centered")
end

testWideScreenIsCentered()
testSlidesLeftWhenTight()
testNeverOverlaps()
testUnmeasuredScreen()

print("ALL HUD PLACEMENT TESTS PASSED!")
return true
