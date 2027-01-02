--!strict
-- Layer 3 (Client Panel): lists the keyboard actions. Click one, then press the key to use.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage.Shared
local Glossary = require(Shared.Data.Glossary)
local BindingConfig = require(Shared.Data.KeyBindingConfig)
local KeyBindingStore = require(script.Parent.KeyBindingStore)
local KeyRowComponent = require(script.Parent.KeyRowComponent)

local KeyBindingPanel = {}
KeyBindingPanel.__index = KeyBindingPanel

export type KeyBindingPanel = typeof(setmetatable(
	{} :: {
		openButton: TextButton,
		panel: Frame,
		rows: { [string]: TextButton },
		resetRow: TextButton?,
		waitingFor: string?, -- Action waiting for its new key
		pressed: Enum.KeyCode?, -- The chosen key, until it is let go
		connections: { RBXScriptConnection },
	},
	KeyBindingPanel
))

local function rowText(id: string, label: string): string
	return string.format("%s:  %s", (Glossary :: any)[label], KeyBindingStore.nameFor(id))
end

local function refresh(self: KeyBindingPanel)
	for _, action in ipairs(BindingConfig.Actions) do
		self.rows[action.Id].Text = rowText(action.Id, action.Label)
	end
end

local function toggle(self: KeyBindingPanel)
	self.panel.Visible = not self.panel.Visible
	self.openButton.Text = if self.panel.Visible then Glossary.Close else Glossary.KeyBindings
	self.waitingFor = nil
	self.pressed = nil
	KeyBindingStore.setCapturing(false)
	refresh(self)
end

local function choose(self: KeyBindingPanel, id: string)
	refresh(self)
	self.waitingFor = id
	-- Letting go of the last chosen key must not end this wait.
	self.pressed = nil
	KeyBindingStore.setCapturing(true)
	self.rows[id].Text = Glossary.PressAKey
end

-- Escape backs out; a reserved key is refused and the panel keeps waiting.
local function onKey(self: KeyBindingPanel, key: Enum.KeyCode)
	local id = self.waitingFor
	-- Mouse and touch input carry no key.
	if not id or key.Name == "Unknown" or key.Name == "None" then
		return
	end
	if key ~= Enum.KeyCode.Escape and not KeyBindingStore.rebind(id, key.Name).ok then
		self.rows[id].Text = Glossary.KeyTaken
		return
	end
	self.waitingFor = nil
	self.pressed = key
	refresh(self)
end

function KeyBindingPanel.new(parent: ScreenGui): KeyBindingPanel
	local count = #BindingConfig.Actions + 1 -- The last row resets
	local self = setmetatable({
		openButton = KeyRowComponent.openButton(parent, Glossary.KeyBindings),
		panel = KeyRowComponent.panel(parent, count),
		rows = {},
		waitingFor = nil,
		pressed = nil,
		connections = {},
	}, KeyBindingPanel) :: any
	for index, action in ipairs(BindingConfig.Actions) do
		self.rows[action.Id] = KeyRowComponent.row(self.panel, index, "Key_" .. action.Id)
	end
	self.resetRow = KeyRowComponent.row(self.panel, count, "Key_Reset")
	self.resetRow.Text = Glossary.ResetKeys
	refresh(self)
	return self
end

-- Other controls wake only once the chosen key is let go, so that press does nothing else.
-- Polling also covers a release the game never saw, such as switching windows.
local function releaseChosenKey(self: KeyBindingPanel)
	local key = self.pressed
	if key and not UserInputService:IsKeyDown(key) then
		self.pressed = nil
		KeyBindingStore.setCapturing(false)
	end
end

-- Connects the buttons and the keyboard.
function KeyBindingPanel.start(self: any)
	local function connect(signal: RBXScriptSignal, handler: (...any) -> ())
		table.insert(self.connections, signal:Connect(handler))
	end
	connect(self.openButton.Activated, function()
		toggle(self)
	end)
	connect(self.resetRow.Activated, function()
		KeyBindingStore.reset()
		refresh(self)
	end)
	for id, row in pairs(self.rows) do
		connect((row :: TextButton).Activated, function()
			choose(self, id)
		end)
	end
	connect(UserInputService.InputBegan, function(input: InputObject)
		onKey(self, input.KeyCode)
	end)
	connect(RunService.Heartbeat, function()
		releaseChosenKey(self)
	end)
	self.panel.Visible = false
end

function KeyBindingPanel.destroy(self: KeyBindingPanel)
	for _, connection in ipairs(self.connections) do
		connection:Disconnect()
	end
	self.connections = {}
	KeyBindingStore.setCapturing(false)
	self.openButton:Destroy()
	self.panel:Destroy()
end

return KeyBindingPanel
