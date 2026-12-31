-- Unit tests for Core/HudBubbleController.

local HudBubbleController = require("../src/Shared/Core/HudBubbleController")

local function newState(costs)
	return HudBubbleController.new({ fervorCosts = costs or { 35 }, smoothingRate = 14 })
end

local function testFervorFillAndThreshold()
	local state = newState()

	HudBubbleController.setFervor(state, 34, 100)
	assert(state.attack.target == 0.34 and not state.isSpendReady, "Just below the cost")
	HudBubbleController.setFervor(state, 35, 100)
	assert(state.isSpendReady, "Exactly the cost")
	HudBubbleController.setFervor(state, 0, 100)
	assert(state.attack.target == 0 and not state.isSpendReady, "Spent")
end

local function testAnyCostCounts()
	local costs = { 60, 20 }

	assert(HudBubbleController.canSpend(20, costs), "Cheapest spender is enough")
	assert(not HudBubbleController.canSpend(19, costs), "Below every cost")
	assert(not HudBubbleController.canSpend(100, {}), "Nothing to spend on")
end

local function testRallyByCharges()
	local state = newState()
	for charges, level in { [0] = 0, [1] = 0.5, [2] = 1 } do
		HudBubbleController.setRally(state, charges, 2)
		assert(state.rally.target == level, "Charges " .. charges)
	end
end

local function testDodgeCountsRecharge()
	local state = newState()

	HudBubbleController.setDodge(state, 2, 2, 0)
	assert(state.dodge.target == 1, "Ready")
	HudBubbleController.setDodge(state, 1, 2, 0)
	assert(state.dodge.target == 0.5, "One spent")
	HudBubbleController.setDodge(state, 0, 2, 0.5)
	assert(state.dodge.target == 0.25, "Refilling")
end

local function testEasesThenSettles()
	local state = newState()
	HudBubbleController.setFervor(state, 100, 100)

	HudBubbleController.step(state, 1 / 60)
	assert(state.attack.level > 0 and state.attack.level < 1, "Partway after one frame")
	for _ = 1, 60 do
		HudBubbleController.step(state, 1 / 60)
	end
	assert(state.attack.level == 1, "Reaches exactly full")

	HudBubbleController.setFervor(state, 0, 100)
	HudBubbleController.step(state, 1 / 60)
	assert(state.attack.level < 1 and state.attack.level > 0, "Drains smoothly")
end

local function testSnapAndZeroMaximum()
	local state = newState()
	HudBubbleController.setRally(state, 1, 2)
	HudBubbleController.snap(state)
	assert(state.rally.level == 0.5, "Snaps")
	HudBubbleController.setRally(state, 1, 0)
	assert(state.rally.target == 0, "No division by zero")
end

testFervorFillAndThreshold()
testAnyCostCounts()
testRallyByCharges()
testDodgeCountsRecharge()
testEasesThenSettles()
testSnapAndZeroMaximum()

print("ALL HUD BUBBLE TESTS PASSED!")
return true
