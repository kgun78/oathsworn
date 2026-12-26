--!strict
-- Layer 3 (Server Domain Handler - Single Responsibility):
-- Validates incoming client combat/targeting intents and executes CombatController actions.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local CombatController = require(Shared.Core.CombatController)
local EnemyController = require(Shared.Core.EnemyController)

local IntentRouter = {}

-- Validates and routes a single player combat or targeting intent against the active encounter.
function IntentRouter.process(
	encounter: any,
	player: Player,
	intent: unknown,
	arg: unknown,
	combatRules: CombatController.CombatRules
)
	if typeof(intent) ~= "string" then
		return
	end

	local state: CombatController.CombatState? = encounter.playerStates[player]
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not state or not root or not humanoid then
		return
	end

	-- Handle target selection and clearing before checking living combat actions.
	if intent == "TARGET_SELECT" then
		if typeof(arg) == "string" then
			local entry = encounter.enemies[arg]
			if entry and entry.state.phase ~= "DEFEATED" then
				encounter.playerTargets[player] = entry.id
				encounter:sendSnapshot(player, nil, 0, nil)
			end
		end
		return
	elseif intent == "TARGET_CLEAR" then
		encounter.playerTargets[player] = nil
		encounter:sendSnapshot(player, nil, 0, nil)
		return
	end

	if state.vitality <= 0 then
		return
	end

	local attackerPos = { x = root.Position.X, z = root.Position.Z }
	local target = encounter:getActiveTarget(player)
	if not target and (intent == "PRIMARY_ATTACK" or intent == "CAST_Q") then
		target = encounter:findNearestLivingEnemy(attackerPos)
		if target then
			encounter.playerTargets[player] = target.id
		end
	end

	local result: CombatController.ActionResult? = nil
	if intent == "PRIMARY_ATTACK" and target then
		result = CombatController.tryPrimaryAttack(state, attackerPos, target.state.pos, combatRules)
	elseif intent == "CAST_Q" and target then
		result = CombatController.tryCastStaticSurge(state, attackerPos, target.state.pos, combatRules)
	elseif intent == "RALLY" then
		result = CombatController.tryRally(state, combatRules)
	end

	if not result then
		return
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
