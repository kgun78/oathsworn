--!strict
-- Layer 3 (Client View): builds the hidden neon ground part shared by the indicator views.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local WorldIndicatorConfig = require(ReplicatedStorage.Shared.Data.Ui.WorldIndicatorConfig)

local COLOR = WorldIndicatorConfig.ColorRGB

local IndicatorPartView = {}

-- CanQuery=false keeps targeting raycasts from hitting the indicator itself.
function IndicatorPartView.create(name: string, shape: Enum.PartType, size: Vector3): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Shape = shape
	part.Size = size
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.Material = Enum.Material.Neon
	part.Color = Color3.fromRGB(COLOR.r, COLOR.g, COLOR.b)
	part.Transparency = 1
	part.Parent = Workspace
	return part
end

return IndicatorPartView
