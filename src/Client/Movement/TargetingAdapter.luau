--!strict
-- Layer 3 (Client Gameplay Targeting Adapter - Single Responsibility):
-- Bridges the scene to the pure Layer 2 `Core/TargetingResolver` state machine. Reads
-- world enemy hits into plain 2D descriptors, applies structured movement commands to
-- `MovementController`, and forwards intent commands to the server RemoteEvent. All
-- deterministic targeting decisions and guard clauses live in Core for offline testing.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage.Shared
local CombatConfig = require(Shared.Data.CombatConfig)
local MovementConfig = require(Shared.Data.MovementConfig)
local MovementController = require(Shared.Core.MovementController)
local TargetingCore = require(Shared.Core.TargetingResolver)

local TargetingAdapter = {}
TargetingAdapter.__index = TargetingAdapter

-- World hit passed in from ClickMoveInput (structural type keeps gameplay state decoupled
-- from the raycast module's concrete table type).
export type WorldClickHit = { x: number, z: number, instance: Instance }

-- Structured outcome of a click/sync; position and enemyId are only set for MOVE/CHASE/ATTACK.
export type Resolution = TargetingCore.Resolution

export type TargetingAdapter = typeof(setmetatable(
	{} :: {
		state: MovementController.MovementState,
		combatIntentRemote: RemoteEvent,
		targeting: TargetingCore.TargetingState,
	},
	TargetingAdapter
))

-- Walks up from a hit part to the nearest enemy Model (an `EnemyId` attribute) and returns
-- its planar primary part position plus id; non-enemy or invalid rigs yield nil.
local function readEnemyTarget(start: Instance?): (MovementController.Vec2?, string?)
	local current: Instance? = start
	while current and current ~= Workspace do
		if current:IsA("Model") then
			local primary = current.PrimaryPart
			local enemyId = current:GetAttribute(CombatConfig.EnemyIdAttribute)
			if primary and typeof(enemyId) == "string" then
				return { x = primary.Position.X, z = primary.Position.Z }, enemyId
			end
		end
		current = current.Parent
	end
	return nil, nil
end

-- Applies pure Core outcome commands to movement state and the server remote.
-- Guard clauses keep nil commands/arguments safe; returns only the resolution for visuals.
local function applyOutcome(self: TargetingAdapter, outcome: TargetingCore.Outcome): Resolution
	for _, intent in ipairs(outcome.intents) do
		if intent.arg ~= nil then
			self.combatIntentRemote:FireServer(intent.action, intent.arg)
		else
			self.combatIntentRemote:FireServer(intent.action)
		end
	end

	local move = outcome.move
	if move then
		if move.kind == "GROUND" then
			MovementController.setMoveTarget(self.state, move.position, MovementConfig.StopThreshold)
		elseif move.kind == "ENEMY" then
			MovementController.setEnemyTarget(self.state, move.position, move.attackRange)
		elseif move.kind == "CLEAR" then
			-- Enemy despawned or invalidated: stop walking to a stale coordinate.
			self.state.isChasingEnemy, self.state.targetPos = false, nil
		end
	end

	return outcome.resolution
end

-- Constructs the resolver with idle targeting state. No remotes or scene reads occur here.
function TargetingAdapter.new(
	state: MovementController.MovementState,
	combatIntentRemote: RemoteEvent
): TargetingAdapter
	return setmetatable({
		state = state,
		combatIntentRemote = combatIntentRemote,
		targeting = TargetingCore.new(),
	}, TargetingAdapter)
end

-- Resets targeting state on activation; the resolver owns no connections or instances.
function TargetingAdapter.start(self: TargetingAdapter)
	TargetingCore.reset(self.targeting)
end

-- Resolves a translated world click into an enemy chase/attack or a ground move.
function TargetingAdapter.handleWorldClick(self: TargetingAdapter, hit: WorldClickHit): Resolution
	local enemyPos, enemyId = readEnemyTarget(hit.instance)
	local target: TargetingCore.WorldTarget? = nil
	if enemyPos and enemyId then
		target = { enemyId = enemyId, position = enemyPos }
	end
	local destination: MovementController.Vec2 = { x = hit.x, z = hit.z }
	local outcome =
		TargetingCore.handleWorldClick(self.targeting, target, destination, self.state.pos, CombatConfig.PrimaryRange)
	return applyOutcome(self, outcome)
end

-- Per-frame chase/arrive sync: reads the chased enemy's live position then delegates the
-- range/auto-attack/despawn transitions to the pure Core state machine.
function TargetingAdapter.sync(self: TargetingAdapter): Resolution
	local enemy: TargetingCore.WorldTarget? = nil
	local chasedId = self.targeting.chasedEnemyId
	if self.state.isChasingEnemy and chasedId then
		local enemyPos, enemyId = readEnemyTarget(Workspace:FindFirstChild(chasedId))
		if enemyPos and enemyId then
			enemy = { enemyId = enemyId, position = enemyPos }
		end
	end
	local outcome =
		TargetingCore.sync(self.targeting, self.state.isChasingEnemy, enemy, self.state.pos, CombatConfig.PrimaryRange)
	return applyOutcome(self, outcome)
end

-- Clears gameplay targeting state when the owning movement system is torn down.
function TargetingAdapter.destroy(self: TargetingAdapter)
	if TargetingCore.destroy(self.targeting) then
		self.state.isChasingEnemy, self.state.targetPos = false, nil
	end
end

return TargetingAdapter
