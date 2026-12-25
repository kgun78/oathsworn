--!strict
-- Enables Luau's strict type checker so type mismatches are caught before runtime.
-- Note: Zero Roblox globals (Vector3, CFrame, game, workspace) are used in this file
-- so it can run in pure Lua/Lune unit tests or be ported to another engine later.

-- Defines a simple 2D coordinate on the ground plane (ignoring vertical Y height).
export type Position2D = {
	x: number,
	z: number,
}

-- Defines the mutable combat state passed into the ability function.
export type CombatState = {
	fervor: number,
	maxFervor: number,
	cooldownRemaining: number,
}

-- Defines the structured outcome returned to the Server/Client adapters.
-- The '?' on `reason: string?` means this field is optional (nil when success is true).
export type SurgeResult = {
	success: boolean,
	reason: string?,
	damageDealt: number,
	fervorSpent: number,
}

-- Creates the module table that will hold our public functions.
local ZeusStaticSurge = {}

-- Tunable ability constants (will later move into src/Shared/Data/OathAbilities.luau).
local FERVOR_COST = 35
local BASE_DAMAGE = 120
local MAX_RANGE = 18
local COOLDOWN_SECONDS = 4.0

-- Calculates the straight-line distance between two 2D ground points using the Pythagorean theorem.
function ZeusStaticSurge.distance2D(a: Position2D, b: Position2D): number
	local dx = b.x - a.x
	local dz = b.z - a.z
	return math.sqrt(dx * dx + dz * dz)
end

-- Validates and executes the Zeus Static Surge ability.
-- Mutates `state` only when all validation checks pass, then returns a `SurgeResult`.
function ZeusStaticSurge.execute(
	casterPos: Position2D,
	targetPos: Position2D,
	state: CombatState,
	attunementMultiplier: number
): SurgeResult
	-- Guard Clause 1: Prevent casting if the ability is still cooling down.
	if state.cooldownRemaining > 0 then
		return { success = false, reason = "ON_COOLDOWN", damageDealt = 0, fervorSpent = 0 }
	end

	-- Guard Clause 2: Prevent casting if the Oathsworn lacks enough Fervor.
	if state.fervor < FERVOR_COST then
		return { success = false, reason = "INSUFFICIENT_FERVOR", damageDealt = 0, fervorSpent = 0 }
	end

	-- Guard Clause 3: Prevent casting if the target is outside the 18-stud range.
	if ZeusStaticSurge.distance2D(casterPos, targetPos) > MAX_RANGE then
		return { success = false, reason = "OUT_OF_RANGE", damageDealt = 0, fervorSpent = 0 }
	end

	-- All checks passed: deduct the Fervor cost and start the ability cooldown.
	state.fervor -= FERVOR_COST
	state.cooldownRemaining = COOLDOWN_SECONDS

	-- Return the successful result with Attunement-scaled damage rounded down to a whole number.
	return {
		success = true,
		reason = nil,
		damageDealt = math.floor(BASE_DAMAGE * attunementMultiplier),
		fervorSpent = FERVOR_COST,
	}
end

-- Exposes the module table so other scripts can `require()` it.
return ZeusStaticSurge
