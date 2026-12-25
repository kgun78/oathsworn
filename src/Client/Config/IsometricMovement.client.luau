--!strict
-- Layer 3 (Client Adapter): Diablo-style Smart Left-Click (Move on Ground / Chase & Attack Enemy),
-- Right-Click Signature Ability (Static Surge), WASD override, 2-Charge Dash, and 45° Isometric Camera.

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
local pendingEnemyAttack: boolean = false -- True while walking into melee range after left-clicking an enemy

-- Glowing cyan ring marker for ground movement destinations.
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

-- Smart Left-Click / Screen Tap handler:
-- If the ray hits an enemy (like TrainingDummy), walk into melee range and strike; otherwise walk to the ground point.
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

	-- Check if the clicked part belongs to our TrainingDummy (or future Enemy models).
	local hitModel = result.Instance:FindFirstAncestorOfClass("Model")
	if hitModel and hitModel.Name == "TrainingDummy" then
		local dummyRoot = hitModel.PrimaryPart or result.Instance
		MovementController.setEnemyTarget(
			state,
			{ x = dummyRoot.Position.X, z = dummyRoot.Position.Z },
			CombatConfig.PrimaryRange
		)
		activeTargetY = dummyRoot.Position.Y
		pendingEnemyAttack = true
		clickMarker.Transparency = 1 -- Hide ground ring when targeting an enemy
	else
		-- Clicked empty ground: walk to exact coordinates and display cyan marker.
		MovementController.setMoveTarget(
			state,
			{ x = result.Position.X, z = result.Position.Z },
			MovementConfig.StopThreshold
		)
		activeTargetY = result.Position.Y
		pendingEnemyAttack = false

		clickMarker.CFrame = CFrame.new(result.Position + Vector3.new(0, 0.08, 0)) * CFrame.Angles(0, 0, math.rad(90))
		clickMarker.Transparency = 0.25
	end
end

-- Listen for Diablo-style inputs:
-- LMB / Tap = Smart Move or Attack Enemy | RMB = Cast Static Surge (Q) | Space = 2-Charge Dodge.
UserInputService.InputBegan:Connect(function(input: InputObject, gameProcessed: boolean)
	if gameProcessed then
		return
	end

	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		handleSmartLeftClick(Vector2.new(input.Position.X, input.Position.Y))
	elseif input.UserInputType == Enum.UserInputType.MouseButton2 then
		-- Right-Click casts Zeus Static Surge immediately without requiring keyboard Q.
		combatIntentRemote:FireServer("CAST_Q")
	elseif input.KeyCode == Enum.KeyCode.Space then
		local inX, inZ = getCameraRelativeInput()
		local didDodge = MovementController.tryDodge(state, { x = inX, z = inZ }, MovementConfig.DodgeDuration)
		if didDodge then
			pendingEnemyAttack = false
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

	local inX, inZ = getCameraRelativeInput()
	if inX ~= 0 or inZ ~= 0 then
		pendingEnemyAttack = false -- Manual WASD movement cancels pending auto-attack chase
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

		-- If we just arrived within melee range of a clicked enemy, execute the primary strike!
		if pendingEnemyAttack then
			pendingEnemyAttack = false
			-- Face toward the Training Dummy cleanly on strike
			local dummy = Workspace:FindFirstChild("TrainingDummy") :: Model?
			if dummy and dummy.PrimaryPart then
				local lookPos =
					Vector3.new(dummy.PrimaryPart.Position.X, rootPart.Position.Y, dummy.PrimaryPart.Position.Z)
				rootPart.CFrame = CFrame.lookAt(rootPart.Position, lookPos)
			end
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
