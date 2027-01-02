--!strict
-- Layer 2 unit tests: turning and mirroring move doorways and marks, and every real
-- room stays valid.

local RoomTurnShapes = require("../src/Shared/Core/RoomTurnShapes")
local RoomShapeRules = require("../src/Shared/Core/RoomShapeRules")
local RoomPathRules = require("../src/Shared/Core/RoomPathRules")
local SHAPES =
	require("../src/Server/Worlds/Rooms/LayoutRulesMapper").shapes(require("../src/Shared/Data/RoomShapeConfig"))
local Fixtures = require("./helpers/DungeonFixtures")

local function assertTrue(cond: boolean, label: string)
	if not cond then
		error("[FAIL] " .. label)
	end
end

local function testQuarterTurnMovesThingsClockwise()
	local start = Fixtures.library()[1].room
	local turned = RoomTurnShapes.turn(start, 1)
	assertTrue(turned.doorways[1].outX == 1, "the north door now faces east")
	local hero = turned.grid.marks.hero[1]
	assertTrue(hero.col == 16 and hero.row == 5, "the hero start turns with it")
	local back = RoomTurnShapes.turn(turned, 3)
	assertTrue(back.grid.marks.hero[1].col == 5 and back.doorways[1].outZ == -1, "and back")
end

local function testEveryRoomStaysValid()
	for _, item in ipairs(Fixtures.library()) do
		for way = 0, 7 do
			local turns, mirrored = way % 4, way >= 4
			local room = RoomTurnShapes.turn(item.room, turns, mirrored)
			local problem = RoomShapeRules.problem(room.grid, item.shape, SHAPES) or RoomPathRules.problem(room.grid)
			assertTrue(problem == nil, item.name .. " way " .. way .. ": " .. tostring(problem))
			assertTrue(#room.doorways == #item.room.doorways, item.name .. " keeps its doorways")
		end
	end
end

local function testMirrorSwapsLeftAndRight()
	local start = Fixtures.library()[1].room
	local flipped = RoomTurnShapes.turn(start, 0, true)
	local hero = flipped.grid.marks.hero[1]
	assertTrue(hero.col == 16 and hero.row == 5, "the hero start changes sides")
	assertTrue(flipped.doorways[1].outZ == -1, "the north door stays north")
	assertTrue(RoomTurnShapes.turn(flipped, 0, true).grid.marks.hero[1].col == 5, "and back")
end

testQuarterTurnMovesThingsClockwise()
testMirrorSwapsLeftAndRight()
testEveryRoomStaysValid()

print("ALL ROOM TURN TESTS PASSED!")
return true
