--!strict
-- Layer 3 (Client Composition Root): Creates the master ScreenGui + UIScale, wires user inputs
-- and Server RemoteEvents to the single-responsibility HUD sub-packages.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

-- Require Layer 1 Config and Layer 3 HUD sub-packages via static dot paths for luau-lsp.
local CombatConfig = require(ReplicatedStorage.Shared.Data.CombatConfig)
local Glossary = require(ReplicatedStorage.Shared.Data.Glossary)
local UiConfig = require(ReplicatedStorage.Shared.Data.UiConfig)
local MovementFolder = script.Parent.Movement
local DodgeRequestBridge = require(MovementFolder.DodgeRequestBridge)
local HudFolder = script.Parent.Hud
local FloatingText = require(HudFolder.Effects.FloatingText)
local TargetSelector = require(HudFolder.Targeting.TargetSelector)
local UiStyle = require(HudFolder.UiStyle)
local HeroFrame = require(HudFolder.Widgets.HeroFrame)
local ResourceBar = require(HudFolder.Widgets.ResourceBar)
local TargetBar = require(HudFolder.Widgets.TargetBar)
local ThumbArc = require(HudFolder.Widgets.ThumbArc)

-- Wait for the runtime Remotes folder created by CombatServer.server.luau. Names are sourced from
-- CombatConfig so client waits can never drift from the Server RemoteRegistry after a rename.
local remotes = ReplicatedStorage:WaitForChild(CombatConfig.RemotesFolderName)
local combatIntentRemote = remotes:WaitForChild(CombatConfig.CombatIntentName) :: RemoteEvent
local combatFeedbackRemote = remotes:WaitForChild(CombatConfig.CombatFeedbackName) :: RemoteEvent

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

-- Floating combat text formatters: keep every player-facing noun sourced from Glossary while
-- leaving numeric/punctuation layout in one place so popup wording stays easy to audit.
local function formatIncomingDamage(amount: number): string
	return string.format("-%d %s!", amount, Glossary.Health)
end

local function formatHealing(amount: number): string
	return string.format("+%d %s", amount, Glossary.Health)
end

local function formatRallyChargeGain(): string
	return string.format("+1 %s %s!", Glossary.HealAbility, Glossary.Charge)
end

local function formatOutgoingDamage(action: string, damage: number, comboStep: number): string
	if action == "CAST_Q" then
		return string.format("⚡ %d!", damage)
	end
	return string.format("%d (%s %d)", damage, Glossary.Hit, comboStep)
end

-- Create root ScreenGui + accessibility UIScale (80%-130%).
local screenGui = Instance.new("ScreenGui")
screenGui.Name = "OathswornCombatHud"
screenGui.ResetOnSpawn = false
screenGui.Parent = playerGui

local uiScale = Instance.new("UIScale")
uiScale.Scale = UiConfig.DefaultUiScale
uiScale.Parent = screenGui

-- 1. Instantiate the 4 single-responsibility HUD widgets.
local heroFrame = HeroFrame.new(screenGui)
local targetBar = TargetBar.new(screenGui)
local resourceBar = ResourceBar.new(screenGui)
local thumbArc = ThumbArc.new(screenGui, {
	onPrimaryAttack = function()
		combatIntentRemote:FireServer("PRIMARY_ATTACK")
	end,
	onCastSurge = function()
		combatIntentRemote:FireServer("CAST_Q")
	end,
	onDodge = function()
		-- Forward to the Movement package bridge so mobile Dodge shares Spacebar's
		-- MovementController.tryDodge path; HUD stores no dodge state or charges.
		DodgeRequestBridge.requestDodge()
	end,
	onRally = function()
		combatIntentRemote:FireServer("RALLY")
	end,
})

-- 2. Instantiate Click-to-Target + 3D Selection Ring + Escape deselect.
local selector = TargetSelector.new(function(enemyId: string)
	combatIntentRemote:FireServer("TARGET_SELECT", enemyId)
end, function()
	targetBar:update(nil)
	combatIntentRemote:FireServer("TARGET_CLEAR")
end)

-- 3. Route keyboard and mouse inputs (`Escape`, `LMB` Click-to-Target, `F` Rally).
-- Note: Right-Click (`MouseButton2`) Fervor Surge is handled in `Movement/ClickMoveInput.luau`.
UserInputService.InputBegan:Connect(function(input: InputObject, gameProcessed: boolean)
	if input.KeyCode == Enum.KeyCode.Escape then
		selector:clear()
		return
	end

	if gameProcessed then
		return
	end

	if input.UserInputType == Enum.UserInputType.MouseButton1 then
		selector:trySelectAtScreenPos(input.Position)
	elseif input.KeyCode == Enum.KeyCode.F then
		combatIntentRemote:FireServer("RALLY")
	end
end)

-- 4. Apply authoritative Server combat & target state updates to the HUD and 3D world.
combatFeedbackRemote.OnClientEvent:Connect(function(payload: any)
	heroFrame:update(payload.vitality, payload.maxVitality)
	targetBar:update(payload.target)
	selector:syncFromServer(if payload.target then payload.target.id else nil)
	resourceBar:update(payload.fervor, payload.maxFervor, payload.rallyCharges, payload.maxRallyCharges)
	thumbArc:updateStates(payload.fervor, payload.rallyCharges)

	-- Floating red damage over hero if struck by an enemy slam
	if payload.incomingDamage and payload.incomingDamage > 0 and player.Character then
		local root = player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if root then
			FloatingText.spawn(
				root.Position,
				formatIncomingDamage(payload.incomingDamage),
				UiStyle.rgb(UiConfig.FloatingTextPalette.IncomingDamageRGB)
			)
		end
	end

	local res = payload.result
	if not res then
		return
	end

	if res.success then
		if res.damageDealt > 0 and payload.dummyWorldPos then
			local label = formatOutgoingDamage(res.action, res.damageDealt, res.comboStepExecuted or 1)
			local col = if res.action == "CAST_Q"
				then UiStyle.rgb(UiConfig.FloatingTextPalette.StaticSurgeRGB)
				else UiStyle.rgb(UiConfig.FloatingTextPalette.PrimaryDamageRGB)
			FloatingText.spawn(payload.dummyWorldPos, label, col)
		elseif res.healingDone > 0 and player.Character then
			local root = player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
			if root then
				FloatingText.spawn(
					root.Position,
					formatHealing(res.healingDone),
					UiStyle.rgb(UiConfig.FloatingTextPalette.HealingRGB)
				)
			end
		end

		if res.rallyChargeRestored and player.Character then
			local root = player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
			if root then
				FloatingText.spawn(
					root.Position + Vector3.new(0, 1.5, 0),
					formatRallyChargeGain(),
					UiStyle.rgb(UiConfig.FloatingTextPalette.RallyChargeRGB)
				)
			end
		end
	else
		print(string.format("[Combat] %s blocked: %s", res.action, tostring(res.reason)))
	end
end)
