--!strict
-- Layer 2 (Core): Pure 2D (x, z) movement, click-to-move, 2-charge dodge, and camera lead simulation.
-- Strictly avoids Roblox globals (`Vector3`, `CFrame`, `Workspace`) so `selene` and `lune` can test it outside Studio.

-- Represents a 2D point or direction vector on the flat ground plane (ignoring vertical Y height).
export type Vec2 = {
	x: number,
	z: number,
}

-- Holds all mutable movement and cooldown state for one character.
export type MovementState = {
	pos: Vec2, -- Current planar position on the ground
	facing: Vec2, -- Last non-zero normalized direction the character faced
	targetPos: Vec2?, -- Optional destination set by Click/Tap-to-Move (`nil` when not auto-walking)
	dodgeCharges: number, -- Current available dodge charges (0 to maxDodgeCharges)
	maxDodgeCharges: number, -- Maximum dodge charges allowed
	dodgeRechargeTimer: number, -- Elapsed seconds toward recovering the next dodge charge
	dodgeRechargeDuration: number, -- Total seconds needed to recover 1 dodge charge
	dodgeRemaining: number, -- Remaining seconds in the current active dodge burst (0 when not dodging)
	dodgeDir: Vec2, -- Locked direction vector of the current dodge burst
	cameraLead: Vec2, -- Current smoothed look-ahead offset for the isometric camera
}

-- Tuning parameters passed into `step()` each frame.
export type StepConfig = {
	walkSpeed: number,
	stopThreshold: number,
	dodgeSpeed: number,
	dodgeDuration: number,
	cameraLeadDistance: number,
	cameraLeadSmoothSpeed: number,
}

local MovementController = {}

-- Helper function: scales any 2D vector (x, z) to length 1.0, returning (unitX, unitZ, originalLength).
-- Returns (0, 0, 0) if the vector is near zero to prevent division-by-zero errors (`NaN`).
local function normalize(x: number, z: number): (number, number, number)
	local len = math.sqrt(x * x + z * z)
	if len <= 1e-5 then
		return 0, 0, 0
	end
	return x / len, z / len, len
end

-- Constructor: creates a fresh MovementState at `startPos` with full dodge charges.
function MovementController.new(startPos: Vec2, maxCharges: number, rechargeSeconds: number): MovementState
	return {
		pos = { x = startPos.x, z = startPos.z },
		facing = { x = 0, z = -1 }, -- Default facing forward (-Z in Roblox world space)
		targetPos = nil,
		dodgeCharges = maxCharges,
		maxDodgeCharges = maxCharges,
		dodgeRechargeTimer = 0,
		dodgeRechargeDuration = rechargeSeconds,
		dodgeRemaining = 0,
		dodgeDir = { x = 0, z = -1 },
		cameraLead = { x = 0, z = 0 },
	}
end

-- Sets a ground destination from a mouse click or screen tap.
function MovementController.setMoveTarget(state: MovementState, destination: Vec2)
	state.targetPos = { x = destination.x, z = destination.z }
end

-- Attempts to trigger a directional dodge burst.
-- Returns `true` if a charge was spent and the dodge started; returns `false` if already dodging or out of charges.
function MovementController.tryDodge(state: MovementState, inputDir: Vec2, dodgeDuration: number): boolean
	-- Guard clause: block dodging if already mid-dodge or if 0 charges remain.
	if state.dodgeRemaining > 0 or state.dodgeCharges < 1 then
		return false
	end

	-- Spend 1 charge, start the dodge timer, and cancel any active Click-to-Move destination.
	state.dodgeCharges -= 1
	state.dodgeRemaining = dodgeDuration
	state.targetPos = nil

	-- Dodge in the player's held movement direction; if standing still, dodge forward in their facing direction.
	local nx, nz, len = normalize(inputDir.x, inputDir.z)
	if len > 0 then
		state.dodgeDir = { x = nx, z = nz }
		state.facing = { x = nx, z = nz }
	else
		state.dodgeDir = { x = state.facing.x, z = state.facing.z }
	end

	return true
end

-- Advances movement, dodge cooldowns, and camera look-ahead by `dt` (delta time in seconds).
-- `directInput` is a 2D vector from WASD / Mobile Thumbstick (already rotated to world-space XZ).
-- Returns the normalized movement direction for the Client adapter to feed into `Humanoid:Move()`.
function MovementController.step(state: MovementState, dt: number, directInput: Vec2, cfg: StepConfig): Vec2
	-- 1. Sequentially recharge spent dodge charges one at a time.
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

	-- 2. Priority 1: Active Dodge locks direction and boosts speed until `dodgeRemaining` expires.
	if state.dodgeRemaining > 0 then
		state.dodgeRemaining = math.max(0, state.dodgeRemaining - dt)
		moveX = state.dodgeDir.x
		moveZ = state.dodgeDir.z
		speed = cfg.dodgeSpeed
	else
		-- 3. Priority 2: Direct WASD / Thumbstick input overrides and cancels Click-to-Move.
		local inX, inZ, inLen = normalize(directInput.x, directInput.z)
		if inLen > 0 then
			state.targetPos = nil
			moveX = inX
			moveZ = inZ
		elseif state.targetPos ~= nil then
			-- 4. Priority 3: Walk automatically toward the Click/Tap destination.
			local dx = state.targetPos.x - state.pos.x
			local dz = state.targetPos.z - state.pos.z
			local dirX, dirZ, dist = normalize(dx, dz)
			local stepDist = speed * dt

			-- If already within `stopThreshold` OR this frame's step reaches/passes the target,
			-- snap cleanly to `targetPos` and clear it so we never overshoot on lag spikes.
			if dist <= cfg.stopThreshold or stepDist >= dist then
				state.pos.x = state.targetPos.x
				state.pos.z = state.targetPos.z
				state.targetPos = nil
				arrivedThisStep = true
				if dist > 0 then
					state.facing.x = dirX
					state.facing.z = dirZ
				end
			else
				moveX = dirX
				moveZ = dirZ
			end
		end
	end

	-- 5. Apply planar displacement (`distance = direction * speed * time`) if we didn't already snap to target.
	if not arrivedThisStep and (moveX ~= 0 or moveZ ~= 0) then
		state.pos.x += moveX * speed * dt
		state.pos.z += moveZ * speed * dt
		state.facing.x = moveX
		state.facing.z = moveZ
	end

	-- 6. Smoothly interpolate (`lerp`) the camera lead vector toward the active movement direction.
	local desiredLeadX = moveX * cfg.cameraLeadDistance
	local desiredLeadZ = moveZ * cfg.cameraLeadDistance
	local alpha = math.min(1, cfg.cameraLeadSmoothSpeed * dt)
	state.cameraLead.x += (desiredLeadX - state.cameraLead.x) * alpha
	state.cameraLead.z += (desiredLeadZ - state.cameraLead.z) * alpha

	return { x = moveX, z = moveZ }
end

return MovementController
