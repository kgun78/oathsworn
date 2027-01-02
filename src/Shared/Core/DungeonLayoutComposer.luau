--!strict
-- Layer 2 (Core): chains rooms into a dungeon from a seed. It tries rooms, turns, mirror
-- images and doorways in shuffled order and backs up from dead ends, within a fixed number of tries.

-- selene: allow(incorrect_standard_library_use)
local SeededRandom = require("./SeededRandom")
-- selene: allow(incorrect_standard_library_use)
local RoomMapParser = require("./RoomMapParser")
-- selene: allow(incorrect_standard_library_use)
local RoomTurnShapes = require("./RoomTurnShapes")
-- selene: allow(incorrect_standard_library_use)
local DungeonJoinRules = require("./DungeonJoinRules")

type Spot = RoomMapParser.Spot
type Room = RoomTurnShapes.Room
type Doorway = RoomTurnShapes.Doorway
type Join = DungeonJoinRules.Join

export type LayoutRules = {
	sequence: { string },
	soloShapes: { string },
	partyShapes: { string },
	partyFrom: number,
	maxPlacements: number,
	maxRestarts: number,
}
-- A loaded room with the shape and kind its file names.
export type Entry = { name: string, kind: string, shape: string, room: Room }
export type Placement = {
	name: string,
	turns: number,
	mirrored: boolean,
	room: Room, -- The room after mirroring and turning
	origin: DungeonJoinRules.Origin,
	entry: { Spot }, -- Doorway squares to leave open, in the room's own columns and rows
	exit: { Spot },
}
export type Result = { ok: boolean, code: string?, data: { Placement }?, message: string? }

-- One way a room could be added: how it lies, where, and through which doorway.
type Option = {
	turns: number,
	mirrored: boolean,
	room: Room,
	origin: DungeonJoinRules.Origin,
	join: Join?,
	door: Doorway?,
}
type Search = {
	library: { Entry },
	sequence: { string },
	shapes: { string },
	roll: SeededRandom.Roll,
	tries: number, -- Placements left before starting over
	chain: { Placement },
	occupied: DungeonJoinRules.Occupied,
	used: { [string]: boolean },
	exit: Doorway?, -- The doorway the next room must meet
}

-- The eight ways a room can lie: four turns, each plain or mirrored.
local ORIENTATIONS: { { turns: number, mirrored: boolean } } = {}
for turns = 0, 3 do
	table.insert(ORIENTATIONS, { turns = turns, mirrored = false })
	table.insert(ORIENTATIONS, { turns = turns, mirrored = true })
end

local DungeonLayoutComposer = {}

-- The rooms that may fill a step: combat rooms are limited to the party's shapes.
local function pool(library: { Entry }, kind: string, shapes: { string }): { Entry }
	local allowed: { [string]: boolean } = {}
	for _, shape in ipairs(shapes) do
		allowed[shape] = true
	end
	local found: { Entry } = {}
	for _, entry in ipairs(library) do
		if entry.kind == kind and (kind ~= "Combat" or allowed[entry.shape]) then
			table.insert(found, entry)
		end
	end
	return found
end

-- Every way to put `item` after the last room: which way round, and which doorway leads in.
local function options(search: Search, item: Entry): { Option }
	local previous: Placement? = search.chain[#search.chain]
	local found: { Option } = {}
	for _, way in ipairs(SeededRandom.shuffled(ORIENTATIONS, search.roll)) do
		local turns, mirrored = way.turns, way.mirrored
		local room = RoomTurnShapes.turn(item.room, turns, mirrored)
		if not previous then
			table.insert(found, { turns = turns, mirrored = mirrored, room = room, origin = { col = 0, row = 0 } })
		else
			for _, doorway in ipairs(room.doorways) do
				local join = DungeonJoinRules.join(search.exit :: Doorway, previous.origin, doorway)
				if join then
					table.insert(found, {
						turns = turns,
						mirrored = mirrored,
						room = room,
						origin = join.origin,
						join = join,
						door = doorway,
					})
				end
			end
		end
	end
	return found
end

local extend: (search: Search, step: number) -> boolean

-- Adds one option to the chain, then tries each of its other doorways as the way on.
local function tryOption(search: Search, step: number, item: Entry, option: Option): boolean
	if not DungeonJoinRules.fits(search.occupied, option.room.grid, option.origin) then
		return false
	end
	search.tries -= 1
	local placement: Placement = {
		name = item.name,
		turns = option.turns,
		mirrored = option.mirrored,
		room = option.room,
		origin = option.origin,
		entry = if option.join then option.join.entry else {},
		exit = {},
	}
	local previous: Placement? = search.chain[#search.chain]
	if previous and option.join then
		previous.exit = option.join.exit
	end
	table.insert(search.chain, placement)
	if step == #search.sequence then
		return true
	end
	DungeonJoinRules.mark(search.occupied, option.room.grid, option.origin, true)
	search.used[item.name] = true
	for _, doorway in ipairs(SeededRandom.shuffled(option.room.doorways, search.roll)) do
		if doorway ~= option.door then
			search.exit = doorway
			if extend(search, step + 1) then
				return true
			end
		end
	end
	search.used[item.name] = nil
	DungeonJoinRules.mark(search.occupied, option.room.grid, option.origin, false)
	table.remove(search.chain)
	return false
end

function extend(search: Search, step: number): boolean
	local exit = search.exit
	local candidates = pool(search.library, search.sequence[step], search.shapes)
	for _, item in ipairs(SeededRandom.shuffled(candidates, search.roll)) do
		if not search.used[item.name] then
			for _, option in ipairs(options(search, item)) do
				if search.tries <= 0 then
					return false
				end
				if tryOption(search, step, item, option) then
					return true
				end
				search.exit = exit
			end
		end
	end
	return false
end

-- The same library, seed and party size give the same result.
function DungeonLayoutComposer.compose(library: { Entry }, seed: number, partySize: number, rules: LayoutRules): Result
	local shapes = if partySize >= rules.partyFrom then rules.partyShapes else rules.soloShapes
	local roll = SeededRandom.new(seed)
	for _ = 1, rules.maxRestarts do
		local search: Search = {
			library = library,
			sequence = rules.sequence,
			shapes = shapes,
			roll = roll,
			tries = rules.maxPlacements,
			chain = {},
			occupied = {},
			used = {},
		}
		if extend(search, 1) then
			return { ok = true, data = search.chain }
		end
	end
	return { ok = false, code = "NO_LAYOUT", message = "these rooms cannot be chained into a dungeon" }
end

return DungeonLayoutComposer
