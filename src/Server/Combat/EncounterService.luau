--!strict
-- Layer 3 (Server Domain Service - Single Responsibility):
-- Coordinates player combat sessions, Sanctuary Waystone recovery, enemy AI stepping,
-- and HUD snapshots, delegating rule mapping and intent routing to helper modules.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local ArenaConfig = require(Shared.Data.ArenaConfig)
local CombatConfig = require(Shared.Data.CombatConfig)
local CombatController = require(Shared.Core.CombatController)
local EnemyController = require(Shared.Core.EnemyController)
local SlamBehavior = require(Shared.Core.Behaviors.SlamBehavior)

local CombatRulesMapper = require(script.Parent.CombatRulesMapper)
local IntentRouter = require(script.Parent.IntentRouter)

export type EnemyEntry = {
	id: string,
	name: string,
	state: EnemyController.EnemyState,
	rules: EnemyController.EnemyRules,
	behavior: EnemyController.AttackBehavior,
	rig: any,
}

-- Waystone regeneration is tuned in CombatConfig.WaystoneHealPerSecond so all combat numbers
-- live in one Layer 1 table instead of a local constant duplicated here.
local COMBAT_RULES = CombatRulesMapper.getCombatRules()

local EncounterService = {}
EncounterService.__index = EncounterService

export type EncounterService = typeof(setmetatable(
	{} :: {
		feedbackRemote: RemoteEvent,
		playerStates: { [Player]: CombatController.CombatState },
		playerTargets: { [Player]: string? },
		enemies: { [string]: EnemyEntry },
		lastPhases: { [string]: string },
	},
	EncounterService
))

-- Constructs a new EncounterService wired to the given `combatFeedback` RemoteEvent.
function EncounterService.new(feedbackRemote: RemoteEvent): EncounterService
	return setmetatable({
		feedbackRemote = feedbackRemote,
		playerStates = {},
		playerTargets = {},
		enemies = {},
		lastPhases = {},
	}, EncounterService)
end

-- Registers an enemy instance and its 3D rig into the encounter.
function EncounterService.registerEnemy(
	self: EncounterService,
	id: string,
	name: string,
	rules: EnemyController.EnemyRules,
	rig: any,
	behavior: EnemyController.AttackBehavior?
)
	local state = EnemyController.new(rules)
	self.enemies[id] = {
		id = id,
		name = name,
		state = state,
		rules = rules,
		behavior = behavior or SlamBehavior,
		rig = rig,
	}
	self.lastPhases[id] = state.phase
end

-- Resolves a player's active living enemy target, clearing selection if defeated.
function EncounterService.getActiveTarget(self: EncounterService, player: Player): EnemyEntry?
	local targetId = self.playerTargets[player]
	if not targetId then
		return nil
	end
	local entry = self.enemies[targetId]
	if not entry or entry.state.phase == "DEFEATED" then
		self.playerTargets[player] = nil
		return nil
	end
	return entry
end

-- Finds the closest living enemy to `pos` for Attack-to-Target auto-locking.
function EncounterService.findNearestLivingEnemy(self: EncounterService, pos: EnemyController.Vec2): EnemyEntry?
	local best: EnemyEntry? = nil
	local bestDist = math.huge
	for _, entry in pairs(self.enemies) do
		if entry.state.phase ~= "DEFEATED" then
			local dist = EnemyController.distance2D(pos, entry.state.pos)
			if dist < bestDist then
				bestDist = dist
				best = entry
			end
		end
	end
	return best
end

-- Sends an authoritative HUD & combat feedback snapshot to `player`.
function EncounterService.sendSnapshot(
	self: EncounterService,
	player: Player,
	result: CombatController.ActionResult?,
	incomingDamage: number?,
	hitWorldPos: Vector3?
)
	local state = self.playerStates[player]
	if not state then
		return
	end

	local target = self:getActiveTarget(player)
	local targetPayload = if target
		then {
			id = target.id,
			name = target.name,
			phase = target.state.phase,
			vitality = target.state.vitality,
			maxVitality = target.state.maxVitality,
		}
		else nil

	self.feedbackRemote:FireClient(player, {
		vitality = state.vitality,
		maxVitality = state.maxVitality,
		fervor = state.fervor,
		maxFervor = state.maxFervor,
		rallyCharges = state.rallyCharges,
		maxRallyCharges = state.maxRallyCharges,
		qCooldown = state.qCooldownRemaining,
		result = result,
		incomingDamage = incomingDamage or 0,
		dummyWorldPos = hitWorldPos,
		target = targetPayload,
	})
end

-- Registers a player session and resets their combat pools on character spawn.
function EncounterService.addPlayer(self: EncounterService, player: Player)
	self.playerStates[player] = CombatController.new(COMBAT_RULES, 1.0)
	self.playerTargets[player] = nil

	player.CharacterAdded:Connect(function(character: Model)
		local state = self.playerStates[player]
		if state then
			state.vitality = state.maxVitality
			state.rallyCharges = state.maxRallyCharges
			state.rallyCooldownRemaining = 0
		end
		self.playerTargets[player] = nil
		task.wait(0.2)
		self:sendSnapshot(player, nil, 0, nil)

		local humanoid = character:WaitForChild("Humanoid") :: Humanoid
		humanoid.MaxHealth = COMBAT_RULES.maxVitality
		humanoid.Health = COMBAT_RULES.startingVitality
	end)
end

-- Cleans up player state upon disconnect.
function EncounterService.removePlayer(self: EncounterService, player: Player)
	self.playerStates[player] = nil
	self.playerTargets[player] = nil
end

-- Steps player cooldowns, Sanctuary Waystone healing, enemy AI, and slam impacts each heartbeat.
function EncounterService.step(self: EncounterService, dt: number)
	local livingPlayers: { { player: Player, state: CombatController.CombatState, pos: EnemyController.Vec2, humanoid: Humanoid } } =
		{}

	for player, state in pairs(self.playerStates) do
		CombatController.step(state, dt)
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if root and humanoid and state.vitality > 0 then
			local pPos = { x = root.Position.X, z = root.Position.Z }
			table.insert(livingPlayers, { player = player, state = state, pos = pPos, humanoid = humanoid })

			if EnemyController.distance2D(pPos, ArenaConfig.WaystonePos) <= ArenaConfig.WaystoneHealRadius then
				local needsRestore = state.vitality < state.maxVitality
					or state.rallyCharges < state.maxRallyCharges
					or state.rallyCooldownRemaining > 0
				if needsRestore then
					-- Clamp to MaxVitality so a long heartbeat frame cannot over-heal the player.
					state.vitality =
						math.min(state.maxVitality, state.vitality + CombatConfig.WaystoneHealPerSecond * dt)
					state.rallyCharges = state.maxRallyCharges
					state.rallyCooldownRemaining = 0
					humanoid.Health = state.vitality
					self:sendSnapshot(player, nil, 0, nil)
				end
			end
		end
	end

	for id, entry in pairs(self.enemies) do
		local nearestPos: EnemyController.Vec2? = nil
		local nearestDist = math.huge
		for _, p in ipairs(livingPlayers) do
			local dist = EnemyController.distance2D(entry.state.pos, p.pos)
			if dist < nearestDist then
				nearestDist = dist
				nearestPos = p.pos
			end
		end

		local stepEvent = EnemyController.step(entry.state, dt, nearestPos, entry.rules, entry.behavior)
		entry.rig:sync(entry.state, stepEvent.telegraphProgress)

		if entry.state.phase ~= self.lastPhases[id] then
			self.lastPhases[id] = entry.state.phase
			for player in pairs(self.playerStates) do
				self:sendSnapshot(player, nil, 0, nil)
			end
		end

		if stepEvent.telegraphImpacted then
			for _, p in ipairs(livingPlayers) do
				if EnemyController.isInsideTelegraph(entry.state, p.pos, entry.behavior) then
					p.state.vitality = math.max(0, p.state.vitality - entry.rules.slamDamage)
					p.humanoid.Health = p.state.vitality
					self:sendSnapshot(p.player, nil, entry.rules.slamDamage, nil)
				end
			end
		end
	end
end

-- Delegates incoming client intents to IntentRouter.
function EncounterService.handleIntent(self: EncounterService, player: Player, intent: unknown, arg: unknown)
	IntentRouter.process(self, player, intent, arg, COMBAT_RULES)
end

return EncounterService
