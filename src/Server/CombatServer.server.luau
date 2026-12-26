--!strict
-- Layer 3 (Server Adapter): Authoritative combat validator, Temple Minotaur AI runner,
-- 1.5s readable ground telegraph visualizer, Waystone sanctuary restoration, and player damage/healing manager.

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

-- Initialize pure Layer 2 EnemyState for the Temple Minotaur.
local enemyState = EnemyController.new(enemyRules)

-- Build the Temple Minotaur 3D representation in Workspace.
local enemyModel = Instance.new("Model")
enemyModel.Name = "TempleMinotaur"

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

-- Floating BillboardGui displaying Temple Minotaur name, Vitality, and current AI phase.
local billboard = Instance.new("BillboardGui")
billboard.Name = "EnemyHealthTag"
billboard.Size = UDim2.new(0, 210, 0, 50)
billboard.StudsOffset = Vector3.new(0, 6.2, 0)
billboard.AlwaysOnTop = true
billboard.Parent = enemyTorso

local enemyLabel = Instance.new("TextLabel")
enemyLabel.Size = UDim2.fromScale(1, 1)
enemyLabel.BackgroundColor3 = Color3.fromRGB(20, 22, 28)
enemyLabel.BackgroundTransparency = 0.2
enemyLabel.TextColor3 = Color3.fromRGB(255, 225, 190)
enemyLabel.Font = Enum.Font.GothamBold
enemyLabel.TextSize = 14
enemyLabel.Text = string.format("%s\n%d / %d Vitality", EnemyConfig.Name, enemyState.vitality, enemyState.maxVitality)
enemyLabel.Parent = billboard

enemyModel.PrimaryPart = enemyTorso
enemyModel.Parent = Workspace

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
telegraphOuter.Transparency = 1 -- Hidden until TELEGRAPH phase starts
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

-- Helper function: updates the floating health & AI phase banner above the Temple Minotaur.
local function updateEnemyHudLabel()
	if enemyState.phase == "DEFEATED" then
		enemyLabel.Text = string.format("%s\nDEFEATED (Respawning...)", EnemyConfig.Name)
	else
		enemyLabel.Text = string.format(
			"%s [%s]\n%d / %d Vitality",
			EnemyConfig.Name,
			enemyState.phase,
			enemyState.vitality,
			enemyState.maxVitality
		)
	end
end

-- Track per-player authoritative CombatState on the server.
local playerStates: { [Player]: CombatController.CombatState } = {}
-- Sends the player's latest Vitality, Fervor, Rally, and damage/heal event snapshot to their HUD.
local function sendStateSnapshot(player: Player, result: CombatController.ActionResult?, incomingDamage: number?)
	local state = playerStates[player]
	if not state then
		return
	end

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
		dummyWorldPos = enemyTorso.Position,
	})
end

Players.PlayerAdded:Connect(function(player: Player)
	playerStates[player] = CombatController.new(combatRules, 1.0)

	player.CharacterAdded:Connect(function(character: Model)
		-- Reset player Vitality and Rally charges to full on respawn.
		local state = playerStates[player]
		if state then
			state.vitality = state.maxVitality
			state.rallyCharges = state.maxRallyCharges
			state.rallyCooldownRemaining = 0
		end
		task.wait(0.2)
		sendStateSnapshot(player, nil, 0)

		-- Connect Roblox Humanoid health to Vitality.
		local humanoid = character:WaitForChild("Humanoid") :: Humanoid
		humanoid.MaxHealth = CombatConfig.MaxVitality
		humanoid.Health = CombatConfig.StartingVitality
	end)
end)

Players.PlayerRemoving:Connect(function(player: Player)
	playerStates[player] = nil
end)

-- Main Server Heartbeat loop: steps player cooldowns, Sanctuary Waystone restoration, & Temple Minotaur AI.
local WAYSTONE_HEAL_PER_SECOND = 40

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
					sendStateSnapshot(player, nil, 0)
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
	enemyLabel.Visible = isVisible
	enemyTorso.CFrame = CFrame.new(enemyState.pos.x, 3.4, enemyState.pos.z)
		* CFrame.lookAt(Vector3.zero, Vector3.new(enemyState.facing.x, 0, enemyState.facing.z))
	enemyCrest.Position = enemyTorso.Position + Vector3.new(0, 4.3, 0)
	updateEnemyHudLabel()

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
					-- Player was caught inside the slam circle: deduct Vitality!
					state.vitality = math.max(0, state.vitality - EnemyConfig.SlamDamage)
					humanoid.Health = state.vitality
					sendStateSnapshot(player, nil, EnemyConfig.SlamDamage)
				end
			end
		end
	end
end)

-- Validate incoming combat intents from clients (`PRIMARY_ATTACK`, `CAST_Q`, `RALLY`).
combatIntentRemote.OnServerEvent:Connect(function(player: Player, intent: unknown)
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
	-- Server Authority Guard: prevent defeated players (0 Vitality) from attacking or casting Rally.
	if state.vitality <= 0 then
		return
	end

	local attackerPos = { x = rootPart.Position.X, z = rootPart.Position.Z }
	local targetPos = { x = enemyState.pos.x, z = enemyState.pos.z }

	local result: CombatController.ActionResult? = nil

	if intent == "PRIMARY_ATTACK" then
		if enemyState.phase ~= "DEFEATED" then
			result = CombatController.tryPrimaryAttack(state, attackerPos, targetPos, combatRules)
		end
	elseif intent == "CAST_Q" then
		if enemyState.phase ~= "DEFEATED" then
			result = CombatController.tryCastStaticSurge(state, attackerPos, targetPos, combatRules)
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

	-- Apply authoritative damage to the Temple Minotaur.
	if result.success and result.damageDealt > 0 then
		EnemyController.applyDamage(enemyState, result.damageDealt, enemyRules)
		updateEnemyHudLabel()

		-- Brief white/gold hit-flash on the Minotaur torso.
		enemyTorso.Color = Color3.fromRGB(255, 225, 130)
		task.delay(0.12, function()
			enemyTorso.Color = Color3.fromRGB(165, 65, 55)
		end)
	end

	sendStateSnapshot(player, result, 0)
end)
