--!strict
-- Layer 2 (Core - Single Responsibility): where the bottom hero frame sits so it never
-- covers the bottom-right thumb arc. Offsets are from the bottom-center of the screen.

export type Spec = {
	edgeMarginX: number,
	edgeMarginY: number,
	clearance: number, -- Minimum space between the hero frame and the arc
	heroWidth: number,
	arcWidth: number,
	arcHeight: number,
}

export type Offset = { x: number, y: number }

local HudPlacementShapes = {}

-- Centered when there is room; otherwise slid left; on very narrow screens, lifted above
-- the arc. A width of 0 means the screen is not measured yet, so it stays centered.
function HudPlacementShapes.heroFrame(viewportWidth: number, uiScale: number, spec: Spec): Offset
	local bottom = -spec.edgeMarginY
	if viewportWidth <= 0 then
		return { x = 0, y = bottom }
	end

	-- Reserving at least the unscaled size keeps the result safe when the HUD is shrunk.
	local grow = math.max(1, uiScale)
	local half = spec.heroWidth * grow / 2
	local freeRight = viewportWidth - (spec.edgeMarginX + spec.arcWidth + spec.clearance) * grow
	local center = math.min(viewportWidth / 2, freeRight - half)

	if center - half >= spec.edgeMarginX then
		return { x = center - viewportWidth / 2, y = bottom }
	end
	return { x = 0, y = bottom - (spec.arcHeight + spec.clearance) * grow }
end

return HudPlacementShapes
