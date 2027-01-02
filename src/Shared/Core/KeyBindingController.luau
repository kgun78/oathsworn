--!strict
-- Layer 2 (Core): which key does what. No two actions share a key: taking a key that is in
-- use swaps the two.

export type Action = { id: string, key: string }
export type State = {
	actions: { Action },
	keys: { [string]: string }, -- Action id to key name
	reserved: { [string]: boolean },
}
export type Result = { ok: boolean, reason: string? }

local KeyBindingController = {}

-- Puts every action back on its starting key.
function KeyBindingController.reset(state: State)
	state.keys = {}
	for _, action in ipairs(state.actions) do
		state.keys[action.id] = action.key
	end
end

function KeyBindingController.new(actions: { Action }, reserved: { string }): State
	local state: State = { actions = actions, keys = {}, reserved = {} }
	for _, key in ipairs(reserved) do
		state.reserved[key] = true
	end
	KeyBindingController.reset(state)
	return state
end

function KeyBindingController.rebind(state: State, id: string, key: string): Result
	local previous = state.keys[id]
	if not previous then
		return { ok = false, reason = "UNKNOWN_ACTION" }
	end
	if state.reserved[key] then
		return { ok = false, reason = "RESERVED_KEY" }
	end
	for other, otherKey in pairs(state.keys) do
		if other ~= id and otherKey == key then
			state.keys[other] = previous
		end
	end
	state.keys[id] = key
	return { ok = true }
end

return KeyBindingController
