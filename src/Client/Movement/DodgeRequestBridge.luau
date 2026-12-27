--!strict
-- Layer 3 (Client Movement Bridge - Single Responsibility):
-- Lightweight cross-platform bridge that lets HUD/touch buttons (owned by the Hud
-- package) ask the Movement package for a Dodge without referencing movement state.
-- `MovementInput` subscribes here and converts requests into the same structured
-- `DODGE` intent as Spacebar, so `MovementController` stays the sole owner of dodge
-- charges, recharge timers, and burst direction (no duplicated state in CombatHud).

-- Callback invoked when a HUD Dodge button is activated.
export type DodgeRequestListener = () -> ()

-- Handle returned to subscribers so they can detach during `:destroy()`.
export type DodgeRequestSubscription = {
	disconnect: () -> (),
}

local DodgeRequestBridge = {}

-- Roblox caches ModuleScripts per require, so every client script requiring this
-- module within the same player shares one listener registry.
local listeners: { [number]: DodgeRequestListener } = {}
local nextListenerId = 0

-- Subscribes an input consumer to HUD dodge requests. Registration performs no
-- immediate action; requests are only delivered when `requestDodge` is called.
function DodgeRequestBridge.connect(listener: DodgeRequestListener): DodgeRequestSubscription
	nextListenerId += 1
	local listenerId = nextListenerId
	listeners[listenerId] = listener

	return {
		disconnect = function()
			listeners[listenerId] = nil
		end,
	}
end

-- Announces that a HUD/touch Dodge control fired. This bridge stores no dodge state
-- or cooldowns; subscribers route the request through the authoritative input flow.
function DodgeRequestBridge.requestDodge()
	for _, listener in pairs(listeners) do
		listener()
	end
end

return DodgeRequestBridge
