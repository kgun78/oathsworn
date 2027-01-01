--!nocheck
-- Test helper: boots the real combat server inside `RobloxMock` with one player, so specs can
-- send intents and step the heartbeat exactly as a live server would receive them.

local RobloxMock = require("./RobloxMock")

local CombatWorld = {}

-- Adds a player whose character stands at (x, z) and fires PlayerAdded.
local function addPlayer(world, userId, x, z)
	local player = world.newInstance("Player")
	player.UserId = userId

	local character = world.newInstance("Model")
	local root = world.newInstance("Part")
	root.Name = "HumanoidRootPart"
	root.Position = world.types.Vector3.new(x, 3, z)
	root.Parent = character
	local humanoid = world.newInstance("Humanoid")
	humanoid.Parent = character
	player.Character = character

	world.services.Players.PlayerAdded:Fire(player)
	return { instance = player, root = root, humanoid = humanoid }
end

function CombatWorld.new()
	local world = RobloxMock.new(".")
	-- These specs fight the dungeon spawned at boot, so the Studio test menu is off.
	world.load("Shared/Data/DevMenuConfig").Enabled = false
	world.load("Server/CombatServer")
	local remotes = world.services.ReplicatedStorage:FindFirstChild("Remotes")
	local session = { world = world, feedback = remotes:FindFirstChild("CombatFeedback").Sent }
	local player = addPlayer(world, 1001, 0, 40)
	session.player = player

	-- Teleports the player character on the ground plane.
	function session.moveTo(x, z)
		player.root.Position = world.types.Vector3.new(x, 3, z)
	end

	function session.send(intent, argument)
		remotes:FindFirstChild("CombatIntent").OnServerEvent:Fire(player.instance, intent, argument)
	end

	function session.step(dt)
		world.services.RunService.Heartbeat:Fire(dt)
	end

	-- The newest snapshot sent to the client.
	function session.latest()
		local entry = session.feedback[#session.feedback]
		return entry and entry[2]
	end

	-- The 3D model of the first enemy in the workspace.
	function session.enemyModel()
		for _, child in world.services.Workspace:GetChildren() do
			if child:GetAttribute("EnemyId") then
				return child
			end
		end
		return nil
	end

	return session
end

return CombatWorld
