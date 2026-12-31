--!strict
-- Layer 3 (Server Composition Root - Dev Sandbox Only):
-- Boots the private combat test arena without exposing it in public Hub/Dungeon registries.
-- `ArenaAccessService` decides when it may load.

local TestArena = script.Parent.Worlds.Dev.TestArena
local ArenaAccessService = require(TestArena.ArenaAccessService)
local CourtyardGeometry = require(TestArena.CourtyardGeometry)
local TempleLighting = require(TestArena.TempleLighting)
local WaystoneBuilder = require(TestArena.WaystoneBuilder)

ArenaAccessService.start(function()
	TempleLighting.apply()
	local zoneFolder = CourtyardGeometry.build()
	WaystoneBuilder.build(zoneFolder)
end)
