--!strict
-- Layer 3 (Server View): turns a checked room into parts. Floors and walls are merged per
-- row; pits and doorway exits get invisible barriers so heroes cannot fall out.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage.Shared
local Config = require(Shared.Data.RoomBuildConfig)
local RoomGeometryShapes = require(Shared.Core.RoomGeometryShapes)
local RoomMapParser = require(Shared.Core.RoomMapParser)
local PartFactory = require(script.Parent.Parent.Dev.TestArena.PartFactory)

local FOLDER_NAME = Config.FolderName
local CELL = Config.CellSize
-- Turns a Cylinder part's axis upright so it reads as a flat disc.
local FLAT_DISC = CFrame.Angles(0, 0, math.rad(90))

local RoomView = {}

local function color(rgb: any): Color3
	return Color3.fromRGB(rgb.r, rgb.g, rgb.b)
end

-- A box over `length` squares of one row, between heights `bottom` and `top`.
local function addRun(folder: Folder, name: string, grid: any, run: any, bottom: number, top: number, rgb: any): Part
	local x, z = RoomGeometryShapes.position(grid, run.col, run.row, CELL)
	local centreX = x + (run.length - 1) * CELL / 2
	local size = Vector3.new(run.length * CELL, top - bottom, CELL)
	local cframe = CFrame.new(centreX, (top + bottom) / 2, z)
	return PartFactory.makePart(folder, name, size, cframe, color(rgb), Enum.Material.SmoothPlastic)
end

-- An invisible blocker; clicks pass through it to whatever is behind.
local function hide(part: Part)
	part.Transparency = 1
	part.CanQuery = false
end

local function addRuns(grid: any, kinds: { [string]: boolean }, build: (any) -> ())
	local runs = RoomGeometryShapes.runs(grid, function(kind)
		return kinds[kind] == true
	end)
	for _, run in ipairs(runs) do
		build(run)
	end
end

-- Two raised strips on every slow square.
local function addRipples(folder: Folder, grid: any, run: any)
	local size = Vector3.new(Config.RippleSize.x, Config.RippleSize.y, Config.RippleSize.z)
	for offset = 0, run.length - 1 do
		local x, z = RoomGeometryShapes.position(grid, run.col + offset, run.row, CELL)
		for _, side in ipairs({ -1, 1 }) do
			local cframe = CFrame.new(x, Config.RippleSize.y / 2, z + side * Config.RippleSpacing / 2)
			local rgb = color(Config.RippleRGB)
			local ripple = PartFactory.makePart(folder, "Ripple", size, cframe, rgb, Enum.Material.Mud, nil, false)
			ripple.CanQuery = false
		end
	end
end

local function buildSurfaces(folder: Folder, grid: any)
	addRuns(grid, { floor = true, door = true }, function(run)
		addRun(folder, "Floor", grid, run, -Config.FloorThickness, 0, Config.FloorRGB)
	end)
	addRuns(grid, { slow = true }, function(run)
		addRun(folder, "SlowFloor", grid, run, -Config.FloorThickness, 0, Config.SlowRGB)
		addRipples(folder, grid, run)
	end)
	addRuns(grid, { wall = true }, function(run)
		addRun(folder, "Wall", grid, run, -Config.FloorThickness, Config.WallHeight, Config.WallRGB)
	end)
	addRuns(grid, { door = true }, function(run)
		local mark = addRun(folder, "Doorway", grid, run, 0, Config.DoorMarkThickness, Config.DoorRGB)
		mark.CanCollide = false
	end)
	addRuns(grid, { pit = true }, function(run)
		addRun(folder, "PitBottom", grid, run, -Config.PitDepth - 1, -Config.PitDepth, Config.PitRGB)
		hide(addRun(folder, "PitBarrier", grid, run, -Config.PitDepth, Config.BarrierHeight, Config.PitRGB))
	end)
end

-- Doors lead nowhere yet, so block the square outside each doorway square.
local function buildExits(folder: Folder, grid: any, doorways: { any })
	for _, doorway in ipairs(doorways) do
		for _, cell in ipairs(doorway.cells) do
			local outside = { col = cell.col + doorway.outX, row = cell.row + doorway.outZ, length = 1 }
			hide(addRun(folder, "ExitBarrier", grid, outside, 0, Config.BarrierHeight, Config.DoorRGB))
		end
	end
end

local function addSpot(folder: Folder, grid: any, spot: any, isRanged: boolean)
	local x, z = RoomGeometryShapes.position(grid, spot.col, spot.row, CELL)
	local thick, width = Config.SpotThickness, Config.SpotSize
	local size = if isRanged then Vector3.new(thick, width, width) else Vector3.new(width, thick, width)
	local cframe = CFrame.new(x, thick, z)
	local marker = PartFactory.makePart(
		folder,
		if isRanged then "RangedSpot" else "MeleeSpot",
		size,
		if isRanged then cframe * FLAT_DISC else cframe,
		color(if isRanged then Config.RangedRGB else Config.MeleeRGB),
		Enum.Material.Neon,
		if isRanged then Enum.PartType.Cylinder else Enum.PartType.Block,
		false
	)
	marker.CanQuery = false
end

-- Removes the built room, if there is one.
function RoomView.clear()
	local existing = Workspace:FindFirstChild(FOLDER_NAME)
	if existing then
		existing:Destroy()
	end
end

-- Replaces any built room with `room`, centred on the world origin.
function RoomView.build(room: any): Folder
	RoomView.clear()
	local baseplate = Workspace:FindFirstChild("Baseplate")
	if baseplate then
		baseplate:Destroy()
	end
	local folder = Instance.new("Folder")
	folder.Name = FOLDER_NAME
	-- The map players' devices use for paths; added before parenting so both arrive together.
	local walkMap = Instance.new("StringValue")
	walkMap.Name = Config.WalkMapName
	walkMap.Value = table.concat(RoomMapParser.rows(room.grid), "\n")
	walkMap.Parent = folder
	folder.Parent = Workspace

	buildSurfaces(folder, room.grid)
	buildExits(folder, room.grid, room.doorways)
	for _, spot in ipairs(room.grid.marks.melee or {}) do
		addSpot(folder, room.grid, spot, false)
	end
	for _, spot in ipairs(room.grid.marks.ranged or {}) do
		addSpot(folder, room.grid, spot, true)
	end
	return folder
end

return RoomView
