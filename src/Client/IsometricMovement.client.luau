--!strict
-- Layer 3 (Client Composition Root): Wires the pure MovementController simulation, the
-- single-responsibility Movement input/targeting modules, and the isometric camera into
-- Roblox Character and RenderStepped events. All config mapping lives in MovementRulesMapper.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CombatConfig = require(Shared:WaitForChild("Data"):WaitForChild("CombatConfig"))
local CombatIntents = require(Shared:WaitForChild("Core"):WaitForChild("CombatIntents"))
local MovementController = require(Shared:WaitForChild("Core"):WaitForChild("MovementController"))

local MovementFolder = script.Parent:WaitForChild("Movement")
local ClickMoveInput = require(MovementFolder:WaitForChild("ClickMoveInput"))
local DodgeStatusBridge = require(MovementFolder:WaitForChild("DodgeStatusBridge"))
local MovementIndicatorAdapter = require(MovementFolder:WaitForChild("MovementIndicatorAdapter"))
local IsometricCamera = require(MovementFolder:WaitForChild("IsometricCamera"))
local MovementInput = require(MovementFolder:WaitForChild("MovementInput"))
local MovementRulesMapper = require(MovementFolder:WaitForChild("MovementRulesMapper"))
local RoomWalkAdapter = require(MovementFolder:WaitForChild("RoomWalkAdapter"))
local TargetingAdapter = require(MovementFolder:WaitForChild("TargetingAdapter"))

-- All Layer 1 MovementConfig reads flow through MovementRulesMapper; the composition
-- root consumes only this mapped setup and its typed StepConfig.
local MOVEMENT_SETUP = MovementRulesMapper.getMovementSetup()
local STEP_CONFIG = MOVEMENT_SETUP.stepConfig

local localPlayer = Players.LocalPlayer
local state = MovementController.new(
	{ x = 0, z = 0 },
	MOVEMENT_SETUP.maxDodgeCharges,
	MOVEMENT_SETUP.dodgeRechargeSeconds,
	STEP_CONFIG.defaultStopThreshold,
	STEP_CONFIG.enemyStopRangeRatio
)
local cameraRig = IsometricCamera.new()
local clickInput = ClickMoveInput.new()
local roomWalk = RoomWalkAdapter.new()
local humanoid: Humanoid? = nil
local rootPart: BasePart? = nil
local resolver: TargetingAdapter.TargetingAdapter? = nil
local targeter: MovementIndicatorAdapter.MovementIndicatorAdapter? = nil

-- Binds a newly spawned character's Humanoid and RootPart to the movement controller.
local function bindCharacter(character: Model)
	local hum = character:WaitForChild("Humanoid") :: Humanoid
	local root = character:WaitForChild("HumanoidRootPart") :: BasePart
	hum.AutoRotate = false
	hum.WalkSpeed = MOVEMENT_SETUP.walkSpeed
	hum.JumpPower = 0
	hum.JumpHeight = 0
	humanoid = hum
	rootPart = root
	state.pos = { x = root.Position.X, z = root.Position.Z }
	state.targetPos = nil
	state.isChasingEnemy = false
	cameraRig:resetFocus()
end

if localPlayer.Character then
	bindCharacter(localPlayer.Character)
end
localPlayer.CharacterAdded:Connect(bindCharacter)

-- Refreshes the chase target and the destination marker before the simulation steps.
local function syncTargeting()
	local activeTargeter = targeter
	if resolver then
		local resolution = resolver:sync()
		if activeTargeter then
			activeTargeter:applyResolution(resolution)
		end
	end
	-- Direct movement/dodge cancels auto-walk, so hide the destination marker once idle.
	if activeTargeter and not state.targetPos then
		activeTargeter:hideMoveMarker()
	end
end

-- Turns the character toward the simulation's facing.
local function faceHeading(root: BasePart, dt: number)
	local face = state.facing
	if face.x * face.x + face.z * face.z <= 1e-4 then
		return
	end
	local lookTarget = root.Position + Vector3.new(face.x, 0, face.z)
	-- Sharpness is mapped from MovementConfig by MovementRulesMapper; clamping to 1 avoids overshoot on long frames.
	root.CFrame =
		root.CFrame:Lerp(CFrame.lookAt(root.Position, lookTarget), math.min(1, MOVEMENT_SETUP.cameraLerpSharpness * dt))
end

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
	local walkSpeed = roomWalk:apply(state, STEP_CONFIG, MOVEMENT_SETUP.walkSpeed)
	syncTargeting()

	local rawInput = MovementInput.readKeyboardAxis()
	local moveDir = MovementController.step(state, dt, rawInput, STEP_CONFIG)
	DodgeStatusBridge.publish({
		charges = state.dodgeCharges,
		maxCharges = state.maxDodgeCharges,
		rechargeRatio = state.dodgeRechargeTimer / state.dodgeRechargeDuration,
	})
	hum.WalkSpeed = if state.dodgeRemaining > 0 then MOVEMENT_SETUP.dodgeSpeed else walkSpeed
	hum:Move(Vector3.new(moveDir.x, 0, moveDir.z), false)
	faceHeading(root, dt)
	cameraRig:update(dt, root.Position, state.cameraLead)
end)

-- Connect movement remotes asynchronously so camera/movement never stall on startup.
-- Folder/remote names come from CombatConfig so client and server cannot drift after a rename.
task.spawn(function()
	local remotes = ReplicatedStorage:WaitForChild(CombatConfig.RemotesFolderName)
	local combatIntentRemote = remotes:WaitForChild(CombatConfig.CombatIntentName) :: RemoteEvent
	local activeTargeter = MovementIndicatorAdapter.new()
	activeTargeter:start()
	targeter = activeTargeter
	local activeResolver = TargetingAdapter.new(state, combatIntentRemote)
	activeResolver:start()
	resolver = activeResolver

	-- Routes structured input intents into simulation, targeting, or server intent remotes.
	local function handleIntent(intent: MovementInput.MovementIntent)
		if intent.kind == "DODGE" then
			if MovementController.tryDodge(state, intent.axis, STEP_CONFIG.dodgeDuration) then
				-- A successful dodge cancels click-to-move/chase targets by design.
				activeTargeter:hideMoveMarker()
				activeTargeter:hideSelectionRing()
				-- The server keeps its own count and decides whether this protects.
				combatIntentRemote:FireServer(CombatIntents.DODGE)
			end
			return
		end
		if intent.kind == "CAST_Q" then
			-- Intent string only; the server validates cooldown/cost through CombatController.
			combatIntentRemote:FireServer(CombatIntents.SURGE)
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
