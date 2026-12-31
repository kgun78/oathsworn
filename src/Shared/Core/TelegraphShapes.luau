--!strict
-- Layer 2 (Core): planar geometry for telegraph shapes. The same placed area is used for hit
-- tests and by the server views, so the marker and the damage zone cannot disagree.
-- To add a shape, add one entry to SHAPES and a matching server view.

export type Vec2 = { x: number, z: number }

export type TelegraphRules = {
	id: string,
	shape: string,
	windupSeconds: number,
	radius: number?, -- Circle
	forwardOffsetRatio: number?, -- Circle
	length: number?, -- Line
	width: number?, -- Line
}

export type Area = {
	shape: string,
	center: Vec2, -- Middle of the shape
	direction: Vec2, -- Unit facing when placed
	radius: number?,
	length: number?,
	width: number?,
}

type Shape = {
	place: (rules: TelegraphRules, origin: Vec2, facing: Vec2) -> Area,
	contains: (area: Area, point: Vec2) -> boolean,
}

local function along(origin: Vec2, facing: Vec2, distance: number): Vec2
	return { x = origin.x + facing.x * distance, z = origin.z + facing.z * distance }
end

local SHAPES: { [string]: Shape } = {
	Circle = {
		place = function(rules, origin, facing)
			local radius = rules.radius or 0
			return {
				shape = "Circle",
				center = along(origin, facing, radius * (rules.forwardOffsetRatio or 0)),
				direction = { x = facing.x, z = facing.z },
				radius = radius,
			}
		end,
		contains = function(area, point)
			local dx, dz = point.x - area.center.x, point.z - area.center.z
			return math.sqrt(dx * dx + dz * dz) <= (area.radius or 0)
		end,
	},
	Line = {
		place = function(rules, origin, facing)
			local length = rules.length or 0
			return {
				shape = "Line",
				center = along(origin, facing, length / 2),
				direction = { x = facing.x, z = facing.z },
				length = length,
				width = rules.width or 0,
			}
		end,
		contains = function(area, point)
			local dx, dz = point.x - area.center.x, point.z - area.center.z
			-- Split the offset into distance along the line and distance to its side.
			local forward = dx * area.direction.x + dz * area.direction.z
			local side = dz * area.direction.x - dx * area.direction.z
			return math.abs(forward) <= (area.length or 0) / 2 and math.abs(side) <= (area.width or 0) / 2
		end,
	},
}

local TelegraphShapes = {}

function TelegraphShapes.has(shape: string): boolean
	return SHAPES[shape] ~= nil
end

function TelegraphShapes.place(rules: TelegraphRules, origin: Vec2, facing: Vec2): Area
	return SHAPES[rules.shape].place(rules, origin, facing)
end

function TelegraphShapes.contains(area: Area, point: Vec2): boolean
	return SHAPES[area.shape].contains(area, point)
end

return TelegraphShapes
