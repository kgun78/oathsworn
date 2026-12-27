--!strict
-- Layer 3 (Client Composition Root): Wires pure MovementController simulation,
-- IsometricCamera, and ClickMoveInput into Roblox Character and RenderStepped events.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CombatConfig = require(Shared:WaitForChild("Data"):WaitForChild("CombatConfig"))
local MovementConfig = require(Shared:WaitForChild("Data"):WaitForChild("MovementConfig"))
local MovementController = require(Shared:WaitForChild("Core"):WaitForChild("MovementController"))

local MovementFolder = script.Parent:WaitForChild("Movement")
local ClickMoveInput = require(MovementFolder:WaitForChild("ClickMoveInput"))
local IsometricCamera = require(MovementFolder:WaitForChild("IsometricCamera"))

-- Maps Layer 1 PascalCase MovementConfig constants to Layer 2 camelCase StepConfig.
local STEP_CONFIG: MovementController.StepConfig = {
	walkSpeed = MovementConfig.WalkSpeed,
	stopThreshold = MovementConfig.StopThreshold,
	dodgeSpeed = MovementConfig.DodgeSpeed,
	dodgeDuration = MovementConfig.DodgeDuration,
	cameraLeadDistance = MovementConfig.CameraLeadDistance,
	cameraLeadSmoothSpeed = MovementConfig.CameraLeadSmoothSpeed,
}

local localPlayer = Players.LocalPlayer
local state =
	MovementController.new({ x = 0, z = 0 }, MovementConfig.MaxDodgeCharges, MovementConfig.DodgeRechargeSeconds)
local cameraRig = IsometricCamera.new()

local humanoid: Humanoid? = nil
local rootPart: BasePart? = nil

-- Binds a newly spawned character's Humanoid and RootPart to the movement controller.
local function bindCharacter(character: Model)
	local hum = character:WaitForChild("Humanoid") :: Humanoid
	local root = character:WaitForChild("HumanoidRootPart") :: BasePart

	hum.AutoRotate = false
	hum.WalkSpeed = MovementConfig.WalkSpeed
	hum.JumpPower = 0
	hum.JumpHeight = 0

	humanoid = hum
	rootPart = root
	state.pos = { x = root.Position.X, z = root.Position.Z }
	state.targetPos = nil
	state.isChasingEnemy = false
	cameraRig:resetFocus(root.Position)
end

if localPlayer.Character then
	bindCharacter(localPlayer.Character)
end
localPlayer.CharacterAdded:Connect(bindCharacter)

-- Steps planar movement, character facing, and isometric camera follow every frame.
local inputHandler: ClickMoveInput.ClickMoveInput? = nil
RunService.RenderStepped:Connect(function(dt: number)
	local hum = humanoid
	local root = rootPart
	if not hum or not root or hum.Health <= 0 then
		return
	end

	if inputHandler then
		inputHandler:syncVisuals()
	end

	state.pos.x = root.Position.X
	state.pos.z = root.Position.Z

	local rawInput = ClickMoveInput.readKeyboardAxis()
	local moveDir = MovementController.step(state, dt, rawInput, STEP_CONFIG)

	hum.WalkSpeed = if state.dodgeRemaining > 0 then MovementConfig.DodgeSpeed else MovementConfig.WalkSpeed
	hum:Move(Vector3.new(moveDir.x, 0, moveDir.z), false)

	local face = state.facing
	if face.x * face.x + face.z * face.z > 1e-4 then
		local lookTarget = root.Position + Vector3.new(face.x, 0, face.z)
		-- Facing sharpness is a Layer 1 tunable rather than a magic `18 * dt` multiplier; clamping
		-- to 1 prevents over-shooting the target orientation on long frames.
		root.CFrame = root.CFrame:Lerp(
			CFrame.lookAt(root.Position, lookTarget),
			math.min(1, MovementConfig.CameraLerpSharpness * dt)
		)
	end

	cameraRig:update(dt, root.Position, state.cameraLead)
end)

-- Connect combat remotes asynchronously so camera/movement never stall on startup.
-- Folder/remote names come from CombatConfig so client and server cannot drift after a rename.
task.spawn(function()
	local remotes = ReplicatedStorage:WaitForChild(CombatConfig.RemotesFolderName)
	local combatIntentRemote = remotes:WaitForChild(CombatConfig.CombatIntentName) :: RemoteEvent
	inputHandler = ClickMoveInput.new(state, combatIntentRemote)
end)
