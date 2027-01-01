--!strict
-- Layer 2 (Core - Single Responsibility): click-to-move and enemy-chase destinations.

-- selene: allow(incorrect_standard_library_use)
local MovementTypes = require("./MovementTypes")
-- selene: allow(incorrect_standard_library_use)
local PlanarMath = require("./PlanarMath")

type Vec2 = MovementTypes.Vec2
type MovementState = MovementTypes.MovementState
type StepConfig = MovementTypes.StepConfig

-- Pure local math invariant (not gameplay tuning): hard floor for the enemy-chase stop
-- distance so point-blank attack ranges never collapse to a zero/negative stopping ring.
local MIN_ENEMY_STOP_DISTANCE = 0.5

local MovementAutoWalk = {}

-- Sets an empty-ground destination from Left-Click / Screen Tap.
-- An omitted `stopThreshold` falls back to the configured default stored on the state.
function MovementAutoWalk.setMoveTarget(state: MovementState, destination: Vec2, stopThreshold: number?)
	state.targetPos = { x = destination.x, z = destination.z }
	state.stopDistance = stopThreshold or state.defaultStopThreshold
	state.isChasingEnemy = false
end

-- Sets an enemy target; walks until within a configured fraction of `attackRange` so the hero can strike.
function MovementAutoWalk.setEnemyTarget(
	state: MovementState,
	enemyPos: Vec2,
	attackRange: number,
	stopRangeRatio: number?
)
	state.targetPos = { x = enemyPos.x, z = enemyPos.z }
	-- Stop slightly inside `attackRange` (configured ratio, e.g. 85%) so server range checks never fail on edge distance.
	local ratio = stopRangeRatio or state.enemyStopRangeRatio
	state.stopDistance = math.max(MIN_ENEMY_STOP_DISTANCE, attackRange * ratio)
	state.isChasingEnemy = true
end

-- Stops auto-walking and turns to face the point reached.
local function arriveFacing(state: MovementState, dirX: number, dirZ: number, dist: number)
	state.targetPos = nil
	if dist > 0 then
		state.facing.x = dirX
		state.facing.z = dirZ
	end
end

-- Returns this frame's walk direction toward the destination and whether the walk ended.
function MovementAutoWalk.advance(state: MovementState, dt: number, cfg: StepConfig): (number, number, boolean)
	local target = state.targetPos
	if target == nil then
		return 0, 0, false
	end
	local steer = cfg.steer
	if steer then
		local aim, goal = steer(state.pos, target)
		-- A ground walk ends at the adjusted point; a chase keeps aiming at the enemy.
		if not state.isChasingEnemy then
			target = { x = goal.x, z = goal.z }
			state.targetPos = target
		end
		-- Still on the way round something: head for the next turn.
		if aim.x ~= goal.x or aim.z ~= goal.z then
			local aimX, aimZ = PlanarMath.normalize(aim.x - state.pos.x, aim.z - state.pos.z)
			return aimX, aimZ, false
		end
	end
	local dirX, dirZ, dist = PlanarMath.normalize(target.x - state.pos.x, target.z - state.pos.z)
	local effectiveStop = if state.isChasingEnemy then state.stopDistance else cfg.stopThreshold

	if dist <= effectiveStop then
		-- Already within range (e.g., clicked an enemy we are standing right next to).
		arriveFacing(state, dirX, dirZ, dist)
		return 0, 0, true
	end
	if not state.isChasingEnemy and cfg.walkSpeed * dt >= dist then
		-- Snap cleanly onto ground destination if this frame's step reaches it.
		state.pos.x = target.x
		state.pos.z = target.z
		state.targetPos = nil
		return 0, 0, true
	end
	return dirX, dirZ, false
end

return MovementAutoWalk
