--!strict
-- Layer 3 (Client Input Listener - Single Responsibility):
-- Reads WASD/Arrow movement keys, triggers Spacebar dodge, fires the Fervor Surge
-- spender (`CAST_Q`) on Right-Click (MouseButton2), and forwards Left-Click/Tap to ClickMoveTargeter.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage.Shared
local MovementConfig = require(Shared.Data.MovementConfig)
local MovementController = require(Shared.Core.MovementController)
local ClickMoveTargeter = require(script.Parent.ClickMoveTargeter)

local ClickMoveInput = {}
ClickMoveInput.__index = ClickMoveInput

export type ClickMoveInput = typeof(setmetatable(
	{} :: {
		state: MovementController.MovementState,
		combatIntentRemote: RemoteEvent,
		targeter: ClickMoveTargeter.ClickMoveTargeter,
	},
	ClickMoveInput
))

-- Returns planar keyboard movement intent (-1..1 on X and Z).
function ClickMoveInput.readKeyboardAxis(): MovementController.Vec2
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

-- Binds keyboard dodge, Right-Click Fervor Surge, and Left-Click move/attack listeners.
function ClickMoveInput.new(state: MovementController.MovementState, combatIntentRemote: RemoteEvent): ClickMoveInput
	local self = setmetatable({
		state = state,
		combatIntentRemote = combatIntentRemote,
		targeter = ClickMoveTargeter.new(state, combatIntentRemote),
	}, ClickMoveInput)

	UserInputService.InputBegan:Connect(function(input: InputObject, gameProcessed: boolean)
		if gameProcessed then
			return
		end

		if input.KeyCode == Enum.KeyCode.Space then
			local axis = ClickMoveInput.readKeyboardAxis()
			MovementController.tryDodge(self.state, axis, MovementConfig.DodgeDuration)
		elseif input.UserInputType == Enum.UserInputType.MouseButton2 then
			-- Unleashes the Fervor-powered Surge spender (`CAST_Q`) on Right-Click.
			self.combatIntentRemote:FireServer("CAST_Q")
		elseif
			input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch
		then
			self.targeter:handlePointerClick(input.Position)
		end
	end)

	return self
end

-- Delegates per-frame target chase and ground ring updates to ClickMoveTargeter.
function ClickMoveInput.syncVisuals(self: ClickMoveInput)
	self.targeter:syncVisuals()
end

return ClickMoveInput
