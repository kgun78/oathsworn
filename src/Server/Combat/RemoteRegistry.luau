--!strict
-- Layer 3 (Server Infrastructure - Single Responsibility):
-- Creates and returns typed RemoteEvents for Client <-> Server combat communication.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CombatConfig = require(ReplicatedStorage.Shared.Data.CombatConfig)

export type CombatRemotes = {
	combatIntent: RemoteEvent,
	combatFeedback: RemoteEvent,
}

local RemoteRegistry = {}

-- Initializes the shared Remotes folder in ReplicatedStorage (clearing stale instances on reload).
-- All instance names come from CombatConfig so Client consumers can look up the exact same keys.
function RemoteRegistry.create(): CombatRemotes
	local existing = ReplicatedStorage:FindFirstChild(CombatConfig.RemotesFolderName)
	if existing then
		existing:Destroy()
	end

	local folder = Instance.new("Folder")
	folder.Name = CombatConfig.RemotesFolderName
	folder.Parent = ReplicatedStorage

	local intent = Instance.new("RemoteEvent")
	intent.Name = CombatConfig.CombatIntentName
	intent.Parent = folder

	local feedback = Instance.new("RemoteEvent")
	feedback.Name = CombatConfig.CombatFeedbackName
	feedback.Parent = folder

	return {
		combatIntent = intent,
		combatFeedback = feedback,
	}
end

return RemoteRegistry
