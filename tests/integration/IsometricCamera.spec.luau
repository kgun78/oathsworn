--!nocheck
-- Integration: the camera eases while following, but snaps straight to the hero on (re)spawn.

local RobloxMock = require("../helpers/RobloxMock")

local function assertTrue(condition, label)
	if not condition then
		error("[FAIL] " .. label)
	end
end

local function newCameraRig()
	local world = RobloxMock.new(".")
	local camera = world.newInstance("Camera")
	camera.Name = "CurrentCamera"
	camera.Parent = world.services.Workspace
	local rig = world.load("Client/Movement/IsometricCamera").new()
	return world, camera, rig
end

-- Returns the camera X after one frame with the hero at `x`.
local function follow(world, camera, rig, x)
	rig:update(1 / 60, world.types.Vector3.new(x, 3, 0), { x = 0, z = 0 })
	return camera.CFrame.X
end

local function testFollowingEases()
	local world, camera, rig = newCameraRig()
	local start = follow(world, camera, rig, 0)

	local moved = follow(world, camera, rig, 100) - start

	assertTrue(moved > 0 and moved < 100, "Camera trails a moving hero")
end

local function testRespawnSnaps()
	local world, camera, rig = newCameraRig()
	local start = follow(world, camera, rig, 0)

	rig:resetFocus()
	local moved = follow(world, camera, rig, 100) - start

	assertTrue(math.abs(moved - 100) < 1e-6, "First frame after spawn is already on target")
end

testFollowingEases()
testRespawnSnaps()

print("ALL ISOMETRIC CAMERA INTEGRATION TESTS PASSED!")
return true
