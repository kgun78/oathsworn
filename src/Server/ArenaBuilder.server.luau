--!strict
-- Layer 3 (Server Composition Root - Dev Sandbox Only):
-- Boots the private combat test arena without exposing it in public Hub/Dungeon registries.
-- `ArenaAccessService` decides when it may load. In Studio the test menu builds it instead.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local DevMenuConfig = require(ReplicatedStorage.Shared.Data.DevMenuConfig)

local TestArena = script.Parent.Worlds.Dev.TestArena
local ArenaAccessService = require(TestArena.ArenaAccessService)
local CourtyardScene = require(TestArena.CourtyardScene)

if not (RunService:IsStudio() and DevMenuConfig.Enabled) then
	ArenaAccessService.start(CourtyardScene.build)
end
