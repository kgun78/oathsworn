--!nocheck
-- Integration: the real room files make dungeons that build, and a path runs from the
-- entrance to the rest room.

local RobloxMock = require("../helpers/RobloxMock")

local function assertTrue(condition, label)
	if not condition then
		error("[FAIL] " .. label)
	end
end

local function testRealRoomsMakeWalkableDungeons()
	local world = RobloxMock.new(".")
	local loader = world.load("Server/Worlds/Rooms/DungeonLoader")
	local view = world.load("Server/Worlds/Rooms/RoomView")
	local parser = world.load("Shared/Core/RoomMapParser")
	local walkRules = world.load("Shared/Core/RoomWalkRules")
	local routeRules = world.load("Shared/Core/RoomRouteRules")
	local settings = { radius = 1.5, slowCost = 1.67, reach = 1, replan = 4 }

	for _, partySize in { 1, 4 } do
		for seed = 1, 5 do
			local result = loader.load(seed, partySize)
			assertTrue(result.ok and result.seed == seed, "seed " .. seed .. " builds")
			local folder = view.build(result.data)
			local rows = string.split(folder:FindFirstChild("WalkMap").Value, "\n")
			local grid = parser.parse("Built", { Levels = { rows } }).data
			local walk = walkRules.new(grid, 4)
			local hero, rest = result.data.grid.marks.hero[1], result.data.grid.marks.rest[1]
			local from = walkRules.centre(walk, hero.col, hero.row)
			local to = walkRules.centre(walk, rest.col, rest.row)
			local route, goal = routeRules.plan(walk, from, to, settings)
			assertTrue(#route > 1, "the way to the rest room turns corners")
			assertTrue(goal.x == to.x and goal.z == to.z, "and reaches it")
			local last = route[#route]
			assertTrue(last.x == to.x and last.z == to.z, "the route ends there")
		end
	end
end

testRealRoomsMakeWalkableDungeons()

print("ALL DUNGEON INTEGRATION TESTS PASSED!")
return true
