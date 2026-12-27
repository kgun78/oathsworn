--!strict
-- Layer 3 (Client Input Acquisition - Single Responsibility):
-- Sole keyboard/pointer acquisition module for hero movement. Reads WASD/Arrow keys into a
-- planar (x, z) axis and emits structured intent tables for Spacebar dodge (plus HUD/touch
-- Dodge requests arriving through `DodgeRequestBridge`), Right-Click Fervor Surge
-- (`CAST_Q`), and Left-Click/Touch pointer taps. Performs no raycasts and reads no scene
-- state so PC and mobile inputs share one symmetric intent pipeline.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage.Shared
local MovementController = require(Shared.Core.MovementController)
local DodgeRequestBridge = require(script.Parent.DodgeRequestBridge)

local MovementInput = {}
MovementInput.__index = MovementInput

-- Structured input events consumed by the composition root; each variant maps 1:1 to a
-- downstream handler (simulation dodge, remote intent, or screen-to-world targeting).
export type MovementIntent =
	{ kind: "DODGE", axis: MovementController.Vec2 }
	| { kind: "CAST_Q" }
	| { kind: "POINTER_TAP", screenPos: Vector3 }

export type IntentListener = (intent: MovementIntent) -> ()

export type MovementInput = typeof(setmetatable(
	{} :: {
		listener: IntentListener,
		connection: RBXScriptConnection?,
		dodgeSubscription: DodgeRequestBridge.DodgeRequestSubscription?,
		started: boolean,
	},
	MovementInput
))

-- Returns planar keyboard movement intent components in the -1..1 range on X and Z.
-- This is a pure key-state read (no scene access) called once per RenderStepped frame.
function MovementInput.readKeyboardAxis(): MovementController.Vec2
	local x, z = 0, 0
	if UserInputService:IsKeyDown(Enum.KeyCode.W) or UserInputService:IsKeyDown(Enum.KeyCode.Up) then
		z -= 1
	end
	if UserInputService:IsKeyDown(Enum.KeyCode.S) or UserInputService:IsKeyDown(Enum.KeyCode.Down) then
		z += 1
	end
	if UserInputService:IsKeyDown(Enum.KeyCode.A) or UserInputService:IsKeyDown(Enum.KeyCode.Left) then
		x -= 1
	end
	if UserInputService:IsKeyDown(Enum.KeyCode.D) or UserInputService:IsKeyDown(Enum.KeyCode.Right) then
		x += 1
	end
	return { x = x, z = z }
end

-- Constructs the input reader with its intent listener. No listeners are bound here; call
-- `:start()` explicitly so construction stays side-effect free.
function MovementInput.new(listener: IntentListener): MovementInput
	return setmetatable({
		listener = listener,
		connection = nil,
		dodgeSubscription = nil,
		started = false,
	}, MovementInput)
end

-- Emits a structured intent table to the bound listener. Guarded so destroyed inputs stay inert.
local function emit(self: MovementInput, intent: MovementIntent)
	if not self.started then
		return
	end
	self.listener(intent)
end

-- Binds the shared InputBegan listener. Idempotent so accidental double-start cannot leak
-- a duplicate connection; only one intent is emitted per physical input event.
function MovementInput.start(self: MovementInput)
	if self.started then
		return
	end
	self.started = true

	self.connection = UserInputService.InputBegan:Connect(function(input: InputObject, gameProcessed: boolean)
		-- Ignore keystrokes/clicks swallowed by focused UI (chat, buttons) to avoid double-casting.
		if gameProcessed then
			return
		end

		if input.KeyCode == Enum.KeyCode.Space then
			-- Dodge direction matches held WASD/Arrow keys; with no key held the controller
			-- falls back to the hero's current facing direction.
			local intent: MovementIntent = { kind = "DODGE", axis = MovementInput.readKeyboardAxis() }
			emit(self, intent)
		elseif input.UserInputType == Enum.UserInputType.MouseButton2 then
			-- Right-Click unleashes the Fervor-powered Surge spender (`CAST_Q`).
			emit(self, { kind = "CAST_Q" })
		elseif
			input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch
		then
			-- LMB and mobile touch taps share the same pointer-tap intent so touch movement
			-- goes through the exact same raycast/targeting pipeline as mouse clicks.
			local intent: MovementIntent = { kind = "POINTER_TAP", screenPos = input.Position }
			emit(self, intent)
		end
	end)

	-- HUD/touch Dodge requests enter the exact same structured intent pipeline as
	-- Spacebar; held WASD direction is reused, falling back to facing on mobile.
	self.dodgeSubscription = DodgeRequestBridge.connect(function()
		local intent: MovementIntent = { kind = "DODGE", axis = MovementInput.readKeyboardAxis() }
		emit(self, intent)
	end)
end

-- Disconnects all listeners and makes the reader inert; safe to call multiple times.
function MovementInput.destroy(self: MovementInput)
	self.started = false
	if self.connection then
		self.connection:Disconnect()
		self.connection = nil
	end
	if self.dodgeSubscription then
		self.dodgeSubscription.disconnect()
		self.dodgeSubscription = nil
	end
end

return MovementInput
