--!strict
-- Layer 3 (Client Adapter): shows targeting outcomes with the world indicator views, a circle
-- for move destinations and a diamond for chased enemies.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local WorldIndicatorConfig = require(Shared.Data.Ui.WorldIndicatorConfig)
local MovementController = require(Shared.Core.MovementController)
local WorldIndicators = script.Parent.Parent.WorldIndicators
local MoveMarkerView = require(WorldIndicators.MoveMarkerView)
local SelectionDiamondView = require(WorldIndicators.SelectionDiamondView)
local TargetingAdapter = require(script.Parent.TargetingAdapter)

local MovementIndicatorAdapter = {}
MovementIndicatorAdapter.__index = MovementIndicatorAdapter

export type MovementIndicatorAdapter = typeof(setmetatable(
	{} :: {
		marker: MoveMarkerView.MoveMarkerView?,
		chaseCue: SelectionDiamondView.SelectionDiamondView?,
	},
	MovementIndicatorAdapter
))

-- Creates no instances; `:start()` materializes the views.
function MovementIndicatorAdapter.new(): MovementIndicatorAdapter
	return setmetatable({ marker = nil, chaseCue = nil }, MovementIndicatorAdapter)
end

function MovementIndicatorAdapter.start(self: MovementIndicatorAdapter)
	if self.marker then
		return
	end
	self.marker = MoveMarkerView.new()
	self.chaseCue = SelectionDiamondView.new("EnemyChaseIndicator", WorldIndicatorConfig.Diamond.ChaseY)
end

function MovementIndicatorAdapter.showMoveMarker(self: MovementIndicatorAdapter, position: MovementController.Vec2)
	if self.marker then
		self.marker:showAt(position.x, position.z)
	end
end

function MovementIndicatorAdapter.hideMoveMarker(self: MovementIndicatorAdapter)
	if self.marker then
		self.marker:hide()
	end
end

function MovementIndicatorAdapter.showSelectionRing(self: MovementIndicatorAdapter, position: MovementController.Vec2)
	if self.chaseCue then
		self.chaseCue:showAt(position.x, position.z)
	end
end

function MovementIndicatorAdapter.hideSelectionRing(self: MovementIndicatorAdapter)
	if self.chaseCue then
		self.chaseCue:hide()
	end
end

-- Applies a targeting outcome to the matching visual cue.
function MovementIndicatorAdapter.applyResolution(
	self: MovementIndicatorAdapter,
	resolution: TargetingAdapter.Resolution
)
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

function MovementIndicatorAdapter.destroy(self: MovementIndicatorAdapter)
	if self.marker then
		self.marker:destroy()
		self.marker = nil
	end
	if self.chaseCue then
		self.chaseCue:destroy()
		self.chaseCue = nil
	end
end

return MovementIndicatorAdapter
