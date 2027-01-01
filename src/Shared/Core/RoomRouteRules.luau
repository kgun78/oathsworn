--!strict
-- Layer 2 (Core): paths through a room. `plan` builds one; `follower` remembers it between
-- frames and says which point to head for next.

-- selene: allow(incorrect_standard_library_use)
local RoomWalkRules = require("./RoomWalkRules")
-- selene: allow(incorrect_standard_library_use)
local RoomSearchRules = require("./RoomSearchRules")

type Walk = RoomWalkRules.Walk
type Vec2 = RoomWalkRules.Vec2

export type Settings = { radius: number, slowCost: number, reach: number, replan: number }
export type Steer = (from: Vec2, to: Vec2) -> (Vec2, Vec2)

local RoomRouteRules = {}

local function distance(a: Vec2, b: Vec2): number
	return math.sqrt((b.x - a.x) ^ 2 + (b.z - a.z) ^ 2)
end

-- Turns looked ahead when straightening; keeps long walks cheap to plan.
local LOOK_AHEAD = 12

-- The farthest point ahead that can be walked to in a straight line.
local function reachable(walk: Walk, points: { Vec2 }, index: number, radius: number): number
	local slow: { boolean } = {}
	local allSlow = true
	local last = math.min(#points, index + LOOK_AHEAD)
	for ahead = index, last do
		allSlow = allSlow and RoomWalkRules.isSlowAt(walk, points[ahead].x, points[ahead].z)
		slow[ahead] = allSlow
	end
	for ahead = last, index + 2, -1 do
		if RoomWalkRules.lineClear(walk, points[index], points[ahead], radius, slow[ahead]) then
			return ahead
		end
	end
	return index + 1
end

-- Drops turns that can be walked straight past.
local function smooth(walk: Walk, points: { Vec2 }, radius: number): { Vec2 }
	local route: { Vec2 } = {}
	local index = 1
	while index < #points do
		index = reachable(walk, points, index, radius)
		table.insert(route, points[index])
	end
	return route
end

-- Returns the points to walk through and where the walk ends. A destination in a wall or
-- pit moves to the nearest open square.
function RoomRouteRules.plan(walk: Walk, from: Vec2, to: Vec2, settings: Settings): ({ Vec2 }, Vec2)
	local goal = RoomWalkRules.nearestOpen(walk, to, settings.radius)
	local squares = RoomSearchRules.find(walk, from, goal, settings.slowCost)
	if not squares then
		return { from }, from
	end
	-- The last square centre is replaced by the exact destination.
	local points = { from }
	for index = 1, #squares - 1 do
		table.insert(points, squares[index])
	end
	table.insert(points, goal)
	return smooth(walk, points, settings.radius), goal
end

-- Returns a function giving (next point, destination) for each frame of a walk.
function RoomRouteRules.follower(walk: Walk, settings: Settings): Steer
	local route: { Vec2 } = {}
	local goal: Vec2 = { x = 0, z = 0 }
	local lastFrom: Vec2? = nil
	local lastTo: Vec2? = nil

	return function(from: Vec2, to: Vec2): (Vec2, Vec2)
		local moved = lastTo == nil or distance(lastTo :: Vec2, to) > settings.reach
		if moved or distance(lastFrom :: Vec2, from) > settings.replan then
			route, goal = RoomRouteRules.plan(walk, { x = from.x, z = from.z }, to, settings)
			-- The caller may now aim at the adjusted destination; that is not a new walk.
			lastTo = { x = goal.x, z = goal.z }
		end
		lastFrom = { x = from.x, z = from.z }
		while #route > 1 and distance(from, route[1]) <= settings.reach do
			table.remove(route, 1)
		end
		return route[1] or goal, goal
	end
end

return RoomRouteRules
