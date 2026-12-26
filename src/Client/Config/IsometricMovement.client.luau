--!strict
-- Layer 3 (Client Adapter): Diablo-style Smart Left-Click (Move on Ground / Chase & Attack Enemy),
-- Target Selection Highlight + Ground Ring, Right-Click Signature Ability (Static Surge),
-- WASD override, 2-Charge Dash, and 45° Isometric Camera.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

-- Require Layer 1 Data and Layer 2 Core modules via static dot paths for luau-lsp.
local Shared = ReplicatedStorage.Shared
local CombatConfig = require(Shared.Data.CombatConfig)
local MovementConfig = require(Shared.Data.MovementConfig)
local MovementController = require(Shared.Core.MovementController)

local remotes = ReplicatedStorage:WaitForChild("Remotes")
local combatIntentRemote = remotes:WaitForChild("CombatIntent") :: RemoteEvent

local player = Players.LocalPlayer
local camera = Workspace.CurrentCamera

-- 1. Disable Roblox's built-in PlayerModule controls so default scripts never interrupt our movement.
local playerScripts = player:WaitForChild("PlayerScripts")
local playerModuleScript = playerScripts:FindFirstChild("PlayerModule") :: ModuleScript?
if playerModuleScript then
	local playerModule = require(playerModuleScript) :: any
	local controls = playerModule:GetControls()
	if controls then
		controls:Disable()
	end
end

local stepCfg = {
	walkSpeed = MovementConfig.WalkSpeed,
	stopThreshold = MovementConfig.StopThreshold,
	dodgeSpeed = MovementConfig.DodgeSpeed,
	dodgeDuration = MovementConfig.DodgeDuration,
	cameraLeadDistance = MovementConfig.CameraLeadDistance,
	cameraLeadSmoothSpeed = MovementConfig.CameraLeadSmoothSpeed,
}

-- Precompute fixed 3D camera offset vector from Pitch (45°) and Yaw (45°).
local pitchRad = math.rad(MovementConfig.CameraPitchDegrees)
local yawRad = math.rad(MovementConfig.CameraYawDegrees)
local horizontalDist = math.cos(pitchRad) * MovementConfig.CameraDistance
local verticalDist = math.sin(pitchRad) * MovementConfig.CameraDistance
local cameraOffset = Vector3.new(math.sin(yawRad) * horizontalDist, verticalDist, math.cos(yawRad) * horizontalDist)

local state =
	MovementController.new({ x = 0, z = 0 }, MovementConfig.MaxDodgeCharges, MovementConfig.DodgeRechargeSeconds)

local smoothedCamPos: Vector3? = nil
local activeTargetY: number = 0
local chasedEnemyModel: Model? = nil -- Active enemy being chased to attack on this click
local selectedEnemyModel: Model? = nil -- Currently highlighted/selected enemy target

-- Glowing cyan ring marker for empty-ground movement destinations.
local clickMarker = Instance.new("Part")
clickMarker.Name = "ClickMoveMarker"
clickMarker.Shape = Enum.PartType.Cylinder
clickMarker.Size = Vector3.new(0.15, 2.2, 2.2)
clickMarker.Anchored = true
clickMarker.CanCollide = false
clickMarker.CanQuery = false
clickMarker.Material = Enum.Material.Neon
clickMarker.Color = Color3.fromRGB(80, 210, 255)
clickMarker.Transparency = 1
clickMarker.Parent = Workspace

-- Target Selection Visuals (Accessibility: pairs 3D model Highlight outline + ground ring under target).
local targetHighlight = Instance.new("Highlight")
targetHighlight.Name = "SelectedTargetHighlight"
targetHighlight.FillColor = Color3.fromRGB(255, 195, 65)
targetHighlight.FillTransparency = 0.85
targetHighlight.OutlineColor = Color3.fromRGB(255, 215, 90)
targetHighlight.OutlineTransparency = 0
targetHighlight.Enabled = false
targetHighlight.Parent = Workspace

local targetRing = Instance.new("Part")
targetRing.Name = "SelectedTargetRing"
targetRing.Shape = Enum.PartType.Cylinder
targetRing.Size = Vector3.new(0.12, 5.6, 5.6)
targetRing.Anchored = true
targetRing.CanCollide = false
targetRing.CanQuery = false
targetRing.Material = Enum.Material.Neon
targetRing.Color = Color3.fromRGB(255, 195, 65)
targetRing.Transparency = 1
targetRing.Parent = Workspace

-- Helper: sets or clears the highlighted target model and ground ring.
local function setSelectedTarget(enemyModel: Model?)
	selectedEnemyModel = enemyModel
	if enemyModel then
		targetHighlight.Adornee = enemyModel
		targetHighlight.Enabled = true
	else
		targetHighlight.Adornee = nil
		targetHighlight.Enabled = false
		targetRing.Transparency = 1
	end
end

-- Disable jumping so Spacebar strictly triggers our horizontal Dash.
local function setupCharacter(character: Model)
	local humanoid = character:WaitForChild("Humanoid") :: Humanoid
	humanoid.UseJumpPower = true
	humanoid.JumpPower = 0
	humanoid:SetStateEnabled(Enum.HumanoidStateType.Jumping, false)
end

if player.Character then
	setupCharacter(player.Character)
end
player.CharacterAdded:Connect(setupCharacter)
-- Reads WASD / Arrow keys rotated to match our 45-degree isometric camera.
local function getCameraRelativeInput(): (number, number)
	local moveVector = Vector3.zero
	if UserInputService:IsKeyDown(Enum.KeyCode.W) or UserInputService:IsKeyDown(Enum.KeyCode.Up) then
		moveVector += Vector3.new(0, 0, -1)
	end
	if UserInputService:IsKeyDown(Enum.KeyCode.S) or UserInputService:IsKeyDown(Enum.KeyCode.Down) then
		moveVector += Vector3.new(0, 0, 1)
	end
	if UserInputService:IsKeyDown(Enum.KeyCode.A) or UserInputService:IsKeyDown(Enum.KeyCode.Left) then
		moveVector += Vector3.new(-1, 0, 0)
	end
	if UserInputService:IsKeyDown(Enum.KeyCode.D) or UserInputService:IsKeyDown(Enum.KeyCode.Right) then
		moveVector += Vector3.new(1, 0, 0)
	end

	if moveVector.Magnitude <= 0 then
		return 0, 0
	end

	local rotated = CFrame.Angles(0, yawRad, 0):VectorToWorldSpace(moveVector.Unit)
	return rotated.X, rotated.Z
end

-- Helper: checks whether a clicked Instance belongs to an active, visible enemy model.
local function findClickedEnemy(hitInstance: Instance): Model?
	local model = hitInstance:FindFirstAncestorOfClass("Model")
	if model and model.Name == "TempleMinotaur" then
		local primary = model.PrimaryPart
		-- Ignore invisible/defeated enemy parts while waiting for respawn
		if primary and primary.Transparency < 1 then
			return model
		end
	end
	return nil
end

-- Smart Left-Click / Screen Tap handler:
-- Clicking an enemy selects/highlights it and walks into melee range; clicking ground clears target and walks there.
local function handleSmartLeftClick(screenPos: Vector2)
	local ray = camera:ScreenPointToRay(screenPos.X, screenPos.Y)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	if player.Character then
		params.FilterDescendantsInstances = { player.Character }
	end

	local result = Workspace:Raycast(ray.Origin, ray.Direction * 500, params)
	if not result then
		return
	end

	local enemyModel = findClickedEnemy(result.Instance)
	if enemyModel then
		local enemyRoot = enemyModel.PrimaryPart or result.Instance
		chasedEnemyModel = enemyModel
		setSelectedTarget(enemyModel)

		MovementController.setEnemyTarget(
			state,
			{ x = enemyRoot.Position.X, z = enemyRoot.Position.Z },
			CombatConfig.PrimaryRange
		)
		activeTargetY = enemyRoot.Position.Y
		clickMarker.Transparency = 1
	else
		-- Clicked empty ground: clear selection highlight, walk to exact coordinates, and show cyan marker.
		chasedEnemyModel = nil
		setSelectedTarget(nil)

		MovementController.setMoveTarget(
			state,
			{ x = result.Position.X, z = result.Position.Z },
			MovementConfig.StopThreshold
		)
		activeTargetY = result.Position.Y

		clickMarker.CFrame = CFrame.new(result.Position + Vector3.new(0, 0.08, 0)) * CFrame.Angles(0, 0, math.rad(90))
		clickMarker.Transparency = 0.25
	end
end

-- Listen for Diablo-style inputs:
-- LMB / Tap = Smart Move or Select/Attack Enemy | RMB = Cast Static Surge (Q) | Space = 2-Charge Dodge.
UserInputService.InputBegan:Connect(function(input: InputObject, gameProcessed: boolean)
	if gameProcessed then
		return
	end

	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		handleSmartLeftClick(Vector2.new(input.Position.X, input.Position.Y))
	elseif input.UserInputType == Enum.UserInputType.MouseButton2 then
		combatIntentRemote:FireServer("CAST_Q")
	elseif input.KeyCode == Enum.KeyCode.Space then
		local inX, inZ = getCameraRelativeInput()
		local didDodge = MovementController.tryDodge(state, { x = inX, z = inZ }, MovementConfig.DodgeDuration)
		if didDodge then
			chasedEnemyModel = nil
			clickMarker.Transparency = 1
		end
	end
end)

RunService.RenderStepped:Connect(function(dt: number)
	local character = player.Character
	local rootPart = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not rootPart or not humanoid then
		return
	end

	state.pos.x = rootPart.Position.X
	state.pos.z = rootPart.Position.Z

	-- Keep the target selection ring synced beneath the selected enemy's feet (or hide if defeated).
	if selectedEnemyModel and selectedEnemyModel.PrimaryPart then
		local selRoot = selectedEnemyModel.PrimaryPart
		if selRoot.Transparency >= 1 then
			setSelectedTarget(nil)
		else
			targetRing.CFrame = CFrame.new(selRoot.Position.X, 0.06, selRoot.Position.Z)
				* CFrame.Angles(0, 0, math.rad(90))
			targetRing.Transparency = 0.35
		end
	end

	local inX, inZ = getCameraRelativeInput()
	if inX ~= 0 or inZ ~= 0 then
		chasedEnemyModel = nil -- Manual WASD movement cancels auto-chase (keeps target highlight active)
	end

	-- Keep targetPos locked onto the moving TempleMinotaur while chasing it.
	if chasedEnemyModel and chasedEnemyModel.PrimaryPart then
		local enemyRoot = chasedEnemyModel.PrimaryPart
		MovementController.setEnemyTarget(
			state,
			{ x = enemyRoot.Position.X, z = enemyRoot.Position.Z },
			CombatConfig.PrimaryRange
		)
		activeTargetY = enemyRoot.Position.Y
	end

	local moveDir = MovementController.step(state, dt, { x = inX, z = inZ }, stepCfg)

	if state.dodgeRemaining > 0 then
		humanoid.WalkSpeed = MovementConfig.DodgeSpeed
	else
		humanoid.WalkSpeed = MovementConfig.WalkSpeed
	end

	if state.targetPos ~= nil then
		humanoid:MoveTo(Vector3.new(state.targetPos.x, activeTargetY, state.targetPos.z))
	else
		clickMarker.Transparency = 1
		humanoid:Move(Vector3.new(moveDir.x, 0, moveDir.z), false)

		-- If we are chasing an enemy and just stepped inside melee range, face it and swing!
		if chasedEnemyModel and chasedEnemyModel.PrimaryPart then
			local enemyRoot = chasedEnemyModel.PrimaryPart
			chasedEnemyModel = nil -- Consume this click's attack intent (click again for next combo hit)

			local lookPos = Vector3.new(enemyRoot.Position.X, rootPart.Position.Y, enemyRoot.Position.Z)
			rootPart.CFrame = CFrame.lookAt(rootPart.Position, lookPos)
			combatIntentRemote:FireServer("PRIMARY_ATTACK")
		end
	end

	-- Update locked 45-degree Isometric Camera with subtle movement lead.
	camera.CameraType = Enum.CameraType.Scriptable
	local focusPoint = rootPart.Position + Vector3.new(state.cameraLead.x, 1.5, state.cameraLead.z)
	local desiredCamPos = focusPoint + cameraOffset

	if smoothedCamPos == nil then
		smoothedCamPos = desiredCamPos
	else
		local alpha = math.min(1, MovementConfig.CameraSmoothSpeed * dt)
		smoothedCamPos = smoothedCamPos:Lerp(desiredCamPos, alpha)
	end

	camera.CFrame = CFrame.lookAt(smoothedCamPos :: Vector3, focusPoint)
end)
