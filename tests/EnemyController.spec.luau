--!strict
-- Unit tests for EnemyController: chase, telegraph windup, hits, attack order and respawn.

local EnemyController = require("../src/Shared/Core/EnemyController")
local TelegraphShapes = require("../src/Shared/Core/TelegraphShapes")
local TelegraphedStrikeBehavior = require("../src/Shared/Core/Behaviors/TelegraphedStrikeBehavior")

local strike = TelegraphedStrikeBehavior.new(TelegraphShapes)

local function assertTrue(cond: boolean, label: string)
	if not cond then
		error("[FAIL] " .. label)
	end
end

local function newRules(): EnemyController.EnemyRules
	return {
		maxVitality = 500,
		spawnPos = { x = 0, z = -20 },
		aggroRange = 25.0,
		leashRange = 45.0,
		moveSpeed = 10.0,
		attackTriggerRange = 7.0,
		respawnSeconds = 4.0,
		attacks = {
			{
				behavior = strike,
				telegraph = {
					id = "c",
					shape = "Circle",
					windupSeconds = 1.5,
					radius = 8,
					forwardOffsetRatio = 0.45,
				},
				damage = 50,
				cooldownSeconds = 2.0,
			},
			{
				behavior = strike,
				telegraph = { id = "l", shape = "Line", windupSeconds = 1.0, length = 12, width = 4 },
				damage = 30,
				cooldownSeconds = 1.0,
			},
		},
	}
end

local function testChaseOnlyInsideAggroRange()
	local rules = newRules()
	local enemy = EnemyController.new(rules)

	EnemyController.step(enemy, 0.5, { x = 0, z = 20 }, rules)
	assertTrue(enemy.phase == "IDLE", "Stays idle when the player is far")

	EnemyController.step(enemy, 1.0, { x = 0, z = 0 }, rules)
	assertTrue(enemy.phase == "CHASE" and math.abs(enemy.pos.z - -10) < 0.01, "Chases at move speed")
end

local function testWindupThenImpact()
	local rules = newRules()
	local enemy = EnemyController.new(rules)
	local target = { x = 0, z = -15 }

	local started = EnemyController.step(enemy, 0.1, target, rules)
	assertTrue(started.telegraphStarted and enemy.phase == "TELEGRAPH", "Starts a windup")
	local half = EnemyController.step(enemy, 0.75, target, rules)
	assertTrue(not half.telegraphImpacted and math.abs(half.telegraphProgress - 0.5) < 0.05, "Halfway")
	local done = EnemyController.step(enemy, 0.8, target, rules)
	assertTrue(done.telegraphImpacted and done.damage == 50, "Impacts with the attack's damage")
	assertTrue(EnemyController.isInsideTelegraph(enemy, target, rules), "Player in the circle is hit")
	assertTrue(not EnemyController.isInsideTelegraph(enemy, { x = 25, z = 25 }, rules), "Outside is safe")
end

local function testAttacksAreUsedInOrder()
	local rules = newRules()
	local enemy = EnemyController.new(rules)
	local target = { x = 0, z = -15 }
	local damages = {}

	for _ = 1, 400 do
		local event = EnemyController.step(enemy, 0.05, target, rules)
		if event.telegraphImpacted then
			table.insert(damages, event.damage)
		end
		if #damages == 3 then
			break
		end
	end

	assertTrue(damages[1] == 50 and damages[2] == 30 and damages[3] == 50, "Attacks repeat in order")
end

local function testDefeatAndRespawn()
	local rules = newRules()
	local enemy = EnemyController.new(rules)

	assertTrue(EnemyController.applyDamage(enemy, 500, rules), "Lethal damage defeats")
	local event = EnemyController.step(enemy, 4.1, nil, rules)
	assertTrue(event.respawned and enemy.phase == "IDLE" and enemy.vitality == 500, "Respawns")
end

testChaseOnlyInsideAggroRange()
testWindupThenImpact()
testAttacksAreUsedInOrder()
testDefeatAndRespawn()

print("ALL ENEMY CONTROLLER TESTS PASSED!")
return true
