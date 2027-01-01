--!strict
-- Layer 2 (Core) unit tests for EncounterState pure state store.
-- Imports zero Roblox engine globals so `lune run tests/run_all.luau` runs offline.
-- Covers session add/remove, spawn-reset fallback maxima, enemy registration phase fallback,
-- target selection guards for missing/defeated enemies, and nearest-living-enemy lookup.

local EncounterState = require("../src/Shared/Core/EncounterState")

local RULES = { maxVitality = 200, maxRallyCharges = 2 }
local ENEMY_RULES = { maxVitality = 500 }

local function assertTrue(cond: boolean, label: string)
	if not cond then
		error("[FAIL] " .. label)
	end
end

local function testClearEnemies()
	local state = EncounterState.new()
	EncounterState.registerEnemy(state, "a", "A", ENEMY_RULES, nil, { phase = "IDLE" })
	EncounterState.selectTarget(state, "player-1", "a")
	EncounterState.clearEnemies(state)
	assertTrue(next(state.enemies) == nil and next(state.lastPhases) == nil, "enemies are gone")
	assertTrue(next(state.playerTargets) == nil, "targets are gone")
end
testClearEnemies()

-- Test 1: Constructor returns isolated empty encounter tables.
local function testNewCreatesEmptyTables()
	local state = EncounterState.new()
	assertTrue(next(state.playerStates) == nil, "playerStates starts empty")
	assertTrue(next(state.playerTargets) == nil, "playerTargets starts empty")
	assertTrue(next(state.enemies) == nil, "enemies starts empty")
	assertTrue(next(state.lastPhases) == nil, "lastPhases starts empty")
end

-- Test 2: Add/remove player session stores the same combat state and clears target ids.
local function testAddAndRemovePlayer()
	local state = EncounterState.new()
	local playerState = { vitality = 50, maxVitality = 200, rallyCharges = 1, maxRallyCharges = 2 }
	state.playerTargets["player-1"] = "stale"
	local returned = EncounterState.addPlayer(state, "player-1", playerState)
	assertTrue(returned == playerState, "addPlayer returns stored combat state")
	assertTrue(state.playerStates["player-1"] == playerState, "Stores player state by key")
	assertTrue(state.playerTargets["player-1"] == nil, "Clears stale target on add")

	state.playerTargets["player-1"] = "minotaur"
	EncounterState.removePlayer(state, "player-1")
	assertTrue(state.playerStates["player-1"] == nil, "removePlayer clears state")
	assertTrue(state.playerTargets["player-1"] == nil, "removePlayer clears target")
end

-- Test 3: Spawn reset creates missing sessions via factory and applies rule fallbacks.
local function testSpawnResetCreatesWithFallbacks()
	local state = EncounterState.new()
	local factoryCalls = 0
	local reset = EncounterState.resetPlayerOnSpawn(state, "player-new", RULES, function(rules)
		factoryCalls += 1
		assertTrue(rules.maxVitality == 200, "Factory receives combat rules")
		return { vitality = 1, rallyCharges = 0, rallyCooldownRemaining = 2.5 }
	end)
	assertTrue(factoryCalls == 1, "Factory invoked once for missing session")
	assertTrue(reset.vitality == 200 and reset.rallyCharges == 2, "Missing maxima fall back to rules")
	assertTrue(reset.rallyCooldownRemaining == 0, "Rally cooldown resets on spawn")
	assertTrue(state.playerStates["player-new"] == reset, "Reset session stored in encounter")
end

-- Test 4: Spawn reset reuses existing sessions and preserves persisted maxima when present.
local function testSpawnResetReusesExistingState()
	local state = EncounterState.new()
	local existing = {
		vitality = 10,
		maxVitality = 150,
		rallyCharges = 0,
		maxRallyCharges = 3,
		rallyCooldownRemaining = 1.5,
	}
	EncounterState.addPlayer(state, "player-old", existing)
	state.playerTargets["player-old"] = "minotaur"
	local factoryCalls = 0
	local reset = EncounterState.resetPlayerOnSpawn(state, "player-old", RULES, function()
		factoryCalls += 1
		return {}
	end)
	assertTrue(factoryCalls == 0, "Existing session skips factory creation")
	assertTrue(reset == existing, "Reuses existing combat state table")
	assertTrue(reset.vitality == 150 and reset.rallyCharges == 3, "Uses persisted maxima when present")
	assertTrue(reset.rallyCooldownRemaining == 0, "Clears cooldown on reused state")
	assertTrue(state.playerTargets["player-old"] == nil, "Clears target on spawn reset")

	local legacy =
		{ vitality = 5, maxVitality = nil, rallyCharges = 0, maxRallyCharges = nil, rallyCooldownRemaining = 1 }
	local legacyState = EncounterState.new()
	EncounterState.addPlayer(legacyState, "legacy", legacy)
	EncounterState.resetPlayerOnSpawn(legacyState, "legacy", RULES, function()
		error("Factory must not run for existing legacy state")
	end)
	assertTrue(legacy.vitality == 200 and legacy.rallyCharges == 2, "Legacy state falls back to rules maxima")
end

-- Test 5: Enemy registration stores entry and seeds lastPhases with safe fallback.
local function testRegisterEnemyPhaseFallback()
	local state = EncounterState.new()
	local enemyWithoutPhase = { pos = { x = 0, z = 0 }, phase = nil }
	local entry =
		EncounterState.registerEnemy(state, "minotaur", "Temple Minotaur", ENEMY_RULES, "rig-a", enemyWithoutPhase)
	assertTrue(entry.id == "minotaur" and entry.name == "Temple Minotaur", "Entry stores id and name")
	assertTrue(entry.state == enemyWithoutPhase and entry.rig == "rig-a", "Entry stores state and rig")
	assertTrue(state.enemies["minotaur"] == entry, "Enemy indexed by id")
	assertTrue(state.lastPhases["minotaur"] == "IDLE", "Missing phase falls back to IDLE")

	local phased = { pos = { x = 5, z = 0 }, phase = "CHASE" }
	EncounterState.registerEnemy(state, "harpy", "Harpy", ENEMY_RULES, "rig-b", phased)
	assertTrue(state.lastPhases["harpy"] == "CHASE", "Existing phase seeds lastPhases")
end

-- Test 6: Target selection and active-target lookup guard missing and defeated enemies.
local function testTargetSelectionGuards()
	local state = EncounterState.new()
	EncounterState.registerEnemy(state, "living", "Living", ENEMY_RULES, "rig", { phase = "CHASE" })
	EncounterState.registerEnemy(state, "dead", "Dead", ENEMY_RULES, "rig", { phase = "DEFEATED" })

	assertTrue(EncounterState.selectTarget(state, "p1", "missing") == false, "Unknown enemy cannot be selected")
	assertTrue(
		EncounterState.selectTarget(state, "p1", "dead") == false and state.playerTargets["p1"] == nil,
		"Defeated enemy cannot be selected"
	)
	assertTrue(EncounterState.selectTarget(state, "p1", "living") == true, "Living enemy selection succeeds")
	assertTrue(state.playerTargets["p1"] == "living", "Selection stored by enemy id")
	assertTrue(EncounterState.getActiveTarget(state, "p1").id == "living", "Active target resolves living enemy")

	state.enemies["living"].state.phase = "DEFEATED"
	assertTrue(EncounterState.getActiveTarget(state, "p1") == nil, "Defeated active target resolves to nil")
	assertTrue(state.playerTargets["p1"] == nil, "Defeated active target clears selection")

	state.playerTargets["p1"] = "ghost"
	assertTrue(EncounterState.getActiveTarget(state, "p1") == nil, "Missing active target resolves to nil")
	assertTrue(state.playerTargets["p1"] == nil, "Missing active target clears selection")

	state.playerTargets["p1"] = "living"
	EncounterState.clearTarget(state, "p1")
	assertTrue(state.playerTargets["p1"] == nil, "clearTarget removes selection")
end

-- Test 7: Nearest living enemy lookup ignores defeated entries and handles empty/defeated sets.
local function testFindNearestLivingEnemy()
	local state = EncounterState.new()
	EncounterState.registerEnemy(state, "far", "Far", ENEMY_RULES, "rig", {
		phase = "IDLE",
		pos = { x = 0, z = 10 },
	})
	EncounterState.registerEnemy(state, "near", "Near", ENEMY_RULES, "rig", {
		phase = "IDLE",
		pos = { x = 0, z = 1 },
	})
	EncounterState.registerEnemy(state, "dead", "Dead", ENEMY_RULES, "rig", {
		phase = "DEFEATED",
		pos = { x = 0, z = 0 },
	})

	local nearest = EncounterState.findNearestLivingEnemy(state, { x = 0, z = 0 })
	assertTrue(nearest ~= nil and nearest.id == "near", "Picks closest living enemy")
	state.enemies["near"].state.phase = "DEFEATED"
	local second = EncounterState.findNearestLivingEnemy(state, { x = 0, z = 0 })
	assertTrue(second ~= nil and second.id == "far", "Skips newly defeated enemy")
	state.enemies["far"].state.phase = "DEFEATED"
	assertTrue(
		EncounterState.findNearestLivingEnemy(state, { x = 0, z = 0 }) == nil,
		"Returns nil with no living enemies"
	)
end

testNewCreatesEmptyTables()
testAddAndRemovePlayer()
testSpawnResetCreatesWithFallbacks()
testSpawnResetReusesExistingState()
testRegisterEnemyPhaseFallback()
testTargetSelectionGuards()
testFindNearestLivingEnemy()

print("ALL ENCOUNTER STATE TESTS PASSED!")
return true
