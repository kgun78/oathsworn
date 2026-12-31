--!nocheck
-- Integration: both client composition roots boot, render a snapshot and clean up.

local RobloxMock = require("../helpers/RobloxMock")

local function assertTrue(condition, label)
	if not condition then
		error("[FAIL] " .. label)
	end
end

local function newClientWorld()
	local world = RobloxMock.new(".")
	local remotes = world.newInstance("Folder")
	remotes.Name = "Remotes"
	remotes.Parent = world.services.ReplicatedStorage
	for _, name in { "CombatIntent", "CombatFeedback" } do
		local remote = world.newInstance("RemoteEvent")
		remote.Name = name
		remote.Parent = remotes
	end
	local player = world.newInstance("Player")
	local gui = world.newInstance("PlayerGui")
	gui.Name = "PlayerGui"
	gui.Parent = player
	player.Character = world.newInstance("Model")
	local root = world.newInstance("Part")
	root.Name = "HumanoidRootPart"
	root.Position = world.types.Vector3.new(0, 3, 0)
	root.Parent = player.Character
	local humanoid = world.newInstance("Humanoid")
	humanoid.Health = 100
	humanoid.Parent = player.Character
	world.services.Players.LocalPlayer = player
	return world, gui, remotes
end

local function testHudRendersSnapshotAndPopups()
	local world, gui, remotes = newClientWorld()
	world.load("Client/CombatHud")
	local result = { success = true, action = "CAST_Q", damageDealt = 120, healingDone = 0 }

	remotes:FindFirstChild("CombatFeedback").OnClientEvent:Fire({
		vitality = 90,
		maxVitality = 200,
		fervor = 40,
		maxFervor = 100,
		rallyCharges = 1,
		maxRallyCharges = 2,
		incomingDamage = 10,
		result = result,
		dummyWorldPos = world.types.Vector3.new(0, 3, -10),
	})

	assertTrue(gui:FindFirstChild("OathswornCombatHud") ~= nil, "HUD is mounted")
	assertTrue(#world.delayed == 2, "Damage taken and damage dealt each spawn a popup")
end

local function testMovementRootStartsIndicators()
	local world = newClientWorld()

	world.load("Client/IsometricMovement")
	for _, job in world.delayed do
		job[1](table.unpack(job, 2, job.n))
	end

	local workspace = world.services.Workspace
	assertTrue(workspace:FindFirstChild("ClickMoveIndicator") ~= nil, "Move marker exists")
	assertTrue(workspace:FindFirstChild("EnemyChaseIndicator") ~= nil, "Chase cue exists")
end

testHudRendersSnapshotAndPopups()
testMovementRootStartsIndicators()

print("ALL CLIENT BOOT INTEGRATION TESTS PASSED!")
return true
