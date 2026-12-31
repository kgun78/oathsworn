--!strict
-- Layer 2 (Core): Pure 2D (x, z) movement step and camera lead. Dodging lives in MovementDodge,
-- click-to-move and chasing in MovementAutoWalk.
-- Strictly avoids Roblox globals (`Vector3`, `CFrame`, `Workspace`) so `selene` and `lune` can test it outside Studio.

-- selene: allow(incorrect_standard_library_use)
local MovementTypes = require("./MovementTypes")
-- selene: allow(incorrect_standard_library_use)
local MovementDodge = require("./MovementDodge")
-- selene: allow(incorrect_standard_library_use)
local MovementAutoWalk = require("./MovementAutoWalk")
-- selene: allow(incorrect_standard_library_use)
local PlanarMath = require("./PlanarMath")

-- Re-exported so callers only ever need this module for movement types.
export type Vec2 = MovementTypes.Vec2
export type MovementState = MovementTypes.MovementState
export type StepConfig = MovementTypes.StepConfig

local MovementController = {}

-- Public aliases: callers keep one entry point while the logic lives in its own module.
MovementController.setMoveTarget = MovementAutoWalk.setMoveTarget
MovementController.setEnemyTarget = MovementAutoWalk.setEnemyTarget
MovementController.tryDodge = MovementDodge.tryDodge

-- Constructs movement state; stop defaults are injected from MovementConfig via the client mapper so no tuning lives here.
function MovementController.new(
	startPos: Vec2,
	maxCharges: number,
	rechargeSeconds: number,
	defaultStopThreshold: number,
	enemyStopRangeRatio: number
): MovementState
	return {
		pos = { x = startPos.x, z = startPos.z },
		facing = { x = 0, z = -1 },
		targetPos = nil,
		stopDistance = defaultStopThreshold,
		defaultStopThreshold = defaultStopThreshold,
		enemyStopRangeRatio = enemyStopRangeRatio,
		isChasingEnemy = false,
		dodgeCharges = maxCharges,
		maxDodgeCharges = maxCharges,
		dodgeRechargeTimer = 0,
		dodgeRechargeDuration = rechargeSeconds,
		dodgeRemaining = 0,
		dodgeDir = { x = 0, z = -1 },
		cameraLead = { x = 0, z = 0 },
	}
end

-- Picks this frame's direction and speed: dodge first, then direct input, then auto-walk.
-- The final value is true when auto-walk arrived, so no further displacement applies.
local function chooseMove(
	state: MovementState,
	dt: number,
	directInput: Vec2,
	cfg: StepConfig
): (number, number, number, boolean)
	if state.dodgeRemaining > 0 then
		state.dodgeRemaining = math.max(0, state.dodgeRemaining - dt)
		return state.dodgeDir.x, state.dodgeDir.z, cfg.dodgeSpeed, false
	end
	-- Direct WASD / thumbstick input overrides and cancels auto-walk / enemy-chase.
	local inX, inZ, inLen = PlanarMath.normalize(directInput.x, directInput.z)
	if inLen > 0 then
		state.targetPos = nil
		state.isChasingEnemy = false
		return inX, inZ, cfg.walkSpeed, false
	end
	local walkX, walkZ, arrived = MovementAutoWalk.advance(state, dt, cfg)
	return walkX, walkZ, cfg.walkSpeed, arrived
end

-- Eases the camera look-ahead toward the active movement direction.
local function updateCameraLead(state: MovementState, moveX: number, moveZ: number, dt: number, cfg: StepConfig)
	local alpha = math.min(1, cfg.cameraLeadSmoothSpeed * dt)
	state.cameraLead.x += (moveX * cfg.cameraLeadDistance - state.cameraLead.x) * alpha
	state.cameraLead.z += (moveZ * cfg.cameraLeadDistance - state.cameraLead.z) * alpha
end

-- Advances movement by `dt` seconds and returns the direction moved.
function MovementController.step(state: MovementState, dt: number, directInput: Vec2, cfg: StepConfig): Vec2
	MovementDodge.recharge(state, dt)
	local moveX, moveZ, speed, arrived = chooseMove(state, dt, directInput, cfg)

	if not arrived and (moveX ~= 0 or moveZ ~= 0) then
		state.pos.x += moveX * speed * dt
		state.pos.z += moveZ * speed * dt
		state.facing.x = moveX
		state.facing.z = moveZ
	end

	updateCameraLead(state, moveX, moveZ, dt, cfg)
	return { x = moveX, z = moveZ }
end

return MovementController
