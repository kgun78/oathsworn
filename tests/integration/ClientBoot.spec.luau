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
	root.CFrame = world.types.CFrame.new(0, 3, 0)
	root.Parent = player.Character
	local humanoid = world.newInstance("Humanoid")
	humanoid.Health = 100
	humanoid.Move = function() end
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

local function testBubblesFollowSnapshotAndDodge()
	local world, gui, remotes = newClientWorld()
	world.load("Client/CombatHud")
	local hud = gui:FindFirstChild("OathswornCombatHud")
	local arc = hud:FindFirstChild("BottomRightThumbArc")
	local attack = arc:FindFirstChild("Btn_PRIMARY")
	local outline = attack:FindFirstChildOfClass("UIStroke")
	local function tick()
		world.services.RunService.RenderStepped:Fire(1)
	end
	-- The surface of a partial fill is the second keypoint of its gradient.
	local function level(name)
		local fill = arc:FindFirstChild(name):FindFirstChild("Fill")
		local keys = fill:FindFirstChild("UIGradient").Transparency.Keypoints
		if #keys == 2 then
			return if keys[1].Value == 0 then 1 else 0
		end
		return keys[2].Time
	end
	local function send(fervor, charges)
		remotes:FindFirstChild("CombatFeedback").OnClientEvent:Fire({
			vitality = 90,
			maxVitality = 200,
			fervor = fervor,
			maxFervor = 100,
			rallyCharges = charges,
			maxRallyCharges = 2,
			incomingDamage = 0,
		})
		tick()
	end

	local coreGui = world.services.StarterGui.CoreGui
	assertTrue(coreGui["CoreGuiType.Health"] == false, "Built-in health bar is hidden")
	assertTrue(hud:FindFirstChild("BottomCenterResourceBar") == nil, "Fervor bar is gone")
	assertTrue(arc:FindFirstChild("Btn_SURGE") == nil, "Surge button is gone")
	assertTrue(attack:FindFirstChild("Label").Text ~= "", "Label sits above the fill")
	send(20, 1)
	local idleWidth = outline.Thickness
	assertTrue(level("Btn_PRIMARY") == 0.2 and level("Btn_RALLY") == 0.5, "Fills follow the server")
	send(80, 0)
	assertTrue(outline.Thickness > idleWidth and outline.Color.B == 225, "Ready outline is blue and thicker")
	assertTrue(level("Btn_RALLY") == 0, "No charges is empty")
	send(20, 2)
	assertTrue(outline.Thickness == idleWidth, "Outline reverts")

	world.load("Client/Movement/DodgeStatusBridge").publish({ charges = 1, maxCharges = 2, rechargeRatio = 0 })
	tick()
	assertTrue(level("Btn_DODGE") == 0.5, "Dodge drains")
end

local function testHeroFrameStaysClearOfTheArc()
	local world, gui = newClientWorld()
	world.load("Client/CombatHud")
	local hud = gui:FindFirstChild("OathswornCombatHud")
	local hero = hud:FindFirstChild("BottomCenterHeroFrame")
	local function resize(width)
		hud.AbsoluteSize = world.types.Vector2.new(width, 400)
		hud:GetPropertyChangedSignal("AbsoluteSize"):Fire()
	end

	resize(1280)
	assertTrue(hero.Position.X.Scale == 0.5 and hero.Position.X.Offset == 0, "Centered on a wide screen")
	resize(390)
	assertTrue(hero.Position.Y.Offset < -150, "Lifted above the arc on a narrow screen")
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

	-- One frame of movement shares the dodge state the HUD draws.
	world.services.RunService.RenderStepped:Fire(1 / 60)
	local status = world.load("Client/Movement/DodgeStatusBridge").read()
	assertTrue(status ~= nil and status.charges == status.maxCharges, "Dodge status is published")
end

local function testAttackTapsAndHoldsForSurge()
	local world, gui, remotes = newClientWorld()
	world.load("Client/CombatHud")
	local arc = gui:FindFirstChild("OathswornCombatHud"):FindFirstChild("BottomRightThumbArc")
	local attack = arc:FindFirstChild("Btn_PRIMARY")
	local label = attack:FindFirstChild("Label")
	local sent = remotes:FindFirstChild("CombatIntent").Sent
	local input = world.services.UserInputService
	local finger = { UserInputType = world.types.Enum.UserInputType.Touch }
	local otherFinger = { UserInputType = world.types.Enum.UserInputType.Touch }
	local function tick(dt)
		world.services.RunService.RenderStepped:Fire(dt)
	end

	attack.InputBegan:Fire(finger)
	assertTrue(#sent == 1 and sent[1][1] == "PRIMARY_ATTACK", "A press attacks at once")
	input.InputEnded:Fire(finger)
	tick(1)
	assertTrue(#sent == 1, "A tap never casts Surge")

	attack.InputBegan:Fire(finger)
	input.InputEnded:Fire(otherFinger)
	tick(1)
	tick(1)
	assertTrue(#sent == 3 and sent[3][1] == "CAST_Q", "Holding casts Surge once, despite other fingers")

	attack.InputBegan:Fire({ UserInputType = world.types.Enum.UserInputType.MouseButton2 })
	assertTrue(#sent == 3, "Right-click is left to the movement input")

	local function sendFervor(fervor)
		remotes:FindFirstChild("CombatFeedback").OnClientEvent:Fire({
			vitality = 90,
			maxVitality = 200,
			fervor = fervor,
			maxFervor = 100,
			rallyCharges = 1,
			maxRallyCharges = 2,
			incomingDamage = 0,
		})
	end
	sendFervor(20)
	assertTrue(string.find(label.Text, "HOLD") == nil, "No hint without enough Fervor")
	sendFervor(80)
	assertTrue(string.find(label.Text, "HOLD") ~= nil, "Hint shows when affordable")
end

-- Choosing a key in the Keys panel moves the action to it and relabels its button.
local function testKeysCanBeRebound()
	local world, gui, remotes = newClientWorld()
	local input = world.services.UserInputService
	input.KeyboardEnabled = true
	world.load("Client/CombatHud")
	local hud = gui:FindFirstChild("OathswornCombatHud")
	local panel = hud:FindFirstChild("KeyBindings")
	local rally = hud:FindFirstChild("BottomRightThumbArc"):FindFirstChild("Btn_RALLY")
	local sent = remotes:FindFirstChild("CombatIntent").Sent
	local function key(name)
		return { KeyCode = world.types.Enum.KeyCode[name], UserInputType = world.types.Enum.UserInputType.Keyboard }
	end

	-- Which keys are physically down; releases are only ever seen by asking.
	local down = {}
	input.IsKeyDown = function(_, code)
		return down[code] == true
	end
	local function frame()
		world.services.RunService.Heartbeat:Fire(0.1)
	end

	panel:FindFirstChild("Key_Rally").Activated:Fire()
	input.InputBegan:Fire(key("T"))
	assertTrue(#sent == 0, "Choosing a key casts nothing")
	frame()
	assertTrue(string.find(rally:FindFirstChild("Label").Text, "[T]", 1, true) ~= nil, "Button shows the new key")

	input.InputBegan:Fire(key("G"))
	assertTrue(#sent == 0, "The old key does nothing")
	input.InputBegan:Fire(key("T"))
	assertTrue(#sent == 1 and sent[1][1] == "RALLY", "The new key rallies")

	-- A second row clicked while the first key is still held keeps waiting after the release.
	panel:FindFirstChild("Key_Rally").Activated:Fire()
	down[world.types.Enum.KeyCode.Y] = true
	input.InputBegan:Fire(key("Y"))
	panel:FindFirstChild("Key_Surge").Activated:Fire()
	down[world.types.Enum.KeyCode.Y] = nil
	frame()
	input.InputBegan:Fire(key("H"))
	assertTrue(#sent == 1, "Choosing the second key casts nothing")
	frame()
	input.InputBegan:Fire(key("H"))
	assertTrue(#sent == 2 and sent[2][1] == "CAST_Q", "The second key works")
end

testHudRendersSnapshotAndPopups()
testKeysCanBeRebound()
testAttackTapsAndHoldsForSurge()
testBubblesFollowSnapshotAndDodge()
testHeroFrameStaysClearOfTheArc()
testMovementRootStartsIndicators()

print("ALL CLIENT BOOT INTEGRATION TESTS PASSED!")
return true
