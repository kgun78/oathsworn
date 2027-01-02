--!strict
-- Layer 2 unit tests: walking a planned path with the real movement step, in real rooms.

local RoomMapRules = require("../src/Shared/Core/RoomMapRules")
local RoomWalkRules = require("../src/Shared/Core/RoomWalkRules")
local RoomRouteRules = require("../src/Shared/Core/RoomRouteRules")
local MovementController = require("../src/Shared/Core/MovementController")
local SHAPES =
	require("../src/Server/Worlds/Rooms/LayoutRulesMapper").shapes(require("../src/Shared/Data/RoomShapeConfig"))

local SETTINGS = { radius = 1.5, slowCost = 1.67, reach = 1, replan = 4 }
local FRAME = 1 / 30

local function assertTrue(cond: boolean, label: string)
	if not cond then
		error("[FAIL] " .. label)
	end
end

-- Walks a hero from square to square, asserting it never clips a wall or pit on the way.
local function walkBetween(name: string, fromCol: number, fromRow: number, toCol: number, toRow: number)
	local room = (require :: any)("../src/Shared/Data/Rooms/" .. name)
	local grid = (RoomMapRules.load(name, room, SHAPES).data :: any).grid
	local walk = RoomWalkRules.new(grid, 4)
	local start = RoomWalkRules.centre(walk, fromCol, fromRow)
	local goal = RoomWalkRules.centre(walk, toCol, toRow)
	local state = MovementController.new(start, 1, 4, 0.35, 0.85)
	local cfg: MovementController.StepConfig = {
		walkSpeed = 18,
		stopThreshold = 0.35,
		defaultStopThreshold = 0.35,
		enemyStopRangeRatio = 0.85,
		dodgeSpeed = 48,
		dodgeDuration = 0.22,
		cameraLeadDistance = 0,
		cameraLeadSmoothSpeed = 1,
		steer = RoomRouteRules.follower(walk, SETTINGS),
	}
	MovementController.setMoveTarget(state, goal)
	for _ = 1, 600 do
		MovementController.step(state, FRAME, { x = 0, z = 0 }, cfg)
		-- A slightly smaller body than planned allows for the turn taken between frames.
		assertTrue(RoomWalkRules.isClear(walk, state.pos.x, state.pos.z, 1), name .. " clips a wall")
		if state.targetPos == nil then
			break
		end
	end
	local short = math.sqrt((state.pos.x - goal.x) ^ 2 + (state.pos.z - goal.z) ^ 2)
	assertTrue(short < 1, name .. " stops short by " .. short)
end

local function testWalksRoundRoomObstacles()
	walkBetween("AgoraRoom", 18, 2, 18, 33)
	walkBetween("LongHallRoom", 10, 2, 10, 34)
	walkBetween("ColumnCourtRoom", 2, 12, 14, 12)
	walkBetween("MarshRoom", 15, 2, 15, 29)
	walkBetween("BentCorridorRoom", 5, 2, 24, 18)
	walkBetween("LongGalleryRoom", 10, 2, 10, 24)
end

local function testClickOnAWallStopsBesideIt()
	local room = (require :: any)("../src/Shared/Data/Rooms/PillarHallRoom")
	local grid = (RoomMapRules.load("PillarHallRoom", room, SHAPES).data :: any).grid
	local walk = RoomWalkRules.new(grid, 4)
	local from = RoomWalkRules.centre(walk, 2, 10)
	local _, goal = RoomRouteRules.plan(walk, from, RoomWalkRules.centre(walk, 5, 5), SETTINGS)
	assertTrue(RoomWalkRules.isClear(walk, goal.x, goal.z, SETTINGS.radius), "ends in the open")
end

testWalksRoundRoomObstacles()
testClickOnAWallStopsBesideIt()

print("ALL ROOM ROUTE RULES TESTS PASSED!")
return true
