--!strict
-- Layer 3 (Client Composition Root - Studio only): shows the test menu and sends the chosen
-- scene to the server. It does nothing in a published game.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CombatConfig = require(Shared.Data.CombatConfig)
local DevMenuConfig = require(Shared.Data.DevMenuConfig)

if not (RunService:IsStudio() and DevMenuConfig.Enabled) then
	return
end

local TestMenuPanel = require(script.Parent:WaitForChild("DevMenu"):WaitForChild("TestMenuPanel"))

local remotes = ReplicatedStorage:WaitForChild(CombatConfig.RemotesFolderName)
local remote = remotes:WaitForChild(DevMenuConfig.RemoteName) :: RemoteEvent

-- Every file in `Data/Rooms` is offered; the server checks it when picked.
local rooms = {}
for _, module in ipairs((Shared :: any).Data.Rooms:GetChildren()) do
	table.insert(rooms, module.Name)
end
table.sort(rooms)

local panel = TestMenuPanel.new(Players.LocalPlayer:WaitForChild("PlayerGui"), rooms, function(request)
	remote:FireServer(request)
end)

remote.OnClientEvent:Connect(function(reply: any)
	panel:setStatus(reply.message)
end)
