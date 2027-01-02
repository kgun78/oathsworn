--!strict
-- Layer 3 (Server Domain Handler - Single Responsibility):
-- Validates incoming client combat/targeting intents and executes CombatController actions.
-- Clients send intent strings only; all range, cooldown, and resource checks happen here.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local CombatController = require(Shared.Core.CombatController)
local CombatIntents = require(Shared.Core.CombatIntents)
local EnemyController = require(Shared.Core.EnemyController)
local PersistenceConfig = require(Shared.Data.PersistenceConfig)

local EncounterStateAdapter = require(script.Parent.EncounterStateAdapter)
local Logger = require(script.Parent.Parent.Shared.Logger)

local IntentRouter = {}

-- Diagnostic tag used for every IntentRouter log line; kept as a constant so the
-- greppable `[Oathsworn][IntentRouter]` prefix stays consistent with Logger's format.
local LOG_TAG = "IntentRouter"

-- Emits a rate-limited diagnostic for untrusted remote calls, keyed per
-- userId:intent so one abusive client cannot flood the output window. The
-- cooldown window lives in PersistenceConfig.WarnCooldownSec (single source
-- of truth), and throttling bookkeeping is owned by Logger.warnThrottled.
local function warnRateLimited(player: Player, action: string, reason: string)
	local key = string.format("%d:%s", player.UserId, action)
	-- Context pairs are emitted as sorted `key=value` suffixes by Logger, so the
	-- line stays greppable (userId=..., action=..., reason=...) without manual fmt.
	Logger.warnThrottled(
		LOG_TAG,
		key,
		PersistenceConfig.WarnCooldownSec,
		"rate-limited intent rejected",
		{
			userId = player.UserId,
			action = action,
			reason = reason,
		} :: { [string]: any }
	)
end

-- Target selection and clearing are allowed even while the hero is down.
local function handleTargeting(encounter: any, player: Player, intent: string, arg: unknown)
	if intent == CombatIntents.TARGET_CLEAR then
		EncounterStateAdapter.clearTarget(encounter.state, player)
		encounter:sendSnapshot(player, nil, 0, nil)
		return
	end
	if typeof(arg) ~= "string" then
		warnRateLimited(player, intent, "INVALID_TARGET_ARG")
		return
	end
	if EncounterStateAdapter.selectTarget(encounter.state, player, arg) then
		encounter:sendSnapshot(player, nil, 0, nil)
	end
end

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

-- A dodge needs no target, and the player's device has already moved the hero, so only a
-- refusal is worth reporting.
local function handleDodge(player: Player, state: CombatController.CombatState, rules: CombatController.CombatRules)
	local result = CombatController.tryDodge(state, rules)
	if not result.success then
		warnRateLimited(player, result.action, tostring(result.reason))
	end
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

-- Validates and routes a single player combat or targeting intent against the active encounter.
function IntentRouter.process(
	encounter: any,
	player: Player,
	intent: unknown,
	arg: unknown,
	combatRules: CombatController.CombatRules
)
	-- Guard: reject non-string payloads before indexing the state tables.
	if typeof(intent) ~= "string" then
		warnRateLimited(player, tostring(intent), "NON_STRING_INTENT")
		return
	end

	local state: CombatController.CombatState? = encounter.state.playerStates[player]
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not state or not root or not humanoid then
		return
	end

	if intent == CombatIntents.TARGET_SELECT or intent == CombatIntents.TARGET_CLEAR then
		handleTargeting(encounter, player, intent, arg)
		return
	end
	if state.vitality <= 0 then
		return
	end
	if intent == CombatIntents.DODGE then
		handleDodge(player, state, combatRules)
		return
	end

	local attackerPos = { x = root.Position.X, z = root.Position.Z }
	local target = resolveTarget(encounter, player, intent, attackerPos)
	local result = runAction(state, intent, attackerPos, target, combatRules)
	if not result then
		if not isActionIntent(intent) then
			warnRateLimited(player, intent, "UNKNOWN_INTENT")
		end
		return
	end
	-- Log rejected combat actions but still broadcast the failed result so the HUD updates.
	if not result.success then
		warnRateLimited(player, result.action, tostring(result.reason))
	end
	local hitPos = applyResult(result, state.vitality, humanoid, target)
	encounter:sendSnapshot(player, result, 0, hitPos)
end

return IntentRouter
