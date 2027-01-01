--!strict
-- Layer 3 (Client Panel): the Studio test menu. Plain buttons, so mouse and touch both work.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local Config = require(Shared.Data.DevMenuConfig)
local UiTheme = require(Shared.Data.Ui.UiTheme)
local PlateComponent = require(script.Parent.Parent.Hud.Components.PlateComponent)
local MenuRowComponent = require(script.Parent.MenuRowComponent)
local DropdownComponent = require(script.Parent.DropdownComponent)

local TEXT = Config.Text

local TestMenuPanel = {}
TestMenuPanel.__index = TestMenuPanel

export type TestMenuPanel = typeof(setmetatable(
	{} :: {
		gui: ScreenGui,
		panel: Frame,
		status: TextLabel,
		seedBox: TextBox,
		toggles: { [string]: boolean }, -- "enemies", "invincible" and "party"
		send: (any) -> (),
		rows: number,
	},
	TestMenuPanel
))

-- The next free row's position inside the panel.
local function nextRow(self: TestMenuPanel): number
	local y = Config.Gap + self.rows * (Config.RowHeight + Config.Gap)
	self.rows += 1
	return y
end

-- One drop-down for the courtyard, the dungeon and every room; picking an entry loads it.
local function addScenes(self: TestMenuPanel, rooms: { string })
	local choices: { { label: string, value: { scene: string, room: string? } } } = {
		{ label = TEXT.Courtyard, value = { scene = "Courtyard" } },
		{ label = TEXT.Dungeon, value = { scene = "Dungeon" } },
	}
	for _, room in ipairs(rooms) do
		local label = TEXT.RoomPrefix .. (string.gsub(room, "Room$", ""))
		table.insert(choices, { label = label, value = { scene = "Room", room = room } })
	end
	DropdownComponent.new(self.panel, TEXT.Choose, nextRow(self), choices, function(choice: any)
		self:setStatus(TEXT.Loading)
		self.send({
			scene = choice.scene,
			room = choice.room,
			enemies = self.toggles.enemies,
			invincible = self.toggles.invincible,
			party = self.toggles.party,
			seed = tonumber(self.seedBox.Text),
		})
	end)
end

-- The label spells out ON or OFF, so the state never relies on color.
local function addToggle(self: TestMenuPanel, label: string, key: string)
	local button = MenuRowComponent.button(self.panel, "", nextRow(self))
	local function render()
		button.Text = string.format("%s: %s", label, if self.toggles[key] then TEXT.On else TEXT.Off)
	end
	button.Activated:Connect(function()
		self.toggles[key] = not self.toggles[key]
		render()
	end)
	render()
end

local function addOpenButton(self: TestMenuPanel)
	local open = MenuRowComponent.button(self.gui, TEXT.Open, Config.TopOffset)
	open.Name = "Btn_TEST_MENU"
	open.Size = UDim2.fromOffset(Config.Width / 2, Config.RowHeight)
	open.Position = UDim2.fromOffset(Config.Margin, Config.TopOffset)
	open.Activated:Connect(function()
		self.panel.Visible = not self.panel.Visible
		open.Text = if self.panel.Visible then TEXT.Close else TEXT.Open
	end)
	open.Text = TEXT.Close
end

-- `rooms` is the list of room file names; `send` delivers a request to the server.
function TestMenuPanel.new(parent: Instance, rooms: { string }, send: (any) -> ()): TestMenuPanel
	local gui = Instance.new("ScreenGui")
	gui.Name = "OathswornTestMenu"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 10
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling -- The open list draws over the rows
	gui.Parent = parent

	local panel = PlateComponent.new(gui, {
		name = "TestMenu",
		size = UDim2.fromOffset(Config.Width, 0),
		position = UDim2.fromOffset(Config.Margin, Config.TopOffset + Config.RowHeight + Config.Gap),
		color = UiTheme.Palette.PanelBgRGB,
		transparency = UiTheme.Palette.PanelBgTransparency,
		corner = UDim.new(0, UiTheme.CornerRadius),
		strokeColor = UiTheme.Palette.BronzeBorderRGB,
		strokeWidth = UiTheme.Stroke.Medium,
	})
	panel.Active = true -- Taps on the panel never reach the world behind it

	local self = setmetatable({
		gui = gui,
		panel = panel,
		toggles = { enemies = true, invincible = false, party = false },
		send = send,
		rows = 0,
	}, TestMenuPanel) :: any

	MenuRowComponent.label(panel, TEXT.Title, nextRow(self))
	addScenes(self, rooms)
	addToggle(self, TEXT.Enemies, "enemies")
	addToggle(self, TEXT.Invincible, "invincible")
	addToggle(self, TEXT.Party, "party")
	self.seedBox = MenuRowComponent.input(panel, TEXT.Seed, nextRow(self))
	self.status = MenuRowComponent.label(panel, "", nextRow(self))
	panel.Size = UDim2.fromOffset(Config.Width, Config.Gap + self.rows * (Config.RowHeight + Config.Gap))
	addOpenButton(self)
	return self
end

function TestMenuPanel.setStatus(self: TestMenuPanel, message: string)
	self.status.Text = message
end

function TestMenuPanel.destroy(self: TestMenuPanel)
	self.gui:Destroy()
end

return TestMenuPanel
