--!strict
-- Unit tests for EnemyRegistry: valid content is indexed; broken content is named.

local EnemyRegistry = require("../src/Shared/Core/EnemyRegistry")

local CONTEXT: EnemyRegistry.Context = {
	hasShape = function(shape)
		return shape == "Circle"
	end,
	hasBehavior = function(id)
		return id == "Strike"
	end,
	hasName = function(id)
		return id == "Grunt"
	end,
}

local function assertTrue(cond: boolean, label: string)
	if not cond then
		error("[FAIL] " .. label)
	end
end

local function newTelegraph(): any
	return { Id = "Slam", Shape = "Circle", Radius = 5, ForwardOffsetRatio = 0, WindupSeconds = 1 }
end

local function newEnemy(): any
	return {
		Id = "Grunt",
		MaxVitality = 10,
		AggroRange = 10,
		LeashRange = 20,
		MoveSpeed = 5,
		AttackTriggerRange = 3,
		RespawnSeconds = 1,
		Visual = {},
		Attacks = { { Behavior = "Strike", Telegraph = "Slam", Damage = 1, CooldownSeconds = 1 } },
	}
end

-- Builds with one enemy after `mutate` and expects failure mentioning `expected`.
local function expectProblem(expected: string, mutate: (any) -> ())
	local enemy = newEnemy()
	mutate(enemy)
	local result = EnemyRegistry.build({ enemy }, { newTelegraph() }, CONTEXT)
	assertTrue(not result.ok, "Rejects " .. expected)
	assertTrue(string.find(result.message or "", expected, 1, true) ~= nil, "Names " .. expected)
end

local function testValidContentIsIndexed()
	local result = EnemyRegistry.build({ newEnemy() }, { newTelegraph() }, CONTEXT)

	local library = result.data
	assertTrue(result.ok and library ~= nil and library.enemies.Grunt ~= nil, "Indexed by id")
end

local function testBrokenContentIsRejected()
	expectProblem("MoveSpeed", function(enemy)
		enemy.MoveSpeed = nil
	end)
	expectProblem("unknown telegraph", function(enemy)
		enemy.Attacks[1].Telegraph = "Missing"
	end)
	expectProblem("unknown behavior", function(enemy)
		enemy.Attacks[1].Behavior = "Missing"
	end)
	expectProblem("at least one attack", function(enemy)
		enemy.Attacks = {}
	end)
	expectProblem("display name", function(enemy)
		enemy.Id = "Nameless"
	end)
end

local function testDuplicateIdIsRejected()
	local result = EnemyRegistry.build({ newEnemy(), newEnemy() }, { newTelegraph() }, CONTEXT)

	assertTrue(not result.ok, "Duplicate enemy ids are refused")
end

testValidContentIsIndexed()
testBrokenContentIsRejected()
testDuplicateIdIsRejected()

print("ALL ENEMY REGISTRY TESTS PASSED!")
return true
