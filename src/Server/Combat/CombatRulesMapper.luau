--!strict
-- Layer 3 (Server Adapter - Single Responsibility):
-- Maps Layer 1 PascalCase configuration tables (CombatConfig, EnemyConfig)
-- into Layer 2 camelCase rule contracts (CombatRules, EnemyRules).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local CombatConfig = require(Shared.Data.CombatConfig)
local EnemyConfig = require(Shared.Data.EnemyConfig)
local CombatController = require(Shared.Core.CombatController)
local EnemyController = require(Shared.Core.EnemyController)

local CombatRulesMapper = {}

-- Maps global CombatConfig constants into a typed CombatRules contract.
function CombatRulesMapper.getCombatRules(): CombatController.CombatRules
	return {
		maxVitality = CombatConfig.MaxVitality,
		startingVitality = CombatConfig.StartingVitality,
		maxFervor = CombatConfig.MaxFervor,
		startingFervor = CombatConfig.StartingFervor,
		maxRallyCharges = CombatConfig.MaxRallyCharges,
		rallyHealPercent = CombatConfig.RallyHealPercent,
		rallyCooldownSeconds = CombatConfig.RallyCooldownSeconds,
		rallyDamageRechargeGoal = CombatConfig.RallyDamageRechargeGoal,
		primaryRange = CombatConfig.PrimaryRange,
		primaryAttackCooldown = CombatConfig.PrimaryAttackCooldown,
		comboResetWindow = CombatConfig.ComboResetWindow,
		comboStepDamage = CombatConfig.ComboStepDamage,
		comboStepFervorGain = CombatConfig.ComboStepFervorGain,
		staticSurgeFervorCost = CombatConfig.StaticSurgeFervorCost,
		staticSurgeCooldown = CombatConfig.StaticSurgeCooldown,
		staticSurgeRange = CombatConfig.StaticSurgeRange,
		staticSurgeBaseDamage = CombatConfig.StaticSurgeBaseDamage,
	}
end

-- Maps EnemyConfig constants into a typed EnemyRules contract.
function CombatRulesMapper.getDefaultEnemyRules(): EnemyController.EnemyRules
	return {
		maxVitality = EnemyConfig.MaxVitality,
		spawnPos = EnemyConfig.SpawnPos,
		aggroRange = EnemyConfig.AggroRange,
		leashRange = EnemyConfig.LeashRange,
		moveSpeed = EnemyConfig.MoveSpeed,
		attackTriggerRange = EnemyConfig.AttackTriggerRange,
		telegraphWindupSeconds = EnemyConfig.TelegraphWindupSeconds,
		telegraphRadius = EnemyConfig.TelegraphRadius,
		slamDamage = EnemyConfig.SlamDamage,
		attackCooldownSeconds = EnemyConfig.AttackCooldownSeconds,
		respawnSeconds = EnemyConfig.RespawnSeconds,
	}
end

return CombatRulesMapper
