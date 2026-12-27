--!strict
-- Layer 3 (Client Adapter - Single Responsibility):
-- Maps Layer 1 PascalCase configuration tables (MovementConfig) into Layer 2 camelCase
-- rule contracts (MovementController.StepConfig), mirroring the server CombatRulesMapper
-- pattern so the composition root never hand-maps config fields inline.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local MovementConfig = require(Shared.Data.MovementConfig)
local MovementController = require(Shared.Core.MovementController)

local MovementRulesMapper = {}

-- Maps global MovementConfig constants into a typed StepConfig contract consumed by
-- `MovementController.step` each frame.
function MovementRulesMapper.getStepConfig(): MovementController.StepConfig
	return {
		walkSpeed = MovementConfig.WalkSpeed,
		stopThreshold = MovementConfig.StopThreshold,
		dodgeSpeed = MovementConfig.DodgeSpeed,
		dodgeDuration = MovementConfig.DodgeDuration,
		cameraLeadDistance = MovementConfig.CameraLeadDistance,
		cameraLeadSmoothSpeed = MovementConfig.CameraLeadSmoothSpeed,
	}
end

return MovementRulesMapper
