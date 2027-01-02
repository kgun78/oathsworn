--!strict
-- Layer 3 (Client Presentation): click-to-target raycasting and selection state, shown with a
-- ground diamond. Notifies the composition root on select and Escape deselect.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local CombatConfig = require(ReplicatedStorage.Shared.Data.CombatConfig)
local WorldIndicatorConfig = require(ReplicatedStorage.Shared.Data.Ui.WorldIndicatorConfig)
local SelectionDiamondView = require(script.Parent.Parent.Parent.WorldIndicators.SelectionDiamondView)

local RAYCAST_DISTANCE = 300

local TargetSelector = {}
TargetSelector.__index = TargetSelector

export type TargetSelector = typeof(setmetatable(
	{} :: {
		selectedEnemyId: string?,
		diamond: SelectionDiamondView.SelectionDiamondView?,
		onTargetSelected: (enemyId: string) -> (),
		onTargetCleared: () -> (),
		renderConn: RBXScriptConnection?,
	},
	TargetSelector
))

-- Walks up from a clicked part to the model carrying an `EnemyId` attribute.
local function findEnemyIdFromHit(hitInstance: Instance?): string?
	local current: Instance? = hitInstance
	while current and current ~= Workspace do
		local enemyId = current:GetAttribute(CombatConfig.EnemyIdAttribute)
		if typeof(enemyId) == "string" then
			return enemyId
		end
		current = current.Parent
	end
	return nil
end

-- Raycasts from the cursor into the arena, ignoring the local character.
local function raycastEnemyId(screenPos: Vector3): string?
	local camera = Workspace.CurrentCamera
	if not camera then
		return nil
	end
	local unitRay = camera:ViewportPointToRay(screenPos.X, screenPos.Y)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local localPlayer = Players.LocalPlayer
	if localPlayer and localPlayer.Character then
		params.FilterDescendantsInstances = { localPlayer.Character }
	end
	local hit = Workspace:Raycast(unitRay.Origin, unitRay.Direction * RAYCAST_DISTANCE, params)
	return if hit then findEnemyIdFromHit(hit.Instance) else nil
end

-- Keeps the diamond under the selected enemy; hides it when there is none or it is defeated.
local function trackSelection(self: TargetSelector)
	local diamond = self.diamond
	if not diamond then
		return
	end
	local targetId = self.selectedEnemyId
	local enemyModel = if targetId then Workspace:FindFirstChild(targetId) :: Model? else nil
	local primary = enemyModel and enemyModel.PrimaryPart
	if not primary or primary.Transparency >= 1 then
		diamond:hide()
		return
	end
	diamond:showAt(primary.Position.X, primary.Position.Z)
end

function TargetSelector.new(onSelected: (string) -> (), onCleared: () -> ()): TargetSelector
	return setmetatable({
		selectedEnemyId = nil :: string?,
		diamond = nil :: SelectionDiamondView.SelectionDiamondView?,
		onTargetSelected = onSelected,
		onTargetCleared = onCleared,
		renderConn = nil :: RBXScriptConnection?,
	}, TargetSelector)
end

-- Creates the diamond and begins per-frame tracking. Safe to call twice.
function TargetSelector.start(self: TargetSelector)
	if self.renderConn then
		return
	end
	local groundY = WorldIndicatorConfig.Diamond.SelectedY
	self.diamond = SelectionDiamondView.new("TargetSelectionDiamond", groundY)
	self.renderConn = RunService.RenderStepped:Connect(function()
		trackSelection(self)
	end)
end

-- Selects the enemy under the cursor; returns true if the selection changed.
function TargetSelector.trySelectAtScreenPos(self: TargetSelector, screenPos: Vector3): boolean
	local clickedId = raycastEnemyId(screenPos)
	if not clickedId or clickedId == self.selectedEnemyId then
		return false
	end
	self.selectedEnemyId = clickedId
	self.onTargetSelected(clickedId)
	return true
end

-- Mirrors the server's authoritative target (auto-lock or defeat).
function TargetSelector.syncFromServer(self: TargetSelector, serverTargetId: string?)
	self.selectedEnemyId = serverTargetId
	if not serverTargetId and self.diamond then
		self.diamond:hide()
	end
end

function TargetSelector.clear(self: TargetSelector)
	if self.selectedEnemyId == nil then
		return
	end
	self:syncFromServer(nil)
	self.onTargetCleared()
end

function TargetSelector.destroy(self: TargetSelector)
	if self.renderConn then
		self.renderConn:Disconnect()
		self.renderConn = nil
	end
	if self.diamond then
		self.diamond:destroy()
		self.diamond = nil
	end
end

return TargetSelector
