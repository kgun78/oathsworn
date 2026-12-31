--!strict
-- Layer 2 (Core): turns a dungeon's rules and a run seed into concrete enemy placements.
-- The same seed always produces the same dungeon.

export type Vec2 = { x: number, z: number }

export type SpawnRules = {
	enemyId: string?, -- Fixed spawn
	position: Vec2?,
	pool: { string }?, -- Random spawns
	count: number?,
	positions: { Vec2 }?,
	boss: boolean?,
}

export type DungeonRules = { id: string, rooms: { { id: string, spawns: { SpawnRules } } } }

export type Placement = {
	instanceId: string,
	enemyId: string,
	roomId: string,
	position: Vec2,
	boss: boolean,
}

export type Result = { ok: boolean, code: string?, data: { Placement }?, message: string? }

-- Park-Miller minimal standard generator; the products stay exact in doubles.
local MODULUS = 2147483647
local MULTIPLIER = 48271
local WARMUP_STEPS = 3 -- Decorrelates nearby seeds

local EncounterComposer = {}

local function createRng(seed: number): (number) -> number
	local state = math.floor(math.abs(seed)) % (MODULUS - 1) + 1
	for _ = 1, WARMUP_STEPS do
		state = (state * MULTIPLIER) % MODULUS
	end
	-- Returns an integer from 1 to `count`.
	return function(count: number): number
		state = (state * MULTIPLIER) % MODULUS
		return state % count + 1
	end
end

local function spawnProblem(spawn: SpawnRules, isEnemy: (string) -> boolean): string?
	local pool, count, positions = spawn.pool, spawn.count, spawn.positions
	if spawn.enemyId then
		if not spawn.position then
			return "fixed spawn needs a position"
		end
		return if isEnemy(spawn.enemyId) then nil else "unknown enemy " .. spawn.enemyId
	end
	if not pool or #pool == 0 or not count or not positions then
		return "random spawn needs a pool, count and positions"
	end
	if #positions < count then
		return "fewer positions than count"
	end
	for _, enemyId in ipairs(pool) do
		if not isEnemy(enemyId) then
			return "unknown enemy " .. enemyId
		end
	end
	return nil
end

local function addPlacement(list: { Placement }, roomId: string, enemyId: string, position: Vec2, boss: boolean?)
	table.insert(list, {
		instanceId = string.format("%s_%d_%s", roomId, #list + 1, enemyId),
		enemyId = enemyId,
		roomId = roomId,
		position = { x = position.x, z = position.z },
		boss = boss == true,
	})
end

local function addSpawn(list: { Placement }, roomId: string, spawn: any, roll: (number) -> number)
	if spawn.enemyId then
		addPlacement(list, roomId, spawn.enemyId, spawn.position, spawn.boss)
		return
	end
	for slot = 1, spawn.count do
		addPlacement(list, roomId, spawn.pool[roll(#spawn.pool)], spawn.positions[slot], spawn.boss)
	end
end

function EncounterComposer.compose(dungeon: DungeonRules, seed: number, isEnemy: (string) -> boolean): Result
	local roll = createRng(seed)
	local placements: { Placement } = {}
	for _, room in ipairs(dungeon.rooms) do
		for _, spawn in ipairs(room.spawns) do
			local problem = spawnProblem(spawn, isEnemy)
			if problem then
				local message = string.format("%s/%s: %s", dungeon.id, room.id, problem)
				return { ok = false, code = "INVALID_DUNGEON", message = message }
			end
			addSpawn(placements, room.id, spawn, roll)
		end
	end
	return { ok = true, data = placements }
end

return EncounterComposer
