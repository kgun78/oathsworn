--!strict
-- Layer 2 (Core - Single Responsibility): the transparency stops that draw a bottom-to-top
-- fill. Time 0 is the bottom of the bubble and 1 is the top.

export type Stop = { time: number, isFilled: boolean }

-- Width of the edge between filled and empty; stop times must strictly increase.
local EDGE = 0.001

local BubbleFillShapes = {}

function BubbleFillShapes.stops(level: number): { Stop }
	if level <= 0 then
		return { { time = 0, isFilled = false }, { time = 1, isFilled = false } }
	end
	if level >= 1 then
		return { { time = 0, isFilled = true }, { time = 1, isFilled = true } }
	end
	local surface = math.max(EDGE, math.min(level, 1 - 2 * EDGE))
	return {
		{ time = 0, isFilled = true },
		{ time = surface, isFilled = true },
		{ time = surface + EDGE, isFilled = false },
		{ time = 1, isFilled = false },
	}
end

return BubbleFillShapes
