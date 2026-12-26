--!strict
-- Layer 2 (Core - Attack Behavior Strategy): Pure Luau circular ground-slam behavior.
-- Strictly avoids Roblox globals so `selene_core.toml` and Lune unit tests validate cleanly.

export type Vec2 = {
	x: number,
	z: number,
}

export type SlamState = {
	center: Vec2,
	radius: number,
	windupRemaining: number,
	windupDuration: number,
}

export type SlamRules = {
	telegraphWindupSeconds: number,
	telegraphRadius: number,
}

local TELEGRAPH_FORWARD_OFFSET_RATIO = 0.45

local SlamBehavior = {}

-- Initializes a locked circular slam telegraph slightly ahead of the attacker toward its facing vector.
function SlamBehavior.begin(attackerPos: Vec2, facing: Vec2, rules: SlamRules): SlamState
	return {
		center = {
			x = attackerPos.x + facing.x * (rules.telegraphRadius * TELEGRAPH_FORWARD_OFFSET_RATIO),
			z = attackerPos.z + facing.z * (rules.telegraphRadius * TELEGRAPH_FORWARD_OFFSET_RATIO),
		},
		radius = rules.telegraphRadius,
		windupRemaining = rules.telegraphWindupSeconds,
		windupDuration = rules.telegraphWindupSeconds,
	}
end

-- Advances the slam windup timer by `dt` seconds; returns (impacted, normalizedProgress).
function SlamBehavior.stepWindup(slam: SlamState, dt: number): (boolean, number)
	slam.windupRemaining -= dt
	local elapsed = slam.windupDuration - math.max(0, slam.windupRemaining)
	local progress = math.max(0, math.min(1, elapsed / slam.windupDuration))

	if slam.windupRemaining <= 0 then
		return true, 1.0
	end
	return false, progress
end

-- Returns true if `targetPos` is inside the locked circular slam impact zone.
function SlamBehavior.isHit(slam: SlamState, targetPos: Vec2): boolean
	local dx = targetPos.x - slam.center.x
	local dz = targetPos.z - slam.center.z
	return math.sqrt(dx * dx + dz * dz) <= slam.radius
end

return SlamBehavior
