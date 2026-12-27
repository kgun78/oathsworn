--!strict
-- Layer 2 (Core): Pure 2D (x, z) movement, smart click-to-move / enemy-chase, 2-charge dodge, and camera lead.
-- Strictly avoids Roblox globals (`Vector3`, `CFrame`, `Workspace`) so `selene` and `lune` can test it outside Studio.

export type Vec2 = {
	x: number,
	z: number,
}

export type MovementState = {
	pos: Vec2, -- Current planar position on the ground
	facing: Vec2, -- Last non-zero normalized direction the character faced
	targetPos: Vec2?, -- Destination set by Click/Tap-to-Move (`nil` when not auto-walking)
	stopDistance: number, -- Distance (in studs) from `targetPos` at which to stop (DefaultStopThreshold for ground, attack-range ratio for enemies)
	defaultStopThreshold: number, -- Configured fallback ground stop distance (in studs) when setMoveTarget omits an override
	enemyStopRangeRatio: number, -- Configured fraction of enemy attack range used as the chase stop distance
	isChasingEnemy: boolean, -- True when `targetPos` is an enemy the player left-clicked to attack
	dodgeCharges: number, -- Current available dodge charges
	maxDodgeCharges: number, -- Maximum dodge charges allowed
	dodgeRechargeTimer: number, -- Elapsed seconds toward recovering the next dodge charge
	dodgeRechargeDuration: number, -- Total seconds needed to recover 1 dodge charge
	dodgeRemaining: number, -- Remaining seconds in the current active dodge burst
	dodgeDir: Vec2, -- Locked direction vector of the current dodge burst
	cameraLead: Vec2, -- Current smoothed look-ahead offset for the isometric camera
}

export type StepConfig = {
	walkSpeed: number,
	stopThreshold: number,
	defaultStopThreshold: number, -- Fallback ground stop distance seeded into MovementState by MovementController.new
	enemyStopRangeRatio: number, -- Fraction of enemy attack range used by MovementController.setEnemyTarget
	dodgeSpeed: number,
	dodgeDuration: number,
	cameraLeadDistance: number,
	cameraLeadSmoothSpeed: number,
}

local MovementController = {}

-- Pure local math invariant (not gameplay tuning): vectors shorter than this are treated as
-- zero so normalization never divides by ~0 or produces NaN facing directions.
local MIN_VECTOR_LENGTH = 1e-5

-- Pure local math invariant (not gameplay tuning): hard floor for the enemy-chase stop
-- distance so point-blank attack ranges never collapse to a zero/negative stopping ring.
local MIN_ENEMY_STOP_DISTANCE = 0.5

local function normalize(x: number, z: number): (number, number, number)
	local len = math.sqrt(x * x + z * z)
	if len <= MIN_VECTOR_LENGTH then
		return 0, 0, 0
	end
	return x / len, z / len, len
end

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

-- Sets an empty-ground destination from Left-Click / Screen Tap.
-- An omitted `stopThreshold` falls back to the configured default stored on the state.
function MovementController.setMoveTarget(state: MovementState, destination: Vec2, stopThreshold: number?)
	state.targetPos = { x = destination.x, z = destination.z }
	state.stopDistance = stopThreshold or state.defaultStopThreshold
	state.isChasingEnemy = false
end

-- Sets an enemy target from Left-Click / Tap; walks until within a configured fraction of `attackRange` so the hero can strike.
function MovementController.setEnemyTarget(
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

function MovementController.tryDodge(state: MovementState, inputDir: Vec2, dodgeDuration: number): boolean
	if state.dodgeRemaining > 0 or state.dodgeCharges < 1 then
		return false
	end

	state.dodgeCharges -= 1
	state.dodgeRemaining = dodgeDuration
	state.targetPos = nil
	state.isChasingEnemy = false

	local nx, nz, len = normalize(inputDir.x, inputDir.z)
	if len > 0 then
		state.dodgeDir = { x = nx, z = nz }
		state.facing = { x = nx, z = nz }
	else
		state.dodgeDir = { x = state.facing.x, z = state.facing.z }
	end

	return true
end

function MovementController.step(state: MovementState, dt: number, directInput: Vec2, cfg: StepConfig): Vec2
	-- 1. Sequentially recharge spent dodge charges.
	if state.dodgeCharges < state.maxDodgeCharges then
		state.dodgeRechargeTimer += dt
		if state.dodgeRechargeTimer >= state.dodgeRechargeDuration then
			state.dodgeCharges += 1
			state.dodgeRechargeTimer -= state.dodgeRechargeDuration
			if state.dodgeCharges >= state.maxDodgeCharges then
				state.dodgeRechargeTimer = 0
			end
		end
	end

	local moveX, moveZ = 0, 0
	local speed = cfg.walkSpeed
	local arrivedThisStep = false

	-- 2. Priority 1: Active Dodge overrides standard movement.
	if state.dodgeRemaining > 0 then
		state.dodgeRemaining = math.max(0, state.dodgeRemaining - dt)
		moveX = state.dodgeDir.x
		moveZ = state.dodgeDir.z
		speed = cfg.dodgeSpeed
	else
		-- 3. Priority 2: Direct WASD / Thumbstick input overrides and cancels auto-walk / enemy-chase.
		local inX, inZ, inLen = normalize(directInput.x, directInput.z)
		if inLen > 0 then
			state.targetPos = nil
			state.isChasingEnemy = false
			moveX = inX
			moveZ = inZ
		elseif state.targetPos ~= nil then
			-- 4. Priority 3: Move toward ground destination or enemy attack range.
			local dx = state.targetPos.x - state.pos.x
			local dz = state.targetPos.z - state.pos.z
			local dirX, dirZ, dist = normalize(dx, dz)
			local stepDist = speed * dt
			local effectiveStop = if state.isChasingEnemy then state.stopDistance else cfg.stopThreshold

			if dist <= effectiveStop then
				-- Already within range (e.g., clicked an enemy we are standing right next to).
				state.targetPos = nil
				arrivedThisStep = true
				if dist > 0 then
					state.facing.x = dirX
					state.facing.z = dirZ
				end
			elseif not state.isChasingEnemy and stepDist >= dist then
				-- Snap cleanly onto ground destination if this frame's step reaches it.
				state.pos.x = state.targetPos.x
				state.pos.z = state.targetPos.z
				state.targetPos = nil
				arrivedThisStep = true
			else
				moveX = dirX
				moveZ = dirZ
			end
		end
	end

	-- 5. Apply planar displacement and update facing.
	if not arrivedThisStep and (moveX ~= 0 or moveZ ~= 0) then
		state.pos.x += moveX * speed * dt
		state.pos.z += moveZ * speed * dt
		state.facing.x = moveX
		state.facing.z = moveZ
	end

	-- 6. Smoothly interpolate camera lead toward active movement direction.
	local desiredLeadX = moveX * cfg.cameraLeadDistance
	local desiredLeadZ = moveZ * cfg.cameraLeadDistance
	local alpha = math.min(1, cfg.cameraLeadSmoothSpeed * dt)
	state.cameraLead.x += (desiredLeadX - state.cameraLead.x) * alpha
	state.cameraLead.z += (desiredLeadZ - state.cameraLead.z) * alpha

	return { x = moveX, z = moveZ }
end

return MovementController
