--!strict
-- Layer 3 (Client Presentation - Single Responsibility):
-- Renders world-space targeting feedback only: a cyan circular destination marker for
-- click-to-move and a cyan diamond for a chased enemy. Both read UiConfig.SelectionRingRGB,
-- pairing color with distinct shapes (circle vs diamond) so cues never rely on color alone.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage.Shared
local UiConfig = require(Shared.Data.UiConfig)
local MovementController = require(Shared.Core.MovementController)
local TargetingResolver = require(script.Parent.TargetingResolver)

local ClickMoveTargeter = {}
ClickMoveTargeter.__index = ClickMoveTargeter

-- Local presentation invariants; the shared color comes from Layer 1 UiConfig.SelectionRingRGB.
local MARKER_HEIGHT = 0.12
local MARKER_DIAMETER = 2.8
local MARKER_Y = 0.08
local MARKER_TRANSPARENCY = 0.25
local DIAMOND_SIZE = 4.6
local DIAMOND_HEIGHT = 0.08
local DIAMOND_Y = 0.09
local DIAMOND_TRANSPARENCY = 0.35
local DIAMOND_YAW_DEGREES = 45
local RING_COLOR = Color3.fromRGB(UiConfig.SelectionRingRGB.r, UiConfig.SelectionRingRGB.g, UiConfig.SelectionRingRGB.b)

export type ClickMoveTargeter = typeof(setmetatable(
	{} :: {
		marker: Part?,
		selectionRing: Part?,
	},
	ClickMoveTargeter
))

-- Builds a hidden non-colliding neon part; CanQuery=false keeps targeting raycasts clean.
local function createIndicator(name: string, shape: Enum.PartType, size: Vector3): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Shape = shape
	part.Size = size
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.Material = Enum.Material.Neon
	part.Color = RING_COLOR
	part.Transparency = 1
	return part
end
-- Constructs the targeter with no Roblox instances created; `:start()` materializes visuals.
function ClickMoveTargeter.new(): ClickMoveTargeter
	return setmetatable({ marker = nil, selectionRing = nil }, ClickMoveTargeter)
end
-- Creates the circular destination marker and diamond chase cue. Idempotent on double-start.
function ClickMoveTargeter.start(self: ClickMoveTargeter)
	if self.marker then
		return
	end
	-- Cylinder = circular move destination; rotated Block = distinct diamond enemy chase shape.
	local marker = createIndicator(
		"ClickMoveIndicator",
		Enum.PartType.Cylinder,
		Vector3.new(MARKER_HEIGHT, MARKER_DIAMETER, MARKER_DIAMETER)
	)
	marker.Parent = Workspace
	self.marker = marker
	local chaseCue = createIndicator(
		"EnemyChaseIndicator",
		Enum.PartType.Block,
		Vector3.new(DIAMOND_SIZE, DIAMOND_HEIGHT, DIAMOND_SIZE)
	)
	chaseCue.Parent = Workspace
	self.selectionRing = chaseCue
end
-- Places the circular destination marker at a world (x, z) ground point.
function ClickMoveTargeter.showMoveMarker(self: ClickMoveTargeter, position: MovementController.Vec2)
	if not self.marker then
		return
	end
	-- Cylinder Part's local axis is X, so a 90-degree Z roll lays the disc flat on the ground.
	self.marker.CFrame = CFrame.new(position.x, MARKER_Y, position.z) * CFrame.Angles(0, 0, math.rad(90))
	self.marker.Transparency = MARKER_TRANSPARENCY
end
-- Hides the circular destination marker (transparency instead of destroying for cheap reuse).
function ClickMoveTargeter.hideMoveMarker(self: ClickMoveTargeter)
	if self.marker then
		self.marker.Transparency = 1
	end
end
-- Places the yawed diamond cue beneath an enemy being chased so shape reinforces color.
function ClickMoveTargeter.showSelectionRing(self: ClickMoveTargeter, position: MovementController.Vec2)
	if not self.selectionRing then
		return
	end
	self.selectionRing.CFrame = CFrame.new(position.x, DIAMOND_Y, position.z)
		* CFrame.Angles(0, math.rad(DIAMOND_YAW_DEGREES), 0)
	self.selectionRing.Transparency = DIAMOND_TRANSPARENCY
end
-- Hides the enemy chase diamond when no chase target remains.
function ClickMoveTargeter.hideSelectionRing(self: ClickMoveTargeter)
	if self.selectionRing then
		self.selectionRing.Transparency = 1
	end
end
-- Applies a TargetingResolver outcome to the matching visual cue; guards missing positions.
function ClickMoveTargeter.applyResolution(self: ClickMoveTargeter, resolution: TargetingResolver.Resolution)
	local position = resolution.position
	if resolution.kind == "MOVE" and position then
		self:hideSelectionRing()
		self:showMoveMarker(position)
	elseif (resolution.kind == "CHASE" or resolution.kind == "ATTACK") and position then
		self:hideMoveMarker()
		self:showSelectionRing(position)
	elseif resolution.kind == "CLEARED" then
		self:hideSelectionRing()
	end
end
-- Destroys all world instances and returns the module to an inert, reusable state.
function ClickMoveTargeter.destroy(self: ClickMoveTargeter)
	if self.marker then
		self.marker:Destroy()
		self.marker = nil
	end
	if self.selectionRing then
		self.selectionRing:Destroy()
		self.selectionRing = nil
	end
end

return ClickMoveTargeter
