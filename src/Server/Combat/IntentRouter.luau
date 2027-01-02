--!strict
-- Layer 3 (Server Domain Handler - Single Responsibility):
-- Validates incoming client combat/targeting intents; ActionService carries out the actions.
-- Clients send intent strings only; all range, cooldown, and resource checks happen here.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local CombatController = require(Shared.Core.CombatController)
local CombatIntents = require(Shared.Core.CombatIntents)
local PersistenceConfig = require(Shared.Data.PersistenceConfig)

local ActionService = require(script.Parent.ActionService)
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

-- A dodge needs no target, and the player's device has already moved the hero, so only a
-- refusal is worth reporting.
local function handleDodge(player: Player, state: CombatController.CombatState, rules: CombatController.CombatRules)
	local result = CombatController.tryDodge(state, rules)
	if not result.success then
		warnRateLimited(player, result.action, tostring(result.reason))
	end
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

	local outcome = ActionService.perform(encounter, player, intent, state, root, humanoid, combatRules)
	if not outcome then
		if not ActionService.handles(intent) then
			warnRateLimited(player, intent, "UNKNOWN_INTENT")
		end
		return
	end
	-- Log rejected combat actions but still broadcast the failed result so the HUD updates.
	local result = outcome.result
	if not result.success then
		warnRateLimited(player, result.action, tostring(result.reason))
	end
	encounter:sendSnapshot(player, result, 0, outcome.hitPos)
end

return IntentRouter
