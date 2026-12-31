--!strict
-- Layer 2 (Core): validates enemy and telegraph definitions and indexes them by id, so a
-- broken content file fails at startup with a message naming it.

export type Library = {
	enemies: { [string]: any },
	telegraphs: { [string]: any },
}

export type Context = {
	hasShape: (shape: string) -> boolean,
	hasBehavior: (behaviorId: string) -> boolean,
	hasName: (enemyId: string) -> boolean,
}

export type Result = { ok: boolean, code: string?, data: Library?, message: string? }

local ENEMY_NUMBERS = { "MaxVitality", "AggroRange", "LeashRange", "MoveSpeed", "AttackTriggerRange", "RespawnSeconds" }
local SHAPE_NUMBERS: { [string]: { string } } = {
	Circle = { "Radius", "ForwardOffsetRatio", "WindupSeconds" },
	Line = { "Length", "Width", "WindupSeconds" },
}

local EnemyRegistry = {}

-- Returns the first missing numeric field, or nil.
local function missingNumber(definition: any, fields: { string }): string?
	for _, field in ipairs(fields) do
		if type(definition[field]) ~= "number" then
			return field
		end
	end
	return nil
end

local function telegraphProblem(definition: any, context: Context): string?
	if not context.hasShape(definition.Shape) then
		return "unknown shape " .. tostring(definition.Shape)
	end
	local field = missingNumber(definition, SHAPE_NUMBERS[definition.Shape] or { "WindupSeconds" })
	return if field then "missing number " .. field else nil
end

local function attackProblem(attack: any, library: Library, context: Context): string?
	if not context.hasBehavior(attack.Behavior) then
		return "unknown behavior " .. tostring(attack.Behavior)
	end
	if not library.telegraphs[attack.Telegraph] then
		return "unknown telegraph " .. tostring(attack.Telegraph)
	end
	local field = missingNumber(attack, { "Damage", "CooldownSeconds" })
	return if field then "attack missing number " .. field else nil
end

local function enemyProblem(definition: any, library: Library, context: Context): string?
	local field = missingNumber(definition, ENEMY_NUMBERS)
	if field then
		return "missing number " .. field
	end
	if not context.hasName(definition.Id) then
		return "no display name"
	end
	if type(definition.Visual) ~= "table" then
		return "missing Visual"
	end
	if type(definition.Attacks) ~= "table" or #definition.Attacks == 0 then
		return "needs at least one attack"
	end
	for _, attack in ipairs(definition.Attacks) do
		local problem = attackProblem(attack, library, context)
		if problem then
			return problem
		end
	end
	return nil
end

-- Indexes `definitions` into `target`, stopping at the first problem.
local function index(definitions: { any }, target: { [string]: any }, check: (any) -> string?): string?
	for _, definition in ipairs(definitions) do
		local id = definition.Id
		if type(id) ~= "string" then
			return "a definition has no Id"
		end
		if target[id] then
			return id .. ": duplicate Id"
		end
		local problem = check(definition)
		if problem then
			return id .. ": " .. problem
		end
		target[id] = definition
	end
	return nil
end

function EnemyRegistry.build(enemies: { any }, telegraphs: { any }, context: Context): Result
	local library: Library = { enemies = {}, telegraphs = {} }
	local problem = index(telegraphs, library.telegraphs, function(definition)
		return telegraphProblem(definition, context)
	end) or index(enemies, library.enemies, function(definition)
		return enemyProblem(definition, library, context)
	end)
	if problem then
		return { ok = false, code = "INVALID_CONTENT", message = problem }
	end
	return { ok = true, data = library }
end

return EnemyRegistry
