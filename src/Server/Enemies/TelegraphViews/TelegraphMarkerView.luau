--!strict
-- Layer 3 (Server View): shared parts of every telegraph view: neon ground parts and the
-- icon + text warning label.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Glossary = require(ReplicatedStorage.Shared.Data.Glossary)
local UiTheme = require(ReplicatedStorage.Shared.Data.Ui.UiTheme)

local LABEL_WIDTH = 90
local LABEL_HEIGHT = 40
local LABEL_STUDS_UP = 2.0
local LABEL_TEXT_SIZE = 22
local LABEL_OUTLINE = 0.1

local TelegraphMarkerView = {}

local function color(rgb: any): Color3
	return Color3.fromRGB(rgb.r, rgb.g, rgb.b)
end

-- Creates a hidden, non-colliding neon ground part.
function TelegraphMarkerView.createPart(name: string, shape: Enum.PartType, rgb: any): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Shape = shape
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.Material = Enum.Material.Neon
	part.Color = color(rgb)
	part.Transparency = 1
	part.Parent = Workspace
	return part
end

function TelegraphMarkerView.createLabel(parent: Part, definition: any): TextLabel
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.new(0, LABEL_WIDTH, 0, LABEL_HEIGHT)
	gui.StudsOffset = Vector3.new(0, LABEL_STUDS_UP, 0)
	gui.AlwaysOnTop = true
	gui.Parent = parent

	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.TextColor3 = color(definition.LabelRGB)
	label.TextStrokeTransparency = LABEL_OUTLINE
	label.Font = (Enum.Font :: any)[UiTheme.Fonts.Heavy]
	label.TextSize = LABEL_TEXT_SIZE
	label.Text = string.format("%s %s", definition.Icon, (Glossary :: any)[definition.LabelKey])
	label.Visible = false
	label.Parent = gui
	return label
end

return TelegraphMarkerView
