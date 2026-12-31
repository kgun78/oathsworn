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

	-- Handle target selection and clearing before checking living combat actions.
	if intent == CombatIntents.TARGET_SELECT then
		if typeof(arg) == "string" and EncounterStateAdapter.selectTarget(encounter.state, player, arg) then
			encounter:sendSnapshot(player, nil, 0, nil)
		elseif typeof(arg) ~= "string" then
			warnRateLimited(player, intent, "INVALID_TARGET_ARG")
		end
		return
	elseif intent == CombatIntents.TARGET_CLEAR then
		EncounterStateAdapter.clearTarget(encounter.state, player)
		encounter:sendSnapshot(player, nil, 0, nil)
		return
	end

	if state.vitality <= 0 then
		return
	end

	local attackerPos = { x = root.Position.X, z = root.Position.Z }
	local target = EncounterStateAdapter.getActiveTarget(encounter.state, player)
	if not target and (intent == CombatIntents.PRIMARY_ATTACK or intent == CombatIntents.SURGE) then
		target = EncounterStateAdapter.findNearestLivingEnemy(encounter.state, attackerPos)
		if target then
			EncounterStateAdapter.selectTarget(encounter.state, player, target.id)
		end
	end

	local result: CombatController.ActionResult? = nil
	if intent == CombatIntents.PRIMARY_ATTACK and target then
		result = CombatController.tryPrimaryAttack(state, attackerPos, target.state.pos, combatRules)
	elseif intent == CombatIntents.SURGE and target then
		result = CombatController.tryCastStaticSurge(state, attackerPos, target.state.pos, combatRules)
	elseif intent == CombatIntents.RALLY then
		result = CombatController.tryRally(state, combatRules)
	end

	if not result then
		if
			intent ~= CombatIntents.PRIMARY_ATTACK
			and intent ~= CombatIntents.SURGE
			and intent ~= CombatIntents.RALLY
		then
			warnRateLimited(player, intent, "UNKNOWN_INTENT")
		end
		return
	end
	-- Log rejected combat actions but still broadcast the failed result so the HUD updates.
	if not result.success then
		warnRateLimited(player, result.action, tostring(result.reason))
	end
	if result.success and result.healingDone > 0 then
		humanoid.Health = state.vitality
	end
	local hitPos: Vector3? = nil
	if result.success and result.damageDealt > 0 and target then
		hitPos = target.rig.primaryPart.Position
		EnemyController.applyDamage(target.state, result.damageDealt, target.rules)
		target.rig:flashHit()
	end
	encounter:sendSnapshot(player, result, 0, hitPos)
end

return IntentRouter
