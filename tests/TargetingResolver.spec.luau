--!strict
-- Layer 2 (Core) unit tests for TargetingResolver pure state machine.
-- Imports zero Roblox engine globals so `lune run tests/run_all.luau` runs offline.
-- Covers ground clicks, out-of-range chase, in-range immediate attack, one-shot queued
-- auto-attack, despawn/mismatch cleanup, direct-input cancellation, and destroy guards.

local TargetingResolver = require("../src/Shared/Core/TargetingResolver")

local PRIMARY_RANGE = 9.0

local function assertTrue(cond: boolean, label: string)
	if not cond then
		error("[FAIL] " .. label)
	end
end

-- Test 1: Ground click (and invalid enemy descriptor) cancels an existing chase and emits MOVE.
local function testGroundClickResetsChase()
	local state = TargetingResolver.new()
	local chaseOutcome = TargetingResolver.handleWorldClick(
		state,
		{ enemyId = "minotaur", position = { x = 20, z = 0 } },
		{ x = 20, z = 0 },
		{ x = 0, z = 0 },
		PRIMARY_RANGE
	)
	assertTrue(chaseOutcome.resolution.kind == "CHASE" and state.chasedEnemyId == "minotaur", "Sets chase state")

	local groundOutcome = TargetingResolver.handleWorldClick(
		state,
		nil,
		{ x = 5, z = 4 },
		{ x = 0, z = 0 },
		PRIMARY_RANGE
	)
	assertTrue(groundOutcome.resolution.kind == "MOVE", "Ground click emits MOVE resolution")
	assertTrue(
		groundOutcome.resolution.position.x == 5 and groundOutcome.resolution.position.z == 4,
		"Carries destination"
	)
	assertTrue(groundOutcome.resolution.enemyId == nil, "Ground move has no enemyId")
	assertTrue(#groundOutcome.intents == 0, "Ground move emits no server intents")
	assertTrue(groundOutcome.move ~= nil and groundOutcome.move.kind == "GROUND", "Emits GROUND move command")
	assertTrue(state.chasedEnemyId == nil and state.pendingAttackOnArrive == false, "Resets chase guard state")

	local invalidOutcome = TargetingResolver.handleWorldClick(
		state,
		{ enemyId = "", position = { x = 1, z = 1 } },
		{ x = 2, z = 2 },
		{ x = 0, z = 0 },
		PRIMARY_RANGE
	)
	assertTrue(invalidOutcome.resolution.kind == "MOVE", "Empty enemyId falls back to ground move")
end

-- Test 2: Out-of-range enemy click emits TARGET_SELECT only and queues auto-attack on arrival.
local function testEnemyClickOutOfRangeQueuesChase()
	local state = TargetingResolver.new()
	local target = { enemyId = "minotaur", position = { x = 20, z = 0 } }
	local outcome = TargetingResolver.handleWorldClick(
		state,
		target,
		{ x = 20, z = 0 },
		{ x = 0, z = 0 },
		PRIMARY_RANGE
	)

	assertTrue(outcome.resolution.kind == "CHASE", "Out-of-range enemy click resolves to CHASE")
	assertTrue(outcome.resolution.enemyId == "minotaur", "Resolution carries enemy id")
	assertTrue(state.chasedEnemyId == "minotaur" and state.pendingAttackOnArrive == true, "Queues pending attack")
	assertTrue(#outcome.intents == 1, "Only target select intent emitted")
	assertTrue(outcome.intents[1].action == "TARGET_SELECT" and outcome.intents[1].arg == "minotaur", "Selects enemy")
	assertTrue(outcome.move ~= nil and outcome.move.kind == "ENEMY", "Emits ENEMY move command")
	if outcome.move and outcome.move.kind == "ENEMY" then
		assertTrue(outcome.move.attackRange == PRIMARY_RANGE, "Move command forwards attack range")
	end
end

-- Test 3: Enemy click at exact inclusive range boundary attacks immediately and disarms pending queue.
local function testEnemyClickInRangeAttacksImmediately()
	local state = TargetingResolver.new()
	local target = { enemyId = "minotaur", position = { x = PRIMARY_RANGE, z = 0 } }
	local outcome = TargetingResolver.handleWorldClick(state, target, { x = 9, z = 0 }, { x = 0, z = 0 }, PRIMARY_RANGE)

	assertTrue(outcome.resolution.kind == "ATTACK", "Boundary-range enemy click resolves to ATTACK")
	assertTrue(state.pendingAttackOnArrive == false, "Immediate attack does not queue another attack")
	assertTrue(#outcome.intents == 2, "Emits target select and primary attack")
	assertTrue(outcome.intents[1].action == "TARGET_SELECT", "First intent selects enemy")
	assertTrue(outcome.intents[2].action == "PRIMARY_ATTACK" and outcome.intents[2].arg == nil, "Second intent attacks")
end

-- Test 4: Sync chases while far, fires queued attack exactly once on arrival, then reports CHASE.
local function testSyncFiresQueuedAttackOnce()
	local state = { chasedEnemyId = "minotaur", pendingAttackOnArrive = true }
	local farEnemy = { enemyId = "minotaur", position = { x = 15, z = 0 } }
	local chaseOutcome = TargetingResolver.sync(state, true, farEnemy, { x = 0, z = 0 }, PRIMARY_RANGE)
	assertTrue(chaseOutcome.resolution.kind == "CHASE", "Stays CHASE while out of range")
	assertTrue(#chaseOutcome.intents == 0, "No attack fired out of range")
	assertTrue(state.pendingAttackOnArrive == true, "Pending attack remains queued")

	local inRangeEnemy = { enemyId = "minotaur", position = { x = 5, z = 0 } }
	local attackOutcome = TargetingResolver.sync(state, true, inRangeEnemy, { x = 0, z = 0 }, PRIMARY_RANGE)
	assertTrue(attackOutcome.resolution.kind == "ATTACK", "Fires auto-attack once in range")
	assertTrue(
		#attackOutcome.intents == 1 and attackOutcome.intents[1].action == "PRIMARY_ATTACK",
		"Emits attack intent"
	)
	assertTrue(state.pendingAttackOnArrive == false, "Clears pending attack after firing")

	local repeatOutcome = TargetingResolver.sync(state, true, inRangeEnemy, { x = 0, z = 0 }, PRIMARY_RANGE)
	assertTrue(repeatOutcome.resolution.kind == "CHASE", "Subsequent sync does not re-attack")
	assertTrue(#repeatOutcome.intents == 0, "No duplicate attack intent")
end

-- Test 5: Despawned or mismatched enemy clears chase state and requests movement target clear.
local function testSyncClearsStaleEnemy()
	local state = { chasedEnemyId = "minotaur", pendingAttackOnArrive = true }
	local despawnOutcome = TargetingResolver.sync(state, true, nil, { x = 0, z = 0 }, PRIMARY_RANGE)
	assertTrue(despawnOutcome.resolution.kind == "CLEARED", "Despawn resolves to CLEARED")
	assertTrue(despawnOutcome.move ~= nil and despawnOutcome.move.kind == "CLEAR", "Emits CLEAR move command")
	assertTrue(state.chasedEnemyId == nil and state.pendingAttackOnArrive == false, "Resets targeting after despawn")

	local mismatchState = { chasedEnemyId = "minotaur", pendingAttackOnArrive = true }
	local wrongEnemy = { enemyId = "harpy", position = { x = 2, z = 0 } }
	local mismatchOutcome = TargetingResolver.sync(mismatchState, true, wrongEnemy, { x = 0, z = 0 }, PRIMARY_RANGE)
	assertTrue(mismatchOutcome.resolution.kind == "CLEARED", "Mismatched enemy id resolves to CLEARED")
	assertTrue(mismatchState.chasedEnemyId == nil, "Mismatch resets stale chase id")
end

-- Test 6: Direct input cancels chase once (CLEARED) then reports NONE on later frames.
local function testSyncDirectInputCancelsChase()
	local state = { chasedEnemyId = "minotaur", pendingAttackOnArrive = true }
	local cancelOutcome = TargetingResolver.sync(state, false, nil, { x = 0, z = 0 }, PRIMARY_RANGE)
	assertTrue(cancelOutcome.resolution.kind == "CLEARED", "Cancel after chase reports CLEARED transition")
	assertTrue(cancelOutcome.move == nil and #cancelOutcome.intents == 0, "Cancel needs no move command or intent")
	assertTrue(state.chasedEnemyId == nil and state.pendingAttackOnArrive == false, "Cancels targeting state")

	local idleOutcome = TargetingResolver.sync(state, false, nil, { x = 0, z = 0 }, PRIMARY_RANGE)
	assertTrue(idleOutcome.resolution.kind == "NONE", "Idle sync after reset reports NONE")
end

-- Test 7: Destroy reports whether a chase was active and clears all state idempotently.
local function testDestroyReportsActiveChase()
	local state = { chasedEnemyId = "minotaur", pendingAttackOnArrive = true }
	assertTrue(TargetingResolver.destroy(state) == true, "Destroy reports active chase")
	assertTrue(state.chasedEnemyId == nil and state.pendingAttackOnArrive == false, "Destroy clears state")
	assertTrue(TargetingResolver.destroy(state) == false, "Second destroy reports no active chase")
end

testGroundClickResetsChase()
testEnemyClickOutOfRangeQueuesChase()
testEnemyClickInRangeAttacksImmediately()
testSyncFiresQueuedAttackOnce()
testSyncClearsStaleEnemy()
testSyncDirectInputCancelsChase()
testDestroyReportsActiveChase()

print("ALL TARGETING RESOLVER TESTS PASSED!")
return true
