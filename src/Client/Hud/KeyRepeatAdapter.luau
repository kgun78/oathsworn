--!strict
-- Layer 3 (Client Adapter): runs an action when a key is pressed and keeps running it while
-- the key stays down.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local KeyRepeatController = require(ReplicatedStorage.Shared.Core.KeyRepeatController)

local KeyRepeatAdapter = {}
KeyRepeatAdapter.__index = KeyRepeatAdapter

export type KeyRepeatAdapter = typeof(setmetatable(
	{} :: {
		keyOf: () -> Enum.KeyCode, -- Asked each time, so rebinding takes effect at once
		action: () -> (),
		state: KeyRepeatController.State,
		connections: { RBXScriptConnection },
	},
	KeyRepeatAdapter
))

function KeyRepeatAdapter.new(keyOf: () -> Enum.KeyCode, interval: number, action: () -> ()): KeyRepeatAdapter
	local state = KeyRepeatController.new(interval)
	return setmetatable({ keyOf = keyOf, action = action, state = state, connections = {} }, KeyRepeatAdapter)
end

function KeyRepeatAdapter.start(self: KeyRepeatAdapter)
	local began = UserInputService.InputBegan:Connect(function(input: InputObject, gameProcessed: boolean)
		-- Typing in a text box must not attack.
		if not gameProcessed and input.KeyCode == self.keyOf() and KeyRepeatController.press(self.state) then
			self.action()
		end
	end)
	-- Polling the key also covers a release the game never saw, such as switching windows.
	local stepped = RunService.Heartbeat:Connect(function(dt: number)
		if KeyRepeatController.step(self.state, dt, UserInputService:IsKeyDown(self.keyOf())) then
			self.action()
		end
	end)
	self.connections = { began, stepped }
end

function KeyRepeatAdapter.destroy(self: KeyRepeatAdapter)
	for _, connection in ipairs(self.connections) do
		connection:Disconnect()
	end
	self.connections = {}
end

return KeyRepeatAdapter
