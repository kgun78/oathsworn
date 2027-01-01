--!nocheck
-- Integration: every real room loads and builds, and the Studio test menu swaps scenes.

local RobloxMock = require("../helpers/RobloxMock")

local function assertTrue(condition, label)
	if not condition then
		error("[FAIL] " .. label)
	end
end

local function testEveryRoomLoadsAndBuilds()
	local world = RobloxMock.new(".")
	local loader = world.load("Server/Worlds/Rooms/RoomLoader")
	local view = world.load("Server/Worlds/Rooms/RoomView")
	local rooms = world.services.ReplicatedStorage.Shared.Data.Rooms:GetChildren()
	assertTrue(#rooms >= 3, "the starter rooms exist")
	for _, module in rooms do
		local result = loader.load(module.Name)
		assertTrue(result.ok, tostring(result.message))
		local folder = view.build(result.data)
		assertTrue(folder:FindFirstChild("Floor") ~= nil, module.Name .. " has a floor")
		assertTrue(folder:FindFirstChild("ExitBarrier") ~= nil, module.Name .. " blocks its exits")
	end
	assertTrue(not loader.load("NoSuchRoom").ok, "a missing room is reported")
end

-- Boots the real server in Studio with the menu on, and one player.
local function newMenuWorld()
	local world = RobloxMock.new(".")
	world.load("Server/CombatServer")
	local player = world.newInstance("Player")
	player.UserId = 1
	player.Character = world.newInstance("Model")
	world.services.Players.GetPlayers = function()
		return { player }
	end
	local remote = world.services.ReplicatedStorage.Remotes.DevMenu
	local function send(payload)
		remote.OnServerEvent:Fire(player, payload)
		return remote.Sent[#remote.Sent][2]
	end
	local function enemies()
		local count = 0
		for _, child in world.services.Workspace:GetChildren() do
			if child:GetAttribute("EnemyId") then
				count += 1
			end
		end
		return count
	end
	return world, player, send, enemies
end

local function testMenuSwapsScenes()
	local world, player, send, enemies = newMenuWorld()
	local workspace = world.services.Workspace
	assertTrue(enemies() == 0, "nothing spawns until chosen")

	local reply = send({ scene = "Courtyard", enemies = true })
	assertTrue(reply.ok, reply.message)
	assertTrue(enemies() == 1 and workspace:FindFirstChild("GreekTempleArena") ~= nil, "Minotaur arrives")

	assertTrue(send({ scene = "Room", room = "PillarHallRoom" }).ok, "room loads")
	assertTrue(enemies() == 0, "enemies are removed")
	assertTrue(workspace:FindFirstChild("GreekTempleArena") == nil, "courtyard is removed")
	assertTrue(workspace:FindFirstChild("TestRoom") ~= nil, "room is built")
	assertTrue(player.Character.Pivot ~= nil, "the hero is moved")

	assertTrue(not send({ scene = "Room", room = "Nope" }).ok, "a bad room is refused")
	assertTrue(workspace:FindFirstChild("TestRoom") ~= nil, "and the scene is left alone")

	local reply = send({ scene = "Dungeon", seed = 7 })
	assertTrue(reply.ok and string.find(reply.message, "7") ~= nil, reply.message)
	assertTrue(workspace:FindFirstChild("TestRoom") ~= nil, "dungeon is built")

	assertTrue(send({ scene = "Courtyard", enemies = false }).ok, "courtyard again")
	assertTrue(enemies() == 0 and workspace:FindFirstChild("TestRoom") == nil, "empty courtyard")
end

-- A published game creates no test remote, even with the setting left on.
local function testPublishedGameHasNoMenu()
	local world = RobloxMock.new(".")
	world.services.RunService.IsStudio = function()
		return false
	end
	world.load("Server/CombatServer")
	local remotes = world.services.ReplicatedStorage.Remotes
	assertTrue(remotes:FindFirstChild("DevMenu") == nil, "no test remote")
end

local function testClientMenuSendsARequest()
	local world = RobloxMock.new(".")
	local remotes = world.newInstance("Folder")
	remotes.Name = "Remotes"
	remotes.Parent = world.services.ReplicatedStorage
	local remote = world.newInstance("RemoteEvent")
	remote.Name = "DevMenu"
	remote.Parent = remotes
	local player = world.newInstance("Player")
	local gui = world.newInstance("PlayerGui")
	gui.Name = "PlayerGui"
	gui.Parent = player
	world.services.Players.LocalPlayer = player
	world.load("Client/TestMenu")

	local panel = gui.OathswornTestMenu.TestMenu
	local dropdown = panel.SceneDropdown
	local list = panel.SceneList
	dropdown.Activated:Fire()
	assertTrue(list.Visible, "the list opens")
	for _, row in list:GetChildren() do
		if row.Text == "Room: PillarHall" then
			row.Activated:Fire()
		end
	end
	assertTrue(remote.Sent[1][1].room == "PillarHallRoom", "the room is requested")
	assertTrue(not list.Visible, "picking closes the list")
	assertTrue(string.find(dropdown.Text, "PillarHall") ~= nil, "the choice is shown")
end

testEveryRoomLoadsAndBuilds()
testMenuSwapsScenes()
testPublishedGameHasNoMenu()
testClientMenuSendsARequest()

print("ALL TEST MENU INTEGRATION TESTS PASSED!")
return true
