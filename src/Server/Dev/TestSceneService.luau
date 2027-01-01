--!strict
-- Layer 3 (Server Service): swaps what is being tested. It clears the old room, courtyard
-- and enemies, builds the new scene and moves the heroes there.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local DevMenuConfig = require(Shared.Data.DevMenuConfig)
local DungeonConfig = require(Shared.Data.DungeonConfig)
local RoomBuildConfig = require(Shared.Data.RoomBuildConfig)
local RoomGeometryShapes = require(Shared.Core.RoomGeometryShapes)

local Server = script.Parent.Parent
local CourtyardScene = require(Server.Worlds.Dev.TestArena.CourtyardScene)
local RoomLoader = require(Server.Worlds.Rooms.RoomLoader)
local RoomView = require(Server.Worlds.Rooms.RoomView)
local EnemySpawner = require(Server.Enemies.EnemySpawner)
local HeroPlacer = require(script.Parent.HeroPlacer)
local Logger = require(Server.Shared.Logger)

export type Request = { scene: string, room: string?, enemies: boolean, invincible: boolean, seed: number? }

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

-- Returns (ok, message for the menu). A bad room leaves the current scene alone.
function TestSceneService.show(self: TestSceneService, request: Request): (boolean, string)
	local name = request.room
	local message: string
	if request.scene == "Courtyard" then
		message = showCourtyard(self, request)
	elseif request.scene == "Room" and name then
		local result = RoomLoader.load(name)
		local room = result.data
		if not room then
			return false, result.message or name
		end
		reset(self, request, false)
		RoomView.build(room)
		local col, row = RoomGeometryShapes.startSquare(room)
		local x, z = RoomGeometryShapes.position(room.grid, col, row, RoomBuildConfig.CellSize)
		self.start = { x = x, z = z }
		message = name
	else
		return false, "unknown scene"
	end
	HeroPlacer.placeAll(self.start)
	self.encounter:restorePlayers()
	return true, DevMenuConfig.Text.Loaded .. message
end

return TestSceneService
