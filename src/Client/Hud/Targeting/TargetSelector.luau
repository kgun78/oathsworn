--!strict
-- Layer 3 (Client Presentation - Single Responsibility):
-- Handles Click-to-Target 3D raycasting, renders the golden ground selection ring beneath
-- the currently selected enemy, and notifies the server on target select or Escape deselect.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage.Shared
local UiConfig = require(Shared.Data.UiConfig)

local TargetSelector = {}
TargetSelector.__index = TargetSelector

export type TargetSelector = typeof(setmetatable(
	{} :: {
		selectedEnemyId: string?,
		selectionRing: Part,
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

-- Constructs a TargetSelector with its 3D ground ring and per-frame position tracker.
function TargetSelector.new(onSelected: (string) -> (), onCleared: () -> ()): TargetSelector
	local bronze = UiConfig.Palette.BronzeBorderRGB

	local ring = Instance.new("Part")
	ring.Name = "TargetSelectionRing"
	ring.Shape = Enum.PartType.Cylinder
	ring.Size = Vector3.new(0.08, 6.4, 6.4)
	ring.Anchored = true
	ring.CanCollide = false
	ring.CanQuery = false
	ring.Material = Enum.Material.Neon
	ring.Color = Color3.fromRGB(bronze.r, bronze.g, bronze.b)
	ring.Transparency = 1 -- Hidden until an enemy is selected
	ring.Parent = Workspace

	local self = setmetatable({
		selectedEnemyId = nil :: string?,
		selectionRing = ring,
		onTargetSelected = onSelected,
		onTargetCleared = onCleared,
		renderConn = nil :: any,
	}, TargetSelector)

	-- Keep the 3D ground ring tracking smoothly beneath the selected enemy's feet.
	self.renderConn = RunService.RenderStepped:Connect(function()
		local targetId = self.selectedEnemyId
		if not targetId then
			self.selectionRing.Transparency = 1
			return
		end

		local enemyModel = Workspace:FindFirstChild(targetId) :: Model?
		local primary = enemyModel and enemyModel.PrimaryPart
		if primary and primary.Transparency < 1 then
			self.selectionRing.CFrame = CFrame.new(primary.Position.X, 0.05, primary.Position.Z)
				* CFrame.Angles(0, 0, math.rad(90))
			self.selectionRing.Transparency = 0.35
		else
			self.selectionRing.Transparency = 1
		end
	end)

	return self
end

-- Attempts to select an enemy under the given 2D mouse position; returns true if a new enemy was selected.
function TargetSelector.trySelectAtScreenPos(self: TargetSelector, screenPos: Vector3): boolean
	local clickedId = raycastEnemyId(screenPos)
	if clickedId and clickedId ~= self.selectedEnemyId then
		self.selectedEnemyId = clickedId
		self.onTargetSelected(clickedId)
		return true
	end
	return false
end

-- Updates local selection state from authoritative server snapshots (e.g., Attack-to-Target or defeat).
function TargetSelector.syncFromServer(self: TargetSelector, serverTargetId: string?)
	self.selectedEnemyId = serverTargetId
	if not serverTargetId then
		self.selectionRing.Transparency = 1
	end
end

-- Clears the current target selection (triggered by pressing Escape).
function TargetSelector.clear(self: TargetSelector)
	if self.selectedEnemyId ~= nil then
		self.selectedEnemyId = nil
		self.selectionRing.Transparency = 1
		self.onTargetCleared()
	end
end

return TargetSelector
