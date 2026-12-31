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

-- Pure local math invariant (not gameplay tuning): vectors shorter than this are treated as
-- zero so normalization never divides by ~0 or produces NaN directions.
local MIN_VECTOR_LENGTH = 1e-5

-- Unit direction and original length; all zero for a negligible vector.
function PlanarMath.normalize(x: number, z: number): (number, number, number)
	local len = math.sqrt(x * x + z * z)
	if len <= MIN_VECTOR_LENGTH then
		return 0, 0, 0
	end
	return x / len, z / len, len
end

return PlanarMath
