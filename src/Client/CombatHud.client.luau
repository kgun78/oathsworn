--!strict
-- Layer 3 (Client Composition Root): creates the ScreenGui + UIScale and wires user input and
-- server remotes to the HUD widgets.

local Players = game:GetService("Players")
local StarterGui = game:GetService("StarterGui")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local CombatConfig = require(ReplicatedStorage.Shared.Data.CombatConfig)
local CombatIntents = require(ReplicatedStorage.Shared.Core.CombatIntents)
local HudLayoutConfig = require(ReplicatedStorage.Shared.Data.Ui.HudLayoutConfig)
local DodgeRequestBridge = require(script.Parent.Movement.DodgeRequestBridge)
local HudFolder = script.Parent.Hud
local CombatPopupAdapter = require(HudFolder.Effects.CombatPopupAdapter)
local TargetSelector = require(HudFolder.Targeting.TargetSelector)
local HeroFrameWidget = require(HudFolder.Widgets.HeroFrameWidget)
local TargetBarWidget = require(HudFolder.Widgets.TargetBarWidget)
local ThumbArcWidget = require(HudFolder.Widgets.ThumbArcWidget)

-- Remotes are created by the server; names come from CombatConfig so they cannot drift.
local remotes = ReplicatedStorage:WaitForChild(CombatConfig.RemotesFolderName)
local combatIntentRemote = remotes:WaitForChild(CombatConfig.CombatIntentName) :: RemoteEvent
local combatFeedbackRemote = remotes:WaitForChild(CombatConfig.CombatFeedbackName) :: RemoteEvent

-- The hero frame already shows Vitality, so Roblox's own health bar would only duplicate it.
StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Health, false)

local player = Players.LocalPlayer

local screenGui = Instance.new("ScreenGui")
screenGui.Name = "OathswornCombatHud"
screenGui.ResetOnSpawn = false
screenGui.Parent = player:WaitForChild("PlayerGui")

-- Accessibility scale, clamped to the supported 80%-130% range.
local uiScale = Instance.new("UIScale")
uiScale.Scale = math.clamp(HudLayoutConfig.DefaultUiScale, HudLayoutConfig.MinUiScale, HudLayoutConfig.MaxUiScale)
uiScale.Parent = screenGui

-- Sends an intent string only; the server validates everything.
local function sendIntent(intent: string)
	return function()
		combatIntentRemote:FireServer(intent)
	end
end

local heroFrame = HeroFrameWidget.new(screenGui)
heroFrame:start(screenGui)
local targetBar = TargetBarWidget.new(screenGui)
local thumbArc = ThumbArcWidget.new(screenGui, {
	onPrimaryAttack = sendIntent(CombatIntents.PRIMARY_ATTACK),
	onSurge = sendIntent(CombatIntents.SURGE),
	-- Shares Spacebar's movement path, so the HUD stores no dodge state.
	onDodge = DodgeRequestBridge.requestDodge,
	onRally = sendIntent(CombatIntents.RALLY),
})

thumbArc:start()

local selector = TargetSelector.new(function(enemyId: string)
	combatIntentRemote:FireServer(CombatIntents.TARGET_SELECT, enemyId)
end, function()
	targetBar:update(nil)
	combatIntentRemote:FireServer(CombatIntents.TARGET_CLEAR)
end)
selector:start()

-- Escape deselects, LMB selects a target, F uses Rally. RMB lives in `Movement/MovementInput`.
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
		combatIntentRemote:FireServer(CombatIntents.RALLY)
	end
end)

-- Applies authoritative server snapshots to the HUD and world feedback.
combatFeedbackRemote.OnClientEvent:Connect(function(payload: any)
	heroFrame:update(payload.vitality, payload.maxVitality)
	targetBar:update(payload.target)
	selector:syncFromServer(if payload.target then payload.target.id else nil)
	thumbArc:updateStates(payload.fervor, payload.maxFervor, payload.rallyCharges, payload.maxRallyCharges)
	CombatPopupAdapter.present(player, payload)
end)
