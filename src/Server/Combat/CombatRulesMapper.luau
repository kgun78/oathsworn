--!strict
-- Layer 3 (Server Adapter - Single Responsibility):
-- into Layer 2 camelCase rule contracts (CombatRules). Enemy rules are mapped in `Enemies/DungeonRulesMapper`.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local CombatConfig = require(Shared.Data.CombatConfig)
local MovementConfig = require(Shared.Data.MovementConfig)
local CombatController = require(Shared.Core.CombatController)

local CombatRulesMapper = {}

-- Maps global CombatConfig and dodge constants into a typed CombatRules contract.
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
		maxDodgeCharges = MovementConfig.MaxDodgeCharges,
		dodgeRechargeSeconds = MovementConfig.DodgeRechargeSeconds,
		dodgeProtectionSeconds = MovementConfig.DodgeProtectionSeconds,
		dodgeGraceSeconds = MovementConfig.DodgeGraceSeconds,
	}
end

return CombatRulesMapper
