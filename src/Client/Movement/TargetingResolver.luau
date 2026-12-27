--!strict
-- Layer 3 (Client Gameplay Targeting - Single Responsibility):
-- Owns mutable click/chase targeting state (`chasedEnemyId`, `pendingAttackOnArrive`) and
-- runs the chase -> arrive -> auto-attack state machine for the local hero. Translates
-- world hits into MovementController targets plus server intents, returning structured
-- Resolution tables so visual feedback stays in ClickMoveTargeter.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Shared = ReplicatedStorage.Shared
local CombatConfig = require(Shared.Data.CombatConfig)
local MovementConfig = require(Shared.Data.MovementConfig)
local MovementController = require(Shared.Core.MovementController)

local TargetingResolver = {}
TargetingResolver.__index = TargetingResolver

-- World hit passed in from ClickMoveInput (structural type keeps gameplay state decoupled
-- from the raycast module's concrete table type).
export type WorldClickHit = { x: number, z: number, instance: Instance }

-- Structured outcome of a click/sync; position and enemyId are only set for MOVE/CHASE/ATTACK.
export type Resolution = {
	kind: "NONE" | "CLEARED" | "MOVE" | "CHASE" | "ATTACK",
	position: MovementController.Vec2?,
	enemyId: string?,
}

export type TargetingResolver = typeof(setmetatable(
	{} :: {
		state: MovementController.MovementState,
		combatIntentRemote: RemoteEvent,
		chasedEnemyId: string?,
		pendingAttackOnArrive: boolean,
	},
	TargetingResolver
))

-- Walks up from a hit part to the nearest enemy Model (an `EnemyId` attribute) and returns
-- its planar primary part position plus id; non-enemy or invalid rigs yield nil.
local function readEnemyTarget(start: Instance?): (MovementController.Vec2?, string?)
	local current: Instance? = start
	while current and current ~= Workspace do
		if current:IsA("Model") then
			local primary = current.PrimaryPart
			local enemyId = current:GetAttribute("EnemyId")
			if primary and typeof(enemyId) == "string" then
				return { x = primary.Position.X, z = primary.Position.Z }, enemyId
			end
		end
		current = current.Parent
	end
	return nil, nil
end
-- Planar distance helper for deterministic 2D range/arrival checks.
local function planarDistance(a: MovementController.Vec2, b: MovementController.Vec2): number
	return math.sqrt((a.x - b.x) ^ 2 + (a.z - b.z) ^ 2)
end
-- Constructs the resolver with idle targeting state. No remotes or scene reads occur here.
function TargetingResolver.new(
	state: MovementController.MovementState,
	combatIntentRemote: RemoteEvent
): TargetingResolver
	return setmetatable({
		state = state,
		combatIntentRemote = combatIntentRemote,
		chasedEnemyId = nil,
		pendingAttackOnArrive = false,
	}, TargetingResolver)
end
-- Resets targeting state on activation; the resolver owns no connections or instances.
function TargetingResolver.start(self: TargetingResolver)
	self.chasedEnemyId, self.pendingAttackOnArrive = nil, false
end
-- Resolves a translated world click into an enemy chase/attack or a ground move.
function TargetingResolver.handleWorldClick(self: TargetingResolver, hit: WorldClickHit): Resolution
	local enemyPos, enemyId = readEnemyTarget(hit.instance)
	if enemyPos and enemyId then
		self.chasedEnemyId = enemyId
		self.combatIntentRemote:FireServer("TARGET_SELECT", enemyId)
		MovementController.setEnemyTarget(self.state, enemyPos, CombatConfig.PrimaryRange)
		-- Already in reach: strike immediately; otherwise queue one attack for arrival.
		if planarDistance(self.state.pos, enemyPos) <= CombatConfig.PrimaryRange then
			self.pendingAttackOnArrive = false
			self.combatIntentRemote:FireServer("PRIMARY_ATTACK")
			return { kind = "ATTACK", position = enemyPos, enemyId = enemyId }
		end
		self.pendingAttackOnArrive = true
		return { kind = "CHASE", position = enemyPos, enemyId = enemyId }
	end
	-- Ground click (or untagged/invalid enemy rig): cancel chase and move to the world point.
	self.chasedEnemyId, self.pendingAttackOnArrive = nil, false
	local destination: MovementController.Vec2 = { x = hit.x, z = hit.z }
	MovementController.setMoveTarget(self.state, destination, MovementConfig.StopThreshold)
	return { kind = "MOVE", position = destination }
end
-- Per-frame chase/arrive state machine: tracks live enemy position, fires the queued
-- auto-attack once in range, and clears stale targets if the enemy despawns.
function TargetingResolver.sync(self: TargetingResolver): Resolution
	if self.state.isChasingEnemy and self.chasedEnemyId then
		local enemyPos, enemyId = readEnemyTarget(Workspace:FindFirstChild(self.chasedEnemyId))
		if enemyPos and enemyId then
			MovementController.setEnemyTarget(self.state, enemyPos, CombatConfig.PrimaryRange)
			if self.pendingAttackOnArrive and planarDistance(self.state.pos, enemyPos) <= CombatConfig.PrimaryRange then
				self.pendingAttackOnArrive = false
				self.combatIntentRemote:FireServer("PRIMARY_ATTACK")
				return { kind = "ATTACK", position = enemyPos, enemyId = enemyId }
			end
			return { kind = "CHASE", position = enemyPos, enemyId = enemyId }
		end
		-- Enemy despawned or lost its primary part: stop walking to a stale coordinate.
		self.chasedEnemyId, self.pendingAttackOnArrive = nil, false
		self.state.isChasingEnemy, self.state.targetPos = false, nil
		return { kind = "CLEARED" }
	end
	-- Direct WASD/dodge or ground clicks cancel chase; report transition once so visuals hide.
	local hadChase = self.chasedEnemyId ~= nil
	self.chasedEnemyId, self.pendingAttackOnArrive = nil, false
	return { kind = if hadChase then "CLEARED" else "NONE" }
end
-- Clears gameplay targeting state when the owning movement system is torn down.
function TargetingResolver.destroy(self: TargetingResolver)
	if self.chasedEnemyId then
		self.state.isChasingEnemy, self.state.targetPos = false, nil
	end
	self.chasedEnemyId, self.pendingAttackOnArrive = nil, false
end

return TargetingResolver
