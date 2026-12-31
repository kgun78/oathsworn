-- Unit tests for Core/BubbleFillShapes.

local BubbleFillShapes = require("../src/Shared/Core/BubbleFillShapes")

local function assertValid(level)
	local stops = BubbleFillShapes.stops(level)
	assert(stops[1].time == 0 and stops[#stops].time == 1, "Covers the whole bubble")
	for index = 2, #stops do
		assert(stops[index].time > stops[index - 1].time, "Times increase at " .. level)
	end
	return stops
end

local function testEmptyAndFull()
	assert(not assertValid(0)[1].isFilled, "Empty")
	local full = assertValid(1)
	assert(full[1].isFilled and full[2].isFilled, "Full")
end

local function testHalfFillsFromTheBottom()
	local stops = assertValid(0.5)

	assert(stops[2].time == 0.5 and stops[2].isFilled and not stops[3].isFilled, "Surface in the middle")
end

local function testExtremesStayOrdered()
	assertValid(0.00001)
	assertValid(0.99999)
end

testEmptyAndFull()
testHalfFillsFromTheBottom()
testExtremesStayOrdered()

print("ALL BUBBLE FILL SHAPE TESTS PASSED!")
return true
