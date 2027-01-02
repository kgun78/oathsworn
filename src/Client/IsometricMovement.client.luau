--!strict
-- Layer 3 (Client Composition Root): wires the character and render loop to the movement
-- adapters in `Movement/`. It holds no movement logic of its own.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CombatConfig = require(Shared:WaitForChild("Data"):WaitForChild("CombatConfig"))

local MovementFolder = script.Parent:WaitForChild("Movement")
local HeroMovementAdapter = require(MovementFolder:WaitForChild("HeroMovementAdapter"))
local MovementIntentAdapter = require(MovementFolder:WaitForChild("MovementIntentAdapter"))

local localPlayer = Players.LocalPlayer
local hero = HeroMovementAdapter.new()

local function bindCharacter(character: Model)
	hero:bind(character)
end

if localPlayer.Character then
	bindCharacter(localPlayer.Character)
end
localPlayer.CharacterAdded:Connect(bindCharacter)

RunService.RenderStepped:Connect(function(dt: number)
	hero:step(dt)
end)

-- Connect movement remotes asynchronously so camera/movement never stall on startup.
-- Folder/remote names come from CombatConfig so client and server cannot drift after a rename.
task.spawn(function()
	local remotes = ReplicatedStorage:WaitForChild(CombatConfig.RemotesFolderName)
	local remote = remotes:WaitForChild(CombatConfig.CombatIntentName) :: RemoteEvent
	MovementIntentAdapter.start(hero, remote)
end)
