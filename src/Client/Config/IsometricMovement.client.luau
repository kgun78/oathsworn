--!strict
-- Layer 3 (Client Adapter): Connects Roblox's Camera, UserInputService, and Humanoid
-- to our pure Layer 2 `MovementController` simulation.

-- Grab core Roblox services needed for player input, frame updates, and 3D world raycasting.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

-- Require Layer 1 Data (tuning numbers) and Layer 2 Core (pure 2D movement math) from ReplicatedStorage.
local Shared = ReplicatedStorage:WaitForChild("Shared")
local MovementConfig = require(Shared:WaitForChild("Data"):WaitForChild("MovementConfig"))
local MovementController = require(Shared:WaitForChild("Core"):WaitForChild("MovementController"))

local player = Players.LocalPlayer
local camera = Workspace.CurrentCamera

-- 1. Disable Roblox's built-in PlayerModule controls so default scripts do not fight our movement.
local playerScripts = player:WaitForChild("PlayerScripts")
local playerModuleScript = playerScripts:FindFirstChild("PlayerModule") :: ModuleScript?
if playerModuleScript then
	local playerModule = require(playerModuleScript) :: any
	local controls = playerModule:GetControls()
	if controls then
		controls:Disable()
	end
end

-- Package Layer 1 config constants into the StepConfig table expected by MovementController.step().
local stepCfg = {
	walkSpeed = MovementConfig.WalkSpeed,
	stopThreshold = MovementConfig.StopThreshold,
	dodgeSpeed = MovementConfig.DodgeSpeed,
	dodgeDuration = MovementConfig.DodgeDuration,
	cameraLeadDistance = MovementConfig.CameraLeadDistance,
	cameraLeadSmoothSpeed = MovementConfig.CameraLeadSmoothSpeed,
}

-- Precompute the fixed 3D camera offset vector using trigonometry from Pitch (45°) and Yaw (45°).
local pitchRad = math.rad(MovementConfig.CameraPitchDegrees)
local yawRad = math.rad(MovementConfig.CameraYawDegrees)
local horizontalDist = math.cos(pitchRad) * MovementConfig.CameraDistance
local verticalDist = math.sin(pitchRad) * MovementConfig.CameraDistance
local cameraOffset = Vector3.new(math.sin(yawRad) * horizontalDist, verticalDist, math.cos(yawRad) * horizontalDist)

-- Initialize the client's local movement state.
local state =
	MovementController.new({ x = 0, z = 0 }, MovementConfig.MaxDodgeCharges, MovementConfig.DodgeRechargeSeconds)

-- Tracks the camera's smoothed 3D position between frames.
local smoothedCamPos: Vector3? = nil

-- Stores the current 3D ground destination Y-height so `Humanoid:MoveTo()` targets the exact floor elevation.
local activeTargetY: number = 0

-- Create a lightweight glowing cyan disc on the ground to show the exact clicked destination.
local clickMarker = Instance.new("Part")
clickMarker.Name = "ClickMoveMarker"
clickMarker.Shape = Enum.PartType.Cylinder
clickMarker.Size = Vector3.new(0.15, 2.2, 2.2) -- Cylinders in Roblox have height along X, so rotate 90° on Z
clickMarker.Anchored = true
clickMarker.CanCollide = false
clickMarker.CanQuery = false -- Crucial: prevents subsequent clicks from hitting the marker itself
clickMarker.Material = Enum.Material.Neon
clickMarker.Color = Color3.fromRGB(80, 210, 255)
clickMarker.Transparency = 1 -- Hidden until the player right-clicks/taps
clickMarker.Parent = Workspace

-- Helper function: disables jumping on the character's Humanoid so Spacebar strictly triggers our Dash.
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

-- Reads WASD / Arrow keys and rotates them by `CameraYawDegrees` so pressing 'W'
-- always moves the character "up-screen" in the rotated 45-degree isometric camera view.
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

-- Casts a 3D ray from the mouse cursor or screen tap onto the ground plane for Click/Tap-to-Move.
local function handleGroundTap(screenPos: Vector2)
	-- Use `ScreenPointToRay` (NOT ViewportPointToRay) because `input.Position` excludes the topbar GUI inset.
	local ray = camera:ScreenPointToRay(screenPos.X, screenPos.Y)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude

	-- Exclude the player's own character model so clicking near your feet hits the floor, not your character.
	if player.Character then
		params.FilterDescendantsInstances = { player.Character }
	end

	-- Raycast up to 500 studs forward; if it hits a floor/surface, update Core state and show the marker.
	local result = Workspace:Raycast(ray.Origin, ray.Direction * 500, params)
	if result then
		MovementController.setMoveTarget(state, { x = result.Position.X, z = result.Position.Z })
		activeTargetY = result.Position.Y

		-- Position the glowing cyan disc flat on the clicked ground surface.
		clickMarker.CFrame = CFrame.new(result.Position + Vector3.new(0, 0.08, 0)) * CFrame.Angles(0, 0, math.rad(90))
		clickMarker.Transparency = 0.25
	end
end

-- Listen for Spacebar (2-Charge Dodge) and Right-Click / Mobile Screen Tap (Click-to-Move).
UserInputService.InputBegan:Connect(function(input: InputObject, gameProcessed: boolean)
	if gameProcessed then
		return
	end

	if input.KeyCode == Enum.KeyCode.Space then
		local inX, inZ = getCameraRelativeInput()
		local didDodge = MovementController.tryDodge(state, { x = inX, z = inZ }, MovementConfig.DodgeDuration)
		if didDodge then
			clickMarker.Transparency = 1 -- Hide click marker when dodging
			print(
				string.format("[Dodge] Dash triggered! Charges left: %d/%d", state.dodgeCharges, state.maxDodgeCharges)
			)
		else
			print(
				string.format(
					"[Dodge] On cooldown! Recharging (%.1fs left)",
					state.dodgeRechargeDuration - state.dodgeRechargeTimer
				)
			)
		end
	elseif
		input.UserInputType == Enum.UserInputType.MouseButton2 or input.UserInputType == Enum.UserInputType.Touch
	then
		handleGroundTap(Vector2.new(input.Position.X, input.Position.Y))
	end
end)

-- Main per-frame update loop (`RenderStepped` runs right before each visual frame is rendered).
RunService.RenderStepped:Connect(function(dt: number)
	local character = player.Character
	local rootPart = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not rootPart or not humanoid then
		return
	end

	-- Sync the pure Core position with Roblox's actual physics HumanoidRootPart position.
	state.pos.x = rootPart.Position.X
	state.pos.z = rootPart.Position.Z

	-- Step the pure Core simulation and get the normalized movement direction for this frame.
	local inX, inZ = getCameraRelativeInput()
	local moveDir = MovementController.step(state, dt, { x = inX, z = inZ }, stepCfg)

	-- Set WalkSpeed vs. DodgeSpeed.
	if state.dodgeRemaining > 0 then
		humanoid.WalkSpeed = MovementConfig.DodgeSpeed
	else
		humanoid.WalkSpeed = MovementConfig.WalkSpeed
	end

	-- Drive movement cleanly:
	-- If walking toward a Click-to-Move destination (`state.targetPos ~= nil`), use `Humanoid:MoveTo()`
	-- so Roblox's pathing walks directly to the exact 3D floor point without overshooting.
	-- Otherwise, use `Humanoid:Move()` for instant WASD / Dodge directional control.
	if state.targetPos ~= nil then
		humanoid:MoveTo(Vector3.new(state.targetPos.x, activeTargetY, state.targetPos.z))
	else
		clickMarker.Transparency = 1 -- Hide marker once arrived or cancelled by WASD
		humanoid:Move(Vector3.new(moveDir.x, 0, moveDir.z), false)
	end

	-- Take full scriptable control of the camera to maintain our locked 45-degree isometric angle.
	camera.CameraType = Enum.CameraType.Scriptable

	-- Aim the camera slightly ahead of the hero using `state.cameraLead`.
	local focusPoint = rootPart.Position + Vector3.new(state.cameraLead.x, 1.5, state.cameraLead.z)
	local desiredCamPos = focusPoint + cameraOffset

	-- Smoothly interpolate (`Lerp`) camera position.
	if smoothedCamPos == nil then
		smoothedCamPos = desiredCamPos
	else
		local alpha = math.min(1, MovementConfig.CameraSmoothSpeed * dt)
		smoothedCamPos = smoothedCamPos:Lerp(desiredCamPos, alpha)
	end

	camera.CFrame = CFrame.lookAt(smoothedCamPos :: Vector3, focusPoint)
end)
