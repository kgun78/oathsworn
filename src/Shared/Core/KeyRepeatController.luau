--!strict
-- Layer 2 (Core): repeats an action at a steady pace while its key is held. The first press
-- acts at once; the server still applies its own cooldown.

export type State = { interval: number, held: boolean, wait: number }

local KeyRepeatController = {}

function KeyRepeatController.new(interval: number): State
	return { interval = interval, held = false, wait = 0 }
end

-- Returns true when the press should act now. Tapping faster than the pace cannot beat it.
function KeyRepeatController.press(state: State): boolean
	state.held = true
	if state.wait > 0 then
		return false
	end
	state.wait = state.interval
	return true
end

-- Call every frame with whether the key is still down. Returns true when it should act again.
function KeyRepeatController.step(state: State, dt: number, isDown: boolean): boolean
	state.wait = math.max(0, state.wait - dt)
	state.held = state.held and isDown
	if not state.held or state.wait > 0 then
		return false
	end
	state.wait = state.interval
	return true
end

return KeyRepeatController
