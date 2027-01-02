--!strict
-- Layer 3 (Client Adapter): carries the movement simulation to the local character each frame:
-- position in, walk direction, facing and camera out.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local MovementController = require(Shared.Core.MovementController)
local DodgeStatusBridge = require(script.Parent.DodgeStatusBridge)
local IsometricCamera = require(script.Parent.IsometricCamera)
local MovementInput = require(script.Parent.MovementInput)
local MovementIndicatorAdapter = require(script.Parent.MovementIndicatorAdapter)
local MovementRulesMapper = require(script.Parent.MovementRulesMapper)
local RoomWalkAdapter = require(script.Parent.RoomWalkAdapter)
local TargetingAdapter = require(script.Parent.TargetingAdapter)

local SETUP = MovementRulesMapper.getMovementSetup()
local MIN_FACING_SQUARED = 1e-4 -- Shorter headings are too small to aim the character with

local HeroMovementAdapter = {}
HeroMovementAdapter.__index = HeroMovementAdapter

export type HeroMovementAdapter = typeof(setmetatable(
	{} :: {
		state: MovementController.MovementState,
		cameraRig: any,
		roomWalk: RoomWalkAdapter.RoomWalkAdapter,
		humanoid: Humanoid?,
		rootPart: BasePart?,
		-- Set once the server's remotes exist; movement works without them.
		resolver: TargetingAdapter.TargetingAdapter?,
		targeter: MovementIndicatorAdapter.MovementIndicatorAdapter?,
	},
	HeroMovementAdapter
))

function HeroMovementAdapter.new(): HeroMovementAdapter
	local state = MovementController.new(
		{ x = 0, z = 0 },
		SETUP.maxDodgeCharges,
		SETUP.dodgeRechargeSeconds,
		SETUP.stepConfig.defaultStopThreshold,
		SETUP.stepConfig.enemyStopRangeRatio
	)
	return setmetatable({
		state = state,
		cameraRig = IsometricCamera.new(),
		roomWalk = RoomWalkAdapter.new(),
		humanoid = nil,
		rootPart = nil,
		resolver = nil,
		targeter = nil,
	}, HeroMovementAdapter)
end

-- Takes over a newly spawned character.
function HeroMovementAdapter.bind(self: HeroMovementAdapter, character: Model)
	local humanoid = character:WaitForChild("Humanoid") :: Humanoid
	local root = character:WaitForChild("HumanoidRootPart") :: BasePart
	humanoid.AutoRotate = false
	humanoid.WalkSpeed = SETUP.walkSpeed
	humanoid.JumpPower = 0
	humanoid.JumpHeight = 0
	self.humanoid, self.rootPart = humanoid, root
	self.state.pos = { x = root.Position.X, z = root.Position.Z }
	self.state.targetPos = nil
	self.state.isChasingEnemy = false
	self.cameraRig:resetFocus()
end

-- Refreshes the chase target and the destination marker before the simulation steps.
local function syncTargeting(self: HeroMovementAdapter)
	local targeter = self.targeter
	if self.resolver then
		local resolution = self.resolver:sync()
		if targeter then
			targeter:applyResolution(resolution)
		end
	end
	-- Direct movement/dodge cancels auto-walk, so hide the destination marker once idle.
	if targeter and not self.state.targetPos then
		targeter:hideMoveMarker()
	end
end

-- Turns the character toward the simulation's facing.
local function faceHeading(self: HeroMovementAdapter, root: BasePart, dt: number)
	local face = self.state.facing
	if face.x * face.x + face.z * face.z <= MIN_FACING_SQUARED then
		return
	end
	local lookTarget = root.Position + Vector3.new(face.x, 0, face.z)
	-- Clamping to 1 avoids overshoot on long frames.
	local alpha = math.min(1, SETUP.cameraLerpSharpness * dt)
	root.CFrame = root.CFrame:Lerp(CFrame.lookAt(root.Position, lookTarget), alpha)
end

-- One render frame of movement, target resolution and camera follow.
function HeroMovementAdapter.step(self: HeroMovementAdapter, dt: number)
	local humanoid, root, state = self.humanoid, self.rootPart, self.state
	if not humanoid or not root or humanoid.Health <= 0 then
		return
	end
	-- Sync planar state from the physics root before resolving chase/arrival math.
	state.pos.x = root.Position.X
	state.pos.z = root.Position.Z
	local walkSpeed = self.roomWalk:apply(state, SETUP.stepConfig, SETUP.walkSpeed)
	syncTargeting(self)

	local moveDir = MovementController.step(state, dt, MovementInput.readKeyboardAxis(), SETUP.stepConfig)
	DodgeStatusBridge.publish({
		charges = state.dodgeCharges,
		maxCharges = state.maxDodgeCharges,
		rechargeRatio = state.dodgeRechargeTimer / state.dodgeRechargeDuration,
	})
	humanoid.WalkSpeed = if state.dodgeRemaining > 0 then SETUP.dodgeSpeed else walkSpeed
	humanoid:Move(Vector3.new(moveDir.x, 0, moveDir.z), false)
	faceHeading(self, root, dt)
	self.cameraRig:update(dt, root.Position, state.cameraLead)
end

return HeroMovementAdapter
