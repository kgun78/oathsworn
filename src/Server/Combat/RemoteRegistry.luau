--!strict
-- Layer 3 (Server Infrastructure - Single Responsibility):
-- Creates and returns typed RemoteEvents for Client <-> Server combat communication.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

export type CombatRemotes = {
	combatIntent: RemoteEvent,
	combatFeedback: RemoteEvent,
}

local RemoteRegistry = {}

-- Initializes the `Remotes` folder in ReplicatedStorage (clearing stale instances on reload).
function RemoteRegistry.create(): CombatRemotes
	local existing = ReplicatedStorage:FindFirstChild("Remotes")
	if existing then
		existing:Destroy()
	end

	local folder = Instance.new("Folder")
	folder.Name = "Remotes"
	folder.Parent = ReplicatedStorage

	local intent = Instance.new("RemoteEvent")
	intent.Name = "CombatIntent"
	intent.Parent = folder

	local feedback = Instance.new("RemoteEvent")
	feedback.Name = "CombatFeedback"
	feedback.Parent = folder

	return {
		combatIntent = intent,
		combatFeedback = feedback,
	}
end

return RemoteRegistry
