--!nocheck
-- Integration: when the dev test arena is allowed to build.

local RobloxMock = require("../helpers/RobloxMock")

local OWNER_ID = 100

local function newServerWorld(isStudio, isSettingOn)
	local world = RobloxMock.new(".")
	world.services.RunService.IsStudio = function()
		return isStudio
	end
	world.game.CreatorId = OWNER_ID
	world.game.CreatorType = world.types.Enum.CreatorType.User
	world.load("Shared/Data/ArenaConfig").LoadForOwnerWhenPublished = isSettingOn

	local builds = { count = 0 }
	local function start()
		world.load("Server/Worlds/Dev/TestArena/ArenaAccessService").start(function()
			builds.count += 1
		end)
	end
	local function join(userId)
		world.services.Players.PlayerAdded:Fire({ UserId = userId })
	end
	return world, builds, start, join
end

local function testStudioAlwaysBuilds()
	local _, builds, start = newServerWorld(true, false)
	start()
	assert(builds.count == 1, "Studio builds at once")
end

local function testPublishedGameStaysEmptyWhenOff()
	local _, builds, start, join = newServerWorld(false, false)
	start()
	join(OWNER_ID)
	assert(builds.count == 0, "Setting off never builds")
end

local function testOnlyTheOwnerTriggersTheBuild()
	local _, builds, start, join = newServerWorld(false, true)
	start()
	join(OWNER_ID + 1)
	assert(builds.count == 0, "Another player does not build it")
	join(OWNER_ID)
	join(OWNER_ID)
	assert(builds.count == 1, "The owner builds it once")
end

local function testOwnerAlreadyInTheServer()
	local world, builds, start = newServerWorld(false, true)
	world.services.Players.GetPlayers = function()
		return { { UserId = OWNER_ID } }
	end
	start()
	assert(builds.count == 1, "An early owner still counts")
end

local function testGroupGamesNeverMatch()
	local world, builds, start, join = newServerWorld(false, true)
	world.game.CreatorType = world.types.Enum.CreatorType.Group
	start()
	join(OWNER_ID)
	assert(builds.count == 0, "A group ID is not a user ID")
end

testStudioAlwaysBuilds()
testPublishedGameStaysEmptyWhenOff()
testOnlyTheOwnerTriggersTheBuild()
testOwnerAlreadyInTheServer()
testGroupGamesNeverMatch()

print("ALL ARENA ACCESS TESTS PASSED!")
return true
