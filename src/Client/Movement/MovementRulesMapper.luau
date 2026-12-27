--!strict
-- Layer 3 (Client Adapter - Single Responsibility):
-- Maps Layer 1 PascalCase configuration tables (MovementConfig) into Layer 2 camelCase
-- rule contracts (`MovementController.StepConfig`) plus composition-root setup values,
-- mirroring the server CombatRulesMapper pattern so the composition root never reads
-- MovementConfig fields or hand-maps config inline.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local MovementConfig = require(Shared.Data.MovementConfig)
local MovementController = require(Shared.Core.MovementController)

local MovementRulesMapper = {}

-- Complete movement setup consumed by IsometricMovement.client.luau: constructor args
-- for MovementController.new, render-loop walk/dodge speeds, hero turn lerp sharpness,
-- and the per-frame StepConfig passed to MovementController.step/tryDodge.
export type MovementSetup = {
	maxDodgeCharges: number,
	dodgeRechargeSeconds: number,
	walkSpeed: number,
	dodgeSpeed: number,
	cameraLerpSharpness: number,
	stepConfig: MovementController.StepConfig,
}

-- Maps global MovementConfig constants into a typed StepConfig contract consumed by
-- `MovementController.step` plus the stop defaults seeded into `MovementController.new`.
function MovementRulesMapper.getStepConfig(): MovementController.StepConfig
	return {
		walkSpeed = MovementConfig.WalkSpeed,
		stopThreshold = MovementConfig.StopThreshold,
		defaultStopThreshold = MovementConfig.DefaultStopThreshold,
		enemyStopRangeRatio = MovementConfig.EnemyStopRangeRatio,
		dodgeSpeed = MovementConfig.DodgeSpeed,
		dodgeDuration = MovementConfig.DodgeDuration,
		cameraLeadDistance = MovementConfig.CameraLeadDistance,
		cameraLeadSmoothSpeed = MovementConfig.CameraLeadSmoothSpeed,
	}
end

-- Returns every MovementConfig value the client composition root needs. The root
-- consumes this mapper output exclusively, so no MovementConfig.* reads leak into it.
function MovementRulesMapper.getMovementSetup(): MovementSetup
	return {
		maxDodgeCharges = MovementConfig.MaxDodgeCharges,
		dodgeRechargeSeconds = MovementConfig.DodgeRechargeSeconds,
		walkSpeed = MovementConfig.WalkSpeed,
		dodgeSpeed = MovementConfig.DodgeSpeed,
		cameraLerpSharpness = MovementConfig.CameraLerpSharpness,
		stepConfig = MovementRulesMapper.getStepConfig(),
	}
end

return MovementRulesMapper
