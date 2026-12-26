--!strict
-- Layer 3 (Server Adapter): Authoritative combat validator, multi-enemy target registry,
-- Temple Minotaur AI runner, 1.5s readable ground telegraph visualizer, and Waystone restoration.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

-- Require Layer 1 Data and Layer 2 Core modules via static dot paths for luau-lsp.
local Shared = ReplicatedStorage.Shared
local ArenaConfig = require(Shared.Data.ArenaConfig)
local CombatConfig = require(Shared.Data.CombatConfig)
local EnemyConfig = require(Shared.Data.EnemyConfig)
local CombatController = require(Shared.Core.CombatController)
local EnemyController = require(Shared.Core.EnemyController)

-- Package Layer 1 combat rules for CombatController.
local combatRules: CombatController.CombatRules = {
	maxVitality = CombatConfig.MaxVitality,
	startingVitality = CombatConfig.StartingVitality,
	maxFervor = CombatConfig.MaxFervor,
	startingFervor = CombatConfig.StartingFervor,
	maxRallyCharges = CombatConfig.MaxRallyCharges,
	rallyHealPercent = CombatConfig.RallyHealPercent,
	rallyCooldownSeconds = CombatConfig.RallyCooldownSeconds,
	rallyDamageRechargeGoal = CombatConfig.RallyDamageRechargeGoal,
	primaryRange = CombatConfig.PrimaryRange,
	primaryAttackCooldown = CombatConfig.PrimaryAttackCooldown,
	comboResetWindow = CombatConfig.ComboResetWindow,
	comboStepDamage = CombatConfig.ComboStepDamage,
	comboStepFervorGain = CombatConfig.ComboStepFervorGain,
	staticSurgeFervorCost = CombatConfig.StaticSurgeFervorCost,
	staticSurgeBaseDamage = CombatConfig.StaticSurgeBaseDamage,
	staticSurgeRange = CombatConfig.StaticSurgeRange,
	staticSurgeCooldown = CombatConfig.StaticSurgeCooldown,
}

-- Package Layer 1 enemy rules for EnemyController.
local enemyRules: EnemyController.EnemyRules = {
	maxVitality = EnemyConfig.MaxVitality,
	spawnPos = EnemyConfig.SpawnPos,
	aggroRange = EnemyConfig.AggroRange,
	leashRange = EnemyConfig.LeashRange,
	moveSpeed = EnemyConfig.MoveSpeed,
	attackTriggerRange = EnemyConfig.AttackTriggerRange,
	telegraphWindupSeconds = EnemyConfig.TelegraphWindupSeconds,
	telegraphRadius = EnemyConfig.TelegraphRadius,
	slamDamage = EnemyConfig.SlamDamage,
	attackCooldownSeconds = EnemyConfig.AttackCooldownSeconds,
	respawnSeconds = EnemyConfig.RespawnSeconds,
}

-- Create RemoteEvents folder inside ReplicatedStorage for Client <-> Server communication.
local remotesFolder = Instance.new("Folder")
remotesFolder.Name = "Remotes"
remotesFolder.Parent = ReplicatedStorage

local combatIntentRemote = Instance.new("RemoteEvent")
combatIntentRemote.Name = "CombatIntent"
combatIntentRemote.Parent = remotesFolder

local combatFeedbackRemote = Instance.new("RemoteEvent")
combatFeedbackRemote.Name = "CombatFeedback"
combatFeedbackRemote.Parent = remotesFolder

-- Enemy registry entry type so multiple enemies can share the same targeting & HUD pipeline.
type EnemyRecord = {
	id: string,
	name: string,
	state: EnemyController.EnemyState,
	rules: EnemyController.EnemyRules,
	model: Model,
	primaryPart: BasePart,
}

-- Initialize pure Layer 2 EnemyState for the Temple Minotaur.
local minotaurId = "TempleMinotaur"
local enemyState = EnemyController.new(enemyRules)

-- Build the Temple Minotaur 3D representation in Workspace.
local enemyModel = Instance.new("Model")
enemyModel.Name = minotaurId
enemyModel:SetAttribute("EnemyId", minotaurId)

local enemyTorso = Instance.new("Part")
enemyTorso.Name = "Torso"
enemyTorso.Size = Vector3.new(4.2, 6.8, 4.2)
enemyTorso.Position = Vector3.new(enemyState.pos.x, 3.4, enemyState.pos.z)
enemyTorso.Anchored = true
enemyTorso.Material = Enum.Material.SmoothPlastic
enemyTorso.Color = Color3.fromRGB(165, 65, 55)
enemyTorso.Parent = enemyModel

-- Glowing bronze-gold horns/crest for clear isometric silhouette.
local enemyCrest = Instance.new("Part")
enemyCrest.Name = "Crest"
enemyCrest.Shape = Enum.PartType.Ball
enemyCrest.Size = Vector3.new(2.5, 2.5, 2.5)
enemyCrest.Position = enemyTorso.Position + Vector3.new(0, 4.3, 0)
enemyCrest.Anchored = true
enemyCrest.CanCollide = false
enemyCrest.Material = Enum.Material.Neon
enemyCrest.Color = Color3.fromRGB(255, 165, 55)
enemyCrest.Parent = enemyModel

enemyModel.PrimaryPart = enemyTorso
enemyModel.Parent = Workspace

-- Register active enemies by ID (expandable when adding mobs or elites later).
local enemies: { [string]: EnemyRecord } = {
	[minotaurId] = {
		id = minotaurId,
		name = EnemyConfig.Name,
		state = enemyState,
		rules = enemyRules,
		model = enemyModel,
		primaryPart = enemyTorso,
	},
}

-- Build the Readable Ground Telegraph Parts (Accessibility Principle: Outer ring + expanding inner fill + icon).
local telegraphDiameter = EnemyConfig.TelegraphRadius * 2

local telegraphOuter = Instance.new("Part")
telegraphOuter.Name = "TelegraphOuterRing"
telegraphOuter.Shape = Enum.PartType.Cylinder
telegraphOuter.Size = Vector3.new(0.12, telegraphDiameter, telegraphDiameter)
telegraphOuter.Anchored = true
telegraphOuter.CanCollide = false
telegraphOuter.CanQuery = false
telegraphOuter.Material = Enum.Material.Neon
telegraphOuter.Color = Color3.fromRGB(255, 85, 55)
telegraphOuter.Transparency = 1
telegraphOuter.Parent = Workspace

local telegraphInner = Instance.new("Part")
telegraphInner.Name = "TelegraphInnerFill"
telegraphInner.Shape = Enum.PartType.Cylinder
telegraphInner.Size = Vector3.new(0.16, 0.5, 0.5)
telegraphInner.Anchored = true
telegraphInner.CanCollide = false
telegraphInner.CanQuery = false
telegraphInner.Material = Enum.Material.Neon
telegraphInner.Color = Color3.fromRGB(255, 190, 60)
telegraphInner.Transparency = 1
telegraphInner.Parent = Workspace

-- Warning icon above the telegraph center so players never rely on color alone.
local warnGui = Instance.new("BillboardGui")
warnGui.Size = UDim2.new(0, 90, 0, 40)
warnGui.StudsOffset = Vector3.new(0, 2.0, 0)
warnGui.AlwaysOnTop = true
warnGui.Parent = telegraphOuter

local warnLabel = Instance.new("TextLabel")
warnLabel.Size = UDim2.fromScale(1, 1)
warnLabel.BackgroundTransparency = 1
warnLabel.TextColor3 = Color3.fromRGB(255, 235, 120)
warnLabel.TextStrokeTransparency = 0.1
warnLabel.Font = Enum.Font.GothamBlack
warnLabel.TextSize = 22
warnLabel.Text = "⚠ SLAM"
warnLabel.Visible = false
warnLabel.Parent = warnGui

-- Track per-player authoritative CombatState and currently selected enemy target ID.
local playerStates: { [Player]: CombatController.CombatState } = {}
local playerTargets: { [Player]: string? } = {}
-- Helper: resolves a player's active living EnemyRecord, clearing selection if defeated.
local function getActiveTarget(player: Player): EnemyRecord?
	local targetId = playerTargets[player]
	if not targetId then
		return nil
	end

	local record = enemies[targetId]
	if not record or record.state.phase == "DEFEATED" then
		playerTargets[player] = nil
		return nil
	end

	return record
end

-- Helper: finds the closest living enemy to the player (used for Attack-to-Target when no target is selected).
local function findNearestLivingEnemy(pos: EnemyController.Vec2): EnemyRecord?
	local bestRecord: EnemyRecord? = nil
	local bestDist = math.huge

	for _, record in pairs(enemies) do
		if record.state.phase ~= "DEFEATED" then
			local dist = EnemyController.distance2D(pos, record.state.pos)
			if dist < bestDist then
				bestDist = dist
				bestRecord = record
			end
		end
	end

	return bestRecord
end

-- Sends the player's latest Vitality, Fervor, Rally, active Target HUD data, and combat feedback.
local function sendStateSnapshot(
	player: Player,
	result: CombatController.ActionResult?,
	incomingDamage: number?,
	hitWorldPos: Vector3?
)
	local state = playerStates[player]
	if not state then
		return
	end

	local targetRecord = getActiveTarget(player)
	local targetPayload = if targetRecord
		then {
			id = targetRecord.id,
			name = targetRecord.name,
			phase = targetRecord.state.phase,
			vitality = targetRecord.state.vitality,
			maxVitality = targetRecord.state.maxVitality,
		}
		else nil

	combatFeedbackRemote:FireClient(player, {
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

Players.PlayerAdded:Connect(function(player: Player)
	playerStates[player] = CombatController.new(combatRules, 1.0)
	playerTargets[player] = nil

	player.CharacterAdded:Connect(function(character: Model)
		local state = playerStates[player]
		if state then
			state.vitality = state.maxVitality
			state.rallyCharges = state.maxRallyCharges
			state.rallyCooldownRemaining = 0
		end
		playerTargets[player] = nil
		task.wait(0.2)
		sendStateSnapshot(player, nil, 0, nil)

		local humanoid = character:WaitForChild("Humanoid") :: Humanoid
		humanoid.MaxHealth = CombatConfig.MaxVitality
		humanoid.Health = CombatConfig.StartingVitality
	end)
end)

Players.PlayerRemoving:Connect(function(player: Player)
	playerStates[player] = nil
	playerTargets[player] = nil
end)

-- Main Server Heartbeat loop: steps player cooldowns, Sanctuary Waystone restoration, & Temple Minotaur AI.
local WAYSTONE_HEAL_PER_SECOND = 40
local lastEnemyPhase = enemyState.phase

RunService.Heartbeat:Connect(function(dt: number)
	local nearestPos: EnemyController.Vec2? = nil
	local nearestDist = math.huge

	-- 1. Step player cooldowns, check Sanctuary Waystone proximity, and find closest living Oathsworn.
	for player, state in pairs(playerStates) do
		CombatController.step(state, dt)

		local character = player.Character
		local rootPart = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if rootPart and humanoid and state.vitality > 0 then
			local pPos = { x = rootPart.Position.X, z = rootPart.Position.Z }

			-- Check if player is standing inside the Sanctuary Waystone aura (z = 34).
			local wsDx = pPos.x - ArenaConfig.WaystonePos.x
			local wsDz = pPos.z - ArenaConfig.WaystonePos.z
			local wsDist = math.sqrt(wsDx * wsDx + wsDz * wsDz)

			if wsDist <= ArenaConfig.WaystoneHealRadius then
				local needsHeal = state.vitality < state.maxVitality
				local needsRally = state.rallyCharges < state.maxRallyCharges or state.rallyCooldownRemaining > 0

				if needsHeal or needsRally then
					state.vitality = math.min(state.maxVitality, state.vitality + WAYSTONE_HEAL_PER_SECOND * dt)
					state.rallyCharges = state.maxRallyCharges
					state.rallyCooldownRemaining = 0
					humanoid.Health = state.vitality
					sendStateSnapshot(player, nil, 0, nil)
				end
			end

			local dist = EnemyController.distance2D(enemyState.pos, pPos)
			if dist < nearestDist then
				nearestDist = dist
				nearestPos = pPos
			end
		end
	end

	-- 2. Step pure Layer 2 EnemyController state machine.
	local stepEvent = EnemyController.step(enemyState, dt, nearestPos, enemyRules)

	-- Sync 3D Temple Minotaur model position & visibility.
	local isVisible = enemyState.phase ~= "DEFEATED"
	enemyTorso.Transparency = if isVisible then 0 else 1
	enemyCrest.Transparency = if isVisible then 0 else 1
	enemyTorso.CFrame = CFrame.new(enemyState.pos.x, 3.4, enemyState.pos.z)
		* CFrame.lookAt(Vector3.zero, Vector3.new(enemyState.facing.x, 0, enemyState.facing.z))
	enemyCrest.Position = enemyTorso.Position + Vector3.new(0, 4.3, 0)

	-- Push Top-Center Target Bar updates whenever the Minotaur changes AI phase or gets defeated.
	if enemyState.phase ~= lastEnemyPhase then
		lastEnemyPhase = enemyState.phase
		for player in pairs(playerStates) do
			sendStateSnapshot(player, nil, 0, nil)
		end
	end

	-- 3. Update Ground Telegraph visuals during TELEGRAPH windup.
	if enemyState.phase == "TELEGRAPH" then
		local center3D = Vector3.new(enemyState.telegraphCenter.x, 0.08, enemyState.telegraphCenter.z)
		local fillDiameter = math.max(0.5, telegraphDiameter * stepEvent.telegraphProgress)

		telegraphOuter.CFrame = CFrame.new(center3D) * CFrame.Angles(0, 0, math.rad(90))
		telegraphOuter.Transparency = 0.45

		telegraphInner.Size = Vector3.new(0.16, fillDiameter, fillDiameter)
		telegraphInner.CFrame = CFrame.new(center3D + Vector3.new(0, 0.02, 0)) * CFrame.Angles(0, 0, math.rad(90))
		telegraphInner.Transparency = 0.35
		warnLabel.Visible = true
	else
		telegraphOuter.Transparency = 1
		telegraphInner.Transparency = 1
		warnLabel.Visible = false
	end

	-- 4. Resolve Slam Impact when the 1.5s telegraph finishes!
	if stepEvent.telegraphImpacted then
		for player, state in pairs(playerStates) do
			local character = player.Character
			local rootPart = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
			local humanoid = character and character:FindFirstChildOfClass("Humanoid")
			if rootPart and humanoid and state.vitality > 0 then
				local pPos = { x = rootPart.Position.X, z = rootPart.Position.Z }
				if EnemyController.isInsideTelegraph(enemyState, pPos) then
					state.vitality = math.max(0, state.vitality - EnemyConfig.SlamDamage)
					humanoid.Health = state.vitality
					sendStateSnapshot(player, nil, EnemyConfig.SlamDamage, nil)
				end
			end
		end
	end
end)

-- Validate incoming intents from clients (`TARGET_SELECT`, `TARGET_CLEAR`, `PRIMARY_ATTACK`, `CAST_Q`, `RALLY`).
combatIntentRemote.OnServerEvent:Connect(function(player: Player, intent: unknown, arg: unknown)
	if typeof(intent) ~= "string" then
		return
	end

	local state = playerStates[player]
	local character = player.Character
	local rootPart = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not state or not rootPart or not humanoid then
		return
	end

	-- Target selection & deselection work anytime so players can inspect or clear targets freely.
	if intent == "TARGET_SELECT" then
		if typeof(arg) == "string" then
			local record = enemies[arg]
			if record and record.state.phase ~= "DEFEATED" then
				playerTargets[player] = record.id
				sendStateSnapshot(player, nil, 0, nil)
			end
		end
		return
	elseif intent == "TARGET_CLEAR" then
		playerTargets[player] = nil
		sendStateSnapshot(player, nil, 0, nil)
		return
	end

	-- Server Authority Guard: prevent defeated players (0 Vitality) from attacking or casting Rally.
	if state.vitality <= 0 then
		return
	end

	local attackerPos = { x = rootPart.Position.X, z = rootPart.Position.Z }

	-- Resolve target: use selected enemy if alive, otherwise auto-lock onto nearest enemy when attacking (Attack-to-Target).
	local targetRecord = getActiveTarget(player)
	if not targetRecord and (intent == "PRIMARY_ATTACK" or intent == "CAST_Q") then
		targetRecord = findNearestLivingEnemy(attackerPos)
		if targetRecord then
			playerTargets[player] = targetRecord.id
		end
	end

	local result: CombatController.ActionResult? = nil

	if intent == "PRIMARY_ATTACK" then
		if targetRecord then
			result = CombatController.tryPrimaryAttack(state, attackerPos, targetRecord.state.pos, combatRules)
		end
	elseif intent == "CAST_Q" then
		if targetRecord then
			result = CombatController.tryCastStaticSurge(state, attackerPos, targetRecord.state.pos, combatRules)
		end
	elseif intent == "RALLY" then
		result = CombatController.tryRally(state, combatRules)
	end

	if not result then
		return
	end

	-- Sync Roblox Humanoid health if Rally healed the player.
	if result.success and result.healingDone > 0 then
		humanoid.Health = state.vitality
	end

	-- Apply authoritative damage to the active target.
	local hitPos: Vector3? = nil
	if result.success and result.damageDealt > 0 and targetRecord then
		hitPos = targetRecord.primaryPart.Position
		EnemyController.applyDamage(targetRecord.state, result.damageDealt, targetRecord.rules)

		-- Brief white/gold hit-flash on the struck enemy.
		local struckPart = targetRecord.primaryPart
		struckPart.Color = Color3.fromRGB(255, 225, 130)
		task.delay(0.12, function()
			struckPart.Color = Color3.fromRGB(165, 65, 55)
		end)
	end

	sendStateSnapshot(player, result, 0, hitPos)
end)
