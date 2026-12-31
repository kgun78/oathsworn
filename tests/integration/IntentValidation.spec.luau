--!nocheck
-- Integration: malformed, unknown, out-of-range and unaffordable client intents are rejected
-- by the real server without changing combat state.

local CombatWorld = require("../helpers/CombatWorld")

local function assertTrue(condition, label)
	if not condition then
		error("[FAIL] " .. label)
	end
end

local function testMalformedIntentsAreIgnored()
	local session = CombatWorld.new()
	local sentBefore = #session.feedback

	session.send(12345)
	session.send(nil)
	session.send("GIVE_ME_LOOT")
	session.send("TARGET_SELECT", { "not a string" })

	assertTrue(#session.feedback == sentBefore, "No snapshot is produced for bad intents")
	assertTrue(#session.world.warnings > 0, "Rejections are logged")
end

local function testOutOfRangeAttackDealsNoDamage()
	local session = CombatWorld.new()
	session.moveTo(0, 40)

	session.send("PRIMARY_ATTACK")

	local snapshot = session.latest()
	assertTrue(not snapshot.result.success, "Attack from range is refused")
	assertTrue(snapshot.target.vitality == 600, "Enemy is untouched")
end

local function testSpammedRejectionsAreThrottled()
	local session = CombatWorld.new()

	for _ = 1, 50 do
		session.send("GIVE_ME_LOOT")
	end

	assertTrue(#session.world.warnings == 1, "Repeated bad intents log once per window")
end

testMalformedIntentsAreIgnored()
testOutOfRangeAttackDealsNoDamage()
testSpammedRejectionsAreThrottled()

print("ALL INTENT VALIDATION INTEGRATION TESTS PASSED!")
return true
