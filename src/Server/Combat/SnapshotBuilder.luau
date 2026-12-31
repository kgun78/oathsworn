--!strict
-- Layer 3 (Server Combat Snapshot - Single Responsibility):
-- Builds the authoritative HUD/combat feedback payload from encounter state without firing remotes.
-- Keeping payload assembly separate lets RemoteRegistry/EncounterService stay thin and testable.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local CombatController = require(Shared.Core.CombatController)

local EncounterStateAdapter = require(script.Parent.EncounterStateAdapter)

export type TargetPayload = {
	id: string,
	name: string,
	phase: string,
	vitality: number,
	maxVitality: number,
}

export type SnapshotPayload = {
	vitality: number,
	maxVitality: number,
	fervor: number,
	maxFervor: number,
	rallyCharges: number,
	maxRallyCharges: number,
	qCooldown: number,
	result: CombatController.ActionResult?,
	incomingDamage: number,
	dummyWorldPos: Vector3?,
	target: TargetPayload?,
}

local SnapshotBuilder = {}

-- Returns the snapshot payload for `player`, or nil when the player has no active session.
function SnapshotBuilder.build(
	state: EncounterStateAdapter.EncounterState,
	player: Player,
	result: CombatController.ActionResult?,
	incomingDamage: number?,
	hitWorldPos: Vector3?
): SnapshotPayload?
	local playerState = state.playerStates[player]
	if not playerState then
		return nil
	end

	local target = EncounterStateAdapter.getActiveTarget(state, player)
	local targetPayload: TargetPayload? = nil
	if target then
		targetPayload = {
			id = target.id,
			name = target.name,
			phase = target.state.phase,
			vitality = target.state.vitality,
			maxVitality = target.state.maxVitality,
		}
	end

	return {
		vitality = playerState.vitality,
		maxVitality = playerState.maxVitality,
		fervor = playerState.fervor,
		maxFervor = playerState.maxFervor,
		rallyCharges = playerState.rallyCharges,
		maxRallyCharges = playerState.maxRallyCharges,
		qCooldown = playerState.qCooldownRemaining,
		result = result,
		-- Default to 0 so clients never need nil checks on numeric feedback fields.
		incomingDamage = incomingDamage or 0,
		dummyWorldPos = hitWorldPos,
		target = targetPayload,
	}
end

return SnapshotBuilder
