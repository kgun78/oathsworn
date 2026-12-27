--!strict
-- Layer 3 (Client Composition Root): Wires the pure MovementController simulation, the
-- single-responsibility Movement input/targeting modules, and the isometric camera into
-- Roblox Character and RenderStepped events. All config mapping lives in MovementRulesMapper.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CombatConfig = require(Shared:WaitForChild("Data"):WaitForChild("CombatConfig"))
local MovementConfig = require(Shared:WaitForChild("Data"):WaitForChild("MovementConfig"))
local MovementController = require(Shared:WaitForChild("Core"):WaitForChild("MovementController"))

local MovementFolder = script.Parent:WaitForChild("Movement")
local ClickMoveInput = require(MovementFolder:WaitForChild("ClickMoveInput"))
local ClickMoveTargeter = require(MovementFolder:WaitForChild("ClickMoveTargeter"))
local IsometricCamera = require(MovementFolder:WaitForChild("IsometricCamera"))
local MovementInput = require(MovementFolder:WaitForChild("MovementInput"))
local MovementRulesMapper = require(MovementFolder:WaitForChild("MovementRulesMapper"))
local TargetingResolver = require(MovementFolder:WaitForChild("TargetingResolver"))

-- Layer 1 PascalCase MovementConfig is adapted to the Layer 2 camelCase StepConfig here.
local STEP_CONFIG = MovementRulesMapper.getStepConfig()

local localPlayer = Players.LocalPlayer
local state =
	MovementController.new({ x = 0, z = 0 }, MovementConfig.MaxDodgeCharges, MovementConfig.DodgeRechargeSeconds)
local cameraRig = IsometricCamera.new()
local clickInput = ClickMoveInput.new()
local humanoid: Humanoid? = nil
local rootPart: BasePart? = nil
local resolver: TargetingResolver.TargetingResolver? = nil
local targeter: ClickMoveTargeter.ClickMoveTargeter? = nil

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

-- Steps planar movement, character facing, target resolution, and camera follow every frame.
RunService.RenderStepped:Connect(function(dt: number)
	local hum = humanoid
	local root = rootPart
	if not hum or not root or hum.Health <= 0 then
		return
	end
	-- Sync planar state from the physics root before resolving chase/arrival math.
	state.pos.x = root.Position.X
	state.pos.z = root.Position.Z
	local activeResolver = resolver
	local activeTargeter = targeter
	if activeResolver then
		local resolution = activeResolver:sync()
		if activeTargeter then
			activeTargeter:applyResolution(resolution)
		end
	end
	-- Direct movement/dodge cancels auto-walk, so hide the destination marker once idle.
	if activeTargeter and not state.targetPos then
		activeTargeter:hideMoveMarker()
	end

	local rawInput = MovementInput.readKeyboardAxis()
	local moveDir = MovementController.step(state, dt, rawInput, STEP_CONFIG)
	hum.WalkSpeed = if state.dodgeRemaining > 0 then MovementConfig.DodgeSpeed else MovementConfig.WalkSpeed
	hum:Move(Vector3.new(moveDir.x, 0, moveDir.z), false)
	local face = state.facing
	if face.x * face.x + face.z * face.z > 1e-4 then
		local lookTarget = root.Position + Vector3.new(face.x, 0, face.z)
		-- Sharpness comes from Layer 1 MovementConfig; clamping to 1 avoids overshoot on long frames.
		root.CFrame = root.CFrame:Lerp(
			CFrame.lookAt(root.Position, lookTarget),
			math.min(1, MovementConfig.CameraLerpSharpness * dt)
		)
	end
	cameraRig:update(dt, root.Position, state.cameraLead)
end)

-- Connect movement remotes asynchronously so camera/movement never stall on startup.
-- Folder/remote names come from CombatConfig so client and server cannot drift after a rename.
task.spawn(function()
	local remotes = ReplicatedStorage:WaitForChild(CombatConfig.RemotesFolderName)
	local combatIntentRemote = remotes:WaitForChild(CombatConfig.CombatIntentName) :: RemoteEvent
	local activeTargeter = ClickMoveTargeter.new()
	activeTargeter:start()
	targeter = activeTargeter
	local activeResolver = TargetingResolver.new(state, combatIntentRemote)
	activeResolver:start()
	resolver = activeResolver

	-- Routes structured input intents into simulation, targeting, or server intent remotes.
	local function handleIntent(intent: MovementInput.MovementIntent)
		if intent.kind == "DODGE" then
			if MovementController.tryDodge(state, intent.axis, MovementConfig.DodgeDuration) then
				-- A successful dodge cancels click-to-move/chase targets by design.
				activeTargeter:hideMoveMarker()
				activeTargeter:hideSelectionRing()
			end
			return
		end
		if intent.kind == "CAST_Q" then
			-- Intent string only; the server validates cooldown/cost through CombatController.
			combatIntentRemote:FireServer("CAST_Q")
			return
		end
		-- POINTER_TAP: screen position -> world coordinate -> gameplay targeting resolution.
		local hit = clickInput:raycastScreenPoint(intent.screenPos)
		if not hit then
			return
		end
		activeTargeter:applyResolution(activeResolver:handleWorldClick(hit))
	end

	local input = MovementInput.new(handleIntent)
	input:start()
end)
