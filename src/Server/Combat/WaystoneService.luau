--!strict
-- Layer 3 (Server Domain Service - Single Responsibility):
-- Applies Sanctuary Waystone passive recovery ticks to a living player inside its aura.
-- Tuning values live in Layer 1 `CombatConfig` and `ArenaConfig` so no numbers are local.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local ArenaConfig = require(Shared.Data.ArenaConfig)
local CombatConfig = require(Shared.Data.CombatConfig)
local CombatController = require(Shared.Core.CombatController)
local EnemyController = require(Shared.Core.EnemyController)

local WaystoneService = {}

-- Returns true when `pos` lies within the Sanctuary Waystone heal aura.
function WaystoneService.isInsideAura(pos: EnemyController.Vec2): boolean
	return EnemyController.distance2D(pos, ArenaConfig.WaystonePos) <= ArenaConfig.WaystoneHealRadius
end

-- Returns true when the player is missing Vitality, Rally charges, or has a Rally cooldown running.
local function needsRestore(state: CombatController.CombatState): boolean
	return state.vitality < state.maxVitality
		or state.rallyCharges < state.maxRallyCharges
		or state.rallyCooldownRemaining > 0
end

-- Advances one frame of Waystone recovery; returns true when a snapshot broadcast is warranted.
function WaystoneService.tickPlayer(
	state: CombatController.CombatState,
	pos: EnemyController.Vec2,
	humanoid: Humanoid,
	dt: number
): boolean
	-- Guard clauses: dead players and players outside the aura receive no recovery.
	if state.vitality <= 0 then
		return false
	end
	if not WaystoneService.isInsideAura(pos) then
		return false
	end
	if not needsRestore(state) then
		return false
	end

	-- Clamp to MaxVitality so a long heartbeat frame cannot over-heal the player.
	state.vitality = math.min(state.maxVitality, state.vitality + CombatConfig.WaystoneHealPerSecond * dt)
	state.rallyCharges = state.maxRallyCharges
	state.rallyCooldownRemaining = 0
	humanoid.Health = state.vitality
	return true
end

return WaystoneService
