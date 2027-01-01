--!nocheck
-- Integration: a player's device notices the built room and gets its slow ground and paths.

local RobloxMock = require("../helpers/RobloxMock")

local function assertTrue(condition, label)
	if not condition then
		error("[FAIL] " .. label)
	end
end

local function testFollowsTheBuiltRoom()
	local world = RobloxMock.new(".")
	local loader = world.load("Server/Worlds/Rooms/RoomLoader")
	local view = world.load("Server/Worlds/Rooms/RoomView")
	local walkRules = world.load("Shared/Core/RoomWalkRules")
	local adapter = world.load("Client/Movement/RoomWalkAdapter").new()
	local state = { pos = { x = 0, z = 0 }, targetPos = nil, isChasingEnemy = false }
	local cfg = {}

	assertTrue(adapter:apply(state, cfg, 18) == 18 and cfg.steer == nil, "no room: straight and full speed")

	local room = loader.load("MarshRoom").data
	view.build(room)
	-- Column 6, row 9 of the marsh is mud.
	state.pos = walkRules.centre(walkRules.new(room.grid, 4), 6, 9)
	state.targetPos = { x = 1, z = 1 }
	assertTrue(adapter:apply(state, cfg, 18) < 18, "mud slows")
	assertTrue(cfg.steer ~= nil and state.targetPos == nil, "paths are on and the old walk is dropped")

	view.clear()
	assertTrue(adapter:apply(state, cfg, 18) == 18 and cfg.steer == nil, "room removed")
end

testFollowsTheBuiltRoom()

print("ALL ROOM WALK INTEGRATION TESTS PASSED!")
return true
