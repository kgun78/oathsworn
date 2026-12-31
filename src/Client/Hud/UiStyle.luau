--!strict
-- Layer 3 (Client Presentation): converts theme data into engine values and decorations.

local UiStyle = {}

-- Converts an { r, g, b } table from Layer 1 into a Color3.
function UiStyle.rgb(c: { r: number, g: number, b: number }): Color3
	return Color3.fromRGB(c.r, c.g, c.b)
end

-- Attaches a border UIStroke to any GuiObject.
function UiStyle.addStroke(parent: GuiObject, color: Color3, thickness: number)
	local stroke = Instance.new("UIStroke")
	stroke.Color = color
	stroke.Thickness = thickness
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Parent = parent
end

-- Attaches a UICorner with the given radius.
function UiStyle.addCorner(parent: GuiObject, radius: UDim)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = radius
	corner.Parent = parent
end

-- Fully rounded corners, for circles and pills.
function UiStyle.addRound(parent: GuiObject)
	UiStyle.addCorner(parent, UDim.new(1, 0))
end

return UiStyle
