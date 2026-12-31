--!strict
-- Layer 3 (Server View): circular telegraph with an outer ring and a growing inner fill.

local Marker = require(script.Parent.TelegraphMarkerView)

local GROUND_Y = 0.08
local RING_HEIGHT = 0.14
local FILL_HEIGHT = 0.16
local FILL_LIFT = 0.02
local MIN_DIAMETER = 0.5
local OUTER_TRANSPARENCY = 0.45
local INNER_TRANSPARENCY = 0.35

local CircleTelegraphView = {}
CircleTelegraphView.__index = CircleTelegraphView

function CircleTelegraphView.new(definition: any)
	local outer = Marker.createPart("TelegraphOuterRing", Enum.PartType.Cylinder, definition.OuterRGB)
	outer.Size = Vector3.new(RING_HEIGHT, definition.Radius * 2, definition.Radius * 2)
	local inner = Marker.createPart("TelegraphInnerFill", Enum.PartType.Cylinder, definition.InnerRGB)
	inner.Size = Vector3.new(FILL_HEIGHT, MIN_DIAMETER, MIN_DIAMETER)
	return setmetatable(
		{ outer = outer, inner = inner, label = Marker.createLabel(outer, definition) },
		CircleTelegraphView
	)
end

-- Draws the placed `area` with the fill at `progress` (0 to 1).
function CircleTelegraphView.show(self: any, area: any, progress: number)
	local center = Vector3.new(area.center.x, GROUND_Y, area.center.z)
	local flat = CFrame.Angles(0, 0, math.rad(90)) -- Lays the cylinder on the ground
	local diameter = math.max(MIN_DIAMETER, area.radius * 2 * progress)
	self.outer.CFrame = CFrame.new(center) * flat
	self.outer.Transparency = OUTER_TRANSPARENCY
	self.inner.Size = Vector3.new(FILL_HEIGHT, diameter, diameter)
	self.inner.CFrame = CFrame.new(center + Vector3.new(0, FILL_LIFT, 0)) * flat
	self.inner.Transparency = INNER_TRANSPARENCY
	self.label.Visible = true
end

function CircleTelegraphView.hide(self: any)
	self.outer.Transparency = 1
	self.inner.Transparency = 1
	self.label.Visible = false
end

function CircleTelegraphView.destroy(self: any)
	self.outer:Destroy()
	self.inner:Destroy()
end

return CircleTelegraphView
