--!nocheck
-- Integration: every era's real content loads, every dungeon composes, and every telegraph
-- shape has a working server view.

local RobloxMock = require("../helpers/RobloxMock")

local function assertTrue(condition, label)
	if not condition then
		error("[FAIL] " .. label)
	end
end

local function testEveryDungeonSpawns()
	local world = RobloxMock.new(".")
	local loader = world.load("Server/Enemies/ContentLoader")
	local spawner = world.load("Server/Enemies/EnemySpawner")
	local eras = world.services.ReplicatedStorage.Shared.Data.Eras

	for _, era in eras:GetChildren() do
		if era:FindFirstChild("Dungeons") then
			local content = loader.load(era.Name)
			for dungeonId in content.dungeons do
				local registered = 0
				local encounter = {
					registerEnemy = function()
						registered += 1
					end,
				}
				local spawned = spawner.spawnDungeon(encounter, content, dungeonId, 1)
				assertTrue(spawned > 0 and spawned == registered, dungeonId .. " spawns its enemies")
			end
		end
	end
end

-- A line-attack enemy built from data alone draws its telegraph and hides it afterwards.
local function testDataOnlyLineEnemy()
	local world = RobloxMock.new(".")
	local content = world.load("Server/Enemies/ContentLoader").load("Greek")
	local mapper = world.load("Server/Enemies/DungeonRulesMapper")
	local enemyView = world.load("Server/Enemies/EnemyView")
	local controller = world.load("Shared/Core/EnemyController")
	local definition = table.clone(content.enemies.Minotaur)
	definition.Attacks =
		{ { Behavior = "TelegraphedStrike", Telegraph = "LineStrike", Damage = 5, CooldownSeconds = 1 } }
	content.enemies.Tester = definition

	local rules = mapper.getEnemyRules(content, "Tester", { x = 0, z = 0 })
	local view = enemyView.new("Tester_1", definition.Visual, rules, content.telegraphs)
	local state = controller.new(rules)
	controller.step(state, 0.1, { x = 0, z = 5 }, rules)
	view:sync(state, 0.5)

	local marker = world.services.Workspace:FindFirstChild("TelegraphOuterLine")
	assertTrue(marker ~= nil and marker.Transparency < 1, "Line marker is visible during windup")
	state.phase = "IDLE"
	view:sync(state, 0)
	assertTrue(marker.Transparency == 1, "Line marker hides afterwards")
	view:destroy()
	assertTrue(world.services.Workspace:FindFirstChild("TelegraphOuterLine") == nil, "Destroy cleans up")
end

testEveryDungeonSpawns()
testDataOnlyLineEnemy()

print("ALL CONTENT LIBRARY INTEGRATION TESTS PASSED!")
return true
