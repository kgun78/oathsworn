--!strict
-- Layer 3 (Client Bridge - Single Responsibility): lets the movement root share dodge charge
-- progress with the HUD, so the HUD draws it without owning any dodge rules.

export type DodgeStatus = {
	charges: number,
	maxCharges: number,
	rechargeRatio: number, -- Progress (0..1) toward the next charge
}

local current: DodgeStatus? = nil

local DodgeStatusBridge = {}

function DodgeStatusBridge.publish(status: DodgeStatus)
	current = status
end

-- Nil until the movement root has stepped once.
function DodgeStatusBridge.read(): DodgeStatus?
	return current
end

return DodgeStatusBridge
