--!strict
-- Layer 3 (Client UI Component): a themed backing plate (panel, medallion or badge) with
-- optional rounded corners and a bronze border.

local UiStyle = require(script.Parent.Parent.UiStyle)

export type PlateProps = {
	size: UDim2,
	position: UDim2?,
	name: string?,
	color: { r: number, g: number, b: number },
	transparency: number?,
	corner: UDim,
	strokeColor: { r: number, g: number, b: number },
	strokeWidth: number,
	borderless: boolean?, -- Removes the default 1px engine border
}

local PlateComponent = {}

function PlateComponent.new(parent: GuiObject | ScreenGui, props: PlateProps): Frame
	local plate = Instance.new("Frame")
	if props.name then
		plate.Name = props.name
	end
	plate.Size = props.size
	if props.position then
		plate.Position = props.position
	end
	plate.BackgroundColor3 = UiStyle.rgb(props.color)
	if props.transparency then
		plate.BackgroundTransparency = props.transparency
	end
	if props.borderless then
		plate.BorderSizePixel = 0
	end
	plate.Parent = parent
	UiStyle.addCorner(plate, props.corner)
	UiStyle.addStroke(plate, UiStyle.rgb(props.strokeColor), props.strokeWidth)
	return plate
end

return PlateComponent
