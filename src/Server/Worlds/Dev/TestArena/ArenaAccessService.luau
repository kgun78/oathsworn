--!strict
-- Layer 3 (Server Service): decides whether the dev test arena gets built. Studio always
-- builds it. A published game builds it only when `ArenaConfig.LoadForOwnerWhenPublished`
-- is on and the game's owner joins. The arena is part of the shared world, so anyone else
-- in the owner's server sees it too: keep the published game private.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local ArenaConfig = require(ReplicatedStorage.Shared.Data.ArenaConfig)

local ArenaAccessService = {}

-- Group-owned games have no single owning player, so they never match.
local function isOwner(player: Player): boolean
	return game.CreatorType == Enum.CreatorType.User and player.UserId == game.CreatorId
end

-- Calls `build` at most once, as soon as the rules above allow it.
function ArenaAccessService.start(build: () -> ())
	if RunService:IsStudio() then
		build()
		return
	end
	if not ArenaConfig.LoadForOwnerWhenPublished then
		return
	end
	local isBuilt = false
	local function consider(player: Player)
		if isBuilt or not isOwner(player) then
			return
		end
		isBuilt = true
		build()
	end
	Players.PlayerAdded:Connect(consider)
	-- The owner may have joined before this script ran.
	for _, player in Players:GetPlayers() do
		consider(player)
	end
end

return ArenaAccessService
