--!strict
-- Layer 3 (Server Service): carries out an attack, Surge or Rally: picks the target, runs the
-- rule in `Core/` and applies the result to the world.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local CombatController = require(Shared.Core.CombatController)
local CombatIntents = require(Shared.Core.CombatIntents)
local EnemyController = require(Shared.Core.EnemyController)

local EncounterStateAdapter = require(script.Parent.EncounterStateAdapter)

export type Outcome = { result: CombatController.ActionResult, hitPos: Vector3? }

local ActionService = {}

-- The selected enemy; an attack with no selection picks and selects the nearest one.
local function resolveTarget(encounter: any, player: Player, intent: string, attackerPos: any): any
	local target = EncounterStateAdapter.getActiveTarget(encounter.state, player)
	local isAttack = intent == CombatIntents.PRIMARY_ATTACK or intent == CombatIntents.SURGE
	if target or not isAttack then
		return target
	end
	target = EncounterStateAdapter.findNearestLivingEnemy(encounter.state, attackerPos)
	if target then
		EncounterStateAdapter.selectTarget(encounter.state, player, target.id)
	end
	return target
end

-- Returns nil for an unknown intent, or an attack with nothing to hit.
local function runAction(
	state: CombatController.CombatState,
	intent: string,
	attackerPos: any,
	target: any,
	combatRules: CombatController.CombatRules
): CombatController.ActionResult?
	if intent == CombatIntents.RALLY then
		return CombatController.tryRally(state, combatRules)
	end
	if not target then
		return nil
	end
	if intent == CombatIntents.PRIMARY_ATTACK then
		return CombatController.tryPrimaryAttack(state, attackerPos, target.state.pos, combatRules)
	elseif intent == CombatIntents.SURGE then
		return CombatController.tryCastStaticSurge(state, attackerPos, target.state.pos, combatRules)
	end
	return nil
end

local function isActionIntent(intent: string): boolean
	return intent == CombatIntents.PRIMARY_ATTACK or intent == CombatIntents.SURGE or intent == CombatIntents.RALLY
end

-- Carries a successful result into the world; returns where a hit landed, if one did.
local function applyResult(
	result: CombatController.ActionResult,
	vitality: number,
	humanoid: Humanoid,
	target: any
): Vector3?
	if not result.success then
		return nil
	end
	if result.healingDone > 0 then
		humanoid.Health = vitality
	end
	if result.damageDealt <= 0 or not target then
		return nil
	end
	local hitPos = target.rig.primaryPart.Position
	EnemyController.applyDamage(target.state, result.damageDealt, target.rules)
	target.rig:flashHit()
	return hitPos
end

-- The whole action for one hero. Returns nil for an unknown intent or no target.
function ActionService.perform(
	encounter: any,
	player: Player,
	intent: string,
	state: CombatController.CombatState,
	root: BasePart,
	humanoid: Humanoid,
	combatRules: CombatController.CombatRules
): Outcome?
	local attackerPos = { x = root.Position.X, z = root.Position.Z }
	local target = resolveTarget(encounter, player, intent, attackerPos)
	local result = runAction(state, intent, attackerPos, target, combatRules)
	if not result then
		return nil
	end
	local hitPos = applyResult(result, state.vitality, humanoid, target)
	return { result = result, hitPos = hitPos }
end

-- True for the intents this service handles.
function ActionService.handles(intent: string): boolean
	return isActionIntent(intent)
end

return ActionService
