--!strict
-- Layer 2 (Core - Single Responsibility): times a press-and-hold. The tap action belongs to
-- the caller (it happens on press); this only reports the moment a press has lasted long
-- enough to count as a hold, exactly once per press.

export type State = {
	holdSeconds: number, -- How long a press must last to count as a hold
	elapsed: number,
	isHeld: boolean,
	hasFired: boolean,
}

local HoldPressController = {}

function HoldPressController.new(holdSeconds: number): State
	return { holdSeconds = holdSeconds, elapsed = 0, isHeld = false, hasFired = false }
end

function HoldPressController.press(state: State)
	state.isHeld = true
	state.hasFired = false
	state.elapsed = 0
end

function HoldPressController.release(state: State)
	state.isHeld = false
end

-- Advances the timer; returns true only on the step where the press becomes a hold.
function HoldPressController.step(state: State, dt: number): boolean
	if not state.isHeld or state.hasFired then
		return false
	end
	state.elapsed += dt
	state.hasFired = state.elapsed >= state.holdSeconds
	return state.hasFired
end

return HoldPressController
