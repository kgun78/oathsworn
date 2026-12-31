--!strict
-- Layer 3 (Server View): straight line telegraph whose fill grows away from the attacker.

local Marker = require(script.Parent.TelegraphMarkerView)

local GROUND_Y = 0.08
local OUTER_HEIGHT = 0.14
local FILL_HEIGHT = 0.16
local FILL_LIFT = 0.02
local MIN_LENGTH = 0.5
local OUTER_TRANSPARENCY = 0.45
local INNER_TRANSPARENCY = 0.35

local LineTelegraphView = {}
LineTelegraphView.__index = LineTelegraphView

function LineTelegraphView.new(definition: any)
	local outer = Marker.createPart("TelegraphOuterLine", Enum.PartType.Block, definition.OuterRGB)
	outer.Size = Vector3.new(definition.Width, OUTER_HEIGHT, definition.Length)
	local inner = Marker.createPart("TelegraphInnerLine", Enum.PartType.Block, definition.InnerRGB)
	inner.Size = Vector3.new(definition.Width, FILL_HEIGHT, MIN_LENGTH)
	return setmetatable(
		{ outer = outer, inner = inner, label = Marker.createLabel(outer, definition) },
		LineTelegraphView
	)
end

function LineTelegraphView.show(self: any, area: any, progress: number)
	local center = Vector3.new(area.center.x, GROUND_Y, area.center.z)
	local forward = Vector3.new(area.direction.x, 0, area.direction.z)
	local length = math.max(MIN_LENGTH, area.length * progress)
	-- The fill starts at the attacker's end of the line and extends toward the far end.
	local fillCenter = center + forward * ((length - area.length) / 2) + Vector3.new(0, FILL_LIFT, 0)
	self.outer.CFrame = CFrame.lookAt(center, center + forward)
	self.outer.Transparency = OUTER_TRANSPARENCY
	self.inner.Size = Vector3.new(area.width, FILL_HEIGHT, length)
	self.inner.CFrame = CFrame.lookAt(fillCenter, fillCenter + forward)
	self.inner.Transparency = INNER_TRANSPARENCY
	self.label.Visible = true
end

function LineTelegraphView.hide(self: any)
	self.outer.Transparency = 1
	self.inner.Transparency = 1
	self.label.Visible = false
end

function LineTelegraphView.destroy(self: any)
	self.outer:Destroy()
	self.inner:Destroy()
end

return LineTelegraphView
