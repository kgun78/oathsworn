--!strict
-- Layer 3 (Client Store): this player's key bindings, shared by every client script. Choices
-- last until the player leaves; saving them waits for player profiles (ROADMAP Slice 15).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage.Shared
local Config = require(Shared.Data.KeyBindingConfig)
local KeyBindingController = require(Shared.Core.KeyBindingController)

local function actions(): { KeyBindingController.Action }
	local list = {}
	for index, action in ipairs(Config.Actions) do
		list[index] = { id = action.Id, key = action.Key }
	end
	return list
end

local state = KeyBindingController.new(actions(), Config.Reserved)
local listeners: { () -> () } = {}
local capturing = false

local KeyBindingStore = {}

local function notify()
	for _, listener in ipairs(listeners) do
		listener()
	end
end

-- True while the panel waits for a new key, so that press does nothing else.
function KeyBindingStore.isCapturing(): boolean
	return capturing
end

function KeyBindingStore.setCapturing(value: boolean)
	capturing = value
end

function KeyBindingStore.keyFor(id: string): Enum.KeyCode
	return (Enum.KeyCode :: any)[state.keys[id]]
end

-- The short name shown on buttons.
function KeyBindingStore.nameFor(id: string): string
	local key = state.keys[id]
	return (Config.ShortNames :: any)[key] or key
end

-- True when `input` is the key bound to `id`.
function KeyBindingStore.matches(input: InputObject, id: string): boolean
	return not capturing and input.KeyCode == KeyBindingStore.keyFor(id)
end

function KeyBindingStore.isDown(id: string): boolean
	return not capturing and UserInputService:IsKeyDown(KeyBindingStore.keyFor(id))
end

function KeyBindingStore.rebind(id: string, key: string): KeyBindingController.Result
	local result = KeyBindingController.rebind(state, id, key)
	if result.ok then
		notify()
	end
	return result
end

function KeyBindingStore.reset()
	KeyBindingController.reset(state)
	notify()
end

-- Calls `listener` after every change.
function KeyBindingStore.onChanged(listener: () -> ())
	table.insert(listeners, listener)
end

return KeyBindingStore
