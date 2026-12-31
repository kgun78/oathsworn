--!strict
-- Layer 2 (Core - Single Responsibility): the charge-based dodge and its recharge.

-- selene: allow(incorrect_standard_library_use)
local MovementTypes = require("./MovementTypes")
-- selene: allow(incorrect_standard_library_use)
local PlanarMath = require("./PlanarMath")

type Vec2 = MovementTypes.Vec2
type MovementState = MovementTypes.MovementState

local MovementDodge = {}

-- Sequentially recharges spent charges, one at a time.
function MovementDodge.recharge(state: MovementState, dt: number)
	if state.dodgeCharges >= state.maxDodgeCharges then
		return
	end
	state.dodgeRechargeTimer += dt
	if state.dodgeRechargeTimer < state.dodgeRechargeDuration then
		return
	end
	state.dodgeCharges += 1
	state.dodgeRechargeTimer -= state.dodgeRechargeDuration
	if state.dodgeCharges >= state.maxDodgeCharges then
		state.dodgeRechargeTimer = 0
	end
end

-- Spends a charge to burst along `inputDir`, or along the current facing when there is no input.
function MovementDodge.tryDodge(state: MovementState, inputDir: Vec2, dodgeDuration: number): boolean
	if state.dodgeRemaining > 0 or state.dodgeCharges < 1 then
		return false
	end

	state.dodgeCharges -= 1
	state.dodgeRemaining = dodgeDuration
	state.targetPos = nil
	state.isChasingEnemy = false

	local nx, nz, len = PlanarMath.normalize(inputDir.x, inputDir.z)
	if len > 0 then
		state.dodgeDir = { x = nx, z = nz }
		state.facing = { x = nx, z = nz }
	else
		state.dodgeDir = { x = state.facing.x, z = state.facing.z }
	end

	return true
end

return MovementDodge
