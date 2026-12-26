--!strict
-- Layer 3 (Client Presentation - Shared Styling Utility):
-- Provides reusable color conversion and UIStroke / UICorner helpers for all HUD widgets.

local UiStyle = {}

-- Converts an { r, g, b } dictionary from UiConfig into a Roblox Color3.
function UiStyle.rgb(c: { r: number, g: number, b: number }): Color3
	return Color3.fromRGB(c.r, c.g, c.b)
end

-- Attaches a crisp border UIStroke to any GuiObject.
function UiStyle.addStroke(parent: GuiObject, color: Color3, thickness: number)
	local stroke = Instance.new("UIStroke")
	stroke.Color = color
	stroke.Thickness = thickness
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Parent = parent
end

-- Attaches a UICorner with the specified corner radius to any GuiObject.
function UiStyle.addCorner(parent: GuiObject, radius: UDim)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = radius
	corner.Parent = parent
end

return UiStyle
