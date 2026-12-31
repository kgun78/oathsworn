--!strict
-- Layer 2 (Core - Single Responsibility): what the thumb arc bubbles should show. Turns
-- Fervor, Rally charges and dodge recharge into 0..1 fill levels, eases them over time,
-- and decides when enough Fervor is banked to spend.

export type Rules = {
	fervorCosts: { number }, -- Cost of every Fervor spender (Surge today, Oath abilities later)
	smoothingRate: number, -- Higher means the fill catches up faster
}

-- One bubble: `level` is what is drawn, `target` is where it is heading.
export type Fill = { level: number, target: number }

export type State = {
	rules: Rules,
	attack: Fill,
	rally: Fill,
	dodge: Fill,
	isSpendReady: boolean,
}

-- Closer than this to the target the fill snaps, so it can reach exactly empty or full.
local SNAP_DISTANCE = 0.002

local HudBubbleController = {}

local function ratio(amount: number, maximum: number): number
	if maximum <= 0 then
		return 0
	end
	return math.max(0, math.min(amount / maximum, 1))
end

-- True when at least one spender is affordable.
function HudBubbleController.canSpend(fervor: number, costs: { number }): boolean
	for _, cost in costs do
		if fervor >= cost then
			return true
		end
	end
	return false
end

function HudBubbleController.new(rules: Rules): State
	return {
		rules = rules,
		attack = { level = 0, target = 0 },
		rally = { level = 0, target = 0 },
		dodge = { level = 0, target = 0 },
		isSpendReady = false,
	}
end

function HudBubbleController.setFervor(state: State, fervor: number, maxFervor: number)
	state.attack.target = ratio(fervor, maxFervor)
	-- Uses the real value, not the eased one, so the outline never lags the server.
	state.isSpendReady = HudBubbleController.canSpend(fervor, state.rules.fervorCosts)
end

function HudBubbleController.setRally(state: State, charges: number, maxCharges: number)
	state.rally.target = ratio(charges, maxCharges)
end

-- A recharging charge counts fractionally, so the bubble refills gradually.
function HudBubbleController.setDodge(state: State, charges: number, maxCharges: number, rechargeRatio: number)
	local partial = if charges < maxCharges then math.max(0, math.min(rechargeRatio, 1)) else 0
	state.dodge.target = ratio(charges + partial, maxCharges)
end

-- Jumps every bubble to its target; used for the first frame so the HUD does not animate in.
function HudBubbleController.snap(state: State)
	for _, fill in { state.attack, state.rally, state.dodge } do
		fill.level = fill.target
	end
end

-- Eases every bubble toward its target; frame-rate independent.
function HudBubbleController.step(state: State, dt: number)
	local alpha = 1 - math.exp(-state.rules.smoothingRate * dt)
	for _, fill in { state.attack, state.rally, state.dodge } do
		fill.level += (fill.target - fill.level) * alpha
		if math.abs(fill.target - fill.level) < SNAP_DISTANCE then
			fill.level = fill.target
		end
	end
end

return HudBubbleController
