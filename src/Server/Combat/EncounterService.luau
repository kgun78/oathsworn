--!strict
-- Layer 3 (Server Domain Service - Thin Orchestrator):
-- Coordinates encounter sessions by delegating state storage to EncounterState,
-- Waystone aura recovery to WaystoneService, and intent validation to IntentRouter.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local CombatController = require(Shared.Core.CombatController)
local EnemyController = require(Shared.Core.EnemyController)
local CombatIntents = require(Shared.Core.CombatIntents)
local CombatResults = require(Shared.Core.CombatResults)
local CombatRulesMapper = require(script.Parent.CombatRulesMapper)
local EncounterStateAdapter = require(script.Parent.EncounterStateAdapter)
local IntentRouter = require(script.Parent.IntentRouter)
local SnapshotBuilder = require(script.Parent.SnapshotBuilder)
local WaystoneService = require(script.Parent.WaystoneService)
local Logger = require(script.Parent.Parent.Shared.Logger)
type LivingPlayer = {
	player: Player,
	state: CombatController.CombatState,
	pos: EnemyController.Vec2,
	humanoid: Humanoid,
}
local EncounterService = {}
EncounterService.__index = EncounterService
-- Diagnostic tag for every EncounterService log line; keeps the greppable
-- `[Oathsworn][EncounterService]` prefix consistent across the codebase.
local LOG_TAG = "EncounterService"
export type EncounterService = typeof(setmetatable(
	{} :: {
		feedbackRemote: RemoteEvent,
		state: EncounterStateAdapter.EncounterState,
		isWaystoneActive: boolean,
		isInvincible: boolean, -- Studio test menu only
	},
	EncounterService
))
local COMBAT_RULES = CombatRulesMapper.getCombatRules()
-- Roblox finishes replicating character children shortly after CharacterAdded; delay snapshot slightly.
local SPAWN_SNAPSHOT_DELAY_SECONDS = 0.2
-- Constructs an encounter wired to the authoritative `combatFeedback` RemoteEvent.
function EncounterService.new(feedbackRemote: RemoteEvent): EncounterService
	return setmetatable({
		feedbackRemote = feedbackRemote,
		state = EncounterStateAdapter.new(),
		isWaystoneActive = true,
		isInvincible = false,
	}, EncounterService)
end

-- Removes every enemy and its model, and clears the HUD's target.
function EncounterService.clearEnemies(self: EncounterService)
	for _, entry in pairs(self.state.enemies) do
		entry.rig:destroy()
	end
	EncounterStateAdapter.clearEnemies(self.state)
	for player in pairs(self.state.playerStates) do
		self:sendSnapshot(player, nil, 0, nil)
	end
end

-- Refills every hero's pools, as a fresh spawn would.
function EncounterService.restorePlayers(self: EncounterService)
	for player in pairs(self.state.playerStates) do
		local playerState = EncounterStateAdapter.resetPlayerOnSpawn(self.state, player, COMBAT_RULES)
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if humanoid then
			humanoid.Health = playerState.vitality
		end
		self:sendSnapshot(player, nil, 0, nil)
	end
end
-- Registers an enemy instance and its 3D rig into the encounter state.
function EncounterService.registerEnemy(
	self: EncounterService,
	id: string,
	name: string,
	rules: EnemyController.EnemyRules,
	rig: any
)
	EncounterStateAdapter.registerEnemy(self.state, id, name, rules, rig)
end
-- Sends an authoritative HUD & combat feedback snapshot to `player`.
function EncounterService.sendSnapshot(
	self: EncounterService,
	player: Player,
	result: CombatController.ActionResult?,
	incomingDamage: number?,
	hitWorldPos: Vector3?
)
	local payload = SnapshotBuilder.build(self.state, player, result, incomingDamage, hitWorldPos)
	if not payload then
		return
	end
	self.feedbackRemote:FireClient(player, payload)
end
-- Registers a player session and resets their combat pools on character spawn.
function EncounterService.addPlayer(self: EncounterService, player: Player)
	EncounterStateAdapter.addPlayer(self.state, player, COMBAT_RULES)
	-- Info-level session telemetry (verbose-gated): useful when tracing which
	-- userIds were in an encounter during a reproduction session.
	Logger.info(LOG_TAG, "player joined encounter", { userId = player.UserId })
	player.CharacterAdded:Connect(function(character: Model)
		EncounterStateAdapter.resetPlayerOnSpawn(self.state, player, COMBAT_RULES)
		task.wait(SPAWN_SNAPSHOT_DELAY_SECONDS)
		self:sendSnapshot(player, nil, 0, nil)
		local humanoid = character:WaitForChild("Humanoid") :: Humanoid
		humanoid.MaxHealth = COMBAT_RULES.maxVitality
		humanoid.Health = COMBAT_RULES.startingVitality
	end)
end
-- Cleans up player state upon disconnect.
function EncounterService.removePlayer(self: EncounterService, player: Player)
	EncounterStateAdapter.removePlayer(self.state, player)
	Logger.info(LOG_TAG, "player left encounter", { userId = player.UserId })
end
-- Steps player cooldowns, Waystone recovery, enemy AI, and slam impacts each heartbeat.
function EncounterService.step(self: EncounterService, dt: number)
	local livingPlayers: { LivingPlayer } = {}
	for player, state in pairs(self.state.playerStates) do
		CombatController.step(state, dt)
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if root and humanoid and state.vitality > 0 then
			local pos = { x = root.Position.X, z = root.Position.Z }
			table.insert(livingPlayers, { player = player, state = state, pos = pos, humanoid = humanoid })
			if self.isWaystoneActive and WaystoneService.tickPlayer(state, pos, humanoid, dt) then
				self:sendSnapshot(player, nil, 0, nil)
			end
		end
	end
	self:stepEnemies(dt, livingPlayers)
end
-- Advances each enemy, syncs its rig, broadcasts phase changes, and resolves slam impacts.
function EncounterService.stepEnemies(self: EncounterService, dt: number, livingPlayers: { LivingPlayer })
	for id, entry in pairs(self.state.enemies) do
		local nearestPos: EnemyController.Vec2? = nil
		local nearestDist = math.huge
		for _, playerEntry in ipairs(livingPlayers) do
			local dist = EnemyController.distance2D(entry.state.pos, playerEntry.pos)
			if dist < nearestDist then
				nearestDist = dist
				nearestPos = playerEntry.pos
			end
		end
		local stepEvent = EnemyController.step(entry.state, dt, nearestPos, entry.rules)
		entry.rig:sync(entry.state, stepEvent.telegraphProgress)
		if entry.state.phase ~= self.state.lastPhases[id] then
			self.state.lastPhases[id] = entry.state.phase
			for player in pairs(self.state.playerStates) do
				self:sendSnapshot(player, nil, 0, nil)
			end
		end
		if stepEvent.telegraphImpacted then
			self:strikePlayers(entry, stepEvent.damage, livingPlayers)
		end
	end
end
-- Damages every living player inside the enemy's telegraph at impact, unless dodging.
function EncounterService.strikePlayers(
	self: EncounterService,
	entry: any,
	damage: number,
	livingPlayers: { LivingPlayer }
)
	if self.isInvincible then
		return
	end
	for _, playerEntry in ipairs(livingPlayers) do
		if not EnemyController.isInsideTelegraph(entry.state, playerEntry.pos, entry.rules) then
			continue
		end
		if CombatController.isDodging(playerEntry.state) then
			self:sendSnapshot(playerEntry.player, CombatResults.succeed(CombatIntents.DODGE), 0, nil)
		else
			playerEntry.state.vitality = math.max(0, playerEntry.state.vitality - damage)
			playerEntry.humanoid.Health = playerEntry.state.vitality
			self:sendSnapshot(playerEntry.player, nil, damage, nil)
		end
	end
end
-- Delegates incoming client intents to IntentRouter for validation and dispatch.
function EncounterService.handleIntent(self: EncounterService, player: Player, intent: unknown, arg: unknown)
	IntentRouter.process(self, player, intent, arg, COMBAT_RULES)
end
return EncounterService
