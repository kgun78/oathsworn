--!strict
-- Layer 3 (Client Presentation - Single Responsibility):
-- Handles Click-to-Target 3D raycasting, renders a cyan diamond ground cue beneath the
-- selected enemy, and notifies the server on target select or Escape deselect. The diamond
-- shape pairs with UiConfig.SelectionRingRGB so selection is never color-only and stays
-- distinct from the circular click-to-move destination marker.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage.Shared
local UiConfig = require(Shared.Data.UiConfig)

-- Local presentation invariants; the shared cyan palette comes from Layer 1 UiConfig.
local DIAMOND_SIZE = 4.6
local DIAMOND_HEIGHT = 0.08
local DIAMOND_Y = 0.05
local DIAMOND_YAW_DEGREES = 45
local SELECTED_TRANSPARENCY = 0.35
local RING_COLOR = Color3.fromRGB(UiConfig.SelectionRingRGB.r, UiConfig.SelectionRingRGB.g, UiConfig.SelectionRingRGB.b)

local TargetSelector = {}
TargetSelector.__index = TargetSelector

export type TargetSelector = typeof(setmetatable(
	{} :: {
		selectedEnemyId: string?,
		selectionDiamond: Part,
		onTargetSelected: (enemyId: string) -> (),
		onTargetCleared: () -> (),
		renderConn: RBXScriptConnection,
	},
	TargetSelector
))

-- Walks up from a clicked BasePart to locate an ancestor Model carrying an `EnemyId` attribute.
local function findEnemyIdFromHit(hitInstance: Instance?): string?
	local current: Instance? = hitInstance
	while current and current ~= Workspace do
		local enemyId = current:GetAttribute("EnemyId")
		if typeof(enemyId) == "string" then
			return enemyId
		end
		current = current.Parent
	end
	return nil
end
-- Raycasts from the 2D screen cursor into the 3D arena, ignoring the local player's character.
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
	local hit = Workspace:Raycast(unitRay.Origin, unitRay.Direction * 300, params)
	if hit then
		return findEnemyIdFromHit(hit.Instance)
	end
	return nil
end
-- Builds the hidden diamond ground cue. A rotated Block reads as a diamond footprint,
-- giving enemy selection a non-color shape cue distinct from the circular move marker.
local function createSelectionDiamond(): Part
	local diamond = Instance.new("Part")
	diamond.Name = "TargetSelectionDiamond"
	diamond.Shape = Enum.PartType.Block
	diamond.Size = Vector3.new(DIAMOND_SIZE, DIAMOND_HEIGHT, DIAMOND_SIZE)
	diamond.Anchored = true
	diamond.CanCollide = false
	diamond.CanQuery = false
	diamond.Material = Enum.Material.Neon
	diamond.Color = RING_COLOR
	diamond.Transparency = 1 -- Hidden until an enemy is selected
	diamond.Parent = Workspace
	return diamond
end
-- Constructs a TargetSelector with its 3D ground diamond and per-frame position tracker.
function TargetSelector.new(onSelected: (string) -> (), onCleared: () -> ()): TargetSelector
	local self = setmetatable({
		selectedEnemyId = nil :: string?,
		selectionDiamond = createSelectionDiamond(),
		onTargetSelected = onSelected,
		onTargetCleared = onCleared,
		renderConn = nil :: any,
	}, TargetSelector)

	-- Keep the diamond tracking beneath the selected enemy; hide it when deselected or dimmed.
	self.renderConn = RunService.RenderStepped:Connect(function()
		local targetId = self.selectedEnemyId
		local enemyModel = if targetId then Workspace:FindFirstChild(targetId) :: Model? else nil
		local primary = enemyModel and enemyModel.PrimaryPart
		if not targetId or not primary or primary.Transparency >= 1 then
			self.selectionDiamond.Transparency = 1
			return
		end
		self.selectionDiamond.CFrame = CFrame.new(primary.Position.X, DIAMOND_Y, primary.Position.Z)
			* CFrame.Angles(0, math.rad(DIAMOND_YAW_DEGREES), 0)
		self.selectionDiamond.Transparency = SELECTED_TRANSPARENCY
	end)

	return self
end
-- Attempts to select an enemy under the given 2D mouse position; returns true if newly selected.
function TargetSelector.trySelectAtScreenPos(self: TargetSelector, screenPos: Vector3): boolean
	local clickedId = raycastEnemyId(screenPos)
	if clickedId and clickedId ~= self.selectedEnemyId then
		self.selectedEnemyId = clickedId
		self.onTargetSelected(clickedId)
		return true
	end
	return false
end
-- Updates local selection state from authoritative server snapshots (Attack-to-Target or defeat).
function TargetSelector.syncFromServer(self: TargetSelector, serverTargetId: string?)
	self.selectedEnemyId = serverTargetId
	if not serverTargetId then
		self.selectionDiamond.Transparency = 1
	end
end
-- Clears the current target selection (triggered by pressing Escape).
function TargetSelector.clear(self: TargetSelector)
	if self.selectedEnemyId ~= nil then
		self.selectedEnemyId = nil
		self.selectionDiamond.Transparency = 1
		self.onTargetCleared()
	end
end

return TargetSelector
