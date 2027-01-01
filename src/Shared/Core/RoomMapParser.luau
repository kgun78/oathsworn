--!strict
-- Layer 2 (Core): turns a room's text map into a grid of cells and a list of marked spots.
-- It only reads characters; `RoomMapRules` decides whether the room is a good one.

export type CellKind = "wall" | "floor" | "slow" | "pit" | "void" | "door"

-- 1-based column and row, as a person counts them in the text file.
export type Spot = { col: number, row: number }

export type RoomGrid = {
	name: string,
	width: number,
	height: number,
	cells: { { CellKind } }, -- cells[row][col]
	marks: { [string]: { Spot } }, -- "melee", "ranged", "hero", "rest", or a legend letter
}

export type Result = { ok: boolean, data: RoomGrid?, message: string? }

-- Reserved letters (docs/DUNGEON_DESIGN.md). They never change meaning.
local CELLS: { [string]: CellKind } = {
	["#"] = "wall",
	["."] = "floor",
	[" "] = "void",
	["D"] = "door",
	["~"] = "pit",
	[","] = "slow",
	["M"] = "floor",
	["R"] = "floor",
	["H"] = "floor",
	["*"] = "floor",
}

local MARKS: { [string]: string } = { M = "melee", R = "ranged", H = "hero", ["*"] = "rest" }

local RoomMapParser = {}

local function addMark(grid: RoomGrid, mark: string, col: number, row: number)
	local list = grid.marks[mark] or {}
	grid.marks[mark] = list
	table.insert(list, { col = col, row = row })
end

-- A room's own legend letters are floor unless they say `Blocks = true`.
local function readCell(grid: RoomGrid, letter: string, col: number, row: number, legend: any): CellKind?
	local kind = CELLS[letter]
	if kind then
		local mark = MARKS[letter]
		if mark then
			addMark(grid, mark, col, row)
		end
		return kind
	end
	local entry = legend[letter]
	if not entry then
		return nil
	end
	addMark(grid, letter, col, row)
	return if entry.Blocks then "wall" else "floor"
end

local function fail(name: string, message: string): Result
	return { ok = false, message = name .. ": " .. message }
end

-- Parses the first level of `room`. Every row must be the same length.
function RoomMapParser.parse(name: string, room: any): Result
	local rows: { string }? = room.Levels and room.Levels[1]
	if not rows or #rows == 0 then
		return fail(name, "the room has no map (Levels is empty)")
	end
	local legend = room.Legend or {}
	local grid: RoomGrid = { name = name, width = #rows[1], height = #rows, cells = {}, marks = {} }
	for row, text in ipairs(rows) do
		if #text ~= grid.width then
			return fail(name, string.format("row %d is %d wide, but row 1 is %d", row, #text, grid.width))
		end
		local cells: { CellKind } = {}
		for col = 1, grid.width do
			local letter = string.sub(text, col, col)
			local kind = readCell(grid, letter, col, row, legend)
			if not kind then
				return fail(name, string.format("row %d, column %d: unknown letter '%s'", row, col, letter))
			end
			table.insert(cells, kind)
		end
		table.insert(grid.cells, cells)
	end
	return { ok = true, data = grid }
end

local LETTERS: { [CellKind]: string } = { wall = "#", floor = ".", slow = ",", pit = "~", void = " ", door = "D" }

-- The grid as text rows again (kinds only, no spots), for sending to a player's device.
function RoomMapParser.rows(grid: RoomGrid): { string }
	local rows: { string } = {}
	for row, cells in ipairs(grid.cells) do
		local letters: { string } = {}
		for col, kind in ipairs(cells) do
			letters[col] = LETTERS[kind]
		end
		rows[row] = table.concat(letters)
	end
	return rows
end

-- The kind of a cell; anything off the map counts as outside the room.
function RoomMapParser.cellAt(grid: RoomGrid, col: number, row: number): CellKind
	local cells = grid.cells[row]
	return cells and cells[col] or "void"
end

return RoomMapParser
