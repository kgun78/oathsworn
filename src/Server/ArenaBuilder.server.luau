--!strict
-- Layer 3 (Server Composition Root - Dev Sandbox Only):
-- Boots the private combat test arena in Roblox Studio without exposing it in public Hub/Dungeon registries.

local RunService = game:GetService("RunService")

-- Guard: prevent the private test arena from auto-loading in published public servers.
if not RunService:IsStudio() then
	return
end

local TestArena = script.Parent.Worlds.Dev.TestArena
local CourtyardGeometry = require(TestArena.CourtyardGeometry)
local TempleLighting = require(TestArena.TempleLighting)
local WaystoneBuilder = require(TestArena.WaystoneBuilder)

TempleLighting.apply()
local zoneFolder = CourtyardGeometry.build()
WaystoneBuilder.build(zoneFolder)
