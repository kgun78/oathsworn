--!strict
-- Layer 3 (Client Targeting & Visual Feedback - Single Responsibility):
-- Raycasts mouse/touch clicks into the world to move to ground or select/chase/attack
-- enemies, and manages the glowing cyan ground destination ring.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage.Shared
local CombatConfig = require(Shared.Data.CombatConfig)
local MovementConfig = require(Shared.Data.MovementConfig)
local UiConfig = require(Shared.Data.UiConfig)
local MovementController = require(Shared.Core.MovementController)

local ClickMoveTargeter = {}
ClickMoveTargeter.__index = ClickMoveTargeter

export type ClickMoveTargeter = typeof(setmetatable(
	{} :: {
		state: MovementController.MovementState,
		combatIntentRemote: RemoteEvent,
		marker: Part,
		rayParams: RaycastParams,
		chasedEnemyId: string?,
		pendingAttackOnArrive: boolean,
	},
	ClickMoveTargeter
))

-- Builds a non-colliding glowing cyan ring to show click-to-move destinations.
local function createClickMarker(): Part
	local ring = Instance.new("Part")
	ring.Name = "ClickMoveIndicator"
	ring.Shape = Enum.PartType.Cylinder
	ring.Size = Vector3.new(0.12, 2.8, 2.8)
	ring.Anchored = true
	ring.CanCollide = false
	ring.CanQuery = false
	ring.Material = Enum.Material.Neon
	-- Shared cyan from Layer 1 UiConfig keeps the click destination marker consistent with the
	-- selection-ring palette instead of duplicating the RGB literal in this module.
	local ringRGB = UiConfig.SelectionRingRGB
	ring.Color = Color3.fromRGB(ringRGB.r, ringRGB.g, ringRGB.b)
	ring.Transparency = 1
	ring.Parent = Workspace
	return ring
end

-- Walks up an instance's ancestors to find a tagged Enemy Model.
local function findEnemyModelFromPart(hitPart: Instance?): Model?
	local current = hitPart
	while current and current ~= Workspace do
		if current:IsA("Model") and current:GetAttribute("EnemyId") ~= nil then
			return current
		end
		current = current.Parent
	end
	return nil
end

-- Constructs the pointer raycaster and destination marker bound to `state`.
function ClickMoveTargeter.new(
	state: MovementController.MovementState,
	combatIntentRemote: RemoteEvent
): ClickMoveTargeter
	local rayParams = RaycastParams.new()
	rayParams.FilterType = Enum.RaycastFilterType.Exclude

	return setmetatable({
		state = state,
		combatIntentRemote = combatIntentRemote,
		marker = createClickMarker(),
		rayParams = rayParams,
		chasedEnemyId = nil,
		pendingAttackOnArrive = false,
	}, ClickMoveTargeter)
end

-- Raycasts from screen cursor into the world to select/chase/attack an enemy or move to ground.
function ClickMoveTargeter.handlePointerClick(self: ClickMoveTargeter, screenPos: Vector3)
	local camera = Workspace.CurrentCamera
	if not camera then
		return
	end

	local character = Players.LocalPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	self.rayParams.FilterDescendantsInstances = if character then { character, self.marker } else { self.marker }

	local unitRay = camera:ScreenPointToRay(screenPos.X, screenPos.Y)
	local result = Workspace:Raycast(unitRay.Origin, unitRay.Direction * 500, self.rayParams)
	if not result then
		return
	end

	local enemyModel = findEnemyModelFromPart(result.Instance)
	if enemyModel then
		local enemyId = enemyModel:GetAttribute("EnemyId")
		local primary = enemyModel.PrimaryPart
		if typeof(enemyId) == "string" and primary then
			self.chasedEnemyId = enemyId
			self.combatIntentRemote:FireServer("TARGET_SELECT", enemyId)
			MovementController.setEnemyTarget(
				self.state,
				{ x = primary.Position.X, z = primary.Position.Z },
				CombatConfig.PrimaryRange
			)
			self.marker.Transparency = 1

			local inRange = if root
				then math.sqrt((primary.Position.X - root.Position.X) ^ 2 + (primary.Position.Z - root.Position.Z) ^ 2)
					<= CombatConfig.PrimaryRange
				else true
			if inRange then
				self.combatIntentRemote:FireServer("PRIMARY_ATTACK")
				self.pendingAttackOnArrive = false
			else
				self.pendingAttackOnArrive = true
			end
			return
		end
	end

	self.chasedEnemyId = nil
	self.pendingAttackOnArrive = false
	MovementController.setMoveTarget(
		self.state,
		{ x = result.Position.X, z = result.Position.Z },
		MovementConfig.StopThreshold
	)
	self.marker.CFrame = CFrame.new(result.Position.X, 0.08, result.Position.Z) * CFrame.Angles(0, 0, math.rad(90))
	self.marker.Transparency = 0.25
end

-- Syncs live chased enemy position, fires pending attack on arrival, and hides the ground ring when done.
function ClickMoveTargeter.syncVisuals(self: ClickMoveTargeter)
	if self.state.isChasingEnemy and self.chasedEnemyId then
		local enemyModel = Workspace:FindFirstChild(self.chasedEnemyId)
		if enemyModel and enemyModel:IsA("Model") and enemyModel.PrimaryPart then
			local primary = enemyModel.PrimaryPart
			MovementController.setEnemyTarget(
				self.state,
				{ x = primary.Position.X, z = primary.Position.Z },
				CombatConfig.PrimaryRange
			)

			if self.pendingAttackOnArrive then
				local dist =
					math.sqrt((primary.Position.X - self.state.pos.x) ^ 2 + (primary.Position.Z - self.state.pos.z) ^ 2)
				if dist <= CombatConfig.PrimaryRange then
					self.pendingAttackOnArrive = false
					self.combatIntentRemote:FireServer("PRIMARY_ATTACK")
				end
			end
		else
			self.chasedEnemyId = nil
			self.pendingAttackOnArrive = false
			self.state.isChasingEnemy = false
			self.state.targetPos = nil
		end
	else
		self.chasedEnemyId = nil
		self.pendingAttackOnArrive = false
	end

	if not self.state.targetPos then
		self.marker.Transparency = 1
	end
end

return ClickMoveTargeter
