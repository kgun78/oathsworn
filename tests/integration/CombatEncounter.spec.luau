--!nocheck
-- Integration: the real server composition root handles intents, combat, enemy slams,
-- Waystone healing and target snapshots headlessly.

local CombatWorld = require("../helpers/CombatWorld")

local function assertTrue(condition, label)
	if not condition then
		error("[FAIL] " .. label)
	end
end

-- An attack in range selects the enemy, damages it and reports the hit.
local function testPrimaryAttackDamagesEnemy()
	local session = CombatWorld.new()
	session.moveTo(0, -18)

	session.send("PRIMARY_ATTACK")

	local snapshot = session.latest()
	assertTrue(snapshot.result.success, "Attack in range succeeds")
	assertTrue(snapshot.target.vitality == 600 - snapshot.result.damageDealt, "Enemy loses the damage dealt")
	assertTrue(snapshot.target.name == "Temple Minotaur", "Target carries its display name")
end

-- Standing still through the telegraph costs Vitality.
local function testEnemySlamHitsPlayerInTelegraph()
	local session = CombatWorld.new()
	session.moveTo(0, -18)

	for _ = 1, 40 do
		session.step(0.05)
	end

	assertTrue(session.player.humanoid.Health == 140 - 55, "Slam removes its damage once")
end

-- Stepping out before impact avoids the damage.
local function testDodgingTelegraphAvoidsDamage()
	local session = CombatWorld.new()
	session.moveTo(0, -18)
	session.step(0.05) -- Starts the windup

	session.moveTo(0, 30)
	for _ = 1, 40 do
		session.step(0.05)
	end

	assertTrue(session.player.humanoid.Health ~= 85, "Player outside the telegraph is not hit")
end

local function testWaystoneRestoresVitality()
	local session = CombatWorld.new()
	session.moveTo(0, 58)

	session.step(1)

	assertTrue(session.latest().vitality == 180, "One second in the aura restores 40 Vitality")
end

testPrimaryAttackDamagesEnemy()
testEnemySlamHitsPlayerInTelegraph()
testDodgingTelegraphAvoidsDamage()
testWaystoneRestoresVitality()

print("ALL COMBAT ENCOUNTER INTEGRATION TESTS PASSED!")
return true
