--!strict
-- Layer 3 (Server Adapter): Authoritative combat validator and Training Dummy manager.
-- Clients send intent strings only (`PRIMARY_ATTACK`, `CAST_Q`, `RALLY`); Server validates range,
-- Fervor, and cooldowns via `CombatController` before mutating state or broadcasting results.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

-- Require Layer 1 Data and Layer 2 Core modules via static dot paths so luau-lsp resolves types cleanly.
local Shared = ReplicatedStorage.Shared
local CombatConfig = require(Shared.Data.CombatConfig)
local CombatController = require(Shared.Core.CombatController)

-- Build the CombatRules table from Layer 1 CombatConfig.
local rules: CombatController.CombatRules = {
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

-- Create RemoteEvents folder inside ReplicatedStorage for Client <-> Server combat communication.
local remotesFolder = Instance.new("Folder")
remotesFolder.Name = "Remotes"
remotesFolder.Parent = ReplicatedStorage

local combatIntentRemote = Instance.new("RemoteEvent")
combatIntentRemote.Name = "CombatIntent"
combatIntentRemote.Parent = remotesFolder

local combatFeedbackRemote = Instance.new("RemoteEvent")
combatFeedbackRemote.Name = "CombatFeedback"
combatFeedbackRemote.Parent = remotesFolder

-- Spawn a greybox Training Dummy in Workspace so players can immediately test melee & Q attacks.
local dummyVitality = CombatConfig.DummyMaxVitality

local dummyModel = Instance.new("Model")
dummyModel.Name = "TrainingDummy"

local dummyTorso = Instance.new("Part")
dummyTorso.Name = "Torso"
dummyTorso.Size = Vector3.new(3.5, 6.0, 3.5)
dummyTorso.Position = Vector3.new(CombatConfig.DummyPosition.x, 3.0, CombatConfig.DummyPosition.z)
dummyTorso.Anchored = true
dummyTorso.Material = Enum.Material.SmoothPlastic
dummyTorso.Color = Color3.fromRGB(190, 95, 75)
dummyTorso.Parent = dummyModel

-- Add a simple glowing bronze crest ring on top of the dummy so it reads clearly in isometric view.
local dummyCrest = Instance.new("Part")
dummyCrest.Name = "Crest"
dummyCrest.Shape = Enum.PartType.Ball
dummyCrest.Size = Vector3.new(2.2, 2.2, 2.2)
dummyCrest.Position = dummyTorso.Position + Vector3.new(0, 4.1, 0)
dummyCrest.Anchored = true
dummyCrest.CanCollide = false
dummyCrest.Material = Enum.Material.Neon
dummyCrest.Color = Color3.fromRGB(255, 195, 75)
dummyCrest.Parent = dummyModel

-- Add a floating BillboardGui health readout above the Training Dummy.
local billboard = Instance.new("BillboardGui")
billboard.Name = "DummyHealthTag"
billboard.Size = UDim2.new(0, 180, 0, 44)
billboard.StudsOffset = Vector3.new(0, 5.8, 0)
billboard.AlwaysOnTop = true
billboard.Parent = dummyTorso

local dummyLabel = Instance.new("TextLabel")
dummyLabel.Size = UDim2.fromScale(1, 1)
dummyLabel.BackgroundColor3 = Color3.fromRGB(20, 22, 28)
dummyLabel.BackgroundTransparency = 0.25
dummyLabel.TextColor3 = Color3.fromRGB(255, 235, 200)
dummyLabel.Font = Enum.Font.GothamBold
dummyLabel.TextSize = 14
dummyLabel.Text = string.format("Training Dummy\n%d / %d Vitality", dummyVitality, CombatConfig.DummyMaxVitality)
dummyLabel.Parent = billboard

dummyModel.PrimaryPart = dummyTorso
dummyModel.Parent = Workspace

-- Track per-player authoritative CombatState on the server.
local playerStates: { [Player]: CombatController.CombatState } = {}

local function sendStateSnapshot(player: Player, result: CombatController.ActionResult?)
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
		dummyWorldPos = dummyTorso.Position,
	})
end

Players.PlayerAdded:Connect(function(player: Player)
	playerStates[player] = CombatController.new(rules, 1.0)

	player.CharacterAdded:Connect(function()
		-- Send initial Vitality/Fervor/Rally snapshot once the character spawns.
		task.wait(0.2)
		sendStateSnapshot(player, nil)
	end)
end)

Players.PlayerRemoving:Connect(function(player: Player)
	playerStates[player] = nil
end)

-- Advance all active players' cooldowns and combo reset timers on the server Heartbeat.
RunService.Heartbeat:Connect(function(dt: number)
	for _, state in pairs(playerStates) do
		CombatController.step(state, dt)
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
	if not state or not rootPart then
		return
	end

	local attackerPos = { x = rootPart.Position.X, z = rootPart.Position.Z }
	local targetPos = { x = dummyTorso.Position.X, z = dummyTorso.Position.Z }

	local result: CombatController.ActionResult? = nil

	if intent == "PRIMARY_ATTACK" then
		result = CombatController.tryPrimaryAttack(state, attackerPos, targetPos, rules)
	elseif intent == "CAST_Q" then
		result = CombatController.tryCastStaticSurge(state, attackerPos, targetPos, rules)
	elseif intent == "RALLY" then
		result = CombatController.tryRally(state, rules)
	end

	if not result then
		return
	end

	-- Apply authoritative damage to the Training Dummy (auto-resets to full if defeated).
	if result.success and result.damageDealt > 0 then
		dummyVitality -= result.damageDealt
		if dummyVitality <= 0 then
			dummyVitality = CombatConfig.DummyMaxVitality
		end
		dummyLabel.Text =
			string.format("Training Dummy\n%d / %d Vitality", dummyVitality, CombatConfig.DummyMaxVitality)

		-- Brief visual hit-flash on the dummy torso.
		dummyTorso.Color = Color3.fromRGB(255, 230, 140)
		task.delay(0.12, function()
			dummyTorso.Color = Color3.fromRGB(190, 95, 75)
		end)
	end

	sendStateSnapshot(player, result)
end)
