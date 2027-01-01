--!strict
-- Layer 3 (Server Composition Root): loads content, spawns the active dungeon and wires the
-- encounter into Player and RunService events.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local DungeonConfig = require(ReplicatedStorage.Shared.Data.DungeonConfig)

local CombatFolder = script.Parent.Combat
local EncounterService = require(CombatFolder.EncounterService)
local RemoteRegistry = require(CombatFolder.RemoteRegistry)
local ContentLoader = require(script.Parent.Enemies.ContentLoader)
local EnemySpawner = require(script.Parent.Enemies.EnemySpawner)
local Logger = require(script.Parent.Shared.Logger)
local DevMenuService = require(script.Parent.Dev.DevMenuService)

-- Info-level diagnostics only in Studio; warnings and errors always show.
Logger.setVerbose(RunService:IsStudio())

local remotes = RemoteRegistry.create()
local encounter = EncounterService.new(remotes.combatFeedback)

local content = ContentLoader.load(DungeonConfig.ActiveEra)

-- In Studio the test menu decides what to load; otherwise the active dungeon spawns now.
if DevMenuService.isEnabled() then
	DevMenuService.start(encounter, content)
else
	-- The seed is logged so any run can be reproduced.
	local seed = os.time()
	local spawned = EnemySpawner.spawnDungeon(encounter, content, DungeonConfig.ActiveDungeon, seed)
	Logger.info("CombatServer", "dungeon spawned", {
		dungeon = DungeonConfig.ActiveDungeon,
		seed = seed,
		enemies = spawned,
	})
end

for _, existingPlayer in ipairs(Players:GetPlayers()) do
	encounter:addPlayer(existingPlayer)
end
Players.PlayerAdded:Connect(function(player: Player)
	encounter:addPlayer(player)
end)
Players.PlayerRemoving:Connect(function(player: Player)
	encounter:removePlayer(player)
end)

-- Guarded so one bad tick is logged instead of killing the heartbeat.
RunService.Heartbeat:Connect(function(dt: number)
	Logger.runGuarded("CombatServer", function()
		encounter:step(dt)
	end)
end)

remotes.combatIntent.OnServerEvent:Connect(function(player: Player, intent: unknown, arg: unknown)
	encounter:handleIntent(player, intent, arg)
end)
