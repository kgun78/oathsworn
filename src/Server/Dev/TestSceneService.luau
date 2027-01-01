--!strict
-- Layer 3 (Server Service): swaps what is being tested. It clears the old room, courtyard
-- and enemies, builds the new scene and moves the heroes there.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local DevMenuConfig = require(Shared.Data.DevMenuConfig)
local DungeonConfig = require(Shared.Data.DungeonConfig)
local DungeonLayoutConfig = require(Shared.Data.DungeonLayoutConfig)
local RoomBuildConfig = require(Shared.Data.RoomBuildConfig)
local RoomGeometryShapes = require(Shared.Core.RoomGeometryShapes)

local Server = script.Parent.Parent
local CourtyardScene = require(Server.Worlds.Dev.TestArena.CourtyardScene)
local RoomLoader = require(Server.Worlds.Rooms.RoomLoader)
local RoomView = require(Server.Worlds.Rooms.RoomView)
local DungeonLoader = require(Server.Worlds.Rooms.DungeonLoader)
local EnemySpawner = require(Server.Enemies.EnemySpawner)
local HeroPlacer = require(script.Parent.HeroPlacer)
local Logger = require(Server.Shared.Logger)

export type Request = {
	scene: string,
	room: string?,
	enemies: boolean,
	invincible: boolean,
	party: boolean,
	seed: number?,
}

local TestSceneService = {}
TestSceneService.__index = TestSceneService

export type TestSceneService = typeof(setmetatable(
	{} :: { encounter: any, content: any, start: { x: number, z: number } },
	TestSceneService
))

function TestSceneService.new(encounter: any, content: any): TestSceneService
	return setmetatable({ encounter = encounter, content = content, start = { x = 0, z = 0 } }, TestSceneService)
end

-- Empties the world and applies the toggles that hold for any scene.
local function reset(self: TestSceneService, request: Request, isCourtyard: boolean)
	self.encounter:clearEnemies()
	self.encounter.isInvincible = request.invincible
	-- The Waystone heals by position, so it must be off when it is not built.
	self.encounter.isWaystoneActive = isCourtyard
	RoomView.clear()
	CourtyardScene.clear()
end

local function showCourtyard(self: TestSceneService, request: Request): string
	reset(self, request, true)
	CourtyardScene.build()
	self.start = DevMenuConfig.CourtyardStart
	if request.enemies then
		local seed = request.seed or os.time()
		EnemySpawner.spawnDungeon(self.encounter, self.content, DungeonConfig.ActiveDungeon, seed)
		Logger.info("TestSceneService", "courtyard loaded", { seed = seed })
	end
	return "Courtyard"
end

-- Builds a checked room or dungeon and remembers where heroes start in it.
local function showMap(self: TestSceneService, request: Request, map: any)
	reset(self, request, false)
	RoomView.build(map)
	local col, row = RoomGeometryShapes.startSquare(map)
	local x, z = RoomGeometryShapes.position(map.grid, col, row, RoomBuildConfig.CellSize)
	self.start = { x = x, z = z }
end

-- Returns the name shown in the menu, or nil and what went wrong.
local function showScene(self: TestSceneService, request: Request): (string?, string?)
	if request.scene == "Courtyard" then
		local name = showCourtyard(self, request)
		return name, nil
	elseif request.scene == "Room" and request.room then
		local result = RoomLoader.load(request.room)
		if not result.data then
			return nil, result.message or request.room
		end
		showMap(self, request, result.data)
		return request.room, nil
	elseif request.scene == "Dungeon" then
		local partySize = if request.party then DungeonLayoutConfig.PartyFrom else 1
		local result = DungeonLoader.load(request.seed or os.time(), partySize)
		if not result.data then
			return nil, result.message
		end
		showMap(self, request, result.data)
		return string.format("%s %d", DevMenuConfig.Text.Dungeon, result.seed :: number), nil
	end
	return nil, "unknown scene"
end

-- Returns (ok, message for the menu). A scene that fails leaves the current one alone.
function TestSceneService.show(self: TestSceneService, request: Request): (boolean, string)
	local name, problem = showScene(self, request)
	if not name then
		return false, problem or request.scene
	end
	HeroPlacer.placeAll(self.start)
	self.encounter:restorePlayers()
	return true, DevMenuConfig.Text.Loaded .. name
end

return TestSceneService
