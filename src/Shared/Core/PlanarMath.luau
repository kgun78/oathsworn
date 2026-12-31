--!strict
-- Layer 2 (Core - Single Responsibility): shared geometry on the 2D (x, z) ground plane.
-- Sibling modules load it with require("./PlanarMath"), which Roblox and Lune both resolve
-- relative to the requiring file without any engine globals.

export type Vec2 = {
	x: number,
	z: number,
}

local PlanarMath = {}

-- Straight-line ground distance between two points; height is ignored by design.
function PlanarMath.distance2D(a: Vec2, b: Vec2): number
	local dx = b.x - a.x
	local dz = b.z - a.z
	return math.sqrt(dx * dx + dz * dz)
end

return PlanarMath
