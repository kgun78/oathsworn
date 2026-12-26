--!strict
-- Layer 3 (Server Composition Root): Wires RemoteRegistry, EncounterService,
-- and active enemy rigs into Roblox Player and RunService lifecycle events.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local EnemyConfig = require(ReplicatedStorage.Shared.Data.EnemyConfig)
local SlamBehavior = require(ReplicatedStorage.Shared.Core.Behaviors.SlamBehavior)

local CombatFolder = script.Parent.Combat
local CombatRulesMapper = require(CombatFolder.CombatRulesMapper)
local EncounterService = require(CombatFolder.EncounterService)
local MinotaurRig = require(CombatFolder.Rigs.MinotaurRig)
local RemoteRegistry = require(CombatFolder.RemoteRegistry)

local remotes = RemoteRegistry.create()
local encounter = EncounterService.new(remotes.combatFeedback)

-- Register the Temple Minotaur in the Dev Test Arena using mapped camelCase rules.
local minotaurId = "TempleMinotaur"
local minotaurRules = CombatRulesMapper.getDefaultEnemyRules()
local minotaurRig = MinotaurRig.new(minotaurId, minotaurRules.spawnPos)
encounter:registerEnemy(minotaurId, EnemyConfig.Name, minotaurRules, minotaurRig, SlamBehavior)

for _, existingPlayer in ipairs(Players:GetPlayers()) do
	encounter:addPlayer(existingPlayer)
end
Players.PlayerAdded:Connect(function(player: Player)
	encounter:addPlayer(player)
end)
Players.PlayerRemoving:Connect(function(player: Player)
	encounter:removePlayer(player)
end)

RunService.Heartbeat:Connect(function(dt: number)
	encounter:step(dt)
end)

remotes.combatIntent.OnServerEvent:Connect(function(player: Player, intent: unknown, arg: unknown)
	encounter:handleIntent(player, intent, arg)
end)
