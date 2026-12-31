--!strict
-- Layer 3 (Client View): the flat circle that marks a click-to-move destination.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local WorldIndicatorConfig = require(ReplicatedStorage.Shared.Data.Ui.WorldIndicatorConfig)
local IndicatorPartView = require(script.Parent.IndicatorPartView)

local CONFIG = WorldIndicatorConfig.MoveMarker

local MoveMarkerView = {}
MoveMarkerView.__index = MoveMarkerView

export type MoveMarkerView = typeof(setmetatable({} :: { part: Part }, MoveMarkerView))

function MoveMarkerView.new(): MoveMarkerView
	local size = Vector3.new(CONFIG.Height, CONFIG.Diameter, CONFIG.Diameter)
	local part = IndicatorPartView.create("ClickMoveIndicator", Enum.PartType.Cylinder, size)
	return setmetatable({ part = part }, MoveMarkerView)
end

function MoveMarkerView.showAt(self: MoveMarkerView, x: number, z: number)
	-- A cylinder's axis is X, so a 90-degree roll lays the disc flat.
	self.part.CFrame = CFrame.new(x, CONFIG.Y, z) * CFrame.Angles(0, 0, math.rad(90))
	self.part.Transparency = CONFIG.Transparency
end

function MoveMarkerView.hide(self: MoveMarkerView)
	self.part.Transparency = 1
end

function MoveMarkerView.destroy(self: MoveMarkerView)
	self.part:Destroy()
end

return MoveMarkerView
