--!strict
-- Layer 3 (Client Adapter): turns mouse or finger input on a button into `onPress` (at once)
-- and `onHold` (after the hold time), using the Core `HoldPressController` timer.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local HoldPressController = require(ReplicatedStorage.Shared.Core.HoldPressController)

local HoldPressAdapter = {}
HoldPressAdapter.__index = HoldPressAdapter

export type HoldPressAdapter = typeof(setmetatable(
	{} :: {
		timer: HoldPressController.State,
		input: InputObject?, -- The press being timed, if any
		onHold: () -> (),
		connections: { RBXScriptConnection },
	},
	HoldPressAdapter
))

-- Right-click is left alone: it already casts Surge through `Movement/MovementInput`.
local function isPress(input: InputObject): boolean
	return input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch
end

-- Mouse releases can arrive as a new object; a finger keeps the same one, so other
-- fingers lifting elsewhere on the screen do not cancel the hold.
local function endsPress(held: InputObject, ended: InputObject): boolean
	if held.UserInputType == Enum.UserInputType.Touch then
		return ended == held
	end
	return ended.UserInputType == held.UserInputType
end

function HoldPressAdapter.new(
	button: GuiButton,
	holdSeconds: number,
	onPress: () -> (),
	onHold: () -> ()
): HoldPressAdapter
	local self = setmetatable({
		timer = HoldPressController.new(holdSeconds),
		input = nil :: InputObject?,
		onHold = onHold,
		connections = {},
	}, HoldPressAdapter)
	table.insert(
		self.connections,
		button.InputBegan:Connect(function(input: InputObject)
			if self.input or not isPress(input) then
				return
			end
			self.input = input
			HoldPressController.press(self.timer)
			onPress()
		end)
	)
	-- Listens globally so a finger that slides off the button still ends the press.
	table.insert(
		self.connections,
		UserInputService.InputEnded:Connect(function(input: InputObject)
			local held = self.input
			if held and endsPress(held, input) then
				self.input = nil
				HoldPressController.release(self.timer)
			end
		end)
	)
	return self
end

function HoldPressAdapter.step(self: HoldPressAdapter, dt: number)
	if HoldPressController.step(self.timer, dt) then
		self.onHold()
	end
end

function HoldPressAdapter.destroy(self: HoldPressAdapter)
	for _, connection in ipairs(self.connections) do
		connection:Disconnect()
	end
	table.clear(self.connections)
end

return HoldPressAdapter
