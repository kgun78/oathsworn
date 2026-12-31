--!strict
-- Layer 2 (Core - Attack Behavior): place a telegraph, wind up, then hit everything inside it.
-- Works with any shape; the shape library is injected so this module has no dependencies.

export type Vec2 = { x: number, z: number }

export type StrikeState = {
	area: any,
	windupRemaining: number,
	windupDuration: number,
}

local TelegraphedStrikeBehavior = {}

function TelegraphedStrikeBehavior.new(shapes: any)
	local behavior = {}

	-- Locks the area where the attacker stands and faces right now.
	function behavior.begin(attackerPos: Vec2, facing: Vec2, telegraph: any): StrikeState
		return {
			area = shapes.place(telegraph, attackerPos, facing),
			windupRemaining = telegraph.windupSeconds,
			windupDuration = telegraph.windupSeconds,
		}
	end

	-- Returns (impacted, progress from 0 to 1).
	function behavior.stepWindup(strike: StrikeState, dt: number): (boolean, number)
		strike.windupRemaining -= dt
		if strike.windupRemaining <= 0 then
			return true, 1
		end
		local elapsed = strike.windupDuration - strike.windupRemaining
		return false, math.max(0, math.min(1, elapsed / strike.windupDuration))
	end

	function behavior.isHit(strike: StrikeState, targetPos: Vec2): boolean
		return shapes.contains(strike.area, targetPos)
	end

	return behavior
end

return TelegraphedStrikeBehavior
