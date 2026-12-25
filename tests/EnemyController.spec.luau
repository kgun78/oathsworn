--!strict
-- Automated unit tests for EnemyController (aggro chase, 1.5s ground telegraph windup, hit detection, and defeat).

local EnemyController = require("../src/Shared/Core/EnemyController")

local rules: EnemyController.EnemyRules = {
	maxVitality = 500,
	spawnPos = { x = 0, z = -20 },
	aggroRange = 25.0,
	leashRange = 45.0,
	moveSpeed = 10.0,
	attackTriggerRange = 7.0,
	telegraphWindupSeconds = 1.5,
	telegraphRadius = 8.0,
	slamDamage = 50,
	attackCooldownSeconds = 2.0,
	respawnSeconds = 4.0,
}

local function assertTrue(cond: boolean, label: string)
	if not cond then
		error("[FAIL] " .. label)
	end
end

-- Test 1: Enemy stays IDLE when player is outside AggroRange, then CHASES when player enters AggroRange
local enemy = EnemyController.new(rules)
EnemyController.step(enemy, 0.5, { x = 0, z = 20 }, rules) -- 40 studs away > 25 aggroRange
assertTrue(enemy.phase == "IDLE", "Stays IDLE when player is far away")

EnemyController.step(enemy, 1.0, { x = 0, z = 0 }, rules) -- 20 studs away <= 25 aggroRange -> moves 10 studs south
assertTrue(enemy.phase == "CHASE" and math.abs(enemy.pos.z - -10) < 0.01, "Chases player at 10 studs/sec")

-- Test 2: Entering AttackTriggerRange starts committed 1.5s TELEGRAPH slam
local startEvt = EnemyController.step(enemy, 0.1, { x = 0, z = -5 }, rules) -- 5 studs away <= 7.0 trigger range
assertTrue(startEvt.telegraphStarted == true and enemy.phase == "TELEGRAPH", "Starts 1.5s telegraph windup")

-- Advance 0.75s (halfway through 1.5s windup): should NOT impact yet
local midEvt = EnemyController.step(enemy, 0.75, { x = 0, z = -5 }, rules)
assertTrue(
	midEvt.telegraphImpacted == false and math.abs(midEvt.telegraphProgress - 0.5) < 0.05,
	"50% windup progress at 0.75s"
)

-- Advance remaining 0.80s: telegraph finishes and emits impact!
local endEvt = EnemyController.step(enemy, 0.80, { x = 0, z = -5 }, rules)
assertTrue(
	endEvt.telegraphImpacted == true and enemy.phase == "COOLDOWN",
	"Telegraph impacts after 1.5s and enters COOLDOWN"
)

-- Test 3: Hit detection confirms player standing inside circle is hit, while player who dodged outside is safe
assertTrue(EnemyController.isInsideTelegraph(enemy, { x = 0, z = -6 }) == true, "Player inside slam circle gets hit")
assertTrue(EnemyController.isInsideTelegraph(enemy, { x = 25, z = 25 }) == false, "Player who dodged outside is safe")

-- Test 4: Defeating enemy transitions to DEFEATED and respawns after 4.0s
local defeated = EnemyController.applyDamage(enemy, 500, rules)
assertTrue(defeated == true and enemy.phase == "DEFEATED", "Enemy enters DEFEATED state at 0 Vitality")
local respEvt = EnemyController.step(enemy, 4.1, nil, rules)
assertTrue(respEvt.respawned == true and enemy.phase == "IDLE" and enemy.vitality == 500, "Enemy respawns cleanly")

print("ALL ENEMY CONTROLLER TESTS PASSED!")
return true
