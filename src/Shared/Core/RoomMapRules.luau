--!strict
-- Layer 2 (Core): the one entry point for loading a room. Parses the map, then checks shape,
-- edges, doorways, paths and what each kind of room must contain.

-- selene: allow(incorrect_standard_library_use)
local RoomMapParser = require("./RoomMapParser")
-- selene: allow(incorrect_standard_library_use)
local RoomShapeRules = require("./RoomShapeRules")
-- selene: allow(incorrect_standard_library_use)
local RoomEdgeRules = require("./RoomEdgeRules")
-- selene: allow(incorrect_standard_library_use)
local RoomPathRules = require("./RoomPathRules")

type RoomGrid = RoomMapParser.RoomGrid
export type Room = { grid: RoomGrid, doorways: { RoomEdgeRules.Doorway } }
export type Result = { ok: boolean, data: Room?, message: string? }

-- Doorways each kind needs: combat and rest rooms are passed through.
local MIN_DOORWAYS: { [string]: number } = { Combat = 2, Rest = 2, Start = 1, Boss = 1 }

local RoomMapRules = {}

local function count(grid: RoomGrid, mark: string): number
	local list = grid.marks[mark]
	return if list then #list else 0
end

local function contentProblem(grid: RoomGrid, kind: string, enemies: number): string?
	local spawns = count(grid, "melee") + count(grid, "ranged")
	if kind == "Combat" and spawns ~= enemies then
		return string.format("this shape needs %d enemy spots (M or R), but has %d", enemies, spawns)
	end
	if kind ~= "Combat" and kind ~= "Boss" and spawns > 0 then
		return "only combat and boss rooms may have enemy spots"
	end
	if count(grid, "hero") ~= (if kind == "Start" then 1 else 0) then
		return "a start room needs exactly one H, and other rooms none"
	end
	if (count(grid, "rest") > 0) ~= (kind == "Rest") then
		return "a rest room needs a * and other rooms may not have one"
	end
	return nil
end

-- `config` is RoomShapeConfig. The message always starts with the room's name.
function RoomMapRules.load(name: string, room: any, config: any): Result
	local parsed = RoomMapParser.parse(name, room)
	local grid = parsed.data
	if not grid then
		return { ok = false, message = parsed.message }
	end
	local function fail(problem: string): Result
		return { ok = false, message = name .. ": " .. problem }
	end
	local minDoorways = MIN_DOORWAYS[room.Kind]
	if not minDoorways then
		return fail("Kind must be Combat, Rest, Start or Boss")
	end
	local shapeProblem = RoomShapeRules.problem(grid, room.Shape, config)
	if shapeProblem then
		return fail(shapeProblem)
	end
	local doorways, edgeProblem = RoomEdgeRules.check(grid)
	if not doorways then
		return fail(edgeProblem or "bad edges")
	end
	if #doorways < minDoorways then
		return fail(string.format("a %s room needs at least %d doorways", room.Kind, minDoorways))
	end
	local problem = RoomPathRules.problem(grid) or contentProblem(grid, room.Kind, config.Shapes[room.Shape].Enemies)
	if problem then
		return fail(problem)
	end
	return { ok = true, data = { grid = grid, doorways = doorways } }
end

return RoomMapRules
